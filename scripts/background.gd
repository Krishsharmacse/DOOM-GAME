extends Node2D
## Multi-layer procedural art: Valdoria city (theme 0) and the Iron Foundry (theme 1).

const WORLD_WIDTH := 5200.0
const FLOOR_Y := 560.0

var theme_index := 0

func set_theme(index: int) -> void:
	theme_index = index
	queue_redraw()

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var camera := get_viewport().get_camera_2d()
	var cx := 0.0
	if camera != null:
		cx = camera.global_position.x
	if theme_index == 1:
		_draw_foundry(cx)
	else:
		_draw_city(cx)

func _draw_city(cx: float) -> void:
	# Atmospheric sky and storm glow.
	draw_rect(Rect2(Vector2(-12000, -1000), Vector2(24000, 2400)), Color("#101b2a"))
	draw_circle(Vector2(cx + 730.0, 95.0), 300.0, Color(0.22, 0.20, 0.26, 0.22))
	draw_circle(Vector2(cx + 1050.0, 165.0), 230.0, Color(0.18, 0.30, 0.31, 0.12))

	# Distant skyline: intentionally slow parallax.
	for i in range(-5, 18):
		var x := cx * 0.22 + float(i) * 390.0 - 400.0
		var h := 170.0 + float((i * 47 + 109) % 155)
		var w := 190.0 + float((i * 19 + 17) % 90)
		var y := FLOOR_Y - h
		draw_rect(Rect2(Vector2(x, y), Vector2(w, h)), Color("#1a2937"))
		draw_rect(Rect2(Vector2(x + 12, y - 18), Vector2(w - 24, 18)), Color("#253444"))
		for row in range(3, 8):
			for col in range(2, 5):
				var wx := x + 20.0 + float(col) * 30.0
				var wy := y + float(row) * 23.0
				if (i + row + col) % 4 != 0:
					draw_rect(Rect2(Vector2(wx, wy), Vector2(8, 11)), Color(0.73, 0.39, 0.20, 0.42))

	# Midground towers: stronger parallax and damaged silhouettes.
	for i in range(-4, 16):
		var x := cx * 0.48 + float(i) * 360.0 - 350.0
		var h := 220.0 + float((i * 71 + 83) % 190)
		var w := 135.0 + float((i * 13 + 7) % 80)
		var y := FLOOR_Y - h
		draw_rect(Rect2(Vector2(x, y), Vector2(w, h)), Color("#202b35"))
		draw_rect(Rect2(Vector2(x + 12, y + 18), Vector2(w - 24, 8)), Color("#36424b"))
		if i % 3 == 0:
			draw_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + 45, y - 46), Vector2(x + 90, y)]), PackedColorArray([Color("#293641")]))
		for row in range(3, 9):
			for col in range(1, 4):
				if (i + row * col) % 3 != 0:
					draw_rect(Rect2(Vector2(x + 18.0 + float(col) * 28.0, y + float(row) * 22.0), Vector2(9, 13)), Color(0.89, 0.43, 0.20, 0.54))

	# Broken elevated roadway and distant smoke columns.
	for i in range(8):
		var sx := cx * 0.34 + float(i) * 620.0 - 200.0
		var sway := sin(float(i) * 4.1) * 16.0
		draw_circle(Vector2(sx + sway, 270.0 - float(i % 3) * 34.0), 48.0 + float(i % 4) * 12.0, Color(0.26, 0.29, 0.31, 0.12))
		draw_circle(Vector2(sx - sway, 240.0 - float(i % 2) * 40.0), 30.0 + float(i % 3) * 9.0, Color(0.35, 0.31, 0.28, 0.10))

	# Foreground industrial wall / playable ground.
	draw_rect(Rect2(Vector2(-100, FLOOR_Y), Vector2(WORLD_WIDTH + 200.0, 260)), Color("#25282b"))
	draw_rect(Rect2(Vector2(-100, FLOOR_Y), Vector2(WORLD_WIDTH + 200.0, 12)), Color("#6b5947"))
	draw_rect(Rect2(Vector2(-100, FLOOR_Y + 12.0), Vector2(WORLD_WIDTH + 200.0, 5)), Color("#11191f"))
	for i in range(55):
		var x := float(i) * 103.0 + float((i * 17) % 34)
		var y := FLOOR_Y + 42.0 + float((i * 29) % 120)
		draw_line(Vector2(x, y), Vector2(x + 20.0 + float(i % 5) * 6.0, y - 5.0), Color(0.52, 0.43, 0.33, 0.18), 2.0)
		if i % 4 == 0:
			draw_rect(Rect2(Vector2(x + 30.0, FLOOR_Y - 8.0), Vector2(18, 8)), Color("#3c3935"))

	# Fire vents, sparks and street wreckage.
	for i in range(9):
		var fx := 430.0 + float(i) * 565.0
		var flicker := 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.009 + float(i))
		draw_circle(Vector2(fx, FLOOR_Y - 7.0), 30.0 * flicker, Color(0.98, 0.31, 0.08, 0.16))
		draw_colored_polygon(PackedVector2Array([Vector2(fx - 16, FLOOR_Y), Vector2(fx - 7, FLOOR_Y - 31 * flicker), Vector2(fx + 2, FLOOR_Y - 11), Vector2(fx + 15, FLOOR_Y - 25 * flicker), Vector2(fx + 20, FLOOR_Y)]), Color(1.0, 0.48, 0.10, 0.82))
		if i % 2 == 0:
			draw_rect(Rect2(Vector2(fx + 52, FLOOR_Y - 9), Vector2(85, 9)), Color("#3b4142"))
			draw_rect(Rect2(Vector2(fx + 64, FLOOR_Y - 21), Vector2(35, 12)), Color("#343c40"))

	# Small stars and drifting embers.
	for i in range(65):
		var sx := cx * 0.08 + float((i * 191) % 5200)
		var sy := 35.0 + float((i * 67) % 300)
		draw_circle(Vector2(sx, sy), 1.2 + float(i % 3) * 0.4, Color(0.81, 0.87, 0.91, 0.42))
	for i in range(24):
		var ex := cx * 0.7 + float((i * 233) % 1800) - 500.0
		var ey := 330.0 + sin(Time.get_ticks_msec() * 0.001 + float(i) * 2.0) * 38.0 + float((i * 31) % 120)
		draw_circle(Vector2(ex, ey), 2.0, Color(1.0, 0.46, 0.16, 0.55))

func _draw_foundry(cx: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	# Hot interior haze.
	draw_rect(Rect2(Vector2(-12000, -1000), Vector2(24000, 2400)), Color("#130d0d"))
	draw_rect(Rect2(Vector2(-12000, 320), Vector2(24000, 260)), Color("#1d1211"))
	draw_circle(Vector2(cx + 320.0, 520.0), 620.0, Color(0.92, 0.34, 0.08, 0.10))
	draw_circle(Vector2(cx - 520.0, 560.0), 520.0, Color(0.86, 0.24, 0.06, 0.07))

	# Far wall: blast furnace mouths and smoke stacks (slow parallax).
	for i in range(-4, 13):
		var bx := cx * 0.20 + float(i) * 470.0 - 360.0
		var mouth_h := 150.0 + float((i * 37 + 11) % 70)
		draw_rect(Rect2(Vector2(bx, 130.0), Vector2(300.0, 450.0)), Color("#1b1414"))
		draw_rect(Rect2(Vector2(bx + 18.0, 106.0), Vector2(264.0, 24.0)), Color("#241b19"))
		draw_colored_polygon(PackedVector2Array([Vector2(bx + 72.0, 560.0), Vector2(bx + 86.0, 560.0 - mouth_h), Vector2(bx + 208.0, 560.0 - mouth_h), Vector2(bx + 224.0, 560.0)]), Color("#120c0c"))
		var glow := 0.72 + 0.28 * sin(t * 2.1 + float(i) * 1.7)
		draw_colored_polygon(PackedVector2Array([Vector2(bx + 96.0, 560.0), Vector2(bx + 112.0, 560.0 - mouth_h * 0.72), Vector2(bx + 188.0, 560.0 - mouth_h * 0.72), Vector2(bx + 202.0, 560.0)]), Color(1.0, 0.41, 0.10, 0.68 * glow))
		draw_circle(Vector2(bx + 150.0, 520.0), 86.0, Color(1.0, 0.40, 0.08, 0.12 * glow))
		# Chimney stack with smoldering top.
		if i % 2 == 0:
			var sy := 60.0 + float((i * 23) % 40)
			draw_rect(Rect2(Vector2(bx + 34.0, sy), Vector2(34.0, 480.0 - sy)), Color("#181111"))
			draw_rect(Rect2(Vector2(bx + 28.0, sy - 8.0), Vector2(46.0, 12.0)), Color("#2a1e1a"))
			draw_circle(Vector2(bx + 51.0, sy - 16.0), 22.0 + 6.0 * sin(t * 1.4 + float(i)), Color(0.92, 0.42, 0.18, 0.14))
	for i in range(-3, 11):
		var px := cx * 0.20 + float(i) * 610.0 + 140.0
		var puff := fmod(t * 0.06 + float(i) * 0.19, 1.0)
		draw_circle(Vector2(px + sin(puff * 6.0) * 26.0, 150.0 - puff * 150.0), 28.0 + puff * 42.0, Color(0.38, 0.26, 0.22, 0.10 * (1.0 - puff)))

	# Mid layer: furnaces, gears, pipe bridges (stronger parallax).
	for i in range(-3, 11):
		var fx := cx * 0.42 + float(i) * 540.0 - 240.0
		var base_y := 560.0
		# Iron furnace body.
		draw_colored_polygon(PackedVector2Array([
			Vector2(fx, base_y), Vector2(fx + 28.0, 342.0), Vector2(fx + 146.0, 306.0),
			Vector2(fx + 266.0, 342.0), Vector2(fx + 298.0, base_y)
		]), Color("#221b1b"))
		draw_rect(Rect2(Vector2(fx + 16.0, 330.0), Vector2(266.0, 14.0)), Color("#332623"))
		# Molten crucible window.
		var heat := 0.7 + 0.3 * sin(t * 3.0 + float(i) * 1.3)
		draw_rect(Rect2(Vector2(fx + 86.0, 402.0), Vector2(126.0, 82.0)), Color("#140d0d"))
		draw_rect(Rect2(Vector2(fx + 94.0, 416.0), Vector2(110.0, 60.0)), Color(1.0, 0.42, 0.10, 0.55 + 0.25 * heat))
		for bar in range(3):
			draw_rect(Rect2(Vector2(fx + 92.0 + float(bar) * 36.0, 408.0), Vector2(7.0, 74.0)), Color("#201716"))
		draw_circle(Vector2(fx + 149.0, 446.0), 96.0, Color(1.0, 0.38, 0.08, 0.08 * heat))
		# Pipe elbows and valves.
		draw_line(Vector2(fx + 298.0, 386.0), Vector2(fx + 420.0, 386.0), Color("#2d2422"), 16.0, true)
		draw_line(Vector2(fx + 420.0, 386.0), Vector2(fx + 420.0, 560.0), Color("#2d2422"), 16.0, true)
		draw_circle(Vector2(fx + 364.0, 386.0), 15.0, Color("#3c2c28"))
		draw_circle(Vector2(fx + 364.0, 386.0), 7.0, Color("#140d0d"))
		# Large background gear turning slowly.
		var gear_x := fx + 372.0
		var gear_y := 168.0
		var gear_rot := t * 0.18 * (1.0 if i % 2 == 0 else -1.0)
		draw_circle(Vector2(gear_x, gear_y), 66.0, Color("#1e1818"))
		draw_circle(Vector2(gear_x, gear_y), 48.0, Color("#140e0e"))
		for tooth in range(12):
			var ga := gear_rot + float(tooth) * TAU / 12.0
			var gdir := Vector2.RIGHT.rotated(ga)
			draw_line(Vector2(gear_x, gear_y) + gdir * 58.0, Vector2(gear_x, gear_y) + gdir * 78.0, Color("#231c1b"), 13.0, true)
		draw_circle(Vector2(gear_x, gear_y), 14.0, Color("#2c2220"))

	# Overhead steel trusses and hanging chains (fast parallax).
	draw_rect(Rect2(Vector2(-200.0, 54.0), Vector2(WORLD_WIDTH + 400.0, 26.0)), Color("#251f1f"))
	draw_rect(Rect2(Vector2(-200.0, 54.0), Vector2(WORLD_WIDTH + 400.0, 5.0)), Color("#4a3730"))
	for i in range(-2, 12):
		var tx := cx * 0.72 + float(i) * 340.0 - 280.0
		draw_line(Vector2(tx, 80.0), Vector2(tx + 170.0, 156.0), Color("#261f1f"), 10.0, true)
		draw_line(Vector2(tx + 340.0, 80.0), Vector2(tx + 170.0, 156.0), Color("#261f1f"), 10.0, true)
		draw_line(Vector2(tx, 80.0), Vector2(tx, 250.0), Color("#201919"), 16.0, true)
		draw_rect(Rect2(Vector2(tx - 26.0, 144.0), Vector2(52.0, 12.0)), Color("#3f2e29"))
		draw_rect(Rect2(Vector2(tx - 34.0, 232.0), Vector2(68.0, 12.0)), Color("#3f2e29"))
		# Chain and hook.
		var sway := sin(t * 0.8 + float(i) * 1.9) * 7.0
		for link in range(5):
			var ly := 82.0 + float(link) * 15.0
			draw_arc(Vector2(tx, ly), 5.0, 0.0, TAU, 10, Color("#3a2c28"), 2.5)
		draw_line(Vector2(tx, 158.0), Vector2(tx + sway, 216.0 + float(i % 3) * 18.0), Color("#3a2c28"), 3.0, true)
		draw_arc(Vector2(tx + sway + 6.0, 226.0 + float(i % 3) * 18.0), 10.0, -PI * 0.3, PI * 0.95, 12, Color("#4a3530"), 4.0, true)
	# Orange signal lamps along the truss line.
	for i in range(0, 10):
		var lx := cx * 0.72 + 40.0 + float(i) * 340.0 - float(int(cx * 0.72 / 340.0)) * 340.0
		draw_circle(Vector2(lx, 96.0), 13.0, Color(1.0, 0.42, 0.12, 0.16))
		draw_circle(Vector2(lx, 96.0), 4.5, Color(1.0, 0.56, 0.22, 0.85))

	# Molten channels running along the back wall.
	draw_rect(Rect2(Vector2(-100.0, 508.0), Vector2(WORLD_WIDTH + 200.0, 12.0)), Color("#2a1d1a"))
	draw_rect(Rect2(Vector2(-100.0, 512.0), Vector2(WORLD_WIDTH + 200.0, 5.0)), Color(1.0, 0.42, 0.10, 0.62 + 0.12 * sin(t * 2.4)))

	# Playable steel floor.
	draw_rect(Rect2(Vector2(-100, FLOOR_Y), Vector2(WORLD_WIDTH + 200.0, 260)), Color("#17191d"))
	draw_rect(Rect2(Vector2(-100, FLOOR_Y), Vector2(WORLD_WIDTH + 200.0, 13)), Color("#3b3634"))
	draw_rect(Rect2(Vector2(-100, FLOOR_Y), Vector2(WORLD_WIDTH + 200.0, 3)), Color("#7a5641"))
	draw_rect(Rect2(Vector2(-100, FLOOR_Y + 13.0), Vector2(WORLD_WIDTH + 200.0, 5)), Color("#0c0f12"))
	for i in range(34):
		var px := float(i) * 160.0 + 40.0
		draw_line(Vector2(px, FLOOR_Y + 18.0), Vector2(px, FLOOR_Y + 160.0), Color(0.36, 0.31, 0.28, 0.24), 2.0)
		for rivet in range(3):
			draw_circle(Vector2(px + 18.0, FLOOR_Y + 28.0 + float(rivet) * 42.0), 2.4, Color(0.55, 0.44, 0.37, 0.35))
		if i % 3 == 0:
			draw_rect(Rect2(Vector2(px + 34.0, FLOOR_Y - 9.0), Vector2(66.0, 9.0)), Color("#2f2c2c"))
			for stripe in range(4):
				draw_line(Vector2(px + 38.0 + float(stripe) * 15.0, FLOOR_Y - 2.0), Vector2(px + 47.0 + float(stripe) * 15.0, FLOOR_Y - 8.0), Color(0.95, 0.66, 0.15, 0.8), 4.0, true)
	# Floor-level furnace glow and drifting sparks.
	for i in range(8):
		var gx := 340.0 + float(i) * 670.0
		var flick := 0.7 + 0.3 * sin(t * 2.7 + float(i) * 1.4)
		draw_circle(Vector2(gx, FLOOR_Y + 22.0), 54.0, Color(1.0, 0.38, 0.08, 0.16 * flick))
		draw_line(Vector2(gx - 34.0, FLOOR_Y + 26.0), Vector2(gx + 34.0, FLOOR_Y + 26.0), Color(1.0, 0.46, 0.12, 0.72), 4.0, true)
	for i in range(46):
		var ex := cx * 0.62 + float((i * 257) % 1700) - 500.0
		var rise := fmod(t * (0.05 + float(i % 5) * 0.012) + float(i) * 0.173, 1.0)
		var ex_drift := sin(t * 0.9 + float(i) * 2.3) * 22.0
		var ey := 548.0 - rise * 470.0
		var alpha := (1.0 - rise) * (0.35 + 0.35 * float(i % 3) * 0.5)
		draw_circle(Vector2(ex + ex_drift, ey), 1.6 + float(i % 3) * 0.8, Color(1.0, 0.52 + 0.12 * float(i % 2), 0.16, alpha))
