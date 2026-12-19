extends Node

# Body proxies point to the live meshes, so later movers in a physics tick
# see earlier moves, including transferred cells. Legs do not occupy lanes.
class Volume:
	var actor: Node
	var part: Node3D
	var radius: float
	var index: int
	var reserved := Vector3.INF

@export_range(0.0,0.2,0.01) var margin := 0.065
@export_range(0.1,0.9) var lookahead := 0.52
@export_range(1,6) var correction_speed := 4.2
var volumes: Array[Volume] = []
var bodies := {}

func forget(actor):
	for v in bodies.get(actor,[]):
		volumes.erase(v)
	bodies.erase(actor)

func track(actor, part: Node3D, radius: float):
	if not bodies.has(actor):
		bodies[actor] = []
		if not actor.tree_exiting.is_connected(forget.bind(actor)):
			actor.tree_exiting.connect(forget.bind(actor),CONNECT_ONE_SHOT)
	var v := Volume.new()
	v.actor = actor
	v.part = part
	v.radius = radius
	v.index = bodies[actor].size()
	bodies[actor].append(v)
	volumes.append(v)

func chain(c):
	forget(c)
	for cell in c.cells:
		track(c,cell,maxf(cell.radius,0.5*c.config.spacing))

func reserve(actor, destination: Vector3, rear := Vector3.INF):
	bodies[actor][0].reserved = destination
	bodies[actor][1].reserved = rear

func release(actor):
	for v in bodies.get(actor,[]):
		v.reserved = Vector3.INF

func intersects(a: Vector3, b: Vector3, center: Vector3, radius: float) -> bool:
	var closest := a if a==b else Geometry3D.get_closest_point_to_segment(center,a,b)
	return center.distance_squared_to(closest)<radius*radius

# Attack and spawn corridors use both current bodies and promised landing
# positions. A damage ray only considers bodies that are actually there.
func blocked(actor, a: Vector3, b: Vector3, radius: float, planned := true) -> bool:
	for v in volumes:
		if v.actor==actor:
			continue
		var gap := v.radius+radius+(margin if planned else 0.0)
		if intersects(a,b,v.part.global_position,gap):
			return true
		if planned and v.reserved.is_finite() and intersects(a,b,v.reserved,gap):
			return true
	return false

func steer(actor, wish: Vector3, speed: float, up: Vector3, segmented := false) -> Vector3:
	if wish.is_zero_approx():
		return wish
	var heading := wish.slide(up).normalized()
	var steer_by := Vector3.ZERO
	for own in bodies[actor]:
		if segmented and own.index>0:
			break
		var center: Vector3 = own.part.global_position
		for v in volumes:
			if v.actor==actor:
				continue
			var relative := heading*speed-Vector3(v.actor.motion).limit_length(5)
			var offset := v.part.global_position-center
			var gap: float = own.radius+v.radius+margin
			if v.reserved.is_finite() and v.reserved.distance_squared_to(center)<offset.length_squared():
				offset = v.reserved-center
				relative = heading*speed
			if offset.length_squared()>25 or absf(offset.dot(up))>gap:
				continue
			var seconds := clampf(offset.dot(relative)/maxf(relative.length_squared(),0.001),0,lookahead*(0.58 if segmented else 1.0))
			var closest := offset-relative*seconds
			if closest.length()>gap+0.25 or (seconds==0 and offset.length()>gap):
				continue
			var away := -offset.slide(up).normalized()
			var tangent := heading.cross(up)
			if closest.dot(tangent)>0.12:
				tangent = -tangent
			var strength := 1.0-smoothstep(gap*0.7,gap+0.25,closest.length())
			steer_by += (tangent+away*0.52)*strength
	if steer_by.is_zero_approx():
		return wish
	if segmented:
		return (wish.normalized()+steer_by.limit_length(0.8)).normalized()*wish.length()
	# Keep some pursuit pressure in a crowd while yielding laterally.
	var result := wish.normalized()+steer_by.limit_length(1.45)
	result += heading*maxf(0,0.32-result.dot(heading))
	return result.normalized()*wish.length()

func correction(actor, center: Vector3, radius: float, up: Vector3, index := -1) -> Vector3:
	var push := Vector3.ZERO
	for v in volumes:
		if v.actor==actor and (index<0 or absi(v.index-index)<2):
			continue
		var delta := center+push-v.part.global_position
		var gap := radius+v.radius+margin
		if delta.length_squared()>=gap*gap:
			continue
		var tangent := delta.slide(up)
		if tangent.length_squared()<0.00001:
			tangent = up.cross(Vector3.FORWARD if absf(up.z)<0.9 else Vector3.RIGHT)
		push += tangent.normalized()*(gap-delta.length())
	return push

# Corrections slide along the support plane. A ledge, different face or
# intervening wall vetoes the correction instead of forcing a climb.
func supported(space, floor_point: Vector3, up: Vector3, delta: Vector3) -> bool:
	var probe := floor_point+delta
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(probe+up*0.16,probe-up*0.16,1))
	return not hit.is_empty() and hit.normal.dot(up)>0.82

func separate_spider(s, dt: float):
	if not s.traversal.turning:
		slide_spider(s,dt)
	limit_pose(s,s.before_pose,s.before_anchor)

func slide_spider(s,dt: float):
	var shift := Vector3.ZERO
	for v in bodies[s]:
		shift += correction(s,v.part.global_position+shift,v.radius,s.up)
	shift = shift.limit_length(correction_speed*dt)
	if shift.length_squared()<0.000001:
		return
	if not supported(s.get_world_3d().direct_space_state,s.anchor,s.up,shift):
		return
	for v in bodies[s]:
		var p: Vector3 = v.part.global_position
		if s.ray(p,p+shift.normalized()*(v.radius+shift.length())):
			return
	s.anchor += shift
	s.position += shift

# Test the entire proposed path step. Stop the train together if one
# follower would enter another shell. An already touching link may exit.
func chain_blocked(c, yielding := false) -> Dictionary:
	for own in bodies[c]:
		var cell = own.part
		var next: Vector3 = cell.sample.p+cell.sample.n*cell.lift+cell.recoil
		for v in volumes:
			if v.actor==c and v.index<=own.index+1:
				continue
			var other := v.part.global_position
			if v.actor==c:
				other = v.part.sample.p+v.part.sample.n*v.part.lift+v.part.recoil
			var gap: float = own.radius+v.radius+margin
			var dist := next.distance_squared_to(other)
			if yielding:
				# Allow lateral motion inside the soft margin and out of
				# existing contact, even when another link must wait.
				if dist<pow(gap-margin,2) and dist+0.00001<cell.position.distance_squared_to(v.part.global_position):
					return {"index":own.index,"normal":next-other}
				continue
			if dist<gap*gap and (dist+0.00001<cell.position.distance_squared_to(v.part.global_position) or (dist<(gap-margin)*(gap-margin) and cell.position.is_equal_approx(next))):
				return {"index":own.index,"normal":next-other}
			if v.actor!=c and v.reserved.is_finite() and next.distance_squared_to(v.reserved)<gap*gap \
					and next.distance_squared_to(v.reserved)<cell.position.distance_squared_to(v.reserved):
				return {"index":own.index,"normal":next-v.reserved}
	return {}

# Clip rotational sweeps too. A turning abdomen can travel much farther
# than the support anchor. Never accept deeper penetration to finish a turn.
func limit_pose(s, before: Transform3D, old_anchor: Vector3):
	var fraction := 1.0
	for own in bodies[s]:
		var start: Vector3 = before*own.part.position
		var step: Vector3 = own.part.global_position-start
		if step.length_squared()<0.000001:
			continue
		for other in volumes:
			if other.actor==s:
				continue
			var delta := start-other.part.global_position
			var gap: float = own.radius+other.radius+margin*0.35
			if delta.length_squared()>pow(gap+step.length(),2):
				continue
			var projected := -delta.dot(step)
			if projected<=0:
				continue
			var disc := projected*projected-step.length_squared()*(delta.length_squared()-gap*gap)
			if disc>0:
				fraction = minf(fraction,maxf(0,(projected-sqrt(disc))/step.length_squared()))
	if fraction<1:
		if s.traversal.turning:
			s.traversal.angle = lerpf(s.before_angle,s.traversal.angle,fraction)
			s.up = s.before_up.slerp(s.up,fraction)
		s.transform = before.interpolate_with(s.transform,fraction).orthonormalized()
		s.anchor = old_anchor.lerp(s.anchor,fraction)
