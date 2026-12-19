extends "res://tests/controls.gd"

func run():
	seed(218)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(3)
	var pool = current_scene.get_node("Centipedes")
	pool.undulation = 0
	pool.speed_variation = 0
	for route in ["turn","wall","stairs","tiles","ramp"]:
		var at := Vector3(0,0,4)
		var dir := Vector3.RIGHT
		var goal := Vector3(4,0,0)
		match route:
			"wall":
				at = Vector3(11,0,0)
				dir = Vector3.LEFT
				goal = Vector3.ZERO
			"stairs","ramp":
				at = Vector3(-4 if route=="ramp" else 0,0,-1)
				dir = Vector3.FORWARD
				goal = Vector3(at.x,2,-11)
			"tiles":
				at = Vector3(0,0,13)
				dir = Vector3.FORWARD
				goal = Vector3.ZERO
		var c = pool.create(at,dir,4 if route=="tiles" else 6)
		c.set_physics_process(false)
		var space = pool.player.get_world_3d().direct_space_state
		var high := 0.0
		var mixed := false
		var stationary := 0
		var worst := 0.0
		for t in 180:
			var foot: Vector3 = c.cells[1].legs[0].foot
			c.advance(space,goal-c.trail[0].p,c.pace/60.0,1.0/60)
			c.animate(space,1.0/60)
			assert(not c.blocked,"stalled on "+route)
			if foot.is_equal_approx(c.cells[1].legs[0].foot):
				stationary += 1
			for i in range(1,c.cells.size()):
				var gap: float = c.cells[i].position.distance_to(c.cells[i-1].position)
				worst = maxf(worst,absf(gap-pool.spacing))
				assert(c.cells[i].transform.is_finite())
			high = maxf(high,c.cells[0].position.y)
			if c.cells[0].sample.n.y<0.1 and c.cells.back().sample.n.y>0.99:
				mixed = true
		print(route," ",c.cells[0].position," peak ",high," gap error ",worst," planted ",stationary)
		assert(worst<0.015 and stationary>40)
		if route=="wall":
			assert(mixed and high>2.75 and c.cells[0].position.x<6.5 and c.cells[0].position.y<1.0)
		if route in ["ramp","stairs"]:
			assert(high>2.75)
		if route=="tiles":
			assert(high>1.2)
		c.queue_free()
		await physics_frame
	print("PASS chain_motion")
	quit()
