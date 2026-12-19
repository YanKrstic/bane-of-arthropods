extends "res://tests/controls.gd"

class Target extends Node3D:
	var parts := {}
	func strike(id,force,_velocity,_point,_blade_velocity):
		if force>8:
			parts.erase(id)
			return "Sever"
		return "Push"

func run():
	root.size = Vector2i(1280,720)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(4)
	var player = current_scene.get_node("Player")
	var sword = player.get_node("Sword")
	player.rotation.y = 0
	grip(true)
	var limit := deg_to_rad(sword.half_angle_degrees)
	aim(sword,limit,2.4)
	await settle()
	var dummy := Target.new()
	current_scene.add_child(dummy)
	dummy.add_to_group("damageable")
	var tip: Vector3 = sword.previous[1]
	var point := tip.rotated(Vector3.UP,-0.055)
	dummy.parts[0] = {"a":point,"b":point,"id":0,"radius":0.02}
	var max_turn := deg_to_rad(player.overflow_degrees_per_second)/60
	aim(sword,limit+0.16,2.4)
	await physics_frame
	print("loaded turn ",player.overflow," of ",max_turn," recovery ",sword.recovery_left)
	assert(player.overflow>0.02 and player.overflow<max_turn*0.9)
	assert(sword.swing_cuts==1 and sword.recovery_left>0)
	assert(sword.previous[1].distance_to(sword.sweep.traces.back()[1])<0.0001)
	var yaw: float = player.rotation.y
	aim(sword,0.3,2.4)
	await settle(2)
	assert(sword.pose.x<limit-0.1 and sword.recovery_left==0)
	assert(sword.swing_cuts==0 and is_equal_approx(yaw,player.rotation.y))
	await settle()
	assert(sword.pose.distance_to(sword.goal)<0.001)
	# A single flick starts turning before the arm reaches its limit.
	aim(sword,2.6,2.4)
	await physics_frame
	assert(is_equal_approx(player.overflow,max_turn) and sword.pose.x<limit-0.2)
	await settle(10)
	assert(absf(angle_difference(yaw,player.rotation.y)+2.6-limit)<0.001)
	await settle()
	# With the arm settled, a pending turn still sweeps but adds no damage.
	aim(sword,limit+0.8,2.4)
	await physics_frame
	var next: Vector3 = sword.previous[1].rotated(Vector3.UP,-0.1)
	dummy.parts[1] = {"a":next,"b":next,"id":1,"radius":0.02}
	await physics_frame
	assert(player.overflow>0 and sword.sweep.events.is_empty() and dummy.parts.has(1))
	yaw = player.rotation.y
	aim(sword,limit+0.2,2.4)
	await settle(5)
	assert(player.rotation.y==yaw and player.pending_turn==0)
	print("PASS brake")
	quit()
