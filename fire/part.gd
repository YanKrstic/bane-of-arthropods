extends RefCounted

# The mount's parent is the current creature or debris body. Keep only mesh
# IDs in links, so a broken graph cannot retain discarded components.
var mesh: MeshInstance3D
var mount: Node3D
var links := []
var flammability := 1.0
var threshold := 1.0
var duration := 0.0
var damage_rate := 1.0
var strength := INF
var fail: Callable
var heat := 0.0
var incoming := 0.0
var spark := false
var remaining := 0.0
var damage := 0.0
var can_char := true
var charred := 0.0
var spent := false
var radius: float
var rod: bool
var a: Vector3
var b: Vector3
var original: Color
var bounds: AABB
var extent: float
var owner_id: int
var visited := -1

func _init(surface: MeshInstance3D, root: Node3D, size: float):
	mesh = surface
	mount = root
	radius = size
	rod = surface.mesh is CylinderMesh
	original = mesh.material_override.albedo_color

func connect_heat(other):
	links.append(other.mesh.get_instance_id())
	other.links.append(mesh.get_instance_id())

func actor():
	return mount.get_parent() if is_instance_valid(mount) else null

func sync(player):
	owner_id = actor().get_instance_id()
	var pose := mesh.global_transform
	a = pose.origin
	b = a
	if actor()==player:
		a = player.position+player.AXIS_BOTTOM
		b = player.position+player.AXIS_TOP
	elif rod and mesh.visible:
		a -= pose.basis.y*0.46
		b += pose.basis.y*0.46
	elif not mesh.visible:
		a = mount.global_position
		b = a
	extent = radius+a.distance_to(b)*0.5
	bounds = AABB(a.min(b),(a-b).abs()).grow(radius+0.02)

func expose(amount: float, ignite := true):
	if not spent and remaining<=0:
		spark = spark or ignite
		incoming = maxf(incoming,amount*flammability)

func integrate(dt: float) -> bool:
	if remaining>0:
		remaining = maxf(0,remaining-dt)
		damage += damage_rate*dt
		if can_char:
			charred = minf(1.0,charred+dt/duration)
		if remaining==0:
			spent = true
			heat = 0
	elif not spent:
		heat = maxf(0,heat+(incoming if incoming>0 else -0.65)*dt)
		if not spark:
			heat = minf(heat,threshold*0.96)
		if heat>=threshold:
			spark = false
			remaining = duration
			heat = threshold
			incoming = 0
			return true
	spark = false
	incoming = 0
	return false

func intensity() -> float:
	return smoothstep(0,0.9,remaining)
