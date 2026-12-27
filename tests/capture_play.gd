extends Node
## Scripted visual-QA scene for deterministic frame capture with --write-movie.
## It is not part of the shipped game.

var game: Node2D
var frame := 0

func _ready() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	game.start_game()
	game.player.position = Vector2(470, 560)
	game.player.facing = 1.0

func _spawn_frozen(kind: String, x: float, y: float, boss: bool = false) -> void:
	var enemy = game.spawn_enemy(kind, x, y, boss)
	enemy.set_process(false)

func _process(_delta: float) -> void:
	frame += 1
	var p = game.player
	match frame:
		5:
			_spawn_frozen("trooper", 548, 560)
			_spawn_frozen("drone", 630, 430)
			_spawn_frozen("bulwark", 580, 560)
			_spawn_frozen("elite", 520, 520)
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
		430:
			game.player.health = 100
			game.objective = "Defeat the Ruin Colossus"
			p.request_action("dash")
