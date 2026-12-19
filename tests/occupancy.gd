extends "res://tests/controls.gd"

func run():
	seed(921)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(3)
	var spawn = current_scene.get_node("Spawner")
	var pool = current_scene.get_node("Centipedes")
	var occ = current_scene.get_node("Occupancy")
	var player = spawn.player
	var blood = current_scene.get_node("Blood")
	var s = spawn.create(Vector3(3.8,0,0))
	var c = pool.create(Vector3(-3,0,3),Vector3.LEFT,7)
	c.set_physics_process(false)
	var rear: Vector3 = s.abdomen.global_position
	assert(occ.blocked(c,rear,rear,0.1))
	assert(not occ.blocked(c,rear+Vector3.UP*2,rear+Vector3.UP*2,0.1))
	var expected: Vector3 = c.cells[6].position
	assert(occ.blocked(s,expected,expected,0.1))
	var reserved := Vector3(-2,0.82,0)
	occ.reserve(c,reserved)
	assert(occ.blocked(s,reserved,reserved,0.4) and not occ.blocked(s,reserved,reserved,0.1,false))
	occ.release(c)
	# Move a new obstacle into an already committed leap.
	s.cooldown = 0
	for i in 25:
		await physics_frame
		if s.attack.state=="Pounce":
			break
	assert(s.attack.state=="Pounce" and occ.bodies[s][0].reserved.is_finite())
	var obstacle = pool.create(Vector3(1.65,0,0),Vector3.FORWARD,3)
	obstacle.set_physics_process(false)
	await settle(21)
	assert(not s.attack.hit and player.health==100 and blood.drops.is_empty())
	assert(s.position.x>2.4 and not occ.bodies[s][0].reserved.is_finite())
	assert(preload("res://tests/spacing.gd").depth(current_scene)<0.05)
	s.queue_free()
	obstacle.queue_free()
	await physics_frame
	# Live transfer retains exactly one volume per surviving cell.
	var middle = c.cells[3]
	middle.strike(middle.uid,14,Vector3.LEFT)
	assert(occ.volumes.size()==6 and occ.bodies.size()==2)
	assert(occ.blocked(c,expected,expected,0.1))
	c.set_physics_process(true)
	await settle(95)
	assert(preload("res://tests/spacing.gd").depth(current_scene)<0.1)
	key(KEY_R,true)
	key(KEY_R,false)
	await scene_changed
	await settle(4)
	occ = current_scene.get_node("Occupancy")
	assert(occ.volumes.is_empty() and current_scene.get_node("Blood").stains.marks.is_empty())
	# A thin wall across the closing arc must suppress a bite.
	s = current_scene.get_node("Spawner").create(Vector3(1.3,0,0))
	s.cooldown = 0
	await settle(4)
	assert(s.attack.state=="Bite wind-up")
	current_scene.block(Vector3(0.58,1,0),Vector3(0.08,2,1.5))
	await settle(20)
	assert(s.player.health==100 and current_scene.get_node("Blood").drops.is_empty())
	print("PASS occupancy")
	quit()
