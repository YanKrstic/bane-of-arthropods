extends "res://tests/controls.gd"

func run():
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(4)
	var blood = current_scene.get_node("Blood")
	var stains = blood.stains
	var player = current_scene.get_node("Player")
	blood.rng.seed = 53
	for point in [Vector3(2,0.05,2),Vector3(-4,1.05,-5.5),Vector3(6.45,1,0)]:
		var v := Vector3.RIGHT if point.x>6 else Vector3.DOWN
		blood.drops.append({"p":point,"v":v*6,"size":0.1,"life":1,"color":blood.color})
	await settle(1)
	assert(stains.marks.size()==3 and blood.drops.is_empty())
	var wall := false
	var incline := false
	for i in 3:
		var mark = stains.marks[i]
		var pose: Transform3D = mark.pose
		print("hit ",mark.point," normal ",pose.basis.y)
		assert(mark.point.distance_to(pose.origin)<0.012)
		wall = wall or pose.basis.y.x< -0.99
		incline = incline or (pose.basis.y.y<0.99 and pose.basis.y.y>0.9)
	assert(wall and incline)
	stains.age(24)
	assert(stains.marks[0]!=null)
	stains.age(12)
	assert(stains.marks[0].opacity<0.35)
	stains.age(3)
	assert(stains.marks[0]==null)
	player.bite(6,Vector3(0.3,1,0),Vector3.LEFT)
	assert(blood.drops.size()==17 and blood.drops[0].color.r>blood.drops[0].color.g)
	await settle(105)
	assert(stains.marks.back().tint.r>stains.marks.back().tint.g)
	# The stain ring recycles only the oldest entries when full.
	for batch in 3:
		for i in blood.LIMIT:
			blood.drops.append({"p":Vector3(3,0.04,1),"v":Vector3.DOWN*6,"size":0.1,"life":1,"color":blood.color})
		await settle(1)
	assert(stains.marks.size()==blood.stain_limit and stains.marks.all(func(m): return m.tint.g>m.tint.r))
	player.bite(100)
	assert(paused and blood.drops.size()==24)
	await settle(5)
	assert(blood.multimesh.visible_instance_count>0)
	key(KEY_R,true)
	await scene_changed
	assert(current_scene.get_node("Blood").stains.marks.is_empty())
	print("PASS stains")
	quit()
