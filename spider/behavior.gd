extends RefCounted

# Short decisions on stable ground only. Traversal still owns the anchor
# and attack owns the airborne path, even if support is lost mid-leap.
var state := "Pursuit"
var timer := 0.0
var decide_in := 0.0
var side := 1.0
var pending := false
var withdraw := false
var guard_time := 0.0

# Summary for inspection only. Decisions use the independent traits.
func profile(s) -> String:
	if s.aggression>=0.7:
		return "Bold"
	if s.retreat_chance>0.55:
		return "Wary"
	if s.circle_chance>=0.35:
		return "Flanker"
	return "Mixed"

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
	if lost_leg:
		var chance: float = s.retreat_chance*(1.0-0.7*s.aggression)
		withdraw = withdraw or randf()<chance
	var interrupted: bool = s.attack.state=="Wind-up" and not s.attack.available(s)
	if not (interrupted or withdraw or (guard_time<=0 and shock>lerpf(9,16,s.aggression))):
		return
	if s.attack.state in ["Pounce","Landing","Recovery"]:
		pending = true
	elif grounded(s):
		if s.attack.state=="Wind-up":
			s.attack.state = "Pursuit"
			s.cooldown = maxf(0.4,s.cooldown)
		stagger(s)
	else:
		withdraw = false

func stagger(s):
	state = "Stagger"
	timer = s.stagger_time/sqrt(s.effective_mass)
	guard_time = timer+0.45
	s.compression = maxf(s.compression,0.12*s.size_factor)
	pending = false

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
	var distance: float = s.anchor.distance_to(s.player.position)/s.size_factor
	if state!="Pursuit":
		timer -= dt
		if state=="Retreat" and distance > s.attack_range+0.6:
			timer = 0
		if timer<=0:
			if state=="Stagger" and withdraw:
				state = "Retreat"
				timer = s.retreat_time*randf_range(0.7,1.3)
				withdraw = false
			else:
				resume(s)
		return
	decide_in -= dt
	if decide_in<=0 and distance<s.attack_range+1.3:
		decide_in = s.decision_interval
		if randf()<s.circle_chance and s.legs.size()>=4:
			side = -1 if randf()<0.5 else 1
			state = "Reposition"
			timer = s.decision_interval*randf_range(0.65,1.1)

func steer(toward: Vector3) -> Vector3:
	if state=="Retreat":
		return -toward*0.85
	if state=="Reposition":
		return toward.cross(Vector3.UP)*side*0.84+toward*0.25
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
