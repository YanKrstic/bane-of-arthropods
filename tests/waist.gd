extends "res://tests/controls.gd"

func run():
	seed(905)
	root.size = Vector2i(1280,720)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(6)
	var player = current_scene.get_node("Player")
	var sword = player.get_node("Sword")
	var spawn = current_scene.get_node("Spawner")
	player.rotation.y = 0
	grip(true)
	for k in [0.85,1.0,1.15]:
		for lost in [0,5]:
			for kind in ["Pierce","Cut"]:
				aim(sword,0,0.6)
				await settle()
				# Approach the flank with a level blade during a normal
				# landing and recovery. All surviving capsules remain live.
				var x: float = 0.29+0.91*k if kind=="Pierce" else 0.48+0.88*k
				var depth: float = 2.355 if kind=="Pierce" else 2.345
				var s = spawn.create(Vector3(x,0,-depth-0.195*k),k)
				s.rotation.y = -PI/2
				for id in lost:
					s.strike(id,10,Vector3.LEFT)
				s.attack.begin("Landing",0.12)
				await settle(19)
				assert(s.attack.state=="Recovery" and s.legs.size()==8-lost and s.parts.size()==19-2*lost)
				assert(absf(s.parts[-3].a.y-sword.attack_height)<s.parts[-3].radius)
				var hits := []
				aim(sword,0 if kind=="Pierce" else 1.02,2.4)
				for i in 7:
					await physics_frame
					hits.append_array(sword.sweep.events)
				print("waist ",k," lost ",lost," ",kind," ",hits)
				assert(hits and hits.back().kind==kind and hits.back().result=="Split")
				assert(not is_instance_valid(s))
	print("PASS waist")
	quit()
