extends RefCounted

const Forms = preload("res://forms.gd")

static func create(source, at: Vector3, mass: float, corpse := false) -> RigidBody3D:
	var parent = source.get_parent()
	var tree: SceneTree = source.get_tree()
	while tree.get_node_count_in_group("debris") >= parent.debris_limit:
		var oldest := tree.get_first_node_in_group("debris")
		oldest.remove_from_group("debris")
		oldest.queue_free()
	var body := RigidBody3D.new()
	body.collision_layer = 0
	body.collision_mask = 1
	body.can_sleep = true
	body.mass = mass
	body.linear_damp = 0.72
	body.angular_damp = 3.4
	var material := PhysicsMaterial.new()
	material.friction = 0.92
	material.bounce = 0.02
	body.physics_material_override = material
	body.position = at
	parent.add_child(body)
	body.add_to_group("debris")
	if corpse:
		body.add_to_group("corpses")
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
	capsule(body, leg.knee, leg.foot.move_toward(leg.knee,0.06*leg.factor), 0.05*leg.factor)

static func mount_shell(body: RigidBody3D, shell: Node3D, radius: float, length_scale := 1.0):
	# Broad flat caps give the body stable resting faces even without legs.
	var points := PackedVector3Array()
	var orientation := shell.global_basis.orthonormalized()
	for level in [-1,0,1]:
		var width := 1.0 if level==0 else 0.68
		for i in 8:
			var angle := TAU*i/8.0
			var vertex := Vector3(cos(angle)*width,level*0.76,sin(angle)*width*length_scale)
			points.append(orientation*vertex*radius)
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	shape.margin = 0.01
	Forms.collider(body,shape,body.to_local(shell.global_position))
	shell.reparent(body)

# Approximate inertia around the part's centre. A central cut adds no spin.
static func launch(body: RigidBody3D, motion: Vector3, impact: Vector3, point: Vector3, radius: float):
	var change := (impact*0.14/body.mass).limit_length(3.2)
	var arm := (point-body.global_position).limit_length(radius*1.5)
	body.linear_velocity = motion.limit_length(3)+change
	body.angular_velocity = (arm.cross(change)/(0.65*radius*radius)).limit_length(5.5)

static func retire(spider, impulse: Vector3, split: bool, contact: Vector3):
	spider.occupancy.forget(spider)
	spider.remove_from_group("spiders")
	spider.remove_from_group("damageable")
	spider.set_physics_process(false)
	spider.parts.clear()
	var k: float = spider.size_factor
	var center: Vector3 = spider.thorax.global_position
	var back: Vector3 = spider.abdomen.global_position
	var front := create(spider,center if split else center.lerp(back,0.5),k*k*(1.65 if split else 2.8),true)
	var rear := front
	if split:
		# Retain a short charred stump if the bridge was burning.
		var bridge = spider.fire.parts.get(spider.waist.get_instance_id())
		if bridge and (bridge.remaining>0 or bridge.charred>0):
			spider.waist.position -= spider.waist.basis.y*0.34
			spider.waist.scale.y *= 0.32
			spider.waist.reparent(front)
		rear = create(spider,back,1.15*k*k,true)
		# A small opening impulse scales with the actual cut.
		var spread: Vector3 = spider.basis.z*minf(0.65,impulse.length()*0.035)
		launch(front,spider.motion-spread,impulse,contact,0.85*k)
		launch(rear,spider.motion+spread,impulse,contact,0.54*k)
	else:
		spider.waist.reparent(front)
		launch(front,spider.motion,impulse*0.4,contact,1.15*k)
	mount_shell(front,spider.thorax,0.51*k)
	mount_shell(rear,spider.abdomen,0.54*k)
	for leg in spider.legs:
		mount_leg(front,leg)
	spider.legs.clear()
	spider.queue_free()
