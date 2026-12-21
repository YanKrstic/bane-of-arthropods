extends "res://tests/controls.gd"

func run():
	seed(451)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(4)
	var pool = current_scene.get_node("Centipedes")
	pool.undulation = 0
	pool.circle_chance = 0
	pool.retreat_chance = 0
	pool.speed_variation = 0
	var c = pool.create(Vector3(0,0,2.3),Vector3.FORWARD,7)
	var lost = c.cells[3]
	lost.strike(lost.uid,14,Vector3.LEFT)
	var other = get_nodes_in_group("centipedes").back()
	assert(c!=other and c.brain!=other.brain and c.cells.size()==3 and other.cells.size()==3)
	var first := false
	var second := false
	var raised := false
	for i in 148:
		await physics_frame
		if i<87:
			assert(other.cells[0].growth<1 and other.brain.state=="Pursue" and not other.brain.landed)
		if c.brain.state=="Windup":
			assert(pool.player.health==100)
			raised = raised or c.cells[0].lift>0.35
		first = first or c.brain.landed
		second = second or other.brain.landed
	assert(raised and first and second and pool.player.health==100-2*pool.damage)
	c.queue_free()
	other.queue_free()
	await physics_frame
	var start: int = pool.player.health
	c = pool.create(Vector3(-3,0,0),Vector3.RIGHT,4)
	await after_launch(c)
	pool.player.position.z = 2
	await settle(40)
	assert(not c.brain.landed and pool.player.health==start and c.brain.state=="Orbit")
	c.queue_free()
	await physics_frame
	# Removing an attacking head retires its active claw sweep. Its
	# replacement must prepare a fresh attack even at point-blank range.
	pool.player.position = Vector3.ZERO
	c = pool.create(Vector3(-3,0,0),Vector3.RIGHT,5)
	await after_launch(c)
	var successor = c.cells[1]
	c.cells[0].strike(c.cells[0].uid,15,Vector3.DOWN)
	assert(successor.head and successor.get_parent().brain.state!="Lunge")
	await settle(14)
	assert(pool.player.health==start)
	successor.get_parent().queue_free()
	await physics_frame
	pool.player.position = Vector3(6,0,0)
	c = pool.create(Vector3(10.6,0,0),Vector3.LEFT,5)
	await settle(30)
	assert(c.brain.state=="Pursue" and pool.player.health==start)
	print("PASS chain_attack")
	quit()

func after_launch(c):
	# Dodge or cut after launch and before the faster tips reach the capsule.
	for i in 24:
		await physics_frame
		if c.brain.state=="Lunge":
			break
	await settle(3)
	assert(c.brain.state=="Lunge" and not c.brain.landed)
