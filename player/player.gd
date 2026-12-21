extends CharacterBody3D

const Forms = preload("res://forms.gd")
# Uniform visual scale. The player root and sword stay in world metres.
const BODY_SCALE := 1.22
# Shared tolerance on swept enemy contacts only. Keep physical size and attack aim independent.
const CONTACT_SCALE := 1.23
const BODY_RADIUS := 0.32*BODY_SCALE
const BODY_HEIGHT := 1.85*BODY_SCALE
const AXIS_BOTTOM := Vector3.UP*BODY_RADIUS
const AXIS_TOP := Vector3.UP*(BODY_HEIGHT-BODY_RADIUS)
@export_range(0,3,0.05) var fill_energy := 1.25
@export var free_speed := 5.6
@export var combat_speed := 4.5
@export_range(30, 1080) var overflow_degrees_per_second := 720.0
## Dead band around the rear seam for ambiguous pointer movement.
@export_range(0.1, 5) var overflow_margin_degrees := 1.25
@export var acceleration := 28.0
@onready var camera := $"../Camera" as Camera3D
var rig
@export var max_health := 100
@onready var health := max_health
var torso: MeshInstance3D
var hurt := 0.0
var in_combat := false
var reference_yaw := 0.0
var overflow := 0.0
var pending_turn := 0.0
var turning_input := false

func set_combat(active: bool):
	in_combat = active
	reference_yaw = rotation.y
	overflow = 0
	pending_turn = 0

# Only pointer travel can start or extend a turn. Camera and player
# movement can shorten the remaining angle, never add to it.
func turn_at_limit(request: float, delta: float, limit: float, dt: float):
	var excess := request - clampf(request,-limit,limit)
	turning_input = absf(delta)>0.0005 and excess*delta>0
	if turning_input:
		pending_turn = excess
	elif pending_turn*excess<=0 or (absf(delta)>0.0005 and pending_turn*delta<0):
		pending_turn = 0
	else:
		pending_turn = signf(excess)*minf(absf(excess),absf(pending_turn))
	if pending_turn == 0:
		return
	var step := deg_to_rad(overflow_degrees_per_second)*dt
	overflow = clampf(pending_turn,-step,step)
	reference_yaw = wrapf(reference_yaw - overflow, -PI, PI)
	rotation.y = reference_yaw

func _ready():
	collision_layer = 2
	floor_snap_length = 0.38
	var capsule := CapsuleShape3D.new()
	capsule.radius = BODY_RADIUS
	capsule.height = BODY_HEIGHT
	Forms.collider(self,capsule,Vector3.UP*(BODY_HEIGHT*0.5))
	rig = preload("res://player/rig.gd").new(self)
	torso = rig.skin

func _physics_process(dt):
	hurt = maxf(0,hurt-dt)
	var stick := Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))).limit_length()
	var right := camera.basis.x
	overflow = 0.0
	var speed := combat_speed if in_combat else free_speed
	var move := (right*stick.x + right.cross(Vector3.UP)*stick.y)*speed
	var flat := Vector3(velocity.x,0,velocity.z).move_toward(move,acceleration*dt)
	velocity = flat + Vector3.UP*(velocity.y-22*dt)
	if is_on_floor() and test_move(transform,flat*dt):
		var raised := transform.translated(Vector3.UP*0.31)
		if not test_move(transform,Vector3.UP*0.31) and not test_move(raised,flat*dt):
			position.y += 0.31
	move_and_slide()
	if not in_combat:
		var mouse := get_viewport().get_mouse_position()
		var point = Plane(Vector3.UP,position.y).intersects_ray(camera.project_ray_origin(mouse),camera.project_ray_normal(mouse))
		if point != null:
			var offset: Vector3 = point-position
			if offset.length() > 0.08:
				rotation.y = lerp_angle(rotation.y,atan2(-offset.x,-offset.z),1-exp(-22*dt))
		reference_yaw = rotation.y

func bite(amount: int, contact := Vector3.INF, direction := Vector3.UP):
	if health<=0 or amount<=0:
		return
	var blood = $"../Blood"
	var point: Vector3 = contact if contact.is_finite() else position+Vector3.UP*BODY_SCALE
	blood.burst(point,direction.normalized()*clampi(amount,6,24),false,blood.player_color)
	take_damage(amount)

func take_damage(amount: int):
	if health<=0 or amount<=0:
		return
	health = maxi(0,health-amount)
	hurt = 0.23
	if health == 0:
		$Sword.grip(false)
		get_tree().paused = true
