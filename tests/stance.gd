extends "res://tests/controls.gd"

func run():
	root.size = Vector2i(1280,720)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(3)
	var p = current_scene.get_node("Player")
	var sword = p.get_node("Sword")
	assert(sword.stance == "Guard" and sword.previous[1].y - sword.previous[0].y > 1.4)
	key(KEY_D, true)
	await settle(23)
	assert(absf(p.velocity.length()-p.free_speed)<0.05 and p.free_speed > p.combat_speed * 1.19)
	grip(true)
	await physics_frame
	assert(p.velocity.length() > p.combat_speed and p.velocity.length() < p.free_speed)
	assert(sword.pitch > 0 and sword.vertical_speed < 0)
	key(KEY_D, false)
	grip(false)
	await settle()
	p.position = Vector3.ZERO
	await settle(70)
	p.rotation.y = 0
	aim(sword, 0, 2.25)
	grip(true)
	var spider = current_scene.get_node("Spawner").create(Vector3(0.12,0,-2.05))
	spider.set_physics_process(false)
	for i in 20:
		await physics_frame
		if sword.sweep.flash > 0:
			break
	print("descent ", sword.pitch, " hit ",sword.sweep.last_result, " speed ",sword.vertical_speed)
	assert(sword.sweep.flash > 0 and sword.vertical_speed < 0)
	var recoil: Vector3 = spider.recoil
	var count: int = spider.legs.size()
	grip(false)
	await settle()
	assert(spider.recoil == recoil and spider.legs.size() == count)
	spider.queue_free()
	p.rotation.y = 0
	grip(true)
	aim(sword, 1.2, 2)
	await settle()
	assert(p.rotation.y == 0)
	for i in 40:
		aim(sword, 1.2 + i*0.024 + p.rotation.y, 2)
		await physics_frame
	print("overflow yaw ", p.rotation.y)
	assert(p.rotation.y < -0.35 and p.rotation.y > -0.82)
	var yaw: float = p.rotation.y
	await settle()
	assert(p.rotation.y == yaw)
	# Use a constant world-space ray after the last overflow turn.
	aim(sword, 1.2 + 39*0.024 + yaw, 4)
	await physics_frame
	var radial_yaw: float = p.rotation.y
	aim(sword, 1.2 + 39*0.024 + yaw, 6)
	await physics_frame
	assert(absf(p.rotation.y - radial_yaw) < 0.001)
	aim(sword, 0.7, 2)
	await settle()
	assert(absf(p.rotation.y - yaw) < 0.001)
	# Drag left through the +/-PI world yaw seam, then stop and reverse.
	grip(false)
	p.rotation.y = PI - 0.04
	grip(true)
	aim(sword,-1.33,2.0)
	await settle()
	for i in 18:
		var before: float = p.rotation.y
		aim(sword, -1.33-i*0.035+angle_difference(PI-0.04,before), 2.0)
		await physics_frame
		var change := angle_difference(before,p.rotation.y)
		assert(change >= -0.001 and change < 0.09)
	assert(p.rotation.y < -2.2 and p.rotation.y > -3.1)
	var left_yaw: float = p.rotation.y
	aim(sword,-0.9,2.0)
	await settle()
	assert(p.rotation.y == left_yaw)
	for i in 16:
		grip(i%4<2)
		var pitch: float = sword.pitch
		await physics_frame
		assert(absf(sword.pitch-pitch)<=sword.descend_speed/60+0.001)
	assert(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE)
	print("PASS stance")
	quit()
