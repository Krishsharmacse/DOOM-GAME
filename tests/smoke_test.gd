extends SceneTree
## Headless gameplay smoke test.
## Run: godot --headless --path . --script res://tests/smoke_test.gd

var failures: Array[String] = []
var passed := 0
var game

func _initialize() -> void:
	_run.call_deferred()

func check(condition: bool, message: String) -> void:
	if condition:
		passed += 1
		print("PASS: ", message)
	else:
		failures.append(message)
		push_error("FAIL: " + message)

func wait_physics(frames: int) -> void:
	for _i in range(frames):
		await physics_frame

func _fresh_game() -> void:
	game.start_game()
	await process_frame
	await physics_frame

func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	game = packed.instantiate()
	root.add_child(game)
	await process_frame
	var player = game.player
	check(game.state == "menu", "boots into main menu")

	# --- Movement basics -------------------------------------------------
	await _fresh_game()
	check(game.state == "playing", "start_game enters playing state")
	var start_x: float = player.position.x
	player.set_touch_axis(1.0)
	await wait_physics(45)
	check(player.position.x > start_x + 40.0, "walking moves the hero right")
	player.set_touch_axis(0.0)
	await wait_physics(5)
	player.request_action("jump")
	await wait_physics(8)
	check(player.position.y < 552.0 and player.velocity.y < 0.0, "jump lifts the hero off the ground")
	await wait_physics(80)
	check(player.is_on_floor(), "hero lands back on the floor")
	var dash_start: float = player.position.x
	player.facing = 1.0
	player.request_action("dash")
	await wait_physics(10)
	check(player.position.x > dash_start + 50.0, "dash dashes forward")
	check(player.dash_cooldown > 0.0, "dash starts its cooldown")

	# --- Armor mode: three-hit melee combo --------------------------------
	await _fresh_game()
	player.mode_index = 1
	player.position = Vector2(330, 560)
	player.facing = 1.0
	var trooper = game.spawn_enemy("trooper", 400, 560, false)
	trooper.set_process(false)
	player.request_action("light")
	await process_frame
	check(trooper.health == 37, "armor combo hit 1 deals 18")
	await wait_physics(20)
	player.request_action("light")
	await process_frame
	check(trooper.health == 19, "armor combo hit 2 deals 18")
	await wait_physics(20)
	player.request_action("light")
	await process_frame
	check(not is_instance_valid(trooper) or trooper.health == 0, "armor combo hit 3 deals 32 and kills the trooper")
	check(game.current_combo == 3, "three-hit combo raises the combo counter to 3")
	check(game.shards > 0 and game.score > 0, "defeating an enemy awards shards and score")

	# --- Mystic mode: ranged bolt, beam and cost ---------------------------
	await _fresh_game()
	player.mode_index = 0
	player.position = Vector2(300, 560)
	player.facing = 1.0
	var drone = game.spawn_enemy("drone", 520, 430, false)
	drone.set_process(false)
	player.request_action("light")
	await wait_physics(30)
	check(drone.health == 20, "mystic bolt hits a hovering drone for 22")
	check(player.energy < 100.0, "mystic bolt spends energy")

	await _fresh_game()
	player.mode_index = 0
	player.position = Vector2(250, 560)
	player.facing = 1.0
	var t1 = game.spawn_enemy("trooper", 450, 560, false)
	var t2 = game.spawn_enemy("trooper", 550, 560, false)
	t1.set_process(false)
	t2.set_process(false)
	player.request_action("heavy")
	await wait_physics(40)
	check((not is_instance_valid(t1) or t1.health == 0) and (not is_instance_valid(t2) or t2.health == 0), "mystic piercing beam hits two enemies in a line")

	# --- Arcane mode: fast strike and burst -------------------------------
	await _fresh_game()
	player.mode_index = 2
	player.position = Vector2(330, 560)
	player.facing = 1.0
	var target = game.spawn_enemy("trooper", 400, 560, false)
	target.set_process(false)
	player.request_action("light")
	await process_frame
	check(target.health == 43, "arcane strike deals 12")
	await wait_physics(20)
	player.request_action("special")
	await process_frame
	check(not is_instance_valid(target) or target.health == 0, "arcane burst deals 50 and finishes the trooper")

	# --- Defence: armor shield and mystic ward ----------------------------
	await _fresh_game()
	player.mode_index = 1
	player.shield_active = true
	player.take_damage(20, player.position.x + 50.0)
	check(player.health == 96, "armor shield reduces a 20 damage hit to 4")
	await _fresh_game()
	player.mode_index = 0
	player.shield_active = true
	player.take_damage(20, player.position.x + 50.0)
	check(player.health == 90, "mystic ward reduces a 20 damage hit to 10")
	await _fresh_game()
	player.take_damage(20, player.position.x + 50.0)
	check(player.health == 80, "unshielded hit takes full damage")

	# --- Ultimate ---------------------------------------------------------
	await _fresh_game()
	player.position = Vector2(330, 560)
	player.ultimate = 100.0
	var brute = game.spawn_enemy("bulwark", 430, 560, false)
	brute.set_process(false)
	player.request_action("ultimate")
	await process_frame
	check(not is_instance_valid(brute) or brute.health <= 0, "ultimate deals 220 damage in its radius")
	check(player.ultimate < 20.0, "ultimate consumes the full meter")
	check(player.invulnerability >= 0.7, "ultimate grants wind-up invulnerability")

	# --- Pause freezes enemies --------------------------------------------
	await _fresh_game()
	player.position = Vector2(300, 560)
	var walker = game.spawn_enemy("trooper", 620, 560, false)
	await wait_physics(3)
	game.toggle_pause()
	check(game.state == "paused" and not player.is_active, "pause disables player control")
	var paused_x: float = walker.position.x
	await wait_physics(25)
	check(walker.position.x == paused_x, "enemies do not move while paused")
	game.toggle_pause()
	check(game.state == "playing" and player.is_active, "resume restores control")
	await wait_physics(10)
	check(walker.position.x != paused_x, "enemies resume moving after pause")

	# --- Wave progression, boss banner and victory ------------------------
	await _fresh_game()
	var triggers := [650.0, 1350.0, 2210.0, 3400.0]
	var expected_counts := [2, 3, 2, 1]
	var titles := ["STREET PATROL", "AIR SUPPORT", "HEAVY RESISTANCE", "THE RUIN COLOSSUS"]
	for i in range(triggers.size()):
		player.position = Vector2(triggers[i], 560)
		player.velocity = Vector2.ZERO
		await wait_physics(4)
		check(game.enemies.size() == expected_counts[i] and game.wave_title == titles[i], "wave %d spawns: %s" % [i + 1, titles[i]])
		for enemy in game.enemies.duplicate():
			enemy.take_damage(99999, 0, 1)
		await wait_physics(4)
	check(game.boss_defeated, "defeating the Ruin Colossus marks the boss defeated")
	check(game.enemies.is_empty(), "boss is removed from active enemies")
	player.position.x = 5050.0
	await wait_physics(4)
	check(game.state == "victory", "reaching the beacon after the boss wins the level")

	# --- Defeat -----------------------------------------------------------
	await _fresh_game()
	player.take_damage(1000, player.position.x + 50.0)
	await process_frame
	check(game.state == "defeat", "lethal damage enters the defeat state")

	print("\nRESULT: %d passed, %d failed" % [passed, failures.size()])
	if not failures.is_empty():
		for f in failures:
			print("  FAILED: ", f)
	quit(0 if failures.is_empty() else 1)
