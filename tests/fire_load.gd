extends "res://tests/controls.gd"

func run():
	seed(627)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(3)
	var fire = current_scene.get_node("Fire")
	fire.rng.seed = 64
	fire.player.health = 5000
	var pool = current_scene.get_node("Centipedes")
	var spawn = current_scene.get_node("Spawner")
	for i in 4:
		var c = pool.create(Vector3(3,0,1.9+i*1.48),Vector3.RIGHT,12)
		for j in [1,4,8,10]:
			fire.apply_heat(c.cells[j].shell,4)
	for i in 8:
		var s = spawn.create(Vector3(-5+i*1.45,0,-1.6))
		fire.apply_heat(s.waist if i%2 else s.legs[0].joint,4)
	for i in 7:
		fire.ignite_area(Vector3(-4+1.35*i,0,0))
	assert(fire.patches.size()==fire.patch_limit)
	var peak := 0.0
	var count := 0
	var elapsed := 0.0
	for i in 340:
		var before := Time.get_ticks_usec()
		await physics_frame
		var ms := (Time.get_ticks_usec()-before)/1000.0
		elapsed += ms
		peak = maxf(peak,ms)
		count = maxi(count,fire.burning.size())
		for batch in [fire.effects.flames,fire.effects.smoke,fire.effects.sparks]:
			assert(batch.visible_instance_count<=batch.instance_count)
		assert(fire.effects.lights.size()<=2 and get_node_count_in_group("cells")<=48)
		assert(get_node_count_in_group("debris")<=spawn.debris_limit)
	print("peak burning ",count," ms ",peak," mean ",elapsed/340," debris ",get_node_count_in_group("debris"))
	assert(count>35 and get_node_count_in_group("cells")<48 and get_node_count_in_group("debris")>0)
	print("PASS fire_load")
	quit()
