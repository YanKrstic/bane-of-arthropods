extends "res://tests/controls.gd"

func run():
	seed(94)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(3)
	var pool = current_scene.get_node("Centipedes")
	var c = pool.create(Vector3(3,0,3),Vector3.RIGHT,10)
	c.set_physics_process(false)
	var space = pool.player.get_world_3d().direct_space_state
	var cell = c.cells[4]
	var before: Vector3 = cell.position
	var sweep := preload("res://combat/sweep.gd").new()
	var a := before+Vector3.UP*0.16+Vector3.FORWARD*0.54
	var b := a+Vector3.RIGHT*0.5
	var shift := Vector3.BACK*0.36
	sweep.scan(space,[cell],a,a,b,a+shift,b+shift,0.05,2,true)
	assert(sweep.last_result=="Body" and sweep.retained<0.6 and sweep.pressure(shift,shift)>0)
	for i in 5:
		c.animate(space,1.0/60)
	var near: float = c.cells[3].recoil.length()
	var far: float = c.cells[2].recoil.length()
	print("displacement ",cell.recoil," neighbors ",near," ",far)
	assert(cell.recoil.z>0.09 and cell.recoil.z>near and near>far and far>0)
	assert(cell.tilt.x>0.05 and c.cells[1].recoil.length()<0.01)
	assert(cell.legs[0].release>0 and not cell.legs[0].planted)
	var part: Dictionary = cell.parts[cell.uid]
	assert(part.a.lerp(part.b,0.5).is_equal_approx(cell.position))
	for i in range(1,c.cells.size()):
		assert(absf(c.cells[i].position.distance_to(c.cells[i-1].position)-pool.spacing)<0.035)
	for i in 70:
		c.animate(space,1.0/60)
	assert(cell.position.distance_to(before)<0.002 and cell.legs[0].release==0)
	assert(cell.legs[0].planted or cell.legs[1].planted)
	# A second cut must leave the growing head's progress untouched.
	var original = c.cells[0]
	var growing = c.cells[1]
	assert(original.growth==1 and original.head.scale==Vector3.ONE)
	original.strike(original.uid,13,Vector3.LEFT)
	await settle(32)
	var progress: float = growing.growth
	assert(progress>0.25 and progress<0.5 and growing.head.scale.x<1)
	var tail = growing.get_parent().cells[5]
	var cut = growing.get_parent().cells[4]
	cut.strike(cut.uid,13,Vector3.LEFT)
	assert(growing.growth==progress and tail.growth==0 and tail.head)
	var replacement = growing.get_parent().cells[1]
	growing.strike(growing.uid,14,Vector3.LEFT)
	assert(replacement.growth==0 and not growing.parts and get_node_count_in_group("cells")==7)
	await settle(94)
	assert(tail.growth==1 and replacement.growth==1 and replacement.head.scale==Vector3.ONE)
	print("PASS chain_response")
	quit()
