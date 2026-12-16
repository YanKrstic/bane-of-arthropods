extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var sword = current_scene.get_node("Player/Sword")
	for step in 11:
		var elevation := deg_to_rad(sword.guard_degrees)*step/10
		for radius in 11:
			var extension := lerpf(sword.min_extension,sword.max_extension,radius/10.0)
			var previous := Vector3.ZERO
			for degree in range(-78,79,2):
				var target := Vector2(deg_to_rad(degree),extension)
				var hand: Vector3 = sword.solve_arm(target,elevation)
				assert(absf(sword.shoulder.distance_to(sword.elbow)-sword.ARM_SEGMENT)<0.0001)
				assert(absf(sword.elbow.distance_to(hand)-sword.ARM_SEGMENT)<0.0001)
				assert(hand == sword.hand.position and sword.arm_extension < 1.0)
				if step==0 and radius==10:
					assert(sword.arm_extension>0.99)
				if degree>-78:
					assert(previous.distance_to(sword.elbow)<0.045)
				previous = sword.elbow
				for pt in [sword.elbow, hand, sword.elbow.lerp(hand,0.5)]:
					assert(pt.x>0.325 or pt.z < -0.215)
	print("PASS arm")
	quit()
