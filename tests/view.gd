extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await physics_frame
	await physics_frame
	current_scene.get_node("Blood").rng.seed = 123
	current_scene.get_node("Player").bite(6,Vector3(0.25,1,0),Vector3.RIGHT)
	var pool = current_scene.get_node("Centipedes")
	pool.circle_chance = 0
	pool.retreat_chance = 0
	var c = pool.create(Vector3(1.7,0,3.9),Vector3.RIGHT,9)
	var cut = c.cells[4]
	cut.strike(cut.uid,15,Vector3.LEFT*15,cut.position)
	for i in 36:
		await physics_frame
	var spawn = current_scene.get_node("Spawner")
	spawn.profile_weights = Vector3.UP
	var example = spawn.create(Vector3(3,0,0),1.15,0.9,true)
	example.cooldown = 1
	spawn.create(Vector3(-3,0,1),0.85,1.2)
	for i in 8:
		await physics_frame
	example.strike(6,12,Vector3.LEFT*12,example.legs[6].knee)
	for i in 8:
		await physics_frame
	for mode in [false,true]:
		if mode:
			example.retreat_chance = 1.0
			var sword = current_scene.get_node("Player/Sword")
			sword.grip(true)
			example.strike(0, 5, Vector3.RIGHT)
			for i in 5:
				await physics_frame
		current_scene.get_node("HUD").debug = mode
		await process_frame
		await RenderingServer.frame_post_draw
		var traces = current_scene.get_node("Blood").traces
		assert(traces.multimesh.visible_instance_count>0)
		for i in traces.marks.size():
			var mark = traces.marks[i]
			var world: Transform3D = mark.part.global_transform*mark.local
			assert(traces.multimesh.get_instance_transform(i).origin.distance_to(world.origin)<0.004)
		var stains = current_scene.get_node("Blood").stains
		assert(stains.marks.size()>=30)
		assert(stains.multimesh.get_instance_transform(0).origin.distance_to(stains.marks[0].point)<0.012)
		var path := "/tmp/bane-%s.png" % mode
		print(root.get_texture().get_image().save_png(path),path)
	quit()
