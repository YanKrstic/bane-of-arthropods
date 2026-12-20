extends "res://tests/controls.gd"

func run():
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(4)
	var p = current_scene.get_node("Player")
	var sword = p.get_node("Sword")
	var rig = p.rig
	var part = current_scene.get_node("Fire").player_part
	part.sync(p)
	assert(part.actor()==p and is_equal_approx(part.b.y-p.position.y,1.53*p.BODY_SCALE))
	var shape = p.find_children("*","CollisionShape3D",false,false)[0].shape
	assert(is_equal_approx(shape.height,1.85*1.22) and is_equal_approx(shape.radius,0.32*1.22))
	assert(is_equal_approx(rig.model.scale.x,1.22) and sword.global_basis.get_scale().is_equal_approx(Vector3.ONE))
	assert(is_equal_approx(sword.blade_length,1.61) and is_equal_approx(sword.attack_height,1.05))
	assert(rig.fill.light_cull_mask & rig.skin.layers and not (rig.fill.light_cull_mask & sword.blade.layers))
	var bones = rig.skeleton
	print("bones ",rig.ids," shoulder ",rig.rest.UpperR.origin)
	assert(bones.get_bone_count()>=16 and rig.skin.skin!=null)
	assert(rig.rest.UpperR.origin.distance_to(Vector3(0.29,1.395,0))<0.001)
	for pitch in [0.0,0.5,1.0,deg_to_rad(80)]:
		for angle in range(-78,79,3):
			for radius in [sword.min_extension,sword.max_extension]:
				sword.pose = Vector2(deg_to_rad(angle),radius)
				sword.pitch = pitch
				sword.solve_arm(sword.pose,pitch)
				rig.update(p,sword,0.016)
				var grip: Transform3D = bones.get_bone_global_pose(rig.ids.GripR)
				assert(grip.is_finite() and bones.to_global(grip.origin).distance_to(sword.hand.global_position)<0.0001)
				var elbow: Vector3 = bones.get_bone_global_pose(rig.ids.LowerR).origin
				assert(is_equal_approx(elbow.distance_to(grip.origin),0.43))
				assert(is_equal_approx(elbow.distance_to(bones.get_bone_global_pose(rig.ids.UpperR).origin),0.43))
				var axis: Vector3 = (grip.basis*rig.rest.GripR.basis.inverse()).y
				assert(axis.distance_to(sword.blade_axis(sword.pose.x,pitch))<0.0001)
	sword.previous = []
	grip(true)
	key(KEY_W,true)
	for i in 48:
		await physics_frame
		var grip_position: Vector3 = bones.to_global(bones.get_bone_global_pose(rig.ids.GripR).origin)
		assert(grip_position.distance_to(sword.hand.global_position)<0.001)
		assert(sword.blade.to_global(Vector3.UP*0.5).distance_to(sword.previous[1])<0.001)
		assert(sword.blade.to_global(Vector3.DOWN*0.5).distance_to(sword.previous[0])<0.001)
	assert(rig.stride.length()>0.2)
	print("PASS rig")
	quit()
