extends Node2D
## Multi-layer procedural city art for the first level.

const WORLD_WIDTH := 5200.0
const FLOOR_Y := 560.0

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var camera := get_viewport().get_camera_2d()
	var cx := 0.0
	if camera != null:
		cx = camera.global_position.x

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
