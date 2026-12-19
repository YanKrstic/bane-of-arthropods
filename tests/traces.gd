extends "res://tests/controls.gd"

func run():
	seed(384)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(4)
	var blood = current_scene.get_node("Blood")
	var pool = current_scene.get_node("Centipedes")
	var traces = blood.traces
	blood.rng.seed = 39
	blood.drip_chance = 1.0
	# A diagonal cut's effective transverse velocity omits its axial
	# component, but its spray should retain both.
	var c = pool.create(Vector3(3,0,3),Vector3.RIGHT,7)
	var target = c.cells[3]
	var neighbor = c.cells[4]
	var point: Vector3 = target.position+Vector3.UP*0.14
	assert(target.strike(target.uid,11.8,Vector3.RIGHT,point)=="Body")
	assert(traces.marks.size()==1 and blood.drops.is_empty())
	var mark = traces.marks[0]
	var before: Vector3 = mark.part.global_transform*mark.local.origin
	var sweep := preload("res://combat/sweep.gd").new()
	var a: Vector3 = target.position+Vector3(-0.7,0,-0.55)
	var shift := Vector3(0.42,0,0.4)
	var b := a+Vector3.RIGHT
	sweep.scan(pool.player.get_world_3d().direct_space_state,[target],a,a,b,a+shift,b+shift,0.025,2,true)
	assert(sweep.last_result=="Break" and sweep.last_loss>0.4)
	var mean := Vector3.ZERO
	for drop in blood.drops:
		mean += drop.v
	assert(mean.normalized().dot(shift.normalized())>0.97)
	assert(mark.part==target.shell and target.get_parent() is RigidBody3D)
	assert(traces.marks.any(func(m): return m.part==neighbor.crest))
	assert(neighbor.head and neighbor.growth==0)
	await settle(24)
	assert(traces.marks.has(mark) and before.distance_to(mark.part.global_transform*mark.local.origin)>0.15)
	assert(traces.multimesh.visible_instance_count==traces.marks.size())
	assert(blood.drops.any(func(d): return d.size==0.058) or blood.stains.marks.size()>31)
	# The same local patch survives leg posing and transfer to debris.
	var spider = current_scene.get_node("Spawner").create(Vector3(-3,0,0))
	var leg = spider.legs[1]
	point = leg.hip.lerp(leg.knee,0.53)
	spider.strike(1,7,Vector3.RIGHT*7,point)
	mark = traces.marks.back()
	assert(mark.part==leg.upper)
	var relative: Transform3D = mark.local
	await settle(5)
	spider.strike(1,13,Vector3.RIGHT*13,leg.knee)
	await settle(3)
	assert(leg.get_parent() is RigidBody3D and traces.marks.has(mark) and relative==mark.local)
	for i in 205:
		blood.fleck(spider.abdomen,spider.abdomen.global_position+Vector3.UP,0.04)
	await settle(1)
	assert(traces.marks.size()==blood.trace_limit)
	spider.queue_free()
	await settle(2)
	assert(traces.marks.is_empty() and traces.multimesh.visible_instance_count==0)
	key(KEY_R,true)
	await scene_changed
	await settle(3)
	blood = current_scene.get_node("Blood")
	assert(blood.traces.marks.is_empty())
	# Sample a glancing trajectory hitting the ground. Check both its
	# orientation and its actual ballistic contact, independent of yaw.
	var heading := Vector3(4,0,-3)
	blood.drops.append({"p":Vector3(2,0.045,2),"v":heading+Vector3.DOWN*5,"life":1,"size":0.13,"color":blood.color})
	await settle(1)
	var stain = blood.stains.marks[0]
	assert(stain.point.distance_to(Vector3(2,0,2)+heading*0.009)<0.002)
	assert(stain.pose.basis.x.normalized().dot(heading.normalized())>0.99)
	assert(stain.pose.basis.x.length()>stain.pose.basis.z.length()*2)
	print("PASS traces")
	quit()
