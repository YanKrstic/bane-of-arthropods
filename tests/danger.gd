extends "res://tests/controls.gd"

func run():
	seed(515)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(4)
	var p = current_scene.get_node("Player")
	var spawn = current_scene.get_node("Spawner")
	# Run laterally through preparation. Reverse after takeoff on the
	# second pass and check that the attacker cannot track in flight.
	for dodge in [false,true]:
		p.position = Vector3(-1.4,0,1)
		p.velocity = Vector3.ZERO
		p.health = 100
		key(KEY_S,true)
		key(KEY_D,true)
		await settle(12)
		var s = spawn.create(p.position+Vector3(0,0,4.23))
		s.cooldown = 0
		for i in 25:
			await physics_frame
			if s.attack.state=="Pounce":
				break
		assert(s.attack.state=="Pounce" and p.health==100)
		var end: Vector3 = s.attack.destination
		var reach: float = s.attack.origin.distance_to(end)
		print("moving lead ",end-p.position," length ",reach," flight ",s.attack.duration)
		assert(reach>3.6 and reach/s.attack.duration>10.9 and end.x>p.position.x+0.9)
		if dodge:
			key(KEY_S,false)
			key(KEY_D,false)
			key(KEY_W,true)
			key(KEY_A,true)
		for i in 32:
			await physics_frame
			assert(end==s.attack.destination)
			if s.attack.state=="Landing":
				break
		print("dodge ",dodge," player ",p.position," landing ",s.position," health ",p.health)
		assert(s.attack.state=="Landing" and p.health==(100 if dodge else 88))
		for code in [KEY_S,KEY_D,KEY_W,KEY_A]:
			key(code,false)
		s.queue_free()
		await physics_frame
	p.position = Vector3.ZERO
	p.velocity = Vector3.ZERO
	await settle(3)
	for keep in [[0,1,2,3,4,5],[0,3,4,7],[0,3,6],[1,3,5,7],[0,2,6],[0,7]]:
		p.health = 100
		var s = spawn.create(Vector3(5.6,0,0))
		for id in 8:
			if not keep.has(id):
				s.strike(id,10,Vector3.RIGHT)
		var start: Vector3 = s.anchor
		await settle(12)
		var ratio: float = s.anchor.distance_to(start)/(3.6*0.2)
		print("support ",keep," ratio ",ratio)
		assert(absf(ratio-{6:0.95,4:0.8,3:0.65,2:0.19}[keep.size()])<0.01)
		if keep.size()==2:
			assert(s.attack.state=="Crawl" and not s.attack.available(s))
		else:
			var launched := false
			for i in 190:
				await physics_frame
				launched = launched or s.attack.state=="Pounce"
				if p.health<100:
					break
			print("support ",keep," lunge ",s.attack.lunge," health ",p.health)
			assert(launched and p.health==88)
			assert(s.attack.lunge==(keep==[1,3,5,7] or keep==[0,2,6]))
		s.queue_free()
		await physics_frame
	print("PASS danger")
	quit()
