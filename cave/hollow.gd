extends RefCounted

# The north gap of the hollow and the south gap of the stair chamber
# share a continuous floor. Both wall ends are joined by solid jambs.
const Rock = preload("res://cave/stone.gd")
const CENTER := Vector2(0,40)
const RADIUS := 22.5
const SEAM := 18.0
var rng := RandomNumberGenerator.new()

func build(cave, left: Vector2, right: Vector2):
	rng.seed = 574
	floor_bed(cave)
	var rim := []
	for i in range(51,110):
		var angle := TAU*i/64
		var r := RADIUS+0.82*cos(7*angle)+1.12*sin(4*angle)+rng.randf_range(-0.55,0.55)
		var pt := CENTER+Vector2(cos(angle),sin(angle))*r
		# Guard the neck from projecting wall caps on the north side.
		if pt.y<22:
			pt.y = maxf(18.65,pt.y)
		rim.append(pt)
	var neck := [left,Vector2(-6.15,15.2),Vector2(-5.8,17.3),rim.back(),
		right,Vector2(5.56,15.1),Vector2(6.12,16.95),rim.front()]
	for side in [0,4]:
		var wall := Rock.new(80+side)
		for j in 3:
			var a: Vector2 = neck[side+j]
			var b: Vector2 = neck[side+j+1]
			var back := Vector2(signf(a.x)*4,0)
			wall.slab([a,b,b+back,a+back],-0.4,3.65,Color("51474a"))
			cluster(wall,a,4.3)
			cave.ledges.append(Vector3(a.x,0,a.y))
		cave.install(wall.mesh(),Vector3.ZERO,true,true)
	# Batch rock faces and pillars by section for visibility culling.
	for first in range(0,rim.size()-1,6):
		var wall := Rock.new(first+101)
		for i in range(first,mini(first+6,rim.size()-1)):
			var a: Vector2 = rim[i]
			var b: Vector2 = rim[i+1]
			var h := rng.randf_range(3.9,6.1) if a.x+a.y<CENTER.y else rng.randf_range(2.1,3.6)
			wall.slab([a,b,CENTER+(b-CENTER)*1.24,CENTER+(a-CENTER)*1.24],-0.6,h,Color("443f42"))
			cluster(wall,a,h)
			if i%2==0:
				var foot := a.move_toward(CENTER,1.86)
				cave.ledges.append(Vector3(foot.x,0,foot.y))
		cave.install(wall.mesh(),Vector3.ZERO,true,true)
	shelves(cave)
	# Small, nonblocking mineral chips pick out the bedding planes.
	for i in 18:
		var angle := i*2.4
		var r := rng.randf_range(4.5,16)
		cave.ledges.append(Vector3(cos(angle)*r,0,CENTER.y+sin(angle)*r))

func cluster(wall, at: Vector2, h: float):
	wall.offset = Vector3(at.x,0,at.y)
	wall.crag(h*rng.randf_range(0.87,1.36),rng.randf_range(1.17,1.98),Color("62575a"))
	var foot := at.move_toward(CENTER,1.35)
	wall.offset = Vector3(foot.x,0,foot.y)
	wall.crag(rng.randf_range(0.7,2.4),rng.randf_range(0.43,1.04),Color("76655b"),true)
	wall.offset = Vector3.ZERO

func floor_bed(cave):
	var stone := Rock.new(481)
	var previous := []
	for row in 32:
		var line := []
		for col in 35:
			var x := (col-17)*1.5+rng.randf_range(-0.49,0.49)
			var z := SEAM+row*1.5
			if row:
				z += rng.randf_range(-0.45,0.45)
			var p := Vector3(x,0,z)
			line.append(p)
			if not row or not col:
				continue
			# Striations in the stone run across several neighbouring facets.
			var vein := 0.5+0.31*sin(x*0.68+z*0.49)+0.19*cos(x*0.32-z*0.9)
			var tone := Color("423e40").lerp(Color("63584c"),vein)
			stone.tri(previous[col-1],previous[col],p,tone.darkened(rng.randf_range(0.04,0.14)),Vector3.UP)
			stone.tri(previous[col-1],line[col-1],p,tone.darkened(rng.randf_range(0.02,0.11)),Vector3.UP)
		previous = line
	cave.install(stone.mesh())

func shelves(cave):
	# Leave clear sight lines through the middle and across the entrance.
	var stone := Rock.new(571)
	for site in [Vector3(10,2.1,40),Vector3(-12.5,1.65,34),Vector3(-6,1.32,53)]:
		stone.offset = Vector3(site.x,0,site.z)
		stone.slab([Vector2(-1.85,-1.6),Vector2(-0.75,-2.55),Vector2(1.62,-1.94),
			Vector2(1.9,-1.34),Vector2(1.9,1.71),Vector2(0,2.47),Vector2(-1.85,1.48)],
			-0.1,site.y,Color("796d61"),0.048)
		cave.ledges.append(stone.offset+Vector3(0,0,2.42))
	for at in [Vector3(-8,0,26),Vector3(9,0,29),Vector3(-15,0,45),Vector3(9,0,53)]:
		cave.ledges.append(at)
		for i in 3:
			stone.offset = at+Vector3(i*0.6,0,rng.randf_range(-0.38,0.38))
			stone.crag(1.68-i*0.59,1.1-i*0.21,Color("73645b"))
	cave.install(stone.mesh())
