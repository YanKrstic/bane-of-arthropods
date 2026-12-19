extends RefCounted

# Capsules are supplied as two world endpoints and a radius. A sphere has equal endpoints.
var contacts := {}
var traces: Array = []
var hit_at := Vector3.ZERO
var flash := 0.0
var speed := 0.0
var last_strength := 0.0
var last_result := "No contact"

var drive_limit := INF
var cut_gain := 1.0
var pierce_gain := 1.0
var cut_speed := 0.0
var pierce_speed := 0.0
var last_type := ""
var last_region := ""
var resisted := false
var events: Array = []
var piercing := false
var contact_point := Vector3.ZERO
var contact_normal := Vector3.ZERO
var loads := {}

# Resist only continued motion into a living contact. No corrective
# transform is added to the blade and releasing or reversing is free.
func pressure(base_delta: Vector3, tip_delta: Vector3) -> float:
	var result := 0.0
	for load in loads.values():
		var movement := base_delta.lerp(tip_delta,load.along)
		if movement.length_squared() > 0.00000001:
			result = maxf(result, movement.normalized().dot(load.direction) * load.weight)
	return result

# The transverse component includes descending motion. Only tipward
# movement in the distal blade gets piercing leverage.
func effective_velocity(v: Vector3, axis: Vector3, along: float, part: Dictionary, point: Vector3) -> Vector3:
	var impact := v.slide(axis) * cut_gain
	var thrust := maxf(0, v.dot(axis)) * smoothstep(0.62, 0.9, along) * pierce_gain
	piercing = thrust > impact.length()
	if piercing:
		impact = axis * thrust
	if part.id < 0 or not part.has("va"):
		return impact
	var fraction: float = part.a.distance_to(point) / maxf(0.001, part.a.distance_to(part.b))
	var surface: Vector3 = part.va.lerp(part.vb, clampf(fraction, 0, 1))
	var closing := (impact - surface).dot(impact.normalized())
	return impact.limit_length(maxf(0, closing))


# Fraction of kinetic energy removed at contact. The remaining speed
# scales with the square root. Keep this separate from sustained pressure.
var cut_loss := 0.50
var push_loss := 0.28
var shell_loss := 0.85
var retained := 1.0
var last_loss := 0.0
var exit_speed := 0.0
const SPACING := 0.04

# Refine the entry time so array order cannot decide which target takes
# the full impact, even when two surfaces fall in the same subdivision.
func entry(a: Vector3, b: Vector3, end_a: Vector3, end_b: Vector3, part: Dictionary, radius_sq: float) -> float:
	var lo := 0.0
	var hi := 1.0
	for i in 8:
		var t := (lo+hi)*0.5
		var pair := Geometry3D.get_closest_points_between_segments(a.lerp(end_a,t), b.lerp(end_b,t), part.a, part.b)
		if pair[0].distance_squared_to(pair[1]) <= radius_sq:
			hi = t
		else:
			lo = t
	return hi

func first_hit(space, targets: Array, shoulder: Vector3, start: Array, end: Array,
		seconds: float, rise: float, threshold: float, push_threshold: float, armed: bool, touching: Dictionary) -> Dictionary:
	var a: Vector3 = end[0]
	var b: Vector3 = end[1]
	var axis: Vector3 = ((b-a)+(start[1]-start[0])).normalized()
	var base_v: Vector3 = (a-start[0]-Vector3.UP*rise)/seconds
	var tip_v: Vector3 = (b-start[1]-Vector3.UP*rise)/seconds
	cut_speed = tip_v.slide(axis).length()
	pierce_speed = maxf(0,tip_v.dot(axis))
	exit_speed = maxf(base_v.length(),tip_v.length())
	var earliest := {}
	var time := 2.0
	for enemy in targets:
		if enemy.is_queued_for_deletion() or enemy.global_position.distance_squared_to(a)>25:
			continue
		for part in enemy.parts.values():
			var pair := Geometry3D.get_closest_points_between_segments(a,b,part.a,part.b)
			var radius_sq := pow(part.radius+0.045,2)
			if pair[0].distance_squared_to(pair[1]) > radius_sq:
				continue
			var key := Vector2i(enemy.get_instance_id() & 0x7fffffff,part.get("contact_id",part.id))
			if contacts.has(key):
				touching[key] = true
				continue
			if not armed:
				continue
			var t := entry(start[0],start[1],a,b,part,radius_sq)
			if t > time:
				continue
			var hilt: Vector3 = start[0].lerp(a,t)
			var tip: Vector3 = start[1].lerp(b,t)
			pair = Geometry3D.get_closest_points_between_segments(hilt,tip,part.a,part.b)
			var along := hilt.distance_to(pair[0])/maxf(0.0001,hilt.distance_to(tip))
			# Simultaneous entry (including starting overlap) loads the
			# near end of the blade first, independent of dictionary order.
			if t == time and along >= earliest.along:
				continue
			# Keep the full contact velocity for spray. Cutting and piercing
			# still use their own effective components and momentum budget.
			var velocity := base_v.lerp(tip_v,along).limit_length(drive_limit*retained)
			var impact := effective_velocity(velocity,axis,along,part,pair[1])
			if impact.length() < (threshold if part.id < 0 else push_threshold):
				continue
			if blocked(space,shoulder,hilt) or blocked(space,hilt,pair[0]) or blocked(space,pair[0],pair[1]):
				continue
			time = t
			earliest = {"t":t, "key":key, "enemy":enemy, "part":part, "pair":pair,
				"along":along, "velocity":velocity, "impact":impact, "piercing":piercing}
	return earliest

func resolve(hit: Dictionary):
	var part: Dictionary = hit.part
	var impact: Vector3 = hit.impact
	contacts[hit.key] = true
	flash = 0.16
	hit_at = hit.pair[0]
	last_strength = impact.length()
	last_type = "Pierce" if hit.piercing else ("Downstroke" if impact.y < -1 else "Cut")
	last_region = part.get("region", "Leg %d" % (part.id+1))
	contact_normal = (hit_at-hit.pair[1]).normalized()
	if contact_normal.is_zero_approx():
		contact_normal = -impact.normalized()
	contact_point = hit.pair[1]+contact_normal*part.radius
	var outcome = hit.enemy.strike(part.id,last_strength,impact,contact_point,hit.velocity)
	last_result = outcome if outcome is String else "Hit"
	var loss := 0.0
	var mass: float = part.get("mass",1.0)
	if last_result == "Push":
		loss = push_loss * clampf(last_strength/5,0.3,1)
		loads[hit.key] = {"direction": (impact.normalized()-contact_normal*0.4).normalized(),
			"along":hit.along, "weight":clampf(0.45+last_strength*0.09,0.45,1.0)}
	elif last_result in ["Sever","Kill","Split","Break"]:
		loss = cut_loss
	elif last_result in ["Glance","Body"]:
		# Glancing contacts slide more easily than a direct blow.
		var incidence := clampf(-impact.normalized().dot(contact_normal),0.0,1.0)
		loss = shell_loss*lerpf(0.9,1,incidence)
		loads[hit.key] = {"direction": (impact.normalized()-contact_normal).normalized(),
			"along":hit.along, "weight":lerpf(1.45,1.82,incidence)*sqrt(mass)}
	if part.id >= 0:
		loss *= lerpf(0.88,1.06,hit.along)
		mass = lerpf(1.0,mass,0.35)
	loss = 1.0-pow(1.0-clampf(loss,0,0.99),mass)
	last_loss = loss
	resisted = resisted or loss > 0
	retained *= sqrt(1.0-loss)
	exit_speed *= sqrt(1.0-loss)
	events.append({"at":hit_at, "kind":last_type, "result":last_result, "loss":loss, "strength":last_strength, "along":hit.along})

# Time keeps advancing at full speed for the player. Pose progress slows
# immediately after each hit. Re-query the remaining interval from there.
func scan(space: PhysicsDirectSpaceState3D, targets: Array, shoulder: Vector3,
		old_base: Vector3, old_tip: Vector3, base: Vector3, tip: Vector3,
		dt: float, threshold: float, armed: bool, push_threshold := 0.5, height_change := 0.0,
		path := Callable()) -> float:
	resisted = false
	retained = 1.0
	events.clear()
	traces.clear()
	flash = maxf(0,flash-dt)
	var travel := maxf(base.distance_to(old_base),tip.distance_to(old_tip))
	var step := 1.0/clampi(ceili(travel/SPACING),1,128)
	var touching := {}
	var elapsed := 0.0
	var progress := 0.0
	var current := [old_base,old_tip]
	while elapsed < 0.999999:
		var interval := minf(step,1.0-elapsed)
		var next := progress+interval*retained
		var end: Array = path.call(elapsed+interval,next) if path.is_valid() else [old_base.lerp(base,next),old_tip.lerp(tip,next)]
		var hit := first_hit(space,targets,shoulder,current,end,dt*interval,height_change*interval,threshold,push_threshold,armed,touching)
		if hit:
			interval *= hit.t
			next = progress+interval*retained
			end = path.call(elapsed+interval,next) if path.is_valid() else [old_base.lerp(base,next),old_tip.lerp(tip,next)]
			touching[hit.key] = true
			resolve(hit)
		traces.append(end)
		current = end
		progress = next
		elapsed += interval
	speed = maxf(old_base.distance_to(current[0]),old_tip.distance_to(current[1]))/dt
	contacts = touching
	for key in loads.keys():
		if not contacts.has(key):
			loads.erase(key)
	return progress

func blocked(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> bool:
	if a.is_equal_approx(b):
		return false
	var ray := PhysicsRayQueryParameters3D.create(a,b,1)
	ray.hit_from_inside = true
	return not space.intersect_ray(ray).is_empty()
