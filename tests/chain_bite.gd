extends "res://tests/controls.gd"

func run():
	seed(639)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(4)
	var pool = current_scene.get_node("Centipedes")
	var player = pool.player
	pool.undulation = 0
	pool.circle_chance = 0
	pool.retreat_chance = 0
	pool.speed_variation = 0
	for trial in ["hit","near","dodge","regrow","blocked"]:
		player.position = Vector3.ZERO
		var hp: int = player.health
		var c = pool.create(Vector3(0,0,0.40 if trial=="near" else 1.08),Vector3.FORWARD,5)
		if trial=="regrow":
			var first = c.cells[0]
			first.strike(first.uid,14,Vector3.RIGHT)
			c = get_nodes_in_group("centipedes").back()
			player.position.z = -1.35
			await settle(89)
			assert(c.cells[0].growth<1 and c.brain.state=="Pursue" and player.health==hp)
			player.position = c.trail[0].p.slide(Vector3.UP)+Vector3.FORWARD
			await settle(3)
		var head = c.cells[0]
		var start: Vector3 = head.sample.p
		var width := 0.0
		for i in 12:
			await physics_frame
			width = maxf(width,c.brain.opening)
			if c.brain.state=="Bite":
				break
		assert(width>0.9 and head.lift>0.08 and c.brain.state=="Bite" and player.health==hp)
		if trial=="dodge":
			player.position.x += 1.5
		elif trial=="blocked":
			current_scene.block(Vector3(0,1,0.55),Vector3(1.5,2,0.07))
		await settle(9)
		assert(c.brain.state=="Bite recovery" and c.brain.cooldown>0 and c.brain.opening==0)
		assert(head.sample.p==start and head.lift==0)
		var expected := hp if trial in ["dodge","blocked"] else hp-7
		assert(player.health==expected)
		await settle(18)
		assert(player.health==expected and c.brain.state!="Lunge")
		c.queue_free()
		await physics_frame
	print("PASS chain_bite")
	quit()
