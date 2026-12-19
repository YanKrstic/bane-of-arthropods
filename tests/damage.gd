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
	assert(s.legs.size()==7 and s.parts.size()==17)
	for i in 48:
		await physics_frame
	assert(p.health==100-s.light_damage)
	for i in range(1,6):
		s.strike(i,12,Vector3.RIGHT)
	await physics_frame
	assert(s.attack.state=="Crawl" and s.parts.size()==7)
	for i in 100:
		s.strike(-1,30,Vector3.RIGHT)
		s.strike(-2,30,Vector3.RIGHT)
	await physics_frame
	assert(s.parts.size()==7 and s.legs.size()==2 and not s.is_queued_for_deletion())
	s.strike(6,12,Vector3.RIGHT)
	assert(s.state=="Down" and s.parts.has(14) and s.parts.has(15))
	s.strike(7,12,Vector3.RIGHT)
	assert(get_nodes_in_group("spiders").is_empty() and s.parts.is_empty())
	await physics_frame
	assert(get_nodes_in_group("spiders").is_empty())
	assert(get_node_count_in_group("debris")==9)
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
	assert(get_node_count_in_group("debris")==0)
	print("PASS damage and reset")
	quit()
