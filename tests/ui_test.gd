extends SceneTree
## Headless UI/input smoke test.
## Run: godot --headless --path . --script res://tests/ui_test.gd
## Exits 0 when all checks pass. User settings/progress files are backed up
## before the run and restored afterwards so the test leaves no trace.

const SETTINGS_FILE := "user://settings.cfg"
const PROGRESS_FILE := "user://progress.cfg"

var failures: Array[String] = []
var passed := 0
var game
var player
var hud
var screen := Vector2(1280, 720)
var backups: Dictionary = {}

func _initialize() -> void:
	_run.call_deferred()

func check(condition: bool, message: String) -> void:
	if condition:
		passed += 1
		print("PASS: ", message)
	else:
		failures.append(message)
		push_error("FAIL: " + message)

func wait_process(frames: int = 2) -> void:
	for _i in range(frames):
		await process_frame

func wait_physics(frames: int) -> void:
	for _i in range(frames):
		await physics_frame

func center_of(rect: Rect2) -> Vector2:
	return rect.position + rect.size * 0.5

func _backup_user_files() -> void:
	for path in [SETTINGS_FILE, PROGRESS_FILE]:
		if FileAccess.file_exists(path):
			backups[path] = FileAccess.get_file_as_bytes(path)

func _restore_user_files() -> void:
	for path in [SETTINGS_FILE, PROGRESS_FILE]:
		var absolute := ProjectSettings.globalize_path(path)
		if backups.has(path):
			var file := FileAccess.open(path, FileAccess.WRITE)
			if file != null:
				file.store_buffer(backups[path])
				file.close()
		elif FileAccess.file_exists(path):
			DirAccess.remove_absolute(absolute)

# ---------------------------------------------------------------------------
# Synthetic input
# ---------------------------------------------------------------------------

func mouse_click(pos: Vector2) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = pos
	press.global_position = pos
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	game.get_viewport().push_input(press, true)
	await wait_process(2)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = pos
	release.global_position = pos
	game.get_viewport().push_input(release, true)
	await wait_process(2)

func touch_down(pos: Vector2, index: int = 0) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = pos
	ev.pressed = true
	game.get_viewport().push_input(ev, true)
	await wait_process(2)

func touch_move(pos: Vector2, index: int = 0) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = index
	ev.position = pos
	game.get_viewport().push_input(ev, true)
	await wait_process(2)

func touch_up(pos: Vector2, index: int = 0) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = pos
	ev.pressed = false
	game.get_viewport().push_input(ev, true)
	await wait_process(2)

func send_key(keycode: Key) -> void:
	var down := InputEventKey.new()
	down.keycode = keycode
	down.physical_keycode = keycode
	down.pressed = true
	game.get_viewport().push_input(down, true)
	await wait_process(2)
	var up := InputEventKey.new()
	up.keycode = keycode
	up.physical_keycode = keycode
	up.pressed = false
	game.get_viewport().push_input(up, true)
	await wait_process(1)

func menu_button_center(key: String) -> Vector2:
	var buttons: Dictionary = hud._menu_buttons(screen)
	var rect: Rect2 = buttons.get(key, Rect2(-100.0, -100.0, 1.0, 1.0))
	return center_of(rect)

func pause_button_center(key: String) -> Vector2:
	var buttons: Dictionary = hud._pause_buttons(screen)
	var rect: Rect2 = buttons.get(key, Rect2(-100.0, -100.0, 1.0, 1.0))
	return center_of(rect)

func end_button_center(key: String) -> Vector2:
	var buttons: Dictionary = hud._end_buttons(screen)
	var rect: Rect2 = buttons.get(key, Rect2(-100.0, -100.0, 1.0, 1.0))
	return center_of(rect)

func action_button_center(key: String) -> Vector2:
	var centers: Dictionary = hud._button_centers(screen)
	return centers.get(key, Vector2(-100.0, -100.0))

func _run() -> void:
	_backup_user_files()
	var packed: PackedScene = load("res://scenes/main.tscn")
	game = packed.instantiate()
	root.add_child(game)
	await wait_process(3)
	player = game.player
	hud = game.hud
	screen = hud.get_viewport_rect().size
	check(screen.x == 1280.0 and screen.y >= 720.0, "headless viewport keeps 1280 logical width and at least 720 height")

	# --- Mouse menu navigation -------------------------------------------
	await mouse_click(menu_button_center("howto"))
	check(hud.menu_page == "howto", "clicking HOW TO PLAY opens the how-to page")
	await mouse_click(menu_button_center("back"))
	check(hud.menu_page == "main", "clicking BACK returns to the main menu page")
	await mouse_click(menu_button_center("settings"))
	check(hud.menu_page == "settings", "clicking SETTINGS opens the settings page")

	# --- Audio sliders and persistence -----------------------------------
	var tracks: Dictionary = hud._slider_tracks(screen)
	var music_track: Rect2 = tracks["Music"]
	var original_music: float = game.audio.get_bus_percent("Music")
	var original_sfx: float = game.audio.get_bus_percent("SFX")
	await mouse_click(Vector2(music_track.position.x + music_track.size.x * 0.25, music_track.position.y + music_track.size.y * 0.5))
	check(absf(game.audio.get_bus_percent("Music") - 0.25) < 0.02, "clicking the MUSIC track at 25% sets its level to 25%")
	var music_bus := AudioServer.get_bus_index("Music")
	check(music_bus >= 0, "Music audio bus exists")
	check(not AudioServer.is_bus_mute(music_bus), "music bus is unmuted at 25%")
	check(absf(AudioServer.get_bus_volume_db(music_bus) - (-8.0 + linear_to_db(0.25))) < 0.05, "music bus dB follows the stored percentage")
	var mute_y := music_track.position.y + music_track.size.y * 0.5
	var mute_press := InputEventMouseButton.new()
	mute_press.button_index = MOUSE_BUTTON_LEFT
	mute_press.pressed = true
	mute_press.position = Vector2(music_track.position.x + music_track.size.x * 0.25, mute_y)
	mute_press.global_position = mute_press.position
	mute_press.button_mask = MOUSE_BUTTON_MASK_LEFT
	game.get_viewport().push_input(mute_press, true)
	await wait_process(2)
	var mute_drag := InputEventMouseMotion.new()
	mute_drag.position = Vector2(music_track.position.x - 30.0, mute_y)
	mute_drag.global_position = mute_drag.position
	mute_drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	game.get_viewport().push_input(mute_drag, true)
	await wait_process(2)
	var mute_release := InputEventMouseButton.new()
	mute_release.button_index = MOUSE_BUTTON_LEFT
	mute_release.pressed = false
	mute_release.position = mute_drag.position
	mute_release.global_position = mute_drag.position
	game.get_viewport().push_input(mute_release, true)
	await wait_process(2)
	check(game.audio.get_bus_percent("Music") == 0.0 and AudioServer.is_bus_mute(music_bus), "dragging the MUSIC track to zero mutes the bus")
	# Drag test: press inside SFX track, drag to 60%, release.
	var sfx_track: Rect2 = tracks["SFX"]
	var sfx_y := sfx_track.position.y + sfx_track.size.y * 0.5
	var drag_press := InputEventMouseButton.new()
	drag_press.button_index = MOUSE_BUTTON_LEFT
	drag_press.pressed = true
	drag_press.position = Vector2(sfx_track.position.x + 10.0, sfx_y)
	drag_press.global_position = drag_press.position
	drag_press.button_mask = MOUSE_BUTTON_MASK_LEFT
	game.get_viewport().push_input(drag_press, true)
	await wait_process(2)
	var drag_move := InputEventMouseMotion.new()
	drag_move.position = Vector2(sfx_track.position.x + sfx_track.size.x * 0.6, sfx_y)
	drag_move.global_position = drag_move.position
	drag_move.button_mask = MOUSE_BUTTON_MASK_LEFT
	game.get_viewport().push_input(drag_move, true)
	await wait_process(2)
	var drag_release := InputEventMouseButton.new()
	drag_release.button_index = MOUSE_BUTTON_LEFT
	drag_release.pressed = false
	drag_release.position = drag_move.position
	drag_release.global_position = drag_move.position
	game.get_viewport().push_input(drag_release, true)
	await wait_process(2)
	check(absf(game.audio.get_bus_percent("SFX") - 0.6) < 0.03, "dragging the SFX slider updates level live")
	# Debounced save reaches disk (timer wait is in real time, not frames).
	await create_timer(0.6).timeout
	var saved := ConfigFile.new()
	var load_result := saved.load(SETTINGS_FILE)
	check(load_result == OK and absf(float(saved.get_value("audio", "SFX", -1.0)) - 0.6) < 0.03, "settings are saved to user://settings.cfg")

	# --- Screen shake toggle ---------------------------------------------
	var shake_start: bool = bool(game.audio.get_setting("screen_shake_enabled", true))
	await mouse_click(menu_button_center("shake"))
	check(bool(game.audio.get_setting("screen_shake_enabled", true)) == (not shake_start), "screen shake toggle flips the option")
	await mouse_click(menu_button_center("shake"))
	check(bool(game.audio.get_setting("screen_shake_enabled", true)) == shake_start, "screen shake toggle flips back")
	await mouse_click(menu_button_center("back"))
	check(hud.menu_page == "main", "settings BACK returns to main page")

	# --- Round 2 button on the title menu --------------------------------
	check(hud._menu_buttons(screen).has("stage2"), "main menu exposes a Round 2 button")
	await mouse_click(menu_button_center("stage2"))
	check(game.state == "playing" and game.current_level_index == 1 and game.objective == "Push into the Iron Foundry" and game.hazards.size() == 4, "clicking ROUND 2 starts The Iron Foundry with its vents and objective")
	var stage2_background = game.get_node("Background")
	check(int(stage2_background.theme_index) == 1, "Round 2 switches the background to the foundry theme")
	game.return_to_menu()
	await wait_process(2)
	check(game.state == "menu" and game.current_level_index == 0 and game.hud.menu_page == "main" and game.enemies.is_empty(), "returning to the title from Round 2 resets to Round 1 and clears entities")

	# Start a run from the settings page via mouse.
	await mouse_click(menu_button_center("start"))
	check(game.state == "playing" and player.is_active, "clicking START GAME starts a run")
	check(hud.menu_page == "main", "starting a run resets the menu page")

	var camera: Camera2D = player.get_node("Camera2D") as Camera2D
	if not bool(game.audio.get_setting("screen_shake_enabled", true)):
		game.audio.toggle_setting("screen_shake_enabled", true)
	game.shake_strength = 18.0
	await wait_process(1)
	check(camera.offset.length() > 0.1, "screen shake moves the camera when enabled")
	game.audio.toggle_setting("screen_shake_enabled", true)
	game.shake_strength = 18.0
	await wait_process(1)
	check(camera.offset == Vector2.ZERO, "screen shake is suppressed when disabled")
	game.audio.toggle_setting("screen_shake_enabled", true)

	# --- Pause button, pause menu buttons, touch input ------------------
	game.hud.show_mobile_controls = true
	await touch_down(hud._pause_circle(screen), 0)
	check(game.state == "paused" and not player.is_active, "tapping the pause icon pauses the game")
	await touch_up(hud._pause_circle(screen), 0)
	await touch_down(pause_button_center("resume"), 0)
	await touch_up(pause_button_center("resume"), 0)
	check(game.state == "playing" and player.is_active, "touching RESUME returns to play")
	await wait_physics(12)
	game.elapsed = 42.0
	await touch_down(hud._pause_circle(screen), 0)
	await touch_up(hud._pause_circle(screen), 0)
	await touch_down(pause_button_center("retry"), 0)
	await touch_up(pause_button_center("retry"), 0)
	check(game.state == "playing" and game.elapsed < 1.0, "touching RESTART LEVEL restarts the run")
	var leftover = game.spawn_enemy("trooper", 700, 560, false)
	var leftover_x: float = leftover.position.x
	game.elapsed = 10.0
	await touch_down(hud._pause_circle(screen), 0)
	await touch_up(hud._pause_circle(screen), 0)
	await touch_down(pause_button_center("menu"), 0)
	await touch_up(pause_button_center("menu"), 0)
	check(game.state == "menu" and game.enemies.is_empty() and not player.is_active, "MAIN MENU from pause clears enemies and returns to title")
	check(hud.menu_page == "main", "returning to title resets the menu page")

	# Keyboard controls on title: Enter on a subpage goes back, not starts.
	await mouse_click(menu_button_center("howto"))
	check(hud.menu_page == "howto" and game.state == "menu", "HOW TO PLAY is open before the Back test")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(hud.menu_page == "main" and game.state == "menu" and game.is_inside_tree(), "Back request on a title subpage returns to the main page without quitting")
	await mouse_click(menu_button_center("howto"))
	await send_key(KEY_ENTER)
	check(game.state == "menu" and hud.menu_page == "main", "Enter on a subpage returns to the main page instead of starting")
	check(not hud.menu_back(), "menu_back reports that the main page is already the root page")
	await send_key(KEY_ENTER)
	check(game.state == "playing", "Enter on the main page starts the game")

	# Android back notification: playing -> paused -> playing.
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(game.state == "paused", "Back request while playing pauses")
	game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(game.state == "playing", "Back request while paused resumes")
	await send_key(KEY_ESCAPE)
	check(game.state == "paused", "Esc pauses while playing")
	await send_key(KEY_ESCAPE)
	check(game.state == "playing", "Esc resumes while paused")
	await send_key(KEY_P)
	check(game.state == "paused", "P pauses while playing")
	game.elapsed = 33.0
	await send_key(KEY_R)
	check(game.state == "playing" and game.elapsed < 1.0, "R restarts while paused")
	await send_key(KEY_ESCAPE)
	await send_key(KEY_M)
	check(game.state == "menu" and game.enemies.is_empty(), "M from pause returns to title")
	await send_key(KEY_ENTER)

	# --- Touch joystick and action buttons -------------------------------
	await wait_process(2)
	player.position = Vector2(180, 560)
	player.facing = 1.0
	player.set_touch_axis(0.0)
	var joy := Vector2(122.0, screen.y - 115.0)
	var joy_right := joy + Vector2(38.0, 0.0)
	var joy_left := joy + Vector2(-38.0, 0.0)
	await touch_down(joy_right, 1)
	check(absf(player.touch_axis - 38.0 / 72.0) < 0.02, "joystick touch sets a rightward axis")
	await wait_physics(35)
	check(player.position.x > 205.0, "joystick movement walks the hero right")
	await touch_move(joy_left, 1)
	check(player.touch_axis < -0.2, "dragging the joystick left reverses the axis")
	await touch_up(joy_left, 1)
	check(player.touch_axis == 0.0, "releasing the joystick stops movement")
	await wait_physics(6)
	check(player.position.x < 260.0, "hero does not keep walking after joystick release")

	# Light button in Armor mode.
	player.position = Vector2(300, 560)
	player.facing = 1.0
	player.mode_index = 1
	var target = game.spawn_enemy("trooper", 360, 560, false)
	target.set_process(false)
	await touch_down(action_button_center("light"), 2)
	check(target.health == 37, "touch HIT button lands an armor light hit")
	await touch_up(action_button_center("light"), 2)
	await wait_physics(20)

	# Heavy button in Armor mode.
	player.position = Vector2(300, 560)
	player.facing = 1.0
	player.mode_index = 1
	var heavy_target = game.spawn_enemy("trooper", 360, 560, false)
	heavy_target.set_process(false)
	await touch_down(action_button_center("heavy"), 3)
	check(heavy_target.health == 7, "touch HEAVY button lands a 48 damage armor punch")
	await touch_up(action_button_center("heavy"), 3)
	await wait_physics(46)

	# Special button in Mystic mode.
	player.position = Vector2(300, 560)
	player.facing = 1.0
	player.mode_index = 0
	player.energy = 100.0
	var special_target = game.spawn_enemy("trooper", 360, 560, false)
	special_target.set_process(false)
	await touch_down(action_button_center("special"), 4)
	check(special_target.health == 10 and player.energy <= 75.5, "touch SPEC button spends 25 energy and blasts for 45")
	check(player.action_anim == "special_mystic" and player.last_move_name == "ARCANE NOVA", "touch SPEC in Mystic mode plays the Arcane Nova animation")
	await touch_up(action_button_center("special"), 4)
	await wait_physics(30)

	# Special button in Armor mode: 65 damage, 30 energy, own animation.
	player.position = Vector2(300, 560)
	player.facing = 1.0
	player.mode_index = 1
	player.energy = 100.0
	player.attack_cooldown = 0.0
	var armor_special_target = game.spawn_enemy("colossus", 390, 560, false)
	armor_special_target.set_process(false)
	await touch_down(action_button_center("special"), 14)
	check(player.action_anim == "special_armor" and player.last_move_name == "SEISMIC HAMMERFIST", "touch SPEC in Armor mode plays the Seismic Hammerfist animation")
	check(armor_special_target.health == 540 - 65 and player.energy <= 70.5, "Armor special spends 30 energy and deals 65 damage")
	await touch_up(action_button_center("special"), 14)
	await wait_physics(45)

	# Special button in Arcane mode: 50 damage, 20 energy, own animation.
	player.position = Vector2(300, 560)
	player.facing = 1.0
	player.mode_index = 2
	player.energy = 100.0
	player.attack_cooldown = 0.0
	var arcane_special_target = game.spawn_enemy("colossus", 390, 560, false)
	arcane_special_target.set_process(false)
	await touch_down(action_button_center("special"), 15)
	check(player.action_anim == "special_arcane" and player.last_move_name == "RIFT KICK", "touch SPEC in Arcane mode plays the Rift Kick animation")
	check(arcane_special_target.health == 540 - 50 and player.energy <= 80.5, "Arcane special spends 20 energy and deals 50 damage")
	await touch_up(action_button_center("special"), 15)
	await wait_physics(45)

	# Switch button.
	player.mode_index = 0
	player.mode_cooldown = 0.0
	await touch_down(action_button_center("switch"), 5)
	check(player.mode_index == 1 and player.mode_cooldown > 0.0, "touch MODE button cycles to the next mode")
	await touch_up(action_button_center("switch"), 5)

	# Dash button.
	player.position = Vector2(180, 560)
	player.facing = 1.0
	player.dash_cooldown = 0.0
	await touch_down(action_button_center("dash"), 6)
	await wait_physics(10)
	check(player.position.x > 230.0 and player.dash_cooldown > 0.0, "touch DASH button dashes and starts cooldown")
	await touch_up(action_button_center("dash"), 6)

	# Jump button.
	await wait_physics(30)
	player.velocity = Vector2.ZERO
	await touch_down(action_button_center("jump"), 7)
	await wait_physics(8)
	check(player.position.y < 552.0 and player.velocity.y < 0.0, "touch JUMP button lifts the hero")
	check(not player.is_flying, "a single short JUMP tap stays a normal jump")
	check(hud.action_button_label("jump") == "JUMP", "touch JUMP button reads JUMP on the ground")
	await touch_up(action_button_center("jump"), 7)
	await wait_physics(40)

	# Double-tap JUMP starts flight; holding JUMP ascends; releasing hovers.
	player.position = Vector2(260, 560)
	player.velocity = Vector2.ZERO
	player.energy = 100.0
	await touch_down(action_button_center("jump"), 10)
	await touch_up(action_button_center("jump"), 10)
	await wait_physics(6)
	check(not player.is_flying and not player.is_on_floor(), "tapping JUMP once leaves the ground without flying")
	await touch_down(action_button_center("jump"), 11)
	check(player.is_flying, "tapping JUMP again in mid-air starts flight")
	check(player.fly_thrust, "holding the touch JUMP button engages the ascent thrust")
	check(hud.action_button_label("jump") == "RISE", "touch JUMP button relabels to RISE while flying")
	await wait_physics(75)
	check(player.is_flying and player.position.y <= 302.0, "holding touch JUMP ascends to the flight ceiling")
	check(player.action_anim == "" and player.animation_state == "flying", "touch flight switches the hero to the flying animation")
	check(player.energy < 95.0, "touch flight drains energy")
	await touch_up(action_button_center("jump"), 11)
	await wait_physics(8)
	check(player.is_flying and player.position.y < 360.0, "releasing touch JUMP leaves the hero hovering in flight")
	check(not player.fly_thrust, "releasing touch JUMP clears the ascent hold")
	check(hud.action_button_label("jump") == "RISE", "RISE label persists while hovering")
	await touch_down(action_button_center("jump"), 12)
	check(player.is_flying, "pressing JUMP while flying keeps flight active (it only ascends)")
	await touch_up(action_button_center("jump"), 12)
	await touch_down(action_button_center("heavy"), 13)
	check(player.diving and not player.is_flying, "touch HEAVY while flying starts a dive kick")
	check(player.action_anim == "dive_kick", "touch dive kick plays its animation state")
	check(hud.action_button_label("jump") == "DIVE", "touch JUMP button reads DIVE during the dive kick")
	await touch_up(action_button_center("heavy"), 13)
	await wait_physics(65)
	check(player.is_on_floor() and not player.is_flying and not player.diving, "touch dive kick returns the hero to the ground")
	check(player.action_anim == "" and hud.action_button_label("jump") == "JUMP", "touch JUMP button returns to JUMP after landing")
	await wait_physics(15)

	# Shield hold: blocks damage while held and drops on release.
	player.position = Vector2(300, 560)
	player.health = 100
	player.energy = 100.0
	player.mode_index = 1
	player.invulnerability = 0.0
	await touch_down(action_button_center("shield"), 8)
	check(player.shield_active, "holding touch GUARD raises the shield")
	player.take_damage(20, 400.0)
	check(player.health == 96, "held touch guard reduces damage to 4")
	# Touch GUARD also deflects an enemy fire bolt back as a weaker shot.
	var ui_reflections_before: int = game.shield_reflections
	game._on_enemy_projectile(player.position + Vector2(-120.0, -55.0), 1.0, 20)
	for _r in range(30):
		await wait_physics(1)
		if game.shield_reflections > ui_reflections_before:
			break
	check(game.shield_reflections == ui_reflections_before + 1, "held touch guard reflects an enemy fire bolt")
	check(player.health == 96, "reflected fire bolt does not hurt the guarding hero")
	var ui_bolt: Dictionary = {}
	for ui_proj in game.projectiles:
		if bool(ui_proj.get("reflected", false)):
			ui_bolt = ui_proj
	check(not ui_bolt.is_empty() and str(ui_bolt["kind"]) == "reflected_bolt" and int(ui_bolt["damage"]) == 12, "touch-guarded fire bolt returns as a 12 damage reflected bolt")
	await wait_physics(40)
	await touch_up(action_button_center("shield"), 8)
	check(not player.shield_active, "releasing touch GUARD drops the shield")

	# Ultimate button.
	player.position = Vector2(300, 560)
	player.health = 100
	player.energy = 100.0
	player.ultimate = 100.0
	player.invulnerability = 0.0
	var boss_target = game.spawn_enemy("bulwark", 400, 560, false)
	boss_target.set_process(false)
	await touch_down(action_button_center("ultimate"), 9)
	check((not is_instance_valid(boss_target) or boss_target.health <= 0) and player.ultimate < 20.0, "touch ULT button fires the ultimate and consumes the meter")
	check(player.action_anim == "ultimate_armor" and player.last_move_name == "TITAN BREAKER", "touch ULT in Armor mode plays the Titan Breaker animation")
	check(player.invulnerability >= 0.7, "touch ultimate grants wind-up invulnerability")
	await touch_up(action_button_center("ultimate"), 9)

	# --- End screens and persistent progress -----------------------------
	game.start_game()
	await wait_process(2)
	var old_best: int = game.best_score
	var old_wins: int = game.victories
	game.score = maxi(old_best + 250, 5000)
	game.shards = 128
	game.defeated_count = 9
	game.complete_level()
	check(game.state == "victory", "complete_level enters victory")
	check(game.best_score == game.score and game.victories == old_wins + 1, "victory updates best score and win count")
	var progress := ConfigFile.new()
	check(progress.load(PROGRESS_FILE) == OK and int(progress.get_value("progress", "best_score", 0)) == game.score, "victory saves best score to user://progress.cfg")
	game.best_score = 0
	game.victories = 0
	game._load_progress()
	check(game.best_score == game.score and game.victories == old_wins + 1, "progress reloads from disk")
	await mouse_click(end_button_center("retry"))
	check(game.state == "playing" and player.health == 100, "PLAY AGAIN on victory restarts the level")
	var frozen = game.spawn_enemy("trooper", 760, 560, false)
	await wait_physics(4)
	player.take_damage(1000, player.position.x + 50.0)
	check(game.state == "defeat", "lethal damage enters defeat state")
	var dead_x: float = frozen.position.x
	await wait_physics(20)
	check(frozen.position.x == dead_x, "enemies freeze on the defeat screen")
	await mouse_click(end_button_center("menu"))
	check(game.state == "menu" and game.enemies.is_empty() and game.hud.menu_page == "main", "MAIN MENU on defeat returns to title")

	# --- Round 1 victory NEXT button, Enter shortcut and per-round progress
	game.start_game(0)
	await wait_process(2)
	var r1_old_best: int = game.best_scores[0]
	game.score = maxi(r1_old_best + 300, 6200)
	game.shards = 150
	game.defeated_count = 11
	game.elapsed = 142.0
	game.phase_supplies_dropped = 1
	game.phase_supplies_collected = 1
	game.supply_hp_restored = 25
	game.supply_energy_restored = 35.0
	game.complete_level()
	await wait_process(2)
	check(game.state == "victory" and game.current_level_index == 0 and game.has_next_level(), "Round 1 victory keeps Round 2 available")
	var r1_buttons: Dictionary = hud._end_buttons(screen)
	check(r1_buttons.has("next") and r1_buttons.has("retry") and r1_buttons.has("menu"), "Round 1 victory end screen offers NEXT, replay and menu")
	await send_key(KEY_ENTER)
	check(game.state == "playing" and game.current_level_index == 1 and game.objective == "Push into the Iron Foundry", "Enter on Round 1 victory starts Round 2")
	var progress_after_r1 := ConfigFile.new()
	var progress_r1_ok := progress_after_r1.load(PROGRESS_FILE) == OK
	check(progress_r1_ok and int(progress_after_r1.get_value("progress", "level_1_best", -1)) == game.best_scores[0] and bool(progress_after_r1.get_value("progress", "level_1_cleared", false)), "Round 1 victory persists its best score and clear flag")

	# --- Round 2 victory, replay, no NEXT and both-round persistence ------
	var r2_old_best: int = game.best_scores[1]
	game.score = maxi(r2_old_best + 450, 8800)
	game.shards = 190
	game.defeated_count = 17
	game.elapsed = 218.0
	game.phase_supplies_dropped = 4
	game.phase_supplies_collected = 4
	game.supply_hp_restored = 125
	game.supply_energy_restored = 185.0
	game.complete_level()
	await wait_process(2)
	check(game.state == "victory" and game.current_level_index == 1 and not game.has_next_level(), "Round 2 complete_level enters its own victory state")
	var r2_buttons: Dictionary = hud._end_buttons(screen)
	check(not r2_buttons.has("next") and r2_buttons.has("retry") and r2_buttons.has("menu"), "Round 2 victory end screen offers replay and menu but no next round")
	var progress_after_r2 := ConfigFile.new()
	var progress_r2_ok := progress_after_r2.load(PROGRESS_FILE) == OK
	check(progress_r2_ok and int(progress_after_r2.get_value("progress", "level_2_best", -1)) == game.best_scores[1] and bool(progress_after_r2.get_value("progress", "level_2_cleared", false)) and int(progress_after_r2.get_value("progress", "level_1_best", -1)) == game.best_scores[0] and bool(progress_after_r2.get_value("progress", "level_1_cleared", false)), "Round 2 victory persists both rounds' best scores and clear flags")
	game.best_scores[0] = 0
	game.best_scores[1] = 0
	game.cleared[0] = false
	game.cleared[1] = false
	game.best_score = 0
	game.victories = 0
	game._load_progress()
	check(game.cleared[0] and game.cleared[1] and game.best_scores[1] == int(progress_after_r2.get_value("progress", "level_2_best", -1)) and str(game.progress_summary()).contains("ROUND 2") and str(game.progress_summary()).contains("CLEAR"), "both rounds' records reload from disk and the summary shows Round 2 cleared")
	await mouse_click(end_button_center("retry"))
	check(game.state == "playing" and game.current_level_index == 1 and player.health == 100 and game.hazards.size() == 4 and game.boss_defeated == false, "PLAY AGAIN on Round 2 victory restarts the Iron Foundry")

	# --- Mouse NEXT flow, Round 2 defeat/menu and Round 2 pause restart ---
	game.start_game(0)
	await wait_process(2)
	game.complete_level()
	await wait_process(2)
	await mouse_click(end_button_center("next"))
	check(game.state == "playing" and game.current_level_index == 1 and game.objective == "Push into the Iron Foundry", "clicking NEXT on Round 1 victory starts Round 2")
	player.position = Vector2(180, 560)
	player.invulnerability = 0.0
	player.take_damage(1000, player.position.x + 50.0)
	await wait_process(2)
	check(game.state == "defeat" and game.objective == "The Foundry claims another", "defeat in Round 2 uses the Foundry defeat objective")
	await mouse_click(end_button_center("menu"))
	check(game.state == "menu" and game.current_level_index == 0 and game.hud.menu_page == "main", "MAIN MENU from a Round 2 defeat returns to the title and resets to Round 1")
	await mouse_click(menu_button_center("stage2"))
	await wait_process(2)
	game.elapsed = 19.0
	await touch_down(hud._pause_circle(screen), 0)
	await touch_up(hud._pause_circle(screen), 0)
	await touch_down(pause_button_center("retry"), 0)
	await touch_up(pause_button_center("retry"), 0)
	check(game.state == "playing" and game.current_level_index == 1 and game.elapsed < 1.0 and game.hazards.size() == 4, "RESTART ROUND on a paused Round 2 run restarts the Iron Foundry, not Round 1")

	# --- Long Round 2 voice-line subtitles widen the plate instead of clipping ---
	var long_line := "The Iron Foundry. Valdoria's shields were born here. Now I silence its furnaces."
	var long_natural: float = hud.font.get_string_size(long_line, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var wide_plate: float = hud.subtitle_width(1600.0, long_line)
	check(wide_plate > 560.0 and wide_plate >= long_natural + 28.0 and wide_plate <= 920.0, "long Round 2 subtitle widens its plate on a 1600-wide viewport so the full line fits")
	check(hud.subtitle_width(1280.0, long_line) >= long_natural + 28.0, "long Round 2 subtitle also fits at 1280x720")
	var short_plate: float = hud.subtitle_width(1600.0, "By arcane fire!")
	check(is_equal_approx(short_plate, 360.0), "short subtitle keeps the compact 360-px minimum plate")
	var narrow_plate: float = hud.subtitle_width(420.0, long_line)
	check(narrow_plate <= 420.0 - 48.0 + 0.01 and narrow_plate < long_natural, "subtitle plate clamps to narrow viewports and relies on font shrinking")
	game.hud.show_subtitle(long_line, 2.5)
	game.hud.show_toast("PHASE 2: SOVEREIGN'S COMMAND — SUPPLY DROP")
	await wait_process(3)
	check(game.hud.subtitle_text == long_line and game.hud.subtitle_timer > 2.0, "long subtitle is displayed through show_subtitle without truncation")
	game.return_to_menu()
	await wait_process(2)

	# Restore backups and clean up.
	game.audio._save_countdown = -1.0
	game.audio.set_bus_percent("Music", original_music)
	game.audio.set_bus_percent("SFX", original_sfx)
	game.audio._save_countdown = -1.0
	game.audio.toggle_setting("screen_shake_enabled", true)
	if not bool(game.audio.get_setting("screen_shake_enabled", true)):
		game.audio.toggle_setting("screen_shake_enabled", true)
	game.audio._save_countdown = -1.0
	_restore_user_files()

	print("\nRESULT: %d passed, %d failed" % [passed, failures.size()])
	if not failures.is_empty():
		for f in failures:
			print("  FAILED: ", f)
	quit(0 if failures.is_empty() else 1)
