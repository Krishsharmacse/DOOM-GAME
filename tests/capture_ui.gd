extends Node
## Scripted visual-QA scene for deterministic frame capture with --write-movie.
## Not part of the shipped game. Examples:
##   godot --path . res://tests/capture_ui.tscn --write-movie out.png --fixed-fps 60 --quit-after 12 -- --shot=settings
##   godot --path . res://tests/capture_ui.tscn --write-movie out.png --fixed-fps 60 --quit-after 100 -- --shot=special_armor
##   godot --path . res://tests/capture_ui.tscn --write-movie out.png --fixed-fps 60 --quit-after 100 -- --shot=flight --touch-ui

var game: Node
var shot := "menu"
var frame := 0
var events: Dictionary = {}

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
			await _setup_play()
		"pause":
			await _setup_play()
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
		"armor_combo":
			await _setup_combo(1)
		"arcane_combo":
			await _setup_combo(2)
		"mystic_combo":
			await _setup_combo(0)
		"mystic_ranged":
			await _setup_ranged()
		"special_mystic", "special_armor", "special_arcane":
			await _setup_special(shot.trim_prefix("special_"))
		"ultimate_mystic", "ultimate_armor", "ultimate_arcane":
			await _setup_ultimate(shot.trim_prefix("ultimate_"))
		"flight", "flight_touch":
			await _setup_flight("flight")
		"flight_dive":
			await _setup_flight("dive")
		"shield_reflect", "shield_reflect_touch":
			await _setup_shield_reflect()
		"roster":
			await _setup_roster()
		"telegraphs":
			await _setup_telegraphs()
		"boss_phase2":
			await _setup_boss_phase2()
		"foundry_gameplay":
			await _setup_foundry_gameplay()
		"foundry_subtitle":
			await _setup_foundry_subtitle()
		"foundry_roster":
			await _setup_foundry_roster()
		"forge_sentinel":
			await _setup_forge_sentinel()
		"supply_cache":
			await _setup_supply_cache()
		"crimson_phase1":
			await _setup_crimson(1)
		"crimson_phase2":
			await _setup_crimson(2)
		"crimson_phase3", "crimson_phase3_alt":
			await _setup_crimson(3)
		"victory_round2":
			_setup_victory_round2()

func _at(f: int, fn: Callable) -> void:
	events[f] = fn

func _press(f: int, action: String) -> void:
	events[f] = func(): game.player.request_action(action)

func _begin_play(player_x: float, facing: float = 1.0, level_index: int = 0) -> Node:
	game.start_game(level_index)
	await get_tree().process_frame
	var p = game.player
	p.position = Vector2(player_x, 560)
	p.facing = facing
	game.hud.subtitle_timer = 0.0
	game.hud.toast_timer = 0.0
	return p

func _dummy(kind: String, x: float, y: float) -> Node:
	var enemy = game.spawn_enemy(kind, x, y, false)
	enemy.attack_timer = 999.0
	enemy.speed = 0.0
	return enemy

func _frozen(kind: String, x: float, y: float, boss: bool = false) -> Node:
	var enemy = game.spawn_enemy(kind, x, y, boss)
	enemy.set_process(false)
	return enemy

func _setup_play() -> void:
	await _begin_play(470)
	for item in [["trooper", 548, 560], ["drone", 630, 430], ["bulwark", 580, 560], ["elite", 520, 520]]:
		var enemy = game.spawn_enemy(str(item[0]), float(item[1]), float(item[2]), false)
		enemy.set_process(false)

func _setup_combo(mode: int) -> void:
	var p = await _begin_play(330)
	p.mode_index = mode
	p.mode_changed.emit(p.current_mode())
	_dummy("sentinel", 408, 560)
	if mode == 1:
		# Five-hit Armor chain, then a standalone Titan Haymaker.
		for f in [4, 26, 48, 70, 92]:
			_press(int(f), "light")
		_press(126, "heavy")
	elif mode == 2:
		# Three-hit Arcane chain into the linked Cyclone Kick, then the full four-hit chain.
		for f in [4, 22, 40]:
			_press(int(f), "light")
		_press(62, "heavy")
		for f in [110, 128, 146, 164]:
			_press(int(f), "light")
	else:
		# Three-hit Mystic melee chain into Dragon Kick.
		for f in [4, 24, 44]:
			_press(int(f), "light")
		_press(70, "heavy")

func _setup_ranged() -> void:
	var p = await _begin_play(180)
	p.mode_index = 0
	p.mode_changed.emit(p.current_mode())
	_dummy("sentinel", 600, 560)
	_dummy("colossus", 700, 560)
	for f in [6, 28, 50]:
		_press(int(f), "light")
	_at(84, func():
		p.energy = 100.0
		p.request_action("heavy"))

func _setup_special(mode_name: String) -> void:
	var mode := 0
	if mode_name == "armor":
		mode = 1
	elif mode_name == "arcane":
		mode = 2
	var p = await _begin_play(360)
	p.mode_index = mode
	p.mode_changed.emit(p.current_mode())
	_dummy("elite", 450, 560)
	_dummy("bulwark", 520, 560)
	_dummy("colossus", 650, 560)
	_at(6, func():
		p.energy = 100.0
		p.request_action("special"))

func _setup_ultimate(mode_name: String) -> void:
	var mode := 0
	if mode_name == "armor":
		mode = 1
	elif mode_name == "arcane":
		mode = 2
	var p = await _begin_play(360)
	p.mode_index = mode
	p.mode_changed.emit(p.current_mode())
	_dummy("elite", 480, 560)
	_dummy("bulwark", 560, 560)
	_dummy("colossus", 680, 560)
	_at(6, func():
		p.energy = 100.0
		p.ultimate = 100.0
		p.request_action("ultimate"))

func _setup_flight(mode: String) -> void:
	var p = await _begin_play(300)
	if shot == "flight_touch":
		p.mode_index = 0
		p.mode_changed.emit(p.current_mode())
		_frozen("reaver", 840, 320)
		_frozen("drone", 720, 390)
		_dummy("trooper", 560, 560)
	elif mode == "dive":
		p.mode_index = 2
		p.mode_changed.emit(p.current_mode())
		_dummy("trooper", 420, 560)
		_dummy("bulwark", 490, 560)
		_frozen("reaver", 860, 330)
	else:
		p.mode_index = 1
		p.mode_changed.emit(p.current_mode())
		_frozen("reaver", 840, 320)
		_frozen("drone", 720, 390)
		_dummy("gunner", 600, 560)
		_dummy("trooper", 540, 560)
	_at(4, func(): p.request_action("fly"))
	if mode == "dive":
		_at(46, func(): p.request_action("heavy"))

func _setup_shield_reflect() -> void:
	var p = await _begin_play(340)
	p.mode_index = 1
	p.mode_changed.emit(p.current_mode())
	p.shield_active = true
	p.energy = 100.0
	if game.hud.show_mobile_controls:
		game.hud.pressed_actions["shield"] = true
	_frozen("gunner", 640, 560)
	_frozen("drone", 760, 420)
	_frozen("reaver", 900, 330)
	_frozen("bulwark", 900, 560)
	# Two fire bolts arrive: a straight gunner shot and a diagonal drone shot.
	_at(6, func(): game._on_enemy_projectile(Vector2(640, 505), -1.0, 20))
	_at(8, func(): game._on_enemy_projectile(Vector2(760, 420), -1.0, 14))

func _setup_roster() -> void:
	await _begin_play(110)
	_frozen("trooper", 225, 560)
	_frozen("gunner", 305, 560)
	_frozen("bulwark", 395, 560)
	_frozen("elite", 480, 560)
	_frozen("sentinel", 585, 560)
	_frozen("colossus", 810, 560, true)
	_frozen("drone", 360, 350)
	_frozen("reaver", 640, 300)

func _setup_telegraphs() -> void:
	await _begin_play(160)
	var gunner = _frozen("gunner", 400, 560)
	gunner.facing = -1.0
	gunner.state = "windup"
	gunner.telegraph_kind = "burst"
	gunner.telegraph_timer = 0.24
	var sentinel = _frozen("sentinel", 640, 560)
	sentinel.facing = -1.0
	sentinel.state = "windup"
	sentinel.telegraph_kind = "charge"
	sentinel.telegraph_timer = 0.2
	var reaver = _frozen("reaver", 930, 330)
	reaver.facing = -1.0
	reaver.state = "windup"
	reaver.telegraph_kind = "spread"
	reaver.telegraph_timer = 0.25
	var boss = _frozen("colossus", 1130, 560, true)
	boss.facing = -1.0

func _setup_boss_phase2() -> void:
	await _begin_play(300)
	var boss = game.spawn_enemy("colossus", 600, 560, true)
	boss.attack_timer = 999.0
	boss.health = 230
	boss.phase2 = true
	boss.speed = 84.0
	boss.attack_cooldown = 1.45
	boss.state = "windup"
	boss.telegraph_kind = "shockwave"
	boss.telegraph_timer = 0.3
	boss.facing = -1.0
	_frozen("reaver", 900, 320)

# ---------------------------------------------------------------------------
# Round 2 — The Iron Foundry captures
# ---------------------------------------------------------------------------

func _frozen_at(kind: String, x: float, y: float, face: float = -1.0, boss: bool = false) -> Node:
	var enemy = _frozen(kind, x, y, boss)
	enemy.facing = face
	enemy.elapsed = 1.15
	enemy.queue_redraw()
	return enemy

func _place_cache(x: float, hp: int, energy: float) -> void:
	game.pickups.append({
		"position": Vector2(x, 522.0),
		"hp": hp,
		"energy": energy,
		"ttl": 18.0,
		"life": 18.0,
		"age": 0.0
	})

func _set_vent(index: int, vent_state: String, timer: float) -> void:
	if index >= 0 and index < game.hazards.size():
		game.hazards[index]["state"] = vent_state
		game.hazards[index]["timer"] = timer
		game.hazards[index]["hit"] = false

func _frozen_boss(kind: String, x: float, phase: int, health_value: int, telegraph: String, timer: float) -> Node:
	var boss = _frozen(kind, x, 560, true)
	boss.phase = phase
	boss.phase2 = phase >= 2
	boss.health = health_value
	boss.facing = -1.0
	boss.elapsed = 1.2
	boss.state = "windup"
	boss.telegraph_kind = telegraph
	boss.telegraph_timer = timer
	boss.transition_lock = 0.0
	if kind == "forge_sentinel":
		boss.speed = 74.0 + float(phase - 1) * 12.0
		boss.attack_cooldown = 1.7 - float(phase - 1) * 0.2
		if telegraph == "laser":
			boss.attack_index = 2
			boss.beam_length = 450.0 + float(phase - 1) * 55.0
			boss.beam_damage = boss.attack_damage - 2
		elif telegraph == "volley":
			boss.attack_index = 1
	elif kind == "crimson_sovereign":
		boss.speed = 92.0 + float(phase - 1) * 18.0
		boss.attack_cooldown = 1.55 - float(phase - 1) * 0.25
		if telegraph == "fan":
			boss.attack_index = 0
			boss.fan_count = 7 if phase >= 2 else 5
		elif telegraph == "beam":
			boss.attack_index = 1
			boss.beam_length = 500.0 + 45.0 * float(phase - 1)
			boss.beam_damage = boss.attack_damage + 6
		elif telegraph == "rush":
			boss.attack_index = 2
			boss.charge_speed = 760.0 + 55.0 * float(phase - 1)
			boss.charge_duration = 0.44
	boss.queue_redraw()
	return boss

func _setup_foundry_gameplay() -> void:
	await _begin_play(470, 1.0, 1)
	_frozen_at("slag_trooper", 640, 560)
	_frozen_at("forge_gunner", 730, 560)
	_frozen_at("crimson_guard", 960, 560)
	_frozen_at("magma_reaver", 1060, 335)
	_place_cache(800, 28, 40.0)
	_set_vent(0, "erupt", 0.54)

func _setup_foundry_subtitle() -> void:
	await _begin_play(470, 1.0, 1)
	game.hud.show_subtitle("The Iron Foundry. Valdoria's shields were born here. Now I silence its furnaces.", 6.4)
	_frozen_at("slag_trooper", 700, 560)
	_frozen_at("forge_gunner", 800, 560)
	_set_vent(0, "warn", 0.6)

func _setup_foundry_roster() -> void:
	await _begin_play(80, 1.0, 1)
	_frozen_at("slag_trooper", 170, 560)
	_frozen_at("forge_gunner", 240, 560)
	_frozen_at("crimson_guard", 305, 560)
	_frozen_at("magma_reaver", 380, 330)
	_frozen_at("forge_sentinel", 545, 560, -1.0, true)
	_frozen_at("crimson_sovereign", 775, 560, -1.0, true)

func _setup_forge_sentinel() -> void:
	await _begin_play(300, 1.0, 1)
	_frozen_boss("forge_sentinel", 1020, 2, 404, "laser", 0.56)
	_place_cache(430, 28, 40.0)
	_set_vent(0, "warn", 0.7)
	game.hud.show_toast("PHASE 2: OVERPRESSURE — SUPPLY DROP")

func _setup_supply_cache() -> void:
	var p = await _begin_play(470, 1.0, 1)
	p.health = 64
	p.energy = 42.0
	_frozen_at("slag_trooper", 700, 560)
	_frozen_at("forge_gunner", 800, 560)
	_frozen_at("magma_reaver", 1050, 335)
	_place_cache(566, 30, 45.0)
	_frozen_at("crimson_guard", 900, 560)
	_set_vent(0, "warn", 0.8)

func _setup_crimson(phase: int) -> void:
	await _begin_play(300, 1.0, 1)
	var boss_health := 860
	var telegraph := "fan"
	var timer := 0.4
	if phase == 2:
		boss_health = 520
		telegraph = "fan"
		timer = 0.34
		_frozen_at("crimson_guard", 750, 560)
		_frozen_at("crimson_guard", 1190, 560)
	elif phase == 3:
		boss_health = 250
		telegraph = "rush"
		timer = 0.3
		_frozen_at("crimson_guard", 720, 560)
		_frozen_at("crimson_guard", 840, 560)
		_frozen_at("crimson_guard", 1200, 560)
	_frozen_boss("crimson_sovereign", 1030, phase, boss_health, telegraph, timer)
	if phase == 2:
		_place_cache(430, 30, 45.0)
		game.hud.show_toast("PHASE 2: SOVEREIGN'S COMMAND — SUPPLY DROP")
	elif phase == 3:
		_place_cache(430, 35, 55.0)
		game.hud.show_toast("PHASE 3: FINAL DECREE — SUPPLY DROP")

func _setup_victory_round2() -> void:
	game.start_game(1)
	game.score = 21450
	game.shards = 214
	game.highest_combo = 11
	game.defeated_count = 17
	game.elapsed = 262.0
	game.phase_supplies_dropped = 4
	game.phase_supplies_collected = 4
	game.supply_hp_restored = 125
	game.supply_energy_restored = 185.0
	game.complete_level()

func _process(_delta: float) -> void:
	frame += 1
	if events.has(frame):
		(events[frame] as Callable).call()
	if shot == "flight" or shot == "flight_touch" or shot == "flight_dive":
		var hold_end := 82 if shot != "flight_dive" else 44
		game.player.fly_thrust = frame >= 6 and frame <= hold_end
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
