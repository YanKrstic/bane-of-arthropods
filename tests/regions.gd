extends SceneTree

const Damage = preload("res://spider/damage.gd")
var sweep := preload("res://combat/sweep.gd").new()

func cross_section(s, z: float, speed: float):
	var center: Vector3 = s.to_global(Vector3(0,0.12,z))
	var a := center + Vector3.FORWARD * 0.009
	var b := center + Vector3.BACK * 0.009
	var shift := Vector3.RIGHT * 0.065
	sweep.contacts.clear()
	sweep.scan(s.get_world_3d().direct_space_state, [s], a, a-shift, b-shift, a+shift, b+shift, 0.13/speed, 2, true)

	print("region ", z, " ", sweep.last_region, " ", sweep.last_result, " ", s.recoil)

func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await physics_frame
	var spawn = current_scene.get_node("Spawner")
	var spider = spawn.create(Vector3(0,0,-3))
	assert(spider.parts.size() == 19 and spider.body_sever_speed > 1.5*spider.sever_speed)
	cross_section(spider, 0, 18)
	assert(spider.recoil.length() > 0 and sweep.last_region == "Front")
	assert(not spider.is_queued_for_deletion())
	cross_section(spider, 0.615, 11)
	assert(sweep.last_result == "Glance" and spider.legs.size() == 8)
	cross_section(spider, 0.615, 17)
	assert(sweep.last_result == "Split" and spider.is_queued_for_deletion())
	await physics_frame
	assert(spawn.get_child_count()==2 and get_nodes_in_group("spiders").is_empty())
	spider = spawn.create(Vector3(0,0,-3))
	cross_section(spider, Damage.ABDOMEN.z, 6)
	assert(sweep.last_region == "Abdomen" and spider.recoil.length() > 0)
	# Hold one blade across both shells. Only one shell can react per contact.
	spider.recoil = Vector3.ZERO
	var front: Vector3 = spider.position
	var back: Vector3 = spider.abdomen.global_position
	sweep.contacts.clear()
	sweep.scan(spider.get_world_3d().direct_space_state, [spider], front,
		front-Vector3.RIGHT*0.1, back-Vector3.RIGHT*0.1, front, back, 0.02, 2, true)
	assert(sweep.events.filter(func(e): return e.result == "Body").size() == 1)
	spider.queue_free()
	await physics_frame
	var light_exit := 0.0
	var light_recoil := 0.0
	for k in [0.85,1.15]:
		spider = spawn.create(Vector3(0,0,-3),k)
		cross_section(spider, 0, 10)
		assert(sweep.retained < 0.48 and sweep.pressure(Vector3.RIGHT,Vector3.RIGHT)>1)
		assert(sweep.pressure(Vector3.LEFT,Vector3.LEFT)==0)
		if k<1:
			light_exit = sweep.exit_speed
			light_recoil = spider.recoil.length()
		else:
			assert(sweep.exit_speed < light_exit and spider.recoil.length() < light_recoil)
		spider.queue_free()
		await physics_frame
	print("PASS regions")
	quit()
