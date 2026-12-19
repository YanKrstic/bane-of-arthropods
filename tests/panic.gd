extends "res://tests/controls.gd"

func run():
	seed(680)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(4)
	var fire = current_scene.get_node("Fire")
	var pool = current_scene.get_node("Centipedes")
	var spawn = current_scene.get_node("Spawner")
	fire.rng.seed = 11
	fire.contact_chance = 0
	fire.spread_chance = 0
	pool.circle_chance = 0
	pool.undulation = 0
	var c = pool.create(Vector3(0,0,5.8),Vector3.FORWARD,5)
	var s = spawn.create(Vector3(5.7,0,0))
	fire.radius = 1.42
	fire.ignite_area(Vector3(0,0,3))
	fire.ignite_area(Vector3(3,0,0))
	await settle(13)
	assert(c.reaction.avoiding and s.reaction.avoiding)
	assert(absf(c.cells[0].position.x)>0.1 and absf(s.anchor.z)>0.35)
	c.queue_free()
	s.queue_free()
	fire.patches.clear()
	await settle(3)
	c = pool.create(Vector3(0,0,2.5),Vector3.FORWARD,4)
	s = spawn.create(Vector3(3,0,0))
	s.cooldown = 0
	await settle(4)
	assert(s.attack.state=="Wind-up" and c.brain.state=="Windup")
	for mesh in [c.cells[0].shell,s.thorax]:
		fire.parts[mesh.get_instance_id()].duration = 1.5
		fire.apply_heat(mesh,4)
	await settle(8)
	assert(s.reaction.panic and c.brain.state=="Panic")
	assert(s.attack.state=="Pursuit" and c.motion.length()>c.pace and s.motion.length()>s.pace)
	var initial: Vector3 = s.motion
	await settle(37)
	assert(s.motion.distance_to(initial)>0.2 and pool.player.health==100)
	assert(c.cells[0].transform.is_finite() and s.transform.is_finite())
	await settle(60)
	assert(not fire.burning and not s.reaction.panic and c.brain.state!="Panic")
	assert(s.legs.size()==8 and c.cells.size()==4)
	print("PASS panic")
	quit()
