extends Node3D

const Forms = preload("res://forms.gd")
const SHOULDER = Vector3(0.36, 1.32, 0)
const ARM_SEGMENT := 0.43
var shoulder := SHOULDER
var elbow: Vector3
var arm_extension := 0.0
var handle: Node3D
const READY = Vector2(0.37, 0.48)
const GUARD_OFFSET = 0.12

@export_group("Control sector")
@export_range(0.95, 1.2) var attack_height := 1.05
@export_range(20, 85) var half_angle_degrees := 78.0
@export_range(0.32, 0.49) var min_extension := 0.34
@export_range(0.50, 0.80) var max_extension := 0.78
## Cursor distances in world metres that map to minimum and maximum reach.
@export_range(0.2, 1.2) var inner_radius := 1.05
@export_range(1.3, 5.0) var outer_radius := 2.25
@export_group("Inertia")
## Response rates in inverse seconds. Smaller values feel heavier.
@export_range(5, 60) var angular_response := 32.0
@export_range(5, 100) var radial_response := 64.0
@export_range(1, 18) var max_angular_speed := 11.0
@export_range(1, 16) var max_radial_speed := 10.5
@export_group("Guard")
@export_range(55, 85) var guard_degrees := 80.0
@export_range(2, 18) var descend_speed := 9.0
@export_range(2, 18) var raise_speed := 6.5
@onready var pitch := deg_to_rad(guard_degrees)
var pitch_rate := 0.0
var vertical_speed := 0.0
var stance := "Guard"
@export_group("Blade")
@export var blade_length := 1.61
@export var minimum_speed := 2.15
@export var push_speed := 0.5

@export_group("Impact")
@export_range(0.1, 2) var cutting_effectiveness := 1.0
@export_range(0.1, 3) var piercing_effectiveness := 1.85
@export_range(0.0, 0.85) var impact_resistance := 0.45
@export_range(0.0, 1.5) var feedback_intensity := 0.85
@export_range(0,0.95) var sever_energy_loss := 0.50
@export_range(0,0.95) var push_energy_loss := 0.28
@export_range(0,0.99) var shell_energy_loss := 0.85
@export_range(0.03,0.25) var impact_recovery := 0.075
var recovery_left := 0.0
var resistance_axis := Vector3.ZERO
var speed_budget := INF
var redirected := false
var swing_cuts := 0
var swing_axis := Vector3.ZERO
var drag_loss := 0.0
var sweep := preload("res://combat/sweep.gd").new()
# Pose components are local yaw in radians and wrist extension in metres.
var goal := READY
var pose := READY
var rate := Vector2.ZERO
var previous := []
var cursor_world: Vector3
var last_mouse: Vector2
var viewport_changed := false
var manipulated := false
var upper: Node3D
var lower: Node3D
var hand: Node3D
var blade: Node3D
var guard: Node3D

func _ready():
	get_viewport().size_changed.connect(func(): viewport_changed = true)
	# Solver markers are also available for the inspection and pose tests.
	upper = Node3D.new()
	lower = Node3D.new()
	hand = Node3D.new()
	for marker in [upper,lower,hand]:
		add_child(marker)
	blade = Forms.rod(self,0.077,Color("dfebee"),0.26)
	handle = Forms.rod(self, 0.045, Color("633e29"), 1)
	guard = Forms.rod(self,0.059,Color("ba884d"),1)

func grip(active: bool):
	var player = get_parent()
	if active == player.in_combat:
		return
	player.set_combat(active)
	last_mouse = get_viewport().get_mouse_position()
	manipulated = false

func _input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		grip(event.pressed)

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_inside_tree():
		grip(false)

func direction(angle: float) -> Vector3:
	return Vector3(sin(angle), 0, -cos(angle))

func blade_axis(yaw: float, elevation: float) -> Vector3:
	return direction(yaw) * cos(elevation) + Vector3.UP * sin(elevation)

func follow_pitch(active: bool, dt: float):
	var raised := deg_to_rad(guard_degrees)
	var target := 0.0 if active else raised
	var speed := descend_speed if active else raise_speed
	pitch_rate = move_toward(pitch_rate, signf(target - pitch) * speed, 150.0 * dt)
	pitch = clampf(pitch + pitch_rate * dt, 0, raised)
	if pitch == 0 or pitch == raised:
		pitch_rate = 0
	if active:
		stance = "Descending" if pitch > 0 else "Combat"
	else:
		stance = "Raising" if pitch < raised else "Guard"

func shoulder_at(yaw: float, elevation: float) -> Vector3:
	var cross_body := smoothstep(0.08, 1.15, -yaw)
	var advance := (1.0 - elevation / deg_to_rad(guard_degrees)) * cross_body
	return SHOULDER + Vector3(0.025, 0, -0.23 * advance)

func wrist_at(target: Vector2, elevation := 0.0) -> Vector3:
	var joint := shoulder_at(target.x, elevation)
	var amount := inverse_lerp(min_extension, max_extension, target.y)
	# Reserve a small bend even at full reach. Arm yaw leads across
	# the chest and opens up on the outside of the sword arc.
	var reach := lerpf(0.48, 2.0 * ARM_SEGMENT - 0.006, amount)
	var drop := joint.y - attack_height
	var yaw := target.x * 0.8 - 0.23 + 0.11 * target.x * target.x
	var low := joint + direction(yaw) * sqrt(reach * reach - drop * drop) - Vector3.UP * drop
	return low.lerp(Vector3(0.67, 1.66, -0.43), elevation / deg_to_rad(guard_degrees))

func solve_arm(target: Vector2, elevation: float) -> Vector3:
	shoulder = shoulder_at(target.x, elevation)
	var wrist := wrist_at(target, elevation)
	var arm := wrist - shoulder
	arm_extension = arm.length() / (2.0 * ARM_SEGMENT)
	var pole := Vector3(1, -1, 0.36).slide(arm.normalized()).normalized()
	elbow = shoulder + arm/2 + pole * sqrt(maxf(0, ARM_SEGMENT**2 - arm.length_squared()/4))
	Forms.link(upper, shoulder, elbow)
	Forms.link(lower, elbow, wrist)
	hand.position = wrist
	return wrist

func update_target(camera: Camera3D, active: bool, dt: float):
	var mouse := get_viewport().get_mouse_position()
	var plane := Plane(Vector3.UP, global_position.y + attack_height)
	var hit = plane.intersects_ray(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
	if hit == null:
		manipulated = false
		return
	cursor_world = hit
	var limit := deg_to_rad(half_angle_degrees)
	if not active:
		goal = READY.clamp(Vector2(-limit, min_extension), Vector2(limit, max_extension))
		return
	var player = get_parent()
	var local := to_local(cursor_world)
	var radius := Vector2(local.x, local.z).length()
	var extension := clampf(inverse_lerp(inner_radius, outer_radius, radius), 0, 1)
	goal.y = lerpf(min_extension, max_extension, extension)
	if radius > 0.16:
		var request := atan2(local.x, -local.z)
		# Reproject both samples in this tick's camera and player frame.
		# Only the angular component of real pointer travel can turn the body.
		var old_hit = plane.intersects_ray(camera.project_ray_origin(last_mouse), camera.project_ray_normal(last_mouse))
		var drag := 0.0
		if mouse != last_mouse and old_hit != null:
			var old := to_local(old_hit)
			if old.length_squared() - attack_height * attack_height > 0.16 ** 2:
				var old_angle := atan2(old.x, -old.z)
				drag = angle_difference(old_angle,request)
				if absf(old_angle)<=limit and absf(request)>limit:
					# A fast flick across the sector can span more than half a turn.
					drag = request-old_angle
		# Hold the chosen side for tiny movements across the rear seam.
		var margin := deg_to_rad(player.overflow_margin_degrees)
		if PI-absf(request)<margin and absf(drag)<2*margin:
			request = -PI if goal.x<0 else PI
			drag = 0
		player.turn_at_limit(request,drag,limit,dt)
		goal.x = clampf(request - player.overflow, -limit, limit)
		if mouse != last_mouse and (local.z <= 0 or player.overflow != 0):
			manipulated = true
	else:
		player.pending_turn = 0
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

func endpoints(target: Vector2, elevation: float, frame: Transform3D) -> Array:
	var axis := blade_axis(target.x,elevation)
	var start := wrist_at(target,elevation)+axis*GUARD_OFFSET
	return [frame*start, frame*(start+axis*blade_length)]

func brake(player, drive: Vector3, local_speed: float, base_delta: Vector3, tip_delta: Vector3, dt: float, fresh_input: bool):
	drag_loss = 0
	recovery_left = maxf(0,recovery_left-dt)
	if not player.in_combat or drive.dot(resistance_axis)<0:
		recovery_left = 0
		speed_budget = INF
	redirected = redirected or fresh_input
	if player.in_combat and local_speed > 0.001:
		drag_loss = clampf(impact_resistance*sweep.pressure(base_delta,tip_delta),0,0.96)
		# A held target may finish the stroke but cannot recharge a spent
		# swing through spring catch-up. Reversal releases the brake.
		if speed_budget < INF:
			var recover := 1.0-recovery_left/impact_recovery
			var cap := lerpf(speed_budget, 3.6, smoothstep(0,1,recover))
			if redirected:
				# Open the brake progressively when the player steers
				# through a cut. Avoid a jump back to maximum drive.
				cap = lerpf(cap,maxf(cap,local_speed),smoothstep(0.4,1.0,recover))
				if recovery_left==0:
					speed_budget = INF
			drag_loss = maxf(drag_loss,1.0-cap/local_speed)

func track_swing(player, drive: Vector3, local_speed: float):
	if not player.in_combat or local_speed < 0.05 or swing_axis.dot(drive)<0:
		swing_cuts = 0
	if local_speed > 0.05:
		swing_axis = drive.normalized()
	for event in sweep.events:
		if event.result in ["Sever","Kill"]:
			swing_cuts += 1
	if sweep.resisted and sweep.retained < 0.8:
		redirected = false
		resistance_axis = drive.normalized()
		recovery_left = impact_recovery
		speed_budget = maxf(0.5,minf(sweep.exit_speed,local_speed*sweep.retained))
	if local_speed < 0.05 and pose.distance_to(goal) < 0.002:
		manipulated = false
		speed_budget = INF

func resolve_motion(old_pose: Vector2, old_pitch: float, dt: float, fresh_input: bool):
	var player = get_parent()
	var proposal := endpoints(pose,pitch,Transform3D.IDENTITY)
	# Overflow is another angular drive, so resistance must also spend
	# that part of the stroke. Ground locomotion always runs at full speed.
	var turn: float = player.overflow
	var prior := global_basis.rotated(Vector3.UP,turn)
	var base_delta: Vector3 = global_basis*proposal[0]-prior*previous[2]
	var tip_delta: Vector3 = global_basis*proposal[1]-prior*previous[3]
	var movement := tip_delta if tip_delta.length_squared()>base_delta.length_squared() else base_delta
	var local_speed := movement.length()/dt
	# Compare signed joint travel. World tip direction alone reverses
	# during a single wide arc, even when the cursor has stopped.
	var drive := Vector3((pose.x-old_pose.x+turn)*blade_length,pose.y-old_pose.y,(pitch-old_pitch)*blade_length)
	brake(player,drive,local_speed,base_delta,tip_delta,dt,fresh_input)
	pose = old_pose.lerp(pose,1.0-drag_loss)
	pitch = lerpf(old_pitch,pitch,1.0-drag_loss)
	var candidate := pose
	var elevation := pitch
	var frame := global_transform
	var path := func(time: float, fraction: float):
		var interpolated: Transform3D = previous[5].interpolate_with(frame,time)
		if turn!=0:
			interpolated.basis = prior.rotated(Vector3.UP,-turn*(1.0-drag_loss)*fraction)
		return endpoints(old_pose.lerp(candidate,fraction),lerpf(old_pitch,elevation,fraction),interpolated)
	var final: Array = path.call(1.0,1.0)
	# Keep sweeping the complete world path, but passive alignment alone
	# cannot start a hit or boost a simultaneous arm movement.
	sweep.drive_limit = INF
	if turn!=0 and not player.turning_input:
		var arm := endpoints(candidate,elevation,Transform3D.IDENTITY)
		sweep.drive_limit = maxf(arm[0].distance_to(previous[2]),arm[1].distance_to(previous[3]))/dt
	var driven: bool = (manipulated and minf(local_speed,sweep.drive_limit)>push_speed) or (turn!=0 and player.turning_input)
	sweep.cut_gain = cutting_effectiveness
	sweep.pierce_gain = piercing_effectiveness
	sweep.cut_loss = sever_energy_loss
	sweep.push_loss = push_energy_loss
	sweep.shell_loss = shell_energy_loss
	var progress := sweep.scan(get_world_3d().direct_space_state, get_tree().get_nodes_in_group("damageable"),
		to_global(Vector3(0.25,attack_height,0)), previous[0], previous[1], final[0], final[1], dt, minimum_speed,
		player.in_combat and (pitch < old_pitch or (pitch == 0 and driven)), push_speed, global_position.y - previous[4], path)
	pose = old_pose.lerp(candidate,progress)
	pitch = lerpf(old_pitch,elevation,progress)
	drag_loss = 1.0-(1.0-drag_loss)*progress
	if turn!=0:
		player.overflow = turn*(1.0-drag_loss)
		player.pending_turn -= player.overflow
		player.reference_yaw = wrapf(player.reference_yaw+turn-player.overflow,-PI,PI)
		player.rotation.y = player.reference_yaw
	rate *= minf(1.0-drag_loss,sweep.retained)
	pitch_rate *= minf(1.0-drag_loss,sweep.retained)
	track_swing(player,drive,local_speed)

func _physics_process(dt: float):
	var player = get_parent()
	# Changing the window can move the cursor in viewport space without a drag.
	if viewport_changed:
		viewport_changed = false
		last_mouse = get_viewport().get_mouse_position()
		manipulated = false
		player.pending_turn = 0
	var fresh_input := last_mouse != get_viewport().get_mouse_position()
	update_target(player.camera, player.in_combat, dt)
	var old_pose := pose
	var old_pitch := pitch
	follow_target(dt)
	follow_pitch(player.in_combat, dt)
	if previous:
		resolve_motion(old_pose,old_pitch,dt,fresh_input)
	if player.in_combat and pitch>0:
		stance = "Descending"
	var axis := blade_axis(pose.x, pitch)
	var wrist := solve_arm(pose, pitch)
	Forms.link(handle, wrist-axis*0.14, wrist+axis*GUARD_OFFSET)
	var crossbar := direction(pose.x).cross(Vector3.UP) * 0.24
	var start := wrist + axis * GUARD_OFFSET
	var end := start + axis * blade_length
	Forms.link(guard, start-crossbar, start+crossbar)
	Forms.link(blade, start, end)
	player.rig.update(player,self,dt)
	for event in sweep.events:
		if event.result in ["Sever","Kill","Split","Break"]:
			get_tree().call_group("blood","blade_mark",blade,event.along)
	if previous:
		vertical_speed = (end.y - previous[3].y)/dt
	previous = [to_global(start),to_global(end),start,end,global_position.y,global_transform]
