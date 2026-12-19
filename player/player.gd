extends CharacterBody3D

const Forms = preload("res://forms.gd")
@export var free_speed := 5.6
@export var combat_speed := 4.5
@export_range(30, 1080) var overflow_degrees_per_second := 720.0
## Dead band around the rear seam for ambiguous pointer movement.
@export_range(0.1, 5) var overflow_margin_degrees := 1.25
@export var acceleration := 28.0
@onready var camera := $"../Camera" as Camera3D
var legs: Array[Node3D] = []
@export var max_health := 100
@onready var health := max_health
var torso: MeshInstance3D
var hurt := 0.0
var phase := 0.0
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
	capsule.radius = 0.32
	capsule.height = 1.85
	Forms.collider(self,capsule,Vector3.UP*0.925)
	torso = Forms.box(self,Vector3.UP*1.08,Vector3(0.65,0.77,0.43),Color("24b7c8"))
	Forms.box(self,Vector3.UP*1.69,Vector3(0.48,0.49,0.48),Color("fff3cb"))
	Forms.box(self,Vector3(0,1.7,-0.24),Vector3(0.42,0.15,0.08),Color("14263a"))
	Forms.box(self,Vector3(0,1.42,0),Vector3(0.75,0.15,0.54),Color("ffb434"))
	Forms.box(self,Vector3(-0.43,1.08,-0.07),Vector3(0.2,0.69,0.22),Color("263853"))
	for side in [-1,1]:
		legs.append(Forms.box(self,Vector3(0.18*side,0.37,0),Vector3(0.27,0.74,0.32),Color("18283e")))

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
	phase += flat.length()*dt*3
	legs[0].rotation.x = sin(phase)*flat.length()*0.11
	legs[1].rotation.x = -legs[0].rotation.x

func bite(amount: int, contact := Vector3.INF, direction := Vector3.UP):
	if health<=0 or amount<=0:
		return
	var blood = $"../Blood"
	var point: Vector3 = contact if contact.is_finite() else position+Vector3.UP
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
