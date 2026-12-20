extends Node3D

const Part = preload("res://fire/part.gd")
const Patch = preload("res://fire/patch.gd")
const Bottle = preload("res://fire/bottle.gd")
const STEP := 0.1
var step_usec := 0
@export_group("Molotov")
@export_range(3,15) var throw_range := 9.0
@export_range(0.4,6) var cooldown := 1.7
@export_range(1,3.5) var radius := 2.15
@export_range(1,12) var patch_lifetime := 5.6
@export_range(1,8) var patch_limit := 5
@export_group("Combustion")
@export_range(1,8) var flammability := 4.0
@export_range(0.25,3) var ignition_threshold := 1.0
@export_range(1,10) var burn_duration := 4.8
@export_range(0,1) var spread_chance := 0.48
@export_range(0,1) var contact_chance := 0.76
@export_range(0,3) var heat_damage := 1.0
@export_range(1,8) var limb_strength := 3.1
@export_range(1,8) var waist_strength := 4.2
@export_range(1,8) var cell_strength := 3.85
@export_range(1,1.7) var panic_speed := 1.34
@export_group("Player")
@export_range(1,7) var player_duration := 3.2
@export_range(1,15) var player_damage := 4
@export_range(0.3,1.5) var damage_interval := 0.65
@export_group("Effects")
@export_range(0,2) var intensity := 1.0
@export_range(0,3) var light_limit := 2
@export_range(3,45) var scorch_lifetime := 19.0

@onready var player = $"../Player"
var parts := {}
var burning := []
var warm := false
var patches := []
var flying := []
var player_part
var next_damage := 0.0
var immunity := 0.0
var wait := 0.0
var pending := Vector2.INF
var failures := []
var serial := 0
var elapsed := 0.0
var rng := RandomNumberGenerator.new()
var effects := preload("res://fire/effects.gd").new()

func _ready():
	process_physics_priority = 5
	add_child(effects)
	effects.setup(self)
	player_part = register(player.torso,player.rig.model,player.BODY_RADIUS)
	player_part.can_char = false
	player_part.duration = player_duration

func register(mesh: MeshInstance3D, mount: Node3D, size: float, durability := INF, failure := Callable()):
	var part := Part.new(mesh,mount,size)
	part.duration = burn_duration
	part.threshold = ignition_threshold
	part.flammability = flammability
	part.damage_rate = heat_damage
	part.strength = durability
	part.fail = failure
	parts[mesh.get_instance_id()] = part
	return part

func _input(event):
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and event.pressed and wait<=0:
		pending = event.position

func launch(space, mouse: Vector2):
	if wait>0:
		return
	var camera: Camera3D = player.camera
	var eye := camera.project_ray_origin(mouse)
	var hit := Patch.ray(space,eye,eye+camera.project_ray_normal(mouse)*100)
	if not hit:
		return
	var start: Vector3 = player.position+Vector3.UP*1.48*player.BODY_SCALE
	var offset: Vector3 = (hit.position-start).slide(Vector3.UP)
	var target: Vector3 = hit.position
	if offset.length()>throw_range:
		var end := start+offset.limit_length(throw_range)
		var floor_hit := Patch.ray(space,end+Vector3.UP*5,end-Vector3.UP*8)
		if not floor_hit:
			return
		target = floor_hit.position
	flying.append(Bottle.new(self,start,target))
	wait = cooldown

func ignite_area(point: Vector3, normal := Vector3.UP):
	var patch := Patch.new()
	patch.setup(get_world_3d().direct_space_state,point,normal,radius,patch_lifetime,rng)
	if patches.size()>=patch_limit:
		patches.pop_front()
	patches.append(patch)
	effects.splash(patch,scorch_lifetime)

func _physics_process(dt):
	var space := get_world_3d().direct_space_state
	wait = maxf(0,wait-dt)
	if pending.is_finite():
		launch(space,pending)
		pending = Vector2.INF
	for i in range(flying.size()-1,-1,-1):
		var item = flying[i]
		var hit: Dictionary = item.advance(space,dt)
		if hit:
			ignite_area(hit.position,hit.normal)
		if hit or item.age>3:
			item.bottle.queue_free()
			flying.remove_at(i)
	elapsed += dt
	if elapsed<STEP and failures:
		flush_failures()
	while elapsed>=STEP:
		elapsed -= STEP
		var start := Time.get_ticks_usec()
		simulate(space)
		step_usec = Time.get_ticks_usec()-start
	effects.draw_fire(self,dt)

func apply_heat(mesh: MeshInstance3D, amount: float):
	var part = parts.get(mesh.get_instance_id())
	if part:
		part.expose(amount)
		warm = true

func alight(actor) -> bool:
	for part in burning:
		if part.actor()==actor:
			return true
	return false

# Convert a per-second probability to a fixed-step hazard. Heat is
# accumulated first and rolled only after a minimum exposure.
func transfer(source, target, space, chance: float, contact: bool):
	if target.remaining>0 or target.spent or chance<=0:
		return
	var pair := Geometry3D.get_closest_points_between_segments(source.a,source.b,target.a,target.b)
	if contact and pair[0].distance_squared_to(pair[1])>pow(source.radius+target.radius+0.035,2):
		return
	if Patch.ray(space,pair[0],pair[1]):
		return
	if target==player_part:
		# One brief brush against a hot part can be the entire contact.
		target.expose(3.0)
	elif rng.randf()<1-pow(1-chance,STEP):
		target.expose(1.0)
	else:
		# Keep the target warm while in contact, just below ignition.
		target.expose(0.7,false)

func spread(space):
	# Only cold targets enter the spatial hash. Traverse the overlapping
	# buckets of each hot capsule once, including its moving endpoints.
	var grid := {}
	for target in parts.values():
		if target.spent or target.remaining>0 or target.spark:
			continue
		var lo := Vector3i(target.bounds.position.floor())
		var hi := Vector3i(target.bounds.end.floor())
		for x in range(lo.x,hi.x+1):
			for y in range(lo.y,hi.y+1):
				for z in range(lo.z,hi.z+1):
					var key := Vector3i(x,y,z)
					if not grid.has(key):
						grid[key] = []
					grid[key].append(target)
	for source in burning:
		if source.duration-source.remaining<0.29:
			continue
		for id in source.links:
			var target = parts.get(id)
			if target and target.owner_id==source.owner_id and not target.spark:
				transfer(source,target,space,spread_chance,false)
		if grid.is_empty() or contact_chance<=0:
			continue
		serial += 1
		var lo := Vector3i(source.bounds.position.floor())
		var hi := Vector3i(source.bounds.end.floor())
		for x in range(lo.x,hi.x+1):
			for y in range(lo.y,hi.y+1):
				for z in range(lo.z,hi.z+1):
					var bucket = grid.get(Vector3i(x,y,z))
					if not bucket:
						continue
					for target in bucket:
						if target.owner_id==source.owner_id or target.visited==serial or target.spark:
							continue
						target.visited = serial
						if source.bounds.intersects(target.bounds):
							transfer(source,target,space,contact_chance,true)

func simulate(space):
	for key in parts.keys():
		if not is_instance_valid(parts[key].mesh):
			parts.erase(key)
	if patches.is_empty() and burning.is_empty() and immunity<=0 and not warm:
		return
	burning = burning.filter(func(p): return is_instance_valid(p.mesh))
	for part in parts.values():
		part.sync(player)
	for patch in patches:
		for part in parts.values():
			if not part.spent and part.remaining<=0 and not part.spark and patch.touches(part,space):
				part.expose(1.0)
		patch.life -= STEP
	patches = patches.filter(func(p): return p.life>0)
	if burning:
		spread(space)
	warm = false
	burning.clear()
	for part in parts.values():
		var active: bool = part.remaining>0
		var started: bool = part.integrate(STEP)
		if active:
			effects.darken(part)
		if part.remaining>0:
			burning.append(part)
		elif part.heat>0:
			warm = true
		if part==player_part:
			update_player(started)
		elif part.damage>=part.strength and part.fail.is_valid():
			failures.append(part)
			part.strength = INF
	# Never modify topology during exposure collection.
	flush_failures()

func flush_failures():
	# Spread simultaneous debris and fragment construction over physics
	# frames. Ownership may have changed since the heat tick.
	for i in mini(4,failures.size()):
		var part = failures.pop_front()
		if is_instance_valid(part.mesh) and part.fail.is_valid() and not part.actor() is RigidBody3D:
			part.fail.call()

func update_player(started: bool):
	if started:
		next_damage = damage_interval
	elif player_part.remaining>0:
		next_damage -= STEP
		if next_damage<=0:
			player.take_damage(player_damage)
			next_damage += damage_interval
	elif player_part.spent:
		if immunity<=0:
			immunity = 1.2
		immunity -= STEP
		if immunity<=0:
			player_part.spent = false
