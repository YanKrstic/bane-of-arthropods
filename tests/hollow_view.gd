extends "res://tests/controls.gd"

func run():
	seed(144)
	set_meta("cavern",true)
	root.size = Vector2i(1280,720)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(4)
	var p = current_scene.get_node("Player")
	var camera = p.camera
	camera.set_physics_process(false)
	var sites := [Vector3(0,0,13),Vector3(0,0,20),Vector3(0,0,40),Vector3(7,0,39),Vector3(-9,0,50)]
	for i in sites.size():
		p.position = sites[i]
		camera.position = p.position+camera.OFFSET
		if i==2:
			current_scene.get_node("Spawner").create(p.position+Vector3(3,0,0))
			current_scene.get_node("Centipedes").create(p.position+Vector3(-2.7,0,1.8),Vector3.FORWARD,6)
			grip(true)
			aim(p.get_node("Sword"),0.2,2.25)
			await settle(12)
		if i==3:
			grip(false)
			var fire = current_scene.get_node("Fire")
			fire.apply_heat(p.torso,4)
			await settle(16)
		await settle(3)
		await process_frame
		await RenderingServer.frame_post_draw
		print(root.get_texture().get_image().save_png("/tmp/hollow-%s.png"%i))
	# Review footprint and clearance separately from the normal camera.
	camera.global_position = Vector3(0,72,23)
	camera.look_at(Vector3(0,0,23),Vector3.FORWARD)
	camera.size = 101
	current_scene.get_node("HUD").hide()
	await process_frame
	await RenderingServer.frame_post_draw
	print(root.get_texture().get_image().save_png("/tmp/hollow-map.png"))
	quit()
