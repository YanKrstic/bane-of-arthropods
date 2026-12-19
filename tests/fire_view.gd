extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	seed(89)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await physics_frame
	await physics_frame
	var fire = current_scene.get_node("Fire")
	fire.rng.seed = 18
	fire.effects.rng.seed = 20
	var s = current_scene.get_node("Spawner").create(Vector3(2.4,0,-1.5))
	var c = current_scene.get_node("Centipedes").create(Vector3(2,0,3.6),Vector3.RIGHT,8)
	fire.ignite_area(Vector3(-2.35,0,-2.15))
	fire.apply_heat(s.legs[0].joint,4)
	fire.apply_heat(c.cells[4].shell,4)
	fire.apply_heat(fire.player.torso,4)
	var arrow := InputEventMouseButton.new()
	arrow.button_index = MOUSE_BUTTON_RIGHT
	arrow.position = fire.player.camera.unproject_position(Vector3(4,0,3))
	arrow.pressed = true
	Input.parse_input_event(arrow)
	Input.flush_buffered_events()
	for i in 17:
		await physics_frame
	for mode in [false,true]:
		current_scene.get_node("HUD").debug = mode
		await process_frame
		await RenderingServer.frame_post_draw
		var path := "/tmp/bane-fire-%s.png" % mode
		print(root.get_texture().get_image().save_png(path),path)
	quit()
