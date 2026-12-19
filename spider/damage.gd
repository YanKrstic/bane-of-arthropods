extends RefCounted

const Debris = preload("res://spider/debris.gd")

# Non-negative IDs always address legs. The waist sits in the sword plane
# between the shells, slightly above the centre of the thorax.
const FRONT = -1
const REAR = -2
const WAIST = -3
const BRIDGE_START := 0.375
const BRIDGE_END := 1.105
const ABDOMEN = Vector3(0,0,1.485)

static func capsule(id: int, a: Vector3, b: Vector3, radius: float, mass: float) -> Dictionary:
	return {"mass":mass,"id":id,"a":a,"b":b,"radius":radius}

static func update_segment(parts: Dictionary, key: int, segment: Dictionary, dt: float):
	if dt > 0 and parts.has(key):
		segment.va = (segment.a - parts[key].a) / dt
		segment.vb = (segment.b - parts[key].b) / dt
	parts[key] = segment

static func sync(spider, dt := 0.0):
	var parts: Dictionary = spider.parts
	var k: float = spider.size_factor
	var mass: float = spider.effective_mass
	var frame: Transform3D = spider.global_transform
	var r: float = spider.waist_radius*k
	parts[WAIST] = capsule(WAIST, frame*Vector3(0,spider.bridge_height,BRIDGE_START*k+r),
		frame*Vector3(0,spider.bridge_height,BRIDGE_END*k-r),r,mass)
	parts[WAIST].region = "Waist"
	parts[FRONT] = capsule(FRONT, spider.thorax.global_position, spider.thorax.global_position, 0.51*k,mass)
	parts[FRONT].region = "Front"
	parts[REAR] = capsule(REAR, spider.abdomen.global_position, spider.abdomen.global_position, 0.54*k,mass)
	parts[REAR].region = "Abdomen"
	# Share the shell recoil latch. Waist contact is always independent.
	parts[REAR].contact_id = FRONT
	for leg in spider.legs:
		update_segment(parts, leg.index*2, capsule(leg.index,leg.hip,leg.knee,0.127*k,mass), dt)
		update_segment(parts, leg.index*2+1, capsule(leg.index,leg.knee,leg.foot,0.108*k,mass), dt)

static func detach(spider, leg, velocity: Vector3, contact: Vector3):
	spider.parts.erase(leg.index*2)
	spider.parts.erase(leg.index*2+1)
	spider.legs.erase(leg)
	var center: Vector3 = (leg.hip+2*leg.knee+leg.foot)*0.25
	var body := Debris.create(spider,center,0.52*leg.factor*leg.factor)
	Debris.launch(body,spider.motion,velocity,contact,0.78*leg.factor)
	Debris.mount_leg(body, leg)
