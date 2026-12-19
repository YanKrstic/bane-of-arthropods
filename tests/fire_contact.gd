extends "res://tests/controls.gd"

func run():
	seed(66)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(3)
	var fire = current_scene.get_node("Fire")
	var pool = current_scene.get_node("Centipedes")
	var spawn = current_scene.get_node("Spawner")
	var space = pool.player.get_world_3d().direct_space_state
	fire.contact_chance = 1
	fire.spread_chance = 0
	fire.intensity = 0
	var c = pool.create(Vector3(3,0,1),Vector3.RIGHT,4)
	var s = spawn.create(Vector3(3.76,0,1))
	c.set_physics_process(false)
	s.set_physics_process(false)
	var head = c.cells[0]
	fire.apply_heat(head.shell,4)
	for i in 11:
		fire.simulate(space)
	assert(fire.alight(c) and fire.alight(s))
	assert(fire.parts[s.thorax.get_instance_id()].remaining>0)
	assert(fire.parts[s.abdomen.get_instance_id()].remaining==0)
	var next = c.cells[1]
	fire.apply_heat(next.shell,4)
	fire.simulate(space)
	head.strike(head.uid,15,Vector3.RIGHT)
	assert(fire.alight(next.get_parent()) and fire.alight(head.get_parent()))
	pool.player.position = head.global_position.slide(Vector3.UP)+Vector3.BACK*0.55
	for i in 5:
		fire.simulate(space)
	assert(fire.player_part.remaining>0)
	# Equal spacing across a thin terrain barrier must not transmit heat.
	var a = pool.create(Vector3(-4,0,1),Vector3.RIGHT,4)
	var b = spawn.create(Vector3(-3.24,0,1))
	a.set_physics_process(false)
	b.set_physics_process(false)
	current_scene.block(Vector3(-3.6,1,1),Vector3(0.08,2,3))
	await settle(2)
	fire.apply_heat(a.cells[0].shell,4)
	for i in 11:
		fire.simulate(space)
	assert(fire.alight(a) and fire.parts[b.thorax.get_instance_id()].remaining==0)
	assert(fire.effects.flames.visible_instance_count==0)
	fire.ignite_area(Vector3(-4,0,1))
	for sample in fire.patches.back().samples:
		assert(sample.p.x< -3.6)
	for i in 7:
		fire.simulate(space)
	assert(fire.parts[b.thorax.get_instance_id()].remaining==0)
	print("PASS fire_contact")
	quit()
