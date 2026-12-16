extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await physics_frame
	var spawn = current_scene.get_node("Spawner")
	var s = spawn.create(Vector3(4,0,0))
	var leg = s.legs[0]
	var joint: Vector3 = leg.joint.global_position
	var foot: Vector3 = s.legs[1].joint.global_position
	s.strike(0,13,Vector3.RIGHT)
	assert(leg.joint.global_position.is_equal_approx(joint))
	assert(leg.get_parent().get_child_count()==3)
	var attached = s.legs[0]
	s.strike(-3,20,Vector3.LEFT)
	assert(get_node_count_in_group("corpses")==2 and attached.joint.global_position.is_equal_approx(foot))
	assert(attached.get_parent() is RigidBody3D)
	for i in 240:
		await physics_frame
	assert(get_node_count_in_group("debris")==3)
	for body in get_nodes_in_group("debris"):
		assert(body.position.y>0 and body.can_sleep)
	for i in 860:
		await physics_frame
	assert(get_node_count_in_group("debris")==0)
	spawn.debris_limit = 10
	for i in 7:
		spawn.create(Vector3(4,0,0)).strike(-3,20,Vector3.RIGHT)
	await physics_frame
	assert(get_node_count_in_group("debris")==10)
	print("PASS debris")
	quit()
