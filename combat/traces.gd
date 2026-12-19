extends "res://combat/stains.gd"

# Share the terrain fan and instance format. Here each mark keeps its
# transform in the struck mesh's space, even after a transfer to debris.
func attach(part: MeshInstance3D, point: Vector3, tint: Color, radius: float, rng: RandomNumberGenerator,
		drip := false, blade := false):
	var origin := Vector3.ZERO
	var local := part.to_local(point)
	var rod := part.mesh is CylinderMesh
	if rod:
		origin.y = clampf(local.y,-0.43,0.43)
		local.y = origin.y
	var ray := (local-origin).normalized()
	if ray.is_zero_approx():
		ray = Vector3.FORWARD if rod else Vector3.UP
	# Intersect the actual low-poly face once. A tangent on the ideal
	# sphere would float above the flat triangles, especially near a pole.
	ray = (ray+Vector3(0.013,0.0,0.007)).normalized()
	var arrays: Array = part.mesh.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in range(0,indices.size(),3):
		var a := vertices[indices[i]]
		var b := vertices[indices[i+1]]
		var c := vertices[indices[i+2]]
		var surface = Geometry3D.segment_intersects_triangle(origin,origin+ray*2,a,b,c)
		if surface==null:
			continue
		var normal := (b-a).cross(c-a).normalized()
		if normal.dot(ray)<0:
			normal = -normal
		var x := Vector3.UP.slide(normal).normalized() if rod else (b-a).normalized()
		x = x.rotated(normal,rng.randf_range(-0.14,0.14) if rod else rng.randf()*TAU)
		var width := radius*rng.randf_range(0.59,0.95)
		if rod:
			width = minf(width,ray.dot(surface-origin)*0.38)
			radius /= maxf(part.global_basis.y.length(),0.1)
		var pose := Transform3D(Basis(x*radius,normal,x.cross(normal)*width),surface+normal*0.003)
		tint.a = rng.randf_range(0.74,0.98)
		if marks.size()==multimesh.instance_count:
			marks.pop_front()
		marks.append({"part":part,"local":pose,"color":tint,"life":7.0 if blade else INF,
			"drip":rng.randf_range(0.12,0.36) if drip else -1.0})
		return

func follow(dt: float, blood):
	var slot := 0
	for mark in marks:
		if not is_instance_valid(mark.part):
			continue
		mark.life -= dt
		if mark.life<=0:
			continue
		var pose: Transform3D = mark.part.global_transform*mark.local
		if mark.drip>0:
			mark.drip -= dt
			if mark.drip<=0:
				blood.drip(pose.origin)
		var shade: Color = mark.color
		shade.a *= minf(1,mark.life)
		multimesh.set_instance_transform(slot,pose)
		multimesh.set_instance_color(slot,shade)
		marks[slot] = mark
		slot += 1
	marks.resize(slot)
	multimesh.visible_instance_count = slot
