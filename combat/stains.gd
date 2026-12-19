extends MultiMeshInstance3D

# One draw for the arena. Slots are recycled oldest first, independently
# of the droplet and debris budgets.
var marks := []
var cursor := 0
var clock := 0.0

func setup(limit: int):
	var fan := SurfaceTool.new()
	fan.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := [1.0,0.74,0.79,0.55,0.64,0.89,0.73,0.65,0.95,0.71,0.77,0.51,0.96,0.68,0.66,0.7]
	for i in rim.size():
		fan.add_vertex(Vector3.ZERO)
		for j in [i,i+1]:
			var angle: float = TAU*j/rim.size()
			fan.add_vertex(Vector3(cos(angle),0,sin(angle))*rim[j%rim.size()])
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	fan.set_material(mat)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = fan.commit()
	multimesh.instance_count = limit
	multimesh.visible_instance_count = 0

func place(space, hit: Dictionary, tint: Color, radius: float, lifetime: float, rng: RandomNumberGenerator, velocity: Vector3):
	var n: Vector3 = hit.normal
	var p: Vector3 = hit.position
	var x := velocity.slide(n)
	var streak := smoothstep(0.15,4.6,x.length())
	if x.length_squared()<0.0001:
		x = (Vector3.RIGHT if absf(n.x)<0.9 else Vector3.BACK).slide(n).rotated(n,rng.randf()*TAU)
	x = x.normalized().rotated(n,rng.randf_range(-0.1,0.1))
	var axes := Basis(x,n,x.cross(n))
	var size := radius*rng.randf_range(0.67,1.16)
	var length := 1+streak*0.95
	var width := rng.randf_range(0.69,0.94)-streak*0.24
	# Shrink the print at an edge instead of projecting across thin air.
	for attempt in 3:
		var clear := true
		for i in 8:
			var edge := p+axes*Vector3(cos(TAU*i/8)*length,0,sin(TAU*i/8)*width)*size
			var support: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(edge+n*0.035,edge-n*0.035,1))
			if not support or support.normal.dot(n)<0.99 or absf((support.position-p).dot(n))>0.006:
				clear = false
				break
		if clear:
			break
		size *= 0.5
	var offset := n*rng.randf_range(0.008,0.011)
	var pose := Transform3D(axes.scaled_local(Vector3(size*length,1,size*width)),p+offset)
	tint.a = rng.randf_range(0.68,0.96)
	var mark := {"end":clock+lifetime,"fade":lifetime*0.2,"tint":tint,"point":p,"pose":pose,"opacity":tint.a}
	if marks.size()<multimesh.instance_count:
		marks.append(mark)
		multimesh.visible_instance_count = marks.size()
	else:
		marks[cursor] = mark
	multimesh.set_instance_color(cursor,tint)
	multimesh.set_instance_transform(cursor,pose)
	cursor = (cursor+1)%multimesh.instance_count

func age(dt: float):
	clock += dt
	for i in marks.size():
		var mark = marks[i]
		if not mark:
			continue
		var left: float = mark.end-clock
		if left<mark.fade:
			var shade: Color = mark.tint
			shade.a *= smoothstep(0,mark.fade,left)
			mark.opacity = shade.a
			multimesh.set_instance_color(i,shade)
			if left<=0:
				marks[i] = null
