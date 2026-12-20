extends Control

@onready var player = $"../Player"
@onready var sword = player.get_node("Sword")
var feedback := preload("res://ui/combat_feedback.gd").new()
var debug := false
var inspector := preload("res://ui/inspect.gd").new()

func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	mouse_filter = MOUSE_FILTER_IGNORE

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
	draw_rect(Rect2(22,size.y-57,1024,37),ink)
	label(Vector2(36,size.y-33),"WASD   Move      Hold LMB   Aim sword      RMB   Molotov      G   Spider      F   Centipede      C   Map      F3   Inspect      R   Reset")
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
