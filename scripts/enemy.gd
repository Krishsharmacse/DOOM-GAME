extends Node2D
## Lightweight enemy state machine. Visuals are procedural and original.

signal attack_player(damage: int, source_x: float, attack_radius: float)
signal projectile_requested(origin: Vector2, direction: float, damage: int, aim_offset: float)
signal defeated(enemy: Node2D, reward: int, was_boss: bool)
signal health_changed(current: int, maximum: int)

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
var phase2 := false

func configure(enemy_kind: String, hero: Node2D, is_boss: bool = false) -> void:
	kind = enemy_kind
	target = hero
	boss_mode = is_boss
	stagger_timer = 0.0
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
	if boss_mode:
		health = 540
		speed = 65.0
		attack_damage = 28
		attack_range = 220.0
	max_health = health
	hover_origin_y = 430.0
	hover_y = 330.0 if kind == "reaver" else 430.0
	health_changed.emit(health, max_health)
	queue_redraw()

func _process(delta: float) -> void:
	if defeated_flag or not is_instance_valid(target):
		return
	elapsed += delta
	attack_timer = maxf(0.0, attack_timer - delta)
	hurt_timer = maxf(0.0, hurt_timer - delta)
	if boss_mode and not phase2 and health <= int(float(max_health) * 0.45):
		_enter_phase2()
	var dx := target.global_position.x - global_position.x
	if absf(dx) > 1.0:
		facing = signf(dx)
	match kind:
		"drone":
			_process_drone(delta, dx)
		"reaver":
			_process_reaver(delta, dx)
		"gunner":
			_process_gunner(delta, dx)
		"sentinel":
			_process_sentinel(delta, dx)
		_:
			_process_ground_enemy(delta, dx)
	queue_redraw()

func _enter_phase2() -> void:
	phase2 = true
	speed = 84.0
	attack_cooldown = 1.45
	state = "recover"
	telegraph_kind = "slam"
	for off in [-0.45, 0.0, 0.45]:
		projectile_requested.emit(global_position + Vector2(0.0, -150.0), facing, 14, float(off))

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
	if kind == "elite" and facing == -signf(direction) and state != "windup":
		applied = maxi(1, int(round(float(applied) * 0.35)))
	if kind == "sentinel" and state != "recover":
		if facing == -signf(direction):
			applied = maxi(1, int(round(float(applied) * 0.35)))
		elif facing == signf(direction):
			applied = maxi(1, int(round(float(applied) * 1.25)))
	if boss_mode and phase2:
		applied = maxi(1, int(round(float(applied) * 0.9)))
	health = maxi(0, health - applied)
	hurt_timer = 0.15
	if kind == "sentinel":
		if state == "windup" or state == "charging":
			state = "recover"
			stagger_timer = maxf(stagger_timer, 0.7)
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
		return 80
	match kind:
		"bulwark":
			return 18
		"elite":
			return 16
		"sentinel":
			return 32
		"reaver":
			return 22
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
	elif kind == "elite":
		accent = Color("#d4a75c")
	elif kind == "sentinel":
		accent = Color("#ff5470")
	elif kind == "reaver":
		accent = Color("#c06bff")
	elif boss_mode:
		accent = Color("#8d5be8")
	if phase2:
		accent = Color("#ff4d6d")
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))
	match kind:
		"drone":
			_draw_drone(flash, accent)
		"reaver":
			_draw_reaver(flash, accent)
		"gunner":
			_draw_gunner(flash, accent)
		"sentinel":
			_draw_sentinel(flash, accent)
		"colossus":
			_draw_colossus(flash, accent)
		"bulwark":
			_draw_brute(flash, accent)
		"elite":
			_draw_elite(flash, accent)
		_:
			_draw_trooper(flash, accent)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_telegraph_and_bar(accent)

func _draw_telegraph_and_bar(accent: Color) -> void:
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
	var steel := Color("#eef4f6") if flash else Color("#687781")
	var dark := Color("#26333b")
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
	var steel := Color("#f3ecff") if flash else Color("#4a3a63")
	var dark := Color("#1e1730")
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

func _draw_gunner(flash: bool, accent: Color) -> void:
	var steel := Color("#ffe9d6") if flash else Color("#6b6f78")
	var dark := Color("#2b2e36")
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
	var steel := Color("#fff7e6") if flash else Color("#454d5c")
	var trim := Color("#e6c06a")
	var dark := Color("#1d2129")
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

# @@END@@
