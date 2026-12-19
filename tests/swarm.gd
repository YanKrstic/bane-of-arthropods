extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	seed(73)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await physics_frame
	await physics_frame
	var spawner = current_scene.get_node("Spawner")
	var player = current_scene.get_node("Player")
	player.health = 5000
	for i in 30:
		spawner.spawn()
		await physics_frame
	var count := get_nodes_in_group("spiders").size()
	print("spawned ",count)
	assert(count==spawner.limit and spawner.spawn()==null)
	var traits := {}
	var profiles := {}
	for spider in get_nodes_in_group("spiders"):
		profiles[spider.profile] = true
		traits[spider.get_instance_id()] = spider.aggression
	assert(profiles.size()==3)
	assert(traits.values().min()<0.5 and traits.values().max()>0.7)
	var max_dist := 0.0
	var max_leg := 0.0
	var worst_dt := 0.0
	var overlap := 0.0
	for i in 580:
		if i%4==0:
			overlap = maxf(overlap,preload("res://tests/spacing.gd").depth(current_scene))
		var t := Time.get_ticks_usec()
		await physics_frame
		worst_dt = maxf(worst_dt,(Time.get_ticks_usec()-t)/1000.0)
		for s in get_nodes_in_group("spiders"):
			assert(s.aggression==traits[s.get_instance_id()])
			assert(s.position.is_finite() and s.position.y>0 and s.position.y<5)
			for leg in s.legs:
				max_leg = maxf(max_leg,leg.hip.distance_to(leg.foot))
	for s in get_nodes_in_group("spiders"):
		max_dist = maxf(max_dist,s.position.length())
		print(s.position," ",s.state)
	print("max overlap ",overlap)
	assert(overlap<0.11)
	print("health ",player.health," max leg ",max_leg," worst ms ",worst_dt)
	assert(player.health<5000 and max_dist<6)
	print("PASS swarm")
	quit()
