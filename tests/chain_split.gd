extends "res://tests/controls.gd"

func run():
	seed(194)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(3)
	var pool = current_scene.get_node("Centipedes")
	pool.undulation = 0
	pool.circle_chance = 0
	pool.retreat_chance = 0
	var c = pool.create(Vector3(10.6,0,0),Vector3.LEFT,7)
	# Add a second subject in the open to check the 4+5 split.
	var flat = pool.create(Vector3(4,0,4),Vector3.RIGHT,10)
	var original: Array = flat.cells.duplicate()
	var target = original[4]
	assert(target.strike(target.uid,6,Vector3.RIGHT*6)=="Body")
	assert(target.recoil.length()>0 and flat.cells.size()==10)
	var rear = original[5]
	var pose: Transform3D = rear.global_transform
	var foot: Vector3 = rear.legs[1].foot
	assert(is_equal_approx(pool.break_speed,12.24))
	assert(target.strike(target.uid,12,Vector3.LEFT*12)=="Body")
	assert(target.strike(target.uid,12.3,Vector3.LEFT*12.3)=="Break")
	assert(not target.parts and not target.is_in_group("damageable"))
	assert(rear.global_transform.is_equal_approx(pose) and rear.legs[1].foot==foot)
	assert(rear.head and rear.get_parent()!=flat and rear.get_parent().cells.size()==5)
	assert(flat.cells.size()==4 and flat.cells[0]==original[0])
	rear.strike(rear.uid,13,Vector3.RIGHT)
	assert(original[6].head and original[6].get_parent().cells.size()==4)
	original[7].strike(original[7].uid,14,Vector3.RIGHT)
	assert(get_node_count_in_group("cells")==11 and get_node_count_in_group("debris")==6)
	assert(get_node_count_in_group("damageable")==11)
	flat.queue_free()
	await physics_frame
	# Cut the leader while the next head is climbing.
	for i in 110:
		if c.cells[1].sample.mode=="Up":
			break
		await physics_frame
	var next = c.cells[1]
	assert(next.sample.mode=="Up" and c.cells.back().sample.mode=="Floor")
	var at: Vector3 = next.position
	c.cells[0].strike(c.cells[0].uid,14,Vector3.DOWN)
	assert(next.head and next.position==at and next.sample.mode=="Up")
	await settle(44)
	assert(next.growth>0.4 and next.growth<0.6 and next.position.y>at.y)
	await settle(64)
	assert(next.position.y>2.7 and next.get_parent().cells.size()==6)
	# Sweep across a middle cell and into its newly promoted neighbor
	# within one tick. The second contact must use the reduced speed.
	var line = pool.create(Vector3(3,0,2),Vector3.RIGHT,9)
	line.set_physics_process(false)
	var victim = line.cells[4]
	var successor = line.cells[5]
	var sweep := preload("res://combat/sweep.gd").new()
	var targets := get_nodes_in_group("damageable")
	var space = pool.player.get_world_3d().direct_space_state
	var a: Vector3 = victim.position+Vector3.BACK*0.75+Vector3.RIGHT*0.35
	var b := a+Vector3.FORWARD*0.1
	var offset := Vector3(-1.46,0,-0.98)
	sweep.scan(space,targets,a,a,b,a+offset,b+offset,offset.length()/15.6,2,true)
	print("transfer ",sweep.events)
	assert(sweep.events.size()==2 and sweep.events[0].result=="Break" and sweep.events[1].result=="Body")
	assert(successor.head and successor.recoil.length()>0)
	assert(sweep.events[1].strength<pool.break_speed and sweep.retained<0.5)
	print("PASS chain_split")
	quit()
