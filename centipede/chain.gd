extends Node

const Impact = preload("res://centipede/impact.gd")
const Cell = preload("res://centipede/cell.gd")
const Trail = preload("res://centipede/trail.gd")
const Surface = preload("res://centipede/surface.gd")
const Debris = preload("res://spider/debris.gd")

var reaction := preload("res://fire/response.gd").new()
var brain := preload("res://centipede/behavior.gd").new()
@onready var fire = $"../../Fire"
@onready var occupancy = $"../../Occupancy"
var config
var player: CharacterBody3D
var cells := []
var trail := []
var pace := 0.0
var motion := Vector3.ZERO

var travel := 0.0
var steering := 1.0
var blocked := false
var detour := Vector3.ZERO
var detour_time := 0.0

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
		preload("res://fire/anatomy.gd").cell(fire,cell,cells[i-1] if i else null)
	occupancy.chain(self)

func heading(target: Vector3, ds: float) -> Vector3:
	var front: Vector3 = trail[0].f.slide(Vector3.UP).normalized()
	var desired: Vector3 = occupancy.steer(self,target.normalized(),pace,Vector3.UP,true).slide(Vector3.UP).normalized()
	if detour_time>0:
		desired = detour.slide(Vector3.UP).normalized()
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
	detour_time = maxf(0,detour_time-dt)
	var frame: Dictionary = trail[0]
	# Begin the turn before reaching a non-climbable cave rim. A long
	# articulated body cannot turn on the spot after a failed step.
	if not locked and frame.mode=="Floor" and detour_time<=0 and get_tree().has_group("cave_boundary"):
		var eye: Vector3 = frame.p+Vector3.UP*Surface.BEND
		var wall := Surface.ray(space,eye,eye+frame.f*3.25)
		if wall and wall.collider.is_in_group("cave_boundary"):
			var tangent: Vector3 = wall.normal.cross(Vector3.UP).normalized()
			if tangent.dot(desired)<0:
				tangent = -tangent
			detour = tangent+wall.normal*0.65
			detour_time = 0.64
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
	trail.push_front(next)
	Trail.follow(cells,trail,config.spacing,false)
	var obstruction: Dictionary = occupancy.chain_blocked(self)
	if obstruction:
		trail.pop_front()
		Trail.follow(cells,trail,config.spacing)
		motion = Vector3.ZERO
		blocked = true
		if not locked:
			yield_space(space,obstruction,dt)
		return
	travel += motion.length()*dt
	Trail.trim_tail(cells,trail)

func _physics_process(dt):
	var space := player.get_world_3d().direct_space_state
	reaction.update(fire,self,cells[0].position,player.position,dt)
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
func destroy_cell(cell, impulse: Vector3, contact: Vector3, blade_velocity: Vector3):
	var index := cells.find(cell)
	if index<0:
		return
	var reserved: Vector3 = occupancy.bodies[self][0].reserved
	var rear := cells.slice(index+1)
	cells.resize(index)
	# Use the sweep's contact once, before either fragment is transferred.
	if not impulse.is_zero_approx():
		spray_cut(cell,contact,impulse,blade_velocity,rear)
	occupancy.forget(self)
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
		occupancy.chain(child)
	else:
		for dead in rear:
			discard(dead,impulse*0.4,contact)
	if cells.size()>=3:
		occupancy.chain(self)
		occupancy.reserve(self,reserved)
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

# Move a short section of the recorded route sideways on continuous
# floors. Re-sample the links together instead of bending one joint away.
func yield_space(space, obstruction: Dictionary, dt: float):
	var at: int = obstruction.index
	var frame: Dictionary = cells[at].sample
	if frame.mode!="Floor":
		return
	var away: Vector3 = obstruction.normal.slide(frame.n).normalized()
	if away.is_zero_approx():
		away = frame.f.cross(frame.n)
	var lateral: Vector3 = frame.f.cross(frame.n)
	if lateral.dot(away)<0:
		lateral = -lateral
	var direction := (away+lateral*0.85).normalized()
	var shift: Vector3 = direction*occupancy.correction_speed*dt*0.7
	if at<=1:
		detour = lateral+away*0.5
		detour_time = 0.46
	var changes := {}
	var start: int = cells[at].cursor
	for sign_step in [-1,1]:
		var j := start if sign_step<0 else start+1
		var span := []
		var distance := 0.0
		var last: Vector3 = frame.p
		while j>=0 and j<trail.size():
			var row: Dictionary = trail[j]
			distance += last.distance_to(row.p)
			if distance>2.5 or row.mode!="Floor":
				break
			if not occupancy.supported(space,row.p-row.n*config.clearance,row.n,shift) \
					or Surface.ray(space,row.p,row.p+direction*(config.radius+shift.length())):
				break
			span.append([j,distance])
			last = row.p
			j += sign_step
		if j<0 or j>=trail.size():
			distance = 2.5
		if distance<0.48:
			return
		for entry in span:
			var moved: Dictionary = trail[entry[0]].duplicate()
			moved.p += shift.slide(moved.n)*(1-smoothstep(0,distance,entry[1]))
			changes[entry[0]] = moved
	# A sideways yield can free the head but push a follower into another
	# chain. Validate the resampled chord positions before committing it.
	var original := trail.duplicate()
	for j in changes:
		trail[j] = changes[j]
	Trail.follow(cells,trail,config.spacing,false)
	if occupancy.chain_blocked(self,true):
		trail = original
		Trail.follow(cells,trail,config.spacing)
	else:
		Trail.trim_tail(cells,trail)

func spray_cut(cell,contact: Vector3,impulse: Vector3,blade_velocity: Vector3,rear: Array):
	var spray := blade_velocity.normalized()*impulse.length() if blade_velocity!=Vector3.ZERO else impulse
	get_tree().call_group("blood","wound",cell.shell,contact,spray,cells.size()>=3 and rear.size()>=3)
	for neighbor in [cells.back() if cells else null,rear.front() if rear else null]:
		if neighbor:
			get_tree().call_group("blood","fleck",neighbor.crest,contact+neighbor.basis.y*0.48,0.082)
