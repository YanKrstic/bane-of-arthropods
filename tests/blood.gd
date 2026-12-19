extends "res://tests/controls.gd"

func run():
	seed(824)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(3)
	var blood = current_scene.get_node("Blood")
	blood.rng.seed = 32
	var pool = current_scene.get_node("Centipedes")
	var spawn = current_scene.get_node("Spawner")
	var c = pool.create(Vector3(3,0,3),Vector3.RIGHT,7)
	var target = c.cells[3]
	var sweep := preload("res://combat/sweep.gd").new()
	var a: Vector3 = target.position+Vector3.LEFT*0.2+Vector3.FORWARD*0.55
	var shift := Vector3.BACK*0.4
	var b := a+Vector3.RIGHT*0.4
	sweep.scan(pool.player.get_world_3d().direct_space_state,[target],a,a,b,a+shift,b+shift,0.025,2,true)
	assert(sweep.last_result=="Break" and get_node_count_in_group("centipedes")==2)
	assert(blood.drops.size()==31)
	var mean := Vector3.ZERO
	for d in blood.drops:
		assert(d.p==sweep.contact_point and d.color.g>d.color.r and d.color.g>d.color.b)
		mean += d.v
	assert(mean.normalized().dot(Vector3.BACK)>0.97 and mean.z>85)
	var start: Vector3 = blood.drops[0].p
	var initial: Vector3 = blood.drops[0].v
	await settle(5)
	var drop = blood.drops[0]
	assert(drop.v.y<initial.y and blood.multimesh.visible_instance_count==31)
	assert(drop.p.distance_to(start+initial*5/60.0+Vector3.DOWN*4.9*pow(5/60.0,2))<0.001)
	var s = spawn.create(Vector3(-3,0,0))
	var knee: Vector3 = s.legs[0].knee
	s.strike(0,4,Vector3.LEFT*4,knee)
	assert(blood.drops.size()==31)
	s.strike(0,12,Vector3.LEFT*12,knee)
	assert(blood.drops.size()==50 and blood.drops.back().p==knee)
	var waist: Vector3 = s.waist.global_position
	s.strike(-3,18,Vector3.LEFT*18,waist)
	assert(blood.drops.size()==82 and blood.drops.back().p==waist)
	assert(s.strike(-3,18,Vector3.LEFT*18,waist)=="Miss" and blood.drops.size()==82)
	blood.intensity = 0
	spawn.create(Vector3(4,0,1)).strike(-3,16,Vector3.RIGHT)
	assert(blood.drops.size()==82)
	blood.intensity = 1
	for i in 12:
		var spider = spawn.create(Vector3(4,0,0))
		for id in 8:
			spider.strike(id,13,Vector3.FORWARD*13)
	assert(get_node_count_in_group("debris")==spawn.debris_limit)
	assert(blood.drops.size()==blood.LIMIT)
	var peak := 0.0
	for i in 106:
		var start_time := Time.get_ticks_usec()
		await physics_frame
		if i>0:
			peak = maxf(peak,(Time.get_ticks_usec()-start_time)/1000.0)
	print("two fragments, full debris and droplet pools, peak ms after setup ",peak)
	assert(blood.drops.is_empty() and blood.multimesh.visible_instance_count==0)
	print("PASS blood")
	quit()
