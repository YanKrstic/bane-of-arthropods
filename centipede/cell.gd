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
var kick := Vector3.ZERO
var tilt := Vector3.ZERO
var spin := Vector3.ZERO
var mass: float
var rest_basis: Basis
var growth := 1.0
var growth_time := 0.0
var tint: Color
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
	mass = config.cell_mass
	rest_basis = basis
	tint = Color("137a83") if uid%2 else Color("126074")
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

func promote(seconds := 0.0):
	joint.hide()
	if head:
		return
	head = Node3D.new()
	add_child(head)
	growth_time = seconds
	growth = 0.0 if seconds>0 else 1.0
	for side in [-1,1]:
		Forms.orb(head,Vector3(side*0.19,0.13,-0.29),0.095,Color("fff48a"))
		var hook := Forms.rod(head,0.10,Color("f2a43b"),0.64)
		var fang := Forms.rod(head,0.078,Color("edffad"),0.06)
		claws.append([hook,fang])
	pose_claws(0)
	show_growth()
	sync()

func grow(dt: float):
	growth = minf(1.0,growth+dt/growth_time)
	show_growth()

func show_growth():
	var t := smoothstep(0,1,growth)
	var pulse := sin(growth*PI)*sin(growth*TAU*3)
	crest.material_override.albedo_color = Color("29c5ae").lerp(Color("b5f050"),t)
	var surface := tint.lerp(Color("144752"),t)
	shell.material_override.albedo_color = surface.lerp(Color("201512"),0.88*shell.get_meta("charred",0.0))
	crest.scale.y = 0.51+0.085*pulse
	head.scale = Vector3.ONE*maxf(0.01,smoothstep(0.08,0.80,growth))
	head.position.y = pulse*0.035
	for pair in claws:
		for rod in pair:
			rod.visible = growth>0.38

func pose_claws(open: float, bite := false):
	var reach := maxf(0.01,smoothstep(0.38,1.0,growth))
	for i in 2:
		var side := 2*i-1
		var root := Vector3(side*0.23,0,-0.16)
		# Fold the hooks back while opening, then sweep the tips inward
		# before unfolding. The cell stays on its planted path sample.
		var curl := open if bite else 0.0
		var elbow := root.lerp(Vector3(side*(0.42+0.10*open+0.10*curl),-0.05,-0.54+0.24*curl),reach)
		var tip_x := side*(0.12+0.19*open+0.16*curl*curl)
		var end := root.lerp(Vector3(tip_x,0.02,-0.89+0.39*(2-curl)*curl),reach)
		Forms.link(claws[i][0],root,elbow)
		Forms.link(claws[i][1],elbow,end)

func connect_to(previous):
	if previous:
		Forms.link(joint,Vector3.ZERO,to_local(previous.global_position))
	else:
		joint.hide()

func update_pose(previous,space,dt: float,cycles: float):
	var before := position
	position = sample.p+sample.n*lift+recoil
	velocity = (position-before)/dt
	var facing: Vector3 = sample.f if aim.is_zero_approx() else aim
	rest_basis = rest_basis.slerp(Basis.looking_at(facing,sample.n),minf(1,dt*(25 if head else 18)))
	basis = rest_basis
	if tilt.length_squared()>0.000001:
		basis = rest_basis.rotated(tilt.normalized(),tilt.length())
	connect_to(previous)
	sync()
	# Raise and recoil offsets should not drive walking phase.
	var travel := last_anchor.distance_to(sample.p)
	last_anchor = sample.p
	for leg in legs:
		leg.solve(self,space,travel,cycles,false,dt)

func sync():
	var axis := basis.z*maxf(0,shell.scale.z*radius-radius)
	parts[uid] = {"id":uid,"a":position-axis,"b":position+axis,"radius":radius,"mass":mass,
		"region":("Head " if head else "Cell ")+str(uid)}

func strike(id: int, strength: float, impulse: Vector3, contact := Vector3.INF, blade_velocity := Vector3.ZERO) -> String:
	if not parts.has(id):
		return "Miss"
	if not contact.is_finite():
		contact = position
	var chain = get_parent()
	impulse = impulse.normalized()*strength
	chain.impact(self,impulse,contact)
	if strength>=chain.config.break_speed:
		chain.destroy_cell(self,impulse,contact,blade_velocity)
		return "Break"
	if strength>chain.config.break_speed*0.7:
		get_tree().call_group("blood","fleck",shell,contact,0.063)
	return "Body"

func burn_through():
	if not parts.is_empty() and is_in_group("cells"):
		get_parent().destroy_cell(self,Vector3.ZERO,position,Vector3.ZERO)
