extends SceneTree

var sweep := preload("res://combat/sweep.gd").new()

func _initialize():
	run.call_deferred()

func pass_knee(spider, knee: Vector3, speed: float):
	var start := knee + Vector3.BACK * 0.12
	var end := knee - Vector3.BACK * 0.12
	var before := Vector3.LEFT * 0.20
	var after := Vector3.RIGHT * 0.05
	sweep.scan(spider.get_world_3d().direct_space_state, [spider], start,
		start+before, end+before, start+after, end+after, 0.25/speed, 2.15, true)

func run():
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await physics_frame
	var spider = current_scene.get_node("Spawner").create(Vector3(1.4, 0, 0))
	spider.cooldown = 10 # Keep the isolated foot fixture planted.
	var moving := {"id": 0, "a": Vector3.ZERO, "b": Vector3.UP,
		"va": Vector3.RIGHT * 4, "vb": Vector3.RIGHT * 2}
	var relative := sweep.effective_velocity(Vector3.RIGHT * 10, Vector3.FORWARD, 0.5, moving, Vector3.UP * 0.5)
	assert(is_equal_approx(relative.length(), 7.0))
	assert(sweep.effective_velocity(Vector3.BACK * 10, Vector3.FORWARD, 1.0, moving, Vector3.ZERO).is_zero_approx())
	var leg = spider.legs[0]
	var knee: Vector3 = leg.knee
	var foot: Vector3 = leg.foot
	pass_knee(spider, knee, 1.2)
	assert(sweep.last_result == "Push" and spider.legs.size() == 8)
	pass_knee(spider, knee, 15)
	assert(spider.legs.size() == 8 and sweep.last_strength < 1.3)
	for i in 5:
		await physics_frame
	assert(leg.knee.x > knee.x + 0.10 and leg.foot == foot)
	assert(spider.parts[0].b == leg.knee)
	assert(sweep.contact_normal.is_normalized() and leg.impact_point == sweep.contact_point)
	assert(leg.hip.distance_to(leg.knee)<1.05 and leg.knee.distance_to(leg.foot)<1.47)
	assert(sweep.pressure(Vector3.RIGHT,Vector3.RIGHT)>0.1)
	assert(sweep.pressure(Vector3.LEFT,Vector3.LEFT)==0)
	for other in spider.legs.slice(1):
		assert(other.deflection == Vector3.ZERO)
	for i in 30:
		await physics_frame
	assert(leg.deflection == Vector3.ZERO and leg.planted)
	assert(leg.knee.distance_to(knee) < 0.001)
	for i in 3:
		sweep.contacts.clear()
		pass_knee(spider, knee, 6)
		await physics_frame
		assert(not leg.planted)
		for frame in 30:
			await physics_frame
		print("recovery ", i, " planted ", leg.planted, " foot error ", leg.foot.distance_to(foot))
		assert(leg.planted and leg.foot.distance_to(foot) < 0.01 and spider.legs.size() == 8)
	sweep.contacts.clear()
	pass_knee(spider, knee, 12)
	assert(spider.legs.size() == 7 and not spider.parts.has(0) and not spider.parts.has(1))
	assert(sweep.last_result == "Sever")
	# Reproduce the measured five-frame thrust at a different knee.
	assert(spider.legs[0].index == 1)
	var other_knee: Vector3 = spider.legs[0].knee
	var tip := other_knee - Vector3.RIGHT*0.05
	var base := tip - Vector3.RIGHT*0.24
	var travel := Vector3.RIGHT*0.25
	sweep.pierce_gain = current_scene.get_node("Player/Sword").piercing_effectiveness
	sweep.scan(spider.get_world_3d().direct_space_state, [spider], base, base-travel, tip-travel,
		base, tip, 0.25/5.12, 2.15, true)
	print("knee thrust ",sweep.last_type," ",sweep.last_result," ",sweep.last_strength)
	assert(sweep.last_type == "Pierce" and sweep.last_result == "Sever")
	assert(spider.legs.size() == 6 and not spider.parts.has(2) and not spider.parts.has(3))
	print("PASS impact")
	quit()
