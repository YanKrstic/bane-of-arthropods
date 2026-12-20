extends "res://tests/controls.gd"

func run():
	seed(45)
	set_meta("cavern",true)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(7)
	var p = current_scene.get_node("Player")
	p.health = 100
	var camera = p.camera
	camera.set_physics_process(false)
	for i in 5:
		p.position = [Vector3.ZERO,Vector3(0,2,-9.8),Vector3(3,0,8),Vector3(-9,0,-1),Vector3.ZERO][i]
		camera.position = p.position+camera.OFFSET
		if i==4:
			current_scene.get_node("Spawner").create(Vector3(3,0,0))
			current_scene.get_node("Centipedes").create(Vector3(-2.7,0,1.8),Vector3.FORWARD,5)
			current_scene.get_node("Fire").ignite_area(Vector3(-1,0,-2.3))
			current_scene.get_node("Blood").burst(Vector3(2,1,1),Vector3.BACK*12,true)
			await settle(9)
		await settle(2)
		await process_frame
		await RenderingServer.frame_post_draw
		print(root.get_texture().get_image().save_png("/tmp/cave-%s.png"%i))
	quit()
