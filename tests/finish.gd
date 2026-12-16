extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await physics_frame
	var spawner = current_scene.get_node("Spawner")
	var blade = current_scene.get_node("Player/Sword")
	for k in [0.85,1.0,1.15]:
		var s = spawner.create(Vector3(3,0,0),k)
		for i in 6:
			s.strike(i,10,Vector3.LEFT)
		for i in 65:
			await physics_frame
		assert(s.attack.state=="Incapacitated" and s.legs.size()==2)
		for i in 2:
			var knee: Vector3 = s.legs[0].knee
			print("size ",k," down knee ",knee.y)
			knee.y = blade.attack_height
			var side := Vector3.RIGHT*0.09
			var step := Vector3.BACK*0.2
			blade.sweep.scan(s.get_world_3d().direct_space_state,[s],knee-side,
				knee-side-step,knee+side-step,knee-side+step,knee+side+step,0.04,2,true)
			assert(s.legs.size()==1-i and blade.sweep.last_region.begins_with("Leg"))
		assert(s.is_queued_for_deletion())
		await physics_frame
	print("PASS finish")
	quit()
