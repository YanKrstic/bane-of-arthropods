extends "res://tests/controls.gd"

func run():
	seed(831)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(4)
	var pool = current_scene.get_node("Centipedes")
	pool.player.health = 5000
	var pack := []
	pack.append(pool.create(Vector3(4.3,0,4.5),Vector3.RIGHT,12))
	pack.append(pool.create(Vector3(-4.3,0,14.2),Vector3.LEFT,12))
	pack.append(pool.create(Vector3(12,0,-4),Vector3.FORWARD,12))
	pack.append(pool.create(Vector3(-14.4,0,4),Vector3.BACK,12))
	current_scene.get_node("Spawner").create(Vector3(-4,0,0))
	assert(pool.spawn()==null)
	var fastest := 0.0
	var worst := 0.0
	var longest := 0
	var close := 0
	var attempts := {}
	var starts := {}
	var gap := 0.0
	var ms := 0.0
	var overlap := 0.0
	for i in 660:
		if i%4==0:
			overlap = maxf(overlap,preload("res://tests/spacing.gd").depth(current_scene))
		var t := Time.get_ticks_usec()
		await physics_frame
		if i>5:
			ms = maxf(ms,(Time.get_ticks_usec()-t)/1000.0)
		for c in pack:
			var head = c.cells[0]
			if c.brain.state=="Windup":
				starts[head.uid] = true
			if c.brain.state=="Lunge":
				attempts[head.uid] = true
			fastest = maxf(c.motion.length(),fastest)
			longest = maxi(c.trail.size(),longest)
			for j in range(1,c.cells.size()):
				var cell = c.cells[j]
				assert(cell.transform.is_finite() and absf(cell.position.y)<6)
				worst = maxf(worst,cell.velocity.length())
				gap = maxf(absf(cell.position.distance_to(c.cells[j-1].position)-pool.spacing),gap)
				if j>2 and cell.position.distance_to(head.position)<0.6:
					close += 1
	print("max overlap ",overlap)
	assert(overlap<0.11)
	print("peak ms ",ms," head ",fastest," cell ",worst," gap ",gap," overlaps ",close," history ",longest," hp ",pool.player.health," windups ",starts," attempts ",attempts)
	for c in pack:
		print(c.cells[0].position," ",c.brain.state," ",c.cells[0].sample.mode," ",c.blocked)
	assert(attempts.size()==pack.size() and pool.player.health<5000)
	assert(longest<340 and gap<0.15 and close==0 and fastest<15 and worst<22)
	print("PASS chain_load")
	quit()
