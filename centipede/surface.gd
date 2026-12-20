extends RefCounted

const Trail = preload("res://centipede/trail.gd")
const UP := Vector3.UP
const BEND := 0.54

static func ray(space, a: Vector3, b: Vector3) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

static func floor_frame(p: Vector3, normal: Vector3, dir: Vector3) -> Dictionary:
	return {"p":p,"n":normal,"f":dir.slide(normal).normalized(),"mode":"Floor"}

# Each sample carries the traversal state too. A cut inside a turn can
# resume that turn from the new head's own position.
static func step(space, old: Dictionary, dir: Vector3, ds: float, h: float) -> Dictionary:
	var p: Vector3 = old.p
	if old.mode in ["Landing","Climb"]:
		return bend(old,ds)
	if old.mode=="Rim":
		return rim(old,ds,h)
	if old.mode=="Up":
		var wall: Vector3 = old.wall
		var next := p+UP*ds
		if ray(space,next,next-wall*(h+0.15)):
			return {"p":next,"n":wall,"f":UP,"mode":"Up","wall":wall}
		var inside := next-wall*(h+0.08)
		var top := ray(space,inside+UP*0.12,inside-UP*0.65)
		if not top:
			return old
		var lip: Vector3 = top.position+wall*0.08
		return rim({"lip":lip,"wall":wall,"angle":0.0,"down":false},maxf(0,next.y-lip.y),h)
	if old.mode=="Down":
		var next := p-UP*ds
		var floor_hit := ray(space,p,next-UP*(h+BEND))
		if floor_hit:
			var radius := clampf(p.y-floor_hit.position.y-h,0.08,BEND)
			var center: Vector3 = floor_hit.position+UP*(h+radius)+old.wall*radius
			return bend({"mode":"Landing","center":center,"wall":old.wall,"angle":0.0,"radius":radius},center.y-next.y)
		return {"p":next,"n":old.wall,"f":-UP,"mode":"Down","wall":old.wall}

	var next := p+dir*ds
	var base := p-UP*h
	var look := base+UP*(h+BEND)
	var face := ray(space,look,look+dir*(h+BEND+ds))
	# Keep the centre a full clearance from a face even at glancing angles.
	for axis in [Vector3.RIGHT,Vector3.BACK]:
		var approach: float = dir.dot(axis)
		if absf(approach)<0.06:
			continue
		var side := ray(space,look,look+axis*signf(approach)*(h+BEND+ds*absf(approach)))
		if side and side.normal.y<0.25:
			face = side
			break
	if face and face.collider.is_in_group("cave_boundary"):
		return old
	if face and face.normal.y<0.25 and not face.collider.is_in_group("arena_boundary"):
		var wall: Vector3 = face.normal.slide(UP).normalized()
		var gap: float = (p-face.position).dot(wall)-h
		var approach := -dir.dot(wall)
		# Preserve the incoming tangent at an oblique ascent. Aim the
		# rounded turn at a point that still has a supporting wall.
		if approach>0.1 and gap<=BEND*approach+ds:
			var radius := maxf(0.08,gap/approach)
			var center := p+UP*radius
			var end := center+dir*radius
			if ray(space,end,end-wall*(h+0.14)):
				return bend({"mode":"Climb","center":center,"wall":wall,"entry":dir,"angle":0.0,"radius":radius},ds)
	var below := next-UP*h
	var support := ray(space,below+UP*0.55,below-UP*0.57)
	if not support or support.normal.y<0.56:
		# Convex tiles can have a narrow crack at their shared edge.
		for axis in [Vector3.RIGHT,Vector3.BACK]:
			var near: Vector3 = below+axis*0.035
			support = ray(space,near+UP*0.55,near-UP*0.57)
			if support and support.normal.y>0.56:
				break
	if support and support.normal.y>0.56:
		next.y = move_toward(p.y,support.position.y+h,ds*0.95)
		# Near-parallel triangle normals have no stable rotation axis.
		var n: Vector3 = Trail.blend(old.n,support.normal,minf(1,ds*6)).normalized()
		return floor_frame(next,n,dir)
	var edge := ray(space,below-UP*0.28,base-UP*0.28-dir*0.14)
	if not edge:
		return old
	return rim({"lip":edge.position+UP*0.28,"wall":edge.normal,"angle":0.0,"down":true},ds,h)

static func rim(state: Dictionary, ds: float, h: float) -> Dictionary:
	var a := minf(PI/2,state.angle+ds/h)
	var wall: Vector3 = state.wall
	var n := UP*cos(a)+wall*sin(a) if state.down else wall*cos(a)+UP*sin(a)
	var f := wall*cos(a)-UP*sin(a) if state.down else UP*cos(a)-wall*sin(a)
	var p: Vector3 = state.lip+n*h
	if a>=PI/2:
		if state.down:
			return {"p":p,"n":wall,"f":-UP,"mode":"Down","wall":wall}
		return floor_frame(p,UP,-wall)
	return {"p":p,"n":n,"f":f,"mode":"Rim","wall":wall,"lip":state.lip,"angle":a,"down":state.down}

# Round inside corners too. A sharp angle makes later cells surge
# when their spacing sphere leaves the vertical portion of the trail.
static func bend(state: Dictionary, ds: float) -> Dictionary:
	var a := minf(PI/2,state.angle+ds/state.radius)
	var wall: Vector3 = state.wall
	var down: bool = state.mode=="Landing"
	var n := wall*cos(a)+UP*sin(a) if down else UP*cos(a)+wall*sin(a)
	var f := wall*sin(a)-UP*cos(a) if down else UP*sin(a)-wall*cos(a)
	var p: Vector3 = state.center-state.radius*n
	if not down:
		f = UP*sin(a)+state.entry*cos(a)
		p = state.center+(state.entry*sin(a)-UP*cos(a))*state.radius
	if a>=PI/2:
		if down:
			return floor_frame(p,UP,wall)
		return {"p":p,"n":wall,"f":UP,"mode":"Up","wall":wall}
	var next := state.duplicate()
	next.merge({"p":p,"n":n,"f":f,"angle":a},true)
	return next
