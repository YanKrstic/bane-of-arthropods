extends SceneTree

func _initialize():
	run.call_deferred()

func key(code: Key, down: bool):
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func grip(down: bool):
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = down
	button.position = root.get_mouse_position()
	button.global_position = button.position
	Input.parse_input_event(button)
	Input.flush_buffered_events()

func aim(sword, angle: float, radius: float):
	var mouse := InputEventMouseMotion.new()
	var target: Vector3 = sword.to_global(Vector3.UP * sword.attack_height + sword.direction(angle)*radius)
	mouse.position = sword.get_parent().camera.unproject_position(target)
	mouse.global_position = mouse.position
	Input.parse_input_event(mouse)
	Input.flush_buffered_events()

func settle(frames := 32):
	for i in frames:
		await physics_frame

func run():
	root.size = Vector2i(1280,720)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await physics_frame
	await physics_frame
	var player = current_scene.get_node("Player")
	var sword = player.get_node("Sword")
	var spawner = current_scene.get_node("Spawner")
	var cursor := InputEventMouseMotion.new()
	cursor.position = player.camera.unproject_position(Vector3.RIGHT*3)
	cursor.global_position = cursor.position
	Input.parse_input_event(cursor)
	Input.flush_buffered_events()
	for i in 24:
		await physics_frame
	var mouse := root.get_mouse_position()
	var point = Plane(Vector3.UP,player.position.y).intersects_ray(
		player.camera.project_ray_origin(mouse),player.camera.project_ray_normal(mouse))
	assert((-player.basis.z).dot((point-player.position).normalized())>0.99)
	print("aim ", mouse, " direction ", -player.basis.z)
	key(KEY_F3,true)
	key(KEY_G,true)
	await physics_frame
	await physics_frame
	assert(current_scene.get_node("HUD").debug and spawner.get_child_count()==1)
	spawner.get_child(0).queue_free()
	assert(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE)
	grip(true)
	assert(root.get_mouse_position().is_equal_approx(mouse))
	assert(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE)
	var yaw: float = player.rotation.y
	key(KEY_W,true)
	key(KEY_D,true)
	for i in 125:
		await physics_frame
		var projected: Vector2 = player.camera.unproject_position(sword.cursor_world)
		assert(projected.distance_to(root.get_mouse_position()) < 0.01)
		if i==34:
			print("W+D ",player.position," ",player.velocity)
			assert(absf(player.velocity.length()-player.combat_speed)<0.05)
	print("stairs ",player.position)
	assert(player.position.y>1.9 and player.rotation.y==yaw)
	key(KEY_W,false)
	key(KEY_D,false)
	grip(false)
	player.velocity = Vector3.ZERO
	player.position = Vector3.ZERO
	await settle(70)
	assert(not player.in_combat)
	player.rotation.y = 0
	grip(true)
	aim(sword, -0.65, 0.42)
	await settle()
	assert(absf(sword.pose.x + 0.65) < 0.01)
	assert(absf(sword.pose.y - sword.min_extension) < 0.001)
	aim(sword, -0.65, 1.65)
	await settle()
	assert(absf(sword.pose.x + 0.65) < 0.01)
	assert(absf(sword.pose.y - (sword.min_extension + sword.max_extension)/2) < 0.001)
	aim(sword, 0.65, 3.0)
	await physics_frame
	assert(sword.pose.x < 0 and sword.pose.y < sword.goal.y)
	await settle()
	assert(absf(sword.pose.x - 0.65) < 0.01)
	assert(absf(sword.pose.y - sword.max_extension) < 0.001)
	assert(player.rotation.y == 0)
	aim(sword, 0, 0)
	await settle()
	assert(absf(sword.pose.x - 0.65) < 0.01)
	for i in 50:
		aim(sword, PI - 0.015 if i % 2 else -PI + 0.015, 4)
		var old: Vector2 = sword.pose
		await physics_frame
		assert(absf(sword.pose.x - old.x) <= sword.max_angular_speed/60 + 0.001)
		assert(absf(sword.pose.y - old.y) <= sword.max_radial_speed/60 + 0.001)
		assert(sword.pose.x <= deg_to_rad(sword.half_angle_degrees)+0.001 and sword.pose.x > 0)
		assert(sword.hand.position.distance_to(sword.SHOULDER) < 0.92)
		assert(sword.upper.transform.is_finite() and sword.lower.transform.is_finite())
	print("combined, centre and rear limits passed")
	aim(sword, -1.2, 2.2)
	await settle()
	var spider = spawner.create(Vector3(0,0,-2.2))
	spider.set_physics_process(false)
	# A slow arc crosses real limb capsules at below severing speed.
	var resistance := 0.0
	for i in 120:
		aim(sword, lerpf(-1.2, 1.2, (i+1)/120.0), 2.2)
		await physics_frame
		resistance = maxf(resistance, sword.drag_loss)
	await settle()
	assert(resistance>0.05 and sword.drag_loss==0 and sword.pose.distance_to(sword.goal)<0.002)
	print("resistance ",resistance)
	var pushed := 0
	for leg in spider.legs:
		if leg.kick.length() > 0:
			pushed += 1
	print("slow arc pushed ", pushed, " legs")
	assert(spider.legs.size() == 8 and pushed > 0)
	assert(not sword.manipulated)
	spider.queue_free()
	await physics_frame
	spider = spawner.create(Vector3(0,0,-2.2))
	spider.set_physics_process(false)
	aim(sword, -1.2, 2.2)
	var caught := false
	for frame in 32:
		await physics_frame
		assert(sword.previous[1].distance_to(sword.sweep.traces.back()[1])<0.0001)
		if sword.sweep.events and sword.sweep.events[0].result=="Sever":
			# Even the lowest leverage cut spends 88% of the baseline loss.
			assert(sword.sweep.retained<=sqrt(1.0-0.88*sword.sever_energy_loss)+0.0001)
			assert(absf(sword.rate.x)<=sword.max_angular_speed*sword.sweep.retained+0.0001)
			caught = true
	assert(caught)
	print("sweep legs ",spider.legs.size())
	assert(spider.legs.size()<8)
	var remaining: int = spider.legs.size()
	mouse = root.get_mouse_position()
	grip(false)
	assert(root.get_mouse_position().is_equal_approx(mouse))
	assert(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE)
	await settle()
	assert(spider.legs.size()==remaining)
	spider.queue_free()
	player.rotation.y = 0
	grip(true)
	aim(sword, 0, 0.4)
	await settle()
	spider = spawner.create(Vector3(0.12,0,-2.85))
	spider.set_physics_process(false)
	var peak := 0.0
	for i in 5:
		aim(sword, 0, lerpf(sword.inner_radius, sword.outer_radius, (i+1)/5.0))
		await physics_frame
		peak = maxf(peak, sword.sweep.pierce_speed)
	await settle()
	print("5-frame peak ",peak," effective ",sword.sweep.last_strength," ",sword.sweep.last_type)
	assert(sword.sweep.last_type == "Pierce")
	assert(spider.recoil.length() > 0.08 and not spider.is_queued_for_deletion())
	aim(sword, 0, 0.4)
	await settle(3)
	assert(sword.pose.y < sword.max_extension-0.2)
	await settle()
	assert(absf(sword.pose.y - sword.min_extension) < 0.001)
	grip(false)
	spider.queue_free()
	await settle()
	player.rotation.y = 0
	grip(true)
	aim(sword, -1.0, 2.3)
	await settle()
	spider = spawner.create(Vector3(0,0,-1.55))
	spider.set_physics_process(false)
	aim(sword, 1.0, 2.3)
	await settle()
	print("screened swing ", sword.sweep.last_region, " ", sword.sweep.last_result)
	assert(is_instance_valid(spider) and spider.legs.size() in range(1,8))
	var left: int = spider.legs.size()
	await settle(80)
	assert(spider.legs.size()==left and sword.pose.distance_to(sword.goal)<0.01)
	spider.queue_free()
	grip(false)
	await settle()
	# Hit the exposed bridge from above between the two shells.
	player.rotation.y = 0
	aim(sword,0,2.3)
	spider = spawner.create(Vector3(0.94,0,-2.35),1.15)
	spider.set_physics_process(false)
	spider.rotation.y = -PI/2
	# Clear the near legs and keep the four on the far side.
	for id in [1,3,5,7]:
		spider.strike(id,12,Vector3.RIGHT)
	for leg in spider.legs:
		spider.place(leg)
		leg.foot = leg.desired
		leg.solve(spider.transform,0,spider.step_time)
	spider.Damage.sync(spider)
	grip(true)
	for frame in 32:
		await physics_frame
		if sword.sweep.events:
			print(sword.sweep.events)
	print("open waist ", sword.sweep.last_region, " ", sword.sweep.last_result, " ", sword.sweep.last_strength)
	assert(sword.sweep.last_result == "Split" and not is_instance_valid(spider))
	grip(false)
	print("PASS controls")
	quit()
