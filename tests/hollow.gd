extends "res://tests/controls.gd"

func run():
	seed(394)
	set_meta("cavern",true)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(4)
	var p = current_scene.get_node("Player")
	var pool = current_scene.get_node("Centipedes")
	var spawn = current_scene.get_node("Spawner")
	# Use the gameplay camera axes and real step/capsule movement at the seam.
	key(KEY_S,true)
	key(KEY_A,true)
	for i in 437:
		await physics_frame
		assert(is_instance_valid(p) and p.position.y> -0.1 and p.position.y<0.65)
	key(KEY_S,false)
	key(KEY_A,false)
	await settle(18)
	print("hollow arrival ",p.position)
	assert(p.position.z>38)
	var center := Vector3(0,0,40)
	p.position = center
	pool.minimum_cells = 12
	var s = spawn.spawn()
	var c = pool.spawn()
	assert(s and c and c.cells.size()==12 and s.position.z>28)
	for cell in c.cells:
		assert(cell.position.z>18 and current_scene.level.inside_map(cell.position,0))
	await settle(22)
	s.queue_free()
	c.queue_free()
	await settle(3)
	pool.circle_chance = 0
	pool.speed_variation = 0
	for route in ["south","north","shelf"]:
		var at := Vector3(-2,0,2)
		var goal := Vector3(5,0,34)
		if route=="north":
			at = Vector3(-6,0,36)
			goal = Vector3(-1,0,2)
		if route=="shelf":
			at = Vector3(15,0,40)
			goal = center
		p.position = goal
		for spider in [true,false]:
			var forward := at.direction_to(goal)
			var enemy = spawn.create(at) if spider else pool.create(at,forward,5)
			if spider:
				enemy.cooldown = 35
				enemy.circle_chance = 0
			else:
				enemy.brain.cooldown = 35
			var high := 0.0
			var crossed := false
			var end := at
			for i in 900:
				await physics_frame
				end = enemy.anchor if spider else enemy.cells[0].position
				assert(end.is_finite() and end.y>= -0.05)
				high = maxf(high,end.y)
				crossed = crossed or (absf(end.z-17)<0.2 and absf(end.x)<4.5)
				if (end-goal).slide(Vector3.UP).length()<1.64:
					break
			print(route," spider " if spider else " chain ",end," peak ",high)
			assert((end-goal).slide(Vector3.UP).length()<1.65)
			if route=="shelf":
				assert(high>(2.05 if spider else 2.86))
			else:
				assert(crossed)
			enemy.queue_free()
			await settle(3)
	# Fallback spawn lanes must not teleport requests to the first chamber.
	for point in [Vector3(-14,0,39),Vector3(0,0,55),Vector3(9,0,34)]:
		p.position = point
		await settle(2)
		s = spawn.spawn()
		c = pool.spawn()
		assert(s and c and s.position.z>18 and c.cells[0].position.z>18)
		assert(s.position.distance_to(point)<13 and c.cells[0].position.distance_to(point)<18)
		s.queue_free()
		c.queue_free()
		await settle(2)
	print("PASS hollow")
	quit()
