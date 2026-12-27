extends CharacterBody2D
## Player controller and layered procedural cutout character.

signal attack_hit(damage: int, reach: float, knockback: float)
signal projectile_requested(origin: Vector2, direction: float, damage: int, speed: float, projectile_kind: String, piercing: bool)
signal area_attack_requested(origin: Vector2, radius: float, damage: int)
signal stats_changed
signal mode_changed(mode_name: String)
signal player_died

const MAX_HEALTH := 100
const MAX_ENERGY := 100.0
const WALK_SPEED := 160.0
const RUN_SPEED := 320.0
const JUMP_VELOCITY := -620.0
const GRAVITY := 1600.0

var health := MAX_HEALTH
var energy := MAX_ENERGY
var ultimate := 0.0
var mode_index := 0
var modes := ["MYSTIC", "ARMOR", "ARCANE"]
var facing := 1.0
var touch_axis := 0.0
var touch_shield := false
var is_active := false
var is_dead := false
var attack_timer := 0.0
var attack_cooldown := 0.0
var dash_timer := 0.0
var dash_cooldown := 0.0
var invulnerability := 0.0
var shield_active := false
var mode_cooldown := 0.0
var combo_index := 0
var combo_age := 10.0
var hurt_flash := 0.0
var coyote_time := 0.0
var animation_time := 0.0
var animation_state := "idle"
var last_attack := ""

func _ready() -> void:
	position = Vector2(180, 560)
	set_physics_process(true)
	queue_redraw()

func reset_player() -> void:
	health = MAX_HEALTH
	energy = MAX_ENERGY
	ultimate = 0.0
	mode_index = 0
	facing = 1.0
	touch_axis = 0.0
	touch_shield = false
	is_active = true
	is_dead = false
	velocity = Vector2.ZERO
	attack_timer = 0.0
	attack_cooldown = 0.0
	dash_timer = 0.0
	dash_cooldown = 0.0
	invulnerability = 0.0
	shield_active = false
	mode_cooldown = 0.0
	combo_index = 0
	combo_age = 10.0
	position = Vector2(180, 560)
	stats_changed.emit()
	mode_changed.emit(current_mode())

func current_mode() -> String:
	return str(modes[mode_index])

func set_touch_axis(value: float) -> void:
	touch_axis = clampf(value, -1.0, 1.0)

func set_touch_action(action_name: String, pressed: bool) -> void:
	if action_name == "shield":
		touch_shield = pressed
		shield_active = pressed
		if pressed:
			last_attack = "shield"
			animation_state = "shield_activation"
		queue_redraw()
		return
	if pressed:
		request_action(action_name)

func _unhandled_key_input(event: InputEvent) -> void:
	if not is_active or is_dead:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				request_action("jump")
			KEY_J:
				request_action("light")
			KEY_K:
				request_action("heavy")
			KEY_L:
				request_action("dash")
			KEY_I:
				request_action("shield")
			KEY_U:
				request_action("special")
			KEY_O:
				request_action("ultimate")
			KEY_Q, KEY_TAB:
				request_action("switch")
	elif event is InputEventKey and not event.pressed:
		if event.keycode == KEY_I:
			shield_active = false

func request_action(action_name: String) -> void:
	if not is_active or is_dead:
		return
	match action_name:
		"jump":
			if is_on_floor() or coyote_time > 0.0:
				velocity.y = JUMP_VELOCITY
				animation_state = "jump_rising"
				last_attack = "jump"
		"light":
			if attack_cooldown <= 0.0:
				_light_attack()
		"heavy":
			if attack_cooldown <= 0.0:
				_heavy_attack()
		"dash":
			if dash_cooldown <= 0.0:
				dash_timer = 0.18
				dash_cooldown = 0.70
				invulnerability = maxf(invulnerability, 0.12)
				velocity.x = facing * 560.0
				animation_state = "dash"
				last_attack = "dash"
		"shield":
			shield_active = true
			animation_state = "shield_activation"
			last_attack = "shield"
		"special":
			_special_attack()
		"ultimate":
			if ultimate >= 100.0:
				ultimate = 0.0
				energy = maxf(0.0, energy - 20.0)
				invulnerability = maxf(invulnerability, 0.8)
				area_attack_requested.emit(global_position + Vector2(0, -35), 360.0, 220)
				animation_state = "ultimate_attack"
				attack_timer = 0.85
				last_attack = "ultimate"
				stats_changed.emit()
		"switch":
			if mode_cooldown <= 0.0:
				mode_index = (mode_index + 1) % modes.size()
				mode_cooldown = 1.5
				animation_state = "shield_activation"
				mode_changed.emit(current_mode())
				stats_changed.emit()

func _light_attack() -> void:
	attack_cooldown = 0.28
	attack_timer = 0.22
	if current_mode() == "MYSTIC":
		energy = maxf(0.0, energy - 4.0)
		projectile_requested.emit(global_position + Vector2(facing * 32.0, -58.0), facing, 22, 700.0, "mystic_bolt", false)
		animation_state = "cast_projectile"
		last_attack = "light"
	elif current_mode() == "ARMOR":
		if combo_age > 0.8:
			combo_index = 0
		var damages := [18, 18, 32]
		var reaches := [78.0, 82.0, 105.0]
		var dmg := int(damages[combo_index])
		var reach := float(reaches[combo_index])
		attack_hit.emit(dmg, reach, 220.0 if combo_index == 2 else 45.0)
		animation_state = "combo_" + str(combo_index + 1)
		combo_index = (combo_index + 1) % 3
		combo_age = 0.0
		last_attack = "light"
	else:
		attack_hit.emit(12, 88.0, 45.0)
		animation_state = "combo_1"
		last_attack = "light"
	stats_changed.emit()

func _heavy_attack() -> void:
	attack_cooldown = 0.75
	attack_timer = 0.42
	last_attack = "heavy"
	if current_mode() == "MYSTIC":
		if energy < 15.0:
			return
		energy -= 15.0
		projectile_requested.emit(global_position + Vector2(facing * 40.0, -58.0), facing, 60, 920.0, "arc_beam", true)
		animation_state = "energy_beam"
	elif current_mode() == "ARMOR":
		attack_hit.emit(48, 112.0, 300.0)
		animation_state = "heavy_attack"
	else:
		attack_hit.emit(35, 96.0, 170.0)
		animation_state = "special_attack"
	stats_changed.emit()

func _special_attack() -> void:
	if current_mode() == "MYSTIC":
		if energy < 25.0:
			return
		energy -= 25.0
		area_attack_requested.emit(global_position + Vector2(facing * 35.0, -25.0), 110.0, 45)
	elif current_mode() == "ARMOR":
		if energy < 30.0:
			return
		energy -= 30.0
		area_attack_requested.emit(global_position + Vector2(0, -10.0), 130.0, 65)
	else:
		if energy < 20.0:
			return
		energy -= 20.0
		area_attack_requested.emit(global_position + Vector2(facing * 95.0, -12.0), 100.0, 50)
	attack_cooldown = 0.45
	attack_timer = 0.55
	animation_state = "special_attack"
	last_attack = "special"
	stats_changed.emit()

func add_ultimate(amount: float) -> void:
	ultimate = minf(100.0, ultimate + amount)
	stats_changed.emit()

func take_damage(amount: int, source_x: float) -> void:
	if not is_active or is_dead or invulnerability > 0.0:
		return
	var final_damage := float(amount)
	if shield_active and energy > 0.0:
		final_damage *= 0.2 if current_mode() == "ARMOR" else 0.5
		energy = maxf(0.0, energy - 5.0)
		if current_mode() == "ARMOR":
			add_ultimate(3.0)
	else:
		velocity.x = signf(global_position.x - source_x) * 165.0
		velocity.y = -125.0
	health = maxi(0, health - int(ceil(final_damage)))
	ultimate = minf(100.0, ultimate + 7.0)
	invulnerability = 0.6
	hurt_flash = 0.18
	animation_state = "damage_reaction"
	stats_changed.emit()
	if health <= 0:
		is_dead = true
		is_active = false
		animation_state = "death"
		player_died.emit()

func _physics_process(delta: float) -> void:
	if not is_active:
		return
	animation_time += delta
	attack_timer = maxf(0.0, attack_timer - delta)
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	dash_timer = maxf(0.0, dash_timer - delta)
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	invulnerability = maxf(0.0, invulnerability - delta)
	hurt_flash = maxf(0.0, hurt_flash - delta)
	mode_cooldown = maxf(0.0, mode_cooldown - delta)
	combo_age += delta
	if combo_age > 0.8:
		combo_index = 0
	energy = minf(MAX_ENERGY, energy + 4.0 * delta)

	if is_on_floor():
		coyote_time = 0.10
	else:
		coyote_time = maxf(0.0, coyote_time - delta)
		velocity.y += GRAVITY * delta

	var axis := touch_axis
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		axis = -1.0
	elif Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		axis = 1.0
	if absf(axis) > 0.12 and dash_timer <= 0.0 and attack_timer <= 0.0:
		facing = signf(axis)
		var target_speed := RUN_SPEED if Input.is_key_pressed(KEY_SHIFT) else WALK_SPEED
		velocity.x = move_toward(velocity.x, axis * target_speed, 1350.0 * delta)
		animation_state = "run" if target_speed > WALK_SPEED else "walk"
	elif dash_timer <= 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
		if attack_timer <= 0.0 and is_on_floor():
			animation_state = "idle"

	if dash_timer > 0.0:
		velocity.x = facing * 560.0
	if shield_active:
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)

	move_and_slide()
	position.x = clampf(position.x, 42.0, 5100.0)
	if position.y > 760.0:
		position.y = 560.0
		velocity = Vector2.ZERO
		take_damage(20, position.x - facing * 100.0)
	queue_redraw()

func _draw() -> void:
	var s := facing
	var bob := 0.0
	if animation_state == "idle":
		bob = sin(animation_time * 2.6) * 1.5
	elif animation_state in ["walk", "run"]:
		bob = absf(sin(animation_time * 11.0)) * 3.0
	var flash := hurt_flash > 0.0
	var metal := Color("#9ca7ad") if not flash else Color("#f6fbff")
	var dark_metal := Color("#46535d")
	var cloak := Color("#176b43")
	var trim := Color("#d0a14d")
	var glow := Color("#51ff9a")
	if current_mode() == "ARCANE":
		glow = Color("#68d5ff")
	elif current_mode() == "ARMOR":
		glow = Color("#ffc46a")

	# Rear cloak: several moving points simulate a light cloth rig.
	var wind := sin(animation_time * 4.0) * 8.0 + velocity.x * -0.025
	var cape_points := PackedVector2Array([
		Vector2(-15.0 * s, -82.0 + bob),
		Vector2(-36.0 * s, -72.0 + bob),
		Vector2((-48.0 + wind) * s, -35.0 + bob),
		Vector2((-66.0 + wind * 1.4) * s, -5.0),
		Vector2((-23.0 + wind * 0.4) * s, -17.0),
		Vector2(16.0 * s, -63.0 + bob)
	])
	draw_colored_polygon(cape_points, cloak)
	draw_polyline(cape_points, Color("#39a56b"), 3.0, true)

	# Boots and articulated legs.
	var stride := 0.0
	if animation_state in ["walk", "run", "dash"]:
		stride = sin(animation_time * 13.0) * 8.0
	draw_colored_polygon(PackedVector2Array([Vector2(-18 + stride, -28), Vector2(-3 + stride, -28), Vector2(-1 + stride, -5), Vector2(-22 + stride, -5)]), dark_metal)
	draw_colored_polygon(PackedVector2Array([Vector2(3 - stride, -28), Vector2(18 - stride, -28), Vector2(22 - stride, -5), Vector2(1 - stride, -5)]), dark_metal)
	draw_colored_polygon(PackedVector2Array([Vector2(-25 + stride, -8), Vector2(-1 + stride, -8), Vector2(-2 + stride, 0), Vector2(-30 + stride, 0)]), metal)
	draw_colored_polygon(PackedVector2Array([Vector2(1 - stride, -8), Vector2(25 - stride, -8), Vector2(30 - stride, 0), Vector2(1 - stride, 0)]), metal)
	draw_line(Vector2(-12 + stride, -27), Vector2(-11 + stride, -8), trim, 2.0)
	draw_line(Vector2(10 - stride, -27), Vector2(11 - stride, -8), trim, 2.0)

	# Torso armor and chest reactor.
	draw_colored_polygon(PackedVector2Array([Vector2(-22 * s, -87 + bob), Vector2(21 * s, -87 + bob), Vector2(27 * s, -39 + bob), Vector2(17 * s, -25), Vector2(-18 * s, -25), Vector2(-28 * s, -39 + bob)]), metal)
	draw_colored_polygon(PackedVector2Array([Vector2(-17 * s, -80 + bob), Vector2(16 * s, -80 + bob), Vector2(19 * s, -44), Vector2(-18 * s, -44)]), dark_metal)
	draw_colored_polygon(PackedVector2Array([Vector2(-10 * s, -76 + bob), Vector2(8 * s, -76 + bob), Vector2(14 * s, -48), Vector2(-14 * s, -48)]), Color("#7d8990"))
	draw_circle(Vector2(0, -63 + bob), 7.5, glow)
	draw_circle(Vector2(0, -63 + bob), 12.0, Color(glow.r, glow.g, glow.b, 0.16))
	draw_line(Vector2(-21 * s, -40), Vector2(20 * s, -40), trim, 3.0)

	# Shoulders, arms and oversized armored gauntlets.
	draw_colored_polygon(PackedVector2Array([Vector2(-30 * s, -82 + bob), Vector2(-18 * s, -92 + bob), Vector2(-7 * s, -82 + bob), Vector2(-9 * s, -67 + bob), Vector2(-29 * s, -68 + bob)]), metal)
	draw_colored_polygon(PackedVector2Array([Vector2(30 * s, -82 + bob), Vector2(18 * s, -92 + bob), Vector2(7 * s, -82 + bob), Vector2(9 * s, -67 + bob), Vector2(29 * s, -68 + bob)]), metal)
	var arm_angle := 0.0
	if animation_state in ["light_attack", "combo_1", "combo_2", "combo_3", "heavy_attack", "energy_beam", "special_attack"]:
		arm_angle = -0.42
	elif animation_state == "shield_activation":
		arm_angle = -0.8
	draw_colored_polygon(PackedVector2Array([Vector2(22 * s, -78 + bob), Vector2(36 * s, -72 + bob), Vector2((43.0 + arm_angle * 18.0) * s, -50 + bob), Vector2(29 * s, -44 + bob)]), dark_metal)
	draw_colored_polygon(PackedVector2Array([Vector2(30 * s, -51 + bob), Vector2(48 * s, -55 + bob), Vector2(55 * s, -40 + bob), Vector2(39 * s, -33 + bob)]), metal)
	draw_circle(Vector2(49 * s, -44 + bob), 9.0, glow if animation_state in ["cast_projectile", "energy_beam", "special_attack", "ultimate_attack"] else trim)
	draw_colored_polygon(PackedVector2Array([Vector2(-22 * s, -78 + bob), Vector2(-35 * s, -72 + bob), Vector2(-42 * s, -48 + bob), Vector2(-28 * s, -44 + bob)]), dark_metal)
	draw_colored_polygon(PackedVector2Array([Vector2(-32 * s, -51 + bob), Vector2(-48 * s, -55 + bob), Vector2(-54 * s, -40 + bob), Vector2(-38 * s, -33 + bob)]), metal)

	# Helmet, mask, eye slits and brow.
	draw_colored_polygon(PackedVector2Array([Vector2(-20 * s, -91 + bob), Vector2(-15 * s, -110 + bob), Vector2(0, -118 + bob), Vector2(16 * s, -110 + bob), Vector2(21 * s, -91 + bob), Vector2(15 * s, -78 + bob), Vector2(-15 * s, -78 + bob)]), metal)
	draw_colored_polygon(PackedVector2Array([Vector2(-14 * s, -105 + bob), Vector2(0, -113 + bob), Vector2(14 * s, -105 + bob), Vector2(12 * s, -89 + bob), Vector2(-12 * s, -89 + bob)]), Color("#4c5860"))
	draw_line(Vector2(-12 * s, -100 + bob), Vector2(-3 * s, -98 + bob), glow, 3.0)
	draw_line(Vector2(3 * s, -98 + bob), Vector2(12 * s, -100 + bob), glow, 3.0)
	draw_line(Vector2(-9 * s, -85 + bob), Vector2(9 * s, -85 + bob), dark_metal, 3.0)
	draw_line(Vector2(-18 * s, -91 + bob), Vector2(18 * s, -91 + bob), trim, 2.0)

	# Mode-specific ward ring and dash afterimage.
	if shield_active:
		draw_arc(Vector2(0, -56), 66.0, -1.45, 1.45, 36, Color(glow, 0.78), 5.0, true)
	if dash_timer > 0.0:
		draw_line(Vector2(-30 * s, -63), Vector2(-82 * s, -63), Color(glow, 0.55), 8.0)
	if invulnerability > 0.0 and int(animation_time * 22.0) % 2 == 0:
		draw_arc(Vector2(0, -57), 64.0, 0.0, TAU, 36, Color(0.75, 0.9, 1.0, 0.55), 2.0)
