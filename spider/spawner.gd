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
## Each pair is sampled independently, once per successful spawn.
@export var aggression := Vector2(0.12,1.0)
@export var retreat_chance := Vector2(0.04,0.95)
@export var circle_chance := Vector2(0,0.65)
@export var persistence := Vector2(0.25,1)
@export var engagement := Vector2(0.8,1)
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
	shape.size = Vector3(3.55,1.95,3.55)*k
	query.shape = shape
	query.collision_mask = 3
	var angle := randf()*TAU
	for i in 120:
		# Try the requested ring first, then fan out when crowded.
		var radius := distance if i<32 else clampf(distance+randf_range(-3,4),4,15)
		var point: Vector3 = player.position+Vector3.RIGHT.rotated(Vector3.UP,angle+i*2.4)*radius
		if maxf(absf(point.x),absf(point.z))>15.75-1.8*k:
			continue
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*6,point-Vector3.UP*6,1))
		if not hit or hit.normal.y<0.99:
			continue
		query.transform = Transform3D(Basis.IDENTITY,hit.position+Vector3.UP*(0.975*k+0.04))
		if space.intersect_shape(query,1):
			continue
		var clear := true
		for enemy in enemies:
			if enemy.position.distance_to(hit.position+Vector3.UP*0.83*k)<1.78*(k+enemy.size_factor):
				clear = false
		if clear:
			return create(hit.position,k,randf_range(min_speed,max_speed),true)
	return null

func sample(bounds: Vector2, low := 0.0) -> float:
	return clampf(randf_range(bounds.x,bounds.y),low,1.0)

func create(at: Vector3, size_factor := 1.0, speed_factor := 1.0, vary_traits := false):
	var spider = Spider.instantiate()
	if vary_traits:
		spider.aggression = sample(aggression)
		spider.retreat_chance = sample(retreat_chance)
		spider.circle_chance = sample(circle_chance)
		spider.persistence = sample(persistence)
		spider.engagement = sample(engagement,0.75)
	spider.size_factor = size_factor
	spider.speed_factor = speed_factor
	spider.player = player
	spider.position = at
	add_child(spider)
	return spider
