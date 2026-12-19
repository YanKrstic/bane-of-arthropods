extends SceneTree

class Dummy extends Node3D:
	var parts := {0: {"id":0,"a":Vector3.UP,"b":Vector3.UP,"radius":0.12}}
	var hits := 0
	func strike(_id,_force,_v,_point,_blade_velocity):
		hits += 1

func _initialize():
	run.call_deferred()

func run():
	var target := Dummy.new()
	root.add_child(target)
	var sweep := preload("res://combat/sweep.gd").new()
	var space := target.get_world_3d().direct_space_state
	var a := Vector3(0,1,1)
	var b := Vector3(0,1,-1)
	sweep.scan(space,[target],a,a-Vector3.RIGHT,b-Vector3.RIGHT,a+Vector3.RIGHT,b+Vector3.RIGHT,0.1,2,true)
	assert(target.hits==1)
	sweep.contacts.clear()
	sweep.scan(space,[target],a,a,b,a,b,0.1,2,true)
	assert(target.hits==1)
	# Harmless overlap must not consume a subsequent tip impact.
	assert(sweep.contacts.is_empty())
	sweep.scan(space,[target],a,a+Vector3.BACK*2,b+Vector3.BACK*2,a,b+Vector3.BACK,0.1,2,true)
	assert(target.hits==2)
	sweep.scan(space,[target],a,a,b+Vector3.BACK,a,b,0.1,2,true)
	assert(target.hits==2)
	var wall := StaticBody3D.new()
	root.add_child(wall)
	wall.position = Vector3(0,1,0.5)
	var shape := BoxShape3D.new()
	shape.size = Vector3(3,2,0.1)
	preload("res://forms.gd").collider(wall,shape,Vector3.ZERO)
	await physics_frame
	await physics_frame
	sweep.contacts.clear()
	sweep.scan(space,[target],a,a-Vector3.RIGHT,b-Vector3.RIGHT,a+Vector3.RIGHT,b+Vector3.RIGHT,0.1,2,true)
	assert(target.hits==2)
	var part: Dictionary = target.parts[0]
	assert(sweep.effective_velocity(Vector3.FORWARD*6, Vector3.FORWARD, 0.8, part, Vector3.UP).length() > 3)
	assert(sweep.effective_velocity(Vector3.FORWARD*6, Vector3.FORWARD, 0.4, part, Vector3.UP).is_zero_approx())
	assert(sweep.effective_velocity(Vector3.DOWN*6, Vector3.FORWARD, 0.4, part, Vector3.UP).length() > 5)
	print("PASS sweep")
	quit()
