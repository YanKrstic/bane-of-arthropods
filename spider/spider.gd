extends Node3D

const Forms = preload("res://forms.gd")
const Leg = preload("res://spider/leg.gd")
@export var climb_factor := 0.85
@export var climb_minimum := 5
var traversal := preload("res://spider/traversal.gd").new()
@export_range(1,7) var pace := 3.6
@export var clearance := 0.83
@export var stride := 0.61
@export var step_time := 0.105
const Damage = preload("res://spider/damage.gd")
@export_range(0.85,1.15) var size_factor := 1.0
@export_range(0.85,1.2) var speed_factor := 1.0
var bridge_height := 0.12
@export_group("Ground mobility")
## Final fractions of pace after limb loss. Intermediate counts interpolate.
@export_range(0.01,0.5) var crawl_fraction := 0.19
@export_range(0.2,1) var three_leg_fraction := 0.65
@export_range(0.2,1) var four_leg_fraction := 0.80
@export_range(0.2,1) var six_leg_fraction := 0.95
@export_group("Temperament")
# Direct placements default to pursuit. G spawns choose a profile and traits together.
var profile := "Aggressive"
@export_range(0,1) var aggression := 1.0
@export_range(0,1) var retreat_chance := 0.0
@export_range(0,1) var circle_chance := 0.0
@export_range(0,1) var persistence := 1.0
@export_range(0.75,1) var engagement := 1.0
@export_range(0.2,1.5) var decision_interval := 0.65
@export_range(0.1,0.5) var stagger_time := 0.22
@export_range(0.3,2) var retreat_time := 1.15
@export_range(1,4) var circle_time := 2.25
@export_range(40,160) var orbit_degrees := 90.0
@export_range(0.55,1.0) var orbit_radius_fraction := 0.83
@export_group("Pounce")
@export_range(3,8) var pounce_minimum := 3
@export_range(1.5,7.0) var attack_range := 4.5
@export_range(0.12,0.5) var windup_time := 0.19
@export_range(0.15,0.75) var jump_height := 0.42
@export_range(3,16) var jump_speed := 11.0
@export_range(0.09,0.32) var minimum_flight := 0.12
@export_range(1.6,3.5) var lunge_range := 2.65
@export_range(0,0.55) var prediction_time := 0.46
## Allow some extra reach for lateral interception after preparation.
@export_range(0,1.0) var intercept_extension := 0.60
## How much of the original wind-up aim to retain at launch.
@export_range(0,1) var commitment := 0.12
@export_range(0.1,1) var landing_recovery := 0.25
var reaction := preload("res://fire/response.gd").new()
var behavior := preload("res://spider/behavior.gd").new()
var attack := preload("res://spider/attack.gd").new()
@export_range(0.25,2) var bite_interval := 0.75
@export var bite_damage := 12
@export_range(0.42,0.6) var contact_radius := 0.51
@export_group("Close bite")
@export_range(1,12) var light_damage := 6
@export_range(0.65,1.15) var light_reach := 1.13
@export_range(0.08,0.35) var light_windup := 0.15
@export_range(0.1,0.5) var light_recovery := 0.24
@export_range(0.35,1.5) var light_interval := 0.60
var mouth := preload("res://spider/mouth.gd").new()
@export_group("Limb impacts")
## Effective contact speed in metres per second, evaluated per hit.
@export_range(1, 25, 0.1) var sever_speed := 8.0
@export_range(0.1, 0.6) var deflection_distance := 0.40
@export_range(0.2, 0.8) var recovery_time := 0.44
@export_range(100, 600) var leg_stiffness := 270.0
@export_range(16, 60) var leg_damping := 28.0
@export_range(0.02, 0.15) var joint_compliance := 0.10
@export_group("Body impacts")
@export_range(8, 32, 0.1) var body_sever_speed := 12.1
@export_range(0.15,0.24) var waist_radius := 0.215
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
@onready var fire = $"../../Fire"
@onready var occupancy = $"../../Occupancy"
var before_angle: float
var before_up: Vector3
var before_pose: Transform3D
var before_anchor: Vector3
var anchor: Vector3
var up := Vector3.UP
var motion := Vector3.ZERO
var duration := 0.2
var state := "Pursuit"

func _ready():
	add_to_group("spiders")
	add_to_group("damageable")
	# Bake dimensions once. Never scale the traversal frame or top-level legs.
	var k := size_factor
	effective_mass = clampf(base_mass*k*k,0.65,1.65)
	clearance *= k
	stride *= k
	pace *= speed_factor
	step_time *= clampf(k/speed_factor,0.76,1.15)
	behavior.flanking = profile=="Flanker"
	attack.timing = randf_range(0.96,1.04)*lerpf(1.15,0.96,aggression)
	attack.interval = randf_range(0.94,1.06)*lerpf(1.17,0.94,aggression)
	# Seat the smaller shells around the bridge without raising the
	# traversal anchor, hips or attack trajectory.
	var seat := Vector3.UP*maxf(0,1.0-k)*0.48
	thorax = Forms.orb(self,seat,0.51*k,Color("752940"))
	abdomen = Forms.orb(self,seat+Damage.ABDOMEN*k, 0.54*k, Color("361d3d"))
	mouth.setup(thorax,k)
	occupancy.track(self,thorax,0.51*k)
	occupancy.track(self,abdomen,0.54*k)
	warning_mark = Forms.box(abdomen,Vector3(0,0.49,0)*k,Vector3(0.17,0.1,0.42)*k,Color("ef5d42"))
	waist = Forms.rod(self, waist_radius*k, Color("ea754a"), 1.0)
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

	update_bridge()
	Damage.sync(self)
	preload("res://fire/anatomy.gd").spider(fire,self)

func mobility() -> float:
	match legs.size():
		0, 1: return 0.0
		2: return crawl_fraction
		3: return three_leg_fraction
		4: return four_leg_fraction
		5: return lerpf(four_leg_fraction,six_leg_fraction,0.6)
		6: return six_leg_fraction
		7: return lerpf(six_leg_fraction,1.0,0.8)
	return 1.0

func resting_height() -> float:
	return clearance-(1.0-legs.size()/8.0)*0.21*size_factor

func update_bridge():
	# Raise the joint as the resting stance lowers. It still travels with
	# the body during a crouch, leap, recoil or change of surface.
	var k := size_factor
	bridge_height = clampf(0.995-resting_height(),0.055*k,0.48*k)
	Forms.link(waist,Vector3(0,bridge_height,Damage.BRIDGE_START*k),Vector3(0,bridge_height,Damage.BRIDGE_END*k))

func strike(id: int, force: float, v: Vector3, contact := Vector3.INF, blade_velocity := Vector3.ZERO):
	if is_queued_for_deletion():
		return "Miss"
	var spray := (v if blade_velocity.is_zero_approx() else blade_velocity).normalized()*force
	if id == Damage.WAIST:
		if force > body_sever_speed:
			var at: Vector3 = contact if contact.is_finite() else waist.global_position
			get_tree().call_group("blood","wound",thorax,at,spray,true)
			get_tree().call_group("blood","fleck",abdomen,at+up*0.2,0.10,true)
			Damage.Debris.retire(self, v, true, at)
			return "Split"
	if id in [Damage.FRONT, Damage.REAR, Damage.WAIST]:
		# Keep the supporting anchor fixed. The body and its capsules yield
		# together while the planted legs flex to take the load.
		recoil = v.limit_length(12) * (0.013/effective_mass)
		compression = minf(force*0.009/effective_mass,0.14)
		if force>=sever_speed:
			var shell := abdomen if id==Damage.REAR else thorax
			get_tree().call_group("blood","fleck",shell,contact if contact.is_finite() else shell.global_position,0.058)
		behavior.hurt(self,force,false)
		return "Glance" if id == Damage.WAIST else "Body"
	for leg in legs:
		if leg.index != id:
			continue
		var at: Vector3 = contact if contact.is_finite() else leg.knee
		var upper := Geometry3D.get_closest_point_to_segment(at,leg.hip,leg.knee)
		var lower := Geometry3D.get_closest_point_to_segment(at,leg.knee,leg.foot)
		var rod = leg.upper if at.distance_squared_to(upper)<=at.distance_squared_to(lower) else leg.lower
		if force <= sever_speed:
			if force>sever_speed*0.72:
				get_tree().call_group("blood","fleck",rod,at,0.061)
			leg.deflect(v, force / sever_speed, deflection_distance*size_factor, recovery_time, contact)
			return "Push"
		# The final leg and its intact corpse are a single blade contact.
		get_tree().call_group("blood","wound",rod,at,spray,false)
		get_tree().call_group("blood","fleck",thorax,leg.hip+up*0.2,0.063)
		return remove_leg(leg,v,at,force)
	return "Miss"

func burn_waist():
	if not is_queued_for_deletion():
		Damage.Debris.retire(self,Vector3.ZERO,true,waist.global_position)

func burn_leg(leg):
	if not is_queued_for_deletion() and leg in legs:
		remove_leg(leg,Vector3.ZERO,leg.knee,0)

func remove_leg(leg, v: Vector3, at: Vector3, force: float):
	Damage.detach(self, leg, v, at)
	if legs.is_empty():
		Damage.Debris.retire(self, v, false, at)
		return "Kill"
	update_bridge()
	imbalance = 0
	for remaining in legs:
		imbalance += remaining.side/4
	var center := Vector3.ZERO
	for survivor in legs:
		center += survivor.rest/legs.size()
	for survivor in legs:
		survivor.rebalance(center,legs.size())
	recoil = v.limit_length(12)*(0.007/effective_mass)
	if legs.size()<3:
		if attack.state!="Pounce":
			lose_support()
	else:
		behavior.hurt(self,force,true)
	return "Sever"

func lose_support():
	behavior.resume(self)
	if not attack.biting():
		mouth.pose(0)
		attack.state = attack.resting_state(self)
	if legs.size()==2:
		return
	state = "Down"
	behavior.state = "Down"
	behavior.timer = 0
	for survivor in legs:
		place(survivor)
		survivor.lift()
	motion = Vector3.ZERO

func _physics_process(dt):
	before_angle = traversal.angle
	before_up = up
	before_pose = transform
	before_anchor = anchor
	recoil *= exp(-10*dt/sqrt(effective_mass))
	compression *= exp(-8*dt)
	cooldown -= dt
	reaction.update(fire,self,position,player.position,dt)
	if reaction.panic and attack.biting():
		attack.state = attack.resting_state(self)
		mouth.pose(0)
		cooldown = maxf(cooldown,0.25)
	if state=="Down":
		if not reaction.panic and attack.tick(self,dt):
			Damage.sync(self,dt)
			return
		position = position.lerp(anchor+up*(0.68*size_factor)+recoil,1-exp(-6*dt))
		for leg in legs:
			leg.solve(transform,dt,duration)
		Damage.sync(self, dt)
		return
	var attacking := false
	if reaction.panic:
		if attack.state=="Pounce":
			# Finish the committed arc without an offensive contact.
			attacking = attack.tick(self,dt)
		elif legs.size()>=3:
			attack.state = "Pursuit"
			behavior.resume(self)
			cooldown = maxf(cooldown,0.25)
	else:
		behavior.tick(self,dt)
		var detouring := reaction.avoiding and attack.state=="Pursuit"
		attacking = not detouring and behavior.state=="Pursuit" and attack.tick(self,dt)
	if legs.size()<3 and attack.state=="Landing":
		lose_support()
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
	if mouth.opening>0:
		mouth.pose(0)
	var offset := (player.position-anchor).slide(Vector3.UP)
	var goal: Vector3 = player.get_parent().level.pursuit(anchor,player.position)
	var wish := (goal-anchor).slide(Vector3.UP).normalized()
	if offset.length()<player.BODY_RADIUS+1.13*size_factor and absf(player.position.y-anchor.y)<0.7:
		wish = Vector3.ZERO
	if behavior.state!="Pursuit":
		wish = behavior.steer(self,offset)
	elif behavior.flanking and behavior.grounded(self):
		var angled := (wish+wish.cross(Vector3.UP)*behavior.side*0.72).normalized()
		if behavior.safe(self,angled):
			wish = angled
	if reaction.panic or (reaction.avoiding and behavior.state in ["Pursuit","Circle"]):
		wish = reaction.heading
	wish = occupancy.steer(self,wish,pace*mobility(),up)
	# Keep bodies outside the player even when crowded from behind.
	if offset.length()<player.BODY_RADIUS+0.93*size_factor and absf(player.position.y-anchor.y)<0.7:
		var toward := offset.normalized()
		var repel := minf(1,(player.BODY_RADIUS+0.93*size_factor-offset.length())*6)
		wish = wish.slide(toward)+toward*minf(-repel,wish.dot(toward))
	if behavior.state=="Stagger":
		wish = Vector3.ZERO
	elif behavior.state!="Pursuit" and not behavior.safe(self,wish):
		wish = behavior.avoid(self,offset)
	limp += dt*10
	var speed := pace*mobility()
	if reaction.panic:
		speed *= fire.panic_speed
	motion = wish.slide(Vector3.UP).limit_length()*speed
	traversal.advance(self,dt,speed)
	occupancy.separate_spider(self,dt)
	gait(dt)
	Damage.sync(self, dt)

func ray(a: Vector3, b: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

func align_body(dt: float):
	var forward := motion.slide(up)
	# At bite range, a small separation correction is a backward step.
	# Keep the mouth pointed at the target during this correction.
	var toward := (player.position-anchor).slide(up)
	var backing: bool = behavior.grounded(self) and not reaction.panic and forward.dot(toward)<0 \
		and toward.length()<player.BODY_RADIUS+0.93*size_factor
	if backing or behavior.state in ["Retreat","Circle"]:
		forward = toward
	if forward.length()<0.1:
		forward = (-basis.z).slide(up)
	if forward.length()>0.01:
		basis = basis.slerp(Basis.looking_at(forward.normalized(),up),1-exp(-9*dt/sqrt(effective_mass))).orthonormalized()
	var loss := 1-legs.size()/8.0
	var height := resting_height()-compression-loss*size_factor*0.07*sin(limp)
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
	var goal := position.lerp(anchor+up*height+recoil,1-exp(-30*dt))
	position = position.move_toward(goal,dt*6.5)

func probe_foot(leg: Leg) -> Dictionary:
	var hit := ray(position,leg.probe)
	if hit:
		leg.probe = hit.position
		leg.probe_end = hit.position
	else:
		hit = ray(leg.probe,leg.probe_end)
	return hit

func place(leg: Leg):
	var reach := basis*leg.stance
	if attack.state in ["Pursuit","Crawl"]:
		reach += motion*duration*(1.12 if legs.size()<=4 else 0.88)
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
	if reaction.panic:
		duration /= fire.panic_speed
	if legs.size()==3:
		duration *= 0.79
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
				if leg.stance.distance_to(other.stance)<1.32*size_factor or (leg.side!=other.side and absf(leg.rest.z-other.rest.z)<0.1):
					safe = false
			if safe and leg.foot.distance_to(leg.desired)>0.12:
				leg.lift()
				moving.append(leg)
	for leg in legs:
		if leg.swing>=1 and (transform*leg.socket).distance_to(leg.foot)>2.13*size_factor:
			leg.lift()
		leg.solve(transform,dt,duration)
