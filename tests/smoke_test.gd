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

func _pose_signature(p: Dictionary) -> String:
	var arm_f: Vector2 = p["arm_f"]
	var leg_f: Vector2 = p["leg_f"]
	return "%.2f|%.2f|%.2f|%.2f|%.1f|%.2f" % [arm_f.x, arm_f.y, leg_f.x, leg_f.y, float(p["lift"]), float(p["lean"])]

func _enemy_projectile_count() -> int:
	var count := 0
	for projectile in game.projectiles:
		if str(projectile["team"]) == "enemy":
			count += 1
	return count

func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	game = packed.instantiate()
	root.add_child(game)
	await process_frame
	var player = game.player
	check(game.state == "menu", "boots into main menu")
	check(game.level_count() == 2, "two rounds are configured")
	var opening_summary: String = game.progress_summary()
	check(game.has_next_level() and opening_summary.contains("ROUND 1") and opening_summary.contains("ROUND 2"), "Round 1 has a next round and progress summary covers both rounds")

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

	# --- Flight ------------------------------------------------------------
	await _fresh_game()
	player.position = Vector2(180, 560)
	player.request_action("jump")
	await wait_physics(6)
	check(not player.is_flying and not player.is_on_floor(), "first jump press leaves the ground without flying")
	player.request_action("jump")
	await physics_frame
	check(player.is_flying, "pressing jump again in mid-air starts flight")
	check(player.energy < 100.0, "starting flight spends energy")
	player.set_touch_action("jump", true)
	await wait_physics(80)
	check(player.is_flying and player.position.y <= 302.0, "holding JUMP/SPACE ascends to the flight ceiling")
	check(player.action_anim == "" and player.animation_state == "flying", "flight pose state becomes flying")
	var energy_before: float = player.energy
	await wait_physics(20)
	check(player.energy < energy_before, "flight drains energy over time")
	check(player.position.y < 420.0, "hero stays airborne while flying")
	player.request_action("heavy")
	await physics_frame
	check(player.diving and not player.is_flying, "heavy while flying triggers a dive kick")
	check(player.action_anim == "dive_kick", "dive kick animation state plays")
	await wait_physics(60)
	check(player.diving == false and player.is_on_floor(), "dive kick lands back on the floor")
	await _fresh_game()
	player.request_action("fly")
	await wait_physics(10)
	check(player.is_flying, "fly action lifts off from the ground")
	await physics_frame
	check(player.animation_state == "flying", "lift-off switches the hero to the flying animation")
	player.request_action("fly")
	await physics_frame
	check(not player.is_flying, "fly action toggles flight off")
	player.request_action("fly")
	await wait_physics(5)
	player.energy = 0.25
	await wait_physics(10)
	check(not player.is_flying, "flight ends when energy runs out")
	check(player.animation_state == "jump_rising" or player.animation_state == "fall" or player.is_on_floor(), "hero falls after energy runs out mid-flight")
	var low_energy: float = player.energy
	await wait_physics(25)
	check(player.energy > low_energy, "energy regenerates while grounded")

	# --- Armor mode: five-hit punch/kick chain ------------------------------
	await _fresh_game()
	player.mode_index = 1
	player.position = Vector2(330, 560)
	player.facing = 1.0
	var trooper = game.spawn_enemy("trooper", 400, 560, false)
	trooper.set_process(false)
	player.request_action("light")
	await process_frame
	check(trooper.health == 37, "armor combo hit 1 (Iron Jab) deals 18")
	check(player.action_anim == "armor_jab" and player.last_move_name == "IRON JAB", "hit 1 plays the Iron Jab animation")
	await wait_physics(20)
	player.request_action("light")
	await process_frame
	check(trooper.health == 17, "armor combo hit 2 (Gauntlet Cross) deals 20")
	check(player.action_anim == "armor_cross" and player.last_move_name == "GAUNTLET CROSS", "hit 2 plays the Gauntlet Cross animation")
	await wait_physics(20)
	player.request_action("light")
	await process_frame
	check(not is_instance_valid(trooper) or trooper.health == 0, "armor combo hit 3 (Roundhouse Kick) deals 24 and kills the trooper")
	check(player.action_anim == "armor_roundhouse" and player.last_move_name == "ROUNDHOUSE KICK", "hit 3 plays the Roundhouse Kick animation")
	check(game.current_combo == 3, "three-hit combo raises the combo counter to 3")
	check(game.shards > 0 and game.score > 0, "defeating an enemy awards shards and score")

	# Verify all five links of the Armor chain on a tough target.
	await _fresh_game()
	player.mode_index = 1
	player.position = Vector2(330, 560)
	player.facing = 1.0
	var dummy_hp = game.spawn_enemy("colossus", 410, 560, false)
	dummy_hp.set_process(false)
	var armor_expected := [[18, 522, "armor_jab"], [20, 502, "armor_cross"], [24, 478, "armor_roundhouse"], [26, 452, "armor_axe_kick"], [40, 412, "armor_meteor"]]
	for i in range(armor_expected.size()):
		dummy_hp.global_position.x = 410.0
		player.request_action("light")
		await process_frame
		check(dummy_hp.health == armor_expected[i][1] and player.action_anim == armor_expected[i][2], "armor chain link %d: %s" % [i + 1, armor_expected[i][2]])
		await wait_physics(23)
	check(player.last_move_name == "METEOR FIST", "armor chain finisher is named Meteor Fist")

	# Armor heavy: standalone haymaker vs combo-linked Rising Titan Kick.
	await _fresh_game()
	player.mode_index = 1
	player.position = Vector2(330, 560)
	player.facing = 1.0
	var brute = game.spawn_enemy("colossus", 410, 560, false)
	brute.set_process(false)
	player.request_action("heavy")
	await process_frame
	check(brute.health == 492 and player.action_anim == "armor_heavy", "armor heavy punch deals 48 with its own animation")
	check(player.last_move_name == "TITAN HAYMAKER", "standalone armor heavy is Titan Haymaker")
	await wait_physics(46)
	brute.global_position.x = 410.0
	player.request_action("light")
	await wait_physics(20)
	brute.global_position.x = 410.0
	player.request_action("light")
	await wait_physics(18)
	brute.global_position.x = 410.0
	player.request_action("heavy")
	await process_frame
	check(player.action_anim == "armor_rising_kick" and player.last_move_name == "RISING TITAN KICK", "heavy after two light hits links into Rising Titan Kick")
	check(brute.health == 492 - 18 - 20 - 62, "linked Rising Titan Kick deals 62 damage")

	# Armor dash strike.
	await _fresh_game()
	player.mode_index = 1
	player.position = Vector2(330, 560)
	player.facing = 1.0
	player.attack_cooldown = 0.0
	var dash_target = game.spawn_enemy("colossus", 430, 560, false)
	dash_target.set_process(false)
	player.request_action("dash")
	await wait_physics(9)
	player.request_action("light")
	await process_frame
	check(player.action_anim == "armor_dash_kick" and player.last_move_name == "BLITZ KICK", "hitting light during a dash performs Blitz Kick")
	check(dash_target.health == 510, "Blitz Kick deals 30 damage")

	# --- Mystic mode: ranged bolt chain, melee chain, beam and cost ---------
	await _fresh_game()
	player.mode_index = 0
	player.position = Vector2(300, 560)
	player.facing = 1.0
	var drone = game.spawn_enemy("drone", 520, 430, false)
	drone.set_process(false)
	player.request_action("light")
	await process_frame
	check(player.action_anim == "mystic_bolt_1" and player.last_move_name == "MYSTIC BOLT", "mystic first bolt plays its cast animation")
	await wait_physics(30)
	check(drone.health == 20, "mystic bolt hits a hovering drone for 22")
	check(player.energy < 100.0, "mystic bolt spends energy")

	await _fresh_game()
	player.mode_index = 0
	player.position = Vector2(300, 560)
	player.facing = 1.0
	for i in range(3):
		player.request_action("light")
		await process_frame
		var last_proj: Dictionary = game.projectiles[game.projectiles.size() - 1]
		if i == 0:
			check(str(last_proj["kind"]) == "mystic_bolt" and int(last_proj["damage"]) == 22 and player.action_anim == "mystic_bolt_1", "ranged chain 1: Mystic Bolt 22")
		elif i == 1:
			check(str(last_proj["kind"]) == "mystic_bolt" and int(last_proj["damage"]) == 22 and player.action_anim == "mystic_bolt_2" and player.last_move_name == "TWIN BOLT", "ranged chain 2: Twin Bolt 22")
		else:
			check(str(last_proj["kind"]) == "mystic_pulse" and int(last_proj["damage"]) == 30 and player.action_anim == "mystic_pulse" and player.last_move_name == "SPIRIT PULSE", "ranged chain 3: Spirit Pulse 30")
		await wait_physics(21)
	check(player.energy <= 92.0 and player.energy >= 85.0, "mystic ranged chain spends 14 energy across its three shots")

	# Mystic melee chain when a target is in reach.
	await _fresh_game()
	player.mode_index = 0
	player.position = Vector2(330, 560)
	player.facing = 1.0
	var m_target = game.spawn_enemy("colossus", 410, 560, false)
	m_target.set_process(false)
	var mystic_expected := [[14, 526, "mystic_jab", "SPIRIT JAB"], [16, 510, "mystic_kick", "SPIRIT KICK"], [24, 486, "mystic_palm", "SOUL PALM"]]
	for i in range(mystic_expected.size()):
		m_target.global_position.x = 410.0
		player.request_action("light")
		await process_frame
		check(m_target.health == mystic_expected[i][1] and player.action_anim == mystic_expected[i][2] and player.last_move_name == mystic_expected[i][3], "mystic melee chain link %d: %s" % [i + 1, mystic_expected[i][3]])
		await wait_physics(21 if i < 2 else 25)
	m_target.global_position.x = 410.0
	player.request_action("heavy")
	await process_frame
	check(player.action_anim == "mystic_heavy_kick" and player.last_move_name == "DRAGON KICK" and m_target.health == 486 - 38, "Mystic heavy in melee range is Dragon Kick (38)")

	await _fresh_game()
	player.mode_index = 0
	player.position = Vector2(250, 560)
	player.facing = 1.0
	var t1 = game.spawn_enemy("trooper", 450, 560, false)
	var t2 = game.spawn_enemy("trooper", 550, 560, false)
	t1.set_process(false)
	t2.set_process(false)
	player.request_action("heavy")
	await process_frame
	check(player.action_anim == "mystic_beam" and player.last_move_name == "ARC BEAM", "Mystic heavy at range is Arc Beam")
	await wait_physics(40)
	check((not is_instance_valid(t1) or t1.health == 0) and (not is_instance_valid(t2) or t2.health == 0), "mystic piercing beam hits two enemies in a line")

	# --- Arcane mode: four-hit chain, heavies and special ------------------
	await _fresh_game()
	player.mode_index = 2
	player.position = Vector2(330, 560)
	player.facing = 1.0
	var target = game.spawn_enemy("trooper", 400, 560, false)
	target.set_process(false)
	player.request_action("light")
	await process_frame
	check(target.health == 43, "arcane strike (Rift Jab) deals 12")
	check(player.action_anim == "arcane_palm" and player.last_move_name == "RIFT JAB", "arcane hit 1 plays its animation")
	await wait_physics(20)
	player.request_action("special")
	await process_frame
	check(player.action_anim == "special_arcane" and player.last_move_name == "RIFT KICK", "Arcane special plays Rift Kick animation")
	check(not is_instance_valid(target) or target.health == 0, "arcane burst deals 50 and finishes the trooper")

	await _fresh_game()
	player.mode_index = 2
	player.position = Vector2(330, 560)
	player.facing = 1.0
	var a_target = game.spawn_enemy("colossus", 410, 560, false)
	a_target.set_process(false)
	var arcane_expected := [[12, 528, "arcane_palm", "RIFT JAB"], [14, 514, "arcane_slip_kick", "SLIP KICK"], [16, 498, "arcane_spin_kick", "PHASE KICK"], [22, 476, "arcane_breaker", "ARCANE BREAKER"]]
	for i in range(arcane_expected.size()):
		a_target.global_position.x = 410.0
		player.request_action("light")
		await process_frame
		check(a_target.health == arcane_expected[i][1] and player.action_anim == arcane_expected[i][2] and player.last_move_name == arcane_expected[i][3], "arcane chain link %d: %s" % [i + 1, arcane_expected[i][3]])
		await wait_physics(23)
	a_target.global_position.x = 410.0
	player.request_action("heavy")
	await process_frame
	check(player.action_anim == "arcane_heavy" and a_target.health == 476 - 35, "standalone arcane heavy is Rift Breaker (35)")
	await wait_physics(44)
	a_target.global_position.x = 410.0
	player.request_action("light")
	await wait_physics(16)
	a_target.global_position.x = 410.0
	player.request_action("light")
	await wait_physics(18)
	a_target.global_position.x = 410.0
	player.request_action("heavy")
	await process_frame
	check(player.action_anim == "arcane_cyclone_kick" and player.last_move_name == "CYCLONE KICK" and a_target.health == 476 - 35 - 12 - 14 - 46, "heavy after two light hits links into Cyclone Kick (46)")
	await _fresh_game()
	player.mode_index = 2
	player.position = Vector2(330, 560)
	player.facing = 1.0
	player.attack_cooldown = 0.0
	var ad_target = game.spawn_enemy("colossus", 430, 560, false)
	ad_target.set_process(false)
	player.request_action("dash")
	await wait_physics(9)
	player.request_action("light")
	await process_frame
	check(player.action_anim == "arcane_dash_kick" and player.last_move_name == "PHASE STRIKE" and ad_target.health == 514, "dash + light in Arcane is Phase Strike (26)")

	# --- Dive kick damage on landing ---------------------------------------
	await _fresh_game()
	player.mode_index = 1
	player.position = Vector2(330, 560)
	player.facing = 1.0
	var dive_target = game.spawn_enemy("colossus", 430, 560, false)
	dive_target.set_process(false)
	player.request_action("fly")
	await wait_physics(12)
	player.request_action("heavy")
	await wait_physics(55)
	check(player.action_anim == "dive_land" or player.action_anim == "", "dive kick finishes with a landing animation")
	check(dive_target.health == 540 - 58, "Armor dive kick landing blast deals 58")
	check(player.is_on_floor() and not player.is_flying, "hero is grounded after the dive kick")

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

	# --- Guard ward: fire bolts are blocked and reflected weaker ------------
	await _fresh_game()
	player.position = Vector2(300, 560)
	player.facing = 1.0
	player.mode_index = 1
	player.energy = 60.0
	player.invulnerability = 0.0
	player.shield_active = true
	var reflect_target = game.spawn_enemy("colossus", 560, 560, false)
	reflect_target.set_process(false)
	game._on_enemy_projectile(Vector2(430, 505), -1.0, 20)
	var saw_flash := false
	for _i in range(40):
		await wait_physics(1)
		if player.shield_flash > 0.0:
			saw_flash = true
		if game.shield_reflections > 0:
			break
	check(game.shield_blocks == 1 and game.shield_reflections == 1, "held guard blocks the fire bolt and counts a reflection")
	check(player.health == 100, "reflected fire bolt deals no damage to the guarding hero")
	check(player.energy <= 57.0 and player.energy >= 54.0, "ward reflection spends 5 energy")
	check(player.ultimate >= 3.0, "armor ward reflection charges ultimate")
	check(saw_flash, "ward flashes when it deflects a fire bolt")
	check(game.projectiles.size() == 1, "reflected bolt stays in flight")
	var back_bolt: Dictionary = game.projectiles[0]
	check(str(back_bolt["team"]) == "hero" and str(back_bolt["kind"]) == "reflected_bolt" and bool(back_bolt.get("reflected", false)), "fire bolt switches to a hero reflected bolt")
	check(int(back_bolt["damage"]) == 12, "20 damage fire bolt is reflected at 60% (12)")
	check(float(back_bolt["direction"]) > 0.0 and (back_bolt["velocity"] as Vector2).x > 0.0, "reflected bolt flies back toward the shooter")
	await wait_physics(45)
	check(is_instance_valid(reflect_target) and reflect_target.health == 540 - 12, "reflected bolt hits the shooter for reduced damage (12)")
	check(game.projectiles.is_empty(), "reflected bolt is consumed on impact")
	check(game.score >= 12 and player.ultimate >= 8.0, "reflected hit adds score and ultimate charge")

	# Damage scaling across fire-bolt sizes, plus energy and guard gates.
	await _fresh_game()
	player.shield_active = true
	player.mode_index = 1
	player.energy = 50.0
	player.ultimate = 0.0
	var r20: int = player.guard_projectile(20, 400.0)
	var r14: int = player.guard_projectile(14, 400.0)
	var r11: int = player.guard_projectile(11, 400.0)
	check(r20 == 12 and r14 == 8 and r11 == 7, "reflected damage is 60% of the incoming bolt (20->12, 14->8, 11->7)")
	check(r11 < 11 and r14 < 14 and r20 < 20, "reflected attacks always deal less than the original hit")
	check(is_equal_approx(player.energy, 35.0), "each guarded projectile spends 5 energy")
	check(is_equal_approx(player.ultimate, 9.0), "every armor ward deflect charges 3 ultimate")
	player.energy = 0.0
	check(player.guard_projectile(20, 400.0) == 0, "empty energy ward cannot reflect fire bolts")
	player.shield_active = false
	player.energy = 50.0
	check(player.guard_projectile(20, 400.0) == 0, "lowered guard cannot reflect fire bolts")

	await _fresh_game()
	player.mode_index = 0
	player.shield_active = true
	player.energy = 50.0
	player.ultimate = 0.0
	player.guard_projectile(20, 400.0)
	check(is_equal_approx(player.ultimate, 2.0), "mystic ward deflect charges 2 ultimate")

	# Unshielded fire bolt hits normally with no reflection.
	await _fresh_game()
	player.position = Vector2(300, 560)
	player.facing = 1.0
	player.energy = 100.0
	player.invulnerability = 0.0
	game._on_enemy_projectile(Vector2(430, 505), -1.0, 20)
	await wait_physics(35)
	check(player.health == 80 and game.shield_reflections == 0, "an unguarded fire bolt deals full damage and is not reflected")
	check(game.projectiles.is_empty(), "an unguarded fire bolt is consumed on hit")

	# --- Per-mode specials: damage, cost, animation state and VFX ----------
	var special_cases := [
		{"mode": 0, "anim": "special_mystic", "name": "ARCANE NOVA", "dmg": 45, "cost": 25.0, "fx": ["column", "sigil", "orb", "ring", "spark"]},
		{"mode": 1, "anim": "special_armor", "name": "SEISMIC HAMMERFIST", "dmg": 65, "cost": 30.0, "fx": ["groundwave", "star", "shard", "crack", "ring", "spark"]},
		{"mode": 2, "anim": "special_arcane", "name": "RIFT KICK", "dmg": 50, "cost": 20.0, "fx": ["rift", "slash", "streak", "ring", "spark"]}
	]
	for case in special_cases:
		await _fresh_game()
		player.mode_index = int(case["mode"])
		player.position = Vector2(300, 560)
		player.facing = 1.0
		player.energy = 100.0
		var spec_target = game.spawn_enemy("colossus", 390, 560, false)
		spec_target.set_process(false)
		player.request_action("special")
		await process_frame
		check(player.action_anim == str(case["anim"]), "%s special plays its own animation state" % player.current_mode())
		check(player.last_move_name == str(case["name"]), "%s special is named %s" % [player.current_mode(), str(case["name"])])
		check(player.action_duration >= 0.8, "%s special animation runs 0.8s or longer for its multi-stage motion" % player.current_mode())
		await wait_physics(2)
		check(player.fx.size() > 0, "%s special spawns animation VFX" % player.current_mode())
		check(player.energy <= 100.0 - float(case["cost"]) + 1.0, "%s special spends %.0f energy" % [player.current_mode(), float(case["cost"])])
		check(spec_target.health == 540 - int(case["dmg"]), "%s special deals %d damage" % [player.current_mode(), int(case["dmg"])])
		var seen_kinds := {}
		for _k in range(58):
			await wait_physics(1)
			for fx_entry in player.fx:
				seen_kinds[str(fx_entry["kind"])] = true
		for fx_kind in case["fx"]:
			check(seen_kinds.has(str(fx_kind)), "%s special VFX includes %s" % [player.current_mode(), str(fx_kind)])

	# Specials refuse to fire without enough energy.
	await _fresh_game()
	player.energy = 5.0
	player.request_action("special")
	await process_frame
	check(player.action_anim == "" and player.last_move_name == "", "special does nothing without enough energy")

	# --- Per-mode ultimates: damage, animation state and VFX ---------------
	var ultimate_cases := [
		{"mode": 0, "anim": "ultimate_mystic", "name": "CELESTIAL CATACLYSM"},
		{"mode": 1, "anim": "ultimate_armor", "name": "TITAN BREAKER"},
		{"mode": 2, "anim": "ultimate_arcane", "name": "RIFT TEMPEST"}
	]
	for case in ultimate_cases:
		await _fresh_game()
		player.mode_index = int(case["mode"])
		player.position = Vector2(330, 560)
		player.energy = 100.0
		player.ultimate = 100.0
		var ult_target = game.spawn_enemy("colossus", 560, 560, false)
		ult_target.set_process(false)
		player.request_action("ultimate")
		await process_frame
		check(player.action_anim == str(case["anim"]), "%s ultimate plays its own animation state" % player.current_mode())
		check(player.last_move_name == str(case["name"]), "%s ultimate is named %s" % [player.current_mode(), str(case["name"])])
		check(player.ultimate < 20.0, "%s ultimate consumes the full meter" % player.current_mode())
		check(player.invulnerability >= 0.7, "%s ultimate grants wind-up invulnerability" % player.current_mode())
		await wait_physics(2)
		check(player.fx.size() > 0, "%s ultimate spawns multi-stage VFX" % player.current_mode())
		check(ult_target.health == 540 - 220, "%s ultimate deals 220 damage in its radius" % player.current_mode())

	await _fresh_game()
	player.position = Vector2(330, 560)
	player.ultimate = 100.0
	var bulwark_target = game.spawn_enemy("bulwark", 430, 560, false)
	bulwark_target.set_process(false)
	player.request_action("ultimate")
	await process_frame
	check(not is_instance_valid(bulwark_target) or bulwark_target.health <= 0, "ultimate deals enough damage to destroy a Bulwark")

	# --- Animation data: procedural poses actually change per attack --------
	var anim_durations := {"special_mystic": 0.92, "special_armor": 0.94, "special_arcane": 0.84, "ultimate_mystic": 1.15, "ultimate_armor": 1.15, "ultimate_arcane": 1.05}
	for anim in anim_durations:
		var signatures := {}
		for frac in [0.0, 0.15, 0.3, 0.45, 0.6, 0.75, 0.9]:
			player.action_anim = str(anim)
			player.action_duration = float(anim_durations[anim])
			player.action_time = float(frac) * float(anim_durations[anim])
			signatures[_pose_signature(player._compute_pose())] = true
		check(signatures.size() >= 4, "%s animates through at least 4 distinct full-body poses" % str(anim))
	var sig_special := {}
	for anim in ["special_mystic", "special_armor", "special_arcane"]:
		player.action_anim = str(anim)
		player.action_duration = float(anim_durations[anim])
		player.action_time = float(anim_durations[anim]) * 0.5
		sig_special[_pose_signature(player._compute_pose())] = true
	check(sig_special.size() == 3, "the three specials have unique mid-cast poses")
	var sig_ultimate := {}
	for anim in ["ultimate_mystic", "ultimate_armor", "ultimate_arcane"]:
		player.action_anim = str(anim)
		player.action_duration = 1.10
		player.action_time = 1.10 * 0.5
		sig_ultimate[_pose_signature(player._compute_pose())] = true
	check(sig_ultimate.size() == 3, "the three ultimates have unique mid-cast poses")
	player.action_anim = ""
	player.action_time = 0.0

	# --- New enemy roster: stats, AI patterns and phase changes ------------
	await _fresh_game()
	player.position = Vector2(300, 560)
	var gunner = game.spawn_enemy("gunner", 700, 560, false)
	gunner.attack_timer = 0.0
	await wait_physics(2)
	check(gunner.health == 95 and gunner.max_health == 95 and gunner.state == "windup", "Gunner enters a ranged wind-up")
	await wait_physics(31)
	check(_enemy_projectile_count() >= 1, "Gunner fires its first burst round")
	await wait_physics(22)
	check(_enemy_projectile_count() >= 3, "Gunner fires a three-round burst")

	await _fresh_game()
	player.position = Vector2(300, 560)
	var reaver = game.spawn_enemy("reaver", 700, 330, false)
	reaver.attack_timer = 0.0
	await wait_physics(2)
	check(reaver.health == 125 and reaver.state == "windup" and reaver.telegraph_kind == "spread", "Reaver enters a spread-shot wind-up while airborne")
	await wait_physics(30)
	var reaver_angles := {}
	for projectile in game.projectiles:
		if str(projectile["team"]) == "enemy":
			reaver_angles[snappedf((projectile["velocity"] as Vector2).angle(), 0.05)] = true
	check(reaver_angles.size() == 3, "Reaver fires a three-way spread of aimed shots")
	check(reaver.position.y < 480.0, "Reaver remains an airborne target")

	await _fresh_game()
	player.position = Vector2(300, 560)
	var sentinel = game.spawn_enemy("sentinel", 600, 560, false)
	sentinel.attack_timer = 0.0
	await wait_physics(2)
	check(sentinel.health == 300 and sentinel.state == "windup" and sentinel.telegraph_kind == "charge", "Sentinel telegraphs a lance charge")
	await wait_physics(33)
	check(sentinel.state == "charging", "Sentinel enters its charging state")
	var charge_start_x: float = sentinel.position.x
	await wait_physics(12)
	check(sentinel.position.x < charge_start_x - 40.0 and sentinel.state == "charging", "Sentinel charges toward the player")
	await wait_physics(25)
	check(sentinel.state == "recover", "Sentinel is vulnerable after charging")

	await _fresh_game()
	player.position = Vector2(300, 560)
	var sentinel2 = game.spawn_enemy("sentinel", 400, 560, false)
	sentinel2.set_process(false)
	sentinel2.facing = -1.0
	sentinel2.take_damage(40, 0.0, 1.0)
	check(sentinel2.health == 286, "Sentinel takes only 35% damage from the front (14 of 40)")
	sentinel2.state = "approach"
	sentinel2.take_damage(40, 0.0, -1.0)
	check(sentinel2.health == 236, "Sentinel takes 125% damage from behind (50 of 40)")

	await _fresh_game()
	player.position = Vector2(180, 560)
	var boss = game.spawn_enemy("colossus", 520, 560, true)
	boss.set_process(false)
	await process_frame
	check(boss.boss_mode and boss.health == 540, "spawns the Ruin Colossus boss with 540 health")
	boss.health = 240
	boss.set_process(true)
	await wait_physics(2)
	check(boss.phase2, "Ruin Colossus enters phase 2 below 45% health")
	check(boss.speed > 80.0, "phase 2 Colossus moves faster")
	check(_enemy_projectile_count() >= 3, "phase 2 entrance fires a shockwave fan")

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
	var triggers := [650.0, 1350.0, 2210.0, 3080.0, 3790.0]
	var expected_counts := [3, 4, 4, 3, 1]
	var titles := ["STREET PATROL", "AIR SUPPORT", "HEAVY RESISTANCE", "IRON SENTINEL", "THE RUIN COLOSSUS"]
	var expected_kinds := [["trooper", "trooper", "gunner"], ["drone", "reaver", "trooper", "trooper"], ["bulwark", "gunner", "elite", "elite"], ["sentinel", "reaver", "drone"], ["colossus"]]
	for i in range(triggers.size()):
		player.position = Vector2(triggers[i], 560)
		player.velocity = Vector2.ZERO
		await wait_physics(4)
		check(game.enemies.size() == expected_counts[i] and game.wave_title == titles[i], "wave %d spawns: %s" % [i + 1, titles[i]])
		var kinds: Array = []
		for enemy in game.enemies:
			kinds.append(enemy.kind)
		check(kinds == expected_kinds[i], "wave %d roster matches %s" % [i + 1, str(expected_kinds[i])])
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

	await _run_stage2_tests()

	print("\nRESULT: %d passed, %d failed" % [passed, failures.size()])
	if not failures.is_empty():
		for f in failures:
			print("  FAILED: ", f)
	quit(0 if failures.is_empty() else 1)

func _summoned_count(summon_kind: String) -> int:
	var total := 0
	for enemy in game.enemies:
		if is_instance_valid(enemy) and enemy.kind == summon_kind and enemy.summoned:
			total += 1
	return total

func _wait_until_pickups_empty(max_frames: int = 80) -> void:
	for _i in range(max_frames):
		if game.pickups.is_empty():
			return
		await wait_physics(1)

func _run_stage2_tests() -> void:
	var player = game.player

	# --- Round 2 selection, foundry theme and hazards ----------------------
	game.start_game(1)
	await process_frame
	await physics_frame
	var config: Dictionary = game.current_level()
	var background = game.get_node("Background")
	check(game.current_level_index == 1 and str(config["id"]) == "level_02" and str(config["title"]) == "THE IRON FOUNDRY", "start_game(1) selects Round 2: The Iron Foundry")
	check(game.objective == "Push into the Iron Foundry" and not game.has_next_level(), "Round 2 begins with its foundry objective and is the current final round")
	check(int(background.theme_index) == 1 and game.hazards.size() == 4, "Round 2 loads the foundry background and four steam vents")

	var data_file := FileAccess.open("res://data/level_02.json", FileAccess.READ)
	var level_data = JSON.parse_string(data_file.get_as_text()) if data_file != null else null
	if data_file != null:
		data_file.close()
	check(level_data is Dictionary and level_data["waves"].size() == 5 and level_data["waves"][4]["title"] == "The Crimson Sovereign" and level_data["phase_supplements"].has("crimson_sovereign"), "data/level_02.json documents the five Round 2 waves, bosses and supplements")

	var vent: Dictionary = game.hazards[0]
	vent["state"] = "idle"
	vent["timer"] = -0.01
	await wait_physics(2)
	check(str(vent["state"]) == "warn", "idle steam vent advances to its warning telegraph")
	vent["timer"] = -0.01
	await wait_physics(2)
	check(str(vent["state"]) == "erupt", "warning steam vent advances to eruption")
	player.position = Vector2(float(vent["x"]), 560)
	player.velocity = Vector2.ZERO
	player.health = 100
	player.energy = 100.0
	player.shield_active = false
	player.invulnerability = 0.0
	vent["hit"] = false
	vent["state"] = "erupt"
	vent["timer"] = 0.4
	await wait_physics(2)
	check(player.health == 88, "erupting steam vent damages a grounded hero for 12")
	await wait_physics(2)
	check(player.health == 88, "a single steam eruption damages the hero only once")
	vent["timer"] = -0.01
	await wait_physics(2)
	check(str(vent["state"]) == "idle", "steam vent returns to idle after erupting")

	# --- Foundry enemy variants -------------------------------------------
	game.start_game(1)
	await process_frame
	var slag = game.spawn_enemy("slag_trooper", 420, 560, false)
	var forge_gunner = game.spawn_enemy("forge_gunner", 470, 560, false)
	var magma_reaver = game.spawn_enemy("magma_reaver", 560, 330, false)
	var crimson_guard = game.spawn_enemy("crimson_guard", 650, 560, false)
	for variant in [slag, forge_gunner, magma_reaver, crimson_guard]:
		variant.set_process(false)
	check(slag.health == 68 and forge_gunner.health == 100 and magma_reaver.health == 140 and crimson_guard.health == 105, "foundry variants use their own health pools")
	check(magma_reaver.is_air_unit() and not slag.is_air_unit() and crimson_guard.is_crimson_unit(), "magma reaver is airborne and crimson guard is a crimson unit")
	check(slag._reward_value() == 13 and forge_gunner._reward_value() == 17 and magma_reaver._reward_value() == 24 and crimson_guard._reward_value() == 16, "foundry variants grant distinct shard rewards")
	for variant in [slag, forge_gunner, magma_reaver, crimson_guard]:
		variant.take_damage(9999, 0, 1)
	await wait_physics(2)

	# --- Forge Sentinel state machine -------------------------------------
	game.start_game(1)
	await process_frame
	player.position = Vector2(180, 560)
	var forge_boss = game.spawn_enemy("forge_sentinel", 1100, 560, true)
	forge_boss.set_process(false)
	check(forge_boss.health == 640 and forge_boss.boss_mode and forge_boss.boss_display_name() == "FORGE SENTINEL", "Forge Sentinel spawns as a 640-health boss")
	check(forge_boss.phase_thresholds().size() == 2 and is_equal_approx(float(forge_boss.phase_thresholds()[0]), 0.66) and is_equal_approx(float(forge_boss.phase_thresholds()[1]), 0.30), "Forge Sentinel changes phase at 66% and 30% health")

	forge_boss.facing = -1.0
	forge_boss.global_position.x = 1100.0
	forge_boss.attack_index = 0
	forge_boss.state = "approach"
	forge_boss.transition_lock = 0.0
	forge_boss._forge_start_attack()
	check(forge_boss.state == "windup" and forge_boss.telegraph_kind == "jet_charge", "Forge Sentinel opens with a telegraphed jet charge")
	forge_boss._forge_release()
	check(forge_boss.state == "charging" and forge_boss.charge_dir == -1.0, "Forge Sentinel jet charge launches toward the hero")
	var forge_charge_start: float = forge_boss.position.x
	forge_boss._process(0.05)
	check(forge_boss.position.x < forge_charge_start - 20.0, "Forge Sentinel jet charge covers ground quickly")

	game.projectiles.clear()
	forge_boss.global_position.x = 1100.0
	forge_boss.facing = -1.0
	forge_boss.attack_index = 1
	forge_boss.state = "approach"
	forge_boss._forge_start_attack()
	check(forge_boss.state == "windup" and forge_boss.telegraph_kind == "volley", "Forge Sentinel second attack telegraphed a missile volley")
	forge_boss._forge_release()
	check(_enemy_projectile_count() == 5, "Forge Sentinel phase 1 volley fires 5 missiles")

	game.projectiles.clear()
	forge_boss.phase = 3
	forge_boss.attack_index = 1
	forge_boss.state = "approach"
	forge_boss._forge_start_attack()
	forge_boss._forge_release()
	check(_enemy_projectile_count() == 7, "Forge Sentinel phase 3 volley widens to 7 missiles")

	game.projectiles.clear()
	forge_boss.phase = 1
	forge_boss.global_position.x = 1000.0
	forge_boss.facing = -1.0
	forge_boss.attack_index = 2
	forge_boss.state = "approach"
	player.position = Vector2(700, 560)
	player.health = 100
	player.energy = 100.0
	player.shield_active = false
	player.invulnerability = 0.0
	forge_boss._forge_start_attack()
	check(forge_boss.telegraph_kind == "laser" and forge_boss.beam_length >= 450.0, "Forge Sentinel third attack telegraphs a ground laser")
	forge_boss._forge_release()
	check(forge_boss.state == "laser" and forge_boss.laser_timer > 0.0, "Forge Sentinel ground laser enters its active window")
	await wait_physics(1)
	check(player.health == 100 - forge_boss.beam_damage and forge_boss.beam_damage == 22, "Forge Sentinel ground laser burns a grounded hero for 22")

	# --- Forge Sentinel phases, supplies and healing ----------------------
	game.start_game(1)
	await process_frame
	player.position = Vector2(500, 560)
	player.velocity = Vector2.ZERO
	player.health = 40
	player.energy = 20.0
	player.invulnerability = 0.0
	forge_boss = game.spawn_enemy("forge_sentinel", 1100, 560, true)
	forge_boss.set_process(false)
	forge_boss.health = 420
	forge_boss.set_process(true)
	await wait_physics(3)
	check(forge_boss.phase == 2 and is_equal_approx(forge_boss.speed, 86.0) and is_equal_approx(forge_boss.attack_cooldown, 1.5), "Forge Sentinel enters Overpressure at 66% with faster speed and cooldown")
	check(game.pickups.size() == 1 and game.phase_supplies_dropped == 1, "surviving Forge Sentinel phase 2 drops a supply cache")
	var forge_supply: Dictionary = game.pickups[0]
	check(int(forge_supply["hp"]) == 28 and is_equal_approx(float(forge_supply["energy"]), 40.0), "Forge Sentinel phase 2 cache holds +28 HP and +40 energy")
	check(game.hud.toast_text.begins_with("PHASE 2: OVERPRESSURE") and game.hud.toast_text.contains("SUPPLY DROP"), "Forge Sentinel phase 2 toast announces the supply drop")
	check(forge_boss.hud_title().begins_with("FORGE SENTINEL") and forge_boss.hud_title().contains("PHASE 2/3"), "Forge Sentinel HUD title reports phase 2 of 3")

	forge_boss.transition_lock = 0.0
	forge_boss.health = 190
	await wait_physics(3)
	check(forge_boss.phase == 3 and is_equal_approx(forge_boss.speed, 98.0) and is_equal_approx(forge_boss.attack_cooldown, 1.3), "Forge Sentinel enters Meltdown at 30% with its final speed and cooldown")
	check(game.pickups.size() == 2 and game.phase_supplies_dropped == 2, "surviving Forge Sentinel phase 3 drops a second supply cache")
	var forge_supply_2: Dictionary = game.pickups[1]
	check(int(forge_supply_2["hp"]) == 32 and is_equal_approx(float(forge_supply_2["energy"]), 45.0), "Forge Sentinel phase 3 cache holds +32 HP and +45 energy")
	check(game.hud.toast_text.begins_with("PHASE 3: MELTDOWN") and forge_boss.boss_bar_color() == Color("#ffdf6b"), "Forge Sentinel phase 3 toast and bar color update")
	check(forge_boss.hud_title().contains("PHASE 3/3") and forge_boss.hud_title().ends_with("MELTDOWN"), "Forge Sentinel HUD title reports final phase Meltdown")

	await _wait_until_pickups_empty(60)
	check(game.pickups.is_empty() and game.phase_supplies_collected == 2, "both Forge Sentinel supply caches are drawn in and collected")
	check(player.health == 100 and game.supply_hp_restored == 60, "Forge Sentinel supplies restore 60 HP across both phase caches")
	check(player.energy >= 99.0 and game.supply_energy_restored > 70.0, "Forge Sentinel supplies restore energy up to the cap")
	check(player.heal(30) == 0 and player.health == 100, "heal reports zero when already at full health")
	player.health = 90
	check(player.heal(25) == 10 and player.health == 100, "heal clamps at 100 HP and reports the amount restored")
	player.energy = 90.0
	check(absf(player.restore_energy(25.0) - 10.0) < 0.01 and absf(player.energy - 100.0) < 0.01, "restore_energy clamps at 100 energy and reports the amount restored")

	# --- Colossus phase 2 also drops a supply cache -----------------------
	game.start_game(0)
	await process_frame
	player.position = Vector2(500, 560)
	player.velocity = Vector2.ZERO
	player.health = 60
	player.energy = 30.0
	player.invulnerability = 0.0
	var round1_boss = game.spawn_enemy("colossus", 1000, 560, true)
	round1_boss.set_process(false)
	round1_boss.health = 240
	round1_boss.set_process(true)
	await wait_physics(3)
	check(round1_boss.phase2 and game.pickups.size() == 1 and game.phase_supplies_dropped == 1, "Ruin Colossus phase 2 drops a phase-survival supply cache")
	var colossus_supply: Dictionary = game.pickups[0]
	check(int(colossus_supply["hp"]) == 25 and is_equal_approx(float(colossus_supply["energy"]), 35.0), "Colossus phase 2 cache holds +25 HP and +35 energy")
	await _wait_until_pickups_empty(60)
	check(player.health == 85 and game.supply_hp_restored == 25 and player.energy >= 65.0, "collecting the Colossus cache restores HP and energy")

	# --- Crimson Sovereign attack kit -------------------------------------
	game.start_game(1)
	await process_frame
	player.position = Vector2(500, 560)
	player.velocity = Vector2.ZERO
	var crimson = game.spawn_enemy("crimson_sovereign", 1000, 560, true)
	crimson.set_process(false)
	check(crimson.health == 860 and crimson.boss_mode and crimson.boss_display_name() == "THE CRIMSON SOVEREIGN", "The Crimson Sovereign spawns as an 860-health final boss")
	check(crimson.phase_thresholds().size() == 2 and is_equal_approx(float(crimson.phase_thresholds()[0]), 0.70) and is_equal_approx(float(crimson.phase_thresholds()[1]), 0.36), "Crimson Sovereign changes phase at 70% and 36% health")
	check(crimson.is_crimson_unit() and crimson._reward_value() == 160 and crimson.boss_bar_color() == Color("#ff3654"), "Crimson Sovereign has crimson identity, reward and phase 1 bar color")

	game.projectiles.clear()
	crimson.facing = -1.0
	crimson.global_position.x = 1000.0
	crimson.phase = 1
	crimson.attack_index = 0
	crimson.state = "approach"
	crimson.transition_lock = 0.0
	crimson._crimson_start_attack()
	check(crimson.state == "windup" and crimson.telegraph_kind == "fan" and crimson.fan_count == 5, "Crimson Sovereign opens with a telegraphed 5-bolt fan")
	crimson._crimson_release()
	check(_enemy_projectile_count() == 5, "Crimson Sovereign phase 1 fan fires 5 bolts")

	game.projectiles.clear()
	crimson.phase = 2
	crimson.attack_index = 0
	crimson.state = "approach"
	crimson._crimson_start_attack()
	crimson._crimson_release()
	check(_enemy_projectile_count() == 7, "Crimson Sovereign phase 2 fan fires 7 bolts")

	game.projectiles.clear()
	crimson.phase = 1
	crimson.global_position.x = 1000.0
	crimson.facing = -1.0
	crimson.attack_index = 1
	crimson.state = "approach"
	player.position = Vector2(500, 560)
	player.health = 100
	player.energy = 100.0
	player.shield_active = false
	player.invulnerability = 0.0
	crimson._crimson_start_attack()
	check(crimson.telegraph_kind == "beam" and crimson.beam_length >= 500.0, "Crimson Sovereign second attack telegraphs a cog beam")
	crimson._crimson_release()
	check(crimson.state == "laser" and crimson.laser_timer > 0.0, "Crimson Sovereign cog beam enters its active window")
	await wait_physics(1)
	check(player.health == 72 and crimson.beam_damage == 28, "Crimson Sovereign cog beam burns a grounded hero for 28")

	crimson.global_position.x = 1000.0
	crimson.facing = -1.0
	crimson.attack_index = 2
	crimson.state = "approach"
	player.health = 100
	player.invulnerability = 1.0
	crimson._crimson_start_attack()
	check(crimson.telegraph_kind == "rush" and crimson.charge_speed >= 760.0, "Crimson Sovereign third attack telegraphs a jet rush")
	crimson._crimson_release()
	check(crimson.state == "charging" and crimson.charge_dir == -1.0, "Crimson Sovereign jet rush launches toward the hero")
	var crimson_rush_start: float = crimson.position.x
	crimson._process(0.05)
	check(crimson.position.x < crimson_rush_start - 30.0, "Crimson Sovereign jet rush closes distance rapidly")

	# --- Crimson Sovereign phases, guards and supplies --------------------
	game.start_game(1)
	await process_frame
	player.position = Vector2(500, 560)
	player.velocity = Vector2.ZERO
	player.health = 35
	player.energy = 15.0
	player.invulnerability = 0.0
	var sovereign = game.spawn_enemy("crimson_sovereign", 1000, 560, true)
	sovereign.set_process(false)
	sovereign.health = 600
	sovereign.set_process(true)
	await wait_physics(3)
	check(sovereign.phase == 2 and is_equal_approx(sovereign.speed, 110.0) and is_equal_approx(sovereign.attack_cooldown, 1.3), "Crimson Sovereign enters Sovereign's Command at 70% with faster speed and cooldown")
	check(game.pickups.size() == 1 and game.phase_supplies_dropped == 1, "surviving Crimson Sovereign phase 2 drops a supply cache")
	var sov_supply_1: Dictionary = game.pickups[0]
	check(int(sov_supply_1["hp"]) == 30 and is_equal_approx(float(sov_supply_1["energy"]), 45.0), "Crimson Sovereign phase 2 cache holds +30 HP and +45 energy")
	check(_summoned_count("crimson_guard") == 2, "Crimson Sovereign summons two crimson guards on entering phase 2")
	check(game.hud.toast_text.begins_with("PHASE 2: SOVEREIGN'S COMMAND") and game.hud.toast_text.contains("SUPPLY DROP"), "Crimson Sovereign phase 2 toast announces the supply drop")
	check(sovereign.hud_title().begins_with("THE CRIMSON SOVEREIGN") and sovereign.hud_title().contains("PHASE 2/3") and sovereign.boss_bar_color() == Color("#ff5b36"), "Crimson Sovereign HUD title and bar report phase 2")

	sovereign.transition_lock = 0.0
	sovereign.health = 300
	await wait_physics(3)
	check(sovereign.phase == 3 and is_equal_approx(sovereign.speed, 128.0) and is_equal_approx(sovereign.attack_cooldown, 1.05), "Crimson Sovereign enters Final Decree at 36% with final speed and cooldown")
	check(game.pickups.size() == 2 and game.phase_supplies_dropped == 2, "surviving Crimson Sovereign phase 3 drops a second supply cache")
	var sov_supply_2: Dictionary = game.pickups[1]
	check(int(sov_supply_2["hp"]) == 35 and is_equal_approx(float(sov_supply_2["energy"]), 55.0), "Crimson Sovereign phase 3 cache holds +35 HP and +55 energy")
	check(_summoned_count("crimson_guard") == 3, "Crimson Sovereign summons a third crimson guard on entering phase 3")
	check(game.hud.toast_text.begins_with("PHASE 3: FINAL DECREE") and sovereign.hud_title().contains("PHASE 3/3") and sovereign.boss_bar_color() == Color("#ffcf5c"), "Crimson Sovereign phase 3 toast, HUD title and bar update")

	var bystander = game.spawn_enemy("trooper", 1300, 560, false)
	bystander.set_process(false)
	game._on_enemy_projectile(Vector2(800, 500), -1.0, 10)
	check(_enemy_projectile_count() >= 1, "Crimson Sovereign encounter has enemy bolts in flight before defeat")
	sovereign.take_damage(99999, 0, 1)
	await wait_physics(2)
	check(game.boss_defeated and game.objective == "The Foundry is silent — reach the Rune Vault" and game.hud.toast_text == "THE CRIMSON SOVEREIGN FALLS", "defeating The Crimson Sovereign sets the Rune Vault objective")
	check(game.enemies.size() == 1 and game.enemies[0] == bystander and _summoned_count("crimson_guard") == 0, "boss defeat dismisses summoned crimson guards but keeps other enemies")
	check(_enemy_projectile_count() == 0, "boss defeat fizzles remaining enemy bolts")
	check(game.state == "playing", "Stage 2 stays active after the final boss until the Rune Vault is reached")

	await _wait_until_pickups_empty(80)
	check(game.pickups.is_empty() and game.phase_supplies_collected == 2, "both Crimson Sovereign supply caches are collected after the fight")
	check(player.health == 100 and game.supply_hp_restored == 65, "Crimson Sovereign supplies restore 65 HP across both phase caches")
	check(player.energy >= 99.0 and game.supply_energy_restored > 80.0, "Crimson Sovereign supplies restore energy up to the cap")

	# --- Round 2 wave progression, Rune Vault victory and progress --------
	game.start_game(1)
	await process_frame
	await physics_frame
	var stage2_triggers := [570.0, 1190.0, 1860.0, 2490.0, 3690.0]
	var stage2_counts := [3, 4, 4, 1, 1]
	var stage2_titles := ["SLAG PATROL", "MOLTEN SKIES", "FOUNDRY GUARD", "THE FORGE SENTINEL", "THE CRIMSON SOVEREIGN"]
	var stage2_kinds := [["trooper", "slag_trooper", "forge_gunner"], ["drone", "reaver", "magma_reaver", "slag_trooper"], ["bulwark", "forge_gunner", "elite", "slag_trooper"], ["forge_sentinel"], ["crimson_sovereign"]]
	for i in range(stage2_triggers.size()):
		player.position = Vector2(stage2_triggers[i], 560)
		player.velocity = Vector2.ZERO
		player.health = 100
		player.invulnerability = 1.0
		await wait_physics(4)
		check(game.enemies.size() == stage2_counts[i] and game.wave_title == stage2_titles[i], "Stage 2 wave %d spawns: %s" % [i + 1, stage2_titles[i]])
		var spawned_kinds: Array = []
		var boss_spawn_x := -1.0
		for enemy in game.enemies:
			spawned_kinds.append(enemy.kind)
			if enemy.boss_mode:
				boss_spawn_x = enemy.position.x
		check(spawned_kinds == stage2_kinds[i], "Stage 2 wave %d roster matches %s" % [i + 1, str(stage2_kinds[i])])
		if i == 3:
			check(int(game.current_level()["waves"][3]["spawn_x"]) == 3100 and boss_spawn_x > 3050.0 and boss_spawn_x <= 3100.0 and game.objective == "Break the Forge Sentinel", "Forge Sentinel wave spawns at its foundry arena and sets the boss objective")
		elif i == 4:
			check(boss_spawn_x == 4100.0 and game.objective == "Defeat the Crimson Sovereign", "Crimson Sovereign wave spawns at the Rune Vault approach and sets the final objective")
		for enemy in game.enemies.duplicate():
			enemy.take_damage(99999, 0, 1)
		await wait_physics(4)
		if i == 3:
			check(not game.boss_defeated and game.objective.begins_with("Forge Sentinel destroyed") and game.hud.toast_text == "FORGE SENTINEL DESTROYED", "defeating the Forge Sentinel advances the objective without ending Round 2")
	check(game.boss_defeated and game.objective == "The Foundry is silent — reach the Rune Vault" and game.state == "playing", "defeating both Round 2 bosses sets the Rune Vault objective while play continues")
	game.score = maxi(game.best_scores[1] + 275, 9000)
	var expected_r2_score: int = game.score
	var preserved_r1_best: int = game.best_scores[0]
	var preserved_r1_clear: bool = game.cleared[0]
	player.position.x = 5050.0
	await wait_physics(4)
	check(game.state == "victory" and game.cleared[1] and game.best_scores[1] == expected_r2_score, "reaching the Rune Vault wins Round 2 and records its best score")
	check(game.best_scores[0] == preserved_r1_best and game.cleared[0] == preserved_r1_clear, "winning Round 2 leaves Round 1 records untouched")
	var progress := ConfigFile.new()
	var progress_ok := progress.load("user://progress.cfg") == OK
	check(progress_ok and int(progress.get_value("progress", "level_2_best", -1)) == expected_r2_score and bool(progress.get_value("progress", "level_2_cleared", false)) and int(progress.get_value("progress", "best_score", -1)) == game.best_score, "Round 2 best score, clear flag and global best persist to progress.cfg")
	game.best_scores[0] = 0
	game.best_scores[1] = 0
	game.cleared[0] = false
	game.cleared[1] = false
	game.best_score = 0
	game._load_progress()
	check(game.best_scores[1] == expected_r2_score and game.cleared[1] and game.best_scores[0] == preserved_r1_best, "Round 2 progress reloads from disk")

	game.start_game(1)
	await process_frame
	player.take_damage(1000, player.position.x + 50.0)
	await process_frame
	check(game.state == "defeat" and game.objective == "The Foundry claims another", "lethal damage in Round 2 enters the Foundry defeat state")
