extends RefCounted

const Rock = preload("res://cave/stone.gd")
const Forms = preload("res://forms.gd")
var rng := RandomNumberGenerator.new()

func dress(cave):
	rng.seed = 311
	paving(cave)
	rubble(cave)
	for side in [-1,1]:
		var pillar := Vector3(2.13*side,0,-3.85)
		brazier(cave,pillar)
	for wall in [Vector3(-6.3,0,3.3),Vector3(6.6,0,3.45),Vector3(-2.65,0,-11.62)]:
		if wall.z<0:
			wall.y = 2
		brazier(cave,wall)
	formations(cave)
	for at in [Vector3(-3.94,0,15.2),Vector3(3.95,0,16.45),Vector3(-10,0,34.5),Vector3(8.9,0,42.9)]:
		brazier(cave,at)

# Broken concentric inlays and chipped stones mark a forgotten processional
# route. These floor details are flush enough to share the bed's collision.
func paving(cave):
	var bed := Rock.new(118)
	for i in 25:
		var a := TAU*i/25
		var b := TAU*(i+0.95)/25
		var inside := 2.5+rng.randf_range(-0.1,0.1)
		var outer := 2.95+rng.randf_range(-0.11,0.18)
		if i in [3,7,8,14,19]:
			continue
		var v := Vector2(cos(a),sin(a))
		var u := Vector2(cos(b),sin(b))
		bed.slab([v*inside,v*outer,u*outer,u*inside],-0.015,0.004,Color("86766a").darkened(rng.randf()*0.22),0.012)
		if i%3==0:
			bed.slab([v*2.28,v*2.34,u*2.34,u*2.28],-0.01,0.004,Color("b38450"),0.005)
	for i in 125:
		var p := Vector2(rng.randf_range(-4.9,4.9),rng.randf_range(-3.05,4.9))
		if absf(p.length()-2.72)<0.68:
			continue
		var radius := rng.randf_range(0.09,0.36)
		var ring := []
		for j in 6:
			var a := TAU*j/6
			ring.append(p+Vector2(cos(a),sin(a)*0.54)*rng.randf_range(0.64,1.0)*radius)
		bed.slab(ring,-0.012,rng.randf_range(0.001,0.004),Color("6b615a").darkened(rng.randf()*0.22),0.009)
	cave.install(bed.mesh(),Vector3.ZERO,false)
	# Weathered, interrupted bands set into the gallery floor.
	var border := Rock.new(121)
	for z in [-8.47,-10.85]:
		for j in range(-7,7):
			var x := j*0.75
			if j in [-5,-2,4]:
				continue
			border.slab([Vector2(x,z),Vector2(x+0.7,z),Vector2(x+0.64,z+0.16),
				Vector2(x+0.025,z+0.19)],-0.02,0.004,Color("554c47"),0.008)
			border.slab([Vector2(x,z+0.22),Vector2(x+0.71,z+0.22),Vector2(x+0.7,z+0.26),
				Vector2(x,z+0.26)],-0.02,0.004,Color("b39062"),0.006)
	cave.install(border.mesh(),Vector3.UP*2,false)

func rubble(cave):
	# Reuse three silhouettes in batches. Only gravel is nonblocking.
	var sites: Array = cave.ledges.duplicate()
	for i in 32:
		var a := TAU*i/32
		sites.append(Vector3(cos(a),0,sin(a))*12.4)
	for sign_x in [-1,1]:
		for z in [-2.6,1.85,3.0]:
			sites.append(Vector3(sign_x*5.1,0,z))
	for j in 3:
		var geo := Rock.new(j)
		geo.crag(0.65,1,Color("817368").darkened(0.13*j))
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = geo.mesh()
		batch.instance_count = sites.size()*4
		var i := 0
		for at in sites:
			for k in 4:
				var offset := Vector3(rng.randf_range(-1.4,1.4),0,rng.randf_range(-1.4,1.4))
				var size := rng.randf_range(0.045,0.225)
				var frame := Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3(size,size*0.65,size*0.83))
				batch.set_instance_transform(i,Transform3D(frame,at+offset))
				i += 1
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		node.material_override = cave.terrain
		cave.add_child(node)

func formations(cave):
	for i in 22:
		var angle := TAU*i/22
		var p := Vector3(cos(angle),0,sin(angle))*rng.randf_range(11.8,13.9)
		for j in 3:
			var spike := Rock.new(rng.randi())
			spike.crag(rng.randf_range(0.68,2.28),rng.randf_range(0.27,0.64),Color("756558"),true)
			var base := p+Vector3(rng.randf_range(-0.62,0.62),0,rng.randf_range(-0.62,0.62))
			if base.z>9.5 and absf(base.x)<5.6:
				continue
			cave.install(spike.mesh(),base,true,true)
			if p.x+p.z< -7:
				var roof: MeshInstance3D = cave.install(spike.mesh(),base+Vector3.UP*6.3,false)
				roof.rotation.x = PI
	for at in [Vector3(-4.75,0,-4.7),Vector3(5,0,-3.75),Vector3(-7.7,0,5.9)]:
		for i in 5:
			var spike := Rock.new(rng.randi())
			spike.crag(0.52+i*0.29,0.19+0.04*i,Color("837462"),true)
			cave.install(spike.mesh(),at+Vector3(rng.randf_range(-0.5,0.5),0,rng.randf_range(-0.48,0.48)))

func brazier(cave, at: Vector3):
	var base := Rock.new(rng.randi())
	var ring := []
	for j in 8:
		var a := TAU*j/8
		ring.append(Vector2(cos(a),sin(a))*0.325)
	base.slab(ring,-0.06,0.67,Color("514944"))
	cave.install(base.mesh(),at)
	var bowl := Forms.rod(cave,0.21,Color("392d28"),1.65)
	Forms.link(bowl,at+Vector3.UP*0.63,at+Vector3.UP*0.85)
	for i in 5:
		var a := TAU*i/5
		var p := at+Vector3.UP*0.83+Vector3(cos(a),0,sin(a))*0.14
		var fire := Forms.rod(cave,0.113,Color("ffb548"),0.032)
		Forms.link(fire,p,p+Vector3(rng.randf_range(-0.08,0.08),rng.randf_range(0.23,0.55),-0.06))
		fire.material_override.emission_enabled = true
		fire.material_override.emission = Color("ff7a1b")
		fire.material_override.emission_energy_multiplier = 2.6
		fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light := OmniLight3D.new()
	light.position = at+Vector3.UP*1.28
	light.omni_range = 4.8
	light.light_color = Color("ff9948")
	light.light_energy = 3.4
	light.omni_attenuation = 1.25
	cave.add_child(light)
