extends "res://tests/controls.gd"

func run():
	root.size = Vector2i(1280,720)
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(4)
	var fire = current_scene.get_node("Fire")
	var player = fire.player
	fire.rng.seed = 71
	var point := Vector3(3.8,0,2.8)
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_RIGHT
	button.position = player.camera.unproject_position(point)
	button.pressed = true
	grip(true)
	Input.parse_input_event(button)
	Input.flush_buffered_events()
	await settle(3)
	assert(fire.flying.size()==1 and player.in_combat and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE)
	var first: float = fire.flying[0].velocity.y
	Input.parse_input_event(button)
	Input.flush_buffered_events()
	await settle(12)
	assert(fire.flying.size()==1 and fire.flying[0].velocity.y<first and fire.flying[0].bottle.position.y>1.6)
	await settle(42)
	var patch = fire.patches.front()
	print("landing ",patch.center," samples ",patch.samples.size())
	assert(fire.flying.is_empty() and patch.center.distance_to(point)<0.045 and patch.samples.size()>25)
	assert(fire.effects.flames.visible_instance_count>0 and fire.effects.scorch.marks.size()>25)
	grip(false)
	var space = player.get_world_3d().direct_space_state
	await settle(50)
	fire.launch(space,player.camera.unproject_position(Vector3(13,0,0)))
	await settle(70)
	assert(absf(fire.patches.back().center.x-fire.throw_range)<0.01 and fire.patches.back().center.y>1.99)
	current_scene.block(Vector3(-3,1.6,0),Vector3(0.2,3.2,2))
	await settle(40)
	fire.launch(space,player.camera.unproject_position(Vector3(-6,0,0)))
	await settle(60)
	var wall = fire.patches.back()
	assert(absf(wall.center.x+2.9)<0.01 and wall.normal.x>0.95 and wall.samples.size()>10)
	fire.patches.clear()
	var original: Color = player.torso.material_override.albedo_color
	for i in 3:
		fire.ignite_area(Vector3.ZERO)
	await settle(23)
	assert(fire.player_part.remaining>0 and player.health==100)
	var left: float = fire.player_part.remaining
	key(KEY_D,true)
	await settle(49)
	key(KEY_D,false)
	assert(player.health==96 and player.position.length()>2.8 and fire.player_part.remaining<left)
	await settle(165)
	print("health ",player.health)
	assert(player.health==84 and fire.player_part.remaining==0)
	assert(fire.player_part.charred==0 and not player.torso.has_meta("charred"))
	assert(player.torso.material_override.albedo_color==original)
	assert(fire.effects.scorch.marks.any(func(m): return m!=null))
	fire.effects.scorch.age(20)
	assert(fire.effects.scorch.marks.all(func(m): return m==null))
	player.health = 4
	await settle(78)
	fire.ignite_area(player.position.slide(Vector3.UP))
	await settle(75)
	assert(paused and player.health==0)
	key(KEY_R,true)
	await scene_changed
	fire = current_scene.get_node("Fire")
	assert(fire.player.health==100 and fire.parts.size()==1 and fire.burning.is_empty())
	assert(fire.patches.is_empty() and fire.effects.scorch.marks.is_empty())
	print("PASS fire")
	quit()
