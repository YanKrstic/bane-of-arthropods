extends Node3D

const Forms = preload("res://forms.gd")
const SLATE = Color("536780")
const TOP = Color("80989d")

func inside_map(p: Vector3, margin: float) -> bool:
	return maxf(absf(p.x),absf(p.z))<=15.75-margin

func pursuit(_origin: Vector3, target: Vector3) -> Vector3:
	return target

func block(at: Vector3, size: Vector3, color := SLATE) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = at
	add_child(body)
	Forms.box(body, Vector3.ZERO, size, color)
	var shape := BoxShape3D.new()
	shape.size = size
	Forms.collider(body, shape, Vector3.ZERO)
	return body

func ramp(x: float, z: float, rise: float, run: float):
	# Solid wedges keep side probes from finding empty space under a ramp.
	var body := StaticBody3D.new()
	body.position = Vector3(x,0,z)
	add_child(body)
	var points := PackedVector3Array()
	for side in [-2,2]:
		points.append(Vector3(side,0,run/2))
		points.append(Vector3(side,rise,-run/2))
		points.append(Vector3(side,0,-run/2))
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	Forms.collider(body,hull,Vector3.ZERO)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in [0,1,3, 1,4,3, 0,2,1, 3,4,5, 1,2,4, 4,2,5]:
		tool.add_vertex(points[i])
	tool.generate_normals()
	Forms.mesh(body,tool.commit(),Vector3.ZERO,TOP)

func _ready():
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-54, -32, 0)
	light.shadow_enabled = true
	light.light_energy = 1.15
	add_child(light)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("192939")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d8e6ff")
	env.ambient_light_energy = 0.53
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	block(Vector3(0,-0.3,0), Vector3(32,0.6,32), Color("486560"))
	for i in range(-14,15,2):
		Forms.box(self, Vector3(i,0.003,0), Vector3(0.015,0.005,32), Color("648079"))
		Forms.box(self, Vector3(0,0.003,i), Vector3(32,0.005,0.015), Color("648079"))
	for side in [-1,1]:
		block(Vector3(16*side,0.45,0),Vector3(0.4,0.9,32)).add_to_group("arena_boundary")
		block(Vector3(0,0.45,16*side),Vector3(32,0.9,0.4)).add_to_group("arena_boundary")
	block(Vector3(0,1,-11), Vector3(13,2,5))
	ramp(-4,-5.5,2,6)
	ramp(4,-6.75,2,3.5)
	for i in 8:
		var h := (i+1)*0.25
		block(Vector3(0,h/2,-3.25-i*0.7),Vector3(3,h,0.7), TOP if i%2 else SLATE)
	block(Vector3(-8,1.5,1),Vector3(2,3,9), Color("a76349"))
	block(Vector3(-10,1.5,5),Vector3(6,3,1), Color("a76349"))
	block(Vector3(8,1,0),Vector3(3,2,7), Color("a76349"))
	for i in 6:
		for j in 4:
			var h := 0.09 + 0.09*((i*7+j*3)%5)
			block(Vector3(i*1.6-4,h/2,7+j*1.6),Vector3(1.6,h,1.6),TOP if i%2 else SLATE)
