extends "res://tests/controls.gd"

func press(code: Key):
	key(code,true)
	key(code,false)

func run():
	seed(848)
	root.size = Vector2i(1280,720)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	assert(current_scene.level.name=="TestArena")
	for request in [KEY_C,KEY_R,KEY_C]:
		await settle(3)
		var cave: bool = current_scene.level.name=="Cavern"
		if cave:
			current_scene.get_node("Centipedes").minimum_cells = 12
		press(KEY_G)
		press(KEY_F)
		press(KEY_F3)
		await settle(3)
		print("spawned in ", current_scene.level.name," spiders ",get_node_count_in_group("spiders")," chains ",get_node_count_in_group("centipedes"))
		assert(get_node_count_in_group("spiders")==1 and get_node_count_in_group("centipedes")==1)
		assert(current_scene.get_node("HUD").debug)
		var s = get_first_node_in_group("spiders")
		s.strike(2,14,Vector3.UP*14,s.legs[2].knee)
		var fire = current_scene.get_node("Fire")
		fire.ignite_area(Vector3.ZERO)
		await settle(24)
		assert(fire.player_part.remaining>0 and get_node_count_in_group("debris")==1)
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_RIGHT
		button.pressed = true
		button.position = fire.player.camera.unproject_position(Vector3.RIGHT*3)
		Input.parse_input_event(button)
		Input.flush_buffered_events()
		await settle(2)
		assert(fire.flying.size()==1)
		if request==KEY_R:
			fire.player.take_damage(100)
			assert(paused)
		press(request)
		await scene_changed
		await settle(2)
		assert(not paused and (current_scene.level.name=="Cavern")== (not cave if request==KEY_C else cave))
		assert(not is_instance_valid(fire))
		for group in ["damageable","spiders","centipedes","cells","debris"]:
			assert(get_node_count_in_group(group)==0)
		var fresh = current_scene.get_node("Fire")
		assert(fresh.player.health==100 and fresh.flying.is_empty() and fresh.patches.is_empty())
		assert(fresh.parts.size()==1 and fresh.effects.scorch.marks.is_empty())
		assert(current_scene.get_node("Occupancy").volumes.is_empty())
		assert(current_scene.get_node("Blood").stains.marks.is_empty())
		assert(current_scene.get_node("Blood").traces.marks.is_empty())
		print("reloaded ",current_scene.level.name)
	print("PASS maps")
	quit()
