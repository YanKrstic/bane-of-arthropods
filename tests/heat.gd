extends "res://tests/controls.gd"

func run():
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(4)
	var fire = current_scene.get_node("Fire")
	var space = fire.player.get_world_3d().direct_space_state
	fire.spread_chance = 1
	fire.contact_chance = 1
	var s = current_scene.get_node("Spawner").create(Vector3(3,0,0))
	s.set_physics_process(false)
	var leg = s.legs[0]
	var knee = fire.parts[leg.joint.get_instance_id()]
	var lower = fire.parts[leg.lower.get_instance_id()]
	fire.apply_heat(leg.joint,4)
	fire.simulate(space)
	assert(fire.burning==[knee] and lower.heat==0)
	for i in 8:
		fire.simulate(space)
	assert(lower.remaining>0 and fire.burning.size()==3)
	var original: float = knee.remaining
	for i in 26:
		fire.simulate(space)
	assert(leg.get_parent() is RigidBody3D and s.legs.size()==7 and knee.remaining>0 and knee.remaining<original)
	for i in 18:
		fire.simulate(space)
	assert(knee.remaining==0 and knee.spent and knee.charred>0.9 and leg.joint.material_override.albedo_color!=knee.original)
	fire.spread_chance = 0
	var pool = current_scene.get_node("Centipedes")
	var c = pool.create(Vector3(3,0,4),Vector3.RIGHT,7)
	var victim = c.cells[3]
	var rear = c.cells[4]
	var part = fire.parts[victim.shell.get_instance_id()]
	fire.apply_heat(victim.shell,4)
	for i in 42:
		fire.simulate(space)
	assert(c.cells.size()==3 and rear.head and rear.growth==0 and rear.get_parent().cells.size()==3)
	assert(victim.get_parent() is RigidBody3D and part.remaining>0)
	var fresh = current_scene.get_node("Spawner").create(Vector3(-4,0,0))
	var bridge = fresh.waist
	fire.apply_heat(bridge,4)
	for i in 45:
		fire.simulate(space)
	assert(fresh.is_queued_for_deletion() and bridge.get_parent() is RigidBody3D)
	assert(fire.parts[bridge.get_instance_id()].remaining>0)
	print("PASS heat")
	quit()
