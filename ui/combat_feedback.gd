extends RefCounted

# Retain world coordinates so feedback stays on the contact as the camera moves.
const COLORS = {
	"Break": Color("7dfcdf"), "Push": Color("ffb455"), "Glance": Color("cad6e6"), "Body": Color("8fbfff"),
	"Sever": Color("ff6956"), "Split": Color("ff64c7"), "Kill": Color("ff6956")
}
var sparks: Array = []
var trail: Array[Vector3] = []

func record(sword, dt: float):
	for i in range(sparks.size()-1, -1, -1):
		sparks[i].age += dt
		if sparks[i].age >= 0.18:
			sparks.remove_at(i)
	if sword.feedback_intensity <= 0:
		trail.clear()
		return
	for event in sword.sweep.events:
		var color: Color = COLORS.get(event.result, Color("fff1a0"))
		var pierce: bool = event.kind == "Pierce"
		if pierce and event.result == "Body":
			color = Color("70faff")
		var radius := 30.0 if event.result == "Split" else 16.0
		if event.result=="Push":
			radius = clampf(5.0+event.strength*1.6,6,16)
		sparks.append({"point": event.at, "color":color, "age":0.0, "radius":radius,
			"pierce":pierce, "heavy":event.loss>=0.78})
	if sword.get_parent().in_combat and sword.previous and sword.sweep.speed > 7.0:
		trail.append(sword.previous[1])
		if trail.size() > 5:
			trail.pop_front()
	elif trail:
		trail.pop_front()

func draw(canvas: Control, camera: Camera3D, intensity: float):
	if intensity <= 0:
		return
	for i in range(1, trail.size()):
		var color := Color(0.67,1,1,0.12 * i * intensity)
		canvas.draw_line(camera.unproject_position(trail[i-1]),camera.unproject_position(trail[i]),color,1.0+i*0.55,true)
	for spark in sparks:
		var t: float = spark.age / 0.18
		var center := camera.unproject_position(spark.point)
		var color: Color = spark.color
		color.a = clampf((1-t)*intensity,0,1)
		var radius: float = spark.radius * (0.4+0.75*t)
		if spark.heavy:
			canvas.draw_circle(center,radius*1.2,color,false,3,true)
		if spark.pierce:
			canvas.draw_circle(center, radius * 0.75, Color(0.45,1,1,color.a), false, 2, true)
		for i in 6:
			var offset := Vector2.from_angle(i*TAU/6+0.32)*radius
			canvas.draw_line(center+offset*(0.25+t*0.65), center+offset, color, 2.3, true)
