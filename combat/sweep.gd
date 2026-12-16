extends RefCounted

# Capsules are supplied as two world endpoints and a radius. A sphere has equal endpoints.
var contacts := {}
var traces: Array = []
var hit_at := Vector3.ZERO
var flash := 0.0
var speed := 0.0
var last_strength := 0.0
var last_result := "No contact"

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


func scan(space: PhysicsDirectSpaceState3D, targets: Array, shoulder: Vector3,
		old_base: Vector3, old_tip: Vector3, base: Vector3, tip: Vector3,
		dt: float, threshold: float, armed: bool, push_threshold := 0.5, height_change := 0.0):
	resisted = false
	events.clear()
	# Use the midpoint axis to avoid counting pitch/yaw rotation as thrust.
	var axis := ((tip-base) + (old_tip-old_base)).normalized()
	var base_v := (base-old_base-Vector3.UP*height_change)/dt
	var tip_v := (tip-old_tip-Vector3.UP*height_change)/dt
	cut_speed = tip_v.slide(axis).length()
	pierce_speed = maxf(0, tip_v.dot(axis))
	var travel := maxf(base.distance_to(old_base),tip.distance_to(old_tip))
	speed = travel/dt
	flash = maxf(0,flash-dt)
	traces.clear()
	var touching := {}
	var next_loads := {}
	var count := maxi(1,ceili(travel/0.045))
	for i in range(1,count+1):
		var t := float(i)/count
		var a := old_base.lerp(base,t)
		var b := old_tip.lerp(tip,t)
		traces.append([a,b])
		for enemy in targets:
			if enemy.is_queued_for_deletion() or enemy.global_position.distance_squared_to(a)>25:
				continue
			for part in enemy.parts.values():
				var pair := Geometry3D.get_closest_points_between_segments(a,b,part.a,part.b)
				var p := pair[0]
				if p.distance_squared_to(pair[1]) > pow(part.radius+0.045,2):
					continue
				var key: Vector2i = Vector2i(enemy.get_instance_id() & 0x7fffffff,part.get("contact_id",part.id))
				if contacts.has(key):
					touching[key] = true
					if loads.has(key):
						next_loads[key] = loads[key]
					continue
				if not armed:
					continue
				var along := a.distance_to(p)/a.distance_to(b)
				var v := base_v.lerp(tip_v,along)
				var impact := effective_velocity(v, axis, along, part, pair[1])
				var force := impact.length()
				var minimum := threshold if part.id < 0 else push_threshold
				if force < minimum:
					continue
				if blocked(space,shoulder,a) or blocked(space,a,p) or blocked(space,p,pair[1]):
					continue
				contacts[key] = true
				touching[key] = true
				flash = 0.16
				hit_at = p
				last_strength = force
				last_type = "Pierce" if piercing else ("Downstroke" if impact.y < -1 else "Cut")
				last_region = part.get("region", "Leg %d" % (part.id+1))
				contact_normal = (p-pair[1]).normalized()
				if contact_normal.is_zero_approx():
					contact_normal = -impact.normalized()
				contact_point = pair[1]+contact_normal*part.radius
				var outcome = enemy.strike(part.id, force, impact, contact_point)
				last_result = outcome if outcome is String else "Hit"
				if last_result == "Push":
					resisted = true
					next_loads[key] = {"direction": (impact.normalized()-contact_normal*0.4).normalized(),
						"along":along, "weight":clampf(0.45+force*0.09,0.45,1.0)}
				events.append({"at":p, "kind":last_type, "result":last_result})
				if enemy.is_queued_for_deletion():
					break
	contacts = touching
	loads = next_loads

func blocked(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> bool:
	if a.is_equal_approx(b):
		return false
	var ray := PhysicsRayQueryParameters3D.create(a,b,1)
	ray.hit_from_inside = true
	return not space.intersect_ray(ray).is_empty()
