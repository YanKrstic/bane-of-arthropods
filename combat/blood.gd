extends MultiMeshInstance3D

# One low-poly draw for all active bursts. The random stream belongs to
# feedback so changing intensity cannot alter attacks, spawns or routes.
const LIMIT := 256
const GRAVITY := Vector3.DOWN*9.8
@export_range(0,2,0.05) var intensity := 1.0
@export var color := Color("a8f56a")
@export var player_color := Color("ff3439")
@export_group("Bloodstains")
@export_range(1,90) var stain_lifetime := 38.0
@export_range(0.04,0.35) var stain_size := 0.16
@export_range(16,2048) var stain_limit := 512
@export_group("Surface traces")
@export_range(0,512) var trace_limit := 192
@export_range(0,1) var drip_chance := 0.35
@export var blade_traces := true
@export_group("Prisoner")
@export_range(0,24) var player_stain_limit := 18
@export_range(1,60) var player_stain_lifetime := 15.0
@export_range(0.02,0.13) var player_stain_size := 0.059
var player_marks := preload("res://combat/player_marks.gd").new()
var traces := preload("res://combat/traces.gd").new()
var stains := preload("res://combat/stains.gd").new()
var drops := []
var rng := RandomNumberGenerator.new()

func _ready():
	add_to_group("blood")
	player_marks.setup($"../Player".rig)
	# Let the last hit finish spraying while gameplay is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(stains)
	stains.setup(stain_limit)
	process_physics_priority = 10
	add_child(traces)
	traces.setup(maxi(1,trace_limit))
	top_level = true
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var droplet := SphereMesh.new()
	droplet.radial_segments = 5
	droplet.rings = 2
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	droplet.material = mat
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = droplet
	multimesh.instance_count = LIMIT
	multimesh.visible_instance_count = 0

func burst(point: Vector3, impact: Vector3, major: bool, tint := color):
	var strength := clampf(impact.length(),0,24)
	var amount := roundi(intensity*(14+0.42*strength+(10 if major else 0)))
	var axis := impact.normalized() if strength>0 else Vector3.UP
	var speed := 1.55+strength*0.17+(0.48 if major else 0.0)
	var spread := 0.23+strength*0.014+(0.08 if major else 0.0)
	var tangent := axis.cross(Vector3.UP if absf(axis.y)<0.95 else Vector3.RIGHT).normalized()
	var v := Vector3.ZERO
	for i in amount:
		if drops.size()>=LIMIT:
			drops.pop_front()
		# Satellites travel with their parent, then land on their own rays.
		var satellite := i%4==3
		if satellite:
			v = v.rotated(axis,rng.randf_range(-0.24,0.24))*rng.randf_range(0.83,1.1)
		else:
			var lateral := tangent.rotated(axis,rng.randf()*TAU)*spread*sqrt(rng.randf())
			v = (axis+lateral)*speed*rng.randf_range(0.52,1.18)+Vector3.UP*rng.randf_range(0.04,0.78)
		var shade := Color.from_hsv(tint.h,clampf(tint.s+rng.randf_range(-0.1,0.1),0,1),
			clampf(tint.v*rng.randf_range(0.84,1.12),0,1))
		drops.append({"p":point,"v":v,"size":rng.randf_range(0.045,0.067) if satellite else rng.randf_range(0.086,0.15),
			"life":rng.randf_range(1.45,1.85),"color":shade})

func fleck(part: MeshInstance3D, point: Vector3, radius: float, fresh := false):
	if intensity>0 and trace_limit>0:
		traces.attach(part,point,color,radius,rng,fresh and rng.randf()<drip_chance)

func blade_mark(blade: MeshInstance3D, along: float):
	if blade_traces and trace_limit>0 and intensity>0:
		var point := blade.to_global(Vector3(0.014,clampf(along-0.5,-0.42,0.42),-0.07))
		traces.attach(blade,point,color,0.097,rng,false,true)

func wound(part: MeshInstance3D, point: Vector3, impact: Vector3, major: bool):
	burst(point,impact,major)
	if intensity<=0 or trace_limit<=0:
		return
	fleck(part,point,0.087,true)
	var axis := impact.normalized()
	fleck(part,point+axis*0.12+Vector3.UP*0.084,0.047)
	# A few nearby faces in the spray cone can catch flecks. This only
	# samples live body proxies at severance, never per airborne droplet.
	var space := get_world_3d().direct_space_state
	var left := 3 if major else 2
	for volume in $"../Occupancy".volumes:
		var other = volume.part
		var center: Vector3 = other.global_position
		var delta := center-point
		if other==part or delta.length_squared()>2.25 or delta.dot(axis)<delta.length()*0.27:
			continue
		var shell = other.shell if other.is_in_group("cells") else other
		if shell==part or space.intersect_ray(PhysicsRayQueryParameters3D.create(point,center,1)):
			continue
		fleck(shell,point+Vector3.UP*0.26,rng.randf_range(0.045,0.083))
		left -= 1
		if left==0:
			break

func drip(point: Vector3):
	if intensity>0 and drops.size()<LIMIT:
		drops.append({"p":point,"v":Vector3.DOWN*0.42,"size":0.058,"life":1.32,"color":color})

func _physics_process(dt):
	player_marks.age(0.0 if get_tree().paused else dt)
	traces.follow(0.0 if get_tree().paused else dt,self)
	if not get_tree().paused:
		stains.age(dt)
	if drops.is_empty():
		return
	var space := get_world_3d().direct_space_state
	for i in range(drops.size()-1,-1,-1):
		var drop: Dictionary = drops[i]
		drop.life -= dt
		if drop.life<=0:
			drops.remove_at(i)
			continue
		var next: Vector3 = drop.p+(drop.v+GRAVITY*(dt*0.5))*dt
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(drop.p,next,1))
		# A droplet leaves a trace on its first skin contact and continues
		# its existing terrain path. Clip the contact ray at the first wall.
		if not drop.has("marked") and player_marks.sample_drop(drop.p,hit.position if hit else next,
				drop.color,player_stain_size*drop.size/0.114,player_stain_lifetime,player_stain_limit):
			drop.marked = true
		if hit:
			var scale_factor := clampf(drop.size/0.114,0.32,1.24)
			stains.place(space,hit,drop.color,stain_size*scale_factor,stain_lifetime,rng,drop.v)
			drops.remove_at(i)
			continue
		drop.p = next
		drop.v += GRAVITY*dt
	multimesh.visible_instance_count = drops.size()
	for i in drops.size():
		var drop: Dictionary = drops[i]
		var size: float = drop.size*smoothstep(0,0.14,drop.life)
		multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),drop.p))
		multimesh.set_instance_color(i,drop.color)
