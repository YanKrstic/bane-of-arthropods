extends "res://tests/controls.gd"

func run():
	seed(742)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(3)
	var pool = current_scene.get_node("Centipedes")
	var spawn = current_scene.get_node("Spawner")
	var drops := []
	var starts := []
	for sign_y in [-1,1]:
		var c = pool.create(Vector3(1,1.5,sign_y*2.0),Vector3.RIGHT,3)
		var cell = c.cells[1]
		cell.strike(cell.uid,14,Vector3.RIGHT*14,cell.position+Vector3.UP*sign_y*0.23)
		var body = cell.get_parent()
		assert(body is RigidBody3D and body.angular_velocity.z*sign_y<0)
		assert(body.linear_velocity.y==0 and body.linear_velocity.x>0)
		assert(body.get_child_count()==4)
		drops.append(body)
		starts.append(body.position)
	var spider = spawn.create(Vector3(4,0,0))
	var front = spider.thorax
	var rear = spider.abdomen
	spider.strike(0,11,Vector3.RIGHT*11,spider.legs[0].hip)
	spider.strike(-3,16,Vector3.RIGHT*16,spider.waist.global_position)
	assert(front.get_parent().angular_velocity.y*rear.get_parent().angular_velocity.y<0)
	assert(get_node_count_in_group("debris")==9)
	for body in get_nodes_in_group("corpses"):
		var hull := false
		for child in body.get_children():
			if child is CollisionShape3D and child.shape is ConvexPolygonShape3D:
				hull = true
		assert(hull and body.can_sleep)
	await settle(14)
	assert(drops[0].position.y<starts[0].y-0.12 and not drops[0].sleeping)
	await settle(260)
	var asleep := 0
	for body in get_nodes_in_group("debris"):
		if body.sleeping:
			asleep += 1
		assert(body.linear_velocity.length()<0.12 and body.angular_velocity.length()<0.2)
	print("asleep ",asleep," / 9")
	assert(asleep==9)
	for i in 2:
		assert(drops[i].position.distance_to(starts[i])<3 and drops[i].position.y<1.0)
	print("PASS settling")
	quit()
