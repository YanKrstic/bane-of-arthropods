extends Node3D

const Forms = preload("res://forms.gd")
const Leg = preload("res://centipede/leg.gd")
var uid: int
var sample: Dictionary
var last_anchor: Vector3
var cursor := 0
var parts := {}
var radius: float
var shell: MeshInstance3D
var crest: MeshInstance3D
var joint: MeshInstance3D
var head: Node3D
var claws: Array = []
var legs := []
var velocity := Vector3.ZERO
var recoil := Vector3.ZERO
var lift := 0.0
var aim := Vector3.ZERO

func setup(number: int, config, frame: Dictionary):
	uid = number
	sample = frame
	position = frame.p
	last_anchor = position
	basis = Basis.looking_at(frame.f,frame.n)
	radius = config.radius
	add_to_group("cells")
	var tint := Color("137a83") if uid%2 else Color("126074")
	shell = Forms.orb(self,Vector3.ZERO,radius,tint)
	shell.scale.z = config.spacing/(2*radius)
	crest = Forms.orb(self,Vector3.UP*radius*0.63,radius*0.80,Color("29c5ae"))
	crest.scale = Vector3(1.04,0.51,0.95)
	Forms.box(self,Vector3(0,radius*0.97,0.065),Vector3(0.16,0.045,0.09),Color("f6d073"))
	joint = Forms.rod(self,radius*0.62,Color("112a46"),1.0)

	for side in [-1,1]:
		var leg := Leg.new(self,side,-uid*0.19)
		legs.append(leg)
		leg.solve(self,get_world_3d().direct_space_state,0,config.gait_cycles_per_meter,true)

	add_to_group("damageable")
	sync()

func promote():
	joint.hide()
	if head:
		return
	head = Node3D.new()
	add_child(head)
	crest.material_override.albedo_color = Color("b5f050")
	shell.material_override.albedo_color = Color("144752")
	for side in [-1,1]:
		Forms.orb(head,Vector3(side*0.19,0.13,-0.29),0.095,Color("fff48a"))
		var hook := Forms.rod(head,0.10,Color("f2a43b"),0.64)
		var fang := Forms.rod(head,0.078,Color("edffad"),0.06)
		claws.append([hook,fang])
	pose_claws(0)
	sync()

func pose_claws(open: float):
	for i in 2:
		var side := 2*i-1
		var elbow := Vector3(side*(0.42+0.10*open),-0.05,-0.54)
		var end := Vector3(side*(0.12+0.19*open),0.02,-0.89)
		Forms.link(claws[i][0],Vector3(side*0.23,0,-0.16),elbow)
		Forms.link(claws[i][1],elbow,end)

func connect_to(previous):
	if previous:
		Forms.link(joint,Vector3.ZERO,to_local(previous.global_position))
	else:
		joint.hide()

func update_pose(previous,space,dt: float,cycles: float):
	var before := position
	recoil *= exp(-dt*12)
	position = sample.p+sample.n*lift+recoil
	velocity = (position-before)/dt
	var facing: Vector3 = sample.f if aim.is_zero_approx() else aim
	basis = basis.slerp(Basis.looking_at(facing,sample.n),minf(1,dt*18))
	connect_to(previous)
	sync()
	# Raise and recoil offsets should not drive walking phase.
	var travel := last_anchor.distance_to(sample.p)
	last_anchor = sample.p
	for leg in legs:
		leg.solve(self,space,travel,cycles)

func sync():
	var axis := basis.z*maxf(0,shell.scale.z*radius-radius)
	parts[uid] = {"id":uid,"a":position-axis,"b":position+axis,"radius":radius,
		"region":("Head " if head else "Cell ")+str(uid)}

func strike(id: int, strength: float, impulse: Vector3, _contact := Vector3.ZERO) -> String:
	if not parts.has(id):
		return "Miss"
	if strength>=get_parent().config.break_speed:
		get_parent().destroy_cell(self,impulse)
		return "Break"
	recoil = impulse.limit_length(9)*0.014
	return "Body"
