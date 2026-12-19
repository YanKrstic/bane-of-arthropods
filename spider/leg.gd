extends Node3D

const Forms = preload("res://forms.gd")
var factor := 1.0
var index: int
var side: float
var rest: Vector3
var stance: Vector3
var socket: Vector3
var foot: Vector3
var desired: Vector3
var origin: Vector3
var landing: Vector3
var swing := 1.0
var hip: Vector3
var knee: Vector3
var upper: Node3D
var lower: Node3D
var joint: Node3D
var probe: Vector3
var normal := Vector3.UP
var supported := true
var planted := true
var landing_valid := true
var probe_end: Vector3
var kick := Vector3.ZERO
var deflection := Vector3.ZERO
var recovery := 1.0
var displacement := Vector3.ZERO
var spring_velocity := Vector3.ZERO
var target_foot: Vector3
var impact_point: Vector3
var foot_weight := 0.0
var recovery_duration := 0.44
var resting_knee: Vector3

func setup(i: int, size_factor: float):
	factor = size_factor
	top_level = true
	global_transform = Transform3D.IDENTITY
	index = i
	side = -1 if i%2 == 0 else 1
	var row := floorf(i/2.0)-1.5
	rest = Vector3(side*(1.55-absf(row)*0.32),0,row*0.89)*factor
	# Spread the rear pairs laterally from the thorax. This leaves a
	# physical opening beside the orange bridge at combat height.
	if row>0:
		rest = Vector3(side*(1.42+0.10*row),0,row*0.60-0.21)*factor
	stance = rest
	socket = Vector3(side*0.27,0,row*(0.17 if row>0 else 0.22))*factor
	upper = Forms.rod(self,0.105*factor,Color("37203b"))
	lower = Forms.rod(self,0.093*factor,Color("271932"),0.22)
	joint = Forms.orb(self,Vector3.ZERO,0.132*factor,Color("fc7650"))

# Recenter the surviving footprint without moving planted feet. Keep
# one-sided legs on their own side of the torso and fan out the rows.
func rebalance(center: Vector3, count: int):
	var loss := 1.0-count/8.0
	stance = rest-center*minf(0.78,loss*1.65)
	stance.x = side*clampf(absf(stance.x)*(1.0+loss*0.27),0.66*factor,1.56*factor)
	stance.z *= 1.0+loss*0.35
	stance = stance.limit_length(1.76*factor)

func lift():
	origin = foot
	landing = desired
	landing_valid = supported
	planted = false
	swing = 0

func deflect(velocity: Vector3, strength: float, distance: float, seconds: float, contact: Vector3):
	impact_point = contact if contact.is_finite() else knee
	var from_hip := hip.distance_to(impact_point)
	var from_foot := foot.distance_to(impact_point)
	var leverage := clampf(from_hip/(0.94*factor), 0.2, 1.0)
	foot_weight = clampf(1.0-from_foot/(1.33*factor),0,1)
	kick = velocity.normalized() * distance * sqrt(clampf(strength, 0, 1)) * leverage
	spring_velocity = (spring_velocity + kick*48.0).limit_length(distance*48)
	recovery_duration = seconds
	recovery = 0
	if planted and (strength >= 0.55 or strength*foot_weight > 0.24):
		lift()

func integrate(dt: float):
	if recovery >= 1:
		return
	var spider = get_parent()
	recovery = minf(1.0, recovery+dt/recovery_duration)
	# Substep the spring so a delayed tick cannot destabilize a stiff leg.
	var steps := maxi(1,ceili(dt*120))
	var h := dt/steps
	for i in steps:
		spring_velocity -= (displacement*spider.leg_stiffness + spring_velocity*spider.leg_damping)*h
		displacement = (displacement + spring_velocity*h).limit_length(spider.deflection_distance*factor)
	deflection = displacement*(1.0-smoothstep(0.62,1.0,recovery))
	if recovery >= 1:
		displacement = Vector3.ZERO
		spring_velocity = Vector3.ZERO

func constrain(point: Vector3, pivot: Vector3, length: float, tolerance: float) -> Vector3:
	var diff := point-pivot
	return pivot + diff.normalized()*clampf(diff.length(),length*(1-tolerance),length*(1+tolerance))

func solve(body: Transform3D, dt: float, duration: float):
	var up := body.basis.y
	hip = body*socket
	integrate(dt)
	if swing < 1:
		swing = minf(1,swing+dt/duration)
		var lift_height := 0.26
		if get_parent().reaction.panic:
			lift_height += 0.11+0.04*sin(index+get_parent().limp*3)
		foot = origin.lerp(landing,smoothstep(0,1,swing))+up*sin(swing*PI)*lift_height*factor
		if swing>=1:
			foot = landing
			planted = landing_valid
		else:
			target_foot = foot
			foot += deflection * sin(swing * PI) * (0.45 + 0.55*foot_weight)
			var obstacle: Dictionary = get_parent().ray(hip,foot)
			if obstacle:
				foot = obstacle.position+obstacle.normal*0.04*factor
	if swing >= 1:
		target_foot = foot
	if hip.distance_to(foot) > 2.25*factor:
		foot = hip + (foot-hip).limit_length(2.25*factor)
		planted = false
	var chord := foot-hip
	var pole := (up+body.basis*rest*(0.32/factor)).slide(chord.normalized()).normalized()
	# Two unequal segments, with a minimum bend for emergency reaches.
	var d := maxf(0.3,chord.length()/factor)
	var x := clampf((d*d+0.94*0.94-1.33*1.33)/(2*d),-0.85,0.92)
	knee = hip+chord.normalized()*x*factor+pole*factor*sqrt(maxf(0.035,0.94*0.94-x*x))
	resting_knee = knee
	if recovery < 1:
		knee += deflection
		# Project only the compliant pose. Keep the gait targets independent.
		var tolerance: float = get_parent().joint_compliance
		for iteration in 3:
			knee = constrain(knee,hip,0.94*factor,tolerance)
			knee = constrain(knee,foot,1.33*factor,tolerance)
		deflection = knee-resting_knee
	var obstruction: Dictionary = get_parent().ray(hip,knee)
	if obstruction:
		knee = obstruction.position+obstruction.normal*0.12*factor
	Forms.link(upper,hip,knee)
	Forms.link(lower,knee,foot)
	joint.position = knee
