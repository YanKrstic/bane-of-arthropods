extends RefCounted

# Capsules are supplied as two world endpoints and a radius. A sphere has equal endpoints.
var contacts := {}
var traces: Array = []
var hit_at := Vector3.ZERO
var flash := 0.0
var speed := 0.0
var last_strength := 0.0
var last_result := "No contact"

# Ignore vertical motion on steps and pulling along the blade. A closing
# limb can never amplify a parked or slow blade into a severing blow.
func effective_velocity(v: Vector3, axis: Vector3, along: float, part: Dictionary, point: Vector3) -> Vector3:
	var planar := v.slide(Vector3.UP)
	var impact := planar.slide(axis)
	var thrust := planar.dot(axis)
	if along > 0.86 and thrust > impact.length():
		impact = axis * thrust
	if part.id < 0 or not part.has("va"):
		return impact
	var fraction: float = part.a.distance_to(point) / maxf(0.001, part.a.distance_to(part.b))
	var surface: Vector3 = part.va.lerp(part.vb, clampf(fraction, 0, 1))
	var closing := (impact - surface).dot(impact.normalized())
	return impact.limit_length(maxf(0, closing))


func scan(space: PhysicsDirectSpaceState3D, targets: Array, shoulder: Vector3,
		old_base: Vector3, old_tip: Vector3, base: Vector3, tip: Vector3,
		dt: float, threshold: float, armed: bool, push_threshold := 0.5):
	var travel := maxf(base.distance_to(old_base),tip.distance_to(old_tip))
	speed = travel/dt
	flash = maxf(0,flash-dt)
	traces.clear()
	var touching := {}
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
				var key: Vector2i = Vector2i(enemy.get_instance_id() & 0x7fffffff,part.id)
				touching[key] = true
				if not armed or contacts.has(key):
					continue
				var along := a.distance_to(p)/a.distance_to(b)
				var v := (base-old_base).lerp(tip-old_tip,along)/dt
				var axis := (b-a).normalized()
				var impact := effective_velocity(v, axis, along, part, pair[1])
				var force := impact.length()
				var minimum := threshold if part.id < 0 else push_threshold
				if force < minimum:
					continue
				if blocked(space,shoulder,a) or blocked(space,a,p) or blocked(space,p,pair[1]):
					continue
				contacts[key] = true
				flash = 0.16
				hit_at = p
				last_strength = force
				enemy.strike(part.id, force, impact)
				last_result = "Body"
				if part.id >= 0:
					last_result = "Push" if enemy.parts.has(part.id * 2) else "Sever"
	contacts = touching

func blocked(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> bool:
	if a.is_equal_approx(b):
		return false
	var ray := PhysicsRayQueryParameters3D.create(a,b,1)
	ray.hit_from_inside = true
	return not space.intersect_ray(ray).is_empty()
