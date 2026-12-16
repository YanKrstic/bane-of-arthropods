extends Node3D

const Forms = preload("res://forms.gd")
const Leg = preload("res://spider/leg.gd")
@export var climb_factor := 0.85
@export var climb_minimum := 5
var traversal := preload("res://spider/traversal.gd").new()
@export var pace := 2.3
@export var clearance := 0.83
@export var stride := 0.56
@export var step_time := 0.16
const Damage = preload("res://spider/damage.gd")
@export_range(0.85,1.15) var size_factor := 1.0
@export_range(0.85,1.2) var speed_factor := 1.0
var bridge_height := 0.12
@export_group("Temperament")
## Directly placed spiders use these values. G spawns sample the spawner ranges.
@export_range(0,1) var aggression := 1.0
@export_range(0,1) var retreat_chance := 0.0
@export_range(0,1) var circle_chance := 0.0
@export_range(0,1) var persistence := 1.0
@export_range(0.75,1) var engagement := 1.0
@export_range(0.2,1.5) var decision_interval := 0.65
@export_range(0.1,0.5) var stagger_time := 0.22
@export_range(0.3,2) var retreat_time := 0.85
@export_group("Pounce")
@export_range(3,8) var pounce_minimum := 5
@export_range(1.5,4.0) var attack_range := 2.85
@export_range(0.25,0.45) var windup_time := 0.29
@export_range(0.15,0.75) var jump_height := 0.42
@export_range(3,10) var jump_speed := 7.0
@export_range(0.14,0.32) var minimum_flight := 0.19
## How much of the original wind-up aim to retain at launch.
@export_range(0,1) var commitment := 0.55
@export_range(0.2,1) var landing_recovery := 0.36
var behavior := preload("res://spider/behavior.gd").new()
var attack := preload("res://spider/attack.gd").new()
@export var bite_interval := 1.05
@export var bite_damage := 12
@export_range(0.42,0.6) var contact_radius := 0.51
@export_group("Limb impacts")
## Effective contact speed in metres per second, evaluated per hit.
@export_range(1, 25, 0.1) var sever_speed := 8.0
@export_range(0.1, 0.6) var deflection_distance := 0.40
@export_range(0.2, 0.8) var recovery_time := 0.44
@export_range(100, 600) var leg_stiffness := 270.0
@export_range(16, 60) var leg_damping := 28.0
@export_range(0.02, 0.15) var joint_compliance := 0.10
@export_group("Body impacts")
@export_range(8, 32, 0.1) var body_sever_speed := 14.0
@export_range(0.6,1.6) var base_mass := 1.0
var effective_mass := 1.0
var compression := 0.0
var recoil := Vector3.ZERO
var waist: Node3D
var warning_mark: MeshInstance3D
var thorax: Node3D
var abdomen: Node3D
var cooldown := 0.1
var imbalance := 0.0
var limp := 0.0
var player: Node3D
var legs: Array[Leg] = []
var parts := {}
var anchor: Vector3
var up := Vector3.UP
var motion := Vector3.ZERO
var duration := 0.2
var state := "Pursuit"

func _ready():
	add_to_group("spiders")
	# Bake dimensions once. Never scale the traversal frame or top-level legs.
	var k := size_factor
	effective_mass = clampf(base_mass*k*k,0.65,1.65)
	clearance *= k
	stride *= k
	pace *= speed_factor
	step_time *= clampf(k/speed_factor,0.76,1.15)
	attack.timing = randf_range(0.96,1.04)*lerpf(1.15,0.96,aggression)
	attack.interval = randf_range(0.94,1.06)*lerpf(1.17,0.94,aggression)
	thorax = Forms.orb(self,Vector3.ZERO,0.51*k,Color("752940"))
	abdomen = Forms.orb(self, Damage.ABDOMEN*k, 0.54*k, Color("361d3d"))
	warning_mark = Forms.box(abdomen,Vector3(0,0.49,0)*k,Vector3(0.17,0.1,0.42)*k,Color("ef5d42"))
	waist = Forms.rod(self, 0.15*k, Color("ea754a"), 1.0)
	update_bridge()
	for side in [-1,1]:
		Forms.orb(thorax,Vector3(0.19*side,0.14,-0.43)*k,0.105*k,Color("ffb335"))
	anchor = position
	position += up*clearance
	look_at(Vector3(player.position.x,position.y,player.position.z))
	for i in 8:
		var leg := Leg.new()
		add_child(leg)
		leg.setup(i,k)
		legs.append(leg)
		place(leg)
		leg.foot = leg.desired
		leg.planted = leg.supported
		leg.solve(transform,0,step_time)

	Damage.sync(self)

func update_bridge():
	# Arch the visible waist enough for the fixed combat plane on small bodies.
	bridge_height = maxf(0.12*size_factor, 0.97 - clearance)
	Forms.link(waist, Vector3(0,bridge_height,0.40*size_factor), Vector3(0,bridge_height,0.83*size_factor))

func strike(id: int, force: float, v: Vector3, contact := Vector3.INF):
	if id == Damage.WAIST:
		if force > body_sever_speed:
			Damage.Debris.retire(self, v, true)
			return "Split"
	if id in [Damage.FRONT, Damage.REAR, Damage.WAIST]:
		# Keep the supporting anchor fixed. The body and its capsules yield
		# together while the planted legs flex to take the load.
		recoil = v.limit_length(12) * (0.013/effective_mass)
		compression = minf(force*0.009/effective_mass,0.14)
		behavior.hurt(self,force,false)
		return "Glance" if id == Damage.WAIST else "Body"
	for leg in legs:
		if leg.index != id:
			continue
		if force <= sever_speed:
			leg.deflect(v, force / sever_speed, deflection_distance*size_factor, recovery_time, contact)
			return "Push"
		Damage.detach(self, leg, v)
		if legs.is_empty():
			Damage.Debris.retire(self, v, false)
			return "Kill"
		imbalance = 0
		for remaining in legs:
			imbalance += remaining.side/4
		recoil = v.limit_length(12)*(0.007/effective_mass)
		if legs.size()<3:
			if attack.state!="Pounce":
				collapse()
		else:
			behavior.hurt(self,force,true)
		return "Sever"
	return "Miss"

func collapse():
	state = "Down"
	attack.state = "Incapacitated"
	behavior.state = "Down"
	behavior.timer = 0
	for survivor in legs:
		place(survivor)
		survivor.lift()
	motion = Vector3.ZERO

func _physics_process(dt):
	recoil *= exp(-10*dt/sqrt(effective_mass))
	compression *= exp(-8*dt)
	if state=="Down":
		position = position.lerp(anchor+up*(0.68*size_factor)+recoil,1-exp(-6*dt))
		for leg in legs:
			leg.solve(transform,dt,duration)
		Damage.sync(self, dt)
		return
	cooldown -= dt
	behavior.tick(self,dt)
	var attacking := behavior.state=="Pursuit" and attack.tick(self, dt)
	if legs.size()<3 and attack.state!="Pounce":
		collapse()
	var charge := 0.0
	if attack.state == "Wind-up":
		charge = clampf(attack.elapsed/attack.duration,0,1)
	warning_mark.scale.x = 1.0 + 2.2*charge
	var tint := Color("ef5d42").lerp(Color("fff087"),charge)
	if behavior.state=="Retreat":
		tint = Color("78eaff")
	elif behavior.state=="Stagger":
		tint = Color.WHITE
	warning_mark.material_override.albedo_color = tint
	if attacking:
		Damage.sync(self, dt)
		return
	var offset := (player.position-anchor).slide(Vector3.UP)
	var wish := offset.normalized()
	if offset.length()<0.32+1.13*size_factor and absf(player.position.y-anchor.y)<0.7:
		wish = Vector3.ZERO
	if behavior.state!="Pursuit":
		wish = behavior.steer(offset.normalized())
	for other in get_tree().get_nodes_in_group("spiders"):
		if other != self:
			var away: Vector3 = position-other.position
			wish += away.normalized()*clampf((0.975*(size_factor+other.size_factor)-away.length())*1.5,0,1.4)
	# Keep bodies outside the player even when crowded from behind.
	if offset.length()<0.32+0.93*size_factor and absf(player.position.y-anchor.y)<0.7:
		var toward := offset.normalized()
		var repel := minf(1,(0.32+0.93*size_factor-offset.length())*6)
		wish = wish.slide(toward)+toward*minf(-repel,wish.dot(toward))
	if behavior.state=="Stagger":
		wish = Vector3.ZERO
	elif behavior.state!="Pursuit" and not behavior.safe(self,wish):
		behavior.resume(self)
		wish = Vector3.ZERO
	limp += dt*10
	var capacity := legs.size()/8.0
	var speed := pace*capacity*(1-absf(imbalance)*0.25)*(1-(1-capacity)*0.5*sin(limp))
	motion = wish.slide(Vector3.UP).limit_length()*speed
	traversal.advance(self,dt,speed)
	gait(dt)
	Damage.sync(self, dt)

func ray(a: Vector3, b: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

func align_body(dt: float):
	var forward := motion.slide(up)
	if behavior.state in ["Retreat","Reposition"]:
		forward = (player.position-anchor).slide(up)
	if forward.length()<0.1:
		forward = (-basis.z).slide(up)
	if forward.length()>0.01:
		basis = basis.slerp(Basis.looking_at(forward.normalized(),up),1-exp(-9*dt/sqrt(effective_mass))).orthonormalized()
	var loss := 1-legs.size()/8.0
	var height := clearance-compression-loss*size_factor*(0.24+0.13*sin(limp))
	# Blend in the stance across steps, excluding feet on a different face.
	var stance := Vector3.ZERO
	var count := 0
	for leg in legs:
		var delta := leg.foot-anchor
		var elevation := delta.dot(up)
		if leg.planted and absf(elevation)<0.45:
			stance += delta.slide(up).normalized()*elevation
			count += 1
	var support_up := (up-stance/maxi(1,count)).normalized()
	var tilt := Basis(basis.z,imbalance*0.31+loss*0.12*cos(limp))
	var facing := -basis.z
	if absf(facing.dot(tilt*support_up))<0.999:
		basis = basis.slerp(Basis.looking_at(facing,tilt*support_up),1-exp(-12*dt)).orthonormalized()
	var goal := position.lerp(anchor+up*height+recoil,1-exp(-22*dt))
	position = position.move_toward(goal,dt*5.0)

func probe_foot(leg: Leg) -> Dictionary:
	var hit := ray(position,leg.probe)
	if hit:
		leg.probe = hit.position
		leg.probe_end = hit.position
	else:
		hit = ray(leg.probe,leg.probe_end)
	return hit

func place(leg: Leg):
	var reach := basis*(leg.rest-Vector3.RIGHT*imbalance*0.34*size_factor)
	if attack.state == "Pursuit":
		reach += motion*duration*0.72
	elif attack.state == "Wind-up":
		reach *= 0.85
	var target := anchor+reach.slide(up)
	leg.probe = target+up*0.72*size_factor
	leg.probe_end = target-up*0.85*size_factor
	var hit := probe_foot(leg)
	if not hit or position.distance_to(hit.position)>2.4*size_factor:
		# Search inwards for a ledge or tuck the foot until support returns.
		leg.probe = position+reach*0.54
		leg.probe_end = leg.probe-up*1.7*size_factor
		hit = probe_foot(leg)
	leg.supported = not hit.is_empty()
	if hit:
		leg.normal = hit.normal
		leg.desired = hit.position+leg.normal*0.02*size_factor
	else:
		leg.desired = position+reach*0.65-up*0.48*size_factor

func gait(dt: float):
	var busy := false
	var scale_speed := clampf(motion.length()/pace,0,1)
	duration = step_time*lerpf(1.45,1,scale_speed)
	var candidate: Leg
	var worst := 0.0
	for leg in legs:
		place(leg)
		busy = busy or leg.swing < 1
		var error := leg.foot.distance_to(leg.desired)
		if not leg.planted and leg.supported:
			error += stride
		if error > worst:
			worst = error
			candidate = leg
	if not busy and worst>stride*lerpf(0.6,1,scale_speed):
		# Rebuild a support group around the most overdue remaining leg.
		var moving := [candidate]
		candidate.lift()
		for leg in legs:
			if moving.size()>=floori(legs.size()*0.5):
				break
			var safe := true
			for other in moving:
				if leg.rest.distance_to(other.rest)<1.32*size_factor or (leg.side!=other.side and absf(leg.rest.z-other.rest.z)<0.1):
					safe = false
			if safe and leg.foot.distance_to(leg.desired)>0.12:
				leg.lift()
				moving.append(leg)
	for leg in legs:
		if leg.swing>=1 and (transform*leg.socket).distance_to(leg.foot)>2.13*size_factor:
			leg.lift()
		leg.solve(transform,dt,duration)
