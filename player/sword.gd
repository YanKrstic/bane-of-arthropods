extends Node3D

const Forms = preload("res://forms.gd")
const SHOULDER = Vector3(0.36, 1.32, 0)
const READY = Vector2(0.37, 0.48)
const GUARD_OFFSET = 0.12

@export_group("Control sector")
@export_range(0.95, 1.2) var attack_height := 1.05
@export_range(20, 85) var half_angle_degrees := 78.0
@export_range(0.32, 0.49) var min_extension := 0.34
@export_range(0.50, 0.80) var max_extension := 0.78
## Cursor distances in world metres that map to minimum and maximum reach.
@export_range(0.2, 1.2) var inner_radius := 0.65
@export_range(1.3, 5.0) var outer_radius := 2.65
@export_group("Inertia")
## Response rates in inverse seconds. Smaller values feel heavier.
@export_range(5, 60) var angular_response := 26.0
@export_range(5, 60) var radial_response := 34.0
@export_range(1, 18) var max_angular_speed := 11.0
@export_range(1, 10) var max_radial_speed := 6.0
@export_group("Blade")
@export var blade_length := 1.61
@export var minimum_speed := 2.15
@export var push_speed := 0.5

var sweep := preload("res://combat/sweep.gd").new()
# Pose components are local yaw in radians and wrist extension in metres.
var goal := READY
var pose := READY
var rate := Vector2.ZERO
var previous := []
var cursor_world: Vector3
var last_mouse: Vector2
var manipulated := false
var upper: Node3D
var lower: Node3D
var hand: Node3D
var blade: Node3D
var guard: Node3D

func _ready():
	upper = Forms.rod(self,0.145,Color("24b7c8"))
	lower = Forms.rod(self,0.12,Color("263853"))
	hand = Forms.orb(self,Vector3.ZERO,0.11,Color("ffcc77"))
	blade = Forms.rod(self,0.077,Color("dcffff"),0.26)
	guard = Forms.rod(self,0.059,Color("ffc34d"),1)

func grip(active: bool):
	var player = get_parent()
	if active == player.locked:
		return
	player.locked = active
	last_mouse = get_viewport().get_mouse_position()
	manipulated = false
	rate = Vector2.ZERO
	goal = pose if active else READY

func _input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		grip(event.pressed)

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_inside_tree():
		grip(false)

func direction(angle: float) -> Vector3:
	return Vector3(sin(angle), 0, -cos(angle))

func wrist_at(target: Vector2) -> Vector3:
	# Keep the wrist in front of the torso even at the inside limit.
	var wrist := Vector3(0.12, attack_height, -0.32) + direction(target.x * 0.65) * (target.y - 0.32)
	var horizontal := (wrist - SHOULDER).slide(Vector3.UP)
	var reach := sqrt(0.915 ** 2 - (attack_height - SHOULDER.y) ** 2)
	return Vector3(SHOULDER.x, attack_height, SHOULDER.z) + horizontal.limit_length(reach)

func update_target(camera: Camera3D, locked: bool, dt: float):
	var mouse := get_viewport().get_mouse_position()
	var plane := Plane(Vector3.UP, global_position.y + attack_height)
	var hit = plane.intersects_ray(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
	if hit == null:
		manipulated = false
		return
	cursor_world = hit
	var limit := deg_to_rad(half_angle_degrees)
	if not locked:
		goal = READY.clamp(Vector2(-limit, min_extension), Vector2(limit, max_extension))
		return
	var local := to_local(cursor_world)
	var radius := Vector2(local.x, local.z).length()
	goal.y = lerpf(min_extension, max_extension, smoothstep(inner_radius, outer_radius, radius))
	# At the origin yaw is undefined. Behind the player keep the last
	# side around the +/-PI seam so small cursor jitter cannot flip it.
	var rear_seam := local.z > 0 and absf(local.x) < maxf(0.14, radius * 0.12)
	if radius > 0.14 and rear_seam:
		goal.x = -limit if goal.x < 0 else limit
	elif radius > 0.14:
		goal.x = clampf(atan2(local.x, -local.z), -limit, limit)
	if local.z > 0 or radius <= 0.14:
		manipulated = false
	elif mouse != last_mouse:
		# Only actual manipulation can arm the sweep. Grip, camera settling
		# and walking with a parked cursor must not generate attacks.
		manipulated = true
	last_mouse = mouse

func follow_target(dt: float):
	# Exact critically damped spring per axis. Cap the realised displacement
	# as well as the stored velocity, including on long physics ticks.
	var response := Vector2(angular_response, radial_response)
	var cap := Vector2(max_angular_speed, max_radial_speed)
	for i in 2:
		var offset := pose[i] - goal[i]
		var decay := exp(-response[i] * dt)
		var drift := rate[i] + response[i] * offset
		var advance := (offset + drift * dt) * decay - offset
		rate[i] = clampf((rate[i] - response[i] * drift * dt) * decay, -cap[i], cap[i])
		pose[i] += clampf(advance, -cap[i] * dt, cap[i] * dt)
	var limit := deg_to_rad(half_angle_degrees)
	pose = pose.clamp(Vector2(-limit, min_extension), Vector2(limit, max_extension))

func _physics_process(dt: float):
	var player = get_parent()
	update_target(player.camera, player.locked, dt)
	follow_target(dt)
	var axis := direction(pose.x)
	var wrist := wrist_at(pose)
	var arm := wrist - SHOULDER
	var bend := Vector3(1, -1, 0.6).slide(arm.normalized()).normalized()
	var elbow := SHOULDER + arm/2 + bend * sqrt(maxf(0, 0.46*0.46 - arm.length_squared()/4))
	Forms.link(upper, SHOULDER, elbow)
	Forms.link(lower, elbow, wrist)
	hand.position = wrist
	var crossbar := axis.cross(Vector3.UP) * 0.24
	var start := wrist + axis * GUARD_OFFSET
	var end := start + axis * blade_length
	Forms.link(guard, start-crossbar, start+crossbar)
	Forms.link(blade, start, end)
	var a := to_global(start)
	var b := to_global(end)
	if previous:
		var local_speed: float = maxf(start.distance_to(previous[2]), end.distance_to(previous[3]))/dt
		sweep.scan(get_world_3d().direct_space_state, get_tree().get_nodes_in_group("spiders"),
			to_global(Vector3(0.25,attack_height,0)), previous[0], previous[1], a, b, dt, minimum_speed,
			player.locked and manipulated and local_speed > push_speed, push_speed)
		if local_speed < 0.05 and pose.distance_to(goal) < 0.002:
			manipulated = false
	previous = [a, b, start, end]
