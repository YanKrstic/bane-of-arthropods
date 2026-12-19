extends RefCounted

# Species adapters supply the meshes, connection graph and structural
# failure callbacks. Combustion never indexes an enemy's legs or cells.
static func limb(fire, mount, leg, parent, fail := Callable()):
	var durability: float = fire.limb_strength if fail.is_valid() else INF
	var upper = fire.register(leg.upper,mount,leg.upper.mesh.bottom_radius,durability,fail)
	var lower = fire.register(leg.lower,mount,leg.lower.mesh.bottom_radius,durability,fail)
	var knee = fire.register(leg.joint,mount,leg.joint.mesh.radius,durability,fail)
	parent.connect_heat(upper)
	upper.connect_heat(knee)
	knee.connect_heat(lower)

static func spider(fire, s):
	var front = fire.register(s.thorax,s.thorax,0.51*s.size_factor)
	var back = fire.register(s.abdomen,s.abdomen,0.54*s.size_factor)
	var bridge = fire.register(s.waist,s.waist,s.waist_radius*s.size_factor,fire.waist_strength,s.burn_waist)
	front.connect_heat(bridge)
	back.connect_heat(bridge)
	for leg in s.legs:
		limb(fire,leg,leg,front,s.burn_leg.bind(leg))

static func cell(fire, c, previous):
	var shell = fire.register(c.shell,c,c.radius,fire.cell_strength,c.burn_through)
	for leg in c.legs:
		limb(fire,c,leg,shell)
	if previous:
		var bridge = fire.register(c.joint,c,c.radius*0.62,fire.cell_strength,c.burn_through)
		shell.connect_heat(bridge)
		bridge.connect_heat(fire.parts[previous.shell.get_instance_id()])
