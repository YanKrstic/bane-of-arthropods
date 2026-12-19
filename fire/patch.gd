extends RefCounted

var center: Vector3
var normal: Vector3
var radius: float
var life: float
var samples := []
var phase: float
var tangent: Vector3

static func ray(space, a: Vector3, b: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(a,b,1)
	query.hit_from_inside = true
	return space.intersect_ray(query)

func setup(space, point: Vector3, n: Vector3, size: float, seconds: float, rng: RandomNumberGenerator):
	center = point
	normal = n
	life = seconds
	radius = size
	tangent = (Vector3.RIGHT if absf(n.x)<0.85 else Vector3.BACK).slide(n).normalized()
	phase = rng.randf()*TAU
	var count := ceili(9*size*size)
	# Place fire only on reachable faces. A wall can catch the bottle,
	# but fuel cannot wrap around the wall or bridge empty space.
	for i in count:
		var angle := phase+i*2.4
		var r := sqrt(float(i)/count)*edge(angle)
		var target := point+tangent.rotated(n,angle)*r
		var hit := ray(space,target+n*0.56,target-n*0.56)
		if not hit or hit.normal.dot(n)<0.72:
			continue
		var p: Vector3 = hit.position+hit.normal*0.05
		if i>0 and ray(space,point+n*0.12,p+hit.normal*0.06):
			continue
		samples.append({"p":p,"n":hit.normal,"seed":rng.randf()*TAU})

func edge(angle: float) -> float:
	return radius*(1.0+0.074*sin(5*angle+phase)+0.055*sin(9*angle-phase))

func touches(part, space) -> bool:
	var mid: Vector3 = (part.a+part.b)*0.5
	if center.distance_squared_to(mid)>pow(radius*1.14+part.extent,2)+3.3:
		return false
	# Query the continuous footprint independently of the number of
	# rendered tongues. Test a long capsule's ends as well as its centre.
	if exposed(mid,part.radius,space):
		return true
	return part.a!=part.b and (exposed(part.a,part.radius,space) or exposed(part.b,part.radius,space))

func exposed(p: Vector3, reach: float, space) -> bool:
	var delta := p-center
	var planar := delta.slide(normal)
	if absf(delta.dot(normal))>1.45+reach or planar.length_squared()>pow(radius*1.14+reach,2):
		return false
	if planar.length()>edge(tangent.signed_angle_to(planar,normal))+reach:
		return false
	# The fuel must be supported locally, with a clear path along the
	# contacted face. A thin wall or a ledge blocks a remote ignition.
	var hit := ray(space,p+normal*0.09,p-normal*(0.93+reach))
	if not hit or hit.normal.dot(normal)<0.72 or absf((hit.position-center).dot(normal))>0.56:
		return false
	return not ray(space,center+normal*0.12,hit.position+normal*0.12)
