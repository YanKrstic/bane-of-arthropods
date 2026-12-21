extends RefCounted

const Surface = preload("res://centipede/surface.gd")
var state := "Pursue"
var timer := 0.0
var cooldown := 0.0
var side := 1
var direction := Vector3.FORWARD
var landed := false
var opening := 0.0

func begin(mode: String, seconds: float):
	state = mode
	timer = seconds

func choose(config, injured := false):
	if state in ["Windup","Lunge","Recover","Bite wind-up","Bite","Bite recovery"]:
		return
	side = 1 if randf()>0.5 else -1
	if injured and randf()<config.retreat_chance:
		begin("Withdraw",randf_range(1.1,1.65))
	elif randf()<config.circle_chance:
		begin("Orbit",randf_range(1.5,2.6))
	else:
		begin("Pursue",0)

func close_target(c, space, aim: Vector3, distance: float, height: float) -> bool:
	var head = c.cells[0]
	if c.reaction.avoiding or head.sample.mode!="Floor" or absf(height)>0.5:
		return false
	if distance<0.25 or distance>c.config.bite_range or head.sample.f.dot(aim)<0.46:
		return false
	var chest: Vector3 = c.player.position+Vector3.UP*0.9
	return not Surface.ray(space,head.position,chest) and not c.occupancy.blocked(c,head.position,chest,0,false)

func tick(c, space, dt: float):
	var cfg = c.config
	var head = c.cells[0]
	var delta: Vector3 = c.player.position-head.sample.p
	var toward := delta.slide(Vector3.UP)
	var distance := toward.length()
	var aim := toward.normalized()
	if c.reaction.panic:
		if state!="Panic":
			c.occupancy.release(c)
			begin("Panic",0)
		var speed: float = c.pace*c.fire.panic_speed
		if head.growth<1:
			head.grow(dt)
			speed *= 0.36
		c.advance(space,c.reaction.heading,speed*dt,dt)
		pose(c,space,dt,0)
		return
	if state=="Panic":
		begin("Pursue",0)
		cooldown = maxf(cooldown,0.26)
	if head.growth<1:
		# Keep the chosen maneuver queued. Travel slowly on the same
		# surface path while the new head is unable to wind up or bite.
		head.grow(dt)
		var steer := -toward if state=="Withdraw" else toward
		if c.reaction.avoiding:
			steer = c.reaction.heading
		c.advance(space,steer,c.pace*0.36*dt,dt)
		pose(c,space,dt,0)
		return
	var active_dt := minf(dt,timer)
	timer = maxf(0,timer-dt)
	cooldown = maxf(0,cooldown-dt)
	c.motion = Vector3.ZERO
	# A clear frontal bite takes priority over orbit, withdrawal and an
	# uncommitted lunge. Never cancel flight or bypass either recovery.
	if (state=="Pursue" or (cooldown<=0 and state in ["Orbit","Withdraw","Windup"])) and close_target(c,space,aim,distance,delta.y+cfg.clearance):
		direction = aim
		if cooldown<=0:
			landed = false
			begin("Bite wind-up",cfg.bite_windup)
		else:
			begin("Pursue",0)
			pose(c,space,dt,0,true)
			return
	# A planted snap shares the lunge's lock, support and swept tip tests.
	if state=="Bite wind-up":
		# Only the neck tracks before the snap. Freeze aim on closure.
		if head.sample.f.dot(aim)>0.46:
			direction = aim
		pose(c,space,dt,1)
		if timer<=0:
			begin("Bite",0.09)
		return
	if state=="Bite":
		var before := tips(head)
		pose(c,space,dt,0)
		if not landed and direction.dot(aim)>0.72 and distance<=cfg.bite_range:
			test_claws(c,space,before,tips(head),cfg.bite_damage)
		if timer<=0:
			begin("Bite recovery",cfg.bite_recovery)
			cooldown = cfg.bite_cooldown
		return
	if state=="Bite recovery":
		pose(c,space,dt,0)
		if timer<=0:
			begin("Pursue",0)
		return
	if state=="Lunge":
		var before := tips(head)
		c.advance(space,direction,cfg.attack_speed*active_dt,dt,true)
		pose(c,space,dt,0)
		if not landed and not c.blocked:
			test_claws(c,space,before,tips(head),cfg.damage)
		if timer<=0 or c.blocked:
			c.occupancy.release(c)
			begin("Recover",cfg.recovery)
			cooldown = cfg.cooldown
		return
	if state=="Windup":
		# Track within the neck's reach until commitment. Trail positions
		# remain fixed while the first cells rear and the mandibles open.
		var yaw: float = head.sample.f.signed_angle_to(aim,Vector3.UP)
		direction = head.sample.f.rotated(Vector3.UP,clampf(yaw,-0.72,0.72)).slide(Vector3.UP).normalized()
		pose(c,space,dt,1)
		if timer<=0:
			landed = false
			var reach := clampf(distance-0.46,0.55,cfg.attack_reach)
			var start: Vector3 = head.sample.p
			# Commit to the clear prefix when another body cuts the lane.
			while reach>0.32 and c.occupancy.blocked(c,start,start+direction*reach,cfg.radius):
				reach -= 0.16
			if reach<=0.32:
				side *= -1
				begin("Orbit",1.1)
			else:
				c.occupancy.reserve(c,start+direction*reach)
				begin("Lunge",reach/cfg.attack_speed)
		return
	if state=="Recover":
		pose(c,space,dt,0)
		if timer<=0:
			# Keep pressure after a hit unless a pursuer behind the tail
			# needs room to enter the melee. Reserve no lane during recovery.
			var tail: Vector3 = c.cells.back().position
			var behind: Vector3 = tail-c.cells.back().sample.f*2.1
			if landed and close_target(c,space,aim,distance,delta.y+cfg.clearance) \
					and not c.occupancy.blocked(c,tail,behind,cfg.radius,false):
				begin("Pursue",0)
				return
			side *= -1
			begin("Orbit" if not landed or randf()<cfg.circle_chance else "Withdraw",randf_range(0.78,1.3))
		return
	if state=="Withdraw" and timer<=0:
		begin("Orbit",1.35)
	if state=="Orbit" and timer<=0:
		begin("Pursue",0)
	if not c.reaction.avoiding and state=="Pursue" and cooldown<=0 and distance<=cfg.attack_reach and distance>cfg.bite_range \
			and absf(delta.y+cfg.clearance)<0.5 and head.sample.mode=="Floor" \
			and head.sample.f.dot(aim)>0.76 and not Surface.ray(space,head.position,c.player.position+Vector3.UP*0.9):
		begin("Windup",cfg.windup)
		direction = aim
		pose(c,space,dt,0.1)
		return
	var goal: Vector3 = c.player.get_parent().level.pursuit(head.position,c.player.position)
	var desired: Vector3 = (goal-head.position).slide(Vector3.UP)
	if state=="Orbit":
		desired = aim.cross(Vector3.UP)*side+aim*clampf((distance-3.3)*0.82,-1.5,1.5)
	elif state=="Withdraw":
		desired = -aim+aim.cross(Vector3.UP)*side*0.6
	elif distance<1.6 and (distance<=0.36 or head.sample.f.dot(aim)<0.5):
		# Make room for another approach instead of orbiting at minimum radius.
		begin("Withdraw",0.44)
	if c.get_tree().has_group("arena_boundary") and maxf(absf(head.position.x),absf(head.position.z))>13.2:
		desired = -head.position
	if c.reaction.avoiding and state!="Withdraw":
		desired = c.reaction.heading
	c.advance(space,desired,c.pace*dt*(1.08 if state=="Orbit" else 1.0),dt)
	pose(c,space,dt,0)

func pose(c,space,dt: float,target: float,watch := false):
	var bite := state in ["Bite wind-up","Bite"]
	var windup: float = c.config.bite_windup if bite else c.config.windup
	var closing_rate := 12.0 if bite else 9.0
	opening = move_toward(opening,target,dt*(closing_rate if target==0 else 1.2/windup))
	for i in c.cells.size():
		var cell = c.cells[i]
		var height := opening*maxf(0,0.44-i*0.17)*(0.29 if bite else 1.0)
		cell.lift = move_toward(cell.lift,height,dt*3.8)
	var head = c.cells[0]
	head.aim = direction if watch or bite or state in ["Windup","Bite recovery"] else Vector3.ZERO
	c.animate(space,dt)
	head.pose_claws(opening,bite)

func tips(head) -> Array:
	var result := []
	if head.growth<1:
		return result
	for pair in head.claws:
		result.append(pair[1].to_global(Vector3.UP*0.5))
	return result

func test_claws(c, space, before: Array, after: Array, damage: int):
	var p: Vector3 = c.player.position
	for i in 2:
		var near := Geometry3D.get_closest_points_between_segments(before[i],after[i],p+c.player.AXIS_BOTTOM,p+c.player.AXIS_TOP)
		if near[0].distance_to(near[1])>(c.player.BODY_RADIUS+0.07)*c.player.CONTACT_SCALE:
			continue
		if c.occupancy.blocked(c,c.cells[0].position,near[1],0,false):
			continue
		if Surface.ray(space,c.cells[0].position,near[0]) or Surface.ray(space,near[0],near[1]):
			continue
		landed = true
		var point: Vector3 = near[1]+(near[0]-near[1]).normalized()*c.player.BODY_RADIUS
		c.player.bite(damage,point,after[i]-before[i])
		return
