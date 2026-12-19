extends RefCounted

const Damage = preload("res://spider/damage.gd")
const SHELLS = {Damage.FRONT:Color("62ceff"), Damage.REAR:Color("be95ff"), Damage.WAIST:Color("ff8d39")}
const AQUA = Color("4afff4")
const PINK = Color("ff6fce")
const GOLD = Color("ffcd45")
const GREEN = Color("82ff61")
var camera: Camera3D
var hud: Control

func screen(v: Vector3) -> Vector2:
	return camera.unproject_position(v)

func line(a: Vector3,b: Vector3,color: Color,width := 1.0):
	hud.draw_line(screen(a),screen(b),color,width,true)

func draw_weapon(sword):
	var center: Vector3 = Vector3.UP * sword.attack_height
	var limit := deg_to_rad(sword.half_angle_degrees)
	var region := Color(0.48, 0.85, 1.0, 0.65)
	for radius in [sword.inner_radius, sword.outer_radius]:
		var arc := PackedVector2Array()
		for i in 49:
			var angle := lerpf(-limit, limit, i / 48.0)
			arc.append(screen(sword.to_global(center + sword.direction(angle) * radius)))
		hud.draw_polyline(arc, region, 1.5, true)
	for angle in [-limit, limit]:
		var radial: Vector3 = sword.direction(angle)
		line(sword.to_global(center + radial * sword.inner_radius),
			sword.to_global(center + radial * sword.outer_radius), region, 1.5)
	var cursor := screen(sword.cursor_world)
	hud.draw_circle(cursor, 8, Color.WHITE, false, 2, true)
	var elevation: float = 0.0 if sword.get_parent().in_combat else deg_to_rad(sword.guard_degrees)
	var wrist: Vector3 = sword.wrist_at(sword.goal, elevation)
	var tip: Vector3 = wrist + sword.blade_axis(sword.goal.x, elevation) * (sword.GUARD_OFFSET + sword.blade_length)
	line(sword.to_global(wrist), sword.to_global(tip), AQUA, 3)
	hud.draw_circle(screen(sword.to_global(wrist)), 4, AQUA)
	if sword.previous:
		line(sword.previous[0], sword.previous[1], GOLD, 3)

func draw(canvas, enemies: Array):
	hud = canvas
	camera = hud.get_viewport().get_camera_3d()
	var sword = canvas.player.get_node("Sword")
	var sweep = sword.sweep
	draw_weapon(sword)
	for trace in sweep.traces:
		line(trace[0],trace[1],GOLD,2)
	if sweep.flash>0:
		hud.draw_circle(screen(sweep.contact_point),6,Color.RED)
		line(sweep.contact_point, sweep.contact_point+sweep.contact_normal*0.55, Color.WHITE,3)
	var player = canvas.player
	var turning := "Still"
	if player.overflow != 0:
		turning = "Right" if player.overflow > 0 else "Left"
	var rows := "%s    %.1f m/s    %d FPS" % [sword.stance, player.get_real_velocity().length(), Engine.get_frames_per_second()]
	rows += "\nBody %.1f°    Ref %.1f°    Overflow %s" % [player.rotation_degrees.y,rad_to_deg(player.reference_yaw),turning]
	rows += "\nPitch %.1f°    Tip vertical %+.1f m/s" % [rad_to_deg(sword.pitch), sword.vertical_speed]
	rows += "\nTarget    %5.1f°    %.2f m" % [rad_to_deg(sword.goal.x), sword.goal.y]
	rows += "\nActual    %5.1f°    %.2f m" % [rad_to_deg(sword.pose.x), sword.pose.y]
	rows += "\nBlade %.1f    Cut %.1f    Pierce %.1f m/s" % [sweep.speed, sweep.cut_speed, sweep.pierce_speed]
	rows += "\n%s   %s   %s   %.1f m/s" % [sweep.last_type, sweep.last_region, sweep.last_result, sweep.last_strength]
	rows += "\nArm %.1f%%    Resistance %.0f%%" % [sword.arm_extension*100, sword.drag_loss*100]
	rows += "\nExit %.1f m/s    Last loss %.0f%%    Severed %d" % [sweep.exit_speed,100*sweep.last_loss,sword.swing_cuts]
	var tree := hud.get_tree()
	rows += "\nCorpse pieces %d    Debris total %d" % [tree.get_node_count_in_group("corpses"),tree.get_node_count_in_group("debris")]
	var fire = hud.get_node("../Fire")
	rows += "\nFire zones %d    Burning %d    Heat %.0f%%   %.2f ms" % [fire.patches.size(),fire.burning.size(),
		100*fire.player_part.heat/fire.player_part.threshold,fire.step_usec/1000.0]
	for part in fire.burning:
		if is_instance_valid(part.mesh):
			hud.draw_arc(screen(part.mesh.global_position),9,-PI/2,-PI/2+TAU*part.remaining/part.duration,18,Color.ORANGE_RED,2)
	for zone in fire.patches:
		hud.label(screen(zone.center),"%.1fs" % zone.life,13,GOLD)
	var pool = hud.get_node("../Centipedes")
	rows += "\nCells %d / %d    Break %.1f m/s" % [tree.get_node_count_in_group("cells"),pool.cell_budget,pool.break_speed]
	rows += "\nLegs      Size / pace     m/s    State      Leg / waist"
	var px := screen(camera.global_position-camera.basis.z*10).distance_to(screen(camera.global_position-camera.basis.z*10+camera.basis.x))
	for chain in tree.get_nodes_in_group("centipedes"):
		draw_chain(chain,px)
	var panel := Vector2(canvas.size.x-380,20)
	if enemies:
		hud.draw_rect(Rect2(panel,Vector2(358,38+enemies.size()*42)),Color("101928de"))
		canvas.label(panel+Vector2(12,22),"Mass    Temperament    /    Behavior    /    Attack",14,AQUA)
	for index in enemies.size():
		var s = enemies[index]
		var at := panel+Vector2(12,44+index*42)
		var color := GOLD if s.behavior.state=="Stagger" else AQUA if s.behavior.state=="Retreat" else Color.WHITE
		canvas.label(at,"%d   %.2f×   %s   /   %s %.2f   /   %s" % [
			index+1,s.effective_mass,s.profile,"Panic" if s.reaction.panic else "Avoid" if s.reaction.avoiding else s.behavior.state,s.behavior.timer,s.attack.state],13,color)
		var mode := "Leap" if s.attack.wide_support(s) else "Lunge"
		if s.legs.size()<s.pounce_minimum:
			mode = "Ground"
		canvas.label(at+Vector2(16,17),"%s   Pace %.0f%%   Retreat %.0f%%   Orbit %.0f°" % [
			mode,100*s.mobility(),100*s.retreat_chance,rad_to_deg(s.behavior.arc)],12,Color("b8c8dc"))
		if s.attack.state=="Pounce":
			line(s.position,s.attack.destination,AQUA,2)
			hud.draw_circle(screen(s.attack.destination),7,AQUA,false,2,true)
		canvas.label(screen(s.position)+Vector2(-8,-40),"#%d" % (index+1),16,color)
		var mask := ""
		for i in 8:
			mask += str(i+1) if s.parts.has(i*2) else "-"
		var phase: String = s.state if s.attack.state == "Pursuit" else s.attack.state
		rows += "\n%s  %d   %.2f/%.2f   %.1f   %s   %.1f/%.1f" % [mask,s.legs.size(),s.size_factor,s.speed_factor,s.motion.length(),phase,s.sever_speed,s.body_sever_speed]
		line(s.position,s.position+s.motion.limit_length(2.0),GOLD,3)
		line(s.anchor,s.anchor+s.up,AQUA,3)
		for part in s.parts.values():
			var tint: Color = SHELLS.get(part.id, PINK)
			var a := screen(part.a)
			var b := screen(part.b)
			var r: float = part.radius*px
			var n := (b-a).normalized().orthogonal()*r
			for pt in [a,b]:
				hud.draw_circle(pt,r,tint,false,1,true)
			hud.draw_line(a+n,b+n,tint)
			hud.draw_line(a-n,b-n,tint)
		for leg in s.legs:
			if leg.recovery < 1:
				line(leg.hip, leg.resting_knee, AQUA, 2)
				line(leg.resting_knee, leg.target_foot, AQUA, 2)
				line(leg.hip, leg.knee, Color.ORANGE, 2)
				line(leg.knee, leg.foot, Color.ORANGE, 2)
				line(leg.resting_knee, leg.knee, Color.ORANGE, 5)
				hud.draw_circle(screen(leg.impact_point), 4, Color.RED)
				var pt := screen(leg.knee)
				hud.draw_arc(pt, 12, -PI/2, TAU*leg.recovery-PI/2, 24, Color.ORANGE, 3, true)
				canvas.label(pt + Vector2(12,-8), "%.0f mm" % (1000 * leg.deflection.length()), 13, Color.WHITE)
			line(s.position,leg.probe,Color(1,1,1,0.4))
			line(leg.probe,leg.probe_end,Color(1,1,1,0.55))
			line(leg.desired,leg.desired+leg.normal*0.37,AQUA,2)
			hud.draw_circle(screen(leg.desired),6,GOLD,false,2)
			hud.draw_circle(screen(leg.foot),4,GREEN if leg.planted else GOLD)
			hud.draw_circle(screen(leg.knee),3,PINK)
	hud.draw_rect(Rect2(22,98,410,332+enemies.size()*20),Color("101928de"))
	canvas.label(Vector2(35,120),"Targets / sweep     Feet     Normals     Hitboxes",14)
	for i in 4:
		hud.draw_line(Vector2([35,160,205,280][i],126),Vector2([147,193,267,345][i],126),[GOLD,GREEN,AQUA,PINK][i],2)
	var y := 150
	for row in rows.split("\n"):
		var color := AQUA if row.begins_with("Target") else GOLD if row.begins_with("Actual") else Color.WHITE
		canvas.label(Vector2(35,y),row,14,color)
		y += 20
	canvas.label(Vector2(35,y), "Front", 14, SHELLS[Damage.FRONT])
	canvas.label(Vector2(104,y), "Abdomen", 14, SHELLS[Damage.REAR])
	canvas.label(Vector2(201,y), "Waist", 14, SHELLS[Damage.WAIST])
	canvas.label(Vector2(270,y), "Recovery", 14, Color.ORANGE)

func draw_chain(chain,px: float):
	var head = chain.cells[0]
	var point := screen(head.position)
	var action: String = chain.brain.state if head.growth>=1 else "Grow %d%%" % (head.growth*100)
	if chain.reaction.avoiding:
		action = "Avoid"
	var info := "%d cells   %s   %s   %.1f m/s" % [chain.cells.size(),action,
		head.sample.mode,chain.motion.length()]
	hud.draw_rect(Rect2(point+Vector2(-113,-58),Vector2(226,22)),Color("101928de"))
	hud.label(point+Vector2(-106,-42),info,13,AQUA)
	for cell in chain.cells:
		var part: Dictionary = cell.parts[cell.uid]
		var color := GOLD if cell.head else AQUA
		var from := screen(part.a)
		var to := screen(part.b)
		var radius: float = part.radius*px
		hud.draw_circle(from,radius,color,false,1,true)
		if from.distance_to(to)>1:
			hud.draw_circle(to,radius,color,false,1,true)
		line(cell.position,cell.position+cell.sample.n*0.53,AQUA,2)
		hud.label(screen(cell.position)+Vector2(-6,4),str(cell.uid),13,Color.WHITE)
		for leg in cell.legs:
			hud.draw_circle(screen(leg.target),4,GOLD,false,1)
			hud.draw_circle(screen(leg.foot),3,GREEN if leg.planted and leg.phase>=leg.SWING else GOLD)
			hud.draw_circle(screen(leg.knee),2,PINK)
	for tip in chain.brain.tips(head):
		hud.draw_circle(screen(tip),5,Color.RED if chain.brain.state in ["Lunge","Bite"] else GOLD)
