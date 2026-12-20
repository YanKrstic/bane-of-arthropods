extends Node3D

const Hollow = preload("res://cave/hollow.gd")
const Rock = preload("res://cave/stone.gd")
const Detail = preload("res://cave/detail.gd")
var terrain := ShaderMaterial.new()
var rng := RandomNumberGenerator.new()
var ledges := []
var player: Node3D

func _ready():
	rng.seed = 173
	player = get_parent().get_node_or_null("Player")
	terrain.shader = preload("res://cave/cutaway.gdshader")
	terrain.set_shader_parameter("hollow",Vector3(Hollow.CENTER.x,Hollow.CENTER.y,Hollow.RADIUS))
	lighting()
	floor_stone()
	perimeter()
	shelves()
	Detail.new().dress(self)

func lighting():
	var settings := Environment.new()
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = Color("10141e")
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color("a2b0c8")
	settings.ambient_light_energy = 0.30
	settings.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	settings.tonemap_exposure = 0.93
	settings.ssao_enabled = true
	settings.ssao_radius = 0.85
	settings.ssao_intensity = 2.8
	var world := WorldEnvironment.new()
	world.environment = settings
	add_child(world)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-58,28,0)
	light.light_color = Color("dce5fa")
	light.light_energy = 0.76
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 47
	add_child(light)

func install(mesh: ArrayMesh, at := Vector3.ZERO, solid := true, boundary := false) -> MeshInstance3D:
	var visible_stone := MeshInstance3D.new()
	visible_stone.mesh = mesh
	visible_stone.material_override = terrain
	visible_stone.position = at
	add_child(visible_stone)
	if solid:
		var body := StaticBody3D.new()
		var collision := CollisionShape3D.new()
		collision.shape = mesh.create_trimesh_shape()
		body.add_child(collision)
		body.position = at
		add_child(body)
		if boundary:
			body.add_to_group("cave_boundary")
	return visible_stone

func floor_stone():
	# Flat central flagstone bed, with a continuous folded apron to the south.
	var geo := Rock.new(14)
	var rows := []
	for i in range(-18,19):
		var row := []
		for j in range(-18,19):
			var x := j+rng.randf_range(-0.34,0.34)
			var z := i+rng.randf_range(-0.34,0.34)
			if i==18:
				z = Hollow.SEAM
			var fold := smoothstep(5.6,7,z)*(1-smoothstep(10,12,z))*(1-smoothstep(2,5,absf(x)))
			var p := Vector3(x,fold*rng.randf_range(0.08,0.39),z)
			row.append(p)
			if j==-18 or i==-18:
				continue
			var a: Vector3 = rows.back()[j+17]
			var b: Vector3 = rows.back()[j+18]
			var c: Vector3 = row[j+17]
			var strata := 0.5+0.25*sin(z*1.2+x*0.68)+0.25*cos(x*0.8)
			var color := Color("423f40").lerp(Color("5c5650"),strata)
			geo.tri(a,b,p,color.darkened(rng.randf_range(0.02,0.14)),Vector3.UP)
			geo.tri(a,c,p,color.darkened(rng.randf_range(0.02,0.14)),Vector3.UP)
		rows.append(row)
	install(geo.mesh())

func perimeter():
	# One enclosing band. Natural columns grow out of the solid cliff.
	var wall := Rock.new(75)
	var columns := []
	for i in 44:
		var a := TAU*i/44
		var d := Vector2(cos(a),sin(a))
		var r := 14.9+sin(a*5)*0.83+cos(a*7)*0.65
		columns.append(d*r)
	for i in columns.size():
		var a: Vector2 = columns[i]
		var b: Vector2 = columns[(i+1)%columns.size()]
		var high := rng.randf_range(3.8,6.7) if a.x+a.y<0 else rng.randf_range(1.8,3.1)
		var opening := i>=8 and i<14
		if not opening:
			wall.slab([a,b,b*1.4,a*1.4],-1,high,Color("443f42"),0.28)
		for j in 2:
			var at := a.lerp(b,j*0.5)
			var geo := Rock.new(44*i+j)
			geo.crag(high*rng.randf_range(0.64,1.3),rng.randf_range(0.85,1.72),Color("595054"))
			if not opening:
				install(geo.mesh(),Vector3(at.x,0,at.y),true,true)
	install(wall.mesh(),Vector3.ZERO,true,true)

	Hollow.new().build(self,columns[14],columns[8])

func inside_map(p: Vector3, margin: float) -> bool:
	var at := Vector2(p.x,p.z)
	return at.length()<15.75-margin or at.distance_to(Hollow.CENTER)<Hollow.RADIUS-margin \
		or (absf(at.x)<5.4-margin and at.y>10 and at.y<24)

# Feed a waypoint to pursuit only. Attacks, feet and hazards retain world targets.
func pursuit(origin: Vector3, target: Vector3) -> Vector3:
	var sign_z := signf(target.z-origin.z)
	if minf(target.z,origin.z)<16 and maxf(target.z,origin.z)>16 and absf(target.z-origin.z)>4:
		for gate in [Vector3(0,0,16-6*sign_z),Vector3(0,0,16+6*sign_z)]:
			if (gate.z-origin.z)*sign_z>0.4 and (target.z-gate.z)*sign_z>0:
				var cross_x := lerpf(origin.x,target.x,(gate.z-origin.z)/(target.z-origin.z))
				if absf(cross_x)>2.6:
					return gate
	return target

func shelves():
	var stone := Rock.new(52)
	# North gallery and the broken flight leading to it.
	stone.slab([Vector2(-6.3,-8.6),Vector2(-5.67,-12.35),Vector2(2,-12.9),Vector2(6.2,-11),
		Vector2(5.9,-8.1),Vector2(2.9,-7.99),Vector2(-5.75,-7.99)],-0.1,2,Color("73675c"))
	for i in 8:
		var z := -3.2-i*0.6
		var w := 1.62+rng.randf_range(-0.08,0.08)
		var tone := Color("938574").darkened(rng.randf()*0.17)
		stone.slab([Vector2(-w,z-0.61),Vector2(w,z-0.61),Vector2(w,z-0.11),
			Vector2(w-0.12,z),Vector2(-w+0.16,z),Vector2(-w,z-0.11)],-0.06,0.25*(i+1),tone,0.024)
	# The central faces of the outcrops are broad enough to round both rims.
	stone.slab([Vector2(5.25,-1.65),Vector2(6.6,-2.5),Vector2(8.35,-1.6),Vector2(8.35,1.5),
		Vector2(7,2.52),Vector2(5.84,2.18),Vector2(5.25,1.42)],-0.1,1.86,Color("766a61"),0.045)
	stone.slab([Vector2(-8.7,-2.15),Vector2(-7.46,-3.78),Vector2(-5.8,-3.3),Vector2(-5.4,-1.5),
		Vector2(-5.4,1.32),Vector2(-6.56,2.2),Vector2(-8.7,1.7)],-0.1,2.32,Color("635953"),0.04)
	stone.slab([Vector2(3.8,5.9),Vector2(5.6,4.9),Vector2(7.7,5.48),Vector2(8.4,8.7),
		Vector2(6.8,9.54),Vector2(4.2,8.45)],-0.1,1.35,Color("70645b"))
	install(stone.mesh())
	for side in [-1,1]:
		for base in [Vector3(2.55,1.9,-5.7),Vector3(3.7,2.6,-6.9),Vector3(6.95,3.8,-8.1),
				Vector3(9.4,2.4,-5.1),Vector3(10.95,3.3,3.8),Vector3(6.2,2.2,9.6)]:
			var geo := Rock.new(rng.randi())
			geo.crag(base.y,rng.randf_range(0.99,1.45),Color("645c57"))
			var at := Vector3(side*base.x,0,base.z)
			install(geo.mesh(),at)
			ledges.append(at)

func _process(_delta):
	if not player:
		return
	var points := PackedVector4Array()
	var near := player.global_position
	points.append(Vector4(near.x,near.y+0.78,near.z,2.5))
	for group in ["spiders","centipedes"]:
		for actor in get_tree().get_nodes_in_group(group):
			if points.size()>=8:
				break
			var p: Vector3 = actor.position if group=="spiders" else actor.cells[0].position
			if p.distance_squared_to(near)<64:
				points.append(Vector4(p.x,p.y,p.z,1.0))
	terrain.set_shader_parameter("count",points.size())
	points.resize(8)
	terrain.set_shader_parameter("subjects",points)
