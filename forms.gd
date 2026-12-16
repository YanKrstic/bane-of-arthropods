extends RefCounted

static func mesh(parent: Node, shape: Mesh, pos: Vector3, color: Color) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.78
	item.mesh = shape
	item.material_override = mat
	item.position = pos
	parent.add_child(item)
	return item

static func box(parent: Node, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return mesh(parent, shape, pos, color)

static func orb(parent: Node, pos: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radius = radius
	shape.height = radius * 2
	shape.radial_segments = 10
	shape.rings = 5
	return mesh(parent, shape, pos, color)

static func rod(parent: Node, radius: float, color: Color, taper := 0.8) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.height = 1
	shape.radial_segments = 6
	shape.bottom_radius = radius
	shape.top_radius = radius * taper
	return mesh(parent, shape, Vector3.ZERO, color)

static func link(item: Node3D, a: Vector3, b: Vector3):
	var axis := b - a
	item.position = (a + b) / 2
	item.basis = Basis(Quaternion(Vector3.UP, axis.normalized())).scaled_local(Vector3(1, axis.length(), 1))

static func collider(parent: Node, shape: Shape3D, pos: Vector3):
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position = pos
	parent.add_child(node)
