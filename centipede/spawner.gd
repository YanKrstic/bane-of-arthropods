extends Node

const Chain = preload("res://centipede/chain.gd")
@export_group("Spawning")
@export_range(3,16) var minimum_cells := 6
@export_range(3,16) var maximum_cells := 12
@export_range(3,100) var cell_budget := 48
@export_range(4,10) var spawn_distance := 6.2
@export_group("Body")
@export_range(0.67,0.98) var spacing := 0.78
@export_range(0.30,0.42) var radius := 0.36
@export_range(0.76,0.94) var clearance := 0.82
@export_range(8.5,14.0) var break_speed := 12.24
@export_range(0.2,4.0,0.05) var regeneration_time := 1.5
@export_group("Impact response")
@export_range(0.6,2.0) var cell_mass := 1.0
@export_range(80,400) var spring_stiffness := 210.0
@export_range(12,40) var spring_damping := 22.0
@export_group("Movement")
@export_range(1,8) var speed := 5.5
@export_range(0,0.3) var speed_variation := 0.13
@export_range(18,48) var bend_degrees := 38.0
@export_range(0,0.55) var undulation := 0.24
@export_range(0.5,1.6) var gait_cycles_per_meter := 0.92
@export_group("Ambush")
@export_range(2,6) var attack_reach := 3.65
@export_range(6,16) var attack_speed := 14.15
@export_range(0.15,0.55) var windup := 0.225
@export_range(0.4,2.5) var cooldown := 0.74
@export_range(0.14,0.5) var recovery := 0.245
@export_range(1,30) var damage := 14
@export_range(0,1) var circle_chance := 0.42
@export_range(0,1) var retreat_chance := 0.48
@export_group("Close bite")
@export_range(1,20) var bite_damage := 7
@export_range(0.75,1.45) var bite_range := 1.36
@export_range(0.09,0.3) var bite_windup := 0.115
@export_range(0.12,0.4) var bite_recovery := 0.18
@export_range(0.35,1.4) var bite_cooldown := 0.46
@onready var player = $"../Player"
var requested := 0
var serial := 0

var debris_limit: int:
	get: return $"../Spawner".debris_limit
var debris_lifetime: float:
	get: return $"../Spawner".debris_lifetime

func _unhandled_key_input(event):
	if event.pressed and not event.echo and event.keycode==KEY_F:
		requested += 1

func _physics_process(_dt):
	while requested>0:
		spawn()
		requested -= 1

func next_id() -> int:
	serial += 1
	return serial

func new_chain():
	var chain := Chain.new()
	add_child(chain)
	chain.config = self
	chain.player = player
	chain.pace = speed*randf_range(1-speed_variation,1+speed_variation)
	return chain

# Explicit flat routes are also used by the regression fixtures.
func create(at: Vector3, forward: Vector3, count: int):
	var chain = new_chain()
	chain.build(at,forward.normalized(),count)
	return chain

func spawn():
	var live := get_tree().get_nodes_in_group("cells")
	var room := cell_budget-live.size()
	var low := mini(minimum_cells,maximum_cells)
	if room<low:
		return null
	var count := randi_range(low,mini(room,maxi(minimum_cells,maximum_cells)))
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	var angle := randf()*TAU
	var length := (count-1)*spacing
	var query := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.72,1.55,length+2.34)
	query.shape = box
	query.collision_mask = 3
	var spiders := get_tree().get_nodes_in_group("spiders")
	# Tight maps can suggest long, level corridors along a marker's X axis.
	# These candidates still have to pass every clearance and support test.
	var lanes := get_tree().get_nodes_in_group("spawn_lane")
	for i in 180+lanes.size():
		var radial := Vector3.RIGHT.rotated(Vector3.UP,angle+i*2.4)
		var rear := radial.rotated(Vector3.UP,randf_range(-1.25,1.25))
		var at: Vector3 = player.position+radial*spawn_distance
		# Long bodies can use a tangential corridor across the ring.
		# Also try the arena's axis-aligned lanes when the ring is crowded.
		if i>=180:
			var lane = lanes[i-180]
			rear = lane.global_basis.x.normalized()*(1 if angle<PI else -1)
			if lane.global_position.distance_to(player.position)>17:
				continue
			at = lane.global_position-rear*length*0.5
			if player.global_position.distance_to(Geometry3D.get_closest_point_to_segment(
					player.global_position,at,at+rear*length))<3.0:
				continue
		elif i>=24:
			var side := floori(i/2.0)%4
			radial = Vector3.BACK.rotated(Vector3.UP,side*PI/2)
			rear = radial.cross(Vector3.UP)*(1 if i%2 else -1)
			var distance := 4.5 if i<32 else randf_range(4.4,14.0)
			var shift := 0.0 if i<32 else randf_range(-8,8)
			at = player.position+radial*distance+rear*(shift-length*0.5)
		var tail := at+rear*length
		if not get_parent().level.inside_map(at,1.3):
			continue
		if not get_parent().level.inside_map(tail,1.3):
			continue
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*6,at-Vector3.UP*6,1))
		if not hit or hit.normal.y<0.99 or hit.collider.is_in_group("cave_boundary"):
			continue
		at = hit.position
		tail = at+rear*length
		query.transform = Transform3D(Basis.looking_at(-rear),at.lerp(tail,0.5)+Vector3.UP*0.81)
		if space.intersect_shape(query,1):
			continue
		var clear := true
		for enemy in live+spiders:
			var near := Geometry3D.get_closest_point_to_segment(enemy.global_position,at,tail)
			var gap: float = 2.68 if enemy.is_in_group("cells") else 1.4+2.05*enemy.size_factor
			if near.distance_to(enemy.global_position-Vector3.UP*clearance)<gap:
				clear = false
				break
		if not clear:
			continue
		for j in count:
			var foot := at+rear*spacing*j
			for side in [-1,0,1]:
				var p: Vector3 = foot+rear.cross(Vector3.UP)*side*1.18
				if not space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*0.08,p-Vector3.UP*0.08,1)):
					clear = false
					break
			if not clear:
				break
		if clear and not $"../Occupancy".blocked(null,at+Vector3.UP*clearance,tail+Vector3.UP*clearance,radius):
			return create(at,-rear,count)
	return null
