extends "res://tests/controls.gd"

func run():
	seed(231)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(3)
	var spawn = current_scene.get_node("Spawner")
	var player = spawn.player
	var blood = current_scene.get_node("Blood")
	for mode in ["small","dodge","four","three","lost","heavy"]:
		player.health = 100
		player.position = Vector3.ZERO
		var k := 0.85 if mode=="small" else (1.15 if mode=="four" else 1.0)
		var s = spawn.create(Vector3(3.4 if mode=="heavy" else 0.32+0.96*k,0,0),k)
		s.cooldown = 0
		if mode in ["four","three"]:
			for id in [0,1,2,3]:
				s.strike(id,12,Vector3.LEFT)
			if mode=="three":
				s.strike(4,12,Vector3.LEFT)
		var widest := 0.0
		var closed := false
		var active := false
		var received := false
		for i in 46:
			await physics_frame
			widest = maxf(widest,s.mouth.opening)
			if s.attack.state in ["Bite wind-up","Wind-up"]:
				assert(player.health==100)
			if s.attack.state in ["Bite","Pounce"]:
				if not active and mode=="dodge":
					player.position.z = 2
				if not active and mode=="lost":
					for id in 6:
						s.strike(id,12,Vector3.LEFT)
				active = true
			closed = closed or (active and s.mouth.opening<0.05)
			if player.health<100 and not received:
				var red: Array = blood.drops.filter(func(d): return d.color.r>d.color.g)
				assert(red.size()==(19 if mode=="heavy" else 17))
				received = true
			if active and s.attack.state=="Pursuit":
				break
		print(mode," health ",player.health," opening ",widest)
		assert(widest>0.95 and closed)
		if mode in ["lost","dodge"]:
			assert(player.health==100 and blood.drops.all(func(d): return d.color.r<d.color.g))
		else:
			assert(player.health==(88 if mode=="heavy" else 94))
		s.queue_free()
		await settle(104)
	print("PASS bite")
	quit()
