extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame
	var player = game.get_node("Player")
	for x in [-4,0,4]:
		player.position = Vector3(x,2.01,-11)
		var spider = game.get_node("Spawner").create(Vector3(x,0,-2))
		var slope := false
		for i in 290:
			await physics_frame
			slope = slope or spider.basis.y.y<0.98
		print(x," ",spider.position)
		assert(spider.position.y>2.6 and (slope or x==0))
		spider.queue_free()
		await physics_frame
	print("PASS terrain")
	quit()
