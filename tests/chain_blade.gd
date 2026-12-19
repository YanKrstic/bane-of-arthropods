extends "res://tests/controls.gd"

func run():
	seed(189)
	root.size = Vector2i(1280,720)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(6)
	var pool = current_scene.get_node("Centipedes")
	var player = pool.player
	var sword = player.get_node("Sword")
	player.rotation.y = 0
	grip(true)
	aim(sword,0,0.6)
	await settle()
	var c = pool.create(Vector3(0.245+7*pool.spacing,0,-2.63),Vector3.RIGHT,8)
	c.set_physics_process(false)
	var tail = c.cells.back()
	assert(c.cells[0].position.distance_to(sword.previous[0])>5)
	aim(sword,0,2.4)
	var events := []
	for i in 8:
		await physics_frame
		events.append_array(sword.sweep.events)
	print("tail ",events)
	assert(events.size()==1 and events[0].result=="Break" and events[0].loss>0.4)
	assert(c.cells.size()==7 and tail.parts.is_empty())
	var blood = current_scene.get_node("Blood")
	assert(blood.drops.size()==roundi(14+0.42*events[0].strength))
	assert(blood.traces.marks.any(func(m): return m.part==sword.blade))
	for drop in blood.drops:
		assert(drop.p.distance_to(sword.sweep.contact_point)<0.7)
	grip(false)
	key(KEY_G,true)
	key(KEY_G,false)
	await settle(3)
	assert(get_node_count_in_group("spiders")==1 and get_node_count_in_group("damageable")==8)
	key(KEY_R,true)
	key(KEY_R,false)
	await scene_changed
	assert(current_scene.get_node("Blood").drops.is_empty())
	for group in ["damageable","spiders","centipedes","cells","debris"]:
		assert(get_node_count_in_group(group)==0)
	print("PASS chain_blade")
	quit()
