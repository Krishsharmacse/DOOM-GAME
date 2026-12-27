extends Node
## Scripted visual-QA scene for deterministic frame capture with --write-movie.
## Not part of the shipped game. Example:
##   godot --path . res://tests/capture_ui.tscn --write-movie out.png --fixed-fps 60 --quit-after 12 -- --shot=settings

var game: Node
var shot := "menu"
var frame := 0

func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	await get_tree().process_frame
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--shot="):
			shot = arg.trim_prefix("--shot=")
	if args.has("--touch-ui"):
		game.hud.show_mobile_controls = true
	match shot:
		"howto":
			game.hud.menu_page = "howto"
			game.hud.queue_redraw()
		"settings":
			game.hud.menu_page = "settings"
			game.hud.queue_redraw()
		"gameplay", "touch":
			_setup_play()
		"pause":
			_setup_play()
			game.spawn_enemy("drone", 700, 430, false)
			game.toggle_pause()
		"victory":
			game.start_game()
			game.score = 12450
			game.shards = 128
			game.highest_combo = 7
			game.defeated_count = 9
			game.elapsed = 154.0
			game.complete_level()
		"defeat":
			game.start_game()
			game.score = 3120
			game.shards = 40
			game.highest_combo = 4
			game.defeated_count = 3
			game.elapsed = 71.0
			game.player.take_damage(1000, game.player.position.x + 50.0)

func _setup_play() -> void:
	game.start_game()
	await get_tree().process_frame
	game.player.position = Vector2(470, 560)
	game.player.facing = 1.0
	game.hud.subtitle_timer = 0.0
	for item in [["trooper", 548, 560], ["drone", 630, 430], ["bulwark", 580, 560], ["elite", 520, 520]]:
		var enemy = game.spawn_enemy(str(item[0]), float(item[1]), float(item[2]), false)
		enemy.set_process(false)

func _process(_delta: float) -> void:
	frame += 1
	if shot != "gameplay" and shot != "touch":
		return
	var p = game.player
	match frame:
		5:
			p.position = Vector2(470, 560)
		25:
			p.request_action("switch")
		50:
			p.request_action("light")
		75:
			p.request_action("light")
		100:
			p.request_action("light")
		140:
			p.energy = 100.0
			p.request_action("heavy")
		180:
			p.mode_cooldown = 0.0
			p.request_action("switch")
		205:
			p.energy = 100.0
			p.request_action("special")
		250:
			p.mode_index = 0
			p.mode_cooldown = 0.0
			p.energy = 100.0
			p.mode_changed.emit(p.current_mode())
		260:
			p.request_action("light")
		300:
			p.request_action("heavy")
		345:
			p.request_action("special")
		385:
			p.ultimate = 100.0
			p.request_action("ultimate")
