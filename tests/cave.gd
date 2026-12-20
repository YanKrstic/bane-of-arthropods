extends "res://tests/controls.gd"

func run():
	seed(706)
	set_meta("cavern",true)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(4)
	var p = current_scene.get_node("Player")
	var pool = current_scene.get_node("Centipedes")
	var spawn = current_scene.get_node("Spawner")
	var space = p.get_world_3d().direct_space_state
	key(KEY_W,true)
	key(KEY_D,true)
	await settle(106)
	key(KEY_W,false)
	key(KEY_D,false)
	await settle(15)
	print("gallery arrival ",p.position)
	assert(p.position.y>1.99 and p.position.z< -8)
	pool.undulation = 0
	pool.speed_variation = 0
	pool.circle_chance = 0
	for route in ["east","west","gallery","apron"]:
		var at := Vector3(11,0,0)
		var goal := Vector3.ZERO
		match route:
			"west":
				at = Vector3(-11,0,0)
			"gallery":
				at = Vector3(0,0,-1)
				goal = Vector3(0,2,-10)
			"apron":
				at = Vector3(0,0,11.8)
		p.position = goal+Vector3.UP*0.01
		var s = spawn.create(at)
		s.cooldown = 30
		var high := 0.0
		var ascent := false
		var descent := false
		for i in 410:
			await physics_frame
			high = maxf(s.anchor.y,high)
			ascent = ascent or s.state=="Ascent"
			descent = descent or s.state=="Descent"
			assert(s.transform.is_finite() and s.legs.size()==8)
			if s.anchor.distance_to(goal)<1.52:
				break
		print("spider ",route," peak ",high," end ",s.anchor," ",s.state)
		assert(s.anchor.distance_to(goal)<1.55)
		if route in ["east","west"]:
			assert(ascent and descent and high>1.8)
		else:
			assert(high>(1.95 if route=="gallery" else 0.19))
		s.queue_free()
		await physics_frame
		var c = pool.create(at,(goal-at).slide(Vector3.UP).normalized(),4)
		c.set_physics_process(false)
		var mixed := false
		high = 0
		var error := 0.0
		for i in 360:
			c.advance(space,goal-c.trail[0].p,c.pace/60,1.0/60)
			c.animate(space,1.0/60)
			var front = c.cells[0]
			high = maxf(high,front.position.y)
			mixed = mixed or (front.sample.mode=="Up" and c.cells[3].sample.mode=="Floor")
			for j in range(1,4):
				error = maxf(error,absf(c.cells[j].position.distance_to(c.cells[j-1].position)-pool.spacing))
			if front.position.distance_to(goal+Vector3.UP*pool.clearance)<0.52:
				break
		print("chain ",route," peak ",high," end ",c.trail[0].p," spacing error ",error," ",mixed)
		assert(c.trail[0].p.distance_to(goal+Vector3.UP*pool.clearance)<0.55 and error<0.04)
		if route in ["east","west"]:
			assert(mixed and high>2.6)
		else:
			assert(high>(2.78 if route=="gallery" else 1.0))
		c.queue_free()
		await physics_frame
	print("PASS cave")
	quit()
