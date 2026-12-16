extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame
	var spider = game.get_node("Spawner").create(Vector3(5,0,0))
	var planted := 0
	var steps := 0
	for i in 90:
		var foot: Vector3 = spider.legs[0].foot
		await physics_frame
		if foot == spider.legs[0].foot:
			planted += 1
		else:
			steps += 1
	assert(spider.position.x<3 and planted>10 and steps>10)
	assert(game.get_node("Spawner").spawn()!=null)
	print("PASS gait ",planted," planted frames ",steps," moving")
	quit()
