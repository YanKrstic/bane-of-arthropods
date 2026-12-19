extends "res://tests/controls.gd"

func run():
	seed(673)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(3)
	var pool = current_scene.get_node("Centipedes")
	for count in [6,12]:
		pool.minimum_cells = count
		pool.maximum_cells = count
		key(KEY_F,true)
		key(KEY_F,false)
		await settle(2)
		assert(get_node_count_in_group("centipedes")==1)
		var c = get_first_node_in_group("centipedes")
		assert(c.cells.size()==count and c.cells[0].claws.size()==2)
		for i in count:
			assert(c.cells[i].position.distance_to(pool.player.position)>4)
		pool.cell_budget = count
		assert(pool.spawn()==null)
		c.queue_free()
		await physics_frame
		pool.cell_budget = 48
	print("PASS spawn_chain")
	quit()
