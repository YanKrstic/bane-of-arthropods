extends Node3D

const Forms = preload("res://forms.gd")
var index: int
var side: float
var rest: Vector3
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
var recovery_duration := 0.44
var resting_knee: Vector3

func setup(i: int):
	top_level = true
	global_transform = Transform3D.IDENTITY
	index = i
	side = -1 if i%2 == 0 else 1
	var row := floorf(i/2.0)-1.5
	rest = Vector3(side*(1.55-absf(row)*0.32),0,row*0.89)
	socket = Vector3(side*0.27,0,row*0.22)
	upper = Forms.rod(self,0.105,Color("37203b"))
	lower = Forms.rod(self,0.093,Color("271932"),0.22)
	joint = Forms.orb(self,Vector3.ZERO,0.132,Color("fc7650"))

func lift():
	origin = foot
	landing = desired
	landing_valid = supported
	planted = false
	swing = 0

func deflect(velocity: Vector3, strength: float, distance: float, seconds: float):
	# Every contact starts its own bounded reaction. No accumulated damage.
	kick = velocity.normalized() * distance * sqrt(clampf(strength, 0, 1))
	recovery_duration = seconds
	recovery = 0.0
	if strength >= 0.55 and planted:
		lift()

func solve(body: Transform3D, dt: float, duration: float):
	var up := body.basis.y
	hip = body*socket
	if recovery < 1.0:
		recovery = minf(1, recovery + dt / recovery_duration)
		# Critically damped impulse, tapered to zero at the end of recovery.
		var t := 5.0 * recovery
		deflection = kick * t * exp(1.0 - t) * (1.0 - smoothstep(0.6, 1.0, recovery))
	if swing < 1:
		swing = minf(1,swing+dt/duration)
		foot = origin.lerp(landing,smoothstep(0,1,swing))+up*sin(swing*PI)*0.26
		if swing>=1:
			foot = landing
			planted = landing_valid
		else:
			foot += deflection * sin(swing * PI) * 0.65
			var obstacle: Dictionary = get_parent().ray(hip,foot)
			if obstacle:
				foot = obstacle.position+obstacle.normal*0.04
	var chord := foot-hip
	var pole := (up+body.basis*rest*0.32).slide(chord.normalized()).normalized()
	# Two unequal segments, with a minimum bend for emergency reaches.
	var d := maxf(0.3,chord.length())
	var x := clampf((d*d+0.94*0.94-1.33*1.33)/(2*d),0.05,d*0.6)
	knee = hip+chord.normalized()*x+pole*sqrt(maxf(0.035,0.94*0.94-x*x))
	resting_knee = knee
	knee += deflection
	var obstruction: Dictionary = get_parent().ray(hip,knee)
	if obstruction:
		knee = obstruction.position+obstruction.normal*0.12
	Forms.link(upper,hip,knee)
	Forms.link(lower,knee,foot)
	joint.position = knee
