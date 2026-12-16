extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await physics_frame
	await physics_frame
	var player = current_scene.get_node("Player")
	var spawn = current_scene.get_node("Spawner")
	var s = spawn.create(Vector3(0,0,14))
	for i in 480:
		await physics_frame
	assert(s.position.z<2)
	s.queue_free()
	await physics_frame
	print("PASS uneven ground")
	player.position = Vector3(4,0,0)
	s = spawn.create(Vector3(12,0,0))
	for i in 4:
		s.strike(i,12,Vector3.RIGHT)
	var z := 0.0
	for i in 1450:
		await physics_frame
		z = maxf(z,absf(s.position.z))
		if s.position.x<5.6:
			break
	print("detour ",s.position," furthest ",z)
	assert(z>3.5 and s.position.x<5.6)
	print("PASS routes")
	quit()
