extends RefCounted

var panic := false
var avoiding := false
var heading := Vector3.ZERO
var turn := 0.0
var choose_in := 0.0
var side := 1.0
var patience := 0.0
var risk := 0.0

func update(fire, actor, point: Vector3, goal: Vector3, dt: float):
	var was_burning := panic
	panic = fire.alight(actor)
	avoiding = false
	var nearest := INF
	var away := Vector3.ZERO
	var wish := (goal-point).slide(Vector3.UP).normalized()
	for patch in fire.patches:
		var offset: Vector3 = (point-patch.center).slide(Vector3.UP)
		var distance := offset.length()
		if distance>=nearest or absf(point.y-patch.center.y)>1.6:
			continue
		if not panic:
			var projected := offset+wish*clampf(-offset.dot(wish),0,3.4)
			if projected.length()>patch.radius+0.82 or offset.dot(wish)>0.6:
				continue
		if fire.Patch.ray(fire.get_world_3d().direct_space_state,point,patch.center+patch.normal*0.15):
			continue
		nearest = distance
		away = offset.normalized()
	if panic:
		choose_in -= dt
		if not was_burning or choose_in<=0:
			choose_in = fire.rng.randf_range(0.36,0.83)
			turn = fire.rng.randf_range(-2.6,2.6)
			if nearest<4:
				heading = away.rotated(Vector3.UP,fire.rng.randf_range(-0.76,0.76))
			elif not was_burning:
				heading = -wish
			else:
				heading = heading.rotated(Vector3.UP,fire.rng.randf_range(-1.65,1.65))
			if heading.is_zero_approx():
				heading = Vector3.RIGHT
		heading = heading.rotated(Vector3.UP,turn*dt)
		return
	# Hold a tangent while skirting the fire, then risk the direct path
	# for a short window if a confined route has no safe alternative.
	risk = maxf(0,risk-dt)
	if nearest==INF or risk>0:
		patience = maxf(0,patience-dt*2)
		return
	if patience<=0:
		side = -1.0 if wish.dot(away.cross(Vector3.UP))<0 else 1.0
	patience += dt
	if patience>1.85:
		risk = 1.05
		patience = 0
		return
	avoiding = true
	heading = (away.cross(Vector3.UP)*side+away*clampf(3.0-nearest,-0.42,1.2)).normalized()
	if heading.is_zero_approx():
		heading = Vector3.RIGHT
