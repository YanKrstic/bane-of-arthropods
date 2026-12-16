extends RefCounted

# The support anchor tracks the surface under the thorax. At an outside
# edge it stays on the rim while the body travels a quarter circle.
var wall := Vector3.ZERO
var turning := false
var angle := 0.0
var climbing := false
var sidestep := Vector3.ZERO
var avoid_time := 0.0
var blocking: Object
const Y = Vector3.UP

func advance(s, dt: float, speed: float):
	var can_climb: bool = s.legs.size()>=s.climb_minimum and absf(s.imbalance)<0.76
	var rate: float = speed*s.climb_factor
	if turning:
		round_edge(s,dt,rate)
	elif wall != Vector3.ZERO:
		if not can_climb:
			climbing = false
		on_wall(s,dt,rate)
	else:
		on_floor(s,dt,speed,can_climb)
	s.align_body(dt)

func avoid(s, normal: Vector3):
	var tangent := normal.cross(Y)
	if tangent.dot(s.motion)<-0.1:
		tangent = -tangent
	sidestep = (tangent+normal*0.16).normalized()
	avoid_time = 1.1
	s.state = "Detour"

func on_floor(s, dt: float, speed: float, can_climb: bool):
	s.state = "Pursuit"
	if is_instance_valid(blocking):
		var obstacle: Dictionary = s.ray(s.position,s.position+s.motion.normalized()*2.4)
		if obstacle and obstacle.collider == blocking:
			avoid_time = maxf(0.45,avoid_time)
		else:
			blocking = null
	if avoid_time>0:
		s.state = "Detour"
		avoid_time -= dt
		s.motion = sidestep*speed
	if s.motion.length_squared()<0.001:
		return
	var direction: Vector3 = s.motion.normalized()
	var origin: Vector3 = s.anchor+Y*0.56
	var ahead: Dictionary = s.ray(origin,origin+direction*s.clearance)
	if ahead and absf(ahead.normal.y)<0.1:
		if not can_climb or maxf(absf(ahead.position.x),absf(ahead.position.z))>15.6:
			blocking = ahead.collider
			avoid(s,ahead.normal)
			return
		wall = ahead.normal
		climbing = true
		s.anchor = ahead.position+Y*(s.clearance-0.56)
		s.up = wall
		s.motion = Y*speed
		return
	var next: Vector3 = s.anchor+s.motion*dt
	var ground: Dictionary = s.ray(next+Y*0.51,next-Y*0.65)
	if ground and ground.normal.y>0.5:
		s.anchor = ground.position
		s.up = ground.normal
		return
	# Probe back into a drop to find the vertical face and reject voids.
	var edge: Dictionary = s.ray(next+direction*0.15-Y*0.28,next-direction*0.25-Y*0.28)
	if edge and absf(edge.normal.y)<0.1 and can_climb:
		wall = edge.normal
		s.anchor = edge.position+Y*0.28
		climbing = false
		turning = true
		angle = 0
	else:
		avoid(s,-direction)

func on_wall(s, dt: float, rate: float):
	s.state = "Ascent" if climbing else "Descent"
	s.motion = Y*rate*(1 if climbing else -1)
	var next: Vector3 = s.anchor+s.motion*dt
	var outer: Vector3 = next+wall*s.clearance
	if not climbing:
		var floor_hit: Dictionary = s.ray(outer+Y*0.1,outer-Y*s.clearance)
		if floor_hit and floor_hit.normal.y>0.5:
			s.anchor = floor_hit.position
			s.up = floor_hit.normal
			s.motion = wall*rate
			wall = Vector3.ZERO
			return
	var face: Dictionary = s.ray(outer,next-wall*0.15)
	if face:
		s.anchor = face.position
		return
	var lip: Dictionary = s.ray(next-wall*0.04+Y*0.15,next-wall*0.04-Y*0.25)
	if climbing and lip:
		s.anchor = lip.position+wall*0.04
		angle = 0
		turning = true
	else:
		climbing = false
		s.anchor = next

func round_edge(s,dt: float,rate: float):
	angle = minf(PI/2,angle+dt*rate/s.clearance)
	s.state = "Rim"
	var start := wall if climbing else Y
	var end := Y if climbing else wall
	s.up = start*cos(angle)+end*sin(angle)
	s.motion = (end*cos(angle)-start*sin(angle))*rate
	if angle>=PI/2:
		turning = false
		if climbing:
			s.anchor -= wall*0.025
			wall = Vector3.ZERO
