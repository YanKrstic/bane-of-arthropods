extends RefCounted

static func capsule(id: int, a: Vector3, b: Vector3, radius: float) -> Dictionary:
	return {"id":id,"a":a,"b":b,"radius":radius}

static func update_segment(parts: Dictionary, key: int, segment: Dictionary, dt: float):
	if dt > 0 and parts.has(key):
		segment.va = (segment.a - parts[key].a) / dt
		segment.vb = (segment.b - parts[key].b) / dt
	parts[key] = segment

static func sync(spider, dt := 0.0):
	var parts: Dictionary = spider.parts
	parts[-1] = capsule(-1,spider.position,spider.transform*Vector3(0,0,0.72),0.54)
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
