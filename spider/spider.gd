extends Node3D

const Forms = preload("res://forms.gd")
const Leg = preload("res://spider/leg.gd")
@export var climb_factor := 0.85
@export var climb_minimum := 5
var traversal := preload("res://spider/traversal.gd").new()
@export var pace := 1.85
@export var clearance := 0.83
@export var stride := 0.56
@export var step_time := 0.19
const Damage = preload("res://spider/damage.gd")
@export var durability := 32.0
@export var bite_interval := 1.2
@export var bite_damage := 12
@export var bite_range := 1.65
@export_group("Limb impacts")
## Effective contact speed in metres per second, evaluated per hit.
@export_range(1, 25, 0.1) var sever_speed := 8.0
@export_range(0.1, 0.6) var deflection_distance := 0.40
@export_range(0.2, 0.8) var recovery_time := 0.44
@export_group("Body impacts")
@export_range(8, 32, 0.1) var body_sever_speed := 14.0
@export_range(0.5, 4.0) var body_damage_scale := 2.0
var thorax: Node3D
var abdomen: Node3D
var cooldown := 0.5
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
	thorax = Forms.orb(self,Vector3.ZERO,0.51,Color("752940"))
	abdomen = Forms.orb(self, Damage.ABDOMEN, 0.54, Color("361d3d"))
	Forms.box(abdomen,Vector3(0,0.49,0),Vector3(0.17,0.1,0.42),Color("ef5d42"))
	var waist := Forms.rod(self, 0.15, Color("ea754a"), 1.0)
	Forms.link(waist, Damage.NECK_A, Damage.NECK_B)
	for side in [-1,1]:
		Forms.orb(thorax,Vector3(0.19*side,0.14,-0.43),0.105,Color("ffb335"))
	anchor = position
	position += up*clearance
	look_at(Vector3(player.position.x,position.y,player.position.z))
	for i in 8:
		var leg := Leg.new()
		add_child(leg)
		leg.setup(i)
		legs.append(leg)
		place(leg)
		leg.foot = leg.desired
		leg.planted = leg.supported
		leg.solve(transform,0,step_time)

	Damage.sync(self)

func strike(id: int, force: float, v: Vector3):
	if id == Damage.WAIST:
		if force > body_sever_speed:
			Damage.split(self, v)
			return "Split"
		return "Glance"
	if id == Damage.FRONT or id == Damage.REAR:
		var scale_factor := 1.15 if id == Damage.REAR else 1.0
		durability -= clampf(force * body_damage_scale * scale_factor, 6, 24)
		if durability <= 0:
			parts.clear()
			queue_free()
			return "Kill"
		return "Body"
	for leg in legs:
		if leg.index != id:
			continue
		if force <= sever_speed:
			leg.deflect(v, force / sever_speed, deflection_distance, recovery_time)
			return "Push"
		Damage.detach(self, leg, v)
		imbalance = 0
		for remaining in legs:
			imbalance += remaining.side/4
		if legs.size() < 3:
			state = "Down"
			motion = Vector3.ZERO
		return "Sever"
	return "Miss"

func _physics_process(dt):
	if state=="Down":
		position = position.lerp(anchor+up*0.52,1-exp(-6*dt))
		for leg in legs:
			leg.solve(transform,dt,duration)
		Damage.sync(self, dt)
		return
	cooldown -= dt
	var chest := player.position+Vector3.UP*0.85
	if cooldown<=0 and position.distance_to(chest)<bite_range and not ray(position,chest):
		player.bite(bite_damage)
		cooldown = bite_interval
	var offset := (player.position-anchor).slide(Vector3.UP)
	var wish := offset.normalized()
	if offset.length()<1.45 and absf(player.position.y-anchor.y)<0.7:
		wish = Vector3.ZERO
	for other in get_tree().get_nodes_in_group("spiders"):
		if other != self:
			var away: Vector3 = position-other.position
			wish += away.normalized()*clampf((1.95-away.length())*1.5,0,1.4)
	# Keep bodies outside the player even when crowded from behind.
	if offset.length()<1.25 and absf(player.position.y-anchor.y)<0.7:
		var toward := offset.normalized()
		wish = wish.slide(toward)-toward*minf(1,(1.25-offset.length())*6)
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
	if forward.length()<0.1:
		forward = (-basis.z).slide(up)
	if forward.length()>0.01:
		basis = basis.slerp(Basis.looking_at(forward.normalized(),up),1-exp(-9*dt)).orthonormalized()
	var loss := 1-legs.size()/8.0
	var height := clearance-loss*(0.24+0.13*sin(limp))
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
	var goal := position.lerp(anchor+up*height,1-exp(-22*dt))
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
	var reach := basis*(leg.rest-Vector3.RIGHT*imbalance*0.34)+motion*duration*0.72
	var target := anchor+reach.slide(up)
	leg.probe = target+up*0.72
	leg.probe_end = target-up*0.85
	var hit := probe_foot(leg)
	if not hit or position.distance_to(hit.position)>2.4:
		# Search inwards for a ledge or tuck the foot until support returns.
		leg.probe = position+reach*0.54
		leg.probe_end = leg.probe-up*1.7
		hit = probe_foot(leg)
	leg.supported = not hit.is_empty()
	if hit:
		leg.normal = hit.normal
		leg.desired = hit.position+leg.normal*0.02
	else:
		leg.desired = position+reach*0.65-up*0.48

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
				if leg.rest.distance_to(other.rest)<1.32 or (leg.side!=other.side and absf(leg.rest.z-other.rest.z)<0.1):
					safe = false
			if safe and leg.foot.distance_to(leg.desired)>0.12:
				leg.lift()
				moving.append(leg)
	for leg in legs:
		if leg.swing>=1 and (transform*leg.socket).distance_to(leg.foot)>2.13:
			leg.lift()
		leg.solve(transform,dt,duration)
