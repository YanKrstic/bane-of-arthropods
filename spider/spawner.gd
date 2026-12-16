extends Node

const Spider = preload("res://spider/spider.tscn")
@export_range(4,14) var distance := 7.0
@export var limit := 12
@onready var player = $"../Player"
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
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.2,1.9,3.2)
	query.shape = shape
	query.collision_mask = 3
	var angle := randf()*TAU
	for i in 120:
		# Try the requested ring first, then fan out when crowded.
		var radius := distance if i<32 else clampf(distance+randf_range(-3,4),4,15)
		var point: Vector3 = player.position+Vector3.RIGHT.rotated(Vector3.UP,angle+i*2.4)*radius
		if maxf(absf(point.x),absf(point.z))>14:
			continue
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*6,point-Vector3.UP*6,1))
		if not hit or hit.normal.y<0.99:
			continue
		query.transform = Transform3D(Basis.IDENTITY,hit.position+Vector3.UP*1.0)
		if space.intersect_shape(query,1):
			continue
		var clear := true
		for enemy in enemies:
			if enemy.position.distance_to(hit.position+Vector3.UP*0.83)<3.5:
				clear = false
		if clear:
			return create(hit.position)
	return null

func create(at: Vector3):
	var spider = Spider.instantiate()
	spider.player = player
	spider.position = at
	add_child(spider)
	return spider
