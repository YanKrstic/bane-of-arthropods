extends RefCounted

const Forms = preload("res://forms.gd")
var jaws := []
var opening := 0.0
var scale: float

func setup(shell: Node3D, k: float):
	scale = k
	for side in [-1,1]:
		var base := Forms.rod(shell,0.095*k,Color("b84c39"),0.74)
		var tooth := Forms.rod(shell,0.079*k,Color("ffdf92"),0.08)
		jaws.append([base,tooth])
	pose(0)

func pose(amount: float):
	opening = clampf(amount,0,1)
	for i in 2:
		var side := 2*i-1
		var root := Vector3(side*0.19,-0.08,-0.38)
		var hinge := Vector3(side*(0.28+0.15*opening),-0.11,-0.68+0.09*opening)
		var tip := Vector3(side*(0.055+0.45*opening),-0.03,-0.94+0.13*opening)
		Forms.link(jaws[i][0],root*scale,hinge*scale)
		Forms.link(jaws[i][1],hinge*scale,tip*scale)

func tips() -> Array:
	var result := []
	for jaw in jaws:
		result.append(jaw[1].to_global(Vector3.UP*0.5))
	return result

func sweep(s, before: Array) -> bool:
	var p: Vector3 = s.player.position
	var face: Vector3 = s.thorax.global_position
	if (-s.basis.z).dot((p-face).slide(Vector3.UP).normalized())<0.65:
		return false
	var after := tips()
	for i in 2:
		var pair := Geometry3D.get_closest_points_between_segments(before[i],after[i],p+s.player.AXIS_BOTTOM,p+s.player.AXIS_TOP)
		if pair[0].distance_to(pair[1])>(s.player.BODY_RADIUS+0.065*scale)*s.player.CONTACT_SCALE:
			continue
		if s.ray(face,pair[0]) or s.ray(pair[0],pair[1]) or s.occupancy.blocked(s,face,pair[1],0,false):
			continue
		var point: Vector3 = pair[1]+(pair[0]-pair[1]).normalized()*s.player.BODY_RADIUS
		s.player.bite(s.light_damage,point,after[i]-before[i])
		return true
	return false
