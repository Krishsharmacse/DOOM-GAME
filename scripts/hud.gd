extends Control
## Drawn HUD, menus, settings and multitouch input layer. No external UI assets required.

signal action_pressed(action_name: String)
signal action_released(action_name: String)
signal axis_changed(axis: float)
signal ui_command(command: String)

const AUDIO_ROWS := [
	{"bus": "Master", "label": "MASTER VOLUME"},
	{"bus": "Music", "label": "MUSIC"},
	{"bus": "SFX", "label": "SOUND EFFECTS"},
	{"bus": "Voice", "label": "VOICE & DIALOGUE"}
]

var game
var player
var font: Font
var toast_text := ""
var toast_timer := 0.0
var subtitle_text := ""
var subtitle_timer := 0.0
var finger_roles: Dictionary = {}
var joystick_finger := -1
var joystick_axis := 0.0
var show_mobile_controls := false
var pressed_actions: Dictionary = {}
var menu_page := "main"
var active_slider := ""
var active_slider_finger := -1

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	show_mobile_controls = OS.has_feature("mobile") or OS.has_feature("android") or OS.get_cmdline_user_args().has("--touch-ui")
	font = get_theme_default_font()
	set_process(true)

func _process(delta: float) -> void:
	toast_timer = maxf(0.0, toast_timer - delta)
	subtitle_timer = maxf(0.0, subtitle_timer - delta)
	queue_redraw()

func show_toast(message: String) -> void:
	toast_text = message
	toast_timer = 1.7
	queue_redraw()

func show_subtitle(message: String, duration: float) -> void:
	subtitle_text = message
	subtitle_timer = maxf(1.2, duration)
	queue_redraw()

func reset_overlays() -> void:
	toast_timer = 0.0
	subtitle_timer = 0.0
	pressed_actions.clear()
	finger_roles.clear()
	joystick_finger = -1
	joystick_axis = 0.0
	active_slider = ""
	active_slider_finger = -1
	menu_page = "main"
	queue_redraw()

func back_to_main_menu() -> void:
	menu_page = "main"
	reset_overlays()

## Called on Android Back while on the title screen. Returns true when the
## press was consumed (subpage -> main page); false when already on the root
## page, so the caller can decide to exit the app.
func menu_back() -> bool:
	if game == null or game.state != "menu" or menu_page == "main":
		return false
	active_slider = ""
	active_slider_finger = -1
	menu_page = "main"
	queue_redraw()
	return true

## Called by the game when Enter is pressed while on the title screen.
func menu_confirm() -> void:
	if game == null or game.state != "menu":
		return
	if menu_page == "main":
		ui_command.emit("start")
	elif menu_page != "main":
		menu_page = "main"
		queue_redraw()

# ---------------------------------------------------------------------------
# Layout helpers
# ---------------------------------------------------------------------------

func _menu_panel(screen: Vector2) -> Rect2:
	return Rect2(screen.x * 0.5 - 380.0, 60.0, 760.0, 600.0)

func _menu_buttons(screen: Vector2) -> Dictionary:
	var cx := screen.x * 0.5
	if menu_page == "main":
		return {
			"start": Rect2(cx - 235.0, 250.0, 470.0, 54.0),
			"stage2": Rect2(cx - 235.0, 312.0, 470.0, 54.0),
			"howto": Rect2(cx - 235.0, 378.0, 470.0, 42.0),
			"settings": Rect2(cx - 235.0, 428.0, 470.0, 42.0)
		}
	if menu_page == "howto":
		return {"back": Rect2(cx - 120.0, 582.0, 240.0, 42.0)}
	return {
		"back": Rect2(cx - 120.0, 582.0, 240.0, 42.0),
		"shake": Rect2(cx + 196.0, 452.0, 92.0, 36.0)
	}

func _slider_tracks(screen: Vector2) -> Dictionary:
	var cx := screen.x * 0.5
	var result := {}
	for i in range(AUDIO_ROWS.size()):
		var row: Dictionary = AUDIO_ROWS[i]
		result[str(row["bus"])] = Rect2(cx - 110.0, 206.0 + float(i) * 58.0, 310.0, 22.0)
	return result

func _pause_buttons(screen: Vector2) -> Dictionary:
	var cx := screen.x * 0.5
	return {
		"resume": Rect2(cx - 160.0, 252.0, 320.0, 56.0),
		"retry": Rect2(cx - 160.0, 322.0, 320.0, 56.0),
		"menu": Rect2(cx - 160.0, 392.0, 320.0, 56.0)
	}

func _end_buttons(screen: Vector2) -> Dictionary:
	var cx := screen.x * 0.5
	if game != null and game.state == "victory" and game.has_next_level():
		return {
			"next": Rect2(cx - 170.0, 370.0, 340.0, 54.0),
			"retry": Rect2(cx - 170.0, 434.0, 340.0, 42.0),
			"menu": Rect2(cx - 170.0, 484.0, 340.0, 40.0)
		}
	return {
		"retry": Rect2(cx - 170.0, 392.0, 340.0, 56.0),
		"menu": Rect2(cx - 170.0, 462.0, 340.0, 50.0)
	}

func _button_centers(screen: Vector2) -> Dictionary:
	return {
		"light": Vector2(screen.x - 95.0, screen.y - 105.0),
		"heavy": Vector2(screen.x - 195.0, screen.y - 60.0),
		"jump": Vector2(screen.x - 185.0, screen.y - 170.0),
		"dash": Vector2(screen.x - 95.0, screen.y - 225.0),
		"shield": Vector2(screen.x - 295.0, screen.y - 125.0),
		"special": Vector2(screen.x - 300.0, screen.y - 230.0),
		"switch": Vector2(screen.x - 390.0, screen.y - 260.0),
		"ultimate": Vector2(screen.x - 365.0, screen.y - 365.0)
	}

func _button_radius(key: String) -> float:
	if key == "ultimate":
		return 39.0
	if key == "light":
		return 40.0
	if key == "heavy" or key == "jump" or key == "shield" or key == "special" or key == "dash":
		return 36.0
	return 34.0

func _pause_circle(screen: Vector2) -> Vector2:
	return Vector2(screen.x - 42.0, 128.0)

# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------

func _draw() -> void:
	if game == null or player == null:
		return
	var screen := get_viewport_rect().size
	if font == null:
		font = get_theme_default_font()
	match game.state:
		"menu":
			_draw_menu(screen)
		"paused":
			_draw_pause(screen)
		"victory":
			_draw_end_screen(screen, true)
		"defeat":
			_draw_end_screen(screen, false)
		_:
			_draw_game_hud(screen)

func _draw_button(rect: Rect2, label: String, primary: bool = false, font_size: int = 20, warm: bool = false) -> void:
	var hot := rect.has_point(get_local_mouse_position())
	var fill := Color("#2b6a54") if primary else Color("#17333a")
	var border := Color("#9bf0c0") if primary else Color("#5f9c8b")
	if warm:
		fill = Color("#6a2f20") if primary else Color("#3b2019")
		border = Color("#ffbd76") if primary else Color("#c98858")
	if hot:
		fill = fill.lightened(0.10)
		border = Color("#dcfff0") if not warm else Color("#fff0cf")
	draw_rect(rect, fill)
	draw_rect(rect, border, false, 2.0)
	var use_size := font_size
	var natural := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, use_size).x
	if natural > rect.size.x - 28.0 and natural > 0.0:
		use_size = maxi(9, int(floor(float(font_size) * (rect.size.x - 28.0) / natural)))
	draw_string(font, Vector2(rect.position.x, rect.position.y + rect.size.y * 0.5 + float(use_size) * 0.36), label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, use_size, Color("#f2fbf5") if not warm else Color("#fff4e2"))

func _draw_centered(y: float, cx: float, text: String, width: float, size: int, color: Color) -> void:
	draw_string(font, Vector2(cx - width * 0.5, y), text, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)

## Width of the subtitle plate: widens for long voice lines (Round 2 has multi-clause cues)
## up to the screen margin, and lets _draw_centered_fit shrink the text if the plate is still too narrow.
func subtitle_width(screen_w: float, text: String) -> float:
	var natural := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	return clampf(natural + 64.0, 360.0, minf(screen_w - 48.0, 920.0))

## Centered text that shrinks its font size instead of clipping when it is wider than max_width.
func _draw_centered_fit(y: float, cx: float, text: String, max_width: float, size: int, color: Color) -> void:
	var use_size := size
	var natural := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, use_size).x
	if natural > max_width and natural > 0.0:
		use_size = maxi(8, int(floor(float(size) * max_width / natural)))
	draw_string(font, Vector2(cx - max_width * 0.5, y), text, HORIZONTAL_ALIGNMENT_CENTER, max_width, use_size, color)

## Left-aligned fitted text: shrinks instead of clipping on narrow logical widths.
func _draw_string_fit(pos: Vector2, text: String, max_width: float, size: int, color: Color) -> void:
	var use_size := size
	var natural := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, use_size).x
	if natural > max_width and natural > 0.0:
		use_size = maxi(8, int(floor(float(size) * max_width / natural)))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, max_width, use_size, color)

func _draw_panel(rect: Rect2, fill: Color = Color(0.035, 0.065, 0.075, 0.95), border: Color = Color("#4e7d68")) -> void:
	draw_rect(rect, fill)
	draw_rect(rect, border, false, 2.0)

func _draw_bar(pos: Vector2, size: Vector2, value: float, color: Color) -> void:
	draw_rect(Rect2(pos, size), Color("#17242a"))
	draw_rect(Rect2(pos, Vector2(size.x * clampf(value, 0.0, 1.0), size.y)), color)
	draw_rect(Rect2(pos, size), Color(0.83, 0.9, 0.88, 0.38), false, 1.0)

func _draw_game_hud(screen: Vector2) -> void:
	# Top-left player status plate.
	draw_rect(Rect2(Vector2(24, 22), Vector2(370, 116)), Color(0.035, 0.055, 0.07, 0.86))
	draw_rect(Rect2(Vector2(24, 22), Vector2(370, 116)), Color(0.37, 0.55, 0.49, 0.8), false, 2.0)
	draw_string(font, Vector2(42, 49), "IRON REGENT", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("#ecf2ed"))
	if player.is_flying:
		draw_string(font, Vector2(274, 48), "FLYING", HORIZONTAL_ALIGNMENT_LEFT, 108, 13, player._glow_color())
	elif player.diving:
		draw_string(font, Vector2(274, 48), "DIVE", HORIZONTAL_ALIGNMENT_LEFT, 108, 13, Color("#ffb36b"))
	draw_string(font, Vector2(42, 73), "HEALTH", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#c4d3cc"))
	_draw_bar(Vector2(110, 61), Vector2(250, 13), float(player.health) / 100.0, Color("#e05b48"))
	draw_string(font, Vector2(42, 98), "ENERGY", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#c4d3cc"))
	var energy_color := Color("#45d79b")
	if player.shield_active and player.energy > 0.0:
		energy_color = player._glow_color().lightened(0.15)
	_draw_bar(Vector2(110, 86), Vector2(250, 13), float(player.energy) / 100.0, energy_color)
	if player.shield_active and not player.is_flying and not player.diving:
		draw_string(font, Vector2(300, 49), "WARD", HORIZONTAL_ALIGNMENT_LEFT, 84, 12, player._glow_color() if player.energy > 0.0 else Color("#8b9691"))
	draw_string(font, Vector2(42, 126), "ULTIMATE", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#c4d3cc"))
	_draw_bar(Vector2(110, 114), Vector2(250, 11), float(player.ultimate) / 100.0, Color("#72bfff"))

	# Objective and mode plate.
	var obj_x := screen.x * 0.5 - 190.0
	draw_rect(Rect2(Vector2(obj_x, 22), Vector2(380, 62)), Color(0.035, 0.055, 0.07, 0.76))
	draw_rect(Rect2(Vector2(obj_x, 22), Vector2(380, 62)), Color(0.37, 0.55, 0.49, 0.48), false, 1.0)
	_draw_string_fit(Vector2(obj_x + 22.0, 48), str(game.objective), 336.0, 15, Color("#f0eadc"))
	var config: Dictionary = game.current_level()
	var subtitle_line := "R%d  ·  %s  |  MODE: %s  |  SHARDS: %d" % [int(config["round"]), str(config["title"]), player.current_mode(), game.shards]
	_draw_string_fit(Vector2(obj_x + 22.0, 69), subtitle_line, 336.0, 12, Color("#8be7b6"))

	# Combo and score on the right.
	draw_rect(Rect2(Vector2(screen.x - 206, 22), Vector2(182, 72)), Color(0.035, 0.055, 0.07, 0.76))
	draw_string(font, Vector2(screen.x - 188, 50), "COMBO  " + str(game.current_combo), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#f6c66d"))
	draw_string(font, Vector2(screen.x - 188, 76), "SCORE  " + str(game.score), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#d3dfdf"))

	# Dedicated boss bar for whichever boss is active (Colossus, Forge Sentinel, Crimson Sovereign).
	var boss_enemy = null
	for enemy in game.enemies:
		if is_instance_valid(enemy) and enemy.boss_mode:
			boss_enemy = enemy
			break
	if boss_enemy != null:
		var bar_x := screen.x * 0.5 - 245.0
		var bar_w := 490.0
		var bar_color: Color = boss_enemy.boss_bar_color()
		var boss_title: String = boss_enemy.hud_title()
		_draw_centered_fit(119.0, screen.x * 0.5, boss_title, 490.0, 15, bar_color.lightened(0.55))
		_draw_bar(Vector2(bar_x, 128), Vector2(bar_w, 12), float(boss_enemy.health) / float(boss_enemy.max_health), bar_color)
		for threshold in boss_enemy.phase_thresholds():
			var tx := bar_x + bar_w * float(threshold)
			draw_line(Vector2(tx, 125.0), Vector2(tx, 143.0), Color(0.04, 0.05, 0.06, 0.95), 2.5)
		draw_rect(Rect2(Vector2(bar_x, 128), Vector2(bar_w, 12)), Color(0.95, 0.90, 0.84, 0.35), false, 1.0)
		# Mark the reward for surviving a phase right under the bar.
		var boss_total_phases: int = boss_enemy.phase_thresholds().size() + 1
		if int(boss_enemy.phase) < boss_total_phases:
			_draw_centered_fit(154.0, screen.x * 0.5, "SURVIVE A PHASE  ·  SUPPLY CACHE: HP + ENERGY", 490.0, 10, Color(0.86, 0.94, 0.88, 0.72))

	if toast_timer > 0.0:
		var alpha := minf(1.0, toast_timer * 1.8)
		var toast_w := clampf(font.get_string_size(toast_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 72.0, 360.0, 680.0)
		draw_rect(Rect2(Vector2(screen.x * 0.5 - toast_w * 0.5, 164.0), Vector2(toast_w, 42.0)), Color(0.04, 0.08, 0.08, 0.84 * alpha))
		_draw_centered_fit(192.0, screen.x * 0.5, toast_text, toast_w - 28.0, 18, Color(0.79, 1.0, 0.87, alpha))
	elif not game.pickups.is_empty():
		# Persistent reminder while a phase-survival supply cache is on the floor.
		var soonest := 99.0
		for pickup in game.pickups:
			soonest = minf(soonest, float(pickup.get("ttl", 0.0)))
		var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.008)
		var hint_w := 456.0
		var hint_rect := Rect2(Vector2(screen.x * 0.5 - hint_w * 0.5, 166.0), Vector2(hint_w, 32.0))
		draw_rect(hint_rect, Color(0.04, 0.10, 0.10, 0.82))
		draw_rect(hint_rect, Color(0.48, 0.95, 0.74, 0.55 * pulse), false, 1.5)
		_draw_centered_fit(188.0, screen.x * 0.5, "SUPPLY CACHE DROP  ·  MOVE CLOSE TO COLLECT HP + ENERGY  ·  %ds" % int(ceil(maxf(0.0, soonest))), hint_w - 22.0, 13, Color(0.82, 1.0, 0.90, 0.95))

	# Pause affordance (drawn as two bars so it does not depend on glyph coverage).
	var pause_c := _pause_circle(screen)
	draw_circle(pause_c, 24.0, Color(0.04, 0.08, 0.09, 0.8))
	draw_arc(pause_c, 24.0, 0.0, TAU, 28, Color(0.64, 0.86, 0.78, 0.55), 2.0)
	draw_rect(Rect2(pause_c + Vector2(-7.0, -8.0), Vector2(5.0, 16.0)), Color("#eff4ef"))
	draw_rect(Rect2(pause_c + Vector2(2.0, -8.0), Vector2(5.0, 16.0)), Color("#eff4ef"))

	if player.move_callout_timer > 0.0 and str(player.last_move_name) != "" and game.state == "playing":
		var call_alpha := minf(1.0, player.move_callout_timer * 2.2)
		var call_x := screen.x * 0.5 - 160.0
		draw_rect(Rect2(Vector2(call_x, screen.y - 152.0), Vector2(320, 34)), Color(0.05, 0.07, 0.09, 0.72 * call_alpha))
		draw_rect(Rect2(Vector2(call_x, screen.y - 152.0), Vector2(320, 34)), Color(0.95, 0.78, 0.45, 0.55 * call_alpha), false, 1.5)
		_draw_centered(screen.y - 129.0, screen.x * 0.5, str(player.last_move_name), 310.0, 16, Color(1.0, 0.88, 0.62, call_alpha))

	if subtitle_timer > 0.0:
		var alpha := minf(1.0, subtitle_timer * 1.5)
		var sub_w := subtitle_width(screen.x, subtitle_text)
		draw_rect(Rect2(Vector2(screen.x * 0.5 - sub_w * 0.5, screen.y - 96.0), Vector2(sub_w, 44)), Color(0.015, 0.02, 0.025, 0.78 * alpha))
		_draw_centered_fit(screen.y - 67.0, screen.x * 0.5, subtitle_text, sub_w - 28.0, 18, Color(0.95, 0.96, 0.90, alpha))

	if show_mobile_controls:
		_draw_mobile_controls(screen)
	else:
		draw_string(font, Vector2(26, screen.y - 38), "A/D MOVE   SPACE JUMP (AGAIN IN AIR: FLY, HOLD: RISE)   F FLY ON/OFF   SHIFT RUN   L DASH   ESC PAUSE", HORIZONTAL_ALIGNMENT_LEFT, screen.x - 52.0, 11, Color(0.87, 0.91, 0.89, 0.75))
		draw_string(font, Vector2(26, screen.y - 20), "J LIGHT COMBO   K HEAVY / AIR DIVE   I SHIELD (REFLECTS FIRE)   U SPECIAL   O ULTIMATE   Q SWITCH MODE", HORIZONTAL_ALIGNMENT_LEFT, screen.x - 52.0, 11, Color(0.87, 0.91, 0.89, 0.75))

func action_button_label(key: String) -> String:
	var labels := {"jump": "JUMP", "light": "HIT", "heavy": "HEAVY", "dash": "DASH", "shield": "GUARD", "special": "SPEC", "switch": "MODE", "ultimate": "ULT"}
	if key == "jump":
		if player != null and player.is_flying:
			return "RISE"
		if player != null and player.diving:
			return "DIVE"
	return str(labels.get(key, ""))

func _draw_mobile_controls(screen: Vector2) -> void:
	var joy := Vector2(122.0, screen.y - 115.0)
	draw_circle(joy, 78.0, Color(0.05, 0.08, 0.10, 0.38))
	draw_arc(joy, 78.0, 0.0, TAU, 48, Color(0.79, 0.91, 0.86, 0.55), 3.0)
	draw_circle(joy + Vector2(joystick_axis * 35.0, 0.0), 31.0, Color(0.62, 0.83, 0.75, 0.42))
	draw_string(font, Vector2(joy.x - 40.0, joy.y + 58.0), "MOVE", HORIZONTAL_ALIGNMENT_CENTER, 80.0, 10, Color(0.82, 0.92, 0.87, 0.55))

	var centers := _button_centers(screen)
	for key in centers:
		var c: Vector2 = centers[key]
		var r := _button_radius(str(key))
		var pressed: bool = bool(pressed_actions.get(key, false))
		var fill := Color(0.10, 0.19, 0.20, 0.56)
		var label := action_button_label(str(key))
		if key == "jump" and player.is_flying:
			label = "RISE"
			fill = Color(0.16, 0.32, 0.28, 0.68)
			# Hold-to-ascend tip ring pulses while flying.
			draw_arc(c, r + 5.0, 0.0, TAU, 30, Color(0.52, 0.95, 0.72, 0.55 + 0.25 * sin(Time.get_ticks_msec() * 0.006)), 2.5)
		if key == "light":
			fill = Color(0.22, 0.33, 0.30, 0.66)
		elif key == "shield" and pressed:
			fill = Color(0.19, 0.42, 0.38, 0.82)
		if key == "ultimate" and player.ultimate >= 100.0:
			fill = Color(0.24, 0.39, 0.58, 0.85)
		if pressed:
			fill = fill.lightened(0.22)
			fill.a = minf(1.0, fill.a + 0.18)
		draw_circle(c, r, fill)
		draw_arc(c, r, 0.0, TAU, 32, Color(0.85, 0.97, 0.92, 0.9) if pressed else Color(0.80, 0.91, 0.87, 0.7), 3.0 if pressed else 2.0)
		var cooldown := 0.0
		if key == "dash":
			cooldown = player.dash_cooldown / 0.70
		elif key == "switch":
			cooldown = player.mode_cooldown / 1.5
		elif key == "ultimate":
			# Ultimate charge ring around the button.
			draw_arc(c, r + 5.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(player.ultimate / 100.0, 0.0, 1.0), 30, Color(0.48, 0.76, 1.0, 0.9), 4.0)
		if cooldown > 0.0:
			draw_arc(c, r - 4.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(cooldown, 0.0, 1.0), 26, Color(0.05, 0.08, 0.09, 0.72), 5.0)
		draw_string(font, c + Vector2(-50.0, 5.0), label, HORIZONTAL_ALIGNMENT_CENTER, 100.0, 11, Color("#eff6ef"))

func _draw_menu(screen: Vector2) -> void:
	var cx := screen.x * 0.5
	draw_rect(Rect2(Vector2.ZERO, screen), Color(0.015, 0.025, 0.04, 0.58))
	var panel := _menu_panel(screen)
	_draw_panel(panel)
	var buttons := _menu_buttons(screen)
	if menu_page == "main":
		_draw_centered(106.0, cx, "RISE OF THE IRON KING", 700.0, 42, Color("#e9f2eb"))
		_draw_centered(138.0, cx, "VALDORIA  ·  THE IRON FOUNDRY", 640.0, 17, Color("#8fe3b5"))
		draw_line(Vector2(cx - 320.0, 156.0), Vector2(cx + 320.0, 156.0), Color(0.45, 0.70, 0.59, 0.45), 1.0)
		_draw_centered_fit(186.0, cx, "Valdoria's shields were forged in the Iron Foundry — now its furnaces arm a crimson tyrant.", 680.0, 15, Color("#d4dfd9"))
		_draw_centered_fit(210.0, cx, "Two rounds. One iron oath. Break the Ruin Colossus and cast down the Crimson Sovereign.", 680.0, 15, Color("#d4dfd9"))
		_draw_button(buttons["start"], "ROUND 1  ·  THE FALL OF VALDORIA", true, 20)
		_draw_button(buttons["stage2"], "ROUND 2  ·  THE IRON FOUNDRY", true, 20, true)
		_draw_button(buttons["howto"], "HOW TO PLAY", false, 17)
		_draw_button(buttons["settings"], "SETTINGS", false, 17)
		_draw_centered_fit(500.0, cx, str(game.progress_summary()), 710.0, 13, Color("#f1c875"))
		_draw_centered_fit(530.0, cx, "A/D MOVE  ·  SPACE JUMP / AIR FLY  ·  F FLY  ·  J LIGHT  ·  K HEAVY  ·  L DASH  ·  I GUARD  ·  U SPECIAL  ·  Q MODE  ·  O ULTIMATE", 736.0, 10, Color("#a9bdb4"))
		_draw_centered_fit(552.0, cx, "Survive a boss phase and a SUPPLY CACHE drops: move close to restore HP and ENERGY.", 710.0, 11, Color("#9dd8c3"))
		_draw_centered_fit(578.0, cx, "Touch devices: left joystick + right action buttons  ·  Both rounds are playable offline", 710.0, 11, Color("#a9bdb4"))
		_draw_centered(614.0, cx, "ORIGINAL GAME  ·  NOT AFFILIATED WITH MARVEL  ·  OFFLINE FAN PROTOTYPE", 700.0, 10, Color("#6f8981"))
	elif menu_page == "howto":
		_draw_centered(112.0, cx, "HOW TO PLAY", 640.0, 32, Color("#e9f2eb"))
		draw_line(Vector2(cx - 300.0, 130.0), Vector2(cx + 300.0, 130.0), Color(0.45, 0.70, 0.59, 0.45), 1.0)
		_draw_centered_fit(158.0, cx, "MOVE  A/D or arrows · JUMP  Space · DASH  L · GUARD  hold I · MODE  Q · PAUSE  Esc", 720.0, 12, Color("#d4dfd9"))
		_draw_centered_fit(181.0, cx, "FLIGHT  press JUMP again in mid-air or F; hold Space / W to rise, S to sink. Land, F or empty energy ends flight.", 720.0, 12, Color("#8fe3b5"))
		_draw_centered_fit(204.0, cx, "ATTACKS  J light combo (tap repeatedly) · K heavy / launcher / dive kick · U special · O ultimate · Q switch mode", 720.0, 12, Color("#d4dfd9"))
		_draw_centered_fit(227.0, cx, "Touch  Joystick moves · tap JUMP twice to fly, hold JUMP to rise · HEAVY in air dives · hold GUARD to reflect fire · HIT, SPEC, ULT, DASH, MODE", 720.0, 11, Color("#9db8ae"))
		var modes := [
			{"name": "MYSTIC", "color": Color("#8be7b6"), "line1": "SPIRIT MONK: Spirit Jab · Spirit Kick · Soul Palm, Dragon Kick, Arcane Nova, Arc Beam, Celestial Cataclysm.", "line2": "Guard: absorbs 50%, reflects fire at 60%. Flight: spirit thrusters; ranged Spirit Pulse in air."},
			{"name": "ARMOR", "color": Color("#f4c06c"), "line1": "IRON BRUISER: 5-hit chain — Iron Jab · Gauntlet Cross · Roundhouse Kick · Axe Kick · Meteor Fist.", "line2": "Rising Titan Kick after 2 hits · Seismic Hammerfist · Titan Breaker · Guard absorbs 80%, reflects fire."},
			{"name": "ARCANE", "color": Color("#7fd6ff"), "line1": "RIFT SKIRMISHER: 4-hit chain — Rift Jab · Slip Kick · Phase Kick · Arcane Breaker · Dash + HIT: Phase Strike.", "line2": "Cyclone Kick after 2 hits · Rift Kick · Rift Tempest · Guard absorbs 50%, reflects fire · Rift thrusters."}
		]
		var y := 272.0
		for m in modes:
			draw_rect(Rect2(cx - 346.0, y - 26.0, 4.0, 56.0), m["color"])
			draw_string(font, Vector2(cx - 330.0, y - 5.0), str(m["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, m["color"])
			draw_string(font, Vector2(cx - 330.0, y + 15.0), str(m["line1"]), HORIZONTAL_ALIGNMENT_LEFT, 700.0, 12, Color("#d4dfd9"))
			draw_string(font, Vector2(cx - 330.0, y + 34.0), str(m["line2"]), HORIZONTAL_ALIGNMENT_LEFT, 700.0, 12, Color("#a9bdb4"))
			y += 84.0
		_draw_centered_fit(502.0, cx, "ULTIMATES (100 charge)  MYSTIC: CELESTIAL CATACLYSM  ·  ARMOR: TITAN BREAKER  ·  ARCANE: RIFT TEMPEST", 720.0, 12, Color("#f1c875"))
		_draw_centered_fit(522.0, cx, "GUARD blocks melee and reflects fire bolts at 60% damage (5 energy per block). Flight and specials drain ENERGY; it regenerates on the ground.", 720.0, 11, Color("#a9bdb4"))
		_draw_centered_fit(542.0, cx, "ROUND 2  The Iron Foundry adds steam-vent hazards, foundry troops, the Forge Sentinel and The Crimson Sovereign.", 720.0, 11, Color("#ffbf82"))
		_draw_centered_fit(561.0, cx, "Survive a boss phase for a SUPPLY CACHE: collect it to restore HP and ENERGY. Both rounds are on the title menu.", 720.0, 11, Color("#ffbf82"))
		_draw_button(buttons["back"], "BACK", false, 18)
	else:
		_draw_centered(118.0, cx, "SETTINGS", 640.0, 32, Color("#e9f2eb"))
		_draw_centered(158.0, cx, "AUDIO", 640.0, 15, Color("#8fe3b5"))
		draw_line(Vector2(cx - 310.0, 172.0), Vector2(cx + 310.0, 172.0), Color(0.45, 0.70, 0.59, 0.35), 1.0)
		var tracks := _slider_tracks(screen)
		for i in range(AUDIO_ROWS.size()):
			var row: Dictionary = AUDIO_ROWS[i]
			var bus := str(row["bus"])
			var track: Rect2 = tracks[bus]
			var value := 1.0
			if game.audio != null:
				value = float(game.audio.get_bus_percent(bus))
			draw_string(font, Vector2(cx - 310.0, track.position.y + 17.0), str(row["label"]), HORIZONTAL_ALIGNMENT_LEFT, 200.0, 14, Color("#d4dfd9"))
			var line_y := track.position.y + track.size.y * 0.5
			draw_line(Vector2(track.position.x, line_y), Vector2(track.position.x + track.size.x, line_y), Color("#24504a"), 6.0)
			draw_line(Vector2(track.position.x, line_y), Vector2(track.position.x + track.size.x * value, line_y), Color("#58cf9b"), 6.0)
			draw_circle(Vector2(track.position.x + track.size.x * value, line_y), 11.0, Color("#e9f6f0"))
			draw_arc(Vector2(track.position.x + track.size.x * value, line_y), 11.0, 0.0, TAU, 20, Color("#58cf9b"), 2.0)
			draw_string(font, Vector2(cx + 224.0, track.position.y + 17.0), "%d%%" % int(round(value * 100.0)), HORIZONTAL_ALIGNMENT_LEFT, 70.0, 14, Color("#8fe3b5"))
		draw_line(Vector2(cx - 310.0, 442.0), Vector2(cx + 310.0, 442.0), Color(0.45, 0.70, 0.59, 0.35), 1.0)
		draw_string(font, Vector2(cx - 310.0, 478.0), "SCREEN SHAKE", HORIZONTAL_ALIGNMENT_LEFT, 260.0, 14, Color("#d4dfd9"))
		var shake_on := true
		if game.audio != null:
			shake_on = bool(game.audio.get_setting("screen_shake_enabled", true))
		var toggle_rect: Rect2 = buttons["shake"]
		draw_rect(toggle_rect, Color("#285e4a") if shake_on else Color("#202c31"))
		draw_rect(toggle_rect, Color("#91e5b1") if shake_on else Color("#4b6268"), false, 2.0)
		draw_string(font, Vector2(toggle_rect.position.x, toggle_rect.position.y + 24.0), "ON" if shake_on else "OFF", HORIZONTAL_ALIGNMENT_CENTER, toggle_rect.size.x, 15, Color("#eff6ef"))
		_draw_centered_fit(536.0, cx, "Audio changes apply immediately and are saved on this device.", 680.0, 12, Color("#9db8ae"))
		_draw_button(buttons["back"], "BACK", false, 18)

func _draw_pause(screen: Vector2) -> void:
	var cx := screen.x * 0.5
	draw_rect(Rect2(Vector2.ZERO, screen), Color(0.01, 0.02, 0.03, 0.72))
	_draw_panel(Rect2(cx - 250.0, 140.0, 500.0, 430.0), Color("#17272d"), Color("#75a88c"))
	_draw_centered(198.0, cx, "PAUSED", 440.0, 32, Color("#f0f4ef"))
	var config: Dictionary = game.current_level()
	_draw_centered_fit(230.0, cx, "ROUND %d  ·  %s" % [int(config["round"]), str(config["title"])], 440.0, 13, Color("#ffbf82") if int(config["round"]) == 2 else Color("#8fe3b5"))
	var buttons := _pause_buttons(screen)
	_draw_button(buttons["resume"], "RESUME", true, 21)
	_draw_button(buttons["retry"], "RESTART ROUND", false, 19)
	_draw_button(buttons["menu"], "MAIN MENU", false, 19)
	_draw_centered_fit(496.0, cx, "ESC / Back resumes  ·  R restarts  ·  M returns to title", 460.0, 12, Color("#8fa9a0"))

func _draw_end_screen(screen: Vector2, won: bool) -> void:
	var cx := screen.x * 0.5
	draw_rect(Rect2(Vector2.ZERO, screen), Color(0.01, 0.02, 0.03, 0.78))
	_draw_panel(Rect2(cx - 310.0, 130.0, 620.0, 470.0), Color("#17272d"), Color("#75a88c"))
	var config: Dictionary = game.current_level()
	var round_two := int(config["round"]) == 2
	var accent := Color("#ffbf82") if round_two else Color("#8fe3b5")
	_draw_centered_fit(164.0, cx, "ROUND %d  ·  %s" % [int(config["round"]), str(config["title"])], 520.0, 13, accent)
	var heading := str(config["victory_heading"]) if won else str(config["defeat_heading"])
	var detail := str(config["victory_detail"]) if won else str(config["defeat_detail"])
	_draw_centered_fit(202.0, cx, heading, 552.0, 31, Color("#e8f2eb"))
	_draw_centered_fit(240.0, cx, detail, 552.0, 15, Color("#c4d5cc"))
	draw_line(Vector2(cx - 250.0, 262.0), Vector2(cx + 250.0, 262.0), Color(0.45, 0.70, 0.59, 0.4), 1.0)
	var minutes := int(game.elapsed) / 60
	var seconds := int(game.elapsed) % 60
	_draw_centered_fit(298.0, cx, "SCORE  %d      SHARDS  %d      BEST COMBO  %d" % [game.score, game.shards, game.highest_combo], 540.0, 17, Color("#f1c875"))
	_draw_centered_fit(326.0, cx, "TIME  %02d:%02d      ENEMIES FELLED  %d" % [minutes, seconds, game.defeated_count], 540.0, 14, Color("#a9bdb4"))
	if int(game.phase_supplies_dropped) > 0:
		_draw_centered_fit(350.0, cx, "PHASE SUPPLIES  %d/%d collected  ·  +%d HP  ·  +%d ENERGY" % [int(game.phase_supplies_collected), int(game.phase_supplies_dropped), int(game.supply_hp_restored), int(round(float(game.supply_energy_restored)))], 552.0, 12, Color("#8fe8cf"))
	var note := str(config.get("victory_note", ""))
	if won and note != "":
		_draw_centered_fit(374.0, cx, note, 552.0, 12, accent)
	var buttons := _end_buttons(screen)
	if buttons.has("next"):
		_draw_button(buttons["next"], "NEXT  ·  ROUND 2  —  THE IRON FOUNDRY", true, 19, true)
		_draw_button(buttons["retry"], "REPLAY ROUND 1", false, 16)
		_draw_button(buttons["menu"], "MAIN MENU", false, 15)
		_draw_centered(548.0, cx, "ENTER starts Round 2  ·  the Iron Foundry awaits", 500.0, 12, Color("#8fa9a0"))
	else:
		_draw_button(buttons["retry"], "PLAY AGAIN" if won else "RETRY ROUND", true, 21)
		_draw_button(buttons["menu"], "MAIN MENU", false, 18)
		_draw_centered(548.0, cx, "ENTER plays again", 500.0, 12, Color("#8fa9a0"))

# ---------------------------------------------------------------------------
# Input
# ---------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if game == null:
		return
	if event is InputEventScreenTouch:
		_handle_screen_touch(event)
	elif event is InputEventScreenDrag:
		if finger_roles.get(event.index, "") == "joystick":
			_update_joystick(event.position)
		elif active_slider != "" and event.index == active_slider_finger:
			_set_slider_from_x(active_slider, event.position.x)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_mouse_button(event)
	elif event is InputEventMouseMotion and active_slider != "":
		if (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_set_slider_from_x(active_slider, event.position.x)

func _handle_mouse_button(event: InputEventMouseButton) -> void:
	var screen := get_viewport_rect().size
	var pos := event.position
	if not event.pressed:
		if active_slider != "":
			active_slider = ""
			queue_redraw()
		return
	match game.state:
		"menu":
			_handle_menu_press(pos, -1)
		"paused":
			var pause_buttons := _pause_buttons(screen)
			for key in pause_buttons:
				var rect: Rect2 = pause_buttons[key]
				if rect.has_point(pos):
					ui_command.emit(str(key))
					return
		"defeat", "victory":
			var end_buttons := _end_buttons(screen)
			for key in end_buttons:
				var rect: Rect2 = end_buttons[key]
				if rect.has_point(pos):
					ui_command.emit(str(key))
					return
		"playing":
			if pos.distance_to(_pause_circle(screen)) <= 40.0:
				ui_command.emit("pause")

func _handle_screen_touch(event: InputEventScreenTouch) -> void:
	var screen := get_viewport_rect().size
	if event.pressed:
		match game.state:
			"menu":
				_handle_menu_press(event.position, event.index)
			"paused":
				var pause_buttons := _pause_buttons(screen)
				for key in pause_buttons:
					var rect: Rect2 = pause_buttons[key]
					if rect.has_point(event.position):
						ui_command.emit(str(key))
						return
			"defeat", "victory":
				var end_buttons := _end_buttons(screen)
				for key in end_buttons:
					var rect: Rect2 = end_buttons[key]
					if rect.has_point(event.position):
						ui_command.emit(str(key))
						return
			"playing":
				_handle_playing_press(event.position, event.index, screen)
	else:
		var role := str(finger_roles.get(event.index, ""))
		if active_slider != "" and event.index == active_slider_finger:
			active_slider = ""
			active_slider_finger = -1
		if role == "joystick":
			joystick_axis = 0.0
			joystick_finger = -1
			axis_changed.emit(0.0)
		elif role != "":
			action_released.emit(role)
			pressed_actions.erase(role)
		finger_roles.erase(event.index)

func _handle_playing_press(point: Vector2, index: int, screen: Vector2) -> void:
	if point.distance_to(_pause_circle(screen)) <= 40.0:
		ui_command.emit("pause")
		return
	if point.x < 245.0 and point.y > screen.y - 245.0 and joystick_finger == -1:
		finger_roles[index] = "joystick"
		joystick_finger = index
		_update_joystick(point)
		return
	var action := _action_at(point, screen)
	if action != "":
		finger_roles[index] = action
		pressed_actions[action] = true
		action_pressed.emit(action)

func _handle_menu_press(point: Vector2, _finger: int) -> void:
	var screen := get_viewport_rect().size
	var buttons := _menu_buttons(screen)
	if menu_page == "settings":
		var tracks := _slider_tracks(screen)
		for bus in tracks:
			var hit: Rect2 = tracks[bus]
			hit.position.y -= 12.0
			hit.size.y += 28.0
			hit.position.x -= 12.0
			hit.size.x += 24.0
			if hit.has_point(point):
				active_slider = str(bus)
				active_slider_finger = _finger
				_set_slider_from_x(active_slider, point.x)
				return
		var shake_rect: Rect2 = buttons["shake"]
		if shake_rect.has_point(point):
			if game.audio != null:
				game.audio.toggle_setting("screen_shake_enabled", true)
			queue_redraw()
			return
	if buttons.has("back"):
		var back_rect: Rect2 = buttons["back"]
		if back_rect.has_point(point):
			menu_page = "main"
			active_slider = ""
			queue_redraw()
			return
	if menu_page == "main":
		var start_rect: Rect2 = buttons["start"]
		var stage2_rect: Rect2 = buttons["stage2"]
		var howto_rect: Rect2 = buttons["howto"]
		var settings_rect: Rect2 = buttons["settings"]
		if start_rect.has_point(point):
			ui_command.emit("start")
		elif stage2_rect.has_point(point):
			ui_command.emit("stage2")
		elif howto_rect.has_point(point):
			menu_page = "howto"
			queue_redraw()
		elif settings_rect.has_point(point):
			menu_page = "settings"
			queue_redraw()

func _set_slider_from_x(bus: String, x: float) -> void:
	var tracks := _slider_tracks(get_viewport_rect().size)
	if not tracks.has(bus):
		return
	var track: Rect2 = tracks[bus]
	var value := clampf((x - track.position.x) / track.size.x, 0.0, 1.0)
	if game.audio != null:
		game.audio.set_bus_percent(bus, value)
	queue_redraw()

func _update_joystick(position_on_screen: Vector2) -> void:
	var center_x := 122.0
	var delta_x := position_on_screen.x - center_x
	joystick_axis = clampf(delta_x / 72.0, -1.0, 1.0)
	if absf(joystick_axis) < 0.14:
		joystick_axis = 0.0
	axis_changed.emit(joystick_axis)

func _action_at(point: Vector2, screen: Vector2) -> String:
	var centers := _button_centers(screen)
	for key in centers:
		if point.distance_to(centers[key]) <= _button_radius(str(key)) + 9.0:
			return str(key)
	return ""
