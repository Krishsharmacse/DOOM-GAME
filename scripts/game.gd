extends Node2D
## Game state, waves, combat routing, projectiles, and first-level progression.

const ENEMY_SCRIPT = preload("res://scripts/enemy.gd")
const PROGRESS_PATH := "user://progress.cfg"

var state := "menu"
var player
var hud
var audio
var enemies: Array = []
var projectiles: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var wave_index := -1
var wave_title := ""
var objective := "Defend the city gates"
var shards := 0
var elapsed := 0.0
var shake_strength := 0.0
var shake_time := 0.0
var boss_defeated := false
var level_complete := false
var screen_flash := 0.0
var highest_combo := 0
var current_combo := 0
var combo_timer := 0.0
var score := 0
var defeated_count := 0
var shield_blocks := 0
var shield_reflections := 0
var best_score := 0
var victories := 0

const WAVES := [
	{"trigger": 620.0, "title": "STREET PATROL", "units": ["trooper", "trooper", "gunner"]},
	{"trigger": 1320.0, "title": "AIR SUPPORT", "units": ["drone", "reaver", "trooper", "trooper"]},
	{"trigger": 2180.0, "title": "HEAVY RESISTANCE", "units": ["bulwark", "gunner", "elite", "elite"]},
	{"trigger": 3050.0, "title": "IRON SENTINEL", "units": ["sentinel", "reaver", "drone"]},
	{"trigger": 3760.0, "title": "THE RUIN COLOSSUS", "units": ["colossus"]}
]

func _ready() -> void:
	player = $Player
	hud = $HUD/Overlay
	audio = $AudioManager
	_load_progress()
	hud.game = self
	hud.player = player
	hud.action_pressed.connect(_on_hud_action_pressed)
	hud.action_released.connect(_on_hud_action_released)
	hud.axis_changed.connect(_on_hud_axis_changed)
	hud.ui_command.connect(_on_ui_command)
	player.attack_hit.connect(_on_player_attack_hit)
	player.projectile_requested.connect(_on_player_projectile)
	player.area_attack_requested.connect(_on_player_area_attack)
	player.player_died.connect(_on_player_died)
	player.mode_changed.connect(_on_mode_changed)
	if audio != null:
		audio.subtitle_requested.connect(hud.show_subtitle)
	player.is_active = false
	var follow_camera: Camera2D = player.get_node("Camera2D") as Camera2D
	follow_camera.enabled = true
	queue_redraw()

func start_game() -> void:
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	enemies.clear()
	projectiles.clear()
	effects.clear()
	wave_index = -1
	wave_title = ""
	objective = "Reach the broken city gate"
	shards = 0
	elapsed = 0.0
	boss_defeated = false
	level_complete = false
	current_combo = 0
	highest_combo = 0
	score = 0
	defeated_count = 0
	shield_blocks = 0
	shield_reflections = 0
	player.reset_player()
	player.position = Vector2(180, 560)
	state = "playing"
	hud.reset_overlays()
	if audio != null:
		audio.play_music()
		audio.play_sfx("start")
		audio.play_voice("opening")
	hud.queue_redraw()

## Frees active enemies and returns to the title screen without deleting progress.
func return_to_menu() -> void:
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	enemies.clear()
	projectiles.clear()
	effects.clear()
	wave_index = -1
	wave_title = ""
	state = "menu"
	player.is_active = false
	player.set_touch_axis(0.0)
	hud.reset_overlays()
	if audio != null:
		audio.stop_music()
	hud.queue_redraw()
	queue_redraw()

func progress_summary() -> String:
	return "LEVEL 1: THE FALL OF VALDORIA   ·   BEST SCORE %d   ·   VICTORIES %d" % [best_score, victories]

func _load_progress() -> void:
	var config := ConfigFile.new()
	if config.load(PROGRESS_PATH) != OK:
		return
	best_score = int(config.get_value("progress", "best_score", 0))
	victories = int(config.get_value("progress", "victories", 0))

func _save_progress() -> void:
	var config := ConfigFile.new()
	config.set_value("progress", "best_score", best_score)
	config.set_value("progress", "victories", victories)
	config.save(PROGRESS_PATH)

func _set_enemies_processing(enabled: bool) -> void:
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.set_process(enabled)

func toggle_pause() -> void:
	if state == "playing":
		state = "paused"
		player.is_active = false
		_set_enemies_processing(false)
	elif state == "paused":
		state = "playing"
		player.is_active = true
		_set_enemies_processing(true)
	else:
		return
	hud.queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
			if state == "playing" or state == "paused":
				toggle_pause()
		elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			if state == "menu":
				hud.menu_confirm()
			elif state == "defeat" or state == "victory":
				start_game()
		elif event.keycode == KEY_R and state == "paused":
			start_game()
		elif event.keycode == KEY_M and state == "paused":
			return_to_menu()



func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and state == "playing":
		toggle_pause()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if state == "playing" or state == "paused":
			toggle_pause()
		elif state == "menu":
			# Subpages consume Back and return to the title; only the root
			# title page exits the app.
			if hud == null or not hud.menu_back():
				get_tree().quit()

func _process(delta: float) -> void:
	if state != "playing":
		return
	elapsed += delta
	combo_timer = maxf(0.0, combo_timer - delta)
	if combo_timer <= 0.0:
		current_combo = 0
	shake_time = maxf(0.0, shake_time - delta)
	shake_strength = move_toward(shake_strength, 0.0, delta * 24.0)
	var camera: Camera2D = player.get_node("Camera2D") as Camera2D
	var shake_enabled := true
	if audio != null:
		shake_enabled = bool(audio.get_setting("screen_shake_enabled", true))
	if shake_enabled and shake_strength > 0.1:
		camera.offset = Vector2(randf_range(-shake_strength, shake_strength), randf_range(-shake_strength * 0.55, shake_strength * 0.55))
	else:
		camera.offset = Vector2.ZERO
	screen_flash = maxf(0.0, screen_flash - delta)
	_update_wave_logic()
	_update_projectiles(delta)
	_update_effects(delta)
	if player.position.x > 5010.0 and boss_defeated:
		complete_level()
	hud.queue_redraw()
	queue_redraw()

func _update_wave_logic() -> void:
	if wave_index + 1 >= WAVES.size():
		return
	var next_wave: Dictionary = WAVES[wave_index + 1]
	if player.position.x >= float(next_wave["trigger"]) and enemies.is_empty():
		wave_index += 1
		wave_title = str(next_wave["title"])
		var unit_list: Array = next_wave["units"]
		for i in range(unit_list.size()):
			var kind := str(unit_list[i])
			var spawn_x: float = float(player.position.x) + 360.0 + float(i) * 155.0
			var spawn_y := 560.0
			if kind == "drone":
				spawn_y = 430.0
			elif kind == "reaver":
				spawn_y = 330.0
			if kind == "colossus":
				spawn_x = minf(4700.0, maxf(player.position.x + 220.0, 3750.0))
				objective = "Defeat the Ruin Colossus"
			elif kind == "sentinel":
				objective = "Break the Iron Sentinel"
			else:
				objective = "Clear the enemy patrol"
			spawn_enemy(kind, minf(spawn_x, 5040.0), spawn_y, kind == "colossus")
		if audio != null:
			audio.play_sfx("wave")
			if wave_index == 0:
				audio.play_voice("patrol")
			elif str(next_wave["title"]) == "THE RUIN COLOSSUS":
				audio.play_voice("boss")
		hud.show_toast(wave_title)

func spawn_enemy(kind: String, spawn_x: float, spawn_y: float, boss_mode: bool = false) -> Node2D:
	var enemy = ENEMY_SCRIPT.new()
	enemy.configure(kind, player, boss_mode)
	enemy.position = Vector2(spawn_x, spawn_y)
	enemy.attack_player.connect(_on_enemy_attack_player)
	enemy.projectile_requested.connect(_on_enemy_projectile)
	enemy.defeated.connect(_on_enemy_defeated)
	add_child(enemy)
	enemies.append(enemy)
	return enemy

func _on_player_attack_hit(damage: int, reach: float, knockback: float) -> void:
	var landed := 0
	var vertical_limit := 230.0 if player.is_flying else 145.0
	for enemy in enemies.duplicate():
		if not is_instance_valid(enemy):
			continue
		var dx: float = enemy.global_position.x - player.global_position.x
		var dy: float = absf(enemy.global_position.y - player.global_position.y)
		if enemy.kind == "reaver":
			dy = absf((enemy.global_position.y - 52.0) - player.global_position.y)
		elif enemy.kind == "colossus":
			dy = absf((enemy.global_position.y - 80.0) - player.global_position.y)
		if dx * player.facing >= -16.0 and absf(dx) <= reach and dy < vertical_limit:
			enemy.take_damage(damage, knockback, player.facing)
			_spawn_effect(enemy.global_position + Vector2(0, -60), Color("#ffd27a"), 0.26, 12)
			landed += 1
	if landed > 0:
		current_combo += landed
		highest_combo = maxi(highest_combo, current_combo)
		combo_timer = 2.5
		score += damage * landed
		player.add_ultimate(4.0 * landed)
		shake_strength = maxf(shake_strength, 2.5 if damage < 35 else 5.0)
		if audio != null:
			audio.play_sfx("impact")

func _on_player_projectile(origin: Vector2, direction: float, damage: int, speed: float, projectile_kind: String, piercing: bool) -> void:
	projectiles.append({"position": origin, "direction": direction, "velocity": Vector2(direction * speed, 0.0), "damage": damage, "kind": projectile_kind, "team": "hero", "piercing": piercing, "ttl": 2.3, "hit_ids": []})
	_spawn_effect(origin, Color("#52f99b") if projectile_kind == "mystic_bolt" else Color("#91e6ff"), 0.16, 5)
	if audio != null:
		audio.play_sfx("bolt")

func _on_enemy_projectile(origin: Vector2, direction: float, damage: int, aim_offset: float = 0.0) -> void:
	var aim_vector: Vector2 = (player.global_position + Vector2(0, -55.0)) - origin
	if aim_vector.length_squared() < 0.01:
		aim_vector = Vector2(direction, 0.0)
	var speed := 330.0
	if aim_offset != 0.0:
		aim_vector = aim_vector.rotated(aim_offset)
		speed = 360.0
	var velocity: Vector2 = aim_vector.normalized() * speed
	var aim := signf(velocity.x) if absf(velocity.x) > 0.01 else direction
	projectiles.append({"position": origin, "direction": aim, "velocity": velocity, "damage": damage, "kind": "enemy_bolt", "team": "enemy", "piercing": false, "ttl": 2.2, "hit_ids": []})

func _on_player_area_attack(origin: Vector2, radius: float, damage: int) -> void:
	_spawn_effect(origin, Color("#55ff9e"), 0.48, 28)
	shake_strength = maxf(shake_strength, 7.0 if radius > 120.0 else 4.0)
	for enemy in enemies.duplicate():
		if not is_instance_valid(enemy):
			continue
		var offset: Vector2 = enemy.global_position - origin
		if enemy.kind == "reaver":
			offset.y = (enemy.global_position.y - 52.0) - origin.y
		var column: float = radius + (180.0 if enemy.kind == "reaver" or enemy.kind == "drone" else 95.0)
		# Ground blasts also catch hovering enemies within the column of the blast.
		if absf(offset.x) <= radius and absf(offset.y) <= column:
			var direction := signf(offset.x)
			if direction == 0.0:
				direction = player.facing
			enemy.take_damage(damage, 290.0, direction)
			player.add_ultimate(5.0)
	if audio != null:
		audio.play_sfx("blast")
		if player.last_attack == "special" or player.last_attack == "ultimate":
			audio.play_voice("special")

func _on_enemy_attack_player(damage: int, source_x: float, attack_radius: float) -> void:
	if absf(player.global_position.x - source_x) <= attack_radius and absf(player.global_position.y - 560.0) < 150.0:
		player.take_damage(damage, source_x)
		_spawn_effect(player.global_position + Vector2(0, -55), Color("#ff7955"), 0.2, 8)
		shake_strength = maxf(shake_strength, 5.0)
		if audio != null:
			audio.play_sfx("impact")

func _on_enemy_defeated(enemy: Node2D, reward: int, was_boss: bool) -> void:
	shards += reward
	score += reward * 10
	defeated_count += 1
	_spawn_effect(enemy.global_position + Vector2(0, -55), Color("#ffad59"), 0.55, 24 if was_boss else 12)
	if was_boss:
		boss_defeated = true
		objective = "The gate is open — reach the evacuation beacon"
		wave_title = "RUIN COLOSSUS DEFEATED"
		if audio != null:
			audio.play_sfx("boss_down")
		hud.show_toast("COLOSSUS DEFEATED")
	else:
		if audio != null:
			audio.play_sfx("enemy_down")
	enemies.erase(enemy)
	enemy.queue_free()

func _on_player_died() -> void:
	state = "defeat"
	objective = "The city has fallen"
	_set_enemies_processing(false)
	if audio != null:
		audio.play_sfx("defeat")
		audio.play_voice("defeat")
	hud.queue_redraw()

func _on_mode_changed(mode_name: String) -> void:
	if hud != null:
		hud.show_toast(mode_name + " MODE")
	if audio != null:
		audio.play_sfx("mode")

func _on_hud_action_pressed(action_name: String) -> void:
	if state == "playing":
		player.set_touch_action(action_name, true)

func _on_hud_action_released(action_name: String) -> void:
	if action_name == "shield" or action_name == "jump":
		player.set_touch_action(action_name, false)

func _on_hud_axis_changed(axis: float) -> void:
	player.set_touch_axis(axis)

func _on_ui_command(command: String) -> void:
	match command:
		"start", "retry":
			start_game()
		"resume":
			if state == "paused":
				toggle_pause()
		"pause":
			if state == "playing" or state == "paused":
				toggle_pause()
		"menu":
			return_to_menu()

func _update_projectiles(delta: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var projectile: Dictionary = projectiles[i]
		var pos: Vector2 = projectile["position"]
		pos += projectile["velocity"] * delta
		projectile["position"] = pos
		projectile["ttl"] = float(projectile["ttl"]) - delta
		var consumed := false
		if projectile["team"] == "hero":
			for enemy in enemies.duplicate():
				if not is_instance_valid(enemy):
					continue
				var target_point: Vector2 = enemy.global_position + (Vector2.ZERO if enemy.kind == "drone" else Vector2(0, -55.0))
				var hit_radius := 62.0 if enemy.kind == "colossus" else (88.0 if enemy.kind == "drone" else 42.0)
				if enemy.kind == "reaver":
					target_point = enemy.global_position + Vector2(0, -52.0)
					hit_radius = 54.0
				elif enemy.kind == "colossus":
					target_point = enemy.global_position + Vector2(0, -96.0)
					hit_radius = 84.0
				elif enemy.kind == "bulwark" or enemy.kind == "sentinel":
					hit_radius = 54.0
				if target_point.distance_to(pos) < hit_radius:
					var hit_ids: Array = projectile["hit_ids"]
					var enemy_id: int = enemy.get_instance_id()
					if not hit_ids.has(enemy_id):
						hit_ids.append(enemy_id)
						projectile["hit_ids"] = hit_ids
						var hit_damage := int(projectile["damage"])
						enemy.take_damage(hit_damage, 160.0, float(projectile["direction"]))
						if bool(projectile.get("reflected", false)):
							# A deflected fire bolt strikes with reduced damage and a bonus.
							_spawn_effect(pos, Color("#ffe08a"), 0.3, 14)
							player.add_ultimate(5.0)
							score += hit_damage
							add_shake(3.0)
							if audio != null:
								audio.play_sfx("impact")
						else:
							_spawn_effect(pos, Color("#65ffae"), 0.2, 8)
							player.add_ultimate(3.0)
						if not bool(projectile["piercing"]):
							consumed = true
							break
		else:
			var chest: Vector2 = player.global_position + Vector2(0, -55.0)
			var guard_reach := 46.0 if player.shield_active else 38.0
			if chest.distance_to(pos) < guard_reach:
				var incoming_damage := int(projectile["damage"])
				var reflected_damage: int = player.guard_projectile(incoming_damage, pos.x)
				if reflected_damage > 0:
					# The ward absorbs the fire bolt and hurls it back at reduced power.
					shield_blocks += 1
					shield_reflections += 1
					var incoming_velocity: Vector2 = projectile["velocity"]
					var back_dir := -incoming_velocity.normalized()
					if back_dir.length_squared() < 0.01:
						back_dir = Vector2(-player.facing, 0.0)
					projectile["position"] = pos
					projectile["velocity"] = back_dir * maxf(360.0, incoming_velocity.length() * 1.18)
					projectile["direction"] = signf(back_dir.x) if absf(back_dir.x) > 0.01 else -player.facing
					projectile["team"] = "hero"
					projectile["kind"] = "reflected_bolt"
					projectile["damage"] = reflected_damage
					projectile["ttl"] = 2.4
					projectile["hit_ids"] = []
					projectile["piercing"] = false
					projectile["reflected"] = true
					_spawn_effect(pos, player._glow_color(), 0.34, 16)
					add_shake(2.0)
					if hud != null:
						hud.show_toast("WARD REFLECT  -%d" % reflected_damage)
					if audio != null:
						audio.play_sfx("impact")
				else:
					player.take_damage(incoming_damage, pos.x)
					_spawn_effect(pos, Color("#ff7755"), 0.18, 7)
					consumed = true
		if consumed or float(projectile["ttl"]) <= 0.0 or absf(pos.x - player.global_position.x) > 1100.0:
			projectiles.remove_at(i)
		else:
			projectiles[i] = projectile

func _spawn_effect(pos: Vector2, color: Color, lifetime: float, strength: int) -> void:
	effects.append({"position": pos, "color": color, "ttl": lifetime, "life": lifetime, "strength": strength})

func _update_effects(delta: float) -> void:
	for i in range(effects.size() - 1, -1, -1):
		var effect: Dictionary = effects[i]
		effect["ttl"] = float(effect["ttl"]) - delta
		if float(effect["ttl"]) <= 0.0:
			effects.remove_at(i)
		else:
			effects[i] = effect

func add_shake(amount: float) -> void:
	shake_strength = maxf(shake_strength, amount)
	shake_time = 0.18

func complete_level() -> void:
	if level_complete:
		return
	level_complete = true
	state = "victory"
	player.is_active = false
	_set_enemies_processing(false)
	victories += 1
	if score > best_score:
		best_score = score
	_save_progress()
	if audio != null:
		audio.play_sfx("victory")
		audio.play_voice("victory")
	hud.queue_redraw()

func _draw() -> void:
	for projectile in projectiles:
		var pos: Vector2 = projectile["position"]
		var is_hero: bool = projectile["team"] == "hero"
		var reflected := bool(projectile.get("reflected", false))
		var color := Color("#55ff9d") if is_hero else Color("#ff684d")
		if reflected:
			color = Color("#ffe08a")
		var radius := 8.0 if projectile["kind"] == "arc_beam" else 5.0
		if reflected:
			radius = 6.5
		var trail := 34.0 if reflected else 24.0
		draw_line(pos - Vector2(float(projectile["direction"]) * trail, 0), pos, Color(color.r, color.g, color.b, 0.48), radius * 1.2)
		draw_circle(pos, radius, color)
		draw_circle(pos, radius * 2.1, Color(color.r, color.g, color.b, 0.20))
		if reflected:
			draw_arc(pos, radius * 2.5, 0.0, TAU, 18, Color(1.0, 0.96, 0.8, 0.85), 2.0, true)
			draw_line(pos - Vector2(float(projectile["direction"]) * (trail + 12.0), 0), pos, Color(1.0, 0.95, 0.78, 0.62), 2.0, true)
	for effect in effects:
		var pos: Vector2 = effect["position"]
		var ratio := float(effect["ttl"]) / float(effect["life"])
		var color: Color = effect["color"]
		var radius := (1.0 - ratio) * float(effect["strength"]) * 2.4 + 4.0
		draw_arc(pos, radius, 0.0, TAU, 28, Color(color.r, color.g, color.b, ratio), 3.0)
