extends MultiMeshInstance3D

# One low-poly draw for all active bursts. The random stream belongs to
# feedback so changing intensity cannot alter attacks, spawns or routes.
const LIMIT := 256
const GRAVITY := Vector3.DOWN*9.8
@export_range(0,2,0.05) var intensity := 1.0
@export var color := Color("a8f56a")
var drops := []
var rng := RandomNumberGenerator.new()

func _ready():
	add_to_group("blood")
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

func burst(point: Vector3, impact: Vector3, major: bool):
	var amount := roundi(intensity*(16 if major else 10))
	var speed := clampf(impact.length()*0.18,1.85,3.6)
	for i in amount:
		if drops.size()>=LIMIT:
			drops.pop_front()
		var jitter := Vector3(rng.randf_range(-1,1),rng.randf_range(-1,1),rng.randf_range(-1,1))
		var v := impact.normalized()*speed*rng.randf_range(0.4,1.0)+jitter*1.35+Vector3.UP*0.82
		var shade := Color.from_hsv(color.h,clampf(color.s+rng.randf_range(-0.1,0.1),0,1),
			clampf(color.v*rng.randf_range(0.84,1.12),0,1))
		drops.append({"p":point,"v":v,"size":rng.randf_range(0.046,0.103),
			"life":rng.randf_range(0.23,0.53),"color":shade})

func _physics_process(dt):
	if drops.is_empty():
		return
	for i in range(drops.size()-1,-1,-1):
		var drop: Dictionary = drops[i]
		drop.life -= dt
		if drop.life<=0:
			drops.remove_at(i)
			continue
		drop.p += (drop.v+GRAVITY*(dt*0.5))*dt
		drop.v += GRAVITY*dt
	multimesh.visible_instance_count = drops.size()
	for i in drops.size():
		var drop: Dictionary = drops[i]
		var size: float = drop.size*smoothstep(0,0.14,drop.life)
		multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),drop.p))
		multimesh.set_instance_color(i,drop.color)
