extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame
	var player = game.get_node("Player")
	player.max_health = 10000
	player.health = 10000
	for route in [[Vector3(12,0,0),Vector3.ZERO],[Vector3(-4,0,0),Vector3(-13,0,0)],[Vector3(-11,0,2),Vector3(-4,0,8)],[Vector3(4,0,0),Vector3(12,0,0)]]:
		player.position = route[1]+Vector3.UP*0.02
		var spider = game.get_node("Spawner").create(route[0])
		if route[0].x==4:
			spider.strike(0,12,Vector3.RIGHT)
		var states := {}
		var peak := 0.0
		var jump := 0.0
		for i in 1100:
			var last: Vector3 = spider.position
			await physics_frame
			jump = maxf(jump,last.distance_to(spider.position))
			peak = maxf(peak,spider.position.y)
			states[spider.state] = true
			if spider.position.distance_to(player.position+Vector3.UP*0.83)<1.6:
				break
		print(route,states, " peak ",peak," end ",spider.position," max step ",jump)
		assert(states.has("Ascent") and states.has("Descent") and jump<0.32)
		assert(spider.position.distance_to(player.position+Vector3.UP*0.83)<1.6)
		spider.queue_free()
		await physics_frame
	print("PASS climb")
	quit()
