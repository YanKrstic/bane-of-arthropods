extends RefCounted

# Attack owns the trajectory. Ground decisions resume after recovery.
var state := "Pursuit"
var timer := 0.0
var decide_in := 0.0
var side := 1.0
var pending := false
var withdraw := false
var guard_time := 0.0
var flanking := false
var reengaging := false
var change_side := false
var orbit_start := Vector3.ZERO
var arc := 0.0
var reversed := false

func grounded(s) -> bool:
	return s.state=="Pursuit" and s.up.y>0.96 and not s.traversal.turning and s.traversal.wall.is_zero_approx() and s.traversal.avoid_time<=0

func resume(s):
	state = "Pursuit"
	timer = 0
	decide_in = s.decision_interval

func hurt(s, force: float, lost_leg: bool):
	if s.legs.size()<3:
		return
	var shock: float = force/sqrt(s.effective_mass)
	var heavy := shock>lerpf(9,16,s.aggression)
	if lost_leg or (heavy and guard_time<=0):
		withdraw = withdraw or randf()<s.retreat_chance
	var interrupted: bool = s.attack.state in ["Wind-up","Bite wind-up","Bite"] and not s.attack.available(s)
	if not (interrupted or withdraw or (guard_time<=0 and heavy)):
		return
	if s.attack.state in ["Pounce","Landing","Recovery","Bite recovery"]:
		pending = true
	elif grounded(s):
		if s.attack.state in ["Wind-up","Bite wind-up","Bite"]:
			s.attack.state = "Pursuit"
			s.cooldown = maxf(0.32,s.cooldown)
		stagger(s)
	else:
		withdraw = false

func stagger(s):
	state = "Stagger"
	timer = s.stagger_time/sqrt(s.effective_mass)
	guard_time = timer+0.45
	s.compression = maxf(s.compression,0.12*s.size_factor)
	pending = false

func landed(s, hit: bool):
	reengaging = false
	if s.profile=="Flanker" and not hit:
		change_side = true
		flanking = true

func blocked(s):
	# Try a new route instead of repeatedly aiming at an occupied landing.
	if s.profile!="Aggressive" or randf()<0.25:
		flanking = true
		change_side = true

func circle(s):
	state = "Circle"
	reengaging = true
	timer = s.circle_time*randf_range(0.67,1.33)
	arc = 0
	reversed = false
	orbit_start = (s.anchor-s.player.position).slide(Vector3.UP).normalized()
	if change_side:
		side = -side
	elif s.profile=="Flanker":
		# Select the tangent that moves away from the current facing.
		var tangent := Vector3.UP.cross(orbit_start)
		side = 1 if tangent.dot(s.player.basis.z)>=0 else -1
	else:
		side = -1 if randf()<0.5 else 1
	change_side = false
	flanking = false

func tick(s, dt: float):
	guard_time = maxf(0,guard_time-dt)
	if s.attack.state!="Pursuit":
		return
	if not grounded(s):
		resume(s)
		withdraw = false
		pending = false
		return
	if pending:
		stagger(s)
	var radial: Vector3 = (s.anchor-s.player.position).slide(Vector3.UP)
	var distance: float = radial.length()/s.size_factor
	timer = maxf(0,timer-dt)
	match state:
		"Stagger":
			if timer<=0:
				if withdraw:
					state = "Retreat"
					timer = s.retreat_time*randf_range(0.70,1.30)
					withdraw = false
				else:
					resume(s)
		"Retreat":
			if timer<=0 or distance>s.attack_range+0.6:
				circle(s)
		"Circle":
			arc = orbit_start.angle_to(radial)
			var limit: float = deg_to_rad(s.player.get_node("Sword").half_angle_degrees)
			var exposed: bool = (-s.player.basis.z).angle_to(radial)>limit
			if timer<=0 or distance>s.attack_range+2.0 or (arc>=deg_to_rad(s.orbit_degrees) and (s.profile!="Flanker" or exposed)):
				resume(s)
		"Pursuit":
			decide_in -= dt
			if distance>s.attack_range+2:
				reengaging = false
			if distance<s.attack_range+1.3 and (flanking or (not reengaging and decide_in<=0)):
				decide_in = s.decision_interval
				if flanking or randf()<s.circle_chance:
					circle(s)

func steer(s, offset: Vector3) -> Vector3:
	var toward := offset.normalized()
	if state=="Retreat":
		return -toward*0.85
	if state=="Circle":
		var radius: float = s.attack_range*s.size_factor*s.engagement*s.orbit_radius_fraction
		var correction := clampf((offset.length()-radius)*0.86,-0.82,0.82)
		return toward.cross(Vector3.UP)*side*0.90+toward*correction
	return Vector3.ZERO

func avoid(s, offset: Vector3) -> Vector3:
	if state=="Retreat":
		circle(s)
		var tangent := steer(s,offset)
		if safe(s,tangent):
			return tangent
	if not reversed:
		reversed = true
		side = -side
		var alternate := steer(s,offset)
		if safe(s,alternate):
			return alternate
	resume(s)
	return Vector3.ZERO

# Validate the actual path after neighbor separation. Check the rear shell
# as well as the next anchor before walking backwards toward a wall.
func safe(s, wish: Vector3) -> bool:
	var k: float = s.size_factor
	var heading := wish.normalized()
	var rear: Vector3 = s.abdomen.global_position
	if s.ray(s.position,s.position+heading*1.05*k) or s.ray(rear,rear+heading*0.8*k):
		return false
	for distance in [0.14,0.72]:
		var next: Vector3 = s.anchor+heading*distance*k
		var floor_hit: Dictionary = s.ray(next+Vector3.UP*0.35*k,next-Vector3.UP*0.35*k)
		if not floor_hit or floor_hit.normal.y<0.96:
			return false
	return true
