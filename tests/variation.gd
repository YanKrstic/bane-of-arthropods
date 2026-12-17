extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await physics_frame
	current_scene.get_node("Player").health = 5000
	var spawn = current_scene.get_node("Spawner")
	for k in [0.85,1.15]:
		var s = spawn.create(Vector3(12,0,0), k, 2.0-k)
		assert(s.scale.is_equal_approx(Vector3.ONE))
		assert(is_equal_approx(s.parts[-1].radius,0.51*k))
		assert(s.parts[-2].a.lerp(s.parts[-2].b,0.5).distance_to(s.abdomen.global_position)<0.001)
		assert(is_equal_approx(s.parts[0].radius,0.127*k))
		assert(is_equal_approx(s.legs[0].knee.distance_to(s.legs[0].hip),0.94*k))
		assert(is_equal_approx(s.clearance,0.83*k))
		var states := {}
		var planted := 0
		for i in 900:
			var foot: Vector3 = s.legs[0].foot
			await physics_frame
			if i==2:
				assert(is_equal_approx(s.motion.length(),3.6*(2-k)))
			if s.legs[0].planted and s.legs[0].foot == foot:
				planted += 1
			states[s.state]=true
			if s.position.x<2:
				break
		print(k, " ",states," ",s.position)
		assert(planted>30 and states.has("Ascent") and states.has("Descent") and s.position.x<2)
		s.queue_free()
		await physics_frame
		var player = current_scene.get_node("Player")
		for x in [-4,0,4]:
			player.position = Vector3(x,2.01,-11)
			s = spawn.create(Vector3(x,0,-2),k,1.0)
			s.cooldown = 10
			for i in 290:
				await physics_frame
			print("platform ",k," ",s.position)
			assert(s.anchor.y>1.96 and s.position.z < -8.5)
			s.queue_free()
			await physics_frame
		player.position = Vector3.ZERO
		s = spawn.create(Vector3(0,0,14),k,1.0)
		for i in 480:
			await physics_frame
		assert(s.position.z<2)
		s.queue_free()
		await physics_frame
	print("PASS variation")
	quit()
