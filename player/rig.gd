extends RefCounted

const MODEL = preload("res://art/characters/prisoner.glb")
const FILL_LAYER := 1 << 8
var model: Node3D
var fill := OmniLight3D.new()
var skeleton: Skeleton3D
var skin: MeshInstance3D
var ids := {}
var rest := {}
var phase := 0.0
var breath := 0.0
var stride := Vector3.ZERO
var chest_point: Vector3

func _init(player):
	model = MODEL.instantiate()
	model.scale = Vector3.ONE*player.BODY_SCALE
	player.add_child(model)
	skeleton = model.find_child("Skeleton3D",true,false)
	skin = model.find_child("Flesh",true,false)
	skin.material_override = skin.mesh.surface_get_material(0)
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		mesh.layers |= FILL_LAYER
	# Follow the fixed viewing direction. Only the skinned meshes receive fill.
	fill.name = "PrisonerFill"
	fill.light_cull_mask = FILL_LAYER
	fill.light_energy = player.fill_energy
	fill.light_specular = 0.28
	fill.omni_range = 4.8
	player.add_child(fill)
	fill.top_level = true
	for i in skeleton.get_bone_count():
		var bone := skeleton.get_bone_name(i)
		ids[bone] = i
		rest[bone] = skeleton.get_bone_global_rest(i)

func place(bone: String, p: Vector3, rotation := Basis.IDENTITY):
	skeleton.set_bone_global_pose(ids[bone],Transform3D(rotation*rest[bone].basis,p))

func link(bone: String, child: String, a: Vector3, b: Vector3):
	var from: Vector3 = rest[child].origin-rest[bone].origin
	var swing := Basis(Quaternion(from.normalized(),a.direction_to(b)))
	place(bone,a,swing)

# The game uses a virtual shoulder outside the body for sword clearance.
# Fit its elbow arc to the clavicle, leaving the solved grip untouched.
func sword_arm(sword, torso: Basis, bob: Vector3):
	var grip: Vector3 = model.to_local(sword.hand.global_position)
	var socket: Vector3 = Vector3(0,1.31,0)+bob+torso*Vector3(0.29,0.085,0)
	socket.z += sword.shoulder.z*0.68
	# Use the solver's elbow pole in skeleton space.
	# Advance the clavicle at full reach instead of stretching either bone.
	var length: float = rest.UpperR.origin.distance_to(rest.LowerR.origin)
	var arm := (grip-socket).limit_length(2*length-0.003)
	socket = grip-arm
	var pole := Vector3(1,-1,0.36).slide(arm.normalized()).normalized()
	var elbow := socket+arm*0.5+pole*sqrt(length*length-arm.length_squared()*0.25)
	link("UpperR","LowerR",socket,elbow)
	link("LowerR","GripR",elbow,grip)
	var up: Vector3 = sword.blade_axis(sword.pose.x,sword.pitch)
	var across: Vector3 = sword.direction(sword.pose.x).cross(Vector3.UP)
	place("GripR",grip,Basis(across,up,across.cross(up)))

func legs(bob: Vector3):
	for side in ["R","L"]:
		var sign_x := 1 if side=="R" else -1
		var beat := phase if side=="R" else phase+PI
		var lift := maxf(0.0,cos(beat))*stride.length()
		var hip: Vector3 = rest["Thigh"+side].origin+bob
		var ankle: Vector3 = rest["Foot"+side].origin+stride*sin(beat)+Vector3.UP*lift*0.56
		var chord := ankle-hip
		var pole := Vector3(sign_x*0.12,0,-1).slide(chord.normalized()).normalized()
		var knee := (ankle+hip)*0.5+pole*sqrt(maxf(0.001,0.415**2-chord.length_squared()/4))
		link("Thigh"+side,"Shin"+side,hip,knee)
		link("Shin"+side,"Foot"+side,knee,ankle)
		place("Foot"+side,ankle,Basis(Vector3.RIGHT,-lift*0.72))

func update(player, sword, dt: float):
	fill.global_position = player.global_position+Vector3(1.65,2.75,0.72)
	var v: Vector3 = player.basis.inverse()*player.get_real_velocity().slide(Vector3.UP)/player.BODY_SCALE
	breath += dt*2.35
	phase += dt*minf(17,v.length()*3.45)
	stride = stride.lerp((v*0.073).limit_length(0.37),1-exp(-17*dt))
	var effort := stride.length()/0.37
	var bob := Vector3(0.018*cos(phase)*effort,-0.012-effort*(0.04-0.027*cos(phase*2)),0)
	var twist: float = stride.z*sin(phase)*0.26-sword.shoulder.z*1.15
	var torso := Basis(Vector3.UP,twist)*Basis(Vector3.RIGHT,-0.03+sin(breath)*0.018+stride.z*0.26)
	place("Pelvis",rest.Pelvis.origin+bob)
	place("Spine",rest.Spine.origin+bob,Basis.IDENTITY.slerp(torso,0.55))
	chest_point = rest.Chest.origin+bob+Vector3.UP*(0.006*sin(breath))
	place("Chest",chest_point,torso)
	place("Helm",chest_point+torso*Vector3.UP*0.23,Basis(Vector3.UP,sword.pose.x*0.21)*Basis(Vector3.RIGHT,-0.06))
	legs(bob)
	var shoulder := chest_point+torso*Vector3(-0.29,0.085,0)
	var arc := stride.z*sin(phase)
	var elbow := shoulder+Vector3(-0.071,-0.414,0.095+arc*0.62+0.014*cos(breath)).normalized()*0.41
	var fist := elbow+Vector3(0.04,-0.39,-0.18+arc*0.65-effort*0.19).normalized()*0.39
	link("UpperL","LowerL",shoulder,elbow)
	link("LowerL","GripL",elbow,fist)
	place("GripL",fist,Basis(Quaternion(Vector3.DOWN,elbow.direction_to(fist))))
	sword_arm(sword,torso,bob)
