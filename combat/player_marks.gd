extends RefCounted

# Convert a droplet's first contact on a posed triangle back to bind space.
# The overlay uses the same weights as the source. Neither the character
# materials nor the positions of the combat proxies are altered.
const LIMIT := 24
const CHECKS := 10
const BATCH := 96
var skeleton: Skeleton3D
var skin: Skin
var overlay := MeshInstance3D.new()
var material := ShaderMaterial.new()
var marks := []
var regions := []
var transforms: Array[Transform3D] = []
var ids := PackedInt32Array()
var checks := 0
var frame := -1

func setup(rig):
	skeleton = rig.skeleton
	skin = rig.skin.skin
	for i in skin.get_bind_count():
		var bone := skin.get_bind_bone(i)
		if bone<0:
			bone = skeleton.find_bone(skin.get_bind_name(i))
		ids.append(bone)
	transforms.resize(ids.size())
	var layer := ArrayMesh.new()
	for mesh in rig.model.find_children("*","MeshInstance3D",true,false):
		for i in mesh.mesh.get_surface_count():
			var arrays: Array = mesh.mesh.surface_get_arrays(i)
			index_faces(arrays)
			# Supply the original position even after GPU skinning.
			var xy := PackedVector2Array()
			var depth := PackedVector2Array()
			for v in arrays[Mesh.ARRAY_VERTEX]:
				xy.append(Vector2(v.x,v.y))
				depth.append(Vector2(v.z,0))
			arrays[Mesh.ARRAY_TEX_UV] = xy
			arrays[Mesh.ARRAY_TEX_UV2] = depth
			layer.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	overlay.mesh = layer
	overlay.skin = skin
	overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material.shader = preload("res://combat/player_marks.gdshader")
	overlay.material_override = material
	overlay.layers = rig.skin.layers
	overlay.hide()
	skeleton.add_child(overlay)
	overlay.skeleton = NodePath("..")

# Each bone's local bounds enclose all its weighted vertices in the batch.
# The union of the transformed bounds encloses their blended positions.
func index_faces(arrays: Array):
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if indices.is_empty():
		indices = PackedInt32Array(range(vertices.size()))
	for start in range(0,indices.size(),BATCH):
		var bounds := {}
		var faces := indices.slice(start,start+BATCH)
		for i in faces:
			for j in range(i*4,i*4+4):
				if weights[j]>0:
					var bone := bones[j]
					var v := vertices[i]
					bounds[bone] = bounds[bone].expand(v) if bounds.has(bone) else AABB(v,Vector3.ZERO)
		regions.append({"v":vertices,"bones":bones,"weights":weights,"faces":faces,"bounds":bounds,"frame":-1})

func prepare():
	frame = Engine.get_physics_frames()
	for i in ids.size():
		transforms[i] = skeleton.get_bone_global_pose(ids[i])*skin.get_bind_pose(i)
	for region in regions:
		var box := AABB()
		var first := true
		for bone in region.bounds:
			var span: AABB = transforms[bone]*region.bounds[bone]
			box = span if first else box.merge(span)
			first = false
		region.box = box.grow(0.001)

func deform(region):
	var posed := PackedVector3Array()
	for i in region.faces:
		var point := Vector3.ZERO
		for j in range(i*4,i*4+4):
			var weight: float = region.weights[j]
			if weight>0:
				point += (transforms[region.bones[j]]*region.v[i])*weight
		posed.append(point)
	region.posed = posed
	region.frame = frame

func sample_drop(start: Vector3, end: Vector3, tint: Color, radius: float, lifetime: float, limit: int) -> bool:
	if checks>=CHECKS or limit<=0 or start.distance_squared_to(skeleton.global_position)>7.5:
		return false
	var a := skeleton.to_local(start)
	var b := skeleton.to_local(end)
	if not AABB(Vector3(-1.1,-0.05,-1.1),Vector3(2.2,2.15,2.2)).intersects_segment(a,b):
		return false
	checks += 1
	if frame!=Engine.get_physics_frames():
		prepare()
	var center := Vector3.INF
	var best := INF
	for region in regions:
		if not region.box.intersects_segment(a,b):
			continue
		if region.frame!=frame:
			deform(region)
		var points: PackedVector3Array = region.posed
		for i in range(0,points.size(),3):
			var hit = Geometry3D.segment_intersects_triangle(a,b,points[i],points[i+1],points[i+2])
			if hit==null or a.distance_squared_to(hit)>=best:
				continue
			best = a.distance_squared_to(hit)
			var w := Geometry3D.get_triangle_barycentric_coords(hit,points[i],points[i+1],points[i+2])
			var idx: PackedInt32Array = region.faces
			center = region.v[idx[i]]*w.x+region.v[idx[i+1]]*w.y+region.v[idx[i+2]]*w.z
	if not center.is_finite():
		return false
	while marks.size()>=mini(limit,LIMIT):
		marks.pop_front()
	marks.append({"point":center,"radius":radius,"shade":tint.srgb_to_linear(),"life":lifetime,"total":lifetime})
	return true

func age(dt: float):
	checks = 0
	if marks.is_empty():
		return
	var centers := PackedVector4Array()
	var colors := PackedVector4Array()
	centers.resize(LIMIT)
	colors.resize(LIMIT)
	var i := 0
	for mark in marks:
		mark.life -= dt
		if mark.life<=0:
			continue
		var p: Vector3 = mark.point
		var c: Color = mark.shade
		var opacity := 0.94*smoothstep(0,mark.total*0.45,mark.life)
		centers[i] = Vector4(p.x,p.y,p.z,mark.radius)
		colors[i] = Vector4(c.r,c.g,c.b,opacity)
		marks[i] = mark
		i += 1
	marks.resize(i)
	overlay.visible = i>0
	material.set_shader_parameter("count",i)
	material.set_shader_parameter("centers",centers)
	material.set_shader_parameter("colors",colors)
