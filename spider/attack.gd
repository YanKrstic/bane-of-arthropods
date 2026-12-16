extends RefCounted

# Separate from traversal state. Only launch over a verified floor corridor.
var state := "Pursuit"
var elapsed := 0.0
var duration := 0.0
var origin: Vector3
var destination: Vector3
var facing: Vector3
var aim: Vector3
var start_height := 0.0
var hit := false
var strength := 1.0
var timing := 1.0
var interval := 1.0

func available(s) -> bool:
	return s.legs.size() >= s.pounce_minimum and absf(s.imbalance) < 0.76

func begin(next: String, seconds: float):
	state = next
	elapsed = 0
	duration = seconds

func capacity(s) -> float:
	return (0.45 + 0.55*s.legs.size()/8.0) * (1.0 - 0.15*absf(s.imbalance))

func prepare(s) -> bool:
	if s.cooldown > 0 or not available(s) or s.state != "Pursuit":
		return false
	if s.up.y < 0.96 or s.traversal.turning or not s.traversal.wall.is_zero_approx():
		return false
	var offset: Vector3 = s.player.position - s.anchor
	strength = capacity(s)
	if absf(offset.y)>0.48*s.size_factor or offset.length()>s.attack_range*s.size_factor*strength*s.engagement:
		return false
	if offset.slide(Vector3.UP).length()<0.25 or s.ray(s.position,s.player.position+Vector3.UP*0.85):
		return false
	var support := 0
	for leg in s.legs:
		if leg.planted:
			support += 1
	if support < ceili(s.legs.size()*0.5):
		return false
	aim = s.player.position
	origin = s.anchor
	facing = offset.slide(Vector3.UP).normalized()
	hit = false
	begin("Wind-up",s.windup_time*timing/strength)
	return true

func plan_launch(s) -> bool:
	strength = minf(strength,capacity(s))
	var k: float = s.size_factor
	var offset: Vector3 = aim.lerp(s.player.position,1.0-s.commitment) - origin
	offset.y = 0
	if offset.length()<0.1:
		return false
	facing = offset.normalized()
	# Aim for the edge of swept contact. Leave room for other bodies
	# and decline a landing already occupied by a nearby attacker.
	var stop: float = 0.32+(s.contact_radius-0.10)*k
	var reach := clampf(offset.length()-stop,0.25*k,s.attack_range*k*strength)
	var landing := origin+facing*reach
	for other in s.get_tree().get_nodes_in_group("spiders"):
		if other == s:
			continue
		var nearby: Vector3 = other.attack.destination if other.attack.state=="Pounce" else other.anchor
		if nearby.distance_to(landing)<0.51*(k+other.size_factor):
			return false
	# Check the body radius, not only a centre ray. Avoid edges, steep
	# changes of normal and any static terrain blocking the flight.
	var shape := SphereShape3D.new()
	shape.radius = 0.51*k
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	var samples := ceili(reach/(0.24*k))
	for i in range(1,samples+1):
		var point := origin + facing*reach*float(i)/samples
		var floor_hit: Dictionary = s.ray(point+Vector3.UP*0.58*k,point-Vector3.UP*0.58*k)
		if not floor_hit or floor_hit.normal.y<0.96 or absf(floor_hit.position.y-origin.y)>0.48*k:
			return false
		destination = floor_hit.position
		query.transform = Transform3D(Basis.IDENTITY,destination+Vector3.UP*s.clearance)
		if s.get_world_3d().direct_space_state.intersect_shape(query,1):
			return false
	start_height = s.position.y - origin.y
	# Complete the final steering adjustment before committing to the arc.
	for leg in s.legs:
		leg.origin = leg.foot
		leg.swing = 1
		leg.planted = false
	begin("Pounce", maxf(s.minimum_flight,reach/(s.jump_speed*s.speed_factor*strength)))
	return true

func face_target(s, dt: float):
	var desired := Basis.looking_at(facing,s.up)
	desired = desired.rotated(facing, s.imbalance * 0.22)
	s.basis = s.basis.slerp(desired,1-exp(-16*dt)).orthonormalized()

func flight(s, t: float, dt: float):
	var last: Vector3 = s.position
	s.anchor = origin.lerp(destination,t)
	var arc := 4*t*(1-t)
	var height: float = lerpf(start_height,s.clearance*0.86,t)+arc*s.jump_height*s.size_factor*strength
	s.position = s.anchor+Vector3.UP*height
	s.motion = (s.position-last)/dt
	for leg in s.legs:
		s.place(leg)
		var folded: Vector3 = s.position + s.basis*(leg.rest*0.62) - s.up*0.31*s.size_factor
		var airborne: Vector3 = leg.origin.lerp(folded,smoothstep(0,0.39,t))
		leg.foot = airborne.lerp(leg.desired,smoothstep(0.62,1,t))
		leg.planted = t>=1 and leg.supported
		leg.solve(s.transform,dt,s.duration)
	if not hit and available(s):
		var axis: Vector3 = s.player.position
		var pair := Geometry3D.get_closest_points_between_segments(last,s.position,
			axis+Vector3.UP*0.32,axis+Vector3.UP*1.53)
		if pair[0].distance_to(pair[1]) <= 0.32+s.contact_radius*s.size_factor and not s.ray(pair[0],pair[1]):
			hit = true
			s.player.bite(s.bite_damage)
	if t>=1:
		s.cooldown = s.bite_interval*interval*(1.0 if hit else lerpf(1.28,0.92,s.persistence))
		s.motion = Vector3.ZERO
		begin("Landing",0.12)

func tick(s, dt: float) -> bool:
	if state=="Pursuit" and not prepare(s):
		return false
	elapsed += dt
	var t := minf(1,elapsed/duration)
	if state=="Pounce":
		flight(s,t,dt)
		return true
	s.motion = Vector3.ZERO
	var compression := 0.0
	match state:
		"Wind-up":
			face_target(s,dt)
			compression = smoothstep(0,0.8,t)
			if not available(s):
				begin("Recovery",s.landing_recovery)
			elif t>=1:
				if plan_launch(s):
					return true
				s.cooldown = 0.6
				begin("Recovery",s.landing_recovery)
		"Landing":
			compression = 0.45 + 0.32*sin(PI*t)
			if t>=1:
				begin("Recovery",s.landing_recovery*(1.0 if hit else lerpf(1.35,0.93,s.persistence))/strength)
		"Recovery":
			compression = 0.45*(1-t)
			if t>=1:
				state = "Pursuit"
	var height: float = s.clearance*(1.0-0.32*compression)
	s.position = s.position.lerp(s.anchor+s.up*(height-s.compression)+s.recoil,1-exp(-24*dt))
	for leg in s.legs:
		s.place(leg)
		var tolerance: float = s.stride
		if state=="Wind-up" and leg.index%2==0 and t<0.3:
			tolerance *= 0.3
		if leg.swing >= 1 and leg.foot.distance_to(leg.desired)>tolerance:
			leg.lift()
		leg.solve(s.transform,dt,s.duration)
	return true
