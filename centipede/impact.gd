extends RefCounted

# Apply the impulse once, while adjacency still describes the struck chain.
# Carry each cell's spring state with it if the impact also splits the chain.
static func push(cells: Array, index: int, impulse: Vector3, contact: Vector3):
	var struck = cells[index]
	var arm: Vector3 = (contact-struck.position).limit_length(struck.radius)
	for i in range(maxi(0,index-2),mini(cells.size(),index+3)):
		var cell = cells[i]
		var link: Vector3 = (cell.position-struck.position).normalized()
		var weight: float = pow(0.42,absi(i-index))*(1+0.28*arm.dot(link)/struck.radius)
		var kick: Vector3 = impulse.limit_length(10)*weight/cell.mass
		cell.recoil = (cell.recoil+kick*0.002).limit_length(0.23)
		cell.kick = (cell.kick+kick*0.72).limit_length(8)
		cell.spin = (cell.spin+arm.cross(kick)*3.8).limit_length(12)
		for leg in cell.legs:
			var leverage: float = 1+leg.side*arm.dot(cell.basis.x)/cell.radius*0.48
			leg.release_foot(kick,leverage)

static func integrate(cell, dt: float, config):
	var stiffness: float = config.spring_stiffness/cell.mass
	var damping: float = config.spring_damping/sqrt(cell.mass)
	var steps := maxi(1,ceili(dt*120))
	var h := dt/steps
	for i in steps:
		cell.kick -= (cell.recoil*stiffness+cell.kick*damping)*h
		cell.spin -= (cell.tilt*stiffness+cell.spin*damping)*h
		cell.recoil = (cell.recoil+cell.kick*h).limit_length(0.23)
		cell.tilt = (cell.tilt+cell.spin*h).limit_length(0.32)
	if cell.kick.length_squared()+cell.spin.length_squared()<0.000001 \
			and cell.recoil.length_squared()+cell.tilt.length_squared()<0.00000001:
		cell.recoil = Vector3.ZERO
		cell.kick = Vector3.ZERO
		cell.tilt = Vector3.ZERO
		cell.spin = Vector3.ZERO

static func solve(cells: Array, dt: float, config):
	var active := false
	for cell in cells:
		if cell.recoil!=Vector3.ZERO or cell.tilt!=Vector3.ZERO or cell.kick!=Vector3.ZERO or cell.spin!=Vector3.ZERO:
			integrate(cell,dt,config)
			active = true
	if not active:
		return
	# Preserve the route and existing attack lift. Correct only the additional
	# length error caused by recoil, without injecting correction velocity.
	for iteration in 3:
		for i in range(1,cells.size()):
			var a = cells[i-1]
			var b = cells[i]
			var rest: Vector3 = b.sample.p+b.sample.n*b.lift-a.sample.p-a.sample.n*a.lift
			var chord: Vector3 = rest+b.recoil-a.recoil
			var error := chord.length()-rest.length()
			var correction := chord.normalized()*(error-clampf(error,-0.015,0.015))
			a.recoil += correction*0.5
			b.recoil -= correction*0.5
