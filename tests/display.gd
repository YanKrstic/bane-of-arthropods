extends "res://tests/controls.gd"

func toggle():
	key(KEY_F11,true)
	key(KEY_F11,false)
	await settle(15)

func run():
	change_scene_to_file("res://main.tscn")
	await scene_changed
	await settle(8)
	var hud = current_scene.get_node("HUD")
	var player = hud.player
	var sword = hud.sword
	var camera = player.camera
	var desktop := DisplayServer.get_name()!="headless"
	if desktop:
		assert(root.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN])
		assert(root.size==DisplayServer.screen_get_size(root.current_screen))
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		print("Framebuffer ",frame.get_size()," visible ",root.get_visible_rect()," transform ",root.get_final_transform())
		assert(frame.save_png("/tmp/bane-display-native.png")==OK)
		assert(frame.get_size()==root.size)
		await toggle()
		assert(root.mode==Window.MODE_WINDOWED)
		print("Windowed ",root.size)
	else:
		root.mode = Window.MODE_WINDOWED
	var resolutions := [Vector2i(960,540),Vector2i(1024,768),Vector2i(1440,600),Vector2i(1280,720)]
	if not desktop:
		resolutions.append_array([Vector2i(1920,1200),Vector2i(3840,2160)])
	for resolution in resolutions:
		root.size = resolution
		await settle(6)
		var canvas := root.get_visible_rect().size
		print("Window ",root.size," canvas ",canvas," HUD ",hud.size)
		assert(root.size==resolution and hud.size.is_equal_approx(canvas))
		assert(canvas.x>=1279 and canvas.y>=719)
		assert(absf(canvas.aspect()-resolution.aspect())<0.004)
		assert(camera.unproject_position(camera.position-camera.basis.z*10).distance_to(canvas/2)<0.1)
		var expected: Vector3 = player.position+Vector3.UP*sword.attack_height+Vector3(0.8,0,-1.5)
		var screen: Vector2 = camera.unproject_position(expected)
		var hit = Plane(Vector3.UP,expected.y).intersects_ray(camera.project_ray_origin(screen),camera.project_ray_normal(screen))
		assert(hit.distance_to(expected)<0.001)
		if desktop:
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png("/tmp/bane-display-%s.png"%resolution.x)==OK)
		else:
			player.rotation.y = 0
			grip(true)
			var mouse := InputEventMouseMotion.new()
			mouse.position = root.get_final_transform()*screen
			mouse.global_position = mouse.position
			Input.parse_input_event(mouse)
			Input.flush_buffered_events()
			await settle(32)
			print("Projected ",screen," input ",root.get_mouse_position()," target ",sword.cursor_world)
			assert(sword.cursor_world.distance_to(expected)<0.001)
			assert(absf(sword.pose.x-atan2(0.8,1.5))<0.01)
			assert(sword.pose.distance_to(sword.goal)<0.01 and sword.pitch==0)
			assert(Input.mouse_mode==Input.MOUSE_MODE_VISIBLE)
			grip(false)
			await settle(24)
	if desktop:
		key(KEY_F3,true)
		key(KEY_F3,false)
		player.take_damage(100)
		assert(paused and hud.debug)
		await toggle()
		assert(paused and root.mode==Window.MODE_FULLSCREEN)
		await toggle()
		print("Restored ",root.mode," ",root.size)
		assert(root.mode==Window.MODE_WINDOWED and root.size==Vector2i(1280,720))
		paused = false
	print("PASS display")
	quit()
