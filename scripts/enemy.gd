extends Node2D
## Lightweight enemy state machine. Visuals are procedural and original.

signal attack_player(damage: int, source_x: float, attack_radius: float)
signal projectile_requested(origin: Vector2, direction: float, damage: int, aim_offset: float)
signal defeated(enemy: Node2D, reward: int, was_boss: bool)
signal health_changed(current: int, maximum: int)
signal phase_changed(phase: int, boss_kind: String)
signal summon_requested(kind: String, relative_offset: float)

const BOSS_PHASE_THRESHOLDS := {
	"colossus": [0.45],
	"forge_sentinel": [0.66, 0.30],
	"crimson_sovereign": [0.70, 0.36]
}
const BOSS_DISPLAY_NAMES := {
	"colossus": "RUIN COLOSSUS",
	"forge_sentinel": "FORGE SENTINEL",
	"crimson_sovereign": "THE CRIMSON SOVEREIGN"
}
const BOSS_PHASE_NAMES := {
	"colossus": ["STONE TYRANT", "UNBOUND FURY"],
	"forge_sentinel": ["COLD FURNACE", "OVERPRESSURE", "MELTDOWN"],
	"crimson_sovereign": ["CRIMSON COURT", "SOVEREIGN'S COMMAND", "FINAL DECREE"]
}
const CRIMSON_CYCLES := {
	1: ["fan", "beam", "rush"],
	2: ["fan", "beam", "rush", "fan"],
	3: ["fan", "rush", "beam", "fan", "rush"]
}

var kind := "trooper"
var target: Node2D
var boss_mode := false
var health := 55
var max_health := 55
var speed := 92.0
var attack_damage := 10
var attack_range := 78.0
var attack_cooldown := 0.8
var attack_timer := 0.65
var telegraph_timer := 0.0
var hurt_timer := 0.0
var facing := -1.0
var elapsed := 0.0
var state := "approach"
var telegraph_kind := "strike"
var defeated_flag := false
var hover_origin_y := 435.0
var hover_y := 430.0
var burst_left := 0
var burst_timer := 0.0
var burst_shot := 0
var charge_dir := 1.0
var charge_timer := 0.0
var charge_hit := false
var stagger_timer := 0.0
var phase := 1
var phase2 := false
var transition_lock := 0.0
var attack_index := 0
var laser_timer := 0.0
var beam_length := 440.0
var beam_damage := 24
var charge_speed := 540.0
var charge_duration := 0.7
var fan_count := 5
var summoned := false

func configure(enemy_kind: String, hero: Node2D, is_boss: bool = false) -> void:
	kind = enemy_kind
	target = hero
	boss_mode = is_boss
	stagger_timer = 0.0
	phase = 1
	phase2 = false
	transition_lock = 0.0
	attack_index = 0
	laser_timer = 0.0
	burst_left = 0
	burst_timer = 0.0
	burst_shot = 0
	charge_hit = false
	telegraph_kind = "strike"
	telegraph_timer = 0.0
	state = "approach"
	hurt_timer = 0.0
	elapsed = 0.0
	summoned = false
	match kind:
		"trooper":
			health = 55
			speed = 92.0
			attack_damage = 10
			attack_range = 80.0
			attack_cooldown = 1.15
		"drone":
			health = 42
			speed = 115.0
			attack_damage = 12
			attack_range = 520.0
			attack_cooldown = 1.75
		"gunner":
			health = 95
			speed = 74.0
			attack_damage = 11
			attack_range = 560.0
			attack_cooldown = 2.2
		"bulwark":
			health = 160
			speed = 48.0
			attack_damage = 24
			attack_range = 116.0
			attack_cooldown = 2.0
		"elite":
			health = 112
			speed = 118.0
			attack_damage = 14
			attack_range = 94.0
			attack_cooldown = 1.35
		"sentinel":
			health = 300
			speed = 54.0
			attack_damage = 28
			attack_range = 125.0
			attack_cooldown = 2.4
		"reaver":
			health = 125
			speed = 150.0
			attack_damage = 13
			attack_range = 560.0
			attack_cooldown = 1.85
		"colossus":
			health = 540
			speed = 65.0
			attack_damage = 28
			attack_range = 220.0
			attack_cooldown = 1.9
		"slag_trooper":
			health = 68
			speed = 102.0
			attack_damage = 12
			attack_range = 82.0
			attack_cooldown = 1.1
		"forge_gunner":
			health = 100
			speed = 78.0
			attack_damage = 12
			attack_range = 560.0
			attack_cooldown = 2.0
		"magma_reaver":
			health = 140
			speed = 158.0
			attack_damage = 14
			attack_range = 560.0
			attack_cooldown = 1.7
		"crimson_guard":
			health = 105
			speed = 114.0
			attack_damage = 13
			attack_range = 94.0
			attack_cooldown = 1.3
		"forge_sentinel":
			health = 640
			speed = 74.0
			attack_damage = 24
			attack_range = 150.0
			attack_cooldown = 1.7
		"crimson_sovereign":
			health = 860
			speed = 92.0
			attack_damage = 22
			attack_range = 190.0
			attack_cooldown = 1.55
	max_health = health
	attack_timer = 0.65
	hover_origin_y = 430.0
	hover_y = 330.0 if is_air_unit() and kind != "drone" else 430.0
	health_changed.emit(health, max_health)
	queue_redraw()

func is_air_unit() -> bool:
	return kind == "drone" or kind == "reaver" or kind == "magma_reaver"

func is_crimson_unit() -> bool:
	return kind == "crimson_guard" or kind == "crimson_sovereign"

func melee_center_offset() -> float:
	match kind:
		"reaver", "magma_reaver":
			return 52.0
		"colossus":
			return 80.0
		"forge_sentinel":
			return 100.0
		"crimson_sovereign":
			return 92.0
		"drone":
			return 0.0
	return 58.0

func projectile_target() -> Vector2:
	match kind:
		"drone":
			return global_position
		"reaver", "magma_reaver":
			return global_position + Vector2(0.0, -52.0)
		"colossus":
			return global_position + Vector2(0.0, -96.0)
		"forge_sentinel":
			return global_position + Vector2(0.0, -118.0)
		"crimson_sovereign":
			return global_position + Vector2(0.0, -102.0)
	return global_position + Vector2(0.0, -55.0)

func projectile_radius() -> float:
	match kind:
		"drone":
			return 88.0
		"colossus":
			return 84.0
		"reaver", "magma_reaver":
			return 54.0
		"bulwark", "sentinel":
			return 54.0
		"forge_sentinel":
			return 98.0
		"crimson_sovereign":
			return 74.0
	return 42.0

func phase_thresholds() -> Array:
	return BOSS_PHASE_THRESHOLDS.get(kind, [])

func boss_display_name() -> String:
	return str(BOSS_DISPLAY_NAMES.get(kind, "BOSS"))

func boss_phase_name() -> String:
	var names: Array = BOSS_PHASE_NAMES.get(kind, [])
	var idx := clampi(phase - 1, 0, maxi(0, names.size() - 1))
	if names.is_empty():
		return ""
	return str(names[idx])

func boss_bar_color() -> Color:
	match kind:
		"colossus":
			return Color("#ff4d6d") if phase2 else Color("#a76cff")
		"forge_sentinel":
			if phase >= 3:
				return Color("#ffdf6b")
			if phase == 2:
				return Color("#ffad42")
			return Color("#ff7a2f")
		"crimson_sovereign":
			if phase >= 3:
				return Color("#ffcf5c")
			if phase == 2:
				return Color("#ff5b36")
			return Color("#ff3654")
	return Color("#a76cff")

func hud_title() -> String:
	var total := phase_thresholds().size() + 1
	if total <= 1:
		return boss_display_name()
	return "%s  ·  PHASE %d/%d  ·  %s" % [boss_display_name(), phase, total, boss_phase_name()]

func _process(delta: float) -> void:
	if defeated_flag or not is_instance_valid(target):
		return
	elapsed += delta
	attack_timer = maxf(0.0, attack_timer - delta)
	hurt_timer = maxf(0.0, hurt_timer - delta)
	transition_lock = maxf(0.0, transition_lock - delta)
	if boss_mode:
		_check_boss_phase()
	var dx := target.global_position.x - global_position.x
	# Facing is locked while dashing or firing a beam so the attack keeps its aim.
	if state != "charging" and state != "laser" and absf(dx) > 1.0:
		facing = signf(dx)
	match kind:
		"drone":
			_process_drone(delta, dx)
		"reaver", "magma_reaver":
			_process_reaver(delta, dx)
		"gunner", "forge_gunner":
			_process_gunner(delta, dx)
		"sentinel":
			_process_sentinel(delta, dx)
		"forge_sentinel":
			_process_forge_sentinel(delta, dx)
		"crimson_sovereign":
			_process_crimson_sovereign(delta, dx)
		_:
			_process_ground_enemy(delta, dx)
	queue_redraw()

func _check_boss_phase() -> void:
	if transition_lock > 0.0:
		return
	var thresholds: Array = phase_thresholds()
	if phase - 1 >= thresholds.size():
		return
	if health <= int(float(max_health) * float(thresholds[phase - 1])):
		if kind == "colossus":
			_enter_phase2()
		elif kind == "forge_sentinel" or kind == "crimson_sovereign":
			_enter_next_phase()

func _enter_phase2() -> void:
	# Legacy Ruin Colossus transition (45 % health): extra shots, faster movement.
	phase = 2
	phase2 = true
	transition_lock = 0.8
	speed = 84.0
	attack_cooldown = 1.45
	state = "recover"
	telegraph_kind = "slam"
	for off in [-0.45, 0.0, 0.45]:
		projectile_requested.emit(global_position + Vector2(0.0, -150.0), facing, 14, float(off))
	phase_changed.emit(phase, kind)

func _enter_recover(duration: float) -> void:
	state = "recover"
	stagger_timer = duration
	telegraph_kind = ""
	telegraph_timer = 0.0

func _enter_next_phase() -> void:
	phase += 1
	phase2 = phase >= 2
	transition_lock = 0.9
	state = "recover"
	stagger_timer = 0.85
	attack_timer = maxf(attack_timer, 0.9)
	telegraph_kind = ""
	telegraph_timer = 0.0
	charge_hit = false
	if kind == "forge_sentinel":
		speed = 74.0 + float(phase - 1) * 12.0
		attack_cooldown = 1.7 - float(phase - 1) * 0.2
		global_position.x = clampf(global_position.x - facing * 50.0, 100.0, 4860.0)
	elif kind == "crimson_sovereign":
		speed = 92.0 + float(phase - 1) * 18.0
		attack_cooldown = 1.55 - float(phase - 1) * 0.25
		if phase == 2:
			summon_requested.emit("crimson_guard", -150.0)
			summon_requested.emit("crimson_guard", 170.0)
		elif phase == 3:
			summon_requested.emit("crimson_guard", 160.0)
	phase_changed.emit(phase, kind)

func _process_forge_sentinel(delta: float, dx: float) -> void:
	var dist := absf(dx)
	global_position.y = 560.0
	match state:
		"windup":
			telegraph_timer -= delta
			if telegraph_timer <= 0.0:
				_forge_release()
		"charging":
			charge_timer -= delta
			global_position.x += charge_dir * charge_speed * delta
			global_position.x = clampf(global_position.x, 80.0, 4900.0)
			if not charge_hit and absf(target.global_position.x - global_position.x) < 82.0 and absf(target.global_position.y - 560.0) < 160.0:
				charge_hit = true
				attack_player.emit(attack_damage + 4, global_position.x, 94.0)
				_enter_recover(0.95)
			elif charge_timer <= 0.0:
				_enter_recover(0.95)
		"laser":
			laser_timer -= delta
			if laser_timer <= 0.0:
				_enter_recover(0.7)
		"recover":
			stagger_timer = maxf(0.0, stagger_timer - delta)
			if stagger_timer <= 0.0 and transition_lock <= 0.0:
				state = "approach"
		_:
			if dist > 350.0:
				global_position.x += signf(dx) * speed * delta
			elif dist < 190.0:
				global_position.x -= signf(dx) * speed * 0.8 * delta
			if attack_timer <= 0.0 and transition_lock <= 0.0:
				_forge_start_attack()
	global_position.x = clampf(global_position.x, 80.0, 4900.0)

func _forge_start_attack() -> void:
	state = "windup"
	attack_timer = attack_cooldown
	match attack_index % 3:
		0:
			telegraph_kind = "jet_charge"
			telegraph_timer = 0.62
			charge_speed = 560.0
		1:
			telegraph_kind = "volley"
			telegraph_timer = 0.55
		_:
			telegraph_kind = "laser"
			telegraph_timer = 0.72
			beam_length = 450.0 + float(phase - 1) * 55.0
			beam_damage = attack_damage - 2
	attack_index += 1

func _forge_release() -> void:
	match telegraph_kind:
		"jet_charge":
			state = "charging"
			charge_timer = 0.7
			charge_speed = 560.0
			charge_dir = signf(target.global_position.x - global_position.x)
			if charge_dir == 0.0:
				charge_dir = facing
			facing = charge_dir
			charge_hit = false
		"volley":
			var shots := 5 if phase < 3 else 7
			for i in range(shots):
				var off := lerpf(-0.44, 0.44, float(i) / float(maxi(1, shots - 1)))
				projectile_requested.emit(global_position + Vector2(facing * 46.0, -146.0), facing, attack_damage - 8, off)
			_enter_recover(0.55)
		"laser":
			state = "laser"
			laser_timer = 0.62
			var half := beam_length * 0.5
			var source_x := global_position.x + facing * (54.0 + half)
			attack_player.emit(beam_damage, source_x, half + 14.0)

func _process_crimson_sovereign(delta: float, dx: float) -> void:
	var dist := absf(dx)
	global_position.y = 560.0
	match state:
		"windup":
			telegraph_timer -= delta
			if telegraph_timer <= 0.0:
				_crimson_release()
		"charging":
			charge_timer -= delta
			global_position.x += charge_dir * charge_speed * delta
			global_position.x = clampf(global_position.x, 80.0, 4820.0)
			if not charge_hit and absf(target.global_position.x - global_position.x) < 70.0 and absf(target.global_position.y - 560.0) < 160.0:
				charge_hit = true
				attack_player.emit(attack_damage + 8, global_position.x, 86.0)
				_enter_recover(0.9)
			elif charge_timer <= 0.0:
				_enter_recover(0.9)
		"laser":
			laser_timer -= delta
			if laser_timer <= 0.0:
				_enter_recover(0.65)
		"recover":
			stagger_timer = maxf(0.0, stagger_timer - delta)
			if stagger_timer <= 0.0 and transition_lock <= 0.0:
				state = "approach"
		_:
			if dist > 430.0:
				global_position.x += signf(dx) * speed * delta
			elif dist < 240.0:
				global_position.x -= signf(dx) * speed * 0.9 * delta
			if attack_timer <= 0.0 and transition_lock <= 0.0:
				_crimson_start_attack()
	global_position.x = clampf(global_position.x, 80.0, 4820.0)

func _crimson_start_attack() -> void:
	var cycle: Array = CRIMSON_CYCLES.get(clampi(phase, 1, 3), CRIMSON_CYCLES[1])
	var pattern := str(cycle[attack_index % cycle.size()])
	attack_index += 1
	state = "windup"
	attack_timer = attack_cooldown
	match pattern:
		"fan":
			telegraph_kind = "fan"
			telegraph_timer = 0.50 - 0.05 * float(phase - 1)
			fan_count = 7 if phase >= 2 else 5
		"beam":
			telegraph_kind = "beam"
			telegraph_timer = 0.72 - 0.06 * float(phase - 1)
			beam_length = 500.0 + 45.0 * float(phase - 1)
			beam_damage = attack_damage + 6
		_:
			telegraph_kind = "rush"
			telegraph_timer = 0.42 - 0.03 * float(phase - 1)
			charge_speed = 760.0 + 55.0 * float(phase - 1)
			charge_duration = 0.44

func _crimson_release() -> void:
	match telegraph_kind:
		"fan":
			for i in range(fan_count):
				var off := lerpf(-0.44, 0.44, float(i) / float(maxi(1, fan_count - 1)))
				projectile_requested.emit(global_position + Vector2(facing * 54.0, -124.0), facing, attack_damage - 6, off)
			_enter_recover(0.45)
		"beam":
			state = "laser"
			laser_timer = 0.58
			var half := beam_length * 0.5
			var source_x := global_position.x + facing * (58.0 + half)
			attack_player.emit(beam_damage, source_x, half + 14.0)
		_:
			state = "charging"
			charge_timer = charge_duration
			charge_dir = signf(target.global_position.x - global_position.x)
			if charge_dir == 0.0:
				charge_dir = facing
			facing = charge_dir
			charge_hit = false

func _process_drone(delta: float, dx: float) -> void:
	global_position.y = hover_origin_y + sin(elapsed * 2.2) * 17.0
	if absf(dx) > 270.0:
		global_position.x += signf(dx) * speed * delta
	elif absf(dx) < 175.0:
		global_position.x -= signf(dx) * speed * 0.7 * delta
	if absf(dx) < 620.0 and attack_timer <= 0.0 and state != "windup":
		state = "windup"
		telegraph_timer = 0.46
		attack_timer = attack_cooldown
	if state == "windup":
		telegraph_timer -= delta
		if telegraph_timer <= 0.0:
			state = "recover"
			projectile_requested.emit(global_position + Vector2(facing * 22.0, 0.0), facing, attack_damage, 0.0)
	elif state == "recover" and attack_timer < attack_cooldown - 0.55:
		state = "approach"

func _process_reaver(delta: float, dx: float) -> void:
	var dist := absf(dx)
	var target_y := clampf(target.global_position.y - 110.0, 230.0, 470.0)
	hover_y = move_toward(hover_y, target_y, speed * 0.7 * delta)
	global_position.y = hover_y + sin(elapsed * 2.6) * 14.0
	var sway := sin(elapsed * 2.1) * 20.0
	if dist > 330.0 + sway:
		global_position.x += signf(dx) * speed * delta
	elif dist < 190.0:
		global_position.x -= signf(dx) * speed * 0.8 * delta
	global_position.x = clampf(global_position.x, 90.0, 5050.0)
	if state == "windup":
		telegraph_timer -= delta
		if telegraph_timer <= 0.0:
			state = "recover"
			for off in [-0.26, 0.0, 0.26]:
				projectile_requested.emit(global_position + Vector2(facing * 24.0, 0.0), facing, attack_damage, float(off))
	elif state == "recover" and attack_timer < attack_cooldown - 0.5:
		state = "approach"
	elif state != "windup" and dist < 640.0 and attack_timer <= 0.0:
		state = "windup"
		telegraph_timer = 0.45
		telegraph_kind = "spread"
		attack_timer = attack_cooldown

func _burst_fire_shot() -> void:
	var offsets := [-0.08, 0.0, 0.08]
	var off: float = float(offsets[burst_shot % 3])
	burst_shot += 1
	projectile_requested.emit(global_position + Vector2(facing * 28.0, -58.0), facing, attack_damage, off)

func _process_gunner(delta: float, dx: float) -> void:
	var dist := absf(dx)
	if dist < 240.0:
		global_position.x -= signf(dx) * speed * delta
	elif dist > 440.0:
		global_position.x += signf(dx) * speed * delta
	if state == "windup":
		telegraph_timer -= delta
		if telegraph_timer <= 0.0:
			state = "recover"
			_burst_fire_shot()
			burst_left = 2
			burst_timer = 0.14
	elif state == "recover":
		if burst_left > 0:
			burst_timer -= delta
			if burst_timer <= 0.0:
				_burst_fire_shot()
				burst_left -= 1
				burst_timer = 0.14
		elif attack_timer < attack_cooldown - 0.4:
			state = "approach"
	elif dist < 600.0 and attack_timer <= 0.0:
		state = "windup"
		telegraph_timer = 0.5
		telegraph_kind = "burst"
		attack_timer = attack_cooldown
		burst_left = 0
		burst_shot = 0
	global_position.x = clampf(global_position.x, 80.0, 5020.0)
	global_position.y = 560.0

func _process_sentinel(delta: float, dx: float) -> void:
	var dist := absf(dx)
	if state == "windup":
		telegraph_timer -= delta
		if telegraph_timer <= 0.0:
			if telegraph_kind == "charge":
				state = "charging"
				charge_timer = 0.42
				charge_dir = signf(dx) if dist > 4.0 else facing
				charge_hit = false
			else:
				state = "recover"
				stagger_timer = 0.65
				if dist <= attack_range + 36.0:
					attack_player.emit(attack_damage, global_position.x, attack_range + 12.0)
	elif state == "charging":
		charge_timer -= delta
		global_position.x += charge_dir * 380.0 * delta
		global_position.x = clampf(global_position.x, 80.0, 5020.0)
		if not charge_hit and absf(target.global_position.x - global_position.x) < 78.0 and absf(target.global_position.y - global_position.y) < 160.0:
			charge_hit = true
			attack_player.emit(attack_damage + 4, global_position.x, 96.0)
			state = "recover"
			stagger_timer = 0.95
		elif charge_timer <= 0.0:
			state = "recover"
			stagger_timer = 0.95
	elif state == "recover":
		stagger_timer = maxf(0.0, stagger_timer - delta)
		if stagger_timer <= 0.0 and (attack_timer <= 0.0 or attack_timer < attack_cooldown - 0.85):
			state = "approach"
	else:
		if dist > 96.0:
			global_position.x += signf(dx) * speed * delta
		if attack_timer <= 0.0:
			if dist > 250.0 and dist < 480.0:
				state = "windup"
				telegraph_timer = 0.5
				telegraph_kind = "charge"
				attack_timer = attack_cooldown
			elif dist <= attack_range + 10.0:
				state = "windup"
				telegraph_timer = 0.52
				telegraph_kind = "slam"
				attack_timer = attack_cooldown
	global_position.x = clampf(global_position.x, 80.0, 5020.0)
	global_position.y = 560.0

func _process_ground_enemy(delta: float, dx: float) -> void:
	var distance := absf(dx)
	if state == "windup":
		telegraph_timer -= delta
		if telegraph_timer <= 0.0:
			state = "recover"
			var radius := attack_range
			if boss_mode and telegraph_kind == "shockwave":
				radius = 285.0 if phase2 else 255.0
				attack_player.emit(attack_damage + (12 if health < max_health * 0.33 else 0) + (6 if phase2 else 0), global_position.x, radius)
			elif distance <= radius + 35.0:
				attack_player.emit(attack_damage + (6 if phase2 and boss_mode else 0), global_position.x, radius)
	elif state == "recover":
		if attack_timer <= attack_cooldown - (0.32 if phase2 else 0.45):
			state = "approach"
	else:
		var stop_distance := attack_range * 0.72
		if distance > stop_distance:
			global_position.x += signf(dx) * speed * delta
		if attack_timer <= 0.0 and distance <= attack_range + (70.0 if boss_mode else 18.0):
			state = "windup"
			telegraph_timer = 0.48 if phase2 else (0.62 if boss_mode else 0.38)
			if boss_mode:
				telegraph_kind = "shockwave" if int(elapsed * (1.0 if phase2 else 0.7)) % 3 == 0 else "slam"
			else:
				telegraph_kind = "strike"
			attack_timer = attack_cooldown
	global_position.y = 560.0

func take_damage(amount: int, knockback: float, direction: float) -> void:
	if defeated_flag:
		return
	var applied := amount
	if kind == "bulwark" and state != "recover":
		applied = maxi(1, int(round(float(amount) * 0.75)))
	if kind == "elite" or kind == "crimson_guard":
		if facing == -signf(direction) and state != "windup":
			applied = maxi(1, int(round(float(applied) * 0.35)))
	if kind == "sentinel" and state != "recover":
		if facing == -signf(direction):
			applied = maxi(1, int(round(float(applied) * 0.35)))
		elif facing == signf(direction):
			applied = maxi(1, int(round(float(applied) * 1.25)))
	if kind == "colossus" and boss_mode and phase2:
		applied = maxi(1, int(round(float(applied) * 0.9)))
	health = maxi(0, health - applied)
	hurt_timer = 0.15
	if kind == "sentinel":
		if state == "windup" or state == "charging":
			state = "recover"
			stagger_timer = maxf(stagger_timer, 0.7)
		if health <= 0:
			state = "dead"
	elif kind == "forge_sentinel" or kind == "crimson_sovereign":
		# The foundry bosses keep their attack state when struck; only death ends it.
		if health <= 0:
			state = "dead"
	else:
		state = "recover" if health > 0 else "dead"
	if not boss_mode:
		if kind == "sentinel":
			global_position.x += direction * minf(knockback * 0.04, 12.0)
		else:
			global_position.x += direction * minf(knockback * 0.10, 30.0)
	health_changed.emit(health, max_health)
	if health <= 0:
		defeated_flag = true
		defeated.emit(self, _reward_value(), boss_mode)
	queue_redraw()

func _reward_value() -> int:
	if boss_mode:
		match kind:
			"forge_sentinel":
				return 110
			"crimson_sovereign":
				return 160
		return 80
	match kind:
		"bulwark":
			return 18
		"elite", "crimson_guard":
			return 16
		"sentinel":
			return 32
		"reaver":
			return 22
		"magma_reaver":
			return 24
		"forge_gunner":
			return 17
		"slag_trooper":
			return 13
		"gunner":
			return 15
		"drone":
			return 12
	return 10

func _draw() -> void:
	var flash := hurt_timer > 0.0
	var accent := Color("#f06b3a")
	if kind == "drone":
		accent = Color("#63d4ff")
	elif kind == "gunner":
		accent = Color("#ff9d4d")
	elif kind == "forge_gunner":
		accent = Color("#ff8a3a")
	elif kind == "slag_trooper":
		accent = Color("#ff7b33")
	elif kind == "elite":
		accent = Color("#d4a75c")
	elif kind == "crimson_guard":
		accent = Color("#ff405c")
	elif kind == "sentinel":
		accent = Color("#ff5470")
	elif kind == "reaver":
		accent = Color("#c06bff")
	elif kind == "magma_reaver":
		accent = Color("#ff5638")
	elif kind == "forge_sentinel":
		accent = boss_bar_color()
	elif kind == "crimson_sovereign":
		accent = boss_bar_color()
	elif kind == "colossus":
		accent = Color("#ff4d6d") if phase2 else Color("#8d5be8")
	elif boss_mode:
		accent = Color("#8d5be8")
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))
	match kind:
		"drone":
			_draw_drone(flash, accent)
		"reaver", "magma_reaver":
			_draw_reaver(flash, accent)
		"gunner", "forge_gunner":
			_draw_gunner(flash, accent)
		"sentinel":
			_draw_sentinel(flash, accent)
		"forge_sentinel":
			_draw_forge_sentinel(flash, accent)
		"crimson_sovereign":
			_draw_crimson_sovereign(flash, accent)
		"colossus":
			_draw_colossus(flash, accent)
		"bulwark":
			_draw_brute(flash, accent)
		"elite", "crimson_guard":
			_draw_elite(flash, accent)
		_:
			_draw_trooper(flash, accent)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_telegraph_and_bar(accent)

func _draw_world_bar(accent: Color, bar_w: float, bar_y: float) -> void:
	draw_rect(Rect2(Vector2(-bar_w / 2.0, bar_y), Vector2(bar_w, 6)), Color("#172027"))
	draw_rect(Rect2(Vector2(-bar_w / 2.0, bar_y), Vector2(bar_w * float(health) / float(max_health), 6)), accent)
	for threshold in phase_thresholds():
		var tx := -bar_w / 2.0 + bar_w * float(threshold)
		draw_line(Vector2(tx, bar_y - 2.0), Vector2(tx, bar_y + 8.0), Color(0.06, 0.08, 0.1, 0.9), 2.0)

func _draw_telegraph_and_bar(accent: Color) -> void:
	if kind == "forge_sentinel":
		_draw_forge_telegraph(accent)
		_draw_world_bar(accent, 128.0, -254.0)
		return
	if kind == "crimson_sovereign":
		_draw_crimson_telegraph(accent)
		_draw_world_bar(accent, 128.0, -236.0)
		return
	var s := facing
	if state == "windup":
		var radius := attack_range
		if boss_mode and telegraph_kind == "shockwave":
			radius = 285.0 if phase2 else 255.0
		var col := Color(1.0, 0.28, 0.13, 0.8)
		if telegraph_kind == "charge":
			col = Color(1.0, 0.36, 0.5, 0.85)
			var reach := 380.0 * 0.42
			draw_line(Vector2(s * 30.0, -66.0), Vector2(s * (30.0 + reach), -66.0), Color(col.r, col.g, col.b, 0.45), 5.0, true)
			draw_line(Vector2(s * 30.0, -58.0), Vector2(s * (30.0 + reach), -58.0), col, 2.5, true)
		elif telegraph_kind == "slam" or telegraph_kind == "burst" or telegraph_kind == "spread" or boss_mode:
			var cone := radius * 0.54
			if telegraph_kind == "burst" or telegraph_kind == "spread":
				cone = clampf(radius * 0.24, 64.0, 130.0)
			draw_arc(Vector2(s * 14.0, -68.0), 16.0 + 2.5 * sin(elapsed * 20.0), 0.0, TAU, 18, col, 3.0, true)
			draw_arc(Vector2(0.0, -4.0), cone, -PI * 0.18 if s > 0.0 else PI - PI * 0.18, PI * 0.18 if s > 0.0 else PI + PI * 0.18, 22, col, 4.0, true)
		else:
			var a0 := -PI * 0.18 if s > 0.0 else PI - PI * 0.18
			var a1 := PI * 0.18 if s > 0.0 else PI + PI * 0.18
			draw_arc(Vector2(0.0, -4.0), radius * 0.54, a0, a1, 22, col, 4.0, true)
			draw_circle(Vector2(s * 36.0, -80.0), 5.0, col)
	elif state == "charging":
		for i in range(3):
			var x := -30.0 - float(i) * 24.0
			draw_line(Vector2(x, -92.0), Vector2(x - 30.0, -92.0), Color(1.0, 0.4, 0.52, 0.55 - 0.15 * float(i)), 4.0, true)
			draw_line(Vector2(x, -30.0), Vector2(x - 24.0, -30.0), Color(1.0, 0.4, 0.52, 0.4 - 0.1 * float(i)), 3.0, true)
			draw_line(Vector2(x, -62.0), Vector2(x - 34.0, -62.0), Color(1.0, 0.4, 0.52, 0.65 - 0.16 * float(i)), 5.0, true)
	if health < max_health or boss_mode:
		var bar_w := 110.0 if boss_mode else (64.0 if kind == "sentinel" else 52.0)
		var bar_y := -236.0 if boss_mode else (-186.0 if kind == "sentinel" else (-150.0 if kind == "reaver" else (-140.0 if kind == "bulwark" else (-104.0 if kind == "drone" else -122.0))))
		draw_rect(Rect2(Vector2(-bar_w / 2.0, bar_y), Vector2(bar_w, 6)), Color("#172027"))
		draw_rect(Rect2(Vector2(-bar_w / 2.0, bar_y), Vector2(bar_w * float(health) / float(max_health), 6)), accent)

func _walk_swing(rate: float = 9.0) -> float:
	if state == "windup" or state == "charging":
		return 0.0
	return sin(elapsed * rate)

func _draw_trooper(flash: bool, accent: Color) -> void:
	var is_slag := kind == "slag_trooper"
	var steel := Color("#eef4f6") if flash else (Color("#4b3530") if is_slag else Color("#687781"))
	var dark := Color("#1d1514") if is_slag else Color("#26333b")
	var bob := sin(elapsed * 7.0) * 1.4
	var step := _walk_swing() * 6.0
	var wind := 1.0 if state == "windup" else 0.0
	# Legs.
	draw_line(Vector2(-9, -36), Vector2(-10 + step, -6), dark, 10.0, true)
	draw_line(Vector2(9, -36), Vector2(10 - step, -6), dark, 10.0, true)
	draw_rect(Rect2(-18 + step, -8, 14, 7), steel.darkened(0.35))
	draw_rect(Rect2(3 - step, -8, 14, 7), steel.darkened(0.35))
	# Torso.
	draw_colored_polygon(PackedVector2Array([Vector2(-20, -86 + bob), Vector2(20, -86 + bob), Vector2(16, -32 + bob), Vector2(-16, -32 + bob)]), steel)
	draw_colored_polygon(PackedVector2Array([Vector2(-14, -78 + bob), Vector2(14, -78 + bob), Vector2(12, -46 + bob), Vector2(-12, -46 + bob)]), dark)
	draw_circle(Vector2(0, -60 + bob), 5.0, accent)
	# Backpack.
	draw_rect(Rect2(-27, -80 + bob, 9, 30), dark.lightened(0.12))
	# Helmet.
	draw_colored_polygon(PackedVector2Array([Vector2(-16, -88 + bob), Vector2(-11, -108 + bob), Vector2(11, -108 + bob), Vector2(16, -88 + bob), Vector2(12, -76 + bob), Vector2(-12, -76 + bob)]), steel)
	draw_line(Vector2(-7, -94 + bob), Vector2(12, -94 + bob), accent, 5.0, true)
	# Arm + shock baton.
	var hand := Vector2(32, -58 + bob - wind * 30.0)
	draw_line(Vector2(14, -78 + bob), hand, steel, 9.0, true)
	var tip := hand + Vector2(28, -8.0 - wind * 20.0 + (1.0 - wind) * 6.0)
	draw_line(hand, tip, Color("#a9b6bd"), 5.0, true)
	draw_line(tip, tip + Vector2(14, -6.0 - wind * 16.0), accent, 4.0, true)
	if is_slag:
		# Molten seams bleeding through fire-baked plating.
		draw_line(Vector2(-10, -80 + bob), Vector2(-4, -70 + bob), accent, 2.2, true)
		draw_line(Vector2(-4, -70 + bob), Vector2(-9, -58 + bob), accent, 2.2, true)
		draw_line(Vector2(13, -82 + bob), Vector2(9, -68 + bob), accent, 2.0, true)
		draw_circle(Vector2(0, -44 + bob), 4.0 + 1.2 * sin(elapsed * 8.0), Color(accent.r, accent.g, accent.b, 0.65))

func _draw_drone(flash: bool, accent: Color) -> void:
	var steel := Color("#eef4f6") if flash else Color("#5d707c")
	var dark := Color("#1f2c34")
	var tilt := sin(elapsed * 2.2) * 0.12
	draw_set_transform(Vector2.ZERO, tilt, Vector2(facing, 1.0))
	# Rotor arms and spinning blades.
	var spin := absf(sin(elapsed * 34.0))
	for side in [-1.0, 1.0]:
		var sf: float = float(side)
		draw_line(Vector2(sf * 16.0, -14.0), Vector2(sf * 44.0, -26.0), dark, 5.0, true)
		draw_line(Vector2(sf * 44.0 - 16.0 * (0.4 + 0.6 * spin), -27.0), Vector2(sf * 44.0 + 16.0 * (0.4 + 0.6 * spin), -27.0), Color("#98b4c4"), 3.0, true)
		draw_circle(Vector2(sf * 44.0, -26.0), 4.5, steel)
	# Hull.
	draw_colored_polygon(PackedVector2Array([Vector2(-32, -8), Vector2(-20, -26), Vector2(16, -28), Vector2(34, -10), Vector2(26, 14), Vector2(-22, 15)]), dark)
	draw_colored_polygon(PackedVector2Array([Vector2(-18, -9), Vector2(-8, -20), Vector2(16, -19), Vector2(24, -4), Vector2(-14, 6)]), steel)
	# Eye lens.
	var pulse := 0.7 + 0.3 * sin(elapsed * 9.0)
	draw_circle(Vector2(10.0, -6.0), 8.0, Color(accent.r, accent.g, accent.b, 0.3))
	draw_circle(Vector2(10.0, -6.0), 5.0 * pulse + 1.0, accent)
	draw_circle(Vector2(11.0, -7.0), 2.0, Color("#ffffff"))
	# Underside gun and thruster glow.
	draw_line(Vector2(4.0, 12.0), Vector2(22.0, 16.0), steel, 4.0, true)
	draw_circle(Vector2(0.0, 20.0), 5.0, Color(accent.r, accent.g, accent.b, 0.45))
	draw_circle(Vector2(0.0, 20.0), 2.5, accent)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))
	if state == "windup":
		var charge := 1.0 - clampf(telegraph_timer / 0.46, 0.0, 1.0)
		draw_circle(Vector2(26.0, 8.0), 4.0 + 6.0 * charge, Color(accent.r, accent.g, accent.b, 0.55))

func _draw_reaver(flash: bool, accent: Color) -> void:
	var is_magma := kind == "magma_reaver"
	var steel := Color("#f3ecff") if flash else (Color("#6b2c26") if is_magma else Color("#4a3a63"))
	var dark := Color("#25100f") if is_magma else Color("#1e1730")
	var flap := sin(elapsed * 11.0)
	var wy := -58.0
	# Wings.
	var wing_up := -42.0 - 22.0 * flap
	var wing_low := 6.0 - 8.0 * flap
	for side in [-1.0, 1.0]:
		var sf: float = float(side)
		draw_colored_polygon(PackedVector2Array([
			Vector2(sf * 10.0, wy - 6.0), Vector2(sf * 44.0, wy + wing_up * 0.7),
			Vector2(sf * 78.0, wy + wing_up), Vector2(sf * 62.0, wy + wing_low * 0.4),
			Vector2(sf * 74.0, wy + wing_low), Vector2(sf * 34.0, wy + 12.0)
		]), Color(accent.r, accent.g, accent.b, 0.28))
		draw_polyline(PackedVector2Array([
			Vector2(sf * 10.0, wy - 6.0), Vector2(sf * 44.0, wy + wing_up * 0.7),
			Vector2(sf * 78.0, wy + wing_up), Vector2(sf * 62.0, wy + wing_low * 0.4)
		]), accent, 2.5, true)
		draw_line(Vector2(sf * 14.0, wy), Vector2(sf * 62.0, wy + wing_low), Color(accent.r, accent.g, accent.b, 0.6), 2.0, true)
	# Body.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-16, wy - 12), Vector2(6, wy - 24), Vector2(26, wy - 10),
		Vector2(22, wy + 12), Vector2(4, wy + 28), Vector2(-14, wy + 16), Vector2(-24, wy + 2)
	]), steel)
	draw_colored_polygon(PackedVector2Array([Vector2(-8, wy - 8), Vector2(8, wy - 14), Vector2(18, wy - 4), Vector2(4, wy + 10), Vector2(-10, wy + 6)]), dark)
	# Horned head + eye.
	draw_line(Vector2(12.0, wy - 18.0), Vector2(26.0, wy - 34.0), steel, 4.0, true)
	draw_line(Vector2(4.0, wy - 20.0), Vector2(10.0, wy - 36.0), steel, 3.0, true)
	draw_circle(Vector2(12.0, wy - 8.0), 6.5, Color(accent.r, accent.g, accent.b, 0.32))
	draw_circle(Vector2(12.0, wy - 8.0), 4.0, accent)
	draw_circle(Vector2(13.0, wy - 9.0), 1.6, Color("#ffffff"))
	# Talons / tail.
	var charge := 1.0 - clampf(telegraph_timer / 0.45, 0.0, 1.0) if state == "windup" else 0.0
	for side in [-1.0, 1.0]:
		var sf2: float = float(side)
		draw_line(Vector2(sf2 * 8.0, wy + 22.0), Vector2(sf2 * 12.0, wy + 36.0 + 3.0 * flap), accent, 3.0, true)
	draw_line(Vector2(-18.0, wy + 10.0), Vector2(-42.0, wy + 24.0 + 6.0 * flap), steel, 3.5, true)
	if charge > 0.0:
		draw_circle(Vector2(26.0, wy - 2.0), 5.0 + 10.0 * charge, Color(accent.r, accent.g, accent.b, 0.5))
		draw_circle(Vector2(26.0, wy - 2.0), 2.5 + 4.0 * charge, Color("#ffffff"))
	if is_magma:
		# Venting cinders trail from the wings and tail.
		for k in range(3):
			var puff := fmod(elapsed * 1.7 + float(k) * 0.37, 1.0)
			draw_circle(Vector2(-28.0 - float(k) * 12.0, wy + 12.0 - puff * 24.0), 5.0 * (1.0 - puff) + 1.0, Color(1.0, 0.45, 0.16, 0.5 * (1.0 - puff)))
		draw_circle(Vector2(6.0, wy + 2.0), 6.0 + 1.5 * sin(elapsed * 7.0), Color(1.0, 0.52, 0.18, 0.35))

func _draw_gunner(flash: bool, accent: Color) -> void:
	var is_forge := kind == "forge_gunner"
	var steel := Color("#ffe9d6") if flash else (Color("#4a3d38") if is_forge else Color("#6b6f78"))
	var dark := Color("#1c1618") if is_forge else Color("#2b2e36")
	var bob := sin(elapsed * 6.0) * 1.2
	var step := _walk_swing(8.0) * 4.0
	var recoil := 0.0
	if state == "recover":
		recoil = 4.0
	# Legs.
	draw_line(Vector2(-10, -42), Vector2(-11 + step, -8), dark, 11.0, true)
	draw_line(Vector2(10, -42), Vector2(11 - step, -8), dark, 11.0, true)
	draw_rect(Rect2(-20 + step, -8, 16, 8), dark.lightened(0.18))
	draw_rect(Rect2(3 - step, -8, 16, 8), dark.lightened(0.18))
	# Torso + ammo bandolier.
	draw_colored_polygon(PackedVector2Array([Vector2(-22, -96 + bob), Vector2(22, -96 + bob), Vector2(18, -38 + bob), Vector2(-18, -38 + bob)]), steel)
	draw_colored_polygon(PackedVector2Array([Vector2(-16, -86 + bob), Vector2(16, -86 + bob), Vector2(14, -52 + bob), Vector2(-14, -52 + bob)]), dark)
	draw_line(Vector2(-15, -88 + bob), Vector2(14, -46 + bob), accent, 4.0, true)
	for i in range(4):
		draw_circle(Vector2(-9 + float(i) * 7.0, -80 + bob + float(i) * 9.0), 2.4, Color("#ffd27a"))
	# Backpack.
	draw_rect(Rect2(-32, -90 + bob, 12, 36), dark)
	draw_line(Vector2(-30, -84 + bob), Vector2(-22, -84 + bob), accent, 2.5, true)
	# Helmet with long visor.
	draw_colored_polygon(PackedVector2Array([Vector2(-17, -96 + bob), Vector2(-12, -118 + bob), Vector2(12, -118 + bob), Vector2(19, -98 + bob), Vector2(14, -84 + bob), Vector2(-12, -84 + bob)]), steel)
	draw_line(Vector2(-6, -103 + bob), Vector2(17, -101 + bob), accent, 5.0, true)
	draw_line(Vector2(0, -118 + bob), Vector2(-3, -130 + bob), accent, 2.5, true)
	# Heavy rifle.
	var gx := -recoil
	var gy := bob
	draw_rect(Rect2(2 + gx, -72 + gy, 50, 9), Color("#39434b"))
	draw_rect(Rect2(42 + gx, -70 + gy, 34, 5), Color("#20272c"))
	draw_rect(Rect2(22 + gx, -64 + gy, 8, 12), accent.darkened(0.25))
	draw_rect(Rect2(-2 + gx, -74 + gy, 12, 14), Color("#4d5860"))
	if is_forge:
		draw_circle(Vector2(-26, -72 + bob), 5.0 + 1.0 * sin(elapsed * 9.0), Color(1.0, 0.52, 0.18, 0.65))
		draw_line(Vector2(-20, -90 + bob), Vector2(-16, -74 + bob), accent, 2.5, true)
	# Arms holding rifle.
	draw_line(Vector2(16, -84 + bob), Vector2(16 + gx, -64 + gy), steel, 9.0, true)
	draw_line(Vector2(-6, -82 + bob), Vector2(34 + gx, -66 + gy), steel.darkened(0.15), 8.0, true)
	if state == "recover":
		var mz := Vector2(80 + gx, -68 + gy)
		draw_line(mz, mz + Vector2(26, -8), Color(accent.r, accent.g, accent.b, 0.5), 6.0, true)
		draw_line(mz, mz + Vector2(20, 6), Color(accent.r, accent.g, accent.b, 0.35), 4.0, true)
		draw_circle(mz, 9.0, Color(1.0, 0.92, 0.75, 0.8))
		draw_circle(mz, 4.5, Color("#ffffff"))

func _draw_brute(flash: bool, accent: Color) -> void:
	var steel := Color("#fff1e2") if flash else Color("#5f6d78")
	var dark := Color("#242e36")
	var bob := sin(elapsed * 4.5) * 1.6
	var step := _walk_swing(5.5) * 5.0
	var staggered := state == "recover"
	# Legs.
	draw_line(Vector2(-18, -46), Vector2(-20 + step, -8), dark, 15.0, true)
	draw_line(Vector2(18, -46), Vector2(20 - step, -8), dark, 15.0, true)
	draw_rect(Rect2(-34 + step, -10, 24, 10), dark.lightened(0.15))
	draw_rect(Rect2(8 - step, -10, 24, 10), dark.lightened(0.15))
	# Torso.
	draw_colored_polygon(PackedVector2Array([Vector2(-36, -120 + bob), Vector2(34, -120 + bob), Vector2(28, -42 + bob), Vector2(-28, -42 + bob)]), steel)
	draw_colored_polygon(PackedVector2Array([Vector2(-26, -106 + bob), Vector2(24, -106 + bob), Vector2(20, -58 + bob), Vector2(-20, -58 + bob)]), dark)
	draw_circle(Vector2(-2, -82 + bob), 11.0, Color(accent.r, accent.g, accent.b, 0.5 if staggered else 0.25))
	draw_circle(Vector2(-2, -82 + bob), 6.0, accent)
	# Shoulder plates.
	draw_circle(Vector2(-36, -112 + bob), 20.0, steel.darkened(0.15))
	draw_circle(Vector2(-36, -112 + bob), 11.0, dark)
	draw_circle(Vector2(32, -112 + bob), 22.0, steel)
	draw_circle(Vector2(32, -112 + bob), 12.0, dark)
	# Helm.
	draw_colored_polygon(PackedVector2Array([Vector2(-20, -126 + bob), Vector2(-12, -150 + bob), Vector2(14, -150 + bob), Vector2(22, -126 + bob), Vector2(16, -112 + bob), Vector2(-14, -112 + bob)]), steel)
	draw_line(Vector2(-8, -136 + bob), Vector2(16, -134 + bob), accent, 5.0, true)
	# Massive tower shield on the leading arm.
	if staggered:
		var drop := 0.55
		draw_colored_polygon(PackedVector2Array([
			Vector2(22, -70 + bob), Vector2(64, -40 + bob), Vector2(66, 18 + bob), Vector2(24, 26 + bob)
		]), steel.lightened(0.1))
		draw_polyline(PackedVector2Array([
			Vector2(22, -70 + bob), Vector2(64, -40 + bob), Vector2(66, 18 + bob), Vector2(24, 26 + bob), Vector2(22, -70 + bob)
		]), accent, 4.0, true)
		draw_line(Vector2(24, -70 + bob), Vector2(26, 24 + bob), Color(accent.r, accent.g, accent.b, 0.7), 3.0, true)
		draw_circle(Vector2(44, -20 + bob), 7.0, accent)
		draw_line(Vector2(28, -86 + bob), Vector2(38, -70 + bob), steel, 13.0, true)
	else:
		draw_colored_polygon(PackedVector2Array([
			Vector2(26, -148), Vector2(62, -132), Vector2(66, -8), Vector2(28, 4)
		]), steel.lightened(0.08))
		draw_polyline(PackedVector2Array([
			Vector2(26, -148), Vector2(62, -132), Vector2(66, -8), Vector2(28, 4), Vector2(26, -148)
		]), accent, 4.5, true)
		draw_line(Vector2(28, -144), Vector2(30, 2), Color(accent.r, accent.g, accent.b, 0.75), 3.0, true)
		for i in range(3):
			draw_line(Vector2(36, -110 + float(i) * 34.0), Vector2(60, -104 + float(i) * 34.0), Color("#8a9aa5"), 3.0, true)
		draw_circle(Vector2(46, -66), 9.0, accent)

func _draw_elite(flash: bool, accent: Color) -> void:
	var is_crimson := kind == "crimson_guard"
	var steel := Color("#fff7e6") if flash else (Color("#1c2029") if is_crimson else Color("#454d5c"))
	var trim := Color("#c33a4c") if is_crimson else Color("#e6c06a")
	var dark := Color("#0e1015") if is_crimson else Color("#1d2129")
	var bob := sin(elapsed * 8.0) * 1.3
	var step := _walk_swing(11.0) * 8.0
	var wind := 1.0 if state == "windup" else 0.0
	# Flowing sash.
	var flow := sin(elapsed * 6.0) * 6.0
	draw_colored_polygon(PackedVector2Array([
		Vector2(-10, -76 + bob), Vector2(-44 - flow, -60 + bob), Vector2(-62 - flow, -26 + bob), Vector2(-36 - flow * 0.5, -34 + bob), Vector2(-12, -48 + bob)
	]), Color(accent.r, accent.g, accent.b, 0.55))
	# Legs.
	draw_line(Vector2(-8, -40), Vector2(-10 + step, -6), dark, 10.0, true)
	draw_line(Vector2(8, -40), Vector2(10 - step, -6), dark, 10.0, true)
	draw_rect(Rect2(-19 + step, -8, 14, 7), trim.darkened(0.35))
	draw_rect(Rect2(4 - step, -8, 14, 7), trim.darkened(0.35))
	# Torso (slim, gold trim).
	draw_colored_polygon(PackedVector2Array([Vector2(-17, -84 + bob), Vector2(17, -84 + bob), Vector2(13, -36 + bob), Vector2(-13, -36 + bob)]), steel)
	draw_line(Vector2(-15, -62 + bob), Vector2(15, -62 + bob), trim, 3.5, true)
	draw_line(Vector2(0, -82 + bob), Vector2(0, -38 + bob), trim, 2.5, true)
	# Helmet with swept crest.
	draw_colored_polygon(PackedVector2Array([Vector2(-14, -86 + bob), Vector2(-9, -104 + bob), Vector2(10, -104 + bob), Vector2(17, -88 + bob), Vector2(12, -76 + bob), Vector2(-11, -76 + bob)]), steel)
	draw_line(Vector2(2, -104 + bob), Vector2(-16, -122 + bob), accent, 5.0, true)
	draw_line(Vector2(-4, -90 + bob), Vector2(14, -90 + bob), Color("#ffdf8f"), 4.5, true)
	# Dual energy blades (back + front).
	var back_hand := Vector2(-22 - 8.0 * wind, -56 + bob - 26.0 * wind)
	draw_line(Vector2(-12, -78 + bob), back_hand, steel.darkened(0.2), 8.0, true)
	draw_line(back_hand, back_hand + Vector2(-22 - 10.0 * wind, 32 + 22.0 * wind), Color(accent.r, accent.g, accent.b, 0.75), 4.0, true)
	var front_hand := Vector2(26 + 12.0 * wind, -60 + bob - 20.0 * wind)
	draw_line(Vector2(12, -78 + bob), front_hand, steel, 8.0, true)
	var blade_dir := Vector2(30.0 + 16.0 * wind, 22.0 - 44.0 * wind)
	draw_line(front_hand, front_hand + blade_dir, Color("#fff0c4"), 5.0, true)
	draw_line(front_hand, front_hand + blade_dir * 1.18, Color(accent.r, accent.g, accent.b, 0.7), 3.0, true)
	draw_circle(front_hand, 5.0, trim)

func _draw_sentinel(flash: bool, accent: Color) -> void:
	var steel := Color("#ffe8ec") if flash else Color("#4f4a5c")
	var plate := Color("#ff6b84") if flash else Color("#7a3b52")
	var dark := Color("#231c2c")
	var bob := sin(elapsed * 4.0) * 1.4
	var charge := state == "charging"
	var wind := state == "windup"
	var stagger := state == "recover"
	var lean := 0.34 if charge else (-0.12 if wind else (0.22 if stagger else 0.0))
	draw_set_transform(Vector2(0.0, 10.0 if stagger else 0.0), lean, Vector2(facing, 1.0))
	# Heavy legs.
	var step := 0.0 if (charge or wind or stagger) else sin(elapsed * 5.0) * 6.0
	draw_line(Vector2(-18, -52), Vector2(-22 + step, -8), dark, 18.0, true)
	draw_line(Vector2(18, -52), Vector2(22 - step, -8), dark, 18.0, true)
	draw_rect(Rect2(-38 + step, -11, 28, 11), plate.darkened(0.2))
	draw_rect(Rect2(10 - step, -11, 28, 11), plate.darkened(0.2))
	# Leg armor plates.
	draw_colored_polygon(PackedVector2Array([Vector2(-32, -50), Vector2(-8, -50), Vector2(-10, -26), Vector2(-34, -24)]), steel)
	draw_colored_polygon(PackedVector2Array([Vector2(8, -50), Vector2(32, -50), Vector2(34, -24), Vector2(10, -26)]), steel)
	# Torso.
	draw_colored_polygon(PackedVector2Array([Vector2(-34, -132 + bob), Vector2(36, -132 + bob), Vector2(26, -48 + bob), Vector2(-28, -48 + bob)]), steel)
	draw_colored_polygon(PackedVector2Array([Vector2(-22, -120 + bob), Vector2(24, -120 + bob), Vector2(18, -64 + bob), Vector2(-18, -64 + bob)]), plate)
	# Exposed core (glowing extra when staggered).
	draw_circle(Vector2(0, -92 + bob), 16.0 if stagger else 11.0, Color(accent.r, accent.g, accent.b, 0.4))
	draw_circle(Vector2(0, -92 + bob), 8.0 if stagger else 5.5, accent)
	# Pauldrons with spikes.
	for side in [-1.0, 1.0]:
		var sf: float = float(side)
		draw_colored_polygon(PackedVector2Array([
			Vector2(sf * 26.0, -134 + bob), Vector2(sf * 52.0, -124 + bob), Vector2(sf * 42.0, -96 + bob), Vector2(sf * 22.0, -104 + bob)
		]), steel.lightened(0.08))
		draw_line(Vector2(sf * 40.0, -124 + bob), Vector2(sf * 58.0, -146 + bob), accent, 5.0, true)
	# Horned helmet.
	draw_colored_polygon(PackedVector2Array([Vector2(-18, -136 + bob), Vector2(-12, -160 + bob), Vector2(14, -160 + bob), Vector2(24, -140 + bob), Vector2(18, -124 + bob), Vector2(-14, -124 + bob)]), steel)
	draw_line(Vector2(-4, -158 + bob), Vector2(6, -182 + bob), accent, 5.5, true)
	draw_line(Vector2(8, -156 + bob), Vector2(24, -178 + bob), accent, 4.5, true)
	draw_line(Vector2(-8, -143 + bob), Vector2(18, -143 + bob), Color("#ffd0d8"), 4.0, true)
	# Energy lance on front arm.
	var lance_y := -92.0 + bob
	if stagger:
		lance_y = -44.0 + bob
	elif wind:
		lance_y = -110.0 + bob
	var lance_x := 82.0 + (34.0 if charge else 0.0) + (18.0 if wind else 0.0)
	draw_line(Vector2(24, -108 + bob), Vector2(44, lance_y + 10.0), steel, 14.0, true)
	draw_line(Vector2(40, lance_y), Vector2(lance_x, lance_y), Color("#c9b8d6"), 7.0, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(lance_x, lance_y), Vector2(lance_x - 24.0, lance_y - 11.0), Vector2(lance_x - 16.0, lance_y), Vector2(lance_x - 24.0, lance_y + 11.0)
	]), accent.lightened(0.2))
	if wind or charge:
		var gl := 0.7 + 0.3 * sin(elapsed * 22.0)
		draw_circle(Vector2(lance_x, lance_y), 12.0 * gl, Color(accent.r, accent.g, accent.b, 0.45))
		draw_circle(Vector2(lance_x, lance_y), 5.0 * gl, Color("#ffffff"))
		if charge:
			draw_line(Vector2(lance_x, lance_y), Vector2(lance_x + 70.0, lance_y), Color(accent.r, accent.g, accent.b, 0.55), 9.0, true)
			draw_line(Vector2(lance_x, lance_y), Vector2(lance_x + 90.0, lance_y), Color("#ffffff"), 3.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))

func _draw_colossus(flash: bool, accent: Color) -> void:
	var stone := Color("#f2f6fa") if flash else Color("#5c6770")
	var deep := Color("#262f37")
	var wind := 1.0 if (state == "windup" and telegraph_kind == "slam") else 0.0
	var wave := 1.0 if (state == "windup" and telegraph_kind == "shockwave") else 0.0
	var bob := sin(elapsed * 2.4) * 2.4
	var step := _walk_swing(3.4) * 9.0
	# Phase-2 aura.
	if phase2:
		var pulse := 0.5 + 0.5 * sin(elapsed * 6.0)
		draw_circle(Vector2(0, -110), 130.0 + 12.0 * pulse, Color(accent.r, accent.g, accent.b, 0.12))
		draw_arc(Vector2(0, -110), 122.0 + 10.0 * pulse, 0.0, TAU, 48, Color(accent.r, accent.g, accent.b, 0.5), 4.0, true)
	# Legs.
	draw_colored_polygon(PackedVector2Array([Vector2(-56, -78), Vector2(-12, -78), Vector2(-16 + step, 0), Vector2(-70 + step, 0)]), deep)
	draw_colored_polygon(PackedVector2Array([Vector2(12, -78), Vector2(56, -78), Vector2(70 - step, 0), Vector2(16 - step, 0)]), deep)
	draw_rect(Rect2(-74 + step, -10, 62, 12), stone.darkened(0.25))
	draw_rect(Rect2(12 - step, -10, 62, 12), stone.darkened(0.25))
	# Waist + torso.
	draw_colored_polygon(PackedVector2Array([Vector2(-52, -150 + bob), Vector2(52, -150 + bob), Vector2(40, -68 + bob), Vector2(-40, -68 + bob)]), stone)
	draw_colored_polygon(PackedVector2Array([Vector2(-34, -138 + bob), Vector2(34, -138 + bob), Vector2(28, -86 + bob), Vector2(-28, -86 + bob)]), deep)
	# Chest rune core.
	var core_pulse := 0.75 + 0.25 * sin(elapsed * 5.0)
	draw_circle(Vector2(0, -112 + bob), 26.0 * core_pulse, Color(accent.r, accent.g, accent.b, 0.28))
	draw_colored_polygon(PackedVector2Array([Vector2(0, -128 + bob), Vector2(15, -112 + bob), Vector2(0, -94 + bob), Vector2(-15, -112 + bob)]), accent)
	draw_circle(Vector2(0, -112 + bob), 5.0, Color("#ffffff"))
	# Head sunk between shoulders.
	draw_colored_polygon(PackedVector2Array([Vector2(-22, -152 + bob), Vector2(-14, -180 + bob), Vector2(14, -180 + bob), Vector2(22, -152 + bob), Vector2(16, -140 + bob), Vector2(-16, -140 + bob)]), stone.lightened(0.06))
	draw_line(Vector2(-10, -164 + bob), Vector2(14, -164 + bob), accent, 5.5, true)
	# Horns / crown.
	draw_line(Vector2(-16, -176 + bob), Vector2(-34, -204 + bob), accent, 6.0, true)
	draw_line(Vector2(16, -176 + bob), Vector2(34, -204 + bob), accent, 6.0, true)
	# Cracks spread in phase 2.
	if phase2:
		draw_polyline(PackedVector2Array([Vector2(-30, -136 + bob), Vector2(-22, -118 + bob), Vector2(-32, -100 + bob), Vector2(-20, -84 + bob)]), accent, 3.0, true)
		draw_polyline(PackedVector2Array([Vector2(26, -140 + bob), Vector2(20, -122 + bob), Vector2(32, -106 + bob), Vector2(22, -88 + bob)]), accent, 3.0, true)
		draw_polyline(PackedVector2Array([Vector2(-44, -50), Vector2(-32, -30), Vector2(-40, -12)]), accent, 3.0, true)
		draw_polyline(PackedVector2Array([Vector2(42, -54), Vector2(34, -34), Vector2(44, -16)]), accent, 3.0, true)
	# Arms: raise overhead for slam, sweep low for shockwave, resting huge fists otherwise.
	for side in [-1.0, 1.0]:
		var sf: float = float(side)
		var shoulder := Vector2(sf * 58.0, -142 + bob)
		var fist := Vector2(sf * 92.0 + sf * 8.0 * step, -58 + bob)
		if wind > 0.0:
			fist = Vector2(sf * 44.0, -234.0 + bob)
		elif wave > 0.0:
			fist = Vector2(sf * 104.0, -24.0)
		elif phase2:
			fist = Vector2(sf * 98.0, -72.0 + bob + 6.0 * sin(elapsed * 6.0 + sf))
		draw_line(shoulder, fist, stone.darkened(0.12), 34.0, true)
		draw_line(shoulder, shoulder.lerp(fist, 0.55), deep, 26.0, true)
		draw_circle(shoulder, 30.0, stone.lightened(0.04))
		draw_circle(shoulder, 17.0, deep)
		draw_circle(fist, 26.0, stone)
		draw_circle(fist, 15.0, deep)
		draw_circle(fist, 7.0, accent if phase2 else Color("#3c4750"))
		# Stone spikes on shoulders.
		draw_line(shoulder + Vector2(sf * 12.0, -18.0), shoulder + Vector2(sf * 36.0, -46.0), accent, 6.0, true)
		draw_line(shoulder + Vector2(sf * 24.0, -6.0), shoulder + Vector2(sf * 54.0, -24.0), stone.lightened(0.1), 6.0, true)
	# Glow under raised fists telegraphing the slam.
	if wind > 0.0:
		draw_circle(Vector2(0, -236.0), 48.0 + 8.0 * sin(elapsed * 24.0), Color(accent.r, accent.g, accent.b, 0.34))
	if wave > 0.0:
		draw_arc(Vector2(0, -6.0), 255.0 * 0.54, 0.0, TAU, 36, Color(1.0, 0.3, 0.2, 0.5), 5.0, true)

func _draw_fan_hints(origin_local: Vector2, count: int, col: Color, distance: float, spread: float) -> void:
	for i in range(count):
		var angle := lerpf(-spread, spread, float(i) / float(maxi(1, count - 1)))
		var end_pt := origin_local + Vector2(cos(angle) * distance * facing, sin(angle) * distance)
		draw_line(origin_local, end_pt, Color(col.r, col.g, col.b, 0.20), 3.0, true)
		draw_circle(end_pt, 5.5 + 1.5 * sin(elapsed * 12.0 + float(i)), Color(col.r, col.g, col.b, 0.58))

func _draw_beam(start: Vector2, length: float, col: Color, width: float) -> void:
	var pulse := 0.86 + 0.14 * sin(elapsed * 38.0)
	var w := width * pulse
	draw_line(start, start + Vector2(length, 0.0), Color(col.r, col.g, col.b, 0.16), w * 1.9, true)
	draw_line(start, start + Vector2(length, 0.0), Color(col.r, col.g, col.b, 0.72), w, true)
	draw_line(start, start + Vector2(length, 0.0), Color("#fff7e8"), w * 0.30, true)
	draw_circle(start, w * 0.72, Color(col.r, col.g, col.b, 0.45))
	draw_circle(start, w * 0.34, Color("#ffffff"))
	for i in range(5):
		var t := fmod(elapsed * 2.6 + float(i) * 0.21, 1.0)
		var px := start.x + length * t
		var ang := elapsed * 11.0 + float(i) * 1.7
		var off := Vector2(cos(ang), sin(ang)) * (w * 0.55 + 6.0)
		draw_circle(Vector2(px, start.y) + off, 4.0, Color(1.0, 0.92, 0.74, 0.8))

func _draw_forge_telegraph(accent: Color) -> void:
	# Return early guard; keep accent in the signature for future phase tints.
	if accent.a < 0.0:
		return
	var s := facing
	var col := Color(1.0, 0.42, 0.12, 0.86)
	if state == "windup":
		if telegraph_kind == "jet_charge":
			var lane := charge_speed * 0.7
			var x0 := s * 70.0
			var x1 := s * (70.0 + lane)
			draw_line(Vector2(x0, -16), Vector2(x1, -16), Color(col.r, col.g, col.b, 0.22), 26.0)
			for k in range(7):
				var t0 := (float(k) + 0.12) / 7.0
				var t1 := (float(k) + 0.55) / 7.0
				draw_line(Vector2(lerpf(x0, x1, t0), -10), Vector2(lerpf(x0, x1, t1), -10), Color(col.r, col.g, col.b, 0.8), 5.0, true)
				draw_line(Vector2(lerpf(x0, x1, t0), -22), Vector2(lerpf(x0, x1, t1), -22), Color(col.r, col.g, col.b, 0.42), 3.0, true)
			draw_colored_polygon(PackedVector2Array([Vector2(x1, -34), Vector2(x1 + s * 28.0, -16), Vector2(x1, 2)]), Color(col.r, col.g, col.b, 0.6))
		elif telegraph_kind == "laser":
			var xa := s * 48.0
			var xb := s * (48.0 + beam_length)
			var pulse := 0.55 + 0.35 * sin(elapsed * 22.0)
			draw_line(Vector2(xa, -54), Vector2(xb, -54), Color(col.r, col.g, col.b, 0.16 + 0.12 * pulse), 18.0)
			draw_line(Vector2(xa, -54), Vector2(xb, -54), Color(col.r, col.g, col.b, 0.82), 2.5, true)
			draw_line(Vector2(xa, -44), Vector2(xb, -44), Color(col.r, col.g, col.b, 0.28), 2.0, true)
			for k in range(5):
				var tx := xb - s * (30.0 + float(k) * 58.0)
				draw_line(Vector2(tx, -66), Vector2(tx + s * 18.0, -54), Color(1.0, 0.72, 0.32, 0.72), 3.0, true)
				draw_line(Vector2(tx, -42), Vector2(tx + s * 18.0, -54), Color(1.0, 0.72, 0.32, 0.72), 3.0, true)
		elif telegraph_kind == "volley":
			_draw_fan_hints(Vector2(s * 50.0, -152.0), 5, col, 300.0, 0.44)
	elif state == "charging":
		for k in range(5):
			var sx := s * (30.0 - 34.0 - float(k) * 20.0)
			draw_line(Vector2(sx, -186.0 + float(k) * 22.0), Vector2(sx - s * 74.0, -186.0 + float(k) * 22.0), Color(1.0, 0.58, 0.22, 0.55 - 0.07 * float(k)), 5.0, true)

func _draw_forge_sentinel(flash: bool, accent: Color) -> void:
	var steel := Color("#fff3e4") if flash else Color("#4a4f55")
	var plate := Color("#fff3e4") if flash else Color("#2c3138")
	var dark := Color("#15181c")
	var brass := Color("#b97836")
	var bob := sin(elapsed * 2.8) * 2.0
	var step := _walk_swing(4.0) * 8.0
	var wind := state == "windup"
	var charge := state == "charging"
	var beam := state == "laser"
	var stagger := state == "recover"
	var lean := 0.20 if charge else (0.16 if beam else (0.08 if stagger else 0.0))
	# Phase aura.
	if phase >= 2:
		var pulse := 0.5 + 0.5 * sin(elapsed * (5.0 + float(phase)))
		draw_circle(Vector2(0, -122), 126.0 + float(phase - 2) * 16.0 + 10.0 * pulse, Color(accent.r, accent.g, accent.b, 0.10))
		draw_arc(Vector2(0, -122), 112.0 + 8.0 * pulse, 0.0, TAU, 40, Color(accent.r, accent.g, accent.b, 0.45), 3.5, true)
	draw_set_transform(Vector2(0.0, 6.0 if stagger else 0.0), lean, Vector2(facing, 1.0))
	# Jet pack and exhausts on the back.
	draw_rect(Rect2(-72, -184 + bob, 30, 88), plate)
	draw_rect(Rect2(-78, -174 + bob, 8, 54), dark)
	draw_line(Vector2(-68, -172 + bob), Vector2(-50, -172 + bob), brass, 3.0, true)
	var jet_boost := 1.0 if charge else (0.75 if wind and telegraph_kind == "jet_charge" else 0.35)
	for j in range(2):
		var jy := -118.0 + bob + float(j) * 28.0
		var flame_len := (26.0 + 44.0 * jet_boost) * (0.85 + 0.15 * sin(elapsed * 26.0 + float(j)))
		draw_colored_polygon(PackedVector2Array([Vector2(-76, jy - 8.0), Vector2(-76 - flame_len, jy), Vector2(-76, jy + 8.0)]), Color(accent.r, accent.g, accent.b, 0.72))
		draw_colored_polygon(PackedVector2Array([Vector2(-76, jy - 4.0), Vector2(-76 - flame_len * 0.55, jy), Vector2(-76, jy + 4.0)]), Color("#fff4d6"))
		draw_circle(Vector2(-76, jy), 6.0, Color(1.0, 0.86, 0.56, 0.8))
	# Legs: armored pistons with broad hazard-striped feet.
	for side in [-1.0, 1.0]:
		var sf: float = float(side)
		var foot_x := sf * 28.0 + step * (1.0 if sf > 0.0 else -1.0)
		var hip := Vector2(sf * 26.0, -74.0 + bob)
		var knee := Vector2(sf * 38.0, -40.0 + bob * 0.4)
		var ankle := Vector2(foot_x, -12.0)
		draw_line(hip, knee, plate, 24.0, true)
		draw_line(knee, ankle, steel.darkened(0.22), 18.0, true)
		draw_circle(knee, 13.0, brass.darkened(0.12))
		draw_circle(knee, 6.0, dark)
		draw_colored_polygon(PackedVector2Array([Vector2(foot_x - 26.0, 0), Vector2(foot_x - 20.0, -18.0), Vector2(foot_x + 22.0, -18.0), Vector2(foot_x + 36.0, 0)]), plate)
		draw_line(Vector2(foot_x - 14.0, -14.0), Vector2(foot_x + 14.0, -14.0), accent, 3.0, true)
		draw_line(Vector2(foot_x - 18.0, -6.0), Vector2(foot_x + 26.0, -6.0), Color("#e0a02e"), 3.0, true)
	# Pelvis and hazard-striped waist.
	draw_rect(Rect2(-40, -92 + bob, 80, 26), plate)
	for h in range(4):
		draw_line(Vector2(-30.0 + float(h) * 16.0, -86 + bob), Vector2(-22.0 + float(h) * 16.0, -72 + bob), Color("#d9a132"), 5.0, true)
	# Furnace torso shell.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-48, -186 + bob), Vector2(44, -186 + bob), Vector2(60, -150 + bob),
		Vector2(48, -92 + bob), Vector2(-44, -92 + bob), Vector2(-58, -150 + bob)
	]), steel)
	draw_polyline(PackedVector2Array([
		Vector2(-48, -186 + bob), Vector2(44, -186 + bob), Vector2(60, -150 + bob),
		Vector2(48, -92 + bob), Vector2(-44, -92 + bob), Vector2(-58, -150 + bob), Vector2(-48, -186 + bob)
	]), dark, 4.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(-36, -174 + bob), Vector2(36, -174 + bob), Vector2(42, -110 + bob), Vector2(-38, -110 + bob)]), plate)
	# Central furnace core.
	var core_pulse := 0.75 + 0.25 * sin(elapsed * (6.0 + float(phase)))
	draw_circle(Vector2(0, -140 + bob), 34.0 + 4.0 * core_pulse, Color(accent.r, accent.g, accent.b, 0.20))
	draw_circle(Vector2(0, -140 + bob), 23.0, dark)
	draw_circle(Vector2(0, -140 + bob), 18.0, Color(accent.r, accent.g, accent.b, 0.9))
	draw_circle(Vector2(0, -140 + bob), 9.0 + 2.0 * core_pulse, Color("#fff3cf"))
	for ang in range(0, 360, 45):
		var dir := Vector2.RIGHT.rotated(deg_to_rad(float(ang)))
		draw_line(Vector2(0, -140 + bob) + dir * 23.0, Vector2(0, -140 + bob) + dir * 30.0, brass, 3.0, true)
	for g in range(-1, 2):
		draw_line(Vector2(float(g) * 10.0 - 5.0, -152 + bob), Vector2(float(g) * 10.0 + 5.0, -128 + bob), Color(0.08, 0.07, 0.06, 0.55), 3.0, true)
	# Shoulder missile pods.
	var pod_open := 1.0 if (wind and telegraph_kind == "volley") else 0.0
	for side in [-1.0, 1.0]:
		var sf2: float = float(side)
		var pod_x := sf2 * 60.0
		var pod_y := -188.0 + bob
		draw_rect(Rect2(pod_x - 26.0, pod_y - 16.0, 52.0, 40.0), plate)
		draw_rect(Rect2(pod_x - 26.0, pod_y - 16.0, 52.0, 8.0), brass)
		for tube in range(3):
			var tx := pod_x - 15.0 + float(tube) * 15.0
			draw_circle(Vector2(tx, pod_y - 5.0), 4.5, dark)
			if pod_open > 0.0:
				draw_circle(Vector2(tx, pod_y - 5.0), 2.5 + 1.5 * sin(elapsed * 18.0 + float(tube)), Color(1.0, 0.72, 0.32, 0.85))
	# Head and sensor antenna.
	var hx := 14.0
	var hy := -212.0 + bob
	draw_colored_polygon(PackedVector2Array([
		Vector2(hx - 20.0, hy + 12.0), Vector2(hx - 14.0, hy - 18.0), Vector2(hx + 14.0, hy - 22.0),
		Vector2(hx + 26.0, hy - 4.0), Vector2(hx + 18.0, hy + 14.0)
	]), steel.lightened(0.06))
	draw_line(Vector2(hx - 2.0, hy - 6.0), Vector2(hx + 22.0, hy - 4.0), accent, 6.0, true)
	draw_circle(Vector2(hx + 21.0, hy - 4.0), 4.0, Color("#fff6df"))
	draw_line(Vector2(hx - 10.0, hy - 20.0), Vector2(hx - 20.0, hy - 42.0), brass, 4.0, true)
	draw_circle(Vector2(hx - 20.0, hy - 42.0), 4.0, accent)
	# Front arm with furnace lance / emitter.
	var aim_pulse := 1.0 if (wind and (telegraph_kind == "laser" or telegraph_kind == "jet_charge")) else 0.0
	var front_shoulder := Vector2(48.0, -166.0 + bob)
	var front_hand := Vector2(86.0, -132.0 + bob)
	if stagger:
		front_hand = Vector2(74.0, -94.0 + bob)
	elif beam:
		front_hand = Vector2(94.0, -126.0 + bob)
	draw_line(front_shoulder, front_shoulder.lerp(front_hand, 0.55), plate, 26.0, true)
	draw_line(front_shoulder.lerp(front_hand, 0.45), front_hand, steel.darkened(0.1), 20.0, true)
	draw_circle(front_shoulder, 24.0, plate)
	draw_circle(front_shoulder, 12.0, brass)
	draw_rect(Rect2(front_hand.x - 4.0, front_hand.y - 12.0, 58.0, 22.0), plate)
	draw_rect(Rect2(front_hand.x + 40.0, front_hand.y - 8.0, 22.0, 14.0), steel.darkened(0.2))
	draw_circle(Vector2(front_hand.x + 64.0, front_hand.y - 1.0), 9.0, dark)
	draw_circle(Vector2(front_hand.x + 64.0, front_hand.y - 1.0), 5.0 + 2.0 * aim_pulse, accent)
	draw_rect(Rect2(front_hand.x + 10.0, front_hand.y - 18.0, 16.0, 6.0), brass)
	# Rear arm with clamp.
	var rear_shoulder := Vector2(-48.0, -164.0 + bob)
	var rear_hand := Vector2(-84.0, -112.0 + bob)
	if charge:
		rear_hand = Vector2(-94.0, -104.0 + bob)
	draw_line(rear_shoulder, rear_shoulder.lerp(rear_hand, 0.55), plate, 24.0, true)
	draw_line(rear_shoulder.lerp(rear_hand, 0.45), rear_hand, steel.darkened(0.1), 18.0, true)
	draw_circle(rear_shoulder, 22.0, plate)
	draw_circle(rear_shoulder, 11.0, brass)
	for claw in range(3):
		var claw_ang := -0.45 + float(claw) * 0.45
		draw_line(rear_hand, rear_hand + Vector2(cos(claw_ang), sin(claw_ang)) * 28.0, steel, 6.0, true)
	draw_circle(rear_hand, 9.0, dark)
	# Charge glow and laser beam.
	if wind:
		var charge_k := 1.0 - clampf(telegraph_timer / 0.72, 0.0, 1.0)
		draw_circle(Vector2(front_hand.x + 64.0, front_hand.y - 1.0), 12.0 + 16.0 * charge_k, Color(accent.r, accent.g, accent.b, 0.22 + 0.25 * charge_k))
	if beam:
		_draw_beam(Vector2(108.0, -130.0), beam_length, accent, 34.0)
	# Phase 3: molten fractures creep across the shell.
	if phase >= 3:
		draw_polyline(PackedVector2Array([Vector2(-26, -180 + bob), Vector2(-18, -166 + bob), Vector2(-28, -154 + bob)]), accent, 3.0, true)
		draw_polyline(PackedVector2Array([Vector2(30, -184 + bob), Vector2(24, -170 + bob), Vector2(34, -158 + bob)]), accent, 3.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))

func _draw_crimson_telegraph(accent: Color) -> void:
	if accent.a < 0.0:
		return
	var s := facing
	var col := Color(1.0, 0.24, 0.30, 0.86)
	if state == "windup":
		match telegraph_kind:
			"fan":
				_draw_fan_hints(Vector2(s * 56.0, -126.0), fan_count, col, 320.0, 0.44)
			"beam":
				var xa := s * 56.0
				var xb := s * (56.0 + beam_length)
				var pulse := 0.55 + 0.35 * sin(elapsed * 24.0)
				draw_line(Vector2(xa, -46), Vector2(xb, -46), Color(col.r, col.g, col.b, 0.15 + 0.12 * pulse), 18.0)
				draw_line(Vector2(xa, -46), Vector2(xb, -46), Color(col.r, col.g, col.b, 0.84), 2.5, true)
				for k in range(5):
					var tx := xb - s * (24.0 + float(k) * 56.0)
					draw_line(Vector2(tx, -58), Vector2(tx + s * 16.0, -46), Color(1.0, 0.54, 0.50, 0.76), 3.0, true)
					draw_line(Vector2(tx, -34), Vector2(tx + s * 16.0, -46), Color(1.0, 0.54, 0.50, 0.76), 3.0, true)
			"rush":
				var lane := charge_speed * charge_duration
				var x0 := s * 50.0
				var x1 := s * (50.0 + lane)
				draw_line(Vector2(x0, -14), Vector2(x1, -14), Color(col.r, col.g, col.b, 0.20), 22.0)
				for k in range(6):
					var t0 := (float(k) + 0.10) / 6.0
					var t1 := (float(k) + 0.50) / 6.0
					draw_line(Vector2(lerpf(x0, x1, t0), -8), Vector2(lerpf(x0, x1, t1), -8), Color(col.r, col.g, col.b, 0.82), 4.5, true)
				draw_colored_polygon(PackedVector2Array([Vector2(x1, -28), Vector2(x1 + s * 24.0, -14), Vector2(x1, 0)]), Color(col.r, col.g, col.b, 0.62))
	elif state == "charging":
		for k in range(6):
			var yy := -190.0 + float(k) * 30.0
			var sx := -s * (20.0 + float(k % 3) * 18.0)
			draw_line(Vector2(sx, yy), Vector2(sx - s * (68.0 + float(k % 2) * 26.0), yy), Color(1.0, 0.28, 0.24, 0.42), 4.0, true)

func _draw_crimson_sovereign(flash: bool, accent: Color) -> void:
	# Original character design: a crowned crimson-skull warlord in a black coat
	# bearing a cog-sun emblem (not Marvel's Red Skull or any Hydra insignia).
	var coat := Color("#f7ece8") if flash else Color("#14161d")
	var coat_hi := Color("#f7ece8") if flash else Color("#252a36")
	var dark := Color("#090a0e")
	var gold := Color("#d4a64d")
	var crimson_cloth := Color("#a51c32")
	var bone := Color("#ffe3d8") if flash else Color("#c92a3f")
	var bone_hi := Color("#ffe3d8") if flash else Color("#e95d60")
	var bone_lo := Color("#ffe3d8") if flash else Color("#8e1428")
	var socket := Color("#24070b")
	var lit_eye := Color("#ffd56a") if phase < 3 else Color("#fff2c2")
	var bob := sin(elapsed * 3.4) * 1.8
	var step := _walk_swing(7.0) * 7.0
	var wind := state == "windup"
	var charge2 := state == "charging"
	var beam2 := state == "laser"
	var stagger := state == "recover"
	var lean := 0.30 if charge2 else (0.10 if stagger else 0.04)
	# Phase auras.
	if phase >= 2:
		var pulse := 0.5 + 0.5 * sin(elapsed * (5.5 + float(phase)))
		draw_circle(Vector2(0, -112), 92.0 + 10.0 * pulse + float(phase - 2) * 14.0, Color(accent.r, accent.g, accent.b, 0.11))
		draw_arc(Vector2(0, -112), 82.0 + 8.0 * pulse, 0.0, TAU, 38, Color(accent.r, accent.g, accent.b, 0.42), 3.0, true)
		for k in range(5):
			var mote_ang := elapsed * 1.8 + float(k) * 1.26
			var mote_pos := Vector2(cos(mote_ang) * 74.0, -112.0 + sin(mote_ang * 1.3) * 24.0)
			draw_circle(mote_pos, 3.0 + 1.5 * sin(elapsed * 9.0 + float(k)), Color(accent.r, accent.g, accent.b, 0.55))
	draw_set_transform(Vector2(0.0, 5.0 if stagger else 0.0), lean, Vector2(facing, 1.0))
	# Flowing greatcoat cape with crimson lining.
	var wave := sin(elapsed * 5.0) * 7.0 + (46.0 if charge2 else (20.0 if phase >= 3 else 0.0))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-12, -160 + bob), Vector2(-58 - wave, -152 + bob), Vector2(-94 - wave * 1.25, -96 + bob * 0.5),
		Vector2(-72 - wave, -48), Vector2(-48 - wave * 0.5, -74), Vector2(-24, -82)
	]), coat)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-24 - wave * 0.35, -144 + bob), Vector2(-62 - wave, -122 + bob * 0.6), Vector2(-78 - wave * 1.05, -86 + bob * 0.4),
		Vector2(-62 - wave, -58), Vector2(-46 - wave * 0.5, -84), Vector2(-28, -92)
	]), crimson_cloth)
	if phase >= 3:
		draw_colored_polygon(PackedVector2Array([Vector2(-88 - wave * 1.25, -88 + bob * 0.5), Vector2(-112 - wave * 1.4, -70), Vector2(-82 - wave * 1.2, -62)]), coat)
		draw_line(Vector2(-64 - wave, -58), Vector2(-72 - wave, -34), crimson_cloth, 5.0, true)
	# Legs and tall boots.
	for side in [-1.0, 1.0]:
		var sf: float = float(side)
		var foot := Vector2(sf * 12.0 + step * (1.0 if sf > 0.0 else -1.0), -4.0)
		draw_line(Vector2(sf * 11.0, -74 + bob), Vector2(sf * 14.0, -34), dark, 15.0, true)
		draw_line(Vector2(sf * 14.0, -34), foot, coat_hi, 13.0, true)
		draw_colored_polygon(PackedVector2Array([Vector2(foot.x - 10.0, 0), Vector2(foot.x - 8.0, -12.0), Vector2(foot.x + 16.0, -10.0), Vector2(foot.x + 24.0, 0)]), dark)
		draw_line(Vector2(sf * 12.0, -44), Vector2(sf * 15.0, -16), gold, 2.5, true)
	# Long coat tails below the waist.
	draw_colored_polygon(PackedVector2Array([Vector2(-26, -88 + bob), Vector2(28, -88 + bob), Vector2(44, -30), Vector2(10, -42), Vector2(-8, -24), Vector2(-46, -34)]), coat)
	draw_line(Vector2(0, -82 + bob), Vector2(2, -36), coat_hi, 4.0, true)
	draw_line(Vector2(-40, -42), Vector2(-10, -30), gold, 2.5, true)
	draw_line(Vector2(40, -38), Vector2(12, -30), gold, 2.5, true)
	# Torso: double-breasted black uniform with crimson sash.
	draw_colored_polygon(PackedVector2Array([
		Vector2(-27, -162 + bob), Vector2(28, -162 + bob), Vector2(25, -86 + bob), Vector2(-24, -86 + bob)
	]), coat)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-18, -154 + bob), Vector2(20, -154 + bob), Vector2(18, -94 + bob), Vector2(-16, -94 + bob)
	]), coat_hi)
	draw_line(Vector2(-23, -146 + bob), Vector2(22, -98 + bob), crimson_cloth, 8.0, true)
	draw_line(Vector2(-21, -150 + bob), Vector2(24, -102 + bob), accent.lightened(0.16), 2.5, true)
	for btn in range(3):
		draw_circle(Vector2(14.0, -146.0 + bob + float(btn) * 15.0), 2.8, gold)
		draw_circle(Vector2(-13.0, -142.0 + bob + float(btn) * 15.0), 2.4, gold.darkened(0.12))
	# Emblem: iron cog-sun (original emblem, not a skull or octopus mark).
	var emblem := Vector2(2.0, -126.0 + bob)
	draw_circle(emblem, 12.5, dark)
	draw_circle(emblem, 9.5, gold.darkened(0.15))
	for tooth in range(8):
		var tooth_dir := Vector2.RIGHT.rotated(float(tooth) * PI * 0.25 + 0.2)
		draw_line(emblem + tooth_dir * 9.0, emblem + tooth_dir * 15.0, gold, 3.5, true)
	draw_circle(emblem, 5.0 + 0.8 * sin(elapsed * 7.0), accent.lightened(0.12))
	draw_circle(emblem, 2.0, Color("#fff2d0"))
	# Epaulettes with gold fringe.
	for side in [-1.0, 1.0]:
		var epf: float = float(side)
		draw_line(Vector2(epf * 26.0, -158 + bob), Vector2(epf * 44.0, -162 + bob), gold, 10.0, true)
		draw_circle(Vector2(epf * 31.0, -160 + bob), 8.0, gold)
		for fringe in range(3):
			draw_line(Vector2(epf * (33.0 + float(fringe) * 4.0), -158 + bob), Vector2(epf * (34.0 + float(fringe) * 4.5), -146 + bob), gold.darkened(0.12), 2.5, true)
	# High coat collar.
	draw_colored_polygon(PackedVector2Array([Vector2(-25, -164 + bob), Vector2(-16, -180 + bob), Vector2(-4, -162 + bob)]), coat_hi)
	draw_colored_polygon(PackedVector2Array([Vector2(25, -164 + bob), Vector2(18, -180 + bob), Vector2(6, -162 + bob)]), coat_hi)
	# Rear arm.
	var rear_shoulder := Vector2(-26.0, -154.0 + bob)
	var rear_elbow := Vector2(-38.0, -124.0 + bob)
	var rear_hand := Vector2(-26.0, -100.0 + bob)
	if wind and telegraph_kind == "fan":
		rear_elbow = Vector2(-46.0, -138.0 + bob)
		rear_hand = Vector2(-56.0, -164.0 + bob)
	draw_line(rear_shoulder, rear_elbow, coat_hi, 13.0, true)
	draw_line(rear_elbow, rear_hand, coat, 11.0, true)
	draw_circle(rear_hand, 6.5, dark)
	draw_line(rear_hand + Vector2(-5, 0), rear_hand + Vector2(5, 4), gold, 2.5, true)
	# Head: crimson skull mask fused to a jagged iron crown.
	var hc := Vector2(4.0, -198.0 + bob)
	# Neck.
	draw_rect(Rect2(-3.0 + bob * 0.0, -182.0 + bob, 14.0, 18.0), dark)
	# Skull cranium and angular jaw.
	draw_circle(hc, 20.0, bone)
	draw_colored_polygon(PackedVector2Array([
		Vector2(hc.x - 15.0, hc.y + 4.0), Vector2(hc.x + 15.0, hc.y + 4.0),
		Vector2(hc.x + 12.0, hc.y + 18.0), Vector2(hc.x + 6.0, hc.y + 28.0),
		Vector2(hc.x - 5.0, hc.y + 28.0), Vector2(hc.x - 13.0, hc.y + 16.0)
	]), bone)
	draw_line(Vector2(hc.x - 13.0, hc.y + 12.0), Vector2(hc.x - 6.0, hc.y + 17.0), bone_lo, 3.0, true)
	draw_line(Vector2(hc.x + 13.0, hc.y + 12.0), Vector2(hc.x + 7.0, hc.y + 17.0), bone_lo, 3.0, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(hc.x - 9.0, hc.y - 10.0), Vector2(hc.x + 8.0, hc.y - 12.0), Vector2(hc.x + 14.0, hc.y - 2.0),
		Vector2(hc.x + 2.0, hc.y + 1.0), Vector2(hc.x - 10.0, hc.y + 1.0)
	]), bone_hi)
	# Eye sockets and burning eyes.
	draw_circle(hc + Vector2(-7.5, -2.0), 5.6, socket)
	draw_circle(hc + Vector2(8.0, -2.5), 6.0, socket)
	draw_colored_polygon(PackedVector2Array([Vector2(hc.x - 14.0, hc.y - 9.0), Vector2(hc.x - 2.0, hc.y - 5.0), Vector2(hc.x - 5.0, hc.y - 2.0)]), socket)
	draw_colored_polygon(PackedVector2Array([Vector2(hc.x + 15.0, hc.y - 10.0), Vector2(hc.x + 2.0, hc.y - 6.0), Vector2(hc.x + 5.0, hc.y - 2.0)]), socket)
	var eye_pulse := 0.75 + 0.25 * sin(elapsed * 8.0)
	draw_circle(hc + Vector2(-7.5, -1.5), 2.4 * eye_pulse + 0.6, lit_eye)
	draw_circle(hc + Vector2(8.0, -2.0), 2.7 * eye_pulse + 0.6, lit_eye)
	# Nasal cavity and teeth.
	draw_colored_polygon(PackedVector2Array([Vector2(hc.x, hc.y + 4.0), Vector2(hc.x - 3.0, hc.y + 10.0), Vector2(hc.x + 3.0, hc.y + 10.0)]), socket)
	draw_line(Vector2(hc.x - 8.0, hc.y + 17.0), Vector2(hc.x + 8.0, hc.y + 17.0), socket, 2.4, true)
	for tooth in range(4):
		var tx2 := hc.x - 6.0 + float(tooth) * 4.0
		draw_line(Vector2(tx2, hc.y + 17.0), Vector2(tx2, hc.y + 22.0), socket, 1.8, true)
	# Jagged iron crown.
	draw_line(Vector2(hc.x - 19.0, hc.y - 10.0), Vector2(hc.x + 19.0, hc.y - 10.0), dark, 7.0, true)
	draw_line(Vector2(hc.x - 19.0, hc.y - 9.0), Vector2(hc.x + 19.0, hc.y - 9.0), gold.darkened(0.2), 2.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(hc.x - 16.0, hc.y - 12.0), Vector2(hc.x - 12.0, hc.y - 32.0), Vector2(hc.x - 5.0, hc.y - 13.0)]), dark)
	draw_colored_polygon(PackedVector2Array([Vector2(hc.x - 5.0, hc.y - 13.0), Vector2(hc.x, hc.y - 40.0), Vector2(hc.x + 6.0, hc.y - 13.0)]), dark)
	draw_colored_polygon(PackedVector2Array([Vector2(hc.x + 6.0, hc.y - 13.0), Vector2(hc.x + 13.0, hc.y - 30.0), Vector2(hc.x + 17.0, hc.y - 11.0)]), dark)
	draw_circle(Vector2(hc.x, hc.y - 13.0), 3.2, accent.lightened(0.15))
	# Front arm and cog-sun scepter.
	var hand := Vector2(36.0, -108.0 + bob)
	var tip := Vector2(64.0, -146.0 + bob)
	if wind:
		if telegraph_kind == "fan":
			hand = Vector2(44.0, -146.0 + bob)
			tip = Vector2(78.0, -190.0 + bob)
		elif telegraph_kind == "beam":
			hand = Vector2(46.0, -128.0 + bob)
			tip = Vector2(98.0, -126.0 + bob)
		elif telegraph_kind == "rush":
			hand = Vector2(24.0, -102.0 + bob)
			tip = Vector2(48.0, -66.0 + bob)
	elif beam2:
		hand = Vector2(48.0, -126.0 + bob)
		tip = Vector2(102.0, -126.0 + bob)
	elif charge2:
		hand = Vector2(22.0, -102.0 + bob)
		tip = Vector2(48.0, -68.0 + bob)
	elif stagger:
		hand = Vector2(30.0, -96.0 + bob)
		tip = Vector2(56.0, -76.0 + bob)
	var front_shoulder := Vector2(25.0, -154.0 + bob)
	var front_elbow := front_shoulder.lerp(hand, 0.52) + Vector2(7.0, 5.0)
	draw_line(front_shoulder, front_elbow, coat_hi, 13.0, true)
	draw_line(front_elbow, hand, coat, 11.0, true)
	draw_circle(front_elbow, 6.0, gold.darkened(0.1))
	draw_circle(hand, 7.0, dark)
	# Staff shaft and cog-sun head.
	draw_line(hand, tip, gold.darkened(0.2), 5.0, true)
	draw_line(hand.lerp(tip, 0.15), hand.lerp(tip, 0.85), gold.lightened(0.2), 2.0, true)
	var scepter_glow := 1.0 if (wind or beam2) else 0.45
	draw_circle(tip, 17.0 + 4.0 * scepter_glow, Color(accent.r, accent.g, accent.b, 0.20))
	for tooth2 in range(6):
		var spos := tip + Vector2.RIGHT.rotated(float(tooth2) * PI / 3.0 + elapsed * 0.8) * 12.0
		draw_line(tip + Vector2.RIGHT.rotated(float(tooth2) * PI / 3.0 + elapsed * 0.8) * 9.0, spos, gold, 3.0, true)
	draw_circle(tip, 9.0, dark)
	draw_circle(tip, 7.0, accent)
	draw_circle(tip, 3.0, Color("#fff2d0"))
	if (wind and telegraph_kind == "fan") or beam2:
		var cast_pulse := 0.6 + 0.4 * sin(elapsed * 20.0)
		draw_circle(tip, 20.0 + 8.0 * cast_pulse, Color(accent.r, accent.g, accent.b, 0.26))
		draw_circle(tip, 7.0 + 3.0 * cast_pulse, Color("#fff4dc"))
	# Crimson beam during the active window.
	if beam2:
		_draw_beam(Vector2(106.0, -126.0), beam_length, accent, 28.0)
	# Phase 3: blazing eye trails and crown flame.
	if phase >= 3:
		draw_line(hc + Vector2(-8.0, -3.0), hc + Vector2(-24.0, -8.0), Color(1.0, 0.72, 0.26, 0.7), 3.0, true)
		draw_line(hc + Vector2(8.0, -3.0), hc + Vector2(26.0, -7.0), Color(1.0, 0.72, 0.26, 0.7), 3.0, true)
		draw_circle(Vector2(hc.x, hc.y - 40.0), 5.0 + 2.0 * sin(elapsed * 12.0), Color(1.0, 0.8, 0.42, 0.85))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))

# @@END@@
