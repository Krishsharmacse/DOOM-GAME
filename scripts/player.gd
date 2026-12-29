extends CharacterBody2D
## Player controller, flight, combo chains and layered procedural cutout rig.
## All visuals are original procedural vector art drawn in _draw().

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
const FLY_SPEED := 225.0
const JUMP_VELOCITY := -620.0
const GRAVITY := 1600.0
const FLY_MIN_Y := 300.0
const FLY_START_COST := 6.0
const FLY_DRAIN := 11.0
const ENERGY_REGEN := 4.0
const CHAIN_WINDOW := 0.9
const SHIELD_BLOCK_COST := 5.0
const SHIELD_REFLECT_RATIO := 0.6
const SHIELD_FLASH_TIME := 0.24
const MAX_FX := 90

const ARMOR_CHAIN := [
	{"anim": "armor_jab", "name": "IRON JAB", "dmg": 18, "reach": 82.0, "kb": 40.0, "cd": 0.26, "dur": 0.30, "lock": 0.10},
	{"anim": "armor_cross", "name": "GAUNTLET CROSS", "dmg": 20, "reach": 86.0, "kb": 45.0, "cd": 0.26, "dur": 0.30, "lock": 0.10},
	{"anim": "armor_roundhouse", "name": "ROUNDHOUSE KICK", "dmg": 24, "reach": 104.0, "kb": 110.0, "cd": 0.32, "dur": 0.38, "lock": 0.14},
	{"anim": "armor_axe_kick", "name": "AXE KICK", "dmg": 26, "reach": 100.0, "kb": 90.0, "cd": 0.34, "dur": 0.40, "lock": 0.14},
	{"anim": "armor_meteor", "name": "METEOR FIST", "dmg": 40, "reach": 114.0, "kb": 300.0, "cd": 0.50, "dur": 0.50, "lock": 0.16},
]
const ARCANE_CHAIN := [
	{"anim": "arcane_palm", "name": "RIFT JAB", "dmg": 12, "reach": 88.0, "kb": 35.0, "cd": 0.20, "dur": 0.24, "lock": 0.08},
	{"anim": "arcane_slip_kick", "name": "SLIP KICK", "dmg": 14, "reach": 92.0, "kb": 55.0, "cd": 0.22, "dur": 0.26, "lock": 0.10},
	{"anim": "arcane_spin_kick", "name": "PHASE KICK", "dmg": 16, "reach": 98.0, "kb": 90.0, "cd": 0.24, "dur": 0.30, "lock": 0.10},
	{"anim": "arcane_breaker", "name": "ARCANE BREAKER", "dmg": 22, "reach": 102.0, "kb": 240.0, "cd": 0.36, "dur": 0.38, "lock": 0.12},
]
const MYSTIC_CHAIN := [
	{"anim": "mystic_jab", "name": "SPIRIT JAB", "dmg": 14, "reach": 88.0, "kb": 40.0, "cd": 0.24, "dur": 0.28, "lock": 0.10},
	{"anim": "mystic_kick", "name": "SPIRIT KICK", "dmg": 16, "reach": 98.0, "kb": 90.0, "cd": 0.26, "dur": 0.32, "lock": 0.12},
	{"anim": "mystic_palm", "name": "SOUL PALM", "dmg": 24, "reach": 102.0, "kb": 220.0, "cd": 0.40, "dur": 0.42, "lock": 0.14},
]

var health := MAX_HEALTH
var energy := MAX_ENERGY
var ultimate := 0.0
var mode_index := 0
var modes := ["MYSTIC", "ARMOR", "ARCANE"]
var facing := 1.0
var touch_axis := 0.0
var touch_shield := false
var fly_thrust := false
var is_active := false
var is_dead := false
var is_flying := false
var diving := false
var dive_timer := 0.0
var attack_timer := 0.0
var attack_cooldown := 0.0
var dash_timer := 0.0
var dash_cooldown := 0.0
var dash_strike_window := 0.0
var invulnerability := 0.0
var shield_active := false
var shield_flash := 0.0
var mode_cooldown := 0.0
var combo_index := 0
var combo_age := 10.0
var chain_step := 0
var chain_age := 10.0
var chain_mode := ""
var hurt_flash := 0.0
var coyote_time := 0.0
var animation_time := 0.0
var animation_state := "idle"
var last_attack := ""
var action_anim := ""
var action_time := 0.0
var action_duration := 0.0
var move_anim := "idle"
var last_move_name := ""
var move_callout_timer := 0.0
var fx: Array[Dictionary] = []
var _fx_steps: Dictionary = {}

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
	fly_thrust = false
	is_active = true
	is_dead = false
	is_flying = false
	diving = false
	dive_timer = 0.0
	velocity = Vector2.ZERO
	attack_timer = 0.0
	attack_cooldown = 0.0
	dash_timer = 0.0
	dash_cooldown = 0.0
	dash_strike_window = 0.0
	invulnerability = 0.0
	shield_active = false
	shield_flash = 0.0
	mode_cooldown = 0.0
	combo_index = 0
	combo_age = 10.0
	chain_step = 0
	chain_age = 10.0
	chain_mode = ""
	hurt_flash = 0.0
	coyote_time = 0.0
	animation_state = "idle"
	move_anim = "idle"
	last_attack = ""
	action_anim = ""
	action_time = 0.0
	action_duration = 0.0
	last_move_name = ""
	move_callout_timer = 0.0
	fx.clear()
	_fx_steps.clear()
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
		queue_redraw()
		return
	if action_name == "jump":
		fly_thrust = pressed
		if pressed:
			request_action("jump")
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
			KEY_F:
				request_action("fly")
			KEY_J:
				request_action("light")
			KEY_K:
				request_action("heavy")
			KEY_L:
				request_action("dash")
			KEY_I:
				shield_active = true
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
			if is_flying:
				# JUMP / SPACE doubles as the ascend hold while flying.
				# Dismount with F (keyboard), HEAVY (dive kick), landing, or energy drain.
				pass
			elif diving:
				pass
			elif is_on_floor() or coyote_time > 0.0:
				velocity.y = JUMP_VELOCITY
				coyote_time = 0.0
				_begin_action("jump_rising", 0.32, 0.04, "")
			elif energy >= FLY_START_COST:
				_start_flight()
		"fly":
			if is_flying:
				_stop_flight()
			elif not diving and energy >= FLY_START_COST:
				_start_flight()
		"light":
			if attack_cooldown <= 0.0 and not diving:
				_light_attack()
		"heavy":
			if is_flying and not diving:
				_dive_kick()
			elif attack_cooldown <= 0.0 and not diving:
				_heavy_attack()
		"dash":
			if dash_cooldown <= 0.0 and not diving:
				dash_timer = 0.18
				dash_cooldown = 0.70
				dash_strike_window = 0.30
				invulnerability = maxf(invulnerability, 0.12)
				velocity.x = facing * 560.0
				last_attack = "dash"
				_spawn_fx("streak", Vector2(-20, -58), _glow_color(), 58.0, 0.22, Vector2(-180, 0), 0.0)
				_spawn_fx("ring", Vector2(0, -55), _glow_color(), 46.0, 0.2)
		"shield":
			shield_active = true
			last_attack = "shield"
		"special":
			_special_attack()
		"ultimate":
			if ultimate >= 100.0 and not diving:
				ultimate = 0.0
				energy = maxf(0.0, energy - 20.0)
				invulnerability = maxf(invulnerability, 0.8)
				attack_cooldown = maxf(attack_cooldown, 0.65)
				area_attack_requested.emit(global_position + Vector2(0, -35), 360.0, 220)
				action_anim = ""
				last_attack = "ultimate"
				chain_step = 0
				chain_age = 10.0
				combo_index = 0
				var ult_anim := "ultimate_mystic"
				var ult_name := "CELESTIAL CATACLYSM"
				var ult_time := 1.15
				if current_mode() == "ARMOR":
					ult_anim = "ultimate_armor"
					ult_name = "TITAN BREAKER"
				elif current_mode() == "ARCANE":
					ult_anim = "ultimate_arcane"
					ult_name = "RIFT TEMPEST"
					ult_time = 1.05
				_begin_action(ult_anim, ult_time, 0.55, ult_name)
				stats_changed.emit()
		"switch":
			if mode_cooldown <= 0.0:
				mode_index = (mode_index + 1) % modes.size()
				mode_cooldown = 1.5
				chain_step = 0
				chain_age = 10.0
				combo_index = 0
				_begin_action("mode_shift", 0.36, 0.04, "")
				_spawn_fx("ring", Vector2(0, -55), _glow_color(), 70.0, 0.34)
				mode_changed.emit(current_mode())
				stats_changed.emit()

func _glow_color() -> Color:
	if current_mode() == "ARCANE":
		return Color("#68d5ff")
	if current_mode() == "ARMOR":
		return Color("#ffc46a")
	return Color("#51ff9a")

func _enemy_near(reach: float, vertical: float = 175.0) -> bool:
	var g := get_parent()
	if g == null or not g.has_method("spawn_enemy"):
		return false
	var list = g.enemies
	if list == null:
		return false
	for enemy in list:
		if not is_instance_valid(enemy):
			continue
		var dx: float = enemy.global_position.x - global_position.x
		var dy: float = absf(enemy.global_position.y - global_position.y)
		if dx * facing >= -18.0 and absf(dx) <= reach and dy <= vertical:
			return true
	return false

func _light_attack() -> void:
	if dash_strike_window > 0.0 and dash_timer <= 0.06:
		dash_strike_window = 0.0
		_dash_strike()
		return
	if current_mode() == "MYSTIC" and not _enemy_near(120.0):
		_mystic_bolt_chain()
		return
	_melee_chain()

func _current_chain() -> Array:
	if current_mode() == "ARMOR":
		return ARMOR_CHAIN
	if current_mode() == "ARCANE":
		return ARCANE_CHAIN
	return MYSTIC_CHAIN

func _melee_chain() -> void:
	if chain_mode != current_mode() or chain_age > CHAIN_WINDOW:
		chain_step = 0
	var chain := _current_chain()
	var step := chain_step % chain.size()
	var move: Dictionary = chain[step]
	_apply_combo_move(move)
	chain_step = (step + 1) % chain.size()
	chain_age = 0.0
	chain_mode = current_mode()
	combo_index = chain_step
	combo_age = 0.0

func _apply_combo_move(move: Dictionary) -> void:
	attack_cooldown = float(move["cd"])
	attack_timer = float(move["lock"])
	last_attack = "light"
	attack_hit.emit(int(move["dmg"]), float(move["reach"]), float(move["kb"]))
	_begin_action(str(move["anim"]), float(move["dur"]), float(move["lock"]), str(move["name"]))
	stats_changed.emit()

func _mystic_bolt_chain() -> void:
	if chain_mode != "MYSTIC" or chain_age > CHAIN_WINDOW:
		chain_step = 0
	var step := chain_step % 3
	chain_mode = "MYSTIC"
	chain_step = (step + 1) % 3
	chain_age = 0.0
	combo_index = chain_step
	combo_age = 0.0
	last_attack = "light"
	if step == 2:
		energy = maxf(0.0, energy - 6.0)
		attack_cooldown = 0.34
		attack_timer = 0.12
		projectile_requested.emit(global_position + Vector2(facing * 34.0, -58.0 + _body_lift()), facing, 30, 820.0, "mystic_pulse", false)
		_begin_action("mystic_pulse", 0.40, 0.12, "SPIRIT PULSE")
	else:
		energy = maxf(0.0, energy - 4.0)
		attack_cooldown = 0.28
		attack_timer = 0.10
		projectile_requested.emit(global_position + Vector2(facing * 32.0, -58.0 + _body_lift()), facing, 22, 700.0, "mystic_bolt", false)
		_begin_action("mystic_bolt_1" if step == 0 else "mystic_bolt_2", 0.32, 0.10, "MYSTIC BOLT" if step == 0 else "TWIN BOLT")
	stats_changed.emit()

func _body_lift() -> float:
	return (position.y - 560.0) if position.y < 560.0 else 0.0

func _dash_strike() -> void:
	var mode := current_mode()
	attack_cooldown = 0.42
	attack_timer = 0.12
	last_attack = "light"
	chain_step = 0
	chain_age = 10.0
	combo_index = 0
	if mode == "ARMOR":
		attack_hit.emit(30, 108.0, 230.0)
		_begin_action("armor_dash_kick", 0.42, 0.14, "BLITZ KICK")
	elif mode == "ARCANE":
		attack_hit.emit(26, 108.0, 190.0)
		_begin_action("arcane_dash_kick", 0.34, 0.10, "PHASE STRIKE")
	else:
		attack_hit.emit(24, 104.0, 180.0)
		_begin_action("mystic_dash_kick", 0.36, 0.10, "BLINK KICK")
	stats_changed.emit()

func _heavy_attack() -> void:
	last_attack = "heavy"
	if current_mode() == "MYSTIC":
		if _enemy_near(132.0):
			chain_step = 0
			combo_index = 0
			chain_age = 10.0
			attack_cooldown = 0.62
			attack_timer = 0.16
			attack_hit.emit(38, 110.0, 270.0)
			_begin_action("mystic_heavy_kick", 0.58, 0.16, "DRAGON KICK")
			stats_changed.emit()
			return
		if energy < 15.0:
			last_attack = ""
			return
		chain_step = 0
		combo_index = 0
		chain_age = 10.0
		energy -= 15.0
		attack_cooldown = 0.75
		attack_timer = 0.16
		projectile_requested.emit(global_position + Vector2(facing * 40.0, -58.0 + _body_lift()), facing, 60, 920.0, "arc_beam", true)
		_begin_action("mystic_beam", 0.62, 0.16, "ARC BEAM")
	elif current_mode() == "ARMOR":
		var linked := chain_age <= CHAIN_WINDOW and chain_step >= 2
		if linked:
			attack_cooldown = 0.85
			attack_timer = 0.20
			attack_hit.emit(62, 120.0, 360.0)
			_begin_action("armor_rising_kick", 0.70, 0.20, "RISING TITAN KICK")
		else:
			attack_cooldown = 0.75
			attack_timer = 0.16
			attack_hit.emit(48, 112.0, 300.0)
			_begin_action("armor_heavy", 0.60, 0.16, "TITAN HAYMAKER")
	else:
		var linked_arcane := chain_age <= CHAIN_WINDOW and chain_step >= 2
		if linked_arcane:
			attack_cooldown = 0.72
			attack_timer = 0.16
			attack_hit.emit(46, 114.0, 290.0)
			_begin_action("arcane_cyclone_kick", 0.58, 0.16, "CYCLONE KICK")
		else:
			attack_cooldown = 0.62
			attack_timer = 0.14
			attack_hit.emit(35, 98.0, 180.0)
			_begin_action("arcane_heavy", 0.52, 0.14, "RIFT BREAKER")
	chain_step = 0
	combo_index = 0
	chain_age = 10.0
	stats_changed.emit()

func _special_attack() -> void:
	if diving:
		return
	var mode := current_mode()
	var cost := 25.0 if mode == "MYSTIC" else (30.0 if mode == "ARMOR" else 20.0)
	if energy < cost:
		return
	energy -= cost
	attack_cooldown = 0.45
	attack_timer = 0.25
	last_attack = "special"
	chain_step = 0
	chain_age = 10.0
	combo_index = 0
	if mode == "MYSTIC":
		area_attack_requested.emit(global_position + Vector2(facing * 35.0, -25.0), 110.0, 45)
		_begin_action("special_mystic", 0.92, 0.28, "ARCANE NOVA")
	elif mode == "ARMOR":
		area_attack_requested.emit(global_position + Vector2(0, -10.0), 130.0, 65)
		_begin_action("special_armor", 0.94, 0.30, "SEISMIC HAMMERFIST")
	else:
		area_attack_requested.emit(global_position + Vector2(facing * 95.0, -12.0), 100.0, 50)
		_begin_action("special_arcane", 0.84, 0.26, "RIFT KICK")
	stats_changed.emit()

func _dive_kick() -> void:
	is_flying = false
	diving = true
	dive_timer = 0.6
	attack_cooldown = 0.65
	attack_timer = 0.2
	invulnerability = maxf(invulnerability, 0.14)
	velocity = Vector2(facing * 310.0, 560.0)
	last_attack = "dive"
	chain_step = 0
	chain_age = 10.0
	combo_index = 0
	_begin_action("dive_kick", 0.6, 0.2, "DIVE KICK")
	_spawn_fx("ring", Vector2(0, -25), _glow_color(), 54.0, 0.26)
	_spawn_fx("streak", Vector2(0, -90), _glow_color(), 64.0, 0.24, Vector2(-120, -260), 1.4)
	stats_changed.emit()

func _finish_dive_kick() -> void:
	if not diving:
		return
	diving = false
	dive_timer = 0.0
	velocity.x *= 0.2
	velocity.y = 0.0
	var dmg := 42
	if current_mode() == "ARMOR":
		dmg = 58
	elif current_mode() == "ARCANE":
		dmg = 48
	last_attack = "dive"
	area_attack_requested.emit(global_position + Vector2(0, -16), 125.0, dmg)
	_begin_action("dive_land", 0.28, 0.10, "DIVE KICK")
	stats_changed.emit()

func _start_flight() -> void:
	if is_flying or diving:
		return
	if energy < FLY_START_COST:
		return
	is_flying = true
	energy = maxf(0.0, energy - FLY_START_COST)
	velocity.y = -110.0
	velocity.x *= 0.6
	action_anim = ""
	animation_state = "flying"
	_spawn_fx("ring", Vector2(0, -42), _glow_color(), 78.0, 0.34)
	_spawn_fx("sigil", Vector2(0, -4), _glow_color(), 52.0, 0.38)
	stats_changed.emit()

func _stop_flight() -> void:
	if not is_flying:
		return
	is_flying = false
	_spawn_fx("ring", Vector2(0, -40), _glow_color(), 52.0, 0.24)
	if action_anim == "":
		animation_state = "fall"

func add_ultimate(amount: float) -> void:
	ultimate = minf(100.0, ultimate + amount)
	stats_changed.emit()

func heal(amount: int) -> int:
	# Restores health up to MAX_HEALTH and returns the amount actually healed.
	var before := health
	health = mini(MAX_HEALTH, health + maxi(0, amount))
	if health != before:
		stats_changed.emit()
	return health - before

func restore_energy(amount: float) -> float:
	# Restores energy up to MAX_ENERGY and returns the energy actually added.
	var before := energy
	energy = minf(MAX_ENERGY, energy + maxf(0.0, amount))
	if not is_equal_approx(energy, before):
		stats_changed.emit()
	return energy - before

func take_damage(amount: int, source_x: float) -> void:
	if not is_active or is_dead or invulnerability > 0.0:
		return
	var final_damage := float(amount)
	if shield_active and energy > 0.0:
		final_damage *= 0.2 if current_mode() == "ARMOR" else 0.5
		energy = maxf(0.0, energy - SHIELD_BLOCK_COST)
		_ward_block_fx(source_x)
		if current_mode() == "ARMOR":
			add_ultimate(3.0)
	else:
		velocity.x = signf(global_position.x - source_x) * 165.0
		velocity.y = -125.0
		_stop_flight()
	health = maxi(0, health - int(ceil(final_damage)))
	ultimate = minf(100.0, ultimate + 7.0)
	invulnerability = 0.6
	hurt_flash = 0.18
	if health <= 0:
		is_dead = true
		is_active = false
		is_flying = false
		diving = false
		action_anim = ""
		animation_state = "death"
		player_died.emit()
	stats_changed.emit()

func guard_projectile(damage: int, source_x: float) -> int:
	# Called when an enemy fire bolt reaches the hero while guarding.
	# Spends shield energy, raises the deflect flash and returns the reflected
	# bolt damage (60 % of the incoming hit); 0 means the hero was not guarding.
	if is_dead or not shield_active or energy <= 0.0:
		return 0
	energy = maxf(0.0, energy - SHIELD_BLOCK_COST)
	_ward_block_fx(source_x)
	add_ultimate(3.0 if current_mode() == "ARMOR" else 2.0)
	return maxi(1, int(round(float(damage) * SHIELD_REFLECT_RATIO)))

func _ward_block_fx(source_x: float) -> void:
	shield_flash = maxf(shield_flash, SHIELD_FLASH_TIME)
	var side := signf(source_x - global_position.x)
	if side == 0.0:
		side = facing
	var local := Vector2(side * facing * 34.0, -56.0)
	var g := _glow_color()
	_spawn_fx("ring", local, g, 58.0, 0.28)
	_spawn_fx("slash", local, Color("#fff0cc"), 76.0, 0.22, Vector2.ZERO, 0.0)
	_spawn_sparks(local, 7, g, 215.0, 0.26, Vector2.ZERO, 1.5, 0.0, 4.5)

func _physics_process(delta: float) -> void:
	if not is_active:
		return
	animation_time += delta
	attack_timer = maxf(0.0, attack_timer - delta)
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	dash_timer = maxf(0.0, dash_timer - delta)
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	dash_strike_window = maxf(0.0, dash_strike_window - delta)
	invulnerability = maxf(0.0, invulnerability - delta)
	hurt_flash = maxf(0.0, hurt_flash - delta)
	shield_flash = maxf(0.0, shield_flash - delta)
	mode_cooldown = maxf(0.0, mode_cooldown - delta)
	move_callout_timer = maxf(0.0, move_callout_timer - delta)
	if diving:
		dive_timer = maxf(0.0, dive_timer - delta)
	combo_age += delta
	chain_age += delta
	if combo_age > 0.8:
		combo_index = 0
	if chain_age > CHAIN_WINDOW:
		chain_step = 0
	if action_anim != "":
		action_time += delta
		_tick_action_fx()
		if action_time >= action_duration:
			action_anim = ""
			action_time = 0.0
	_update_fx(delta)
	if not is_flying:
		energy = minf(MAX_ENERGY, energy + ENERGY_REGEN * delta)

	var axis := touch_axis
	var using_touch := absf(touch_axis) > 0.01
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		axis = -1.0
		using_touch = false
	elif Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		axis = 1.0
		using_touch = false
	var running := Input.is_key_pressed(KEY_SHIFT) or (using_touch and absf(touch_axis) > 0.85)
	var ascend := fly_thrust or Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_W)
	var descend := Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_CTRL)

	if dash_timer > 0.0:
		velocity.x = facing * 560.0
	elif diving:
		velocity.x = facing * 310.0
	else:
		var can_steer := is_flying or attack_timer <= 0.0
		if absf(axis) > 0.12 and can_steer:
			facing = signf(axis)
			var target_speed := FLY_SPEED if is_flying else (RUN_SPEED if running else WALK_SPEED)
			velocity.x = move_toward(velocity.x, axis * target_speed, (1350.0 if not is_flying else 1100.0) * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, (1500.0 if not is_flying else 1000.0) * delta)
		if shield_active:
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)

	var was_floor := is_on_floor()
	if is_flying:
		if diving:
			is_flying = false
		else:
			var target_vy := 10.0
			if ascend:
				target_vy = -215.0
			elif descend:
				target_vy = 250.0
			velocity.y = move_toward(velocity.y, target_vy, 1050.0 * delta)
			energy = maxf(0.0, energy - FLY_DRAIN * delta)
			if energy <= 0.0:
				_stop_flight()
	if not is_flying:
		if was_floor and velocity.y >= 0.0:
			coyote_time = 0.10
			velocity.y = 0.0
		elif diving:
			coyote_time = 0.0
			velocity.y = minf(velocity.y + GRAVITY * 0.75 * delta, 820.0)
		else:
			coyote_time = maxf(0.0, coyote_time - delta)
			velocity.y += GRAVITY * delta

	move_and_slide()
	if is_flying:
		if position.y < FLY_MIN_Y:
			position.y = FLY_MIN_Y
			if velocity.y < 0.0:
				velocity.y = 0.0
		if is_on_floor():
			_stop_flight()
	if diving and is_on_floor():
		_finish_dive_kick()
	position.x = clampf(position.x, 42.0, 5100.0)
	if position.y > 760.0:
		is_flying = false
		diving = false
		dive_timer = 0.0
		position.y = 560.0
		velocity = Vector2.ZERO
		take_damage(20, position.x - facing * 100.0)

	if action_anim == "":
		var next_state := "idle"
		if hurt_flash > 0.0:
			next_state = "damage_reaction"
		elif diving:
			next_state = "dive_kick"
		elif is_flying:
			next_state = "flying"
		elif dash_timer > 0.0:
			next_state = "dash"
		elif not is_on_floor():
			next_state = "jump_rising" if velocity.y < -20.0 else "fall"
		elif shield_active:
			next_state = "guard"
		elif absf(axis) > 0.12 and absf(velocity.x) > 25.0:
			next_state = "run" if running else "walk"
		animation_state = next_state
		move_anim = next_state
	queue_redraw()

func _begin_action(kind: String, duration: float, lock: float, move_name: String) -> void:
	action_anim = kind
	action_time = 0.0
	action_duration = maxf(0.05, duration)
	animation_state = kind
	attack_timer = maxf(attack_timer, lock)
	_fx_steps.clear()
	if move_name != "":
		last_move_name = move_name
		move_callout_timer = 1.25

# ---------------------------------------------------------------------------
# Local visual effects
# ---------------------------------------------------------------------------

func _spawn_fx(kind: String, pos: Vector2, color: Color, size: float, life: float, vel: Vector2 = Vector2.ZERO, angle: float = 0.0) -> void:
	if fx.size() >= MAX_FX:
		fx.pop_front()
	fx.append({"kind": kind, "pos": pos, "vel": vel, "color": color, "size": size, "life": life, "t": 0.0, "angle": angle})

func _spawn_sparks(pos: Vector2, count: int, color: Color, speed: float, life: float, base_vel: Vector2 = Vector2.ZERO, spread: float = TAU, direction: float = 0.0, size: float = 5.0) -> void:
	for i in range(count):
		var ang := direction + (randf() - 0.5) * spread
		if spread >= TAU - 0.01:
			ang = randf() * TAU
		var sp := speed * randf_range(0.45, 1.0)
		_spawn_fx("spark", pos, color, size * randf_range(0.7, 1.2), life * randf_range(0.7, 1.15), base_vel + Vector2(cos(ang), sin(ang)) * sp)

func _update_fx(delta: float) -> void:
	for i in range(fx.size() - 1, -1, -1):
		var f: Dictionary = fx[i]
		f["t"] = float(f["t"]) + delta
		var vel: Vector2 = f["vel"]
		var pos: Vector2 = f["pos"]
		var kind := str(f["kind"])
		if kind == "shard":
			# Rock debris kicked up by the Seismic Hammerfist arcs under gravity.
			vel.y += 560.0 * delta
			vel.x *= maxf(0.0, 1.0 - 0.9 * delta)
			f["vel"] = vel
		if vel != Vector2.ZERO and kind != "orb":
			f["pos"] = pos + vel * delta
		if float(f["t"]) >= float(f["life"]):
			fx.remove_at(i)
		else:
			fx[i] = f

func _fx_once(token: String) -> bool:
	if _fx_steps.has(token):
		return false
	_fx_steps[token] = true
	return true

func _tick_action_fx() -> void:
	var t := action_time
	var g := _glow_color()
	var gold := Color("#ffe0a3")
	match action_anim:
		"armor_jab", "armor_cross":
			if t >= 0.06 and _fx_once("hit"):
				_spawn_fx("slash", Vector2(0, -58), gold, 76.0, 0.16, Vector2.ZERO, 0.0)
				_spawn_sparks(Vector2(76, -62), 3, g, 150.0, 0.18, Vector2.ZERO, 1.1, 0.0)
		"armor_roundhouse":
			if t >= 0.09 and _fx_once("hit"):
				_spawn_fx("slash", Vector2(0, -58), gold, 94.0, 0.22, Vector2.ZERO, 0.0)
				_spawn_sparks(Vector2(90, -58), 5, g, 190.0, 0.22, Vector2.ZERO, 1.2, 0.0)
		"armor_axe_kick":
			if t >= 0.11 and _fx_once("hit"):
				_spawn_fx("slash", Vector2(0, -58), gold, 96.0, 0.22, Vector2.ZERO, 0.85)
				_spawn_fx("ring", Vector2(72, -10), g, 46.0, 0.24)
				_spawn_sparks(Vector2(64, -20), 4, g, 170.0, 0.2, Vector2.ZERO, 1.3, 0.7)
		"armor_meteor":
			if t >= 0.16 and _fx_once("hit"):
				_spawn_fx("slash", Vector2(0, -58), Color("#ffd27a"), 108.0, 0.26, Vector2.ZERO, 0.45)
				_spawn_fx("ring", Vector2(58, -48), g, 74.0, 0.28)
				_spawn_fx("ring", Vector2(0, -58), Color("#fff3d6"), 110.0, 0.2)
				_spawn_sparks(Vector2(78, -50), 6, g, 230.0, 0.26, Vector2.ZERO, 1.4, 0.3)
		"armor_heavy":
			if t >= 0.25 and _fx_once("hit"):
				_spawn_fx("slash", Vector2(0, -58), Color("#ffcf7a"), 112.0, 0.26, Vector2.ZERO, 0.0)
				_spawn_fx("ring", Vector2(70, -58), g, 68.0, 0.26)
				_spawn_fx("streak", Vector2(86, -58), Color("#fff0cc"), 80.0, 0.2, Vector2(240, 0), 0.0)
				_spawn_sparks(Vector2(92, -58), 6, g, 240.0, 0.26, Vector2.ZERO, 1.2, 0.0)
		"armor_rising_kick":
			if t >= 0.14 and _fx_once("hit"):
				_spawn_fx("slash", Vector2(0, -58), Color("#ffd27a"), 94.0, 0.26, Vector2.ZERO, -1.15)
				_spawn_fx("slash", Vector2(0, -58), Color("#fff0cc"), 66.0, 0.22, Vector2.ZERO, -1.4)
				_spawn_fx("streak", Vector2(50, -30), Color("#ffe6b0"), 70.0, 0.28, Vector2(40, -280), -0.85)
				_spawn_fx("ring", Vector2(30, -30), g, 62.0, 0.3)
				_spawn_sparks(Vector2(52, -78), 6, g, 230.0, 0.28, Vector2(0, -60), 1.2, -1.2)
		"armor_dash_kick", "arcane_dash_kick", "mystic_dash_kick":
			if t >= 0.04 and _fx_once("s0"):
				_spawn_fx("slash", Vector2(0, -58), g, 96.0, 0.22, Vector2.ZERO, 0.0)
				_spawn_fx("streak", Vector2(-30, -58), Color("#fff0cc"), 64.0, 0.2, Vector2(-240, 0), 0.0)
			if t >= 0.14 and _fx_once("s1"):
				_spawn_fx("streak", Vector2(-46, -42), g, 52.0, 0.18, Vector2(-260, 0), 0.0)
				_spawn_sparks(Vector2(84, -58), 4, g, 200.0, 0.2, Vector2.ZERO, 1.1, 0.0)
		"dive_kick":
			if t >= 0.03 and _fx_once("d0"):
				_spawn_fx("slash", Vector2(0, -58), g, 86.0, 0.24, Vector2.ZERO, 1.3)
				_spawn_fx("streak", Vector2(0, -84), g, 70.0, 0.24, Vector2(0, -220), 1.57)
			if t >= 0.12 and _fx_once("d1"):
				_spawn_fx("streak", Vector2(-24, -20), g, 58.0, 0.2, Vector2(-60, -160), 1.4)
				_spawn_fx("streak", Vector2(28, -42), Color("#fff0cc"), 52.0, 0.2, Vector2(40, -180), 1.5)
			if t >= 0.22 and _fx_once("d2"):
				_spawn_fx("ring", Vector2(0, -40), g, 72.0, 0.24)
		"dive_land":
			if t >= 0.02 and _fx_once("land"):
				_spawn_fx("ring", Vector2(0, -4), g, 140.0, 0.34)
				_spawn_fx("ring", Vector2(0, -8), Color("#fff0cc"), 84.0, 0.24)
				_spawn_fx("crack", Vector2(0, 0), gold, 150.0, 0.5)
				_spawn_sparks(Vector2(0, -12), 12, g, 260.0, 0.34, Vector2.ZERO, PI * 1.2, -PI * 0.5)
		"arcane_palm", "mystic_jab":
			if t >= 0.05 and _fx_once("hit"):
				_spawn_fx("slash", Vector2(0, -58), g, 72.0, 0.16, Vector2.ZERO, 0.0)
				_spawn_fx("ring", Vector2(70, -60), g, 34.0, 0.16)
				_spawn_sparks(Vector2(72, -60), 3, g, 190.0, 0.16, Vector2.ZERO, 1.0, 0.0)
		"arcane_slip_kick", "mystic_kick":
			if t >= 0.06 and _fx_once("hit"):
				_spawn_fx("slash", Vector2(0, -58), g, 82.0, 0.18, Vector2.ZERO, 0.35)
				_spawn_sparks(Vector2(76, -46), 4, g, 180.0, 0.18, Vector2.ZERO, 1.1, 0.25)
		"arcane_spin_kick":
			if t >= 0.07 and _fx_once("hit"):
				_spawn_fx("slash", Vector2(0, -58), g, 90.0, 0.2, Vector2.ZERO, 0.0)
				_spawn_fx("slash", Vector2(0, -58), Color("#d8f6ff"), 68.0, 0.2, Vector2.ZERO, -0.35)
				_spawn_fx("streak", Vector2(40, -58), g, 46.0, 0.18, Vector2(180, 0), -0.25)
		"arcane_breaker", "mystic_palm":
			if t >= 0.10 and _fx_once("hit"):
				_spawn_fx("slash", Vector2(0, -58), g, 100.0, 0.24, Vector2.ZERO, 0.0)
				_spawn_fx("ring", Vector2(62, -56), g, 60.0, 0.24)
				_spawn_sparks(Vector2(78, -56), 7, g, 220.0, 0.24, Vector2.ZERO, 1.3, 0.0)
		"arcane_heavy":
			if t >= 0.2 and _fx_once("hit"):
				_spawn_fx("slash", Vector2(0, -58), g, 104.0, 0.24, Vector2.ZERO, 0.0)
				_spawn_fx("slash", Vector2(0, -58), Color("#e9fbff"), 78.0, 0.2, Vector2.ZERO, 0.0)
				_spawn_fx("ring", Vector2(68, -58), g, 62.0, 0.24)
				_spawn_sparks(Vector2(84, -58), 6, g, 220.0, 0.24, Vector2.ZERO, 1.2, 0.0)
		"arcane_cyclone_kick":
			if t >= 0.1 and _fx_once("c0"):
				_spawn_fx("slash", Vector2(0, -58), g, 100.0, 0.2, Vector2.ZERO, 0.0)
				_spawn_fx("slash", Vector2(0, -58), Color("#e9fbff"), 80.0, 0.18, Vector2.ZERO, -0.35)
			if t >= 0.22 and _fx_once("c1"):
				_spawn_fx("slash", Vector2(0, -64), g, 112.0, 0.22, Vector2.ZERO, -0.35)
				_spawn_fx("ring", Vector2(0, -58), g, 92.0, 0.24)
				_spawn_fx("streak", Vector2(-20, -64), Color("#e9fbff"), 72.0, 0.2, Vector2(200, -120), -0.5)
			if t >= 0.36 and _fx_once("c2"):
				_spawn_sparks(Vector2(60, -56), 7, g, 230.0, 0.24, Vector2.ZERO, 1.4, -0.2)
		"mystic_heavy_kick":
			if t >= 0.11 and _fx_once("hit"):
				_spawn_fx("slash", Vector2(0, -58), g, 96.0, 0.24, Vector2.ZERO, -0.7)
				_spawn_fx("ring", Vector2(52, -50), g, 64.0, 0.24)
				_spawn_fx("streak", Vector2(44, -44), Color("#f2fff8"), 74.0, 0.24, Vector2(70, -240), -1.15)
				_spawn_sparks(Vector2(58, -66), 6, g, 220.0, 0.26, Vector2.ZERO, 1.3, -1.0)
		"mystic_bolt_1", "mystic_bolt_2":
			if t >= 0.04 and _fx_once("cast"):
				var hand := Vector2(48, -62)
				_spawn_fx("ring", hand, g, 28.0, 0.18)
				_spawn_fx("streak", hand, Color("#d8ffe9"), 36.0, 0.16, Vector2(140, 0), 0.0)
				_spawn_fx("sigil", hand, g, 20.0, 0.2)
		"mystic_pulse":
			if t >= 0.05 and _fx_once("cast"):
				var hand2 := Vector2(52, -62)
				_spawn_fx("ring", hand2, g, 44.0, 0.22)
				_spawn_fx("slash", Vector2(0, -58), g, 84.0, 0.2, Vector2.ZERO, 0.0)
				_spawn_fx("streak", hand2, Color("#e6fff1"), 64.0, 0.2, Vector2(180, 0), 0.0)
				_spawn_sparks(hand2, 4, g, 170.0, 0.2, Vector2.ZERO, 0.9, 0.0)
		"mystic_beam":
			if t >= 0.03 and _fx_once("b0"):
				_spawn_fx("ring", Vector2(48, -60), g, 48.0, 0.3)
				_spawn_fx("sigil", Vector2(50, -60), Color("#d8ffe9"), 34.0, 0.42)
				_spawn_fx("streak", Vector2(54, -60), Color("#eafff2"), 120.0, 0.28, Vector2(120, 0), 0.0)
				_spawn_sparks(Vector2(56, -60), 6, g, 190.0, 0.3, Vector2.ZERO, 0.8, 0.0)
			if t >= 0.16 and _fx_once("b1"):
				_spawn_fx("ring", Vector2(66, -60), g, 64.0, 0.26)
				_spawn_fx("streak", Vector2(30, -60), g, 90.0, 0.22, Vector2(160, 0), 0.0)
		"mode_shift":
			if t >= 0.04 and _fx_once("m0"):
				_spawn_fx("sigil", Vector2(0, -58), g, 56.0, 0.34)
				_spawn_sparks(Vector2(0, -60), 8, g, 150.0, 0.3)
		"special_mystic":
			if t >= 0.02 and _fx_once("sigil0"):
				_spawn_fx("sigil", Vector2(0, -4), g, 126.0, 0.94)
				_spawn_fx("ring", Vector2(0, -58), g, 86.0, 0.36)
				_spawn_fx("sigil", Vector2(0, -74), Color("#d8ffe9"), 64.0, 0.5)
			if t >= 0.06 and _fx_once("gather1"):
				for i in range(6):
					var ga := float(i) * TAU / 6.0 + 0.3
					var gdir := Vector2(cos(ga), sin(ga))
					_spawn_fx("spark", Vector2(0, -58) + gdir * Vector2(96.0, 78.0), g, 5.5, 0.24, -gdir * 300.0)
			if t >= 0.14 and _fx_once("gather2"):
				_spawn_fx("sigil", Vector2(0, -66), Color("#eafff2"), 46.0, 0.34)
				_spawn_fx("orb", Vector2(0, -62), Color("#c8ffe0"), 46.0, 0.44, Vector2(10.0, 0.0), 0.0)
				_spawn_fx("orb", Vector2(0, -62), g, 46.0, 0.44, Vector2(-9.0, 0.0), PI)
				for i in range(6):
					var ga2 := float(i) * TAU / 6.0 + 0.8
					var gdir2 := Vector2(cos(ga2), sin(ga2))
					_spawn_fx("spark", Vector2(0, -58) + gdir2 * Vector2(70.0, 58.0), Color("#eafff2"), 4.5, 0.2, -gdir2 * 320.0)
			if t >= 0.22 and _fx_once("gather3"):
				_spawn_fx("ring", Vector2(0, -58), Color("#eafff2"), 42.0, 0.16)
				_spawn_fx("streak", Vector2(0, -112), g, 58.0, 0.18, Vector2(0, 200), -1.57)
			if t >= 0.29 and _fx_once("burst"):
				_spawn_fx("column", Vector2(0, -4), g, 290.0, 0.5)
				_spawn_fx("column", Vector2(0, -14), Color("#eafff2"), 220.0, 0.4)
				_spawn_fx("ring", Vector2(0, -58), g, 178.0, 0.46)
				_spawn_fx("ring", Vector2(0, -58), Color("#ffffff"), 112.0, 0.32)
				_spawn_fx("sigil", Vector2(0, -58), Color("#d8ffe9"), 158.0, 0.5)
				_spawn_fx("slash", Vector2(0, -58), Color("#eafff2"), 120.0, 0.26, Vector2.ZERO, 1.57)
				_spawn_fx("slash", Vector2(0, -58), g, 98.0, 0.24, Vector2.ZERO, 0.0)
				_spawn_sparks(Vector2(0, -56), 18, g, 320.0, 0.48, Vector2.ZERO, TAU, 0.0, 6.0)
				for i in range(4):
					var oa := float(i) * TAU / 4.0 + 0.6
					_spawn_fx("orb", Vector2(0, -58), g if i % 2 == 0 else Color("#eafff2"), 96.0, 0.56, Vector2(7.5 if i % 2 == 0 else -7.0, 0.0), oa)
			if t >= 0.44 and _fx_once("pulse1"):
				_spawn_fx("ring", Vector2(0, -58), g, 140.0, 0.34)
				_spawn_fx("sigil", Vector2(12, -68), Color("#eafff2"), 92.0, 0.4)
				_spawn_sparks(Vector2(0, -58), 8, Color("#d8ffe9"), 240.0, 0.32, Vector2.ZERO, TAU, 0.0, 4.5)
			if t >= 0.60 and _fx_once("pulse2"):
				_spawn_fx("ring", Vector2(0, -58), g, 124.0, 0.3)
				_spawn_fx("ring", Vector2(0, -4), g, 190.0, 0.34)
				_spawn_fx("orb", Vector2(0, -62), g, 58.0, 0.34, Vector2(8.0, 0.0), 0.0)
			if t >= 0.76 and _fx_once("after"):
				_spawn_fx("ring", Vector2(0, -58), g, 188.0, 0.3)
				_spawn_fx("sigil", Vector2(0, -4), g, 112.0, 0.34)
		"special_armor":
			if t >= 0.02 and _fx_once("charge"):
				_spawn_fx("ring", Vector2(0, -4), g, 78.0, 0.36)
				_spawn_fx("sigil", Vector2(0, -4), Color("#ffe0a3"), 76.0, 0.46)
				_spawn_sparks(Vector2(0, -4), 6, g, 130.0, 0.34, Vector2.ZERO, PI * 0.9, -PI * 0.5, 5.0)
			if t >= 0.10 and _fx_once("raise1"):
				_spawn_fx("ring", Vector2(6, -112), Color("#fff0cc"), 46.0, 0.28)
				_spawn_fx("sigil", Vector2(6, -112), g, 40.0, 0.36)
				_spawn_fx("orb", Vector2(6, -116), Color("#fff0cc"), 26.0, 0.34, Vector2(14.0, 0.0), 0.0)
			if t >= 0.20 and _fx_once("raise2"):
				_spawn_fx("ring", Vector2(6, -118), g, 66.0, 0.3)
				_spawn_fx("sigil", Vector2(6, -118), Color("#ffe0a3"), 62.0, 0.34)
				for i in range(7):
					var ha := -PI * 0.5 + (float(i) - 3.0) * 0.24
					_spawn_fx("spark", Vector2(6, -118) + Vector2(cos(ha), sin(ha)) * 44.0, g, 5.0, 0.2, Vector2(cos(ha), sin(ha)) * -220.0)
			if t >= 0.30 and _fx_once("leap"):
				_spawn_fx("ring", Vector2(0, -4), g, 96.0, 0.26)
				_spawn_fx("streak", Vector2(0, -24), Color("#fff0cc"), 86.0, 0.26, Vector2(0, -300), -1.57)
				_spawn_fx("slash", Vector2(4, -112), g, 108.0, 0.2, Vector2.ZERO, 1.57)
			if t >= 0.42 and _fx_once("slam"):
				_spawn_fx("star", Vector2(0, -8), Color("#fff0cc"), 190.0, 0.34, Vector2.ZERO, 0.2)
				_spawn_fx("groundwave", Vector2(0, -2), g, 330.0, 0.56)
				_spawn_fx("groundwave", Vector2(0, -2), Color("#fff0cc"), 220.0, 0.4)
				_spawn_fx("ring", Vector2(0, -4), g, 192.0, 0.46)
				_spawn_fx("ring", Vector2(0, -6), Color("#fff0cc"), 124.0, 0.32)
				_spawn_fx("ring", Vector2(0, -58), Color("#ffe0a3"), 86.0, 0.24)
				_spawn_fx("crack", Vector2(0, 0), Color("#ffd27a"), 250.0, 0.74)
				_spawn_fx("slash", Vector2(0, -28), Color("#fff0cc"), 136.0, 0.24, Vector2.ZERO, 1.57)
				_spawn_sparks(Vector2(0, -10), 20, g, 340.0, 0.5, Vector2.ZERO, PI * 1.3, -PI * 0.5, 7.0)
				for i in range(10):
					var sx := (float(i) - 4.5) * 11.0 + sin(float(i) * 2.3) * 9.0
					var svx := signf(sx) * (90.0 + float(i % 3) * 70.0)
					var svy := -250.0 - float(i % 4) * 55.0
					_spawn_fx("shard", Vector2(sx * 0.5, -8.0), Color("#ffd27a") if i % 3 == 0 else Color("#c98b4b"), 9.0 + float(i % 3) * 3.0, 0.62, Vector2(svx, svy), float(i) * 1.3)
			if t >= 0.58 and _fx_once("after"):
				_spawn_fx("ring", Vector2(0, -4), g, 248.0, 0.36)
				_spawn_fx("groundwave", Vector2(0, -2), g, 290.0, 0.36)
				_spawn_sparks(Vector2(0, -8), 8, Color("#ffe0a3"), 220.0, 0.3, Vector2.ZERO, PI, -PI * 0.5, 4.5)
			if t >= 0.76 and _fx_once("settle"):
				_spawn_fx("sigil", Vector2(0, -4), Color("#ffe0a3"), 96.0, 0.3)
		"special_arcane":
			if t >= 0.02 and _fx_once("coil"):
				_spawn_fx("sigil", Vector2(0, -4), g, 84.0, 0.4)
				_spawn_fx("ring", Vector2(0, -58), g, 66.0, 0.26)
				_spawn_fx("sigil", Vector2(6, -60), Color("#e9fbff"), 44.0, 0.34)
				for i in range(4):
					var ca := float(i) * TAU / 4.0 + 0.5
					var cdir := Vector2(cos(ca), sin(ca))
					_spawn_fx("spark", Vector2(6, -58) + cdir * Vector2(84.0, 70.0), Color("#e9fbff"), 5.0, 0.22, -cdir * 280.0)
			if t >= 0.13 and _fx_once("coil2"):
				_spawn_fx("ring", Vector2(18, -58), Color("#e9fbff"), 52.0, 0.2)
				_spawn_fx("streak", Vector2(110, -58), g, 70.0, 0.2, Vector2(-260, 0), PI)
				_spawn_fx("orb", Vector2(6, -60), g, 40.0, 0.26, Vector2(12.0, 0.0), 0.0)
			if t >= 0.26 and _fx_once("launch"):
				_spawn_fx("ring", Vector2(10, -12), g, 92.0, 0.28)
				_spawn_fx("streak", Vector2(-24, -58), Color("#e9fbff"), 112.0, 0.24, Vector2(-300, 0), PI)
				_spawn_fx("streak", Vector2(40, -58), Color("#e9fbff"), 120.0, 0.22, Vector2(420, 0), 0.0)
			if t >= 0.29 and _fx_once("kick"):
				_spawn_fx("rift", Vector2(84, -58), g, 132.0, 0.3, Vector2(260, 0), 0.0)
				_spawn_fx("slash", Vector2(0, -58), g, 112.0, 0.24, Vector2.ZERO, 0.0)
				_spawn_fx("slash", Vector2(0, -58), Color("#e9fbff"), 88.0, 0.2, Vector2.ZERO, -0.12)
				_spawn_fx("streak", Vector2(74, -58), Color("#e9fbff"), 102.0, 0.22, Vector2(340, 0), 0.0)
				_spawn_fx("streak", Vector2(44, -42), g, 76.0, 0.2, Vector2(250, 0), 0.0)
				_spawn_sparks(Vector2(92, -58), 10, g, 270.0, 0.28, Vector2.ZERO, 1.25, 0.0)
			if t >= 0.40 and _fx_once("kick2"):
				_spawn_fx("rift", Vector2(108, -58), Color("#e9fbff"), 190.0, 0.34, Vector2(330, 0), 0.0)
				_spawn_fx("slash", Vector2(0, -58), g, 144.0, 0.26, Vector2.ZERO, 0.0)
				_spawn_fx("ring", Vector2(52, -56), g, 98.0, 0.3)
				_spawn_fx("ring", Vector2(0, -58), Color("#e9fbff"), 164.0, 0.26)
				_spawn_fx("ring", Vector2(10, -8), g, 128.0, 0.28)
				_spawn_sparks(Vector2(106, -56), 12, g, 330.0, 0.32, Vector2.ZERO, 1.35, 0.0, 6.0)
			if t >= 0.54 and _fx_once("after"):
				_spawn_fx("ring", Vector2(24, -58), g, 118.0, 0.26)
				_spawn_fx("ring", Vector2(10, -6), g, 150.0, 0.3)
				_spawn_sparks(Vector2(60, -52), 7, Color("#e9fbff"), 240.0, 0.28, Vector2.ZERO, 1.3, 0.0, 4.5)
			if t >= 0.68 and _fx_once("settle"):
				_spawn_fx("sigil", Vector2(0, -4), g, 86.0, 0.26)
		"ultimate_mystic":
			if t >= 0.02 and _fx_once("u0"):
				_spawn_fx("sigil", Vector2(0, -118), g, 170.0, 1.1)
				_spawn_fx("sigil", Vector2(0, -6), Color("#d8ffe9"), 130.0, 1.0)
				_spawn_fx("ring", Vector2(0, -60), g, 130.0, 0.6)
				_spawn_fx("orb", Vector2(0, -60), Color("#ffffff"), 82.0, 0.92, Vector2(7.5, 0.0), 0.0)
				_spawn_fx("orb", Vector2(0, -60), g, 82.0, 0.92, Vector2(-6.5, 0.0), PI)
			if t >= 0.16 and _fx_once("u1"):
				_spawn_fx("column", Vector2(0, -4), g, 330.0, 0.72)
				_spawn_fx("column", Vector2(0, -30), Color("#eafff2"), 270.0, 0.62)
			if t >= 0.3 and _fx_once("u2"):
				_spawn_fx("sigil", Vector2(0, -74), g, 220.0, 0.8)
				_spawn_fx("ring", Vector2(0, -60), g, 200.0, 0.5)
				_spawn_fx("column", Vector2(-126, -4), g, 290.0, 0.64)
				_spawn_fx("column", Vector2(126, -4), g, 290.0, 0.64)
				_spawn_fx("column", Vector2(-64, -4), Color("#eafff2"), 250.0, 0.56)
				_spawn_fx("column", Vector2(64, -4), Color("#eafff2"), 250.0, 0.56)
				_spawn_sparks(Vector2(0, -60), 16, g, 280.0, 0.5, Vector2.ZERO, TAU, 0.0, 6.0)
				_spawn_fx("orb", Vector2(0, -60), g, 108.0, 0.78, Vector2(5.5, 0.0), 1.2)
				_spawn_fx("orb", Vector2(0, -60), Color("#d8ffe9"), 108.0, 0.78, Vector2(-5.0, 0.0), PI + 0.4)
			if t >= 0.5 and _fx_once("u3"):
				_spawn_fx("ring", Vector2(0, -60), g, 270.0, 0.44)
				_spawn_fx("ring", Vector2(0, -60), Color("#ffffff"), 180.0, 0.32)
			if t >= 0.68 and _fx_once("u4"):
				_spawn_fx("ring", Vector2(0, -60), g, 340.0, 0.38)
				_spawn_fx("sigil", Vector2(0, -60), Color("#d8ffe9"), 260.0, 0.5)
				_spawn_sparks(Vector2(0, -60), 14, g, 330.0, 0.44, Vector2.ZERO, TAU, 0.0, 6.0)
		"ultimate_armor":
			if t >= 0.02 and _fx_once("u0"):
				_spawn_fx("ring", Vector2(0, -6), g, 90.0, 0.42)
				_spawn_fx("sigil", Vector2(0, -4), Color("#ffe0a3"), 84.0, 0.46)
				_spawn_sparks(Vector2(0, -6), 7, g, 130.0, 0.4, Vector2.ZERO, PI * 0.9, -PI * 0.5)
			if t >= 0.26 and _fx_once("u1"):
				_spawn_fx("ring", Vector2(0, -30), Color("#fff0cc"), 96.0, 0.34)
				_spawn_fx("streak", Vector2(-10, -10), g, 90.0, 0.3, Vector2(0, -320), -1.57)
				_spawn_fx("streak", Vector2(10, -10), Color("#ffe0a3"), 90.0, 0.3, Vector2(0, -320), -1.57)
			if t >= 0.42 and _fx_once("u2"):
				_spawn_fx("ring", Vector2(0, -80), g, 130.0, 0.34)
				_spawn_fx("slash", Vector2(0, -110), Color("#fff0cc"), 110.0, 0.26, Vector2.ZERO, 0.0)
				_spawn_fx("streak", Vector2(0, -130), g, 100.0, 0.3, Vector2(0, -360), -1.57)
			if t >= 0.56 and _fx_once("u3"):
				_spawn_fx("ring", Vector2(0, -4), g, 235.0, 0.52)
				_spawn_fx("ring", Vector2(0, -6), Color("#fff0cc"), 150.0, 0.38)
				_spawn_fx("ring", Vector2(0, -4), Color("#ffffff"), 95.0, 0.26)
				_spawn_fx("crack", Vector2(0, 0), Color("#ffd27a"), 230.0, 0.72)
				_spawn_fx("slash", Vector2(0, -40), Color("#fff0cc"), 150.0, 0.3, Vector2.ZERO, 1.57)
				_spawn_sparks(Vector2(0, -10), 22, g, 360.0, 0.56, Vector2.ZERO, PI * 1.3, -PI * 0.5, 7.0)
				_spawn_fx("streak", Vector2(-20, -8), g, 120.0, 0.34, Vector2(-320, -40), PI)
				_spawn_fx("streak", Vector2(20, -8), g, 120.0, 0.34, Vector2(320, -40), 0.0)
			if t >= 0.7 and _fx_once("u4"):
				_spawn_fx("ring", Vector2(0, -4), g, 300.0, 0.34)
		"ultimate_arcane":
			if t >= 0.02 and _fx_once("u0"):
				_spawn_fx("sigil", Vector2(0, -58), g, 100.0, 0.9)
				_spawn_fx("ring", Vector2(0, -58), Color("#e9fbff"), 86.0, 0.36)
			for i in range(10):
				var mark := 0.12 + float(i) * 0.068
				if t >= mark and _fx_once("sl%d" % i):
					var ang := float(i) * 1.15 - 0.4
					_spawn_fx("slash", Vector2(0, -58), g if i % 2 == 0 else Color("#e9fbff"), 74.0 + float(i % 3) * 14.0, 0.22, Vector2.ZERO, ang)
					_spawn_fx("spark", Vector2(cos(ang) * 88.0, -58.0 + sin(ang) * 88.0), g, 6.0, 0.24, Vector2(cos(ang), sin(ang)) * 160.0)
			if t >= 0.22 and _fx_once("u1"):
				_spawn_fx("ring", Vector2(0, -58), g, 140.0, 0.34)
				_spawn_fx("lightning", Vector2(0, -58), Color("#e9fbff"), 130.0, 0.26, Vector2.ZERO, 0.3)
			if t >= 0.4 and _fx_once("u2"):
				_spawn_fx("ring", Vector2(0, -58), g, 190.0, 0.36)
				_spawn_fx("lightning", Vector2(0, -58), g, 165.0, 0.28, Vector2.ZERO, 2.3)
				_spawn_fx("lightning", Vector2(0, -58), Color("#e9fbff"), 160.0, 0.28, Vector2.ZERO, 4.1)
				_spawn_sparks(Vector2(0, -58), 10, g, 300.0, 0.3, Vector2.ZERO, TAU, 0.0, 5.5)
			if t >= 0.58 and _fx_once("u3"):
				_spawn_fx("ring", Vector2(0, -58), Color("#e9fbff"), 240.0, 0.34)
				_spawn_fx("lightning", Vector2(0, -58), Color("#ffffff"), 190.0, 0.26, Vector2.ZERO, 1.2)
				_spawn_fx("lightning", Vector2(0, -58), g, 185.0, 0.26, Vector2.ZERO, 3.4)
				_spawn_fx("lightning", Vector2(0, -58), g, 180.0, 0.26, Vector2.ZERO, 5.2)
			if t >= 0.76 and _fx_once("u4"):
				_spawn_fx("ring", Vector2(0, -58), g, 320.0, 0.34)
				_spawn_fx("ring", Vector2(0, -58), Color("#ffffff"), 210.0, 0.24)
				_spawn_fx("sigil", Vector2(0, -58), g, 220.0, 0.42)
				_spawn_sparks(Vector2(0, -58), 16, g, 340.0, 0.36, Vector2.ZERO, TAU, 0.0, 6.0)

# ---------------------------------------------------------------------------
# Pose solver: turns state / action progress into an articulated pose
# ---------------------------------------------------------------------------

func _sm(t: float) -> float:
	var c := clampf(t, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)

func _tri(rest: float, wind: float, hit: float, w: float, e: float) -> float:
	return lerpf(lerpf(rest, wind, w), hit, e)

## 0 = rest, -1 = fully wound up (cocked), +1 = fully extended strike.
func _strike(p: float, windup: float, hit: float, hold: float) -> float:
	if p < windup:
		return -_sm(p / maxf(windup, 0.001))
	if p < hit:
		return _sm((p - windup) / maxf(hit - windup, 0.001))
	if p < hold:
		return 1.0
	return 1.0 - _sm((p - hold) / maxf(1.0 - hold, 0.001))

func _compute_pose() -> Dictionary:
	var p := {
		"lift": 0.0, "lean": 0.0, "bob": 0.0, "cape": 1.0, "cape_rise": 0.0,
		"glow": 0.0, "aura": 0.0, "thruster": 0.0,
		"arm_f": Vector2(0.26, 0.36), "arm_b": Vector2(-0.22, 0.42),
		"leg_f": Vector2(0.10, -0.06), "leg_b": Vector2(-0.10, 0.06)
	}
	var st := action_anim if action_anim != "" else animation_state
	var t := action_time
	var u := clampf(t / maxf(action_duration, 0.001), 0.0, 1.0) if action_anim != "" else 0.0
	var w := 0.0
	var e := 0.0
	var s := 0.0
	match st:
		"idle", "guard", "shield_activation":
			p["bob"] = sin(animation_time * 2.6) * 1.5
			if shield_active or st == "guard":
				p["arm_f"] = Vector2(1.15, 0.85)
				p["arm_b"] = Vector2(0.55, 1.05)
				p["lean"] = 0.10
				p["leg_f"] = Vector2(0.28, -0.05)
				p["leg_b"] = Vector2(-0.32, 0.08)
				p["glow"] = 0.5
		"walk", "run":
			var run := st == "run"
			var freq := 13.0 if run else 8.5
			var amp := 0.62 if run else 0.38
			var ph := animation_time * freq
			var sw := sin(ph)
			p["bob"] = absf(sin(ph)) * (3.2 if run else 1.6)
			p["lean"] = 0.16 if run else 0.06
			p["cape"] = 1.15 if run else 1.0
			p["cape_rise"] = 0.25 if run else 0.05
			p["leg_f"] = Vector2(sw * amp, -maxf(0.0, cos(ph)) * 0.7 * amp)
			p["leg_b"] = Vector2(-sw * amp, -maxf(0.0, -cos(ph)) * 0.7 * amp)
			p["arm_f"] = Vector2(-sw * amp * 0.9 + 0.15, 0.45)
			p["arm_b"] = Vector2(sw * amp * 0.9 - 0.05, 0.5)
		"jump_rising":
			p["lean"] = 0.10
			p["leg_f"] = Vector2(0.65, -1.0)
			p["leg_b"] = Vector2(-0.25, -0.5)
			p["arm_f"] = Vector2(1.9, 0.4)
			p["arm_b"] = Vector2(-0.9, 0.5)
			p["cape_rise"] = 0.6
			p["cape"] = 1.15
		"fall":
			p["lean"] = -0.05
			p["leg_f"] = Vector2(0.42, -0.5)
			p["leg_b"] = Vector2(-0.35, -0.35)
			p["arm_f"] = Vector2(1.35, 0.35)
			p["arm_b"] = Vector2(-1.2, 0.35)
			p["cape"] = 1.25
			p["cape_rise"] = 0.8
		"flying":
			var fl := sin(animation_time * 4.2)
			p["bob"] = fl * 2.0
			p["lean"] = 0.24
			p["cape"] = 1.35
			p["cape_rise"] = 1.0
			p["arm_f"] = Vector2(-0.55 + fl * 0.08, 0.35)
			p["arm_b"] = Vector2(-0.8 + fl * 0.08, 0.3)
			p["leg_f"] = Vector2(-0.18 + fl * 0.10, 0.22)
			p["leg_b"] = Vector2(-0.42 - fl * 0.10, 0.38)
			p["thruster"] = 1.0
			p["aura"] = 0.35
		"dash":
			p["lean"] = 0.55
			p["lift"] = 6.0
			p["cape"] = 1.5
			p["cape_rise"] = 0.2
			p["arm_f"] = Vector2(-0.9, 0.25)
			p["arm_b"] = Vector2(-1.15, 0.2)
			p["leg_f"] = Vector2(0.95, -0.25)
			p["leg_b"] = Vector2(-0.85, -0.5)
			p["glow"] = 0.6
		"damage_reaction":
			p["lean"] = -0.3
			p["lift"] = 4.0
			p["arm_f"] = Vector2(1.2, 0.5)
			p["arm_b"] = Vector2(-1.3, 0.4)
			p["leg_f"] = Vector2(-0.25, 0.25)
			p["leg_b"] = Vector2(0.35, -0.25)
			p["cape"] = 1.3
			p["cape_rise"] = 0.5
		"death":
			p["lift"] = 30.0
			p["lean"] = -0.7
			p["bob"] = 6.0
			p["arm_f"] = Vector2(-1.4, 0.1)
			p["arm_b"] = Vector2(1.2, 0.2)
			p["leg_f"] = Vector2(0.9, -0.9)
			p["leg_b"] = Vector2(0.3, -0.6)
			p["cape"] = 1.4
		"mode_shift":
			s = _strike(u, 0.3, 0.55, 0.75)
			e = maxf(0.0, s)
			w = maxf(0.0, -s)
			p["lift"] = -6.0 * e
			p["arm_f"] = Vector2(_tri(0.26, 0.9, 1.45, w, e), _tri(0.36, 1.3, 0.15, w, e))
			p["arm_b"] = Vector2(_tri(-0.22, -0.9, -1.35, w, e), _tri(0.42, 1.3, 0.15, w, e))
			p["lean"] = -0.08 * e
			p["glow"] = 1.5 * e
			p["aura"] = 0.7 * e
			p["cape"] = 1.0 + 0.5 * e
			p["leg_f"] = Vector2(0.22, -0.12)
			p["leg_b"] = Vector2(-0.22, 0.12)
		"dive_land":
			var k := _sm(u / 0.3)
			p["lift"] = 10.0 * (1.0 - k) + 2.0
			p["lean"] = 0.38 * (1.0 - k)
			p["arm_f"] = Vector2(_tri(0.8, 0.0, 0.26, 1.0 - k, 0.0), 0.3)
			p["arm_b"] = Vector2(_tri(-0.8, 0.0, -0.22, 1.0 - k, 0.0), 0.35)
			p["leg_f"] = Vector2(0.62 * (1.0 - k) + 0.10, -0.9 * (1.0 - k) - 0.06)
			p["leg_b"] = Vector2(-0.58 * (1.0 - k) - 0.10, 0.85 * (1.0 - k) + 0.06)
			p["cape"] = 1.25
			p["glow"] = 0.6 * (1.0 - k)
		"dive_kick":
			p["lean"] = 0.48
			p["arm_f"] = Vector2(-0.95, 0.25)
			p["arm_b"] = Vector2(-1.15, 0.25)
			p["leg_f"] = Vector2(0.95, 0.0)
			p["leg_b"] = Vector2(0.22, -1.25)
			p["cape"] = 1.55
			p["cape_rise"] = 1.0
			p["glow"] = 1.0
			p["aura"] = 0.5
			p["thruster"] = 0.5
		"armor_jab":
			s = _strike(u, 0.24, 0.38, 0.62)
			w = maxf(0.0, -s)
			e = maxf(0.0, s)
			p["arm_f"] = Vector2(_tri(0.26, -0.75, 1.52, w, e), _tri(0.36, 1.85, 0.05, w, e))
			p["arm_b"] = Vector2(_tri(-0.22, 0.7, -0.75, w, e), _tri(0.42, 0.55, 0.35, w, e))
			p["lean"] = -0.10 * w + 0.22 * e
			p["lift"] = -2.0 * w
			p["leg_f"] = Vector2(0.10 + 0.20 * e, -0.06 - 0.18 * e)
			p["leg_b"] = Vector2(-0.10 - 0.24 * e, 0.06 + 0.16 * e)
			p["cape"] = 1.0 + 0.3 * e
			p["glow"] = 0.7 * e
		"armor_cross":
			s = _strike(u, 0.24, 0.38, 0.62)
			w = maxf(0.0, -s)
			e = maxf(0.0, s)
			p["arm_b"] = Vector2(_tri(-0.22, -1.05, 1.50, w, e), _tri(0.42, 1.75, 0.06, w, e))
			p["arm_f"] = Vector2(_tri(0.26, 1.0, -0.55, w, e), _tri(0.36, 1.2, 0.4, w, e))
			p["lean"] = -0.14 * w + 0.26 * e
			p["lift"] = -2.0 * w
			p["leg_f"] = Vector2(0.10 + 0.24 * e, -0.06 - 0.2 * e)
			p["leg_b"] = Vector2(-0.10 - 0.26 * e, 0.06 + 0.16 * e)
			p["cape"] = 1.0 + 0.35 * e
			p["glow"] = 0.8 * e
		"armor_roundhouse":
			s = _strike(u, 0.24, 0.38, 0.64)
			w = maxf(0.0, -s)
			e = maxf(0.0, s)
			p["leg_f"] = Vector2(_tri(0.10, 1.15, 1.58, w, e), _tri(-0.06, -1.45, 0.0, w, e))
			p["leg_b"] = Vector2(-0.10 - 0.06 * e, 0.12 + 0.18 * e)
			p["arm_f"] = Vector2(_tri(0.26, 0.9, -0.95, w, e), _tri(0.36, 0.7, 0.25, w, e))
			p["arm_b"] = Vector2(_tri(-0.22, -0.7, 0.75, w, e), _tri(0.42, 0.4, 0.5, w, e))
			p["lean"] = -0.14 * w - 0.16 * e
			p["lift"] = 3.0 * e
			p["cape"] = 1.0 + 0.35 * e
			p["glow"] = 0.9 * e
		"armor_axe_kick":
			s = _strike(u, 0.26, 0.44, 0.66)
			w = maxf(0.0, -s)
			e = maxf(0.0, s)
			p["leg_f"] = Vector2(_tri(0.10, 2.55, 0.78, w, e), _tri(-0.06, -0.15, 0.0, w, e))
			p["leg_b"] = Vector2(-0.10, 0.14 + 0.10 * e)
			p["arm_f"] = Vector2(_tri(0.26, -0.6, 0.8, w, e), _tri(0.36, 0.5, 0.3, w, e))
			p["arm_b"] = Vector2(_tri(-0.22, 0.5, -0.8, w, e), _tri(0.42, 0.5, 0.3, w, e))
			p["lean"] = -0.16 * w + 0.36 * e
			p["lift"] = -5.0 * w + 4.0 * e
			p["cape"] = 1.0 + 0.5 * e
			p["glow"] = 0.8 * e
		"armor_meteor":
			s = _strike(u, 0.30, 0.46, 0.68)
			w = maxf(0.0, -s)
			e = maxf(0.0, s)
			p["arm_f"] = Vector2(_tri(0.26, 2.75, 0.82, w, e), _tri(0.36, 0.35, 0.05, w, e))
			p["arm_b"] = Vector2(_tri(-0.22, 2.45, 0.68, w, e), _tri(0.42, 0.4, 0.08, w, e))
			p["lean"] = -0.2 * w + 0.42 * e
			p["lift"] = -6.0 * w + 4.0 * e
			p["leg_f"] = Vector2(_tri(0.10, 0.10, 0.45, w, e), _tri(-0.06, -0.06, -0.55, w, e))
			p["leg_b"] = Vector2(_tri(-0.10, -0.10, -0.40, w, e), _tri(0.06, 0.06, 0.55, w, e))
			p["cape"] = 1.0 + 0.45 * e
			p["glow"] = 0.5 * w + 1.3 * e
			p["aura"] = 0.6 * e
		"armor_heavy":
			s = _strike(u, 0.32, 0.48, 0.72)
			w = maxf(0.0, -s)
			e = maxf(0.0, s)
			p["arm_f"] = Vector2(_tri(0.26, -1.05, 1.54, w, e), _tri(0.36, 1.55, 0.04, w, e))
			p["arm_b"] = Vector2(_tri(-0.22, 0.85, -0.85, w, e), _tri(0.42, 0.65, 0.3, w, e))
			p["lean"] = -0.18 * w + 0.34 * e
			p["lift"] = -3.0 * w + 4.0 * e
			p["leg_f"] = Vector2(0.10 + 0.15 * e, -0.06 - 0.2 * e)
			p["leg_b"] = Vector2(-0.10 - 0.25 * e, 0.06 + 0.2 * e)
			p["cape"] = 1.0 + 0.6 * e
			p["glow"] = 0.9 * e
			p["aura"] = 0.5 * e
		"armor_rising_kick":
			s = _strike(u, 0.26, 0.42, 0.66)
			w = maxf(0.0, -s)
			e = maxf(0.0, s)
			p["leg_f"] = Vector2(_tri(0.10, 0.35, 2.62, w, e), _tri(-0.06, -1.1, 0.05, w, e))
			p["leg_b"] = Vector2(_tri(-0.10, -0.25, -0.10, w, e), _tri(0.06, 0.45, 0.2, w, e))
			p["arm_f"] = Vector2(_tri(0.26, 0.7, -0.7, w, e), _tri(0.36, 0.6, 0.35, w, e))
			p["arm_b"] = Vector2(_tri(-0.22, 0.5, 0.9, w, e), _tri(0.42, 0.6, 0.4, w, e))
			p["lean"] = 0.18 * w - 0.36 * e
			p["lift"] = 6.0 * w - 26.0 * e
			p["cape"] = 1.0 + 0.6 * e
			p["glow"] = 1.2 * e
			p["aura"] = 0.8 * e
		"armor_dash_kick", "arcane_dash_kick", "mystic_dash_kick":
			s = _strike(u, 0.14, 0.32, 0.68)
			w = maxf(0.0, -s)
			e = maxf(0.0, s)
			p["lean"] = 0.42
			p["lift"] = 6.0 * e
			p["arm_f"] = Vector2(-0.95, 0.3)
			p["arm_b"] = Vector2(-1.2, 0.2)
			p["leg_f"] = Vector2(lerpf(0.95, 1.55, e), lerpf(-1.25, 0.0, e))
			p["leg_b"] = Vector2(-0.55, -0.5)
			p["cape"] = 1.5
			p["cape_rise"] = 0.2
			p["glow"] = 0.9
			p["aura"] = 0.3
		"arcane_palm", "mystic_jab":
			s = _strike(u, 0.20, 0.34, 0.58)
			w = maxf(0.0, -s)
			e = maxf(0.0, s)
			p["arm_f"] = Vector2(_tri(0.26, -0.7, 1.52, w, e), _tri(0.36, 1.6, 0.03, w, e))
			p["arm_b"] = Vector2(_tri(-0.22, 0.6, -0.85, w, e), _tri(0.42, 0.6, 0.3, w, e))
			p["lean"] = -0.08 * w + 0.24 * e
			p["lift"] = -4.0 * w + 2.0 * e
			p["glow"] = 0.9 * e
			p["leg_f"] = Vector2(0.10 + 0.2 * e, -0.06 - 0.15 * e)
			p["leg_b"] = Vector2(-0.10 - 0.28 * e, 0.06 + 0.15 * e)
			p["cape"] = 1.0 + 0.35 * e
		"arcane_slip_kick":
			s = _strike(u, 0.20, 0.34, 0.58)
			w = maxf(0.0, -s)
			e = maxf(0.0, s)
			p["leg_f"] = Vector2(_tri(0.10, 0.85, 1.32, w, e), _tri(-0.06, -1.3, 0.02, w, e))
			p["leg_b"] = Vector2(-0.10, 0.18)
			p["arm_f"] = Vector2(_tri(0.26, 0.5, -0.7, w, e), 0.3)
			p["arm_b"] = Vector2(_tri(-0.22, -0.5, 0.8, w, e), 0.5)
			p["lean"] = -0.12 * w - 0.24 * e
			p["lift"] = 2.0 * e
			p["glow"] = 0.8 * e
			p["cape"] = 1.0 + 0.3 * e
		"arcane_spin_kick":
			s = _strike(u, 0.22, 0.36, 0.62)
			w = maxf(0.0, -s)
			e = maxf(0.0, s)
			p["leg_b"] = Vector2(_tri(-0.10, 1.15, 1.52, w, e), _tri(0.06, -1.4, 0.02, w, e))
			p["leg_f"] = Vector2(0.12 + 0.10 * e, -0.10)
			p["arm_b"] = Vector2(_tri(-0.22, 0.6, -0.9, w, e), 0.3)
			p["arm_f"] = Vector2(_tri(0.26, -0.5, 0.95, w, e), 0.4)
			p["lean"] = 0.10 * w + 0.28 * e
			p["lift"] = 5.0 * e
			p["glow"] = 0.9 * e
			p["aura"] = 0.4 * e
			p["cape"] = 1.0 + 0.4 * e
		"arcane_breaker", "mystic_palm":
			s = _strike(u, 0.26, 0.42, 0.66)
			w = maxf(0.0, -s)
			e = maxf(0.0, s)
			p["arm_f"] = Vector2(_tri(0.26, -0.6, 1.50, w, e), _tri(0.36, 1.5, 0.04, w, e))
			p["arm_b"] = Vector2(_tri(-0.22, -0.5, 1.46, w, e), _tri(0.42, 1.5, 0.04, w, e))
			p["lean"] = -0.10 * w + 0.28 * e
			p["lift"] = -3.0 * w + 4.0 * e
			p["glow"] = 1.2 * e
			p["aura"] = 0.5 * e
			p["leg_f"] = Vector2(0.10 + 0.20 * e, -0.06 - 0.22 * e)
			p["leg_b"] = Vector2(-0.10 - 0.28 * e, 0.06 + 0.2 * e)
			p["cape"] = 1.0 + 0.45 * e
		"arcane_heavy":
			s = _strike(u, 0.28, 0.44, 0.70)
			w = maxf(0.0, -s)
			e = maxf(0.0, s)
			p["arm_f"] = Vector2(_tri(0.26, 0.15, 1.52, w, e), _tri(0.36, 1.9, 0.03, w, e))
			p["arm_b"] = Vector2(_tri(-0.22, 0.15, 1.48, w, e), _tri(0.42, 1.85, 0.04, w, e))
			p["lean"] = -0.14 * w + 0.30 * e
			p["lift"] = -5.0 * w + 5.0 * e
			p["glow"] = 0.8 * w + 1.1 * e
			p["aura"] = 0.6 * e
			p["leg_f"] = Vector2(0.10 + 0.22 * e, -0.06 - 0.25 * e)
			p["leg_b"] = Vector2(-0.10 - 0.3 * e, 0.06 + 0.22 * e)
			p["cape"] = 1.0 + 0.5 * e
		"arcane_cyclone_kick":
			s = _strike(u, 0.22, 0.36, 0.68)
			w = maxf(0.0, -s)
			e = maxf(0.0, s)
			var alt := sin(maxf(0.0, u - 0.22) * 42.0)
			p["lift"] = -18.0 * e
			p["lean"] = 0.12 * alt
			p["leg_f"] = Vector2(_tri(0.10, 0.9, 1.55, w, e), _tri(-0.06, -1.3, 0.02, w, e))
			p["leg_b"] = Vector2(_tri(-0.10, -0.35, 1.32 + 0.22 * alt, w, e), _tri(0.06, 0.45, 0.18, w, e))
			p["arm_f"] = Vector2(_tri(0.26, 0.9, 1.30 + 0.3 * alt, w, e), 0.15)
			p["arm_b"] = Vector2(_tri(-0.22, -0.8, -1.2, w, e), 0.2)
			p["glow"] = 1.2 * e
			p["aura"] = 0.65 * e
			p["cape"] = 1.0 + 0.65 * e
			p["cape_rise"] = 0.5 * e
		"mystic_kick":
			s = _strike(u, 0.22, 0.36, 0.62)
			w = maxf(0.0, -s)
			e = maxf(0.0, s)
			p["leg_f"] = Vector2(_tri(0.10, 1.05, 1.46, w, e), _tri(-0.06, -1.35, 0.0, w, e))
			p["leg_b"] = Vector2(-0.10 - 0.06 * e, 0.12 + 0.16 * e)
			p["arm_f"] = Vector2(_tri(0.26, 0.8, -0.9, w, e), 0.3)
			p["arm_b"] = Vector2(_tri(-0.22, -0.6, 0.8, w, e), 0.45)
			p["lean"] = -0.12 * w - 0.16 * e
			p["lift"] = 3.0 * e
			p["glow"] = 1.0 * e
			p["cape"] = 1.0 + 0.35 * e
		"mystic_heavy_kick":
			s = _strike(u, 0.26, 0.42, 0.68)
			w = maxf(0.0, -s)
			e = maxf(0.0, s)
			p["leg_f"] = Vector2(_tri(0.10, 0.55, 2.05, w, e), _tri(-0.06, -1.2, 0.05, w, e))
			p["leg_b"] = Vector2(-0.10, 0.16)
			p["arm_f"] = Vector2(_tri(0.26, 0.8, -0.85, w, e), 0.3)
			p["arm_b"] = Vector2(_tri(-0.22, -0.7, 0.85, w, e), 0.35)
			p["lean"] = 0.12 * w - 0.30 * e
			p["lift"] = 6.0 * w - 22.0 * e
			p["glow"] = 1.4 * e
			p["aura"] = 0.7 * e
			p["cape"] = 1.0 + 0.65 * e
			p["cape_rise"] = 0.4 * e
		"mystic_bolt_1":
			s = _strike(u, 0.22, 0.38, 0.64)
			w = maxf(0.0, -s)
			e = maxf(0.0, s)
			p["arm_f"] = Vector2(_tri(0.26, -0.5, 1.48, w, e), _tri(0.36, 1.5, 0.06, w, e))
			p["arm_b"] = Vector2(-0.35, 0.55)
			p["lean"] = -0.05 * w + 0.08 * e
			p["glow"] = 1.2 * e
			p["cape"] = 1.0 + 0.25 * e
			p["leg_f"] = Vector2(0.26, -0.10)
			p["leg_b"] = Vector2(-0.26, 0.10)
		"mystic_bolt_2":
			s = _strike(u, 0.22, 0.38, 0.64)
			w = maxf(0.0, -s)
			e = maxf(0.0, s)
			p["arm_b"] = Vector2(_tri(-0.22, -0.45, 1.46, w, e), _tri(0.42, 1.5, 0.05, w, e))
			p["arm_f"] = Vector2(-0.4, 0.5)
			p["lean"] = -0.04 * w + 0.12 * e
			p["glow"] = 1.2 * e
			p["cape"] = 1.0 + 0.3 * e
			p["leg_f"] = Vector2(0.26, -0.10)
			p["leg_b"] = Vector2(-0.26, 0.10)
		"mystic_pulse":
			s = _strike(u, 0.24, 0.4, 0.68)
			w = maxf(0.0, -s)
			e = maxf(0.0, s)
			p["arm_f"] = Vector2(_tri(0.26, -0.55, 1.50, w, e), _tri(0.36, 1.5, 0.05, w, e))
			p["arm_b"] = Vector2(_tri(-0.22, -0.45, 1.46, w, e), _tri(0.42, 1.5, 0.05, w, e))
			p["lean"] = -0.08 * w + 0.14 * e
			p["lift"] = -6.0 * e
			p["glow"] = 1.5 * e
			p["aura"] = 0.55 * e
			p["cape"] = 1.0 + 0.4 * e
			p["leg_f"] = Vector2(0.30, -0.14)
			p["leg_b"] = Vector2(-0.30, 0.14)
		"mystic_beam":
			var push := _sm(u / 0.16)
			var rel := _sm(maxf(0.0, (u - 0.70) / 0.30))
			var ext := push * (1.0 - rel)
			p["arm_f"] = Vector2(lerpf(0.26, 1.50, ext), lerpf(0.36, 0.03, ext))
			p["arm_b"] = Vector2(lerpf(-0.22, 1.46, ext), lerpf(0.42, 0.04, ext))
			p["lean"] = 0.10 * ext - 0.08 * (1.0 - ext)
			p["lift"] = -4.0 * ext
			p["glow"] = 1.8 * ext
			p["aura"] = 0.8 * ext
			p["cape"] = 1.0 + 0.8 * ext
			p["cape_rise"] = 0.3 * ext
			p["leg_f"] = Vector2(0.10 + 0.26 * ext, -0.06 - 0.2 * ext)
			p["leg_b"] = Vector2(-0.10 - 0.30 * ext, 0.06 + 0.2 * ext)
		"special_mystic":
			if u < 0.30:
				# Gather: sink into a crouch and draw both hands together at the chest.
				var k := _sm(u / 0.30)
				p["lift"] = 9.0 * k
				p["lean"] = 0.14 * k
				p["arm_f"] = Vector2(lerpf(0.26, 1.45, k), lerpf(0.36, 1.28, k))
				p["arm_b"] = Vector2(lerpf(-0.22, 1.22, k), lerpf(0.42, 1.38, k))
				p["leg_f"] = Vector2(lerpf(0.10, 0.42, k), lerpf(-0.06, -0.62, k))
				p["leg_b"] = Vector2(lerpf(-0.10, -0.46, k), lerpf(0.06, 0.66, k))
				p["cape"] = 1.0 + 0.3 * k
				p["glow"] = 1.3 * k
				p["aura"] = 0.5 * k
				p["bob"] = sin(t * 46.0) * 1.2 * k
			elif u < 0.72:
				# Burst: lift off and fling both arms wide while levitating.
				var k2 := _sm((u - 0.30) / 0.07)
				var float_y := sin(t * 9.5) * 2.6
				p["lift"] = lerpf(9.0, -36.0, k2) + float_y
				p["lean"] = lerpf(0.14, -0.10, k2)
				p["arm_f"] = Vector2(lerpf(1.45, 1.98, k2), lerpf(1.28, 0.5, k2))
				p["arm_b"] = Vector2(lerpf(1.22, -1.98, k2), lerpf(1.38, 0.5, k2))
				p["leg_f"] = Vector2(lerpf(0.42, 0.38, k2), lerpf(-0.62, -0.95, k2))
				p["leg_b"] = Vector2(lerpf(-0.46, -0.34, k2), lerpf(0.66, 0.92, k2))
				p["cape"] = 1.95 + 0.14 * sin(t * 10.0)
				p["cape_rise"] = 1.0
				p["glow"] = 2.2
				p["aura"] = 1.0
				p["thruster"] = 0.35 + 0.1 * sin(t * 16.0)
			else:
				# Settle back down to the ground.
				var k3 := _sm((u - 0.72) / 0.28)
				p["lift"] = lerpf(-36.0, 0.0, k3)
				p["lean"] = lerpf(-0.10, 0.0, k3)
				p["arm_f"] = Vector2(lerpf(1.98, 0.26, k3), lerpf(0.5, 0.36, k3))
				p["arm_b"] = Vector2(lerpf(-1.98, -0.22, k3), lerpf(0.5, 0.42, k3))
				p["leg_f"] = Vector2(lerpf(0.38, 0.10, k3), lerpf(-0.95, -0.06, k3))
				p["leg_b"] = Vector2(lerpf(-0.34, -0.10, k3), lerpf(0.92, 0.06, k3))
				p["cape"] = lerpf(1.95, 1.0, k3)
				p["cape_rise"] = 1.0 - k3
				p["glow"] = 2.2 * (1.0 - k3)
				p["aura"] = 1.0 * (1.0 - k3)
				p["thruster"] = 0.35 * (1.0 - k3)
		"special_armor":
			if u < 0.34:
				# Wind-up: coil low with both fists raised high overhead.
				var k := _sm(u / 0.34)
				p["lift"] = 10.0 * k
				p["lean"] = -0.24 * k
				p["arm_f"] = Vector2(lerpf(0.26, 2.95, k), lerpf(0.36, 0.48, k))
				p["arm_b"] = Vector2(lerpf(-0.22, 2.78, k), lerpf(0.42, 0.52, k))
				p["leg_f"] = Vector2(lerpf(0.10, 0.44, k), lerpf(-0.06, -0.66, k))
				p["leg_b"] = Vector2(lerpf(-0.10, -0.46, k), lerpf(0.06, 0.7, k))
				p["cape"] = 1.0 + 0.4 * k
				p["glow"] = 1.3 * k
				p["aura"] = 0.6 * k
				p["bob"] = sin(t * 40.0) * 1.2 * k
			elif u < 0.44:
				# Leap: spring upward with the fists still cocked overhead.
				var k2 := _sm((u - 0.34) / 0.06)
				p["lift"] = lerpf(10.0, -32.0, k2)
				p["lean"] = lerpf(-0.24, -0.06, k2)
				p["arm_f"] = Vector2(2.95, 0.42)
				p["arm_b"] = Vector2(2.78, 0.46)
				p["leg_f"] = Vector2(lerpf(0.44, 0.58, k2), lerpf(-0.66, -0.95, k2))
				p["leg_b"] = Vector2(lerpf(-0.46, -0.5, k2), lerpf(0.7, 0.95, k2))
				p["cape"] = 1.55
				p["cape_rise"] = 0.5 * k2
				p["glow"] = 1.9
				p["aura"] = 0.8
			elif u < 0.72:
				# Slam: crash down into a deep crouch, both fists driven into the ground.
				var k3 := _sm((u - 0.44) / 0.06)
				var shake := sin(t * 62.0) * 1.4 if u > 0.50 else 0.0
				p["lift"] = lerpf(-32.0, 15.0, k3) + shake
				p["lean"] = lerpf(-0.06, 0.52, k3)
				p["arm_f"] = Vector2(lerpf(2.95, 0.86, k3), lerpf(0.42, 0.06, k3))
				p["arm_b"] = Vector2(lerpf(2.78, 0.72, k3), lerpf(0.46, 0.10, k3))
				p["leg_f"] = Vector2(lerpf(0.58, 0.74, k3), lerpf(-0.95, -1.02, k3))
				p["leg_b"] = Vector2(lerpf(-0.5, -0.64, k3), lerpf(0.95, 0.94, k3))
				p["cape"] = 1.65
				p["cape_rise"] = 0.5 * (1.0 - k3)
				p["glow"] = 2.3
				p["aura"] = 1.0
			else:
				var k4 := _sm((u - 0.72) / 0.28)
				p["lift"] = lerpf(15.0, 0.0, k4)
				p["lean"] = lerpf(0.52, 0.0, k4)
				p["arm_f"] = Vector2(lerpf(0.86, 0.26, k4), lerpf(0.06, 0.36, k4))
				p["arm_b"] = Vector2(lerpf(0.72, -0.22, k4), lerpf(0.10, 0.42, k4))
				p["leg_f"] = Vector2(lerpf(0.74, 0.10, k4), lerpf(-1.02, -0.06, k4))
				p["leg_b"] = Vector2(lerpf(-0.64, -0.10, k4), lerpf(0.94, 0.06, k4))
				p["cape"] = lerpf(1.65, 1.0, k4)
				p["glow"] = 2.3 * (1.0 - k4)
				p["aura"] = 1.0 * (1.0 - k4)
		"special_arcane":
			if u < 0.30:
				# Coil: drop low, sweep the arms back and chamber the front leg high.
				var k := _sm(u / 0.30)
				p["lift"] = 9.0 * k
				p["lean"] = -0.24 * k
				p["arm_f"] = Vector2(lerpf(0.26, -1.05, k), lerpf(0.36, 0.48, k))
				p["arm_b"] = Vector2(lerpf(-0.22, -1.28, k), lerpf(0.42, 0.42, k))
				p["leg_f"] = Vector2(lerpf(0.10, 1.18, k), lerpf(-0.06, -1.58, k))
				p["leg_b"] = Vector2(lerpf(-0.10, -0.06, k), lerpf(0.06, 0.34, k))
				p["cape"] = 1.0 + 0.45 * k
				p["glow"] = 1.1 * k
				p["aura"] = 0.5 * k
			elif u < 0.64:
				# Blink kick: snap the front leg out level and hover through the strike.
				var k2 := _sm((u - 0.30) / 0.07)
				p["lift"] = lerpf(9.0, -19.0, k2)
				p["lean"] = lerpf(-0.24, -0.16, k2)
				p["arm_f"] = Vector2(lerpf(-1.05, -1.3, k2), lerpf(0.48, 0.26, k2))
				p["arm_b"] = Vector2(lerpf(-1.28, -1.5, k2), lerpf(0.42, 0.2, k2))
				p["leg_f"] = Vector2(lerpf(1.18, 1.58, k2), lerpf(-1.58, 0.0, k2))
				p["leg_b"] = Vector2(lerpf(-0.06, 0.34, k2), lerpf(0.34, -1.4, k2))
				p["cape"] = 1.8
				p["cape_rise"] = 0.75
				p["glow"] = 2.0
				p["aura"] = 0.9
			else:
				var k3 := _sm((u - 0.64) / 0.36)
				p["lift"] = lerpf(-19.0, 0.0, k3)
				p["lean"] = lerpf(-0.16, 0.0, k3)
				p["arm_f"] = Vector2(lerpf(-1.3, 0.26, k3), lerpf(0.26, 0.36, k3))
				p["arm_b"] = Vector2(lerpf(-1.5, -0.22, k3), lerpf(0.2, 0.42, k3))
				p["leg_f"] = Vector2(lerpf(1.58, 0.10, k3), lerpf(0.0, -0.06, k3))
				p["leg_b"] = Vector2(lerpf(0.34, -0.10, k3), lerpf(-1.4, 0.06, k3))
				p["cape"] = lerpf(1.8, 1.0, k3)
				p["cape_rise"] = 0.75 * (1.0 - k3)
				p["glow"] = 2.0 * (1.0 - k3)
				p["aura"] = 0.9 * (1.0 - k3)
		"ultimate_mystic":
			if u < 0.34:
				var k := _sm(u / 0.34)
				p["lift"] = -36.0 * k
				p["lean"] = -0.08 * k
				p["arm_f"] = Vector2(lerpf(0.26, 2.90, k), lerpf(0.36, 0.14, k))
				p["arm_b"] = Vector2(lerpf(-0.22, -2.88, k), lerpf(0.42, 0.14, k))
				p["leg_f"] = Vector2(lerpf(0.10, 0.05, k), lerpf(-0.06, 0.02, k))
				p["leg_b"] = Vector2(lerpf(-0.10, -0.05, k), lerpf(0.06, 0.02, k))
				p["cape"] = 1.0 + 1.0 * k
				p["cape_rise"] = k
				p["glow"] = 1.5 * k
				p["aura"] = 0.9 * k
			elif u < 0.82:
				var pulse := sin(t * 11.0)
				var k2 := _sm((u - 0.34) / 0.10)
				p["lift"] = -36.0 + pulse * 2.5
				p["lean"] = 0.0
				p["arm_f"] = Vector2(lerpf(2.90, 1.57, k2), 0.04)
				p["arm_b"] = Vector2(lerpf(-2.88, -1.57, k2), 0.04)
				p["leg_f"] = Vector2(0.06, 0.02)
				p["leg_b"] = Vector2(-0.06, 0.02)
				p["cape"] = 2.0 + 0.12 * pulse
				p["cape_rise"] = 1.0
				p["glow"] = 2.2
				p["aura"] = 1.0
				p["thruster"] = 0.6
			else:
				var k3 := _sm((u - 0.82) / 0.18)
				p["lift"] = lerpf(-36.0, 0.0, k3)
				p["arm_f"] = Vector2(lerpf(1.57, 0.26, k3), lerpf(0.04, 0.36, k3))
				p["arm_b"] = Vector2(lerpf(-1.57, -0.22, k3), lerpf(0.04, 0.42, k3))
				p["leg_f"] = Vector2(0.10, -0.06)
				p["leg_b"] = Vector2(-0.10, 0.06)
				p["cape"] = lerpf(2.0, 1.0, k3)
				p["cape_rise"] = 1.0 - k3
				p["glow"] = 2.2 * (1.0 - k3)
				p["aura"] = 1.0 * (1.0 - k3)
		"ultimate_armor":
			if u < 0.24:
				var k := _sm(u / 0.24)
				p["lift"] = 9.0 * k
				p["lean"] = 0.25 * k
				p["arm_f"] = Vector2(lerpf(0.26, -0.95, k), lerpf(0.36, 0.9, k))
				p["arm_b"] = Vector2(lerpf(-0.22, -1.1, k), lerpf(0.42, 0.8, k))
				p["leg_f"] = Vector2(0.10 + 0.5 * k, -0.06 - 0.7 * k)
				p["leg_b"] = Vector2(-0.10 - 0.5 * k, 0.06 + 0.7 * k)
				p["cape"] = 1.0 + 0.3 * k
				p["glow"] = 1.5 * k
				p["aura"] = 0.7 * k
			elif u < 0.56:
				var k2 := sin(PI * (u - 0.24) / 0.32)
				p["lift"] = -80.0 * k2
				p["lean"] = -0.1
				p["arm_f"] = Vector2(2.8, 0.3)
				p["arm_b"] = Vector2(2.62, 0.3)
				p["leg_f"] = Vector2(0.75, -1.1)
				p["leg_b"] = Vector2(-0.4, -0.7)
				p["cape"] = 1.6
				p["cape_rise"] = 0.8
				p["glow"] = 1.6
				p["aura"] = 0.6
			elif u < 0.84:
				var k3 := _sm((u - 0.56) / 0.08)
				var hold := _sm((u - 0.56) / 0.28)
				p["lift"] = lerpf(0.0, 10.0, k3) * (1.0 - 0.3 * hold)
				p["lean"] = 0.42 * k3
				p["arm_f"] = Vector2(lerpf(2.8, 0.80, k3), lerpf(0.3, 0.05, k3))
				p["arm_b"] = Vector2(lerpf(2.62, 0.64, k3), lerpf(0.3, 0.08, k3))
				p["leg_f"] = Vector2(lerpf(0.75, 0.72, k3), lerpf(-1.1, -1.0, k3))
				p["leg_b"] = Vector2(lerpf(-0.4, -0.62, k3), lerpf(-0.7, 0.9, k3))
				p["cape"] = 1.5
				p["cape_rise"] = 0.6 * (1.0 - hold)
				p["glow"] = 2.2
				p["aura"] = 1.0
			else:
				var k4 := _sm((u - 0.84) / 0.16)
				p["lift"] = lerpf(7.0, 0.0, k4)
				p["lean"] = lerpf(0.42, 0.0, k4)
				p["arm_f"] = Vector2(lerpf(0.80, 0.26, k4), lerpf(0.05, 0.36, k4))
				p["arm_b"] = Vector2(lerpf(0.64, -0.22, k4), lerpf(0.08, 0.42, k4))
				p["leg_f"] = Vector2(lerpf(0.72, 0.10, k4), lerpf(-1.0, -0.06, k4))
				p["leg_b"] = Vector2(lerpf(-0.62, -0.10, k4), lerpf(0.9, 0.06, k4))
				p["cape"] = lerpf(1.5, 1.0, k4)
				p["cape_rise"] = 0.6 * (1.0 - k4)
				p["glow"] = 2.2 * (1.0 - k4)
				p["aura"] = 1.0 * (1.0 - k4)
		"ultimate_arcane":
			if u < 0.12:
				var k := _sm(u / 0.12)
				p["lift"] = 8.0 * k
				p["lean"] = -0.2 * k
				p["arm_f"] = Vector2(lerpf(0.26, -0.9, k), lerpf(0.36, 0.6, k))
				p["arm_b"] = Vector2(lerpf(-0.22, -1.1, k), lerpf(0.42, 0.5, k))
				p["leg_f"] = Vector2(0.10 + 0.4 * k, -0.06 - 0.6 * k)
				p["leg_b"] = Vector2(-0.10 - 0.4 * k, 0.06 + 0.6 * k)
				p["glow"] = 1.4 * k
			elif u < 0.84:
				var rise := _sm((u - 0.12) / 0.08)
				var settle := _sm((u - 0.76) / 0.08)
				var spin := sin(t * 44.0)
				p["lift"] = -20.0 * rise * (1.0 - settle)
				p["lean"] = 0.16 * spin
				if spin >= 0.0:
					p["leg_f"] = Vector2(1.55, 0.0)
					p["leg_b"] = Vector2(-0.2 + 0.3 * spin, -0.9)
				else:
					p["leg_f"] = Vector2(-0.2 - 0.3 * spin, -0.9)
					p["leg_b"] = Vector2(1.45, 0.05)
				p["arm_f"] = Vector2(1.35 + 0.45 * spin, 0.15)
				p["arm_b"] = Vector2(-1.25 + 0.35 * spin, 0.2)
				p["cape"] = 1.8
				p["cape_rise"] = 1.0
				p["glow"] = 1.8
				p["aura"] = 1.0
				p["bob"] = sin(t * 30.0) * 2.0
			else:
				var k3 := _sm((u - 0.84) / 0.16)
				p["arm_f"] = Vector2(lerpf(1.35, 0.26, k3), lerpf(0.15, 0.36, k3))
				p["arm_b"] = Vector2(lerpf(-1.25, -0.22, k3), lerpf(0.2, 0.42, k3))
				p["leg_f"] = Vector2(lerpf(1.2, 0.10, k3), lerpf(-0.4, -0.06, k3))
				p["leg_b"] = Vector2(lerpf(-0.2, -0.10, k3), lerpf(-0.6, 0.06, k3))
				p["cape"] = lerpf(1.8, 1.0, k3)
				p["cape_rise"] = 1.0 - k3
				p["glow"] = 1.8 * (1.0 - k3)
				p["aura"] = 1.0 * (1.0 - k3)
	return p

# ---------------------------------------------------------------------------
# Vector cutout rig
# ---------------------------------------------------------------------------

func _joint(start: Vector2, length: float, ang: float) -> Vector2:
	return start + Vector2(sin(ang), cos(ang)) * length

func _rot(pt: Vector2, pivot: Vector2, ang: float) -> Vector2:
	var d := pt - pivot
	var c := cos(ang)
	var s := sin(ang)
	return pivot + Vector2(d.x * c - d.y * s, d.x * s + d.y * c)

func _rot_points(points: Array, pivot: Vector2, ang: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for pt in points:
		out.append(_rot(pt, pivot, ang))
	return out

func _draw_arm(shoulder: Vector2, ang: Vector2, col_upper: Color, col_lower: Color, col_hand: Color) -> void:
	var elbow := _joint(shoulder, 17.0, ang.x)
	var hand := _joint(elbow, 18.0, ang.x + ang.y)
	draw_line(shoulder, elbow, col_upper, 11.0, true)
	draw_circle(elbow, 5.5, col_upper)
	draw_line(elbow, hand, col_lower, 12.0, true)
	draw_circle(elbow.lerp(hand, 0.55), 7.0, col_lower)
	draw_circle(hand, 8.5, col_lower)
	draw_circle(hand, 5.2, col_hand)

func _draw_leg(hip: Vector2, ang: Vector2, col_dark: Color, col_metal: Color, col_trim: Color) -> void:
	var knee := _joint(hip, 20.0, ang.x)
	var lower := ang.x + ang.y
	var foot := _joint(knee, 21.0, lower)
	draw_line(hip, knee, col_dark, 13.0, true)
	draw_circle(hip, 7.0, col_dark)
	draw_circle(knee, 6.5, col_dark)
	draw_line(knee, foot, col_dark, 11.0, true)
	draw_line(knee.lerp(foot, 0.32), knee.lerp(foot, 0.86), col_trim, 2.0, true)
	draw_circle(foot, 6.5, col_metal)
	var dir := Vector2(sin(lower), cos(lower))
	var fwd := Vector2(cos(lower), -sin(lower))
	draw_colored_polygon(PackedVector2Array([
		foot + dir * 5.0 - fwd * 3.0,
		foot + dir * 5.0 + fwd * 9.0,
		foot - dir * 3.0 + fwd * 9.0,
		foot - dir * 4.0 - fwd * 3.0
	]), col_metal)

func _draw() -> void:
	var p := _compute_pose()
	var flash := hurt_flash > 0.0
	var metal := Color("#9ca7ad") if not flash else Color("#f6fbff")
	var dark_metal := Color("#46535d") if not flash else Color("#aebbc2")
	var cloak := Color("#176b43") if not flash else Color("#4b9c77")
	var trim := Color("#d0a14d")
	var glow := _glow_color()
	var lift: float = p["lift"]
	var bob: float = p["bob"]
	var lean: float = p["lean"]
	var cape_mul: float = p["cape"]
	var cape_rise: float = p["cape_rise"]
	var glow_v: float = p["glow"]
	var aura: float = p["aura"]
	var thruster: float = p["thruster"]
	var arm_f: Vector2 = p["arm_f"]
	var arm_b: Vector2 = p["arm_b"]
	var leg_f: Vector2 = p["leg_f"]
	var leg_b: Vector2 = p["leg_b"]
	var hip_pivot := Vector2(0.0, -43.0 + bob)

	draw_set_transform(Vector2(0.0, lift), 0.0, Vector2(facing, 1.0))

	# Energy aura behind the character.
	if aura > 0.05:
		var aura_r := 48.0 + 14.0 * aura + sin(animation_time * 9.0) * 3.0
		draw_circle(Vector2(0.0, -58.0), aura_r, Color(glow.r, glow.g, glow.b, 0.11 * aura))
		draw_arc(Vector2(0.0, -58.0), aura_r, 0.0, TAU, 40, Color(glow.r, glow.g, glow.b, 0.55 * aura), 3.0, true)
		draw_arc(Vector2(0.0, -58.0), aura_r - 8.0, animation_time * 2.0, animation_time * 2.0 + PI * 1.2, 24, Color(1.0, 1.0, 1.0, 0.35 * aura), 2.0, true)

	# Rear cloak with wind / flare driven by pose.
	var wind := sin(animation_time * 4.2) * 6.0 - velocity.x * facing * 0.02
	var tail_mid := Vector2(-(28.0 + 20.0 * cape_mul) + wind, -50.0 + (1.0 - cape_rise) * 24.0 - cape_rise * 34.0 + wind * 0.25)
	var tail_low := Vector2(-(18.0 + 14.0 * cape_mul) + wind * 0.5, -18.0 + (1.0 - cape_rise) * 16.0 - cape_rise * 30.0 + wind * 0.2)
	var top_attach := Vector2(-7.0, -86.0 + bob)
	var cape_points := PackedVector2Array([
		top_attach, Vector2(-22.0, -74.0 + bob), tail_mid, tail_low,
		Vector2(-7.0, -48.0 + bob), Vector2(9.0, -72.0 + bob)
	])
	draw_colored_polygon(cape_points, cloak)
	draw_polyline(PackedVector2Array([top_attach, Vector2(-22.0, -74.0 + bob), tail_mid, tail_low]), Color("#39a56b"), 3.0, true)

	# Back arm (behind torso).
	var shoulder_b := _rot(Vector2(-10.0, -80.0 + bob), hip_pivot, lean)
	var arm_b_rot := Vector2(arm_b.x + lean * 0.35, arm_b.y)
	_draw_arm(shoulder_b, arm_b_rot, dark_metal.darkened(0.14), dark_metal, dark_metal.lightened(0.2))

	# Legs.
	_draw_leg(Vector2(-6.0, -43.0 + bob), leg_b, dark_metal.darkened(0.08), metal.darkened(0.18), trim.darkened(0.15))
	_draw_leg(Vector2(6.0, -43.0 + bob), leg_f, dark_metal, metal, trim)

	# Torso, chest plate, belt and reactor.
	var torso_outer := _rot_points([
		Vector2(-21, -88 + bob), Vector2(21, -88 + bob), Vector2(25, -46 + bob),
		Vector2(17, -30 + bob), Vector2(-17, -30 + bob), Vector2(-25, -46 + bob)
	], hip_pivot, lean)
	draw_colored_polygon(torso_outer, metal)
	var torso_inner := _rot_points([
		Vector2(-16, -82 + bob), Vector2(16, -82 + bob), Vector2(17, -46 + bob), Vector2(-17, -46 + bob)
	], hip_pivot, lean)
	draw_colored_polygon(torso_inner, dark_metal)
	var chest := _rot_points([
		Vector2(-9, -78 + bob), Vector2(9, -78 + bob), Vector2(13, -50 + bob), Vector2(-13, -50 + bob)
	], hip_pivot, lean)
	draw_colored_polygon(chest, Color("#7d8990") if not flash else Color("#dbe7ee"))
	var belt_a := _rot(Vector2(-20, -36 + bob), hip_pivot, lean)
	var belt_b := _rot(Vector2(20, -36 + bob), hip_pivot, lean)
	draw_line(belt_a, belt_b, trim, 3.0, true)
	var reactor := _rot(Vector2(0.0, -64.0 + bob), hip_pivot, lean)
	var reactor_r := 6.5 + 1.6 * minf(glow_v, 2.0)
	draw_circle(reactor, 11.0 + 5.0 * glow_v, Color(glow.r, glow.g, glow.b, 0.16 + 0.10 * minf(glow_v, 1.5)))
	draw_circle(reactor, reactor_r, glow)
	draw_circle(reactor, reactor_r * 0.45, Color("#f2fff8"))

	# Helmet and faceplate.
	var helm := _rot_points([
		Vector2(-20, -91 + bob), Vector2(-15, -110 + bob), Vector2(0, -119 + bob),
		Vector2(16, -110 + bob), Vector2(21, -91 + bob), Vector2(15, -78 + bob), Vector2(-15, -78 + bob)
	], hip_pivot, lean)
	draw_colored_polygon(helm, metal)
	var mask := _rot_points([
		Vector2(-14, -105 + bob), Vector2(0, -113 + bob), Vector2(14, -105 + bob),
		Vector2(12, -89 + bob), Vector2(-12, -89 + bob)
	], hip_pivot, lean)
	draw_colored_polygon(mask, Color("#4c5860") if not flash else Color("#a8bac6"))
	var eye_l1 := _rot(Vector2(-12, -100 + bob), hip_pivot, lean)
	var eye_l2 := _rot(Vector2(-3, -98 + bob), hip_pivot, lean)
	var eye_r1 := _rot(Vector2(3, -98 + bob), hip_pivot, lean)
	var eye_r2 := _rot(Vector2(12, -100 + bob), hip_pivot, lean)
	var eye_col := glow.lerp(Color("#ffffff"), clampf(glow_v * 0.35, 0.0, 0.7))
	draw_line(eye_l1, eye_l2, eye_col, 3.0 + minf(glow_v, 1.5), true)
	draw_line(eye_r1, eye_r2, eye_col, 3.0 + minf(glow_v, 1.5), true)
	if glow_v > 0.8:
		draw_line(eye_l1, eye_r1, Color(glow.r, glow.g, glow.b, 0.35), 7.0, true)
	var mouth_a := _rot(Vector2(-9, -85 + bob), hip_pivot, lean)
	var mouth_b := _rot(Vector2(9, -85 + bob), hip_pivot, lean)
	draw_line(mouth_a, mouth_b, dark_metal, 3.0, true)
	var brow_a := _rot(Vector2(-18, -92 + bob), hip_pivot, lean)
	var brow_b := _rot(Vector2(18, -92 + bob), hip_pivot, lean)
	draw_line(brow_a, brow_b, trim, 2.0, true)

	# Front arm + pauldrons.
	var shoulder_f := _rot(Vector2(10.0, -80.0 + bob), hip_pivot, lean)
	var hand_col := trim
	if glow_v > 0.35:
		hand_col = glow
	_draw_arm(shoulder_f, Vector2(arm_f.x + lean * 0.35, arm_f.y), metal.darkened(0.08), metal, hand_col)
	# Back pauldron.
	draw_circle(shoulder_b, 10.5, metal.darkened(0.22))
	draw_circle(shoulder_b, 6.0, dark_metal)
	# Front pauldron with rim.
	draw_circle(shoulder_f, 11.0, metal)
	draw_circle(shoulder_f, 6.0, dark_metal)
	draw_arc(shoulder_f, 11.0, 0.0, TAU, 24, trim, 2.0, true)
	# Casting halo at front hand when energy is high.
	if glow_v > 0.9:
		var eh := _joint(_joint(shoulder_f, 17.0, arm_f.x + lean * 0.35), 18.0, arm_f.x + lean * 0.35 + arm_f.y)
		draw_circle(eh, 14.0 + 4.0 * sin(animation_time * 18.0), Color(glow.r, glow.g, glow.b, 0.22))
		draw_arc(eh, 17.0, 0.0, TAU, 22, Color(glow.r, glow.g, glow.b, 0.75), 2.0, true)

	# Flight thrusters.
	if thruster > 0.05 and not is_dead:
		var flick := 0.72 + 0.28 * sin(animation_time * 31.0)
		for tx in [-12.0, 12.0]:
			var plume := (16.0 + 24.0 * flick) * thruster
			draw_colored_polygon(PackedVector2Array([
				Vector2(tx - 6.0, 8.0), Vector2(tx + 6.0, 8.0), Vector2(tx + 2.0 * flick, 8.0 + plume)
			]), Color(glow.r, glow.g, glow.b, 0.55))
			draw_line(Vector2(tx, 8.0), Vector2(tx, 8.0 + plume * 0.75), Color("#eafff8"), 3.0, true)
			draw_circle(Vector2(tx, 8.0), 5.5, Color(glow.r, glow.g, glow.b, 0.8))

	# Energy guard ward.
	if shield_active and not is_dead:
		var ward := Vector2(8.0, -56.0)
		var ward_live := energy > 0.0
		var ward_flash := clampf(shield_flash / SHIELD_FLASH_TIME, 0.0, 1.0)
		var ward_pulse := 0.5 + 0.5 * sin(animation_time * 9.0)
		var ward_dim := 1.0 if ward_live else 0.3
		draw_arc(ward, 64.0, -1.35, 1.35, 36, Color(glow.r, glow.g, glow.b, 0.82 * ward_dim), 5.0, true)
		draw_arc(ward, 56.0, -1.15, 1.15, 30, Color(1.0, 1.0, 1.0, 0.35 * ward_dim), 2.0, true)
		draw_circle(Vector2(60.0, -56.0), 8.0, Color(glow.r, glow.g, glow.b, 0.75 * ward_dim))
		draw_circle(Vector2(60.0, -56.0), 3.5, Color("#f4fff8") if ward_live else Color(0.7, 0.75, 0.74, 0.6))
		if ward_live:
			draw_arc(ward, 72.0, -1.5, 1.5, 40, Color(glow.r, glow.g, glow.b, 0.2 + 0.12 * ward_pulse), 2.5, true)
		if ward_flash > 0.0:
			# Deflection flash: white-gold shock rings burst off the ward.
			draw_arc(ward, 66.0 + 30.0 * (1.0 - ward_flash), 0.0, TAU, 44, Color(1.0, 0.94, 0.72, ward_flash), 5.0, true)
			draw_arc(ward, 50.0 + 20.0 * (1.0 - ward_flash), 0.0, TAU, 36, Color(glow.r, glow.g, glow.b, ward_flash * 0.85), 3.5, true)
			draw_circle(Vector2(52.0, -56.0), 12.0 * ward_flash + 4.0, Color(1.0, 0.96, 0.8, ward_flash * 0.75))

	# Invulnerability shimmer.
	if invulnerability > 0.0 and int(animation_time * 22.0) % 2 == 0:
		draw_arc(Vector2(0.0, -57.0), 64.0, 0.0, TAU, 36, Color(0.75, 0.9, 1.0, 0.5), 2.0, true)

	_draw_fx()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_fx() -> void:
	for f in fx:
		var t: float = f["t"]
		var life: float = f["life"]
		var prog := clampf(t / maxf(life, 0.001), 0.0, 1.0)
		var alpha := pow(1.0 - prog, 1.25)
		var c: Color = f["color"]
		var pos: Vector2 = f["pos"]
		var size: float = f["size"]
		var vel: Vector2 = f["vel"]
		var angle: float = f["angle"]
		var col := Color(c.r, c.g, c.b, c.a * alpha)
		match str(f["kind"]):
			"ring":
				var r := size * (0.18 + 0.82 * (1.0 - pow(1.0 - prog, 2.0)))
				draw_arc(pos, r, 0.0, TAU, 40, col, 4.0 * (1.0 - prog) + 1.2, true)
				draw_arc(pos, r * 0.72, 0.0, TAU, 30, Color(c.r, c.g, c.b, alpha * 0.4), 2.0, true)
			"sigil":
				var r2 := size * (0.86 + 0.14 * prog)
				var rot := t * 1.6 + angle
				draw_arc(pos, r2, 0.0, TAU, 48, col, 3.0, true)
				draw_arc(pos, r2 * 0.74, 0.0, TAU, 36, Color(c.r, c.g, c.b, alpha * 0.75), 2.0, true)
				draw_arc(pos, r2 * 0.36, rot, rot + PI * 1.5, 24, Color(c.r, c.g, c.b, alpha * 0.8), 2.0, true)
				for i in range(8):
					var a := rot + float(i) * TAU / 8.0
					var dir := Vector2(cos(a), sin(a))
					draw_line(pos + dir * r2 * 0.78, pos + dir * r2 * 1.04, col, 2.5, true)
					draw_circle(pos + dir * r2 * 0.88, 2.6, Color(1.0, 1.0, 1.0, alpha * 0.8))
			"slash":
				var r3 := size * (0.82 + 0.30 * prog)
				draw_arc(pos, r3, angle - 0.95, angle + 0.95, 20, col, 7.0 * (1.0 - prog) + 2.0, true)
				draw_arc(pos, r3 * 0.88, angle - 0.72, angle + 0.72, 16, Color(1.0, 1.0, 1.0, alpha * 0.65), 2.5, true)
			"spark":
				draw_circle(pos, maxf(1.2, size * (1.0 - prog * 0.7)), col)
				if vel.length_squared() > 1.0:
					draw_line(pos, pos - vel.normalized() * size * 2.2 * (1.0 - prog), Color(c.r, c.g, c.b, alpha * 0.65), 2.5, true)
			"streak":
				var dir2 := Vector2(cos(angle), sin(angle))
				var length := size * (0.5 + 0.8 * prog)
				draw_line(pos, pos - dir2 * length, col, 5.0 * (1.0 - prog) + 1.5, true)
				draw_line(pos, pos + dir2 * length * 0.25, Color(1.0, 1.0, 1.0, alpha * 0.6), 2.0, true)
			"orb":
				var orb_pos := pos + Vector2(cos(t * vel.x + angle), sin(t * vel.x + angle)) * size
				draw_circle(orb_pos, 13.0, Color(c.r, c.g, c.b, alpha * 0.28))
				draw_circle(orb_pos, 6.5, col)
				draw_circle(orb_pos, 2.8, Color(1.0, 1.0, 1.0, alpha * 0.9))
				draw_arc(orb_pos, 10.0 + 2.0 * sin(t * 20.0), 0.0, TAU, 18, col, 1.8, true)
			"column":
				var w := 46.0 + 14.0 * sin(t * 26.0 + pos.x)
				w *= (1.0 - prog * 0.45)
				var base_y := pos.y
				var top_y := base_y - size
				draw_rect(Rect2(pos.x - w * 0.5, top_y, w, size), Color(c.r, c.g, c.b, alpha * 0.22))
				draw_rect(Rect2(pos.x - w * 0.2, top_y, w * 0.4, size), Color(1.0, 1.0, 1.0, alpha * 0.45))
				draw_line(Vector2(pos.x - w * 0.5, top_y), Vector2(pos.x - w * 0.5, base_y), Color(c.r, c.g, c.b, alpha * 0.7), 2.5, true)
				draw_line(Vector2(pos.x + w * 0.5, top_y), Vector2(pos.x + w * 0.5, base_y), Color(c.r, c.g, c.b, alpha * 0.7), 2.5, true)
				draw_circle(Vector2(pos.x, base_y), w * 0.62, Color(c.r, c.g, c.b, alpha * 0.25))
			"lightning":
				var ldir := Vector2(cos(angle), sin(angle))
				var lperp := Vector2(-ldir.y, ldir.x)
				var pts := PackedVector2Array()
				for i in range(8):
					var frac := float(i) / 7.0
					var off := 0.0
					if i > 0 and i < 7:
						off = sin(float(i) * 12.9898 + angle * 7.0 + t * 30.0) * 14.0
					pts.append(pos + ldir * size * frac + lperp * off)
				draw_polyline(pts, Color(c.r, c.g, c.b, alpha * 0.35), 8.0, true)
				draw_polyline(pts, col, 2.8, true)
			"crack":
				var grow := 0.35 + 0.65 * (1.0 - pow(1.0 - prog, 2.0))
				for side in [-1.0, 1.0]:
					var side_f: float = float(side)
					for branch in [0, 1]:
						var branch_i: int = int(branch)
						var pts2 := PackedVector2Array([pos + Vector2(0.0, -2.0)])
						var seg: float = size * 0.22
						for i in range(1, 6):
							var bx: float = side_f * seg * float(i) * grow + side_f * (8.0 if i % 2 == 0 else -4.0) + float(branch_i) * side_f * 10.0 * float(i) * 0.3
							pts2.append(pos + Vector2(bx, -2.0 - float(branch_i) * 8.0 * sin(float(i) * 1.3)))
						draw_polyline(pts2, Color(c.r, c.g, c.b, alpha * (0.85 - 0.3 * float(branch_i))), 4.0 - float(branch_i), true)
				draw_line(pos, pos + Vector2(0.0, -size * 0.22 * grow), col, 4.0, true)
			"star":
				# Ground-slam impact starburst: an expanding 12-point flash.
				var star_r := size * (0.28 + 0.72 * (1.0 - pow(1.0 - prog, 2.0)))
				var star_rot := angle + t * 2.4
				var star_pts := PackedVector2Array()
				for i in range(24):
					var sa := star_rot + float(i) * TAU / 24.0
					var sr := star_r if i % 2 == 0 else star_r * (0.36 if i % 4 == 0 else 0.52)
					star_pts.append(pos + Vector2(cos(sa), sin(sa)) * sr)
				draw_colored_polygon(star_pts, Color(c.r, c.g, c.b, alpha * 0.5))
				star_pts.append(star_pts[0])
				draw_polyline(star_pts, col, 3.0 * (1.0 - prog) + 1.0, true)
				draw_circle(pos, star_r * 0.20, Color(1.0, 1.0, 1.0, alpha * 0.85))
				draw_arc(pos, star_r * 0.46, 0.0, TAU, 28, Color(1.0, 1.0, 1.0, alpha * 0.5), 2.5, true)
			"groundwave":
				# Shockwave racing outwards along the ground plane.
				var gw_rx := size * (0.10 + 0.90 * (1.0 - pow(1.0 - prog, 2.0)))
				var gw_ry := gw_rx * 0.15
				for layer in [0, 1]:
					var lf: float = float(layer)
					var lrx := gw_rx * (1.0 - 0.26 * lf)
					var lry := gw_ry * (1.0 - 0.26 * lf)
					var lpts := PackedVector2Array()
					for i in range(37):
						var ga2 := PI + float(i) * PI / 36.0
						lpts.append(pos + Vector2(cos(ga2) * lrx, sin(ga2) * lry))
					draw_polyline(lpts, Color(c.r, c.g, c.b, alpha * (0.95 - 0.45 * lf)), 5.5 * (1.0 - prog) + 1.2 + lf, true)
				var dust_pts := PackedVector2Array()
				for i in range(33):
					var da := PI + float(i) * PI / 32.0
					dust_pts.append(pos + Vector2(cos(da) * gw_rx, sin(da) * gw_ry - 4.0 - 10.0 * prog * absf(sin(da))))
				draw_polyline(dust_pts, Color(1.0, 1.0, 1.0, alpha * 0.35), 2.0, true)
			"shard":
				# Spinning rock fragment with a fading motion trail.
				var sh_scale := size * (1.0 - 0.45 * prog)
				var sh_rot := angle + t * 11.0
				var sh_pts := PackedVector2Array([
					pos + Vector2(cos(sh_rot), sin(sh_rot)) * sh_scale * 1.4,
					pos + Vector2(cos(sh_rot + 2.2), sin(sh_rot + 2.2)) * sh_scale * 0.8,
					pos + Vector2(cos(sh_rot + 3.6), sin(sh_rot + 3.6)) * sh_scale * 0.95,
					pos + Vector2(cos(sh_rot + 5.1), sin(sh_rot + 5.1)) * sh_scale * 0.7
				])
				if vel.length_squared() > 100.0:
					draw_line(pos, pos - vel * 0.045, Color(c.r, c.g, c.b, alpha * 0.35), 3.0, true)
				draw_colored_polygon(sh_pts, col)
				sh_pts.append(sh_pts[0])
				draw_polyline(sh_pts, Color(1.0, 0.96, 0.82, alpha * 0.7), 1.5, true)
			"rift":
				# Rift Kick dimensional tear: a bright vertical slit that races forward.
				var rdir := Vector2(cos(angle), sin(angle))
				var rperp := Vector2(-rdir.y, rdir.x)
				var rlen := size * (0.62 + 0.38 * (1.0 - prog))
				var rwid := size * (0.16 + 0.06 * sin(t * 44.0))
				var lens := PackedVector2Array()
				for i in range(9):
					var lf2 := float(i) / 8.0
					var ly := lerpf(-rlen * 0.5, rlen * 0.5, lf2)
					var lw := sin(lf2 * PI) * rwid * (1.0 if i % 2 == 0 else 0.72)
					lens.append(pos + rperp * ly - rdir * lw)
				for i in range(8, -1, -1):
					var lf3 := float(i) / 8.0
					var ly2 := lerpf(-rlen * 0.5, rlen * 0.5, lf3)
					var lw2 := sin(lf3 * PI) * rwid * (1.0 if i % 2 == 0 else 0.72)
					lens.append(pos + rperp * ly2 + rdir * lw2)
				draw_colored_polygon(lens, Color(c.r, c.g, c.b, alpha * 0.42))
				lens.append(lens[0])
				draw_polyline(lens, col, 3.2, true)
				draw_line(pos - rperp * rlen * 0.42, pos + rperp * rlen * 0.42, Color(1.0, 1.0, 1.0, alpha * 0.9), 2.4, true)
				draw_line(pos - rdir * rwid * 1.1, pos + rdir * rwid * 4.2, Color(c.r, c.g, c.b, alpha * 0.6), 2.0, true)
				draw_line(pos + rdir * rwid * 0.9, pos + rdir * rwid * 4.8 - rperp * rlen * 0.12, Color(1.0, 1.0, 1.0, alpha * 0.5), 1.6, true)
				draw_circle(pos + rperp * rlen * 0.5, 4.0, Color(1.0, 1.0, 1.0, alpha * 0.85))
				draw_circle(pos - rperp * rlen * 0.5, 4.0, Color(1.0, 1.0, 1.0, alpha * 0.85))
