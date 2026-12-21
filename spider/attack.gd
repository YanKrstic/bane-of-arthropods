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
var lunge := false
var timing := 1.0
var interval := 1.0

func available(s) -> bool:
	return s.legs.size() >= s.pounce_minimum

func begin(next: String, seconds: float):
	state = next
	elapsed = 0
	duration = seconds

func wide_support(s) -> bool:
	# A narrow or one-sided base can still drive a low forward lunge.
	var left := false
	var right := false
	var first := 8
	var last := -1
	for leg in s.legs:
		left = left or leg.side<0
		right = right or leg.side>0
		first = mini(first,leg.index)
		last = maxi(last,leg.index)
	return left and right and first<4 and last>=4

func assess(s):
	lunge = not wide_support(s)
	strength = [0.0,0.0,0.0,0.74,0.83,0.89,0.94,0.98,1.0][s.legs.size()]

func reach_limit(s) -> float:
	return (s.lunge_range if lunge else s.attack_range*strength)*s.size_factor

func speed(s) -> float:
	return s.jump_speed*s.speed_factor*(0.72 if lunge else strength)

func target(s) -> Vector3:
	# Estimate time to contact with a bounded lead. Only sample while
	# preparing. Drop all tracking once the launch has been committed.
	var base: Vector3 = s.player.position.lerp(aim,s.commitment)
	var velocity: Vector3 = s.player.get_real_velocity().slide(Vector3.UP)
	var lead := 0.0
	for i in 4:
		var distance := origin.distance_to(base+velocity*lead)
		lead = clampf((distance-0.56)/speed(s)+s.windup_time*s.commitment,0,s.prediction_time)
	return base+velocity*lead

func resting_state(s) -> String:
	if s.legs.size()==1:
		return "Incapacitated"
	return "Crawl" if s.legs.size()==2 else "Pursuit"

func biting() -> bool:
	return state in ["Bite wind-up","Bite","Bite recovery"]

func prepare(s) -> bool:
	if s.cooldown>0 or s.legs.is_empty() or s.state not in ["Pursuit","Down"]:
		return false
	if s.up.y<0.96 or s.traversal.turning or not s.traversal.wall.is_zero_approx():
		return false
	var offset: Vector3 = s.player.position-s.anchor
	var planar := offset.slide(Vector3.UP)
	if absf(offset.y)>0.48*s.size_factor or planar.length()<0.25:
		return false
	var snap: bool = planar.length()<=s.player.BODY_RADIUS+s.light_reach*s.size_factor \
		and planar.normalized().dot(-s.basis.z)>0.78
	if not snap:
		if not available(s):
			return false
		assess(s)
		if offset.length()>reach_limit(s)*s.engagement:
			return false
		var support := 0
		for leg in s.legs:
			if leg.planted:
				support += 1
		if support<ceili(s.legs.size()*0.5):
			return false
	if s.ray(s.position,s.player.position+Vector3.UP*0.85):
		return false
	aim = s.player.position
	origin = s.anchor
	facing = planar.normalized()
	hit = false
	if snap:
		begin("Bite wind-up",s.light_windup*timing)
	else:
		begin("Wind-up",s.windup_time*timing/strength)
	return true

func clear_landing(s, landing: Vector3) -> bool:
	var front: Vector3 = landing+Vector3.UP*s.clearance
	var back: Vector3 = front-facing*1.485*s.size_factor
	return not s.occupancy.blocked(s,front,front,0.51*s.size_factor) \
		and not s.occupancy.blocked(s,back,back,0.54*s.size_factor)

func plan_launch(s) -> bool:
	origin = s.anchor
	assess(s)
	var planted := 0
	for leg in s.legs:
		if leg.planted:
			planted += 1
	if planted<2:
		return false
	var k: float = s.size_factor
	var offset: Vector3 = target(s)-origin
	offset.y = 0
	if offset.length()<0.1:
		return false
	# Try adjacent points on the near side of the contact circle before
	# giving up a crowded approach. Preflight the chosen line as usual.
	var moving: bool = s.player.get_real_velocity().slide(Vector3.UP).length()>1
	# Aim into the torso at the original stand-off. The wider capsule
	# changes only the contact test during the committed flight.
	var stop: float = 0.32+(s.contact_radius-(0.22 if moving else 0.055))*k
	var lateral: float = s.player.get_real_velocity().slide(Vector3.UP).slide((s.player.position-origin).normalized()).length()
	var extra: float = 0 if lunge else s.intercept_extension*clampf(lateral/4.0,0,1)
	var reach := 0.0
	for angle in [0.0,0.48,-0.48]:
		var step := offset-offset.normalized().rotated(Vector3.UP,angle)*stop
		if step.dot(offset)<=0:
			step = offset.normalized()*0.15*k
		step = step.limit_length(reach_limit(s)+extra)
		facing = step.normalized()
		if clear_landing(s,origin+step):
			reach = step.length()
			break
	if reach<0.001:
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
	var front: Vector3 = destination+Vector3.UP*s.clearance
	var back: Vector3 = front-facing*1.485*k
	if s.occupancy.blocked(s,s.thorax.global_position,front,0.51*k) or s.occupancy.blocked(s,s.abdomen.global_position,back,0.54*k):
		return false
	s.occupancy.reserve(s,front,back)
	start_height = s.position.y - origin.y
	# Complete the final steering adjustment before committing to the arc.
	for leg in s.legs:
		leg.origin = leg.foot
		leg.swing = 1
		leg.planted = false
	begin("Pounce", maxf(s.minimum_flight,reach/speed(s)))
	return true

func face_target(s, dt: float):
	var desired := Basis.looking_at(facing,s.up)
	desired = desired.rotated(facing, s.imbalance * 0.22)
	s.basis = s.basis.slerp(desired,1-exp(-16*dt)).orthonormalized()

func flight(s, t: float, dt: float):
	var last: Vector3 = s.position
	var next_anchor := origin.lerp(destination,t)
	var arc := 4*t*(1-t)
	var lift: float = 0.10 if lunge else minf(s.jump_height*strength,duration*1.78)
	var height: float = lerpf(start_height,s.clearance*0.86,t)+arc*lift*s.size_factor
	var next := next_anchor+Vector3.UP*height
	var shift := next-last
	var stopped: bool = s.occupancy.blocked(s,s.thorax.global_position,s.thorax.global_position+shift,0.51*s.size_factor,false) \
		or s.occupancy.blocked(s,s.abdomen.global_position,s.abdomen.global_position+shift,0.54*s.size_factor,false)
	if stopped:
		t = 1
	else:
		s.anchor = next_anchor
		s.position = next
	s.motion = (s.position-last)/dt
	s.mouth.pose(1-smoothstep(0.18,0.78,t))
	for leg in s.legs:
		s.place(leg)
		var folded: Vector3 = s.position + s.basis*(leg.stance*(0.8 if lunge else 0.62)) - s.up*0.31*s.size_factor
		var airborne: Vector3 = leg.origin.lerp(folded,smoothstep(0,0.39,t))
		leg.foot = airborne.lerp(leg.desired,smoothstep(0.62,1,t))
		leg.planted = t>=1 and leg.supported
		leg.solve(s.transform,dt,s.duration)
	if not s.reaction.panic and not stopped and not hit and available(s) and (lunge or wide_support(s)):
		var axis: Vector3 = s.player.position
		var pair := Geometry3D.get_closest_points_between_segments(last,s.position,
			axis+s.player.AXIS_BOTTOM,axis+s.player.AXIS_TOP)
		if pair[0].distance_to(pair[1]) <= (s.player.BODY_RADIUS+s.contact_radius*s.size_factor)*s.player.CONTACT_SCALE and not s.ray(pair[0],pair[1]) \
				and not s.occupancy.blocked(s,pair[0],pair[1],0,false):
			hit = true
			var point: Vector3 = pair[1]+(pair[0]-pair[1]).normalized()*s.player.BODY_RADIUS
			s.player.bite(s.bite_damage,point,s.motion)
	if t>=1:
		s.occupancy.release(s)
		s.behavior.landed(s,hit)
		s.cooldown = s.bite_interval*interval*(1.0 if hit else lerpf(1.20,0.66,s.persistence))
		s.motion = Vector3.ZERO
		begin("Landing",0.12)

func bite(s, dt: float, t: float):
	var before: Array = s.mouth.tips()
	var amount := 0.0
	var lean := 0.0
	var closing := state=="Bite"
	match state:
		"Bite wind-up":
			face_target(s,dt)
			amount = smoothstep(0,1,t)
			lean = 0.35*amount
		"Bite":
			amount = 1-smoothstep(0,1,t)
			lean = 1-0.65*amount
		"Bite recovery":
			lean = 1-smoothstep(0,1,t)
	s.mouth.pose(amount)
	var height: float = s.resting_height()+0.11*s.size_factor*amount-s.compression
	s.position = s.anchor+s.up*height+facing*(0.18*lean*s.size_factor)+s.recoil
	s.occupancy.separate_spider(s,dt)
	for leg in s.legs:
		leg.solve(s.transform,dt,s.duration)
	if closing and not hit and not s.legs.is_empty():
		hit = s.mouth.sweep(s,before)
	if t>=1:
		match state:
			"Bite wind-up":
				begin("Bite",0.09)
			"Bite":
				s.behavior.landed(s,hit)
				s.cooldown = s.light_interval*interval
				begin("Bite recovery",s.light_recovery)
			"Bite recovery":
				state = resting_state(s)

func tick(s, dt: float) -> bool:
	if state in ["Pursuit","Crawl","Incapacitated"] and not prepare(s):
		return false
	elapsed += dt
	var t := minf(1,elapsed/duration)
	if state=="Pounce":
		flight(s,t,dt)
		return true
	s.motion = Vector3.ZERO
	if biting():
		bite(s,dt,t)
		return true
	var compression := 0.0
	match state:
		"Wind-up":
			var aim_direction := (target(s)-origin).slide(Vector3.UP)
			if aim_direction.length()>0.1:
				facing = aim_direction.normalized()
			face_target(s,dt)
			compression = smoothstep(0,0.8,t)
			s.mouth.pose(compression)
			if not available(s):
				begin("Recovery",s.landing_recovery)
			elif t>=1:
				if plan_launch(s):
					return true
				s.mouth.pose(0)
				s.behavior.blocked(s)
				s.cooldown = 0.28
				begin("Recovery",s.landing_recovery)
		"Landing":
			compression = 0.45 + 0.32*sin(PI*t)
			if t>=1:
				begin("Recovery",s.landing_recovery*(1.0 if hit else lerpf(1.35,0.93,s.persistence))/strength)
		"Recovery":
			compression = 0.45*(1-t)
			if t>=1:
				state = "Pursuit"
	var height: float = maxf(0.53*s.size_factor,s.resting_height()*(1.0-0.32*compression))
	s.position = s.position.lerp(s.anchor+s.up*(height-s.compression)+s.recoil,1-exp(-24*dt))
	s.occupancy.separate_spider(s,dt)
	for leg in s.legs:
		s.place(leg)
		var tolerance: float = s.stride
		if state=="Wind-up" and leg.index%2==0 and t<0.3:
			tolerance *= 0.3
		if state=="Wind-up" and t>0.32:
			tolerance = INF # Finish the support step before push-off.
		if leg.swing >= 1 and leg.foot.distance_to(leg.desired)>tolerance:
			leg.lift()
		leg.solve(s.transform,dt,minf(s.duration,duration*0.62) if state=="Wind-up" else s.duration)
	return true
