extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	seed(712)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await physics_frame
	var spawner = current_scene.get_node("Spawner")
	var player = current_scene.get_node("Player")
	player.position = Vector3(0,0,1.6)
	player.health = 500
	player.set_combat(true)
	player.rotation.y = -PI/2
	for profile in ["Aggressive","Cautious","Flanker"]:
		spawner.profile_weights = {"Aggressive":Vector3.RIGHT,"Cautious":Vector3.UP,"Flanker":Vector3.BACK}[profile]
		var s = spawner.create(player.position+Vector3.RIGHT*2.5,1,1,true)
		assert(s.profile==profile)
		s.cooldown = 0
		await physics_frame
		if profile=="Flanker":
			assert(s.behavior.state=="Circle" and absf(s.motion.z)>1)
		else:
			assert(s.attack.state=="Wind-up")
			s.strike(0,12,Vector3.RIGHT)
		var landed := 0
		var seen := []
		var farthest := 0.0
		var arc := 0.0
		var start := player.position as Vector3
		var launch := -1
		var side := 0.0
		for i in 360:
			var state: String = s.behavior.state
			if not seen.has(state):
				seen.append(state)
			if state=="Retreat":
				assert((s.anchor-player.position).normalized().dot(s.basis.z)>0.8)
				farthest = maxf(farthest,s.anchor.distance_to(player.position))
			if state=="Circle":
				arc = maxf(arc,s.behavior.arc)
				if landed==0:
					side = s.behavior.side
			if s.attack.state=="Pounce" and launch<0:
				launch = i
				if profile=="Flanker":
					assert((s.anchor-player.position).angle_to(-player.basis.z)>deg_to_rad(78))
					player.position += Vector3.RIGHT*3.0
			if s.attack.state=="Landing":
				landed += 1
				if profile!="Flanker":
					assert(s.attack.hit)
					break
				assert(not s.attack.hit)
			if landed>0 and state=="Circle":
				assert(s.behavior.side==-side)
				break
			await physics_frame
		print(profile," ",seen," launch ",launch," retreat ",farthest," arc ",rad_to_deg(arc))
		assert(landed>0)
		match profile:
			"Aggressive":
				assert(launch<15 and seen==["Pursuit"])
			"Cautious":
				assert(seen==["Stagger","Retreat","Circle","Pursuit"])
				assert(farthest>3.2 and arc>0.85)
			"Flanker":
				assert(launch>60 and arc>1.2 and s.behavior.state=="Circle")
		s.queue_free()
		player.position = start
		await physics_frame
	print("PASS profiles")
	quit()
