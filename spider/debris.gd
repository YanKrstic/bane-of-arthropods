extends RefCounted

const Forms = preload("res://forms.gd")

static func create(spider, at: Vector3, velocity: Vector3, corpse := false) -> RigidBody3D:
	var parent = spider.get_parent()
	var tree: SceneTree = spider.get_tree()
	while tree.get_node_count_in_group("debris") >= parent.debris_limit:
		var oldest := tree.get_first_node_in_group("debris")
		oldest.remove_from_group("debris")
		oldest.queue_free()
	var body := RigidBody3D.new()
	body.collision_layer = 0
	body.collision_mask = 1
	body.can_sleep = true
	body.position = at
	parent.add_child(body)
	body.add_to_group("debris")
	if corpse:
		body.add_to_group("corpses")
	body.linear_velocity = spider.motion.limit_length(3) + velocity.limit_length(4) + Vector3.UP*1.1
	body.angular_velocity = Vector3(2.5,1,3)
	var timer := body.create_tween()
	timer.tween_interval(parent.debris_lifetime)
	timer.tween_callback(body.queue_free)
	return body

static func capsule(body: RigidBody3D, a: Vector3, b: Vector3, radius: float):
	var shape := CapsuleShape3D.new()
	shape.radius = radius
	shape.height = a.distance_to(b) + radius*2
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position = body.to_local((a+b)/2)
	node.basis = Basis(Quaternion(Vector3.UP, (b-a).normalized()))
	body.add_child(node)

static func mount_leg(body: RigidBody3D, leg):
	var frame: Transform3D = leg.global_transform
	leg.reparent(body)
	leg.top_level = false
	leg.global_transform = frame
	capsule(body, leg.hip, leg.knee, 0.085*leg.factor)
	capsule(body, leg.knee, leg.foot, 0.05*leg.factor)

static func mount_shell(body: RigidBody3D, shell: Node3D, radius: float):
	var shape := SphereShape3D.new()
	shape.radius = radius
	Forms.collider(body, shape, body.to_local(shell.global_position))
	shell.reparent(body)

static func retire(spider, impulse: Vector3, split: bool):
	spider.remove_from_group("spiders")
	spider.remove_from_group("damageable")
	spider.set_physics_process(false)
	spider.parts.clear()
	var spread: Vector3 = spider.basis.z * 2.3 if split else Vector3.ZERO
	var front := create(spider, spider.position, impulse.limit_length(1.5)-spread, true)
	var rear := front
	if split:
		rear = create(spider, spider.abdomen.global_position, impulse.limit_length(1.5)+spread, true)
	else:
		spider.waist.reparent(front)
	mount_shell(front, spider.thorax, 0.51*spider.size_factor)
	mount_shell(rear, spider.abdomen, 0.54*spider.size_factor)
	for leg in spider.legs:
		mount_leg(front, leg)
	spider.legs.clear()
	spider.queue_free()
