extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await physics_frame
	await physics_frame
	var pool = current_scene.get_node("Centipedes")
	pool.circle_chance = 0
	pool.create(Vector3(1.7,0,3.9),Vector3.RIGHT,9)
	var spawn = current_scene.get_node("Spawner")
	spawn.profile_weights = Vector3.UP
	var example = spawn.create(Vector3(3,0,0),1.15,0.9,true)
	example.cooldown = 1
	spawn.create(Vector3(-3,0,1),0.85,1.2)
	for i in 16:
		await physics_frame
	for mode in [false,true]:
		if mode:
			example.retreat_chance = 1.0
			var sword = current_scene.get_node("Player/Sword")
			sword.grip(true)
			example.strike(0, 5, Vector3.RIGHT)
			example.strike(6,12,Vector3.LEFT)
			for i in 5:
				await physics_frame
		current_scene.get_node("HUD").debug = mode
		await process_frame
		await RenderingServer.frame_post_draw
		var path := "/tmp/bane-%s.png" % mode
		print(root.get_texture().get_image().save_png(path),path)
	quit()
