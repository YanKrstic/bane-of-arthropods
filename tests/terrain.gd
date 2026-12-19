extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	seed(673)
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
		# Check the actual platform at the original deadline. Attack
		# timing otherwise randomizes the stance sampled on frame 290.
		assert(absf(spider.anchor.y-2.0)<0.01 and spider.anchor.z<-8.5)
		print(x," ",spider.position," anchor ",spider.anchor," state ",spider.attack.state," slope ",slope)
		assert(spider.position.y>2.6 and (slope or x==0))
		spider.queue_free()
		await physics_frame
	print("PASS terrain")
	quit()
