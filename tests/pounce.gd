extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	seed(482)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await physics_frame
	var spawn = current_scene.get_node("Spawner")
	var player = current_scene.get_node("Player")
	var healthy_takeoff := 0
	for mode in ["hit","dodge","injured","interrupt"]:
		player.position = Vector3.ZERO
		player.health = 100
		var s = spawn.create(Vector3(4.35,0,0))
		s.attack.timing = 1
		if mode=="injured":
			s.strike(0,10,Vector3.RIGHT)
			s.strike(3,10,Vector3.RIGHT)
		var states := {}
		var lowest := 1.0
		var peak := 0.0
		var takeoff := -1
		for i in 105:
			var prior: Vector3 = s.position
			await physics_frame
			assert(s.position.distance_to(prior)<0.24)
			var phase: String = s.attack.state
			states[phase] = true
			if phase=="Wind-up":
				lowest = minf(lowest,s.position.y)
				assert(player.health==100)
				if mode=="interrupt":
					for id in 7:
						s.strike(id,14,Vector3.LEFT)
			if phase=="Pounce":
				if takeoff<0:
					takeoff = i
					if mode=="dodge":
						player.position = Vector3(0,0,3)
				peak = maxf(peak,s.position.y)
				for leg in s.legs:
					assert(not leg.planted)
			if phase=="Pursuit" and states.has("Recovery"):
				break
		print(mode," ",states, " wind-up end ", takeoff, " height ",lowest," to ",peak)
		if mode=="interrupt":
			assert(states.has("Incapacitated") and not states.has("Pounce") and player.health==100)
		else:
			assert(states.has("Wind-up") and states.has("Landing") and states.has("Recovery"))
			assert(lowest < 0.65 and peak > 1.0)
			assert(player.health == (100 if mode=="dodge" else 88))
			if mode=="hit":
				healthy_takeoff = takeoff
				assert(takeoff>=15 and takeoff<20)
				assert(s.attack.destination.distance_to(s.attack.origin)>3.2)
			if mode=="injured":
				assert(takeoff>healthy_takeoff and s.attack.strength<1)
		s.queue_free()
		await physics_frame
	var close = spawn.create(Vector3(1.6,0,0))
	# Launch outside bite range before pursuit closes the gap.
	close.cooldown = 0
	for i in 35:
		await physics_frame
		if close.attack.state=="Pounce":
			break
	assert(close.attack.state=="Pounce" and close.attack.duration>=0.11 and close.attack.duration<0.14)
	close.queue_free()
	await physics_frame
	player.position=Vector3(6,0,0)
	var blocked = spawn.create(Vector3(9.95,0,0))
	blocked.attack_range = 5
	for i in 25:
		await physics_frame
		assert(blocked.attack.state=="Pursuit")
	print("PASS pounce")
	quit()
