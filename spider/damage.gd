extends RefCounted

# Non-negative IDs always address legs. The waist sits in the sword plane
# between the shells, slightly above the centre of the thorax.
const FRONT = -1
const REAR = -2
const WAIST = -3
const ABDOMEN = Vector3(0,0,1.23)
const NECK_A = Vector3(0,0.12,0.40)
const NECK_B = Vector3(0,0.12,0.83)

static func capsule(id: int, a: Vector3, b: Vector3, radius: float) -> Dictionary:
	return {"id":id,"a":a,"b":b,"radius":radius}

static func update_segment(parts: Dictionary, key: int, segment: Dictionary, dt: float):
	if dt > 0 and parts.has(key):
		segment.va = (segment.a - parts[key].a) / dt
		segment.vb = (segment.b - parts[key].b) / dt
	parts[key] = segment

static func sync(spider, dt := 0.0):
	var parts: Dictionary = spider.parts
	var frame: Transform3D = spider.global_transform
	parts[WAIST] = capsule(WAIST, frame*Vector3(0,0.12,0.55), frame*Vector3(0,0.12,0.70), 0.14)
	parts[WAIST].region = "Waist"
	parts[FRONT] = capsule(FRONT, frame.origin, frame.origin, 0.51)
	parts[FRONT].region = "Front"
	parts[REAR] = capsule(REAR, frame*(ABDOMEN-Vector3.BACK*0.035), frame*(ABDOMEN+Vector3.BACK*0.035), 0.52)
	parts[REAR].region = "Abdomen"
	# Both shells draw from one health pool. A blade spanning both may
	# still reach the separate waist, but must not drain health twice.
	parts[REAR].contact_id = FRONT
	for leg in spider.legs:
		update_segment(parts, leg.index*2, capsule(leg.index,leg.hip,leg.knee,0.127), dt)
		update_segment(parts, leg.index*2+1, capsule(leg.index,leg.knee,leg.foot,0.108), dt)

static func detach(spider, leg, velocity: Vector3):
	spider.parts.erase(leg.index*2)
	spider.parts.erase(leg.index*2+1)
	spider.legs.erase(leg)
	var debris := RigidBody3D.new()
	debris.collision_layer = 0
	debris.collision_mask = 1
	debris.position = leg.knee
	spider.get_parent().add_child(debris)
	var ball := SphereShape3D.new()
	ball.radius = 0.15
	preload("res://forms.gd").collider(debris,ball,Vector3.ZERO)
	leg.reparent(debris)
	leg.top_level = false
	leg.position = -debris.position
	debris.linear_velocity = velocity.limit_length(3)+Vector3.UP*2
	debris.angular_velocity = Vector3(3,2,5)
	var tween := debris.create_tween()
	tween.tween_interval(3)
	tween.tween_callback(debris.queue_free)


static func split(spider, velocity: Vector3):
	# Reuse both original shell meshes. Debris collides only with terrain.
	for rear in [false, true]:
		var shell: Node3D = spider.abdomen if rear else spider.thorax
		var body := RigidBody3D.new()
		body.collision_layer = 0
		body.collision_mask = 1
		spider.get_parent().add_child(body)
		body.global_transform = shell.global_transform
		shell.reparent(body)
		var sphere := SphereShape3D.new()
		sphere.radius = 0.5
		preload("res://forms.gd").collider(body, sphere, Vector3.ZERO)
		var side := 1.0 if rear else -1.0
		body.linear_velocity = spider.basis.z * side * 2.4 + Vector3.UP*2 + velocity.limit_length(1.3)
		body.angular_velocity = Vector3(side*4, 2, 1)
		var tween := body.create_tween()
		tween.tween_interval(2.5)
		tween.tween_callback(body.queue_free)
	spider.parts.clear()
	spider.queue_free()
