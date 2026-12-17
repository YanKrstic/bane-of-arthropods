extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	seed(1303)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await physics_frame
	var spawn = current_scene.get_node("Spawner")
	var player = current_scene.get_node("Player")
	for cautious in [false,true]:
		var s = spawn.create(Vector3(2.4,0,0))
		s.aggression = 0 if cautious else 1
		s.retreat_chance = 1 if cautious else 0
		s.cooldown = 0
		await physics_frame
		assert(s.attack.state=="Wind-up")
		s.strike(0,12,Vector3.RIGHT)
		if cautious:
			assert(s.behavior.state=="Stagger" and s.attack.state=="Pursuit")
			var furthest := 0.0
			var backed := false
			var resumed := false
			for i in 125:
				await physics_frame
				if s.behavior.state=="Retreat":
					assert(s.attack.state=="Pursuit" and s.basis.z.x>0.8)
					assert(s.parts.has(2))
					backed = true
					furthest = maxf(furthest,s.anchor.x)
				elif backed and s.motion.x<0:
					resumed = true
					break
			print("retreat max ",furthest)
			assert(backed and resumed and furthest>2.8 and player.health==100)
		else:
			assert(s.attack.state=="Wind-up" and s.behavior.state=="Pursuit")
		s.queue_free()
		await physics_frame
	# Same shell strike. Only the light spider loses its wind-up.
	for k in [0.85,1.15]:
		var s = spawn.create(Vector3(2,0,0),k)
		s.cooldown = 0
		await physics_frame
		assert(s.attack.state=="Wind-up")
		s.strike(-1,16,Vector3.RIGHT*16)
		assert((s.behavior.state=="Stagger") == (k<1))
		assert((s.attack.state=="Wind-up") == (k>1))
		s.queue_free()
		await physics_frame
	var edge = spawn.create(Vector3(6.15,2,-11))
	assert(not edge.behavior.safe(edge,Vector3.RIGHT))
	edge.queue_free()
	await physics_frame
	var flanker = spawn.create(Vector3(3,0,0))
	flanker.circle_chance = 1
	await physics_frame
	assert(flanker.behavior.state=="Circle" and absf(flanker.motion.z)>1)
	var heading: float = signf(flanker.motion.z)
	for i in 12:
		await physics_frame
		assert(signf(flanker.motion.z)==heading)
	flanker.queue_free()
	await physics_frame
	var wall = spawn.create(Vector3(4.65,0,0))
	assert(not wall.behavior.safe(wall,Vector3.RIGHT))
	wall.queue_free()
	await physics_frame
	for lost in [1,4,6]:
		var s = spawn.create(Vector3(2.5,0,0))
		s.aggression = 0
		s.retreat_chance = 1
		s.cooldown = 0
		player.health = 100
		for i in 32:
			await physics_frame
			if s.attack.state=="Pounce":
				break
		assert(s.attack.state=="Pounce")
		var target: Vector3 = s.attack.destination
		for id in lost:
			s.strike(id,12,Vector3.RIGHT)
		assert(s.attack.state=="Pounce" and s.behavior.state=="Pursuit")
		for i in 32:
			await physics_frame
			if s.attack.state!="Pounce":
				break
		assert(s.anchor.distance_to(target)<0.001)
		if lost>=4:
			assert(player.health==100)
		else:
			assert(player.health==88)
		if lost==6:
			assert(s.attack.state=="Crawl" and s.parts.has(12))
			assert(s.strike(6,12,Vector3.RIGHT)=="Sever" and s.state=="Down")
		else:
			for i in 85:
				await physics_frame
				if s.behavior.state=="Retreat":
					break
			assert(s.behavior.state=="Retreat")
		s.queue_free()
		await physics_frame
	# Two converging launches cannot land in the same space.
	var first = spawn.create(Vector3(2.5,0,0))
	var second = spawn.create(Vector3(1.77,0,1.77))
	for s in [first,second]:
		s.cooldown = 0
		s.attack.timing = 1
	for i in 19:
		await physics_frame
	assert(first.attack.state=="Pounce" and second.attack.state=="Recovery")
	assert(not second.attack.hit)
	print("PASS behavior")
	quit()
