extends RefCounted

const Forms = preload("res://forms.gd")
const LINK := 0.76
const SWING := 0.44
const RELEASE_TIME := 0.32
var side: int
var phase: float
var planted := false
var supported := false
var release := 0.0
var shove := Vector3.ZERO
var foot: Vector3
var origin: Vector3
var target: Vector3
var knee: Vector3
var upper: MeshInstance3D
var lower: MeshInstance3D
var joint: MeshInstance3D

func _init(cell, sign_x: int, offset: float):
	side = sign_x
	phase = fposmod(offset + (0.5 if side==1 else 0.0),1)
	upper = Forms.rod(cell,0.069,Color("166778"))
	lower = Forms.rod(cell,0.057,Color("e19439"),0.22)
	joint = Forms.orb(cell,Vector3.ZERO,0.085,Color("ffbf47"))

func release_foot(kick: Vector3, leverage: float):
	var strength := kick.length()*leverage
	if strength<3.5:
		return
	release = RELEASE_TIME
	shove = kick.normalized()*minf(0.19,strength*0.022)
	planted = false

func solve(cell, space, travel: float, cycles: float, initial := false, dt := 0.0):
	var out: Vector3 = cell.basis.x*side
	var up: Vector3 = cell.basis.y
	var hip: Vector3 = cell.position+out*0.23
	var old := phase
	phase = fposmod(phase+travel*cycles,1)
	var reach := hip.distance_to(foot)
	if initial or phase<old or reach>1.47:
		origin = foot
		# Lead the hip through swing and part of stance. Keep the planted
		# target fixed until the next distance-driven lift.
		var lead := 0.0 if initial else minf(0.54,0.49/cycles)
		var start: Vector3 = cell.sample.p+out*1.02-cell.basis.z*lead
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(hip,start,1))
		if not hit:
			hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(start,start-up*1.37,1))
		target = hit.position if hit else hip+out*0.53-up*0.57
		supported = not hit.is_empty() and hip.distance_to(target)<1.48
		if initial or reach>1.47:
			foot = target
			origin = target
	if phase<SWING:
		var t := phase/SWING
		var height := 0.17
		if cell.get_parent().reaction.panic:
			height += 0.075+0.035*sin(cell.uid+t*TAU)
		foot = origin.lerp(target,smoothstep(0,1,t))+up*sin(t*PI)*height
	else:
		foot = target
	release = maxf(0,release-dt)
	if release>0:
		var t := 1-release/RELEASE_TIME
		foot += (shove.slide(up)+up*0.20)*sin(PI*t)
	planted = supported and release==0 and phase>=SWING and hip.distance_to(foot)<2*LINK
	var chord := (foot-hip).limit_length(2*LINK-0.005)
	foot = hip+chord
	var pole := (out+up*0.7).slide(chord.normalized()).normalized()
	knee = hip+chord*0.5+pole*sqrt(maxf(0,LINK*LINK-chord.length_squared()*0.25))
	joint.position = cell.to_local(knee)
	Forms.link(upper,cell.to_local(hip),joint.position)
	Forms.link(lower,joint.position,cell.to_local(foot))
