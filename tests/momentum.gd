extends SceneTree

class Rack extends Node3D:
	var parts := {}
	func strike(id,force,_v,_point,_blade_velocity):
		if force>8:
			parts.erase(id)
			return "Sever"
		return "Push"

func _initialize():
	run.call_deferred()

func run():
	var dummy := Rack.new()
	root.add_child(dummy)
	var sweep := preload("res://combat/sweep.gd").new()
	var a := Vector3(0,1,0.5)
	var b := Vector3(0,1,-0.5)
	var offset := Vector3.RIGHT*0.2
	for speed in [11.0,24.0]:
		sweep.contacts.clear()
		# Reverse insertion order. Both entries occur in one 4 cm slice.
		for id in [2,1,0]:
			var x := [0.109,0.12,0.255][id] as float
			var pt := Vector3(x,1,0)
			dummy.parts[id] = {"a":pt,"b":pt,"id":id,"radius":0.02}
		var progress := sweep.scan(dummy.get_world_3d().direct_space_state,[dummy],a,
			a,b,a+offset,b+offset,0.2/speed,2,true)
		var hits := sweep.events
		print(speed," m/s -> ",hits," progress ",progress)
		assert(hits.size()==2 and hits[0].result=="Sever" and not dummy.parts.has(0))
		assert(absf(hits[1].strength - speed*sqrt(1.0-0.50*0.97))<0.01)
		assert(hits[1].result == ("Push" if speed<12 else "Sever"))
		assert(progress<0.75 and sweep.traces.back()[1].is_equal_approx(b+offset*progress))
		assert(sweep.exit_speed<speed*0.65 and dummy.parts.has(2))
	print("PASS momentum")
	quit()
