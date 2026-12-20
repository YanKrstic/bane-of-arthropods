extends "res://tests/controls.gd"

func run():
	seed(162)
	set_meta("cavern",true)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(3)
	var pool = current_scene.get_node("Centipedes")
	var spawner = current_scene.get_node("Spawner")
	var p = current_scene.get_node("Player")
	pool.minimum_cells = 12
	for point in [Vector3.ZERO,Vector3(0,2,-10),Vector3(0,0,4)]:
		p.position = point
		var success := Vector3i.ZERO
		for i in 12:
			var s = spawner.spawn()
			if s:
				success.x += 1
			var c = pool.spawn()
			if c:
				success.y += 1
				c.free()
			if s:
				s.free()
			await physics_frame
			c = pool.spawn()
			if c:
				success.z += 1
				c.free()
			await physics_frame
		print("AT ", point," /12 G, mixed F, solo F ",success)
		# A spider can occupy the only available long lane. Retrying after
		# removal must always succeed on the otherwise empty map.
		assert(success.x==12 and success.y>=10 and success.z==12)
	print("PASS cave_spawn")
	quit()
