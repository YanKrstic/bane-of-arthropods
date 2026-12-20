extends Node3D

const Stains = preload("res://combat/stains.gd")
var scorch := Stains.new()
var flames: MultiMesh
var smoke: MultiMesh
var sparks: MultiMesh
var lights := []
var fragments := []
var rng := RandomNumberGenerator.new()
var time := 0.0
var power := 1.0

func batch(shape: PrimitiveMesh, count: int, transparent := false) -> MultiMesh:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	if transparent:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shape.material = mat
	var node := MultiMeshInstance3D.new()
	var pool := MultiMesh.new()
	pool.transform_format = MultiMesh.TRANSFORM_3D
	pool.use_colors = true
	pool.mesh = shape
	pool.instance_count = count
	pool.visible_instance_count = 0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.multimesh = pool
	add_child(node)
	return pool

func setup(fire):
	var cone := CylinderMesh.new()
	cone.top_radius = 0.025
	cone.bottom_radius = 0.5
	cone.radial_segments = 5
	cone.height = 1
	flames = batch(cone,960)
	var cloud := SphereMesh.new()
	cloud.rings = 2
	cloud.radial_segments = 6
	smoke = batch(cloud,120,true)
	sparks = batch(BoxMesh.new(),240)
	for i in fire.light_limit:
		var light := OmniLight3D.new()
		light.light_color = Color("ff7622")
		light.omni_range = 4.6
		light.visible = false
		lights.append(light)
		add_child(light)
	add_child(scorch)
	scorch.setup(256)

func put(pool: MultiMesh, at: Vector3, size: Vector3, tint: Color, drift := Vector3.ZERO):
	var i := pool.visible_instance_count
	if i>=pool.instance_count:
		return
	var frame := Basis.from_scale(size)
	frame.y += drift
	pool.set_instance_transform(i,Transform3D(frame,at))
	pool.set_instance_color(i,tint)
	pool.visible_instance_count = i+1

func splash(patch, lifetime: float):
	if get_parent().intensity<=0:
		return
	var space := get_world_3d().direct_space_state
	for site in patch.samples:
		var hit := {"position":site.p-site.n*0.05,"normal":site.n}
		scorch.place(space,hit,Color("2c1714"),0.53,lifetime,rng,Vector3.ZERO)
	for i in 24:
		if fragments.size()>=72:
			break
		var v := Vector3(rng.randf_range(-3,3),rng.randf_range(1,4),rng.randf_range(-3,3))
		fragments.append({"p":patch.center,"v":v+patch.normal,"life":rng.randf_range(0.18,0.5)})

# Materials are unique per primitive. Keep the darkened mesh through a
# transfer without changing the surface traces drawn over it.
func darken(part):
	if part.charred>0:
		part.mesh.set_meta("charred",part.charred)
		part.mesh.material_override.albedo_color = part.original.lerp(Color("201512"),0.88*part.charred)

func tongue(p: Vector3, size: float, phase: float, haze: bool):
	var cycle := time*(8.5+sin(phase)*2.5)+phase*7
	var flicker := 0.85+0.15*sin(cycle)
	var h := size*flicker
	var lean := Vector3(sin(cycle*0.76),0,cos(cycle*0.64))*h*0.28
	var tint := Color("ff5014").lerp(Color("ffac24"),0.5+0.48*sin(cycle*1.35))
	put(flames,p+Vector3.UP*h*0.5+lean*0.5,Vector3(h*0.53,h,h*0.51),tint,lean)
	var glow := Vector3(sin(phase),0,cos(phase))*h*0.19
	put(flames,p+Vector3.UP*h*0.28+glow,Vector3(h*0.39,h*0.65,h*0.38),Color("ffe969"),lean*0.42)
	var t := fposmod(time*(1.3+0.28*sin(phase))+phase,1)
	var drift := Vector3(sin(phase+t*3),3*t,cos(phase))*size*0.66
	if sparks.visible_instance_count<sparks.instance_count:
		put(sparks,p+drift,Vector3(0.04,0.1,0.04)*size*(1-t*0.85),Color("ffdf59"))
	if haze:
		t = fposmod(time*0.79+phase,1)
		drift = Vector3(0.55*t+0.18*sin(phase),0.57+t*2,0.16*cos(phase))*size
		put(smoke,p+drift,Vector3.ONE*size*(0.25+0.82*t),Color(0.15,0.14,0.16,0.36*(1-t)))

func illuminate(i: int, p: Vector3, scale_factor: float):
	if i<lights.size():
		var light := lights[i] as OmniLight3D
		light.visible = true
		light.position = p+Vector3.UP*0.68
		light.light_energy = (1.3+sin(time*13+i)*0.22)*scale_factor

func draw_fire(fire, dt: float):
	time += dt
	power = fire.intensity
	scorch.age(dt)
	for pool in [flames,smoke,sparks]:
		pool.visible_instance_count = 0
	for light in lights:
		light.visible = false
	if power<=0:
		fragments.clear()
		return
	for i in range(fragments.size()-1,-1,-1):
		var bit = fragments[i]
		bit.p += bit.v*dt
		bit.v += Vector3.DOWN*dt*10
		bit.life -= dt
		put(sparks,bit.p,Vector3.ONE*minf(0.085,bit.life*0.7+0.02),Color("ffaf2c"))
		if bit.life<=0:
			fragments.remove_at(i)
	for item in fire.flying:
		for i in item.wake.size():
			put(sparks,item.wake[i],Vector3.ONE*0.007*(i+1),Color("ffba41"))
		tongue(item.bottle.to_global(Vector3.UP*0.28),0.36,time,true)
	var lit := 0
	# Decimate decorative tongues under load, keeping an even distribution
	# across fields and reserving room for the player and burning enemies.
	var stride := maxi(1,ceili(fire.patches.size()*9*fire.radius*fire.radius/120.0))
	for patch in fire.patches:
		var fade := smoothstep(0,1.2,patch.life)*power
		illuminate(lit,patch.center,fade)
		lit += 1
		for i in range(0,patch.samples.size(),stride):
			var site = patch.samples[i]
			tongue(site.p,(0.81+0.27*sin(site.seed))*fade,site.seed,i%3==0)
	var skip := maxi(1,ceili(fire.burning.size()/255.0))
	var index := 0
	for part in fire.burning:
		index += 1
		if skip>1 and part.radius<0.25 and index%skip!=0:
			continue
		if not is_instance_valid(part.mesh):
			continue
		var p: Vector3 = part.mesh.global_position if part.mesh.visible else part.mount.global_position
		if part==fire.player_part:
			# Keep flames on the camera-facing surface of the larger torso.
			var chest: Vector3 = fire.player.rig.model.to_global(fire.player.rig.chest_point)
			var front: Vector3 = fire.player.camera.basis.z.slide(Vector3.UP).normalized()
			p = chest+front*part.radius*0.88-Vector3.UP*0.36
		var size: float = (0.38+part.radius*1.2)*part.intensity()*power
		var phase: float = part.mesh.get_instance_id()%223*0.15
		tongue(p+Vector3.UP*part.radius*0.55,size,phase,true)
		if part.radius>0.25:
			illuminate(lit,p,size*0.65)
			lit += 1
			tongue(p+part.mesh.global_basis.x*part.radius*0.65,size*0.86,phase+1.7,false)
