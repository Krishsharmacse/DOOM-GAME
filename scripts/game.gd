extends Node2D
## Game state, multi-round sequencing, combat routing, hazards, supply pickups and progression.

const ENEMY_SCRIPT = preload("res://scripts/enemy.gd")
const PROGRESS_PATH := "user://progress.cfg"

const LEVELS := [
	{
		"id": "level_01",
		"round": 1,
		"title": "THE FALL OF VALDORIA",
		"background_theme": 0,
		"start_objective": "Reach the broken city gate",
		"clear_x": 5010.0,
		"final_boss": "colossus",
		"final_objective": "The gate is open — reach the evacuation beacon",
		"final_boss_toast": "RUIN COLOSSUS DEFEATED",
		"final_boss_defeated_title": "RUIN COLOSSUS DEFEATED",
		"mid_boss_objective": "",
		"mid_boss_toast": "",
		"mid_boss_defeated_title": "",
		"victory_heading": "VALDORIA ENDURES",
		"victory_detail": "The evacuation beacon is secure. The Iron Regent remains.",
		"victory_note": "",
		"defeat_heading": "THE CITY HAS FALLEN",
		"defeat_detail": "The Iron Regent has been overwhelmed. Rise again.",
		"defeat_objective": "The city has fallen",
		"hazards": false,
		"opening_voice": "opening",
		"victory_voice": "victory",
		"waves": [
			{"trigger": 620.0, "title": "STREET PATROL", "units": ["trooper", "trooper", "gunner"], "voice": "patrol"},
			{"trigger": 1320.0, "title": "AIR SUPPORT", "units": ["drone", "reaver", "trooper", "trooper"]},
			{"trigger": 2180.0, "title": "HEAVY RESISTANCE", "units": ["bulwark", "gunner", "elite", "elite"]},
			{"trigger": 3050.0, "title": "IRON SENTINEL", "units": ["sentinel", "reaver", "drone"]},
			{"trigger": 3760.0, "title": "THE RUIN COLOSSUS", "units": ["colossus"], "voice": "boss", "objective": "Defeat the Ruin Colossus"}
		]
	},
	{
		"id": "level_02",
		"round": 2,
		"title": "THE IRON FOUNDRY",
		"background_theme": 1,
		"start_objective": "Push into the Iron Foundry",
		"clear_x": 5010.0,
		"final_boss": "crimson_sovereign",
		"final_objective": "The Foundry is silent — reach the Rune Vault",
		"final_boss_toast": "THE CRIMSON SOVEREIGN FALLS",
		"final_boss_defeated_title": "THE CRIMSON SOVEREIGN FALLS",
		"mid_boss_objective": "Forge Sentinel destroyed — advance into the Sovereign's vault",
		"mid_boss_toast": "FORGE SENTINEL DESTROYED",
		"mid_boss_defeated_title": "FORGE SENTINEL DESTROYED",
		"victory_heading": "THE FOUNDRY FALLS",
		"victory_detail": "The Crimson Sovereign is cast down. The white-hot Rune-Key is claimed.",
		"victory_note": "The Forbidden Archive awaits — Round 3 is not yet forged.",
		"defeat_heading": "THE FOUNDRY CLAIMS YOU",
		"defeat_detail": "The Iron Regent has been overwhelmed. Rise again.",
		"defeat_objective": "The Foundry claims another",
		"hazards": true,
		"opening_voice": "foundry_opening",
		"victory_voice": "foundry_victory",
		"waves": [
			{"trigger": 560.0, "title": "SLAG PATROL", "units": ["trooper", "slag_trooper", "forge_gunner"], "voice": "foundry_patrol"},
			{"trigger": 1180.0, "title": "MOLTEN SKIES", "units": ["drone", "reaver", "magma_reaver", "slag_trooper"]},
			{"trigger": 1850.0, "title": "FOUNDRY GUARD", "units": ["bulwark", "forge_gunner", "elite", "slag_trooper"]},
			{"trigger": 2480.0, "title": "THE FORGE SENTINEL", "units": ["forge_sentinel"], "spawn_x": 3100.0, "voice": "forge_boss", "objective": "Break the Forge Sentinel"},
			{"trigger": 3680.0, "title": "THE CRIMSON SOVEREIGN", "units": ["crimson_sovereign"], "spawn_x": 4100.0, "voice": "sovereign", "objective": "Defeat the Crimson Sovereign"}
		]
	}
]

## HP / energy restored by the Supply Cache dropped after surviving a boss phase.
## One entry per transition: index 0 = entering phase 2, index 1 = entering phase 3.
const PHASE_SUPPLIES := {
	"colossus": [{"hp": 25, "energy": 35}],
	"forge_sentinel": [{"hp": 28, "energy": 40}, {"hp": 32, "energy": 45}],
	"crimson_sovereign": [{"hp": 30, "energy": 45}, {"hp": 35, "energy": 55}]
}

const BOSS_KINDS := ["colossus", "forge_sentinel", "crimson_sovereign"]

## Level 2 foundry steam vents.
const HAZARD_VENTS := [860.0, 1540.0, 2180.0, 4380.0]
const HAZARD_IDLE_TIME := 3.3
const HAZARD_WARN_TIME := 0.95
const HAZARD_ERUPT_TIME := 0.55
const HAZARD_DAMAGE := 12
const SUPPLY_TTL := 18.0
const SUPPLY_GRACE := 0.35
const SUPPLY_MAGNET_RANGE := 210.0
const SUPPLY_MAGNET_SPEED := 470.0
const SUPPLY_COLLECT_RADIUS := 46.0

var state := "menu"
var player
var hud
var audio
var enemies: Array = []
var projectiles: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var pickups: Array[Dictionary] = []
var hazards: Array[Dictionary] = []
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
var phase_supplies_dropped := 0
var phase_supplies_collected := 0
var supply_hp_restored := 0
var supply_energy_restored := 0.0
var best_score := 0
var victories := 0
var current_level_index := 0
var best_scores: Array[int] = [0, 0]
var cleared: Array[bool] = [false, false]
var _enemy_bolts_clear_requested := false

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
	_apply_background_theme(0)
	queue_redraw()

# ---------------------------------------------------------------------------
# Level helpers and progression
# ---------------------------------------------------------------------------

func level_count() -> int:
	return LEVELS.size()

func current_level() -> Dictionary:
	return LEVELS[clampi(current_level_index, 0, LEVELS.size() - 1)]

func has_next_level() -> bool:
	return current_level_index + 1 < LEVELS.size()

func progress_summary() -> String:
	var r1 := "ROUND 1  BEST %d%s" % [best_scores[0], "  CLEAR" if cleared[0] else ""]
	var r2 := "ROUND 2  BEST %d%s" % [best_scores[1], "  CLEAR" if cleared[1] else ""]
	return "%s   ·   %s   ·   WINS %d" % [r1, r2, victories]

func _load_progress() -> void:
	best_scores = [0, 0]
	cleared = [false, false]
	var config := ConfigFile.new()
	if config.load(PROGRESS_PATH) != OK:
		return
	best_score = int(config.get_value("progress", "best_score", 0))
	victories = int(config.get_value("progress", "victories", 0))
	best_scores[0] = int(config.get_value("progress", "level_1_best", best_score))
	best_scores[1] = int(config.get_value("progress", "level_2_best", 0))
	cleared[0] = bool(config.get_value("progress", "level_1_cleared", victories > 0))
	cleared[1] = bool(config.get_value("progress", "level_2_cleared", false))

func _save_progress() -> void:
	var config := ConfigFile.new()
	config.set_value("progress", "best_score", best_score)
	config.set_value("progress", "victories", victories)
	config.set_value("progress", "level_1_best", best_scores[0])
	config.set_value("progress", "level_2_best", best_scores[1])
	config.set_value("progress", "level_1_cleared", cleared[0])
	config.set_value("progress", "level_2_cleared", cleared[1])
	config.save(PROGRESS_PATH)

func _apply_background_theme(index: int) -> void:
	var background := get_node_or_null("Background")
	if background != null and background.has_method("set_theme"):
		background.set_theme(index)

# ---------------------------------------------------------------------------
# Start / menu / pause
# ---------------------------------------------------------------------------

func _clear_entities() -> void:
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	enemies.clear()
	projectiles.clear()
	effects.clear()
	pickups.clear()
	hazards.clear()
	_enemy_bolts_clear_requested = false

## Starts a round. Pass the level index (0 = Valdoria, 1 = Iron Foundry);
## omitting it restarts whichever round is currently selected.
func start_game(level_index: int = -1) -> void:
	if level_index >= 0:
		current_level_index = clampi(level_index, 0, LEVELS.size() - 1)
	var config := current_level()
	_clear_entities()
	wave_index = -1
	wave_title = ""
	objective = str(config["start_objective"])
	shards = 0
	elapsed = 0.0
	boss_defeated = false
	level_complete = false
	current_combo = 0
	highest_combo = 0
	combo_timer = 0.0
	score = 0
	defeated_count = 0
	shield_blocks = 0
	shield_reflections = 0
	phase_supplies_dropped = 0
	phase_supplies_collected = 0
	supply_hp_restored = 0
	supply_energy_restored = 0.0
	shake_strength = 0.0
	screen_flash = 0.0
	_setup_hazards(config)
	_apply_background_theme(int(config["background_theme"]))
	player.reset_player()
	player.position = Vector2(180, 560)
	state = "playing"
	hud.reset_overlays()
	if audio != null:
		audio.play_music()
		audio.play_sfx("start")
		var opening := str(config.get("opening_voice", ""))
		if opening != "":
			audio.play_voice(opening)
	hud.queue_redraw()
	queue_redraw()

## Frees active enemies and returns to the title screen without deleting progress.
func return_to_menu() -> void:
	_clear_entities()
	wave_index = -1
	wave_title = ""
	current_level_index = 0
	state = "menu"
	player.is_active = false
	player.set_touch_axis(0.0)
	_apply_background_theme(0)
	hud.reset_overlays()
	if audio != null:
		audio.stop_music()
	hud.queue_redraw()
	queue_redraw()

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
			elif state == "victory":
				if has_next_level():
					start_game(current_level_index + 1)
				else:
					start_game()
			elif state == "defeat":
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

# ---------------------------------------------------------------------------
# Main loop
# ---------------------------------------------------------------------------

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
	_update_hazards(delta)
	_update_pickups(delta)
	_update_projectiles(delta)
	_update_effects(delta)
	var clear_x := float(current_level()["clear_x"])
	if player.position.x > clear_x and boss_defeated:
		complete_level()
	hud.queue_redraw()
	queue_redraw()

# ---------------------------------------------------------------------------
# Waves and spawning
# ---------------------------------------------------------------------------

func _is_boss_kind(enemy_kind: String) -> bool:
	return BOSS_KINDS.has(enemy_kind)

func _update_wave_logic() -> void:
	var waves: Array = current_level()["waves"]
	if wave_index + 1 >= waves.size():
		return
	var next_wave: Dictionary = waves[wave_index + 1]
	if player.position.x >= float(next_wave["trigger"]) and enemies.is_empty():
		wave_index += 1
		wave_title = str(next_wave["title"])
		objective = str(next_wave.get("objective", "Clear the enemy patrol"))
		var unit_list: Array = next_wave["units"]
		var has_spawn_x := next_wave.has("spawn_x")
		for i in range(unit_list.size()):
			var kind := str(unit_list[i])
			var spawn_x: float = float(player.position.x) + 360.0 + float(i) * 155.0
			var spawn_y := 560.0
			if kind == "drone":
				spawn_y = 430.0
			elif kind == "reaver" or kind == "magma_reaver":
				spawn_y = 330.0
			var is_boss := _is_boss_kind(kind)
			if is_boss:
				if has_spawn_x:
					spawn_x = float(next_wave["spawn_x"])
				elif kind == "colossus":
					spawn_x = minf(4700.0, maxf(float(player.position.x) + 220.0, 3750.0))
				spawn_y = 560.0
			spawn_enemy(kind, minf(spawn_x, 5040.0), spawn_y, is_boss)
		if audio != null:
			audio.play_sfx("wave")
			var voice_key := str(next_wave.get("voice", ""))
			if voice_key != "":
				audio.play_voice(voice_key)
		hud.show_toast(wave_title)

func spawn_enemy(kind: String, spawn_x: float, spawn_y: float, boss_mode: bool = false) -> Node2D:
	var enemy = ENEMY_SCRIPT.new()
	enemy.configure(kind, player, boss_mode)
	enemy.position = Vector2(spawn_x, spawn_y)
	enemy.attack_player.connect(_on_enemy_attack_player)
	enemy.projectile_requested.connect(_on_enemy_projectile)
	enemy.defeated.connect(_on_enemy_defeated)
	enemy.phase_changed.connect(_on_enemy_phase_changed.bind(enemy))
	enemy.summon_requested.connect(_on_enemy_summon_requested.bind(enemy))
	add_child(enemy)
	enemies.append(enemy)
	return enemy

# ---------------------------------------------------------------------------
# Boss phase supplies
# ---------------------------------------------------------------------------

func _on_enemy_phase_changed(new_phase: int, boss_kind: String, enemy: Node2D) -> void:
	if not is_instance_valid(enemy):
		return
	var table: Array = PHASE_SUPPLIES.get(boss_kind, [])
	var supply_index := new_phase - 2
	if supply_index >= 0 and supply_index < table.size():
		var supply: Dictionary = table[supply_index]
		_spawn_supply_cache(int(supply["hp"]), float(supply["energy"]))
		phase_supplies_dropped += 1
	var boss_pos: Vector2 = enemy.global_position + Vector2(0.0, -120.0)
	_spawn_effect(boss_pos, enemy.boss_bar_color(), 0.8, 38)
	_spawn_effect(boss_pos, Color("#fff2d8"), 0.45, 22)
	add_shake(7.0)
	screen_flash = 0.32
	if audio != null:
		audio.play_sfx("phase")
	if hud != null:
		var phase_name := str(enemy.boss_phase_name())
		hud.show_toast("PHASE %d: %s — SUPPLY DROP" % [new_phase, phase_name])

func _spawn_supply_cache(hp_amount: int, energy_amount: float) -> void:
	var spawn_x := clampf(player.position.x + player.facing * 125.0, 90.0, 5110.0)
	var pickup := {
		"position": Vector2(spawn_x, 522.0),
		"hp": hp_amount,
		"energy": energy_amount,
		"ttl": SUPPLY_TTL,
		"life": SUPPLY_TTL,
		"age": 0.0
	}
	pickups.append(pickup)
	_spawn_effect(Vector2(spawn_x, 532.0), Color("#7bffc2"), 0.5, 22)
	_spawn_effect(Vector2(spawn_x, 532.0), Color("#57d6ff"), 0.36, 12)

func _update_pickups(delta: float) -> void:
	for i in range(pickups.size() - 1, -1, -1):
		var pickup: Dictionary = pickups[i]
		pickup["age"] = float(pickup["age"]) + delta
		pickup["ttl"] = float(pickup["ttl"]) - delta
		var pos: Vector2 = pickup["position"]
		var chest: Vector2 = player.global_position + Vector2(0.0, -55.0)
		if float(pickup["age"]) >= SUPPLY_GRACE and chest.distance_to(pos) < SUPPLY_MAGNET_RANGE:
			pos = pos.move_toward(chest, SUPPLY_MAGNET_SPEED * delta)
			pickup["position"] = pos
		if pos.distance_to(chest) <= SUPPLY_COLLECT_RADIUS:
			_collect_pickup(pickup)
			pickups.remove_at(i)
		elif float(pickup["ttl"]) <= 0.0:
			_spawn_effect(pos, Color("#9dffca"), 0.3, 10)
			pickups.remove_at(i)
		else:
			pickups[i] = pickup

func _collect_pickup(pickup: Dictionary) -> void:
	var hp_gain: int = player.heal(int(pickup["hp"]))
	var energy_gain: float = player.restore_energy(float(pickup["energy"]))
	phase_supplies_collected += 1
	supply_hp_restored += hp_gain
	supply_energy_restored += energy_gain
	var center: Vector2 = player.global_position + Vector2(0.0, -55.0)
	_spawn_effect(center, Color("#7bffc2"), 0.6, 28)
	_spawn_effect(center, Color("#57d6ff"), 0.42, 20)
	if audio != null:
		audio.play_sfx("supply")
	if hud != null:
		var parts := PackedStringArray()
		if hp_gain > 0:
			parts.append("+%d HP" % hp_gain)
		var energy_int := int(round(energy_gain))
		if energy_int > 0:
			parts.append("+%d ENERGY" % energy_int)
		if parts.is_empty():
			hud.show_toast("SUPPLY CACHE  ·  HP & ENERGY FULL")
		else:
			hud.show_toast("SUPPLY CACHE  ·  " + "  ".join(parts))

# ---------------------------------------------------------------------------
# Summons
# ---------------------------------------------------------------------------

func _on_enemy_summon_requested(kind: String, relative_offset: float, source: Node2D) -> void:
	if not is_instance_valid(source) or state != "playing":
		return
	var spawn_x := clampf(source.global_position.x + relative_offset, 120.0, 4900.0)
	if absf(spawn_x - player.position.x) < 90.0:
		spawn_x = clampf(player.position.x + (130.0 if spawn_x >= player.position.x else -130.0), 120.0, 4900.0)
	var add = spawn_enemy(kind, spawn_x, 560.0, false)
	add.summoned = true
	add.facing = signf(player.position.x - spawn_x) if absf(player.position.x - spawn_x) > 1.0 else 1.0
	_spawn_effect(Vector2(spawn_x, 500.0), Color("#ff4258"), 0.5, 20)
	_spawn_effect(Vector2(spawn_x, 500.0), Color("#ffd8a0"), 0.32, 10)

func _dismiss_summoned_adds() -> void:
	for enemy in enemies.duplicate():
		if is_instance_valid(enemy) and enemy.summoned:
			_spawn_effect(enemy.global_position + Vector2(0.0, -55.0), Color("#ff5a4a"), 0.45, 18)
			enemies.erase(enemy)
			enemy.queue_free()

func _request_enemy_bolt_clear() -> void:
	_enemy_bolts_clear_requested = true

# ---------------------------------------------------------------------------
# Player attacks
# ---------------------------------------------------------------------------

func _on_player_attack_hit(damage: int, reach: float, knockback: float) -> void:
	var landed := 0
	var vertical_limit := 230.0 if player.is_flying else 145.0
	for enemy in enemies.duplicate():
		if not is_instance_valid(enemy):
			continue
		var dx: float = enemy.global_position.x - player.global_position.x
		var dy: float = absf((enemy.global_position.y - enemy.melee_center_offset()) - player.global_position.y)
		if dx * player.facing >= -16.0 and absf(dx) <= reach and dy < vertical_limit:
			var hit_pos: Vector2 = enemy.global_position + Vector2(0.0, -60.0)
			enemy.take_damage(damage, knockback, player.facing)
			_spawn_effect(hit_pos, Color("#ffd27a"), 0.26, 12)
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
		var offset: Vector2 = (enemy.global_position - Vector2(0.0, enemy.melee_center_offset())) - origin
		var column: float = radius + (180.0 if enemy.is_air_unit() else 95.0)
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
	if state != "playing":
		return
	if absf(player.global_position.x - source_x) <= attack_radius and absf(player.global_position.y - 560.0) < 150.0:
		player.take_damage(damage, source_x)
		_spawn_effect(player.global_position + Vector2(0, -55), Color("#ff7955"), 0.2, 8)
		shake_strength = maxf(shake_strength, 5.0)
		if audio != null:
			audio.play_sfx("impact")

func _on_enemy_defeated(enemy: Node2D, reward: int, was_boss: bool) -> void:
	if not is_instance_valid(enemy):
		return
	shards += reward
	score += reward * 10
	defeated_count += 1
	var enemy_kind := str(enemy.kind)
	var death_pos := enemy.global_position + Vector2(0, -55)
	_spawn_effect(death_pos, Color("#ffad59"), 0.55, 24 if was_boss else 12)
	var config := current_level()
	if was_boss:
		_spawn_effect(death_pos, Color("#fff0c8"), 0.75, 36)
		add_shake(9.0 if enemy_kind == str(config["final_boss"]) else 7.0)
		if audio != null:
			audio.play_sfx("boss_down")
		if enemy_kind == str(config["final_boss"]):
			boss_defeated = true
			objective = str(config["final_objective"])
			wave_title = str(config["final_boss_defeated_title"])
			hud.show_toast(str(config["final_boss_toast"]))
			_dismiss_summoned_adds()
			_request_enemy_bolt_clear()
		else:
			objective = str(config["mid_boss_objective"])
			wave_title = str(config["mid_boss_defeated_title"])
			hud.show_toast(str(config["mid_boss_toast"]))
			_request_enemy_bolt_clear()
	else:
		if audio != null:
			audio.play_sfx("enemy_down")
	enemies.erase(enemy)
	enemy.queue_free()

func _on_player_died() -> void:
	state = "defeat"
	objective = str(current_level()["defeat_objective"])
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
		"start":
			start_game(0)
		"stage2":
			start_game(1)
		"retry":
			start_game(current_level_index)
		"next":
			if has_next_level():
				start_game(current_level_index + 1)
		"resume":
			if state == "paused":
				toggle_pause()
		"pause":
			if state == "playing" or state == "paused":
				toggle_pause()
		"menu":
			return_to_menu()

# ---------------------------------------------------------------------------
# Foundry hazards
# ---------------------------------------------------------------------------

func _setup_hazards(config: Dictionary) -> void:
	hazards.clear()
	if not bool(config.get("hazards", false)):
		return
	for i in range(HAZARD_VENTS.size()):
		hazards.append({
			"x": float(HAZARD_VENTS[i]),
			"state": "idle",
			"timer": 1.3 + float(i) * 0.85,
			"hit": false
		})

func _update_hazards(delta: float) -> void:
	for hazard in hazards:
		hazard["timer"] = float(hazard["timer"]) - delta
		var hstate := str(hazard["state"])
		if hstate == "idle":
			if float(hazard["timer"]) <= 0.0:
				hazard["state"] = "warn"
				hazard["timer"] = HAZARD_WARN_TIME
		elif hstate == "warn":
			if float(hazard["timer"]) <= 0.0:
				hazard["state"] = "erupt"
				hazard["timer"] = HAZARD_ERUPT_TIME
				hazard["hit"] = false
				var vent_x := float(hazard["x"])
				_spawn_effect(Vector2(vent_x, 540.0), Color("#ffae42"), 0.4, 18)
				add_shake(3.0)
				if audio != null:
					audio.play_sfx("blast")
		else:
			if not bool(hazard["hit"]) and absf(player.position.x - float(hazard["x"])) <= 52.0 and player.position.y > 470.0:
				hazard["hit"] = true
				player.take_damage(HAZARD_DAMAGE, float(hazard["x"]))
				_spawn_effect(player.global_position + Vector2(0.0, -55.0), Color("#ff9640"), 0.25, 10)
				add_shake(5.0)
				if audio != null:
					audio.play_sfx("impact")
			if float(hazard["timer"]) <= 0.0:
				hazard["state"] = "idle"
				hazard["timer"] = HAZARD_IDLE_TIME

# ---------------------------------------------------------------------------
# Projectiles
# ---------------------------------------------------------------------------

func _update_projectiles(delta: float) -> void:
	if _enemy_bolts_clear_requested:
		for i in range(projectiles.size() - 1, -1, -1):
			if str(projectiles[i]["team"]) == "enemy":
				projectiles.remove_at(i)
		_enemy_bolts_clear_requested = false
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
				var target_point: Vector2 = enemy.projectile_target()
				var hit_radius: float = enemy.projectile_radius()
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
		elif _enemy_bolts_clear_requested:
			# A boss just fell; its remaining shots fizzle instead of landing.
			consumed = true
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

# ---------------------------------------------------------------------------
# Effects, shake and completion
# ---------------------------------------------------------------------------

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
	if current_level_index >= 0 and current_level_index < best_scores.size():
		if score > best_scores[current_level_index]:
			best_scores[current_level_index] = score
		cleared[current_level_index] = true
	_save_progress()
	if audio != null:
		audio.play_sfx("victory")
		var voice_key := str(current_level().get("victory_voice", "victory"))
		if voice_key != "":
			audio.play_voice(voice_key)
	hud.queue_redraw()

# ---------------------------------------------------------------------------
# World-space drawing: hazards, supply caches, projectiles and effects
# ---------------------------------------------------------------------------

func _draw_hazards() -> void:
	for hazard in hazards:
		var x := float(hazard["x"])
		var hstate := str(hazard["state"])
		var timer := float(hazard["timer"])
		# Grate and vent collar in the floor.
		draw_rect(Rect2(x - 42.0, 548.0, 84.0, 12.0), Color("#2a1c18"))
		draw_rect(Rect2(x - 32.0, 544.0, 64.0, 6.0), Color("#4e2b1d"))
		for slot in range(-2, 3):
			var slot_col := Color(1.0, 0.48, 0.16, 0.36 + 0.14 * sin(elapsed * 4.0 + float(slot)))
			draw_rect(Rect2(x + float(slot) * 12.0 - 3.0, 546.0, 6.0, 4.0), slot_col)
		if hstate == "warn":
			var charge := 1.0 - clampf(timer / HAZARD_WARN_TIME, 0.0, 1.0)
			var glow := Color(1.0, 0.46, 0.12, 0.35 + 0.45 * charge)
			draw_circle(Vector2(x, 548.0), 14.0 + 24.0 * charge, Color(1.0, 0.42, 0.10, 0.18 + 0.22 * charge))
			draw_arc(Vector2(x, 554.0), 30.0 + 8.0 * charge, PI, TAU, 18, glow, 3.0, true)
			for spark in range(4):
				var rise := fmod(elapsed * 2.3 + float(spark) * 0.27, 1.0)
				draw_circle(Vector2(x - 18.0 + float(spark) * 12.0 + sin(elapsed * 10.0 + float(spark)) * 5.0, 542.0 - rise * 54.0), 2.2, Color(1.0, 0.66, 0.28, 0.75 * (1.0 - rise)))
		elif hstate == "erupt":
			var elapsed_erupt := 1.0 - clampf(timer / HAZARD_ERUPT_TIME, 0.0, 1.0)
			var envelope := clampf(elapsed_erupt * 5.0, 0.0, 1.0) * clampf((1.0 - elapsed_erupt) * 4.0, 0.0, 1.0)
			var height := 42.0 + 124.0 * envelope
			var flicker := 0.86 + 0.14 * sin(elapsed * 26.0)
			draw_circle(Vector2(x, 520.0), 64.0, Color(1.0, 0.40, 0.08, 0.16))
			draw_colored_polygon(PackedVector2Array([
				Vector2(x - 30.0, 550.0), Vector2(x - 22.0, 550.0 - height * 0.55), Vector2(x - 6.0, 550.0 - height),
				Vector2(x + 8.0, 550.0 - height * 0.86), Vector2(x + 24.0, 550.0 - height * 0.42), Vector2(x + 32.0, 550.0)
			]), Color(1.0, 0.42, 0.10, 0.85 * flicker))
			draw_colored_polygon(PackedVector2Array([
				Vector2(x - 15.0, 550.0), Vector2(x - 8.0, 550.0 - height * 0.58), Vector2(x, 550.0 - height * 0.92),
				Vector2(x + 8.0, 550.0 - height * 0.60), Vector2(x + 14.0, 550.0)
			]), Color(1.0, 0.86, 0.52, 0.86 * flicker))
			for ember in range(5):
				var e_rise := fmod(elapsed * 2.9 + float(ember) * 0.21, 1.0)
				draw_circle(Vector2(x - 24.0 + float(ember) * 12.0, 530.0 - e_rise * (height + 24.0)), 2.6, Color(1.0, 0.74, 0.32, 0.8 * (1.0 - e_rise)))

func _draw_pickups() -> void:
	for pickup in pickups:
		var base_pos: Vector2 = pickup["position"]
		var pos := base_pos + Vector2(0.0, sin(elapsed * 4.5 + base_pos.x * 0.02) * 6.0)
		var alpha := 1.0
		var ttl := float(pickup["ttl"])
		if ttl < 4.0:
			alpha = 0.45 + 0.55 * absf(sin(elapsed * 10.0))
		var life_ratio := clampf(ttl / float(pickup["life"]), 0.0, 1.0)
		var hp_col := Color(0.42, 0.95, 0.64, alpha)
		var energy_col := Color(0.36, 0.84, 1.0, alpha)
		draw_circle(pos, 38.0, Color(0.34, 0.92, 0.66, 0.10 * alpha))
		draw_circle(pos, 24.0, Color(0.32, 0.82, 1.0, 0.08 * alpha))
		draw_arc(pos, 28.0 + 2.0 * sin(elapsed * 5.0), 0.0, TAU, 26, Color(0.64, 1.0, 0.84, 0.72 * alpha), 2.5, true)
		# Supply crate body.
		draw_rect(Rect2(pos.x - 24.0, pos.y - 18.0, 48.0, 36.0), Color(0.06, 0.11, 0.13, 0.96 * alpha))
		draw_rect(Rect2(pos.x - 24.0, pos.y - 18.0, 48.0, 36.0), Color(0.72, 0.94, 0.86, 0.88 * alpha), false, 2.0)
		draw_line(Vector2(pos.x, pos.y - 16.0), Vector2(pos.x, pos.y + 16.0), Color(0.52, 0.72, 0.68, 0.55 * alpha), 1.5)
		# HP plus sign on the left half.
		draw_rect(Rect2(pos.x - 18.0, pos.y - 4.0, 16.0, 7.0), hp_col)
		draw_rect(Rect2(pos.x - 13.5, pos.y - 9.0, 7.0, 17.0), hp_col)
		# Energy bolt on the right half.
		draw_colored_polygon(PackedVector2Array([
			Vector2(pos.x + 8.0, pos.y - 11.0), Vector2(pos.x + 18.0, pos.y - 11.0), Vector2(pos.x + 13.0, pos.y - 2.0),
			Vector2(pos.x + 20.0, pos.y - 2.0), Vector2(pos.x + 6.0, pos.y + 12.0), Vector2(pos.x + 10.0, pos.y + 2.0),
			Vector2(pos.x + 4.0, pos.y + 2.0)
		]), energy_col)
		# Time-left ring.
		draw_arc(pos, 32.0, -PI * 0.5, -PI * 0.5 + TAU * life_ratio, 26, Color(1.0, 0.86, 0.5, 0.8 * alpha), 2.5, true)
		# Downward marker so the drop reads from a distance.
		var bob_marker := sin(elapsed * 7.0) * 3.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(pos.x - 8.0, pos.y - 46.0 + bob_marker), Vector2(pos.x + 8.0, pos.y - 46.0 + bob_marker), Vector2(pos.x, pos.y - 35.0 + bob_marker)
		]), Color(1.0, 0.92, 0.66, 0.9 * alpha))

func _draw() -> void:
	_draw_hazards()
	_draw_pickups()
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
