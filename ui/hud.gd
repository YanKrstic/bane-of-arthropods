extends Control

@onready var player = $"../Player"
@onready var sword = player.get_node("Sword")
var feedback := preload("res://ui/combat_feedback.gd").new()
var debug := false
var inspector := preload("res://ui/inspect.gd").new()

func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	mouse_filter = MOUSE_FILTER_IGNORE
	# Some window managers clear the initial fullscreen hint while mapping.
	# Retry once after the first frame, never on a map switch or restart.
	var window := get_window()
	if not window.has_meta("display_initialized") and DisplayServer.get_name()!="headless":
		window.set_meta("display_initialized",true)
		await RenderingServer.frame_post_draw
		if window.mode==Window.MODE_WINDOWED and "--windowed" not in OS.get_cmdline_args():
			window.mode = Window.MODE_FULLSCREEN

func _unhandled_key_input(event):
	if not event.pressed or event.echo:
		return
	if event.keycode in [KEY_R,KEY_C]:
		if event.keycode==KEY_C:
			get_tree().set_meta("cavern",not get_tree().get_meta("cavern",false))
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().paused = false
		get_tree().reload_current_scene()
	elif event.keycode == KEY_F3:
		debug = not debug
	elif event.keycode == KEY_F11:
		toggle_fullscreen()

func toggle_fullscreen():
	var window := get_window()
	if window.mode not in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]:
		window.set_meta("windowed_size",window.size)
		window.mode = Window.MODE_FULLSCREEN
		return
	# Fullscreen starts without a previous window. Leave room for desktop chrome.
	var desktop := DisplayServer.screen_get_usable_rect(window.current_screen)
	var wanted: Vector2i = window.get_meta("windowed_size",window.content_scale_size)
	if wanted.x>=desktop.size.x or wanted.y>=desktop.size.y:
		wanted = Vector2i(Vector2(desktop.size)*0.85)
	window.mode = Window.MODE_WINDOWED
	# Let the desktop restore borders before sizing the client area.
	await get_tree().create_timer(0.08,true,false,true).timeout
	if window.mode != Window.MODE_WINDOWED:
		return
	window.position = desktop.get_center()-wanted/2
	window.size = wanted

func _physics_process(dt):
	if not get_tree().paused:
		feedback.record(sword, dt)

func _process(_dt):
	queue_redraw()

func label(at: Vector2, words: String, pixels := 16, color := Color.WHITE):
	draw_string(ThemeDB.fallback_font,at,words,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels,color)

func _draw():
	var enemies := get_tree().get_nodes_in_group("spiders")
	feedback.draw(self, player.camera, sword.feedback_intensity)
	var ink := Color("101928e6")
	draw_rect(Rect2(22,20,434,68),ink)
	label(Vector2(38,47),"HEALTH   %03d" % player.health,16)
	label(Vector2(181,47),"SPIDERS   %02d" % enemies.size(),15,Color("ffc471"))
	label(Vector2(302,47),"CENTIPEDES   %02d" % get_tree().get_node_count_in_group("centipedes"),15,Color("6deeda"))
	draw_rect(Rect2(38,60,401,10),Color("364457"))
	draw_rect(Rect2(38,60,401.0*player.health/player.max_health,10),Color("53eed2"))
	draw_rect(Rect2(22,size.y-57,1180,37),ink)
	label(Vector2(36,size.y-33),"WASD   Move      Hold LMB   Aim sword      RMB   Molotov      G   Spider      F   Centipede      C   Map      F3   Inspect      F11   Fullscreen      R   Reset")
	if player.in_combat:
		label(Vector2(472,51),sword.stance,17,Color("ffdc85"))
	var fire = $"../Fire"
	if fire.wait>0:
		label(Vector2(472,76),"Molotov   %.1f s" % fire.wait,15,Color("ffbb62"))
	if fire.player_part.remaining>0:
		label(Vector2(650,51),"BURNING   %.1f s" % fire.player_part.remaining,17,Color("ff894e"))
	if debug:
		inspector.draw(self,enemies)
	if player.hurt>0:
		draw_rect(Rect2(Vector2.ZERO,size),Color(1,0.12,0.05,player.hurt))
	if player.health<=0:
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.03,0.04,0.09,0.76))
		label(size/2+Vector2(-133,0),"GAME OVER",44)
		label(size/2+Vector2(-89,44),"Press R to restart",21)
