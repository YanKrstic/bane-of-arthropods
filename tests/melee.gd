extends "res://tests/controls.gd"

func run():
	seed(771)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(4)
	var pool = current_scene.get_node("Centipedes")
	pool.speed_variation = 0
	pool.undulation = 0
	var p = pool.player
	for mode in ["Orbit","Withdraw","Windup","Pressure","Obstacle"]:
		p.position = Vector3.ZERO
		p.health = 100
		var close: bool = mode in ["Orbit","Withdraw","Obstacle"]
		var start := Vector3(0,0,1.32 if close else 3.25)
		var c = pool.create(start,Vector3.FORWARD,5)
		c.brain.begin(mode if mode in ["Orbit","Withdraw"] else "Pursue",1.3)
		if mode=="Withdraw":
			p.position = Vector3(0.88,0,0.71)
		var barrier
		if mode=="Obstacle":
			barrier = current_scene.get_node("Spawner").create(Vector3(0,0,0.62))
			barrier.set_physics_process(false)
		if mode=="Windup":
			await settle(5)
			assert(c.brain.state=="Windup")
			p.position.z = 2.1
		var phases := {}
		var damage := []
		var hp := 100
		var snap := Vector3.ZERO
		var cooldown := 0.0
		for i in (94 if mode=="Pressure" else 30):
			await physics_frame
			var state: String = c.brain.state
			phases[state] = true
			if state=="Bite wind-up":
				if snap==Vector3.ZERO:
					snap = c.cells[0].sample.p
				assert(c.brain.cooldown<=0 and hp==p.health)
			if state=="Bite":
				assert(c.cells[0].sample.p==snap)
			if hp!=p.health:
				assert(state in ["Bite","Lunge","Recover","Bite recovery"])
				damage.append(hp-p.health)
				hp = p.health
			if state=="Recover":
				cooldown = maxf(cooldown,c.brain.cooldown)
		print(mode," phases ",phases," damage ",damage)
		if mode=="Obstacle":
			assert(damage.is_empty())
			barrier.queue_free()
		elif mode=="Pressure":
			assert(damage==[14,7] and cooldown>0.6 and phases.has("Recover"))
		else:
			assert(damage==[7] and phases.has("Bite wind-up") and not phases.has("Lunge"))
		c.queue_free()
		await settle(3)
	print("PASS melee")
	quit()
