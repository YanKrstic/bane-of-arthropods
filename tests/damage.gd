extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await physics_frame
	var p = current_scene.get_node("Player")
	var s = current_scene.get_node("Spawner").create(Vector3(1.3,0,0))
	s.strike(0,12,Vector3.RIGHT)
	await physics_frame
	assert(s.legs.size()==7 and s.parts.size()==15)
	for i in 48:
		await physics_frame
	assert(p.health==88)
	for i in range(1,6):
		s.strike(i,12,Vector3.RIGHT)
	await physics_frame
	assert(s.state=="Down" and s.parts.size()==5)
	s.strike(-1,14,Vector3.RIGHT)
	s.strike(-1,14,Vector3.RIGHT)
	await physics_frame
	assert(get_nodes_in_group("spiders").is_empty())
	p.bite(100)
	assert(paused)
	var event := InputEventKey.new()
	event.keycode = KEY_R
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await scene_changed
	assert(not paused and current_scene.get_node("Player").health==100)
	assert(current_scene.get_node("Spawner").get_child_count()==0)
	print("PASS damage and reset")
	quit()
