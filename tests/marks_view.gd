extends "res://tests/controls.gd"

func run():
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(4)
	var p = current_scene.get_node("Player")
	var blood = current_scene.get_node("Blood")
	var camera = p.camera
	var rig = p.rig
	p.set_physics_process(false)
	p.rotation = Vector3.ZERO
	camera.set_physics_process(false)
	current_scene.get_node("HUD").hide()
	for child in current_scene.level.get_children():
		if child is StaticBody3D or child is MeshInstance3D:
			child.hide()
	camera.size = 3.3
	camera.position = Vector3(-0.7,1.9,-4)
	camera.look_at(Vector3.UP*1.25)
	await settle(2)
	blood.rng.seed = 95
	var elbow: Vector3 = rig.skeleton.to_global(rig.skeleton.get_bone_global_pose(rig.ids.LowerR).origin)
	for point in [Vector3(0.1,1.58,0),Vector3(-0.18,1.66,0),Vector3(-0.09,2.1,0),elbow,Vector3(0.18,0.94,0)]:
		blood.drops.append({"p":point+Vector3.FORWARD*0.51,"v":Vector3.BACK*6,"size":0.134,"life":0.16,
			"color":blood.player_color if point.x<0 else blood.color})
	await settle(12)
	for i in 2:
		if i==1:
			grip(true)
			aim(p.get_node("Sword"),-1.12,2.22)
			await settle(22)
		await process_frame
		await RenderingServer.frame_post_draw
		print(root.get_texture().get_image().save_png("/tmp/marks-%s.png"%i))
	quit()
