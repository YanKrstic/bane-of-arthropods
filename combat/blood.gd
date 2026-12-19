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
@export_range(0.04,0.35) var stain_size := 0.145
@export_range(16,2048) var stain_limit := 512
var stains := preload("res://combat/stains.gd").new()
var drops := []
var rng := RandomNumberGenerator.new()

func _ready():
	add_to_group("blood")
	# Let the last hit finish spraying while gameplay is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(stains)
	stains.setup(stain_limit)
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
	var amount := roundi(intensity*(24 if major else 15))
	var speed := clampf(impact.length()*0.18,1.85,3.6)
	for i in amount:
		if drops.size()>=LIMIT:
			drops.pop_front()
		var jitter := Vector3(rng.randf_range(-1,1),rng.randf_range(-1,1),rng.randf_range(-1,1))
		var v := impact.normalized()*speed*rng.randf_range(0.4,1.0)+jitter*1.35+Vector3.UP*0.82
		var shade := Color.from_hsv(tint.h,clampf(tint.s+rng.randf_range(-0.1,0.1),0,1),
			clampf(tint.v*rng.randf_range(0.84,1.12),0,1))
		drops.append({"p":point,"v":v,"size":rng.randf_range(0.068,0.14),
			"life":rng.randf_range(1.25,1.65),"color":shade})

func _physics_process(dt):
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
		if hit:
			stains.place(space,hit,drop.color,stain_size,stain_lifetime,rng)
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
