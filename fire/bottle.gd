extends RefCounted

const Forms = preload("res://forms.gd")
const GRAVITY := Vector3.DOWN*18.0
var bottle: Node3D
var velocity: Vector3
var age := 0.0
var wake := PackedVector3Array()

func _init(parent, origin: Vector3, target: Vector3):
	bottle = Node3D.new()
	parent.add_child(bottle)
	bottle.position = origin
	var body := Forms.rod(bottle,0.105,Color("257158"),0.88)
	Forms.link(body,Vector3.DOWN*0.23,Vector3.UP*0.11)
	var band := Forms.rod(bottle,0.11,Color("ffbd4d"),1)
	Forms.link(band,Vector3.DOWN*0.14,Vector3.UP*0.015)
	var neck := Forms.rod(bottle,0.053,Color("214338"),0.75)
	Forms.link(neck,Vector3.UP*0.11,Vector3.UP*0.27)
	Forms.orb(bottle,Vector3.UP*0.29,0.077,Color("fff482"))
	var delta := target-origin
	var time := maxf(0.48,0.4+delta.slide(Vector3.UP).length()*0.065)
	velocity = delta/time-GRAVITY*time*0.5

func advance(space, dt: float) -> Dictionary:
	var pos := bottle.position
	wake.push_back(pos)
	if wake.size()>11:
		wake.remove_at(0)
	var next := pos+(velocity+GRAVITY*dt*0.5)*dt
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(pos,next,1))
	velocity += GRAVITY*dt
	bottle.position = next
	bottle.rotate_x(9*dt)
	age += dt
	return hit
