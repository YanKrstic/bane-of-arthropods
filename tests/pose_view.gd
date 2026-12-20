extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://main.tscn")
	await scene_changed
	for i in 5:
		await physics_frame
	# Keep the key light but remove intervening arena fixtures for close views.
	for child in current_scene.level.get_children():
		if child is StaticBody3D or child is MeshInstance3D:
			child.hide()
	var p = current_scene.get_node("Player")
	var sword = p.get_node("Sword")
	var camera = p.camera
	current_scene.get_node("HUD").hide()
	p.set_physics_process(false)
	sword.set_physics_process(false)
	p.rotation.y = 0
	camera.set_physics_process(false)
	camera.size = 3.35
	for i in 5:
		var angles := [Vector3(-1,0.45,-4),Vector3(0.8,0.3,4),Vector3(3,1,-4),Vector3(1.5,0.5,-5),Vector3(4,0.8,0)]
		camera.position = Vector3.UP*1.23+angles[i]
		camera.look_at(Vector3.UP*1.23)
		sword.pose = [sword.READY,sword.READY,Vector2(0.85,0.78),Vector2(-1.36,0.78),Vector2(0,0.78)][i]
		sword.pitch = deg_to_rad(80) if i<2 else 0.0
		sword.rate = Vector2.ZERO
		sword.pitch_rate = 0
		sword.goal = sword.pose
		sword.previous = []
		sword._physics_process(0.00001)
		await process_frame
		await RenderingServer.frame_post_draw
		print(root.get_texture().get_image().save_png("/tmp/prisoner-%s.png"%i))
	quit()
