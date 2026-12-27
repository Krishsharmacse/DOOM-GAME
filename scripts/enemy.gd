extends Node2D
## Lightweight enemy state machine. Visuals are procedural and original.

signal attack_player(damage: int, source_x: float, attack_radius: float)
signal projectile_requested(origin: Vector2, direction: float, damage: int)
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

func configure(enemy_kind: String, hero: Node2D, is_boss: bool = false) -> void:
	kind = enemy_kind
	target = hero
	boss_mode = is_boss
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
	health_changed.emit(health, max_health)
	queue_redraw()

func _process(delta: float) -> void:
	if defeated_flag or not is_instance_valid(target):
		return
	elapsed += delta
	attack_timer = maxf(0.0, attack_timer - delta)
	hurt_timer = maxf(0.0, hurt_timer - delta)
	var dx := target.global_position.x - global_position.x
	facing = signf(dx) if absf(dx) > 1.0 else facing

	if kind == "drone":
		_process_drone(delta, dx)
	else:
		_process_ground_enemy(delta, dx)
	queue_redraw()

func _process_drone(delta: float, dx: float) -> void:
	global_position.y = hover_origin_y + sin(elapsed * 2.2) * 17.0
	if absf(dx) > 270.0:
		global_position.x += signf(dx) * speed * delta
	elif absf(dx) < 175.0:
		global_position.x -= signf(dx) * speed * 0.7 * delta
	if absf(dx) < 620.0 and attack_timer <= 0.0:
		state = "windup"
		telegraph_timer = 0.46
		attack_timer = attack_cooldown
	if state == "windup":
		telegraph_timer -= delta
		if telegraph_timer <= 0.0:
			state = "recover"
			projectile_requested.emit(global_position + Vector2(facing * 22.0, 0.0), facing, attack_damage)
	elif state == "recover" and attack_timer < attack_cooldown - 0.55:
		state = "approach"

func _process_ground_enemy(delta: float, dx: float) -> void:
	var distance := absf(dx)
	if state == "windup":
		telegraph_timer -= delta
		if telegraph_timer <= 0.0:
			state = "recover"
			var radius := attack_range
			if boss_mode and telegraph_kind == "shockwave":
				radius = 255.0
				attack_player.emit(attack_damage + (12 if health < max_health * 0.33 else 0), global_position.x, radius)
			elif distance <= radius + 35.0:
				attack_player.emit(attack_damage, global_position.x, radius)
	elif state == "recover":
		if attack_timer <= attack_cooldown - 0.45:
			state = "approach"
	else:
		var stop_distance := attack_range * 0.72
		if distance > stop_distance:
			global_position.x += signf(dx) * speed * delta
		if attack_timer <= 0.0 and distance <= attack_range + (70.0 if boss_mode else 18.0):
			state = "windup"
			telegraph_timer = 0.62 if boss_mode else 0.38
			if boss_mode:
				telegraph_kind = "shockwave" if int(elapsed * 0.7) % 3 == 0 else "slam"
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
	health = maxi(0, health - applied)
	hurt_timer = 0.15
	state = "recover" if health > 0 else "dead"
	if not boss_mode:
		global_position.x += direction * minf(knockback * 0.10, 30.0)
	health_changed.emit(health, max_health)
	if health <= 0:
		defeated_flag = true
		defeated.emit(self, 80 if boss_mode else (18 if kind == "bulwark" else 10), boss_mode)
	queue_redraw()

func _draw() -> void:
	var flash := hurt_timer > 0.0
	var s := facing
	var steel := Color("#c6d0d4") if flash else Color("#687781")
	var dark := Color("#26333b")
	var accent := Color("#f06b3a")
	if kind == "drone":
		accent = Color("#63d4ff")
	elif kind == "elite":
		accent = Color("#d4a75c")
	elif boss_mode:
		accent = Color("#8d5be8")
		steel = Color("#657078") if not flash else Color("#edf4f6")
	if kind == "drone":
		draw_colored_polygon(PackedVector2Array([Vector2(-31, -12), Vector2(-17, -26), Vector2(20, -26), Vector2(34, -8), Vector2(27, 14), Vector2(-23, 14)]), dark)
		draw_colored_polygon(PackedVector2Array([Vector2(-18, -9), Vector2(-7, -19), Vector2(18, -17), Vector2(23, 2), Vector2(-17, 7)]), steel)
		draw_circle(Vector2(7 * s, -5), 7.0, accent)
		draw_line(Vector2(-25, -17), Vector2(-45, -28), steel, 5.0)
		draw_line(Vector2(25, -17), Vector2(45, -28), steel, 5.0)
		draw_circle(Vector2(0, 21), 4.0, Color(accent.r, accent.g, accent.b, 0.5))
	else:
		var scale_y := 1.0
		var half_w := 22.0
		var top := -95.0
		if kind == "bulwark":
			half_w = 34.0
			top = -116.0
		elif boss_mode:
			half_w = 58.0
			top = -172.0
			scale_y = 1.4
		# Legs and torso.
		draw_colored_polygon(PackedVector2Array([Vector2(-half_w * 0.65, -31), Vector2(-half_w * 0.15, -31), Vector2(-half_w * 0.22, 0), Vector2(-half_w * 0.95, 0)]), dark)
		draw_colored_polygon(PackedVector2Array([Vector2(half_w * 0.15, -31), Vector2(half_w * 0.65, -31), Vector2(half_w * 0.95, 0), Vector2(half_w * 0.22, 0)]), dark)
		draw_colored_polygon(PackedVector2Array([Vector2(-half_w, top * 0.70), Vector2(half_w, top * 0.70), Vector2(half_w * 0.92, -28), Vector2(-half_w * 0.92, -28)]), steel)
		draw_colored_polygon(PackedVector2Array([Vector2(-half_w * 1.15, top * 0.77), Vector2(-half_w * 0.55, top * 0.90), Vector2(-half_w * 0.82, top * 0.47)]), dark)
		draw_colored_polygon(PackedVector2Array([Vector2(half_w * 1.15, top * 0.77), Vector2(half_w * 0.55, top * 0.90), Vector2(half_w * 0.82, top * 0.47)]), dark)
		# Helmet / core.
		draw_colored_polygon(PackedVector2Array([Vector2(-half_w * 0.52, top), Vector2(0, top - 15.0 * scale_y), Vector2(half_w * 0.52, top), Vector2(half_w * 0.42, top + 27.0), Vector2(-half_w * 0.42, top + 27.0)]), dark)
		draw_line(Vector2(-half_w * 0.25, top + 12.0), Vector2(half_w * 0.25, top + 12.0), accent, 4.0)
		draw_circle(Vector2(0, -58.0 * scale_y), 8.0 * scale_y, accent)
		draw_line(Vector2(-half_w * 0.70, -45), Vector2(half_w * 0.70, -45), Color("#20292e"), 3.0)
		if boss_mode:
			# Colossus shoulder spikes and stone plates.
			for side in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([Vector2(side * half_w * 0.85, top * 0.72), Vector2(side * half_w * 1.45, top * 0.85), Vector2(side * half_w * 1.15, top * 0.48)]), Color("#414d54"))
				draw_line(Vector2(side * 38, -118), Vector2(side * 64, -138), accent, 4.0)
	# Telegraph indicator.
	if state == "windup":
		var radius := attack_range
		if boss_mode and telegraph_kind == "shockwave":
			radius = 255.0
		draw_arc(Vector2(0, -4), radius * 0.54, -PI * 0.18, PI * 0.18, 22, Color(1.0, 0.28, 0.13, 0.8), 4.0)
	# Small health bar above enemy / boss.
	if health < max_health or boss_mode:
		var bar_w := 94.0 if boss_mode else 52.0
		var bar_y := -205.0 if boss_mode else -137.0 if kind == "bulwark" else -118.0
		draw_rect(Rect2(Vector2(-bar_w / 2.0, bar_y), Vector2(bar_w, 6)), Color("#172027"))
		draw_rect(Rect2(Vector2(-bar_w / 2.0, bar_y), Vector2(bar_w * float(health) / float(max_health), 6)), accent)
