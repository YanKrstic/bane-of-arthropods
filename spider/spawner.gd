extends Node

const Spider = preload("res://spider/spider.tscn")
@export_range(4,14) var distance := 7.0
@export var limit := 12
@export_group("Variation")
@export_range(0.85,1.15) var min_size := 0.85
@export_range(0.85,1.15) var max_size := 1.15
@export_range(0.85,1.20) var min_speed := 0.85
@export_range(0.85,1.20) var max_speed := 1.20
@export_group("Temperament ranges")
## Relative spawn weights for Aggressive, Cautious and Flanker.
@export var profile_weights := Vector3(0.42,0.28,0.30)
## Each pair is sampled independently, once per successful spawn.
@export var aggression := Vector2(0.12,1.0)
@export var retreat_chance := Vector2(0.02,1.0)
@export var circle_chance := Vector2(0,1.0)
@export var persistence := Vector2(0.25,1)
@export var engagement := Vector2(0.85,1)
@onready var player = $"../Player"
@export_group("Aftermath")
@export_range(0.1,60,0.1) var debris_lifetime := 18.0
@export_range(10,192) var debris_limit := 72
var requested := 0

func _unhandled_key_input(event):
	if event.pressed and not event.echo and event.keycode == KEY_G:
		requested += 1

func _physics_process(_dt):
	while requested>0:
		spawn()
		requested -= 1

func spawn():
	var enemies := get_tree().get_nodes_in_group("spiders")
	if enemies.size()>=limit:
		return
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	var k := randf_range(min_size,max_size)
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.55,1.95,3.87)*k
	query.shape = shape
	query.collision_mask = 3
	var angle := randf()*TAU
	for i in 120:
		# Try the requested ring first, then fan out when crowded.
		var radius := distance if i<32 else clampf(distance+randf_range(-3,4),4,15)
		var point: Vector3 = player.position+Vector3.RIGHT.rotated(Vector3.UP,angle+i*2.4)*radius
		if not get_parent().level.inside_map(point,2.05*k):
			continue
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*6,point-Vector3.UP*6,1))
		if not hit or hit.normal.y<0.99 or hit.collider.is_in_group("cave_boundary"):
			continue
		var rear: Vector3 = (point-player.position).normalized()
		query.transform = Transform3D(Basis.looking_at(-rear),hit.position+Vector3.UP*(0.975*k+0.04)+rear*0.16*k)
		if space.intersect_shape(query,1):
			continue
		var clear := true
		for enemy in enemies:
			if enemy.position.distance_to(hit.position+Vector3.UP*0.83*k)<1.78*(k+enemy.size_factor):
				clear = false
		for cell in get_tree().get_nodes_in_group("cells"):
			if cell.global_position.distance_to(hit.position+Vector3.UP*0.83*k)<1.4+2.05*k:
				clear = false
				break
		var shell: Vector3 = hit.position+Vector3.UP*0.83*k
		if clear and not $"../Occupancy".blocked(null,shell,shell+rear*1.485*k,0.54*k):
			return create(hit.position,k,randf_range(min_speed,max_speed),true)
	return null

func sample(bounds: Vector2, low: float, high: float) -> float:
	return clampf(lerpf(bounds.x,bounds.y,randf_range(low,high)),0,1)

func assign_profile(s):
	var weights := profile_weights.max(Vector3.ZERO)
	var roll := randf()*(weights.x+weights.y+weights.z)
	if roll<weights.x or weights.is_zero_approx():
		s.profile = "Aggressive"
		s.aggression = sample(aggression,0.86,1)
		s.retreat_chance = sample(retreat_chance,0,0.04)
		s.circle_chance = sample(circle_chance,0,0.03)
		s.persistence = sample(persistence,0.91,1)
	elif roll<weights.x+weights.y:
		s.profile = "Cautious"
		s.aggression = sample(aggression,0,0.25)
		s.retreat_chance = sample(retreat_chance,0.90,1)
		s.circle_chance = sample(circle_chance,0.14,0.3)
		s.persistence = sample(persistence,0,0.35)
	else:
		s.profile = "Flanker"
		s.aggression = sample(aggression,0.44,0.78)
		s.retreat_chance = sample(retreat_chance,0.38,0.65)
		s.circle_chance = sample(circle_chance,0.85,1)
		s.persistence = sample(persistence,0.6,0.9)
	s.engagement = maxf(0.75,sample(engagement,0,1))

func create(at: Vector3, size_factor := 1.0, speed_factor := 1.0, vary_traits := false):
	var spider = Spider.instantiate()
	if vary_traits:
		assign_profile(spider)
	spider.size_factor = size_factor
	spider.speed_factor = speed_factor
	spider.player = player
	spider.position = at
	add_child(spider)
	return spider
