extends Node

const Impact = preload("res://centipede/impact.gd")
const Cell = preload("res://centipede/cell.gd")
const Trail = preload("res://centipede/trail.gd")
const Surface = preload("res://centipede/surface.gd")
const Debris = preload("res://spider/debris.gd")

var brain := preload("res://centipede/behavior.gd").new()
var config
var player: CharacterBody3D
var cells := []
var trail := []
var pace := 0.0
var motion := Vector3.ZERO

var travel := 0.0
var steering := 1.0
var blocked := false

func _ready():
	add_to_group("centipedes")

func build(at: Vector3, forward: Vector3, count: int):
	brain.choose(config)
	for i in count:
		var frame := {"p":at+Vector3.UP*config.clearance-forward*config.spacing*i,
			"f":forward,"n":Vector3.UP,"mode":"Floor"}
		trail.append(frame)
		var cell := Cell.new()
		add_child(cell)
		cell.setup(config.next_id(),config,frame)
		cell.cursor = i
		cells.append(cell)
		if i==0:
			cell.promote()
		else:
			cell.connect_to(cells[i-1])

func heading(target: Vector3, ds: float) -> Vector3:
	var front: Vector3 = trail[0].f.slide(Vector3.UP).normalized()
	var desired := target.slide(Vector3.UP).normalized()
	if desired.is_zero_approx():
		desired = front
	var angle := front.signed_angle_to(desired,Vector3.UP)
	if absf(angle)>2.85:
		angle = PI*steering
	elif absf(angle)>0.2:
		steering = signf(angle)
	angle += sin(travel*2.1)*config.undulation
	var limit: float = deg_to_rad(config.bend_degrees)*ds/config.spacing*(1.2 if cells.size()<=5 else 1.0)
	for i in range(3,cells.size()):
		var to_cell: Vector3 = cells[i].position-trail[0].p
		if to_cell.length()<1.9 and front.dot(to_cell)>0:
			angle = -signf(front.signed_angle_to(to_cell,Vector3.UP))*PI
			break
	return front.rotated(Vector3.UP,clampf(angle,-limit,limit))

func advance(space, desired: Vector3, distance: float, dt: float, locked := false):
	var frame: Dictionary = trail[0]
	var aim: Vector3 = heading(desired,distance) if frame.mode=="Floor" else frame.f
	if locked:
		aim = desired
	var next := Surface.step(space,frame,aim,distance,config.clearance)
	if locked and (next.mode!="Floor" or absf(next.p.y-frame.p.y)>0.11):
		blocked = true
		return
	motion = (next.p-frame.p)/dt
	blocked = motion.is_zero_approx() and distance>0
	if blocked:
		return
	travel += motion.length()*dt
	trail.push_front(next)
	Trail.follow(cells,trail,config.spacing)

func _physics_process(dt):
	var space := player.get_world_3d().direct_space_state
	brain.tick(self,space,dt)

func impact(cell, impulse: Vector3, contact: Vector3):
	Impact.push(cells,cells.find(cell),impulse,contact)

func animate(space,dt: float):
	Impact.solve(cells,dt,config)
	var previous = null
	for cell in cells:
		cell.update_pose(previous,space,dt,config.gait_cycles_per_meter)
		previous = cell

# Transfer the original nodes, including all their solver state. Sword
# contacts stay keyed by cell instance, even during the remainder of this tick.
func destroy_cell(cell, impulse: Vector3, contact: Vector3):
	var index := cells.find(cell)
	if index<0:
		return
	var rear := cells.slice(index+1)
	cells.resize(index)
	# Use the sweep's contact once, before either fragment is transferred.
	get_tree().call_group("blood","burst",contact,impulse,cells.size()>=3 and rear.size()>=3)
	discard(cell,impulse,contact)
	if rear.size()>=3:
		var child = config.new_chain()
		child.pace = pace
		child.travel = travel
		child.motion = rear[0].velocity
		var offset: int = rear[0].cursor
		child.trail = [rear[0].sample]+trail.slice(offset)
		child.cells = rear
		for survivor in rear:
			survivor.reparent(child)
			survivor.cursor -= offset-1
		rear[0].cursor = 0
		rear[0].promote(config.regeneration_time)
		child.brain.choose(config,true)
	else:
		for dead in rear:
			discard(dead,impulse*0.4,contact)
	if cells.size()>=3:
		brain.choose(config,true)
	else:
		for dead in cells:
			discard(dead,impulse*0.4,contact)
		cells.clear()
		remove_from_group("centipedes")
		set_physics_process(false)
		queue_free()

func discard(cell, impulse: Vector3, contact: Vector3):
	cell.parts.clear()
	cell.remove_from_group("damageable")
	cell.remove_from_group("cells")
	cell.joint.hide()
	var body := Debris.create(self,cell.position,cell.mass,true)
	Debris.launch(body,cell.velocity,impulse,contact,cell.radius*1.6)
	Debris.mount_shell(body,cell,cell.radius,cell.shell.scale.z)
	for leg in cell.legs:
		Debris.capsule(body,leg.knee,leg.foot.move_toward(leg.knee,0.05),0.043)
