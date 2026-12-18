class_name SceneBackdrop25D
extends Node2D
## Renders rich animated 2.5D perspective environments for both the Analog Egyptian World
## and Inside-the-Monitor deep space arenas using pure Godot 2D vector drawing.

enum Mode {
	CAIRO_DUSK,
	CYBER_CAFE,
	CLOTHES_SHOP,
	FAMILY_SALON,
	DEEP_SPACE,
}

@export var mode: Mode = Mode.CAIRO_DUSK:
	set(value):
		mode = value
		queue_redraw()

@export var show_sweets_box: bool = false:
	set(value):
		show_sweets_box = value
		queue_redraw()

var _time: float = 0.0
var _redraw_accum: float = 0.0
var _stars: Array[Dictionary] = []
var _motes: Array[Dictionary] = []


func _ready() -> void:
	z_index = -50
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261207
	for i: int in range(85):
		_stars.append({
			"x": rng.randf_range(0.0, 1280.0),
			"y": rng.randf_range(0.0, 720.0),
			"speed": rng.randf_range(12.0, 68.0),
			"size": rng.randf_range(1.0, 2.8),
			"alpha": rng.randf_range(0.35, 0.95),
		})
	for i: int in range(28):
		_motes.append({
			"x": rng.randf_range(40.0, 1240.0),
			"y": rng.randf_range(60.0, 660.0),
			"vx": rng.randf_range(-10.0, 14.0),
			"vy": rng.randf_range(-14.0, -4.0),
			"size": rng.randf_range(1.6, 3.8),
			"phase": rng.randf_range(0.0, TAU),
		})


func _process(delta: float) -> void:
	_time += delta
	for star: Dictionary in _stars:
		var y: float = float(star["y"]) + float(star["speed"]) * delta
		if y > 725.0:
			y = -5.0
		star["y"] = y
	for mote: Dictionary in _motes:
		var mx: float = float(mote["x"]) + float(mote["vx"]) * delta
		var my: float = float(mote["y"]) + float(mote["vy"]) * delta
		if my < 40.0:
			my = 680.0
		if mx < 20.0:
			mx = 1260.0
		elif mx > 1260.0:
			mx = 20.0
		mote["x"] = mx
		mote["y"] = my
	_redraw_accum += delta
	if _redraw_accum >= (1.0 / 30.0):
		_redraw_accum = fmod(_redraw_accum, 1.0 / 30.0)
		queue_redraw()


func _draw() -> void:
	match mode:
		Mode.CAIRO_DUSK:
			_draw_cairo_dusk()
		Mode.CYBER_CAFE:
			_draw_cyber_cafe()
		Mode.CLOTHES_SHOP:
			_draw_clothes_shop()
		Mode.FAMILY_SALON:
			_draw_family_salon()
		Mode.DEEP_SPACE:
			_draw_deep_space()


func _draw_gradient_band(y0: float, y1: float, c_top: Color, c_bot: Color, steps: int = 10) -> void:
	var h: float = (y1 - y0) / float(steps)
	for i: int in range(steps):
		var t: float = float(i) / float(maxi(1, steps - 1))
		draw_rect(Rect2(0.0, y0 + h * float(i), 1280.0, h + 1.5), c_top.lerp(c_bot, t))


func _draw_cairo_dusk() -> void:
	_draw_gradient_band(0.0, 320.0, Color("0b1026"), Color("431d49"), 12)
	_draw_gradient_band(320.0, 560.0, Color("431d49"), Color("b45309"), 10)
	_draw_gradient_band(560.0, 720.0, Color("1f1218"), Color("090b12"), 6)

	# Stars & crescent moon
	for i: int in range(36):
		var st: Dictionary = _stars[i]
		var tw: float = 0.55 + 0.45 * sin(_time * 2.1 + float(i))
		draw_circle(Vector2(float(st["x"]), float(st["y"]) * 0.42), float(st["size"]) * 0.65, Color(1.0, 0.94, 0.78, tw * 0.7))

	var moon_pos := Vector2(1055.0, 125.0)
	draw_circle(moon_pos, 32.0, Color(1.0, 0.89, 0.58, 0.14))
	draw_circle(moon_pos, 22.0, Color("fde68a"))
	draw_circle(moon_pos + Vector2(8.0, -4.0), 19.0, Color("181434"))

	# Distant Nile-horizon haze + minaret silhouettes
	var far_col := Color("1d1330")
	var far_buildings: Array[Rect2] = [
		Rect2(0, 330, 130, 240), Rect2(120, 295, 115, 275), Rect2(225, 345, 95, 225),
		Rect2(310, 280, 135, 290), Rect2(440, 320, 110, 250), Rect2(640, 305, 140, 265),
		Rect2(775, 340, 120, 230), Rect2(890, 270, 145, 300), Rect2(1030, 315, 130, 255),
		Rect2(1150, 290, 140, 280),
	]
	for b: Rect2 in far_buildings:
		draw_rect(b, far_col)

	# Iconic minaret silhouette
	draw_rect(Rect2(558, 220, 38, 350), far_col)
	draw_rect(Rect2(564, 175, 26, 50), far_col)
	draw_circle(Vector2(577, 175), 14.0, far_col)
	draw_line(Vector2(577, 138), Vector2(577, 165), far_col, 3.0)
	draw_circle(Vector2(577, 138), 4.0, Color("fbbf24"))

	# Midground Cairo apartments with lit windows, AC units & satellite dishes
	var mid_col := Color("120d1d")
	var mid_buildings: Array[Rect2] = [
		Rect2(-10, 365, 210, 360), Rect2(205, 390, 185, 335),
		Rect2(885, 375, 210, 350), Rect2(1085, 350, 210, 375),
	]
	for idx: int in range(mid_buildings.size()):
		var r: Rect2 = mid_buildings[idx]
		draw_rect(r, mid_col)
		# Rooftop dish silhouette
		var dish_pos := Vector2(r.position.x + 48.0, r.position.y - 12.0)
		draw_arc(dish_pos, 16.0, 0.3, 2.7, 12, Color("2e2240"), 3.0)
		draw_line(dish_pos, dish_pos + Vector2(0.0, 14.0), Color("2e2240"), 2.5)
		# Warm apartment windows
		for wy: int in range(3):
			for wx: int in range(3):
				var lit: bool = ((idx + wx + wy) % 3) != 1
				var w_col := Color(0.98, 0.74, 0.32, 0.82) if lit else Color(0.18, 0.16, 0.25, 0.7)
				var win_rect := Rect2(r.position.x + 26.0 + float(wx) * 52.0, r.position.y + 34.0 + float(wy) * 62.0, 26.0, 34.0)
				draw_rect(win_rect, w_col)
				if lit:
					draw_rect(win_rect.grow(5.0), Color(0.98, 0.72, 0.28, 0.08))

	# 2.5D Perspective Balcony / Street Foreground Floor
	var floor_poly := PackedVector2Array([
		Vector2(0, 560), Vector2(1280, 560),
		Vector2(1280, 720), Vector2(0, 720),
	])
	draw_colored_polygon(floor_poly, Color("17111e"))
	for i: int in range(13):
		var top_x: float = 120.0 + float(i) * 86.0
		var bot_x: float = -180.0 + float(i) * 138.0
		draw_line(Vector2(top_x, 560.0), Vector2(bot_x, 720.0), Color(0.96, 0.62, 0.18, 0.16), 1.5)
	for j: int in range(4):
		var gy: float = 560.0 + pow(float(j) / 3.0, 1.35) * 150.0
		draw_line(Vector2(0.0, gy), Vector2(1280.0, gy), Color(0.96, 0.62, 0.18, 0.12), 1.2)

	# Glowing street lamps
	for lx: float in [250.0, 1030.0]:
		draw_line(Vector2(lx, 415.0), Vector2(lx, 565.0), Color("292524"), 6.0)
		draw_circle(Vector2(lx, 415.0), 48.0, Color(0.98, 0.75, 0.25, 0.14))
		draw_circle(Vector2(lx, 415.0), 12.0, Color("fde68a"))

	# Distant moving car headlights along Nile street horizon
	var car_x: float = fposmod(_time * 72.0, 1400.0) - 60.0
	draw_circle(Vector2(car_x, 557.0), 4.0, Color("fef3c7"))
	draw_circle(Vector2(car_x - 12.0, 557.0), 3.0, Color(1.0, 0.35, 0.25, 0.85))
	var car2_x: float = 1320.0 - fposmod(_time * 54.0 + 380.0, 1400.0)
	draw_circle(Vector2(car2_x, 554.0), 3.5, Color("fde68a"))

	# Swaying Egyptian street Zina bunting pennants across upper corners
	var zina_cols: Array[Color] = [Color("f59e0b"), Color("14b8a6"), Color("dc2626"), Color("3b82f6")]
	for side_dir: int in [-1, 1]:
		var x0: float = 0.0 if side_dir == -1 else 1280.0
		var x1: float = 340.0 if side_dir == -1 else 940.0
		var y0: float = 52.0
		var y1: float = 18.0
		draw_line(Vector2(x0, y0), Vector2(x1, y1), Color("94a3b8"), 1.6)
		for k: int in range(8):
			var t: float = float(k + 1) / 9.0
			var px: float = lerpf(x0, x1, t)
			var py: float = lerpf(y0, y1, t) + sin(t * PI) * 14.0
			var sway: float = sin(_time * 2.5 + float(k)) * 3.0
			var pcol: Color = zina_cols[k % zina_cols.size()]
			var tri := PackedVector2Array([
				Vector2(px - 10.0, py),
				Vector2(px + 10.0, py - 2.0),
				Vector2(px + sway, py + 22.0),
			])
			draw_colored_polygon(tri, pcol)

	# Floating golden dust motes
	for mote: Dictionary in _motes:
		var pulse: float = 0.4 + 0.4 * sin(_time * 2.0 + float(mote["phase"]))
		draw_circle(Vector2(float(mote["x"]), float(mote["y"])), float(mote["size"]), Color(1.0, 0.82, 0.45, pulse * 0.45))


func _draw_cyber_cafe() -> void:
	# Back wall + 2.5D side walls
	draw_rect(Rect2(0, 0, 1280, 405), Color("161925"))
	draw_rect(Rect2(160, 70, 960, 335), Color("1f2437"))
	# Side perspective walls
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(160, 70), Vector2(160, 405), Vector2(0, 520)]), Color("121624"))
	draw_colored_polygon(PackedVector2Array([Vector2(1280, 0), Vector2(1120, 70), Vector2(1120, 405), Vector2(1280, 520)]), Color("121624"))

	# 2.5D Perspective Tiled Floor
	draw_colored_polygon(PackedVector2Array([Vector2(160, 405), Vector2(1120, 405), Vector2(1280, 720), Vector2(0, 720)]), Color("141923"))
	for i: int in range(15):
		var tx: float = 160.0 + float(i) * (960.0 / 14.0)
		var bx: float = -120.0 + float(i) * (1520.0 / 14.0)
		draw_line(Vector2(tx, 405.0), Vector2(bx, 720.0), Color(0.18, 0.45, 0.65, 0.22), 1.5)
	for r: int in range(6):
		var fy: float = 405.0 + pow(float(r) / 5.0, 1.35) * 310.0
		draw_line(Vector2(0.0, fy), Vector2(1280.0, fy), Color(0.18, 0.45, 0.65, 0.2), 1.5)

	# Neon Sign Backdrop Frame on Back Wall ("CYBER EL-SA3ADA")
	var sign_rect := Rect2(435, 86, 410, 56)
	draw_rect(sign_rect.grow(10.0), Color(0.08, 0.72, 0.65, 0.14))
	draw_rect(sign_rect, Color("0b1322"))
	draw_rect(sign_rect, Color("14b8a6"), false, 3.0)

	# Rotating Ceiling Fan + Cast Floor Shadow
	var fan_center := Vector2(640, 26)
	draw_circle(Vector2(640, 485), 95.0, Color(0.0, 0.0, 0.0, 0.16))
	for b: int in range(3):
		var ang: float = _time * 3.8 + float(b) * (TAU / 3.0)
		var blade_end := fan_center + Vector2(cos(ang) * 90.0, sin(ang) * 24.0)
		draw_line(fan_center, blade_end, Color("475569"), 10.0)
	draw_circle(fan_center, 11.0, Color("94a3b8"))

	# Ammo Sayed's Tea & Cashier Counter (Center-Back)
	draw_rect(Rect2(505, 290, 270, 115), Color("3f2314"))
	draw_rect(Rect2(518, 308, 244, 84), Color("522c18"), false, 2.0)
	draw_rect(Rect2(495, 282, 290, 18), Color("78350f"))
	# Steaming glass of Egyptian Shai on counter
	draw_rect(Rect2(536, 258, 18, 24), Color(0.95, 0.65, 0.25, 0.85))
	draw_rect(Rect2(536, 258, 18, 24), Color(1.0, 1.0, 1.0, 0.55), false, 1.5)
	for s: int in range(3):
		var sx: float = 544.0 + sin(_time * 2.5 + float(s) * 2.0) * 5.0
		var sy: float = 248.0 - fposmod(_time * 18.0 + float(s) * 9.0, 26.0)
		draw_circle(Vector2(sx, sy), 3.0, Color(1.0, 1.0, 1.0, 0.25))

	# Flanking 2.5D CRT desk silhouettes & floor glow pools
	for dx: float in [240.0, 1040.0]:
		draw_rect(Rect2(dx - 55.0, 345.0, 110.0, 58.0), Color("0f172a"))
		draw_rect(Rect2(dx - 26.0, 304.0, 52.0, 38.0), Color("1e293b"))
		draw_rect(Rect2(dx - 21.0, 309.0, 42.0, 28.0), Color(0.14, 0.55, 0.85, 0.35 + 0.1 * sin(_time * 4.0)))
		draw_circle(Vector2(dx, 440.0), 68.0, Color(0.15, 0.55, 0.95, 0.08))

	# Framed retro space poster on back wall
	draw_rect(Rect2(890, 175, 76, 98), Color("0b1322"))
	draw_rect(Rect2(890, 175, 76, 98), Color("2563eb"), false, 2.5)
	draw_colored_polygon(PackedVector2Array([Vector2(928, 200), Vector2(944, 232), Vector2(912, 232)]), Color("3b82f6"))
	draw_circle(Vector2(928, 248), 5.0, Color("f59e0b"))

	# Warm Street Window on Left Wall
	draw_rect(Rect2(48, 165, 82, 145), Color("1e1b4b"))
	draw_rect(Rect2(48, 165, 82, 145), Color("92400e"), false, 4.0)
	draw_circle(Vector2(89, 238), 75.0, Color(0.96, 0.62, 0.16, 0.08))

	# Overhead Ethernet cables + colorful zina bunting inside the café
	for wire_x: float in [240.0, 340.0, 940.0, 1040.0]:
		draw_line(Vector2(wire_x, 0.0), Vector2(wire_x + (15.0 if wire_x < 640.0 else -15.0), 170.0), Color(0.22, 0.74, 0.97, 0.35), 2.0)
	var cafe_zina: Array[Color] = [Color("ef4444"), Color("f59e0b"), Color("10b981"), Color("38bdf8")]
	for zi: int in range(10):
		var zx: float = 190.0 + float(zi) * 24.0
		var zc: Color = cafe_zina[zi % cafe_zina.size()]
		draw_colored_polygon(PackedVector2Array([Vector2(zx - 8, 72), Vector2(zx + 8, 72), Vector2(zx, 92)]), Color(zc, 0.65))
	# Retro Cairo Football Poster beside the Space Poster
	draw_rect(Rect2(305, 175, 76, 98), Color("450a0a"))
	draw_rect(Rect2(305, 175, 76, 98), Color("facc15"), false, 2.5)
	draw_circle(Vector2(343, 218), 16.0, Color("f8fafc"))
	draw_circle(Vector2(343, 218), 6.0, Color("0f172a"))


func _draw_clothes_shop() -> void:
	# Warm Boutique Back & Perspective Walls
	draw_rect(Rect2(0, 0, 1280, 465), Color("291d18"))
	draw_rect(Rect2(130, 62, 1020, 403), Color("36261f"))
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(130, 62), Vector2(130, 465), Vector2(0, 565)]), Color("231814"))
	draw_colored_polygon(PackedVector2Array([Vector2(1280, 0), Vector2(1150, 62), Vector2(1150, 465), Vector2(1280, 565)]), Color("231814"))

	# 2.5D Hardwood Floor
	draw_colored_polygon(PackedVector2Array([Vector2(130, 465), Vector2(1150, 465), Vector2(1280, 720), Vector2(0, 720)]), Color("452719"))
	for i: int in range(13):
		var tx: float = 130.0 + float(i) * (1020.0 / 12.0)
		var bx: float = -100.0 + float(i) * (1480.0 / 12.0)
		draw_line(Vector2(tx, 465.0), Vector2(bx, 720.0), Color("2c170e"), 2.0)
	for r: int in range(5):
		var fy: float = 465.0 + pow(float(r) / 4.0, 1.3) * 245.0
		draw_line(Vector2(0.0, fy), Vector2(1280.0, fy), Color("2c170e"), 1.6)

	# Boutique Header Sign Frame
	draw_rect(Rect2(200, 74, 500, 44), Color("1f1410"))
	draw_rect(Rect2(200, 74, 500, 44), Color("f59e0b"), false, 2.5)

	# Velvet Fitting-Room Curtain Alcove (far left)
	draw_rect(Rect2(34, 175, 118, 355), Color("581c87"))
	for fold: float in [48.0, 72.0, 96.0, 120.0]:
		draw_line(Vector2(fold, 175.0), Vector2(fold - 4.0, 530.0), Color("3b0764"), 5.0)
	draw_line(Vector2(28, 174), Vector2(158, 174), Color("fbbf24"), 4.0)

	# Upper-left Wooden Shelves (bottom surface y = 236 matches Jeans & Shorts & Sunglasses)
	draw_rect(Rect2(175, 236, 265, 14), Color("78350f"))
	draw_rect(Rect2(175, 236, 265, 14), Color("451a03"), false, 1.5)
	# Upper-right Display Shelf (y = 246 matches Hatbox, PS2 Controller, Tarboosh, Cassette)
	draw_rect(Rect2(530, 246, 335, 14), Color("78350f"))
	draw_rect(Rect2(530, 246, 335, 14), Color("451a03"), false, 1.5)

	# Tall Brass & Steel Clothing Rack (items hang at y = 344..398)
	draw_line(Vector2(180, 470), Vector2(180, 332), Color("94a3b8"), 4.5)
	draw_line(Vector2(442, 470), Vector2(442, 332), Color("94a3b8"), 4.5)
	draw_line(Vector2(180, 334), Vector2(442, 334), Color("e2e8f0"), 4.5)
	for hx: float in [223.0, 289.0, 357.0, 412.0]:
		draw_line(Vector2(hx, 334.0), Vector2(hx, 344.0), Color("cbd5e1"), 2.0)
		draw_polyline(PackedVector2Array([Vector2(hx - 15.0, 355.0), Vector2(hx, 344.0), Vector2(hx + 15.0, 355.0)]), Color("d97706"), 2.2)

	# Wooden Tailor's Mannequin (center-right x = 543, y = 320..465 wearing Silk Burgundy Tie)
	draw_line(Vector2(543, 395), Vector2(543, 472), Color("94a3b8"), 4.5)
	draw_line(Vector2(518, 472), Vector2(568, 472), Color("cbd5e1"), 4.0)
	draw_circle(Vector2(543, 276), 13.0, Color("d6b896"))
	var bust := PackedVector2Array([
		Vector2(516, 294), Vector2(570, 294), Vector2(562, 392), Vector2(524, 392),
	])
	draw_colored_polygon(bust, Color("e7d3b6"))
	draw_polyline(bust, Color("92400e"), 2.0)
	# Draped tailor measuring tape around mannequin shoulder
	draw_line(Vector2(520, 294), Vector2(534, 360), Color("facc15"), 2.8)

	# Lower Wooden Shoe Rack & Stacked Shoeboxes (surface y = 588)
	draw_rect(Rect2(168, 588, 398, 16), Color("78350f"))
	draw_rect(Rect2(168, 520, 12, 84), Color("522c18"))
	draw_rect(Rect2(554, 520, 12, 84), Color("522c18"))
	for sbx: float in [190.0, 340.0, 505.0]:
		draw_rect(Rect2(sbx, 560, 48, 28), Color("1e3a8a"))
		draw_rect(Rect2(sbx - 2, 554, 52, 8), Color("3b82f6"))

	# Right-side Glass Cashier Counter (x = 640..865, counter top y = 458) + Ammo Adel standing behind
	draw_circle(Vector2(760, 355), 24.0, Color("bc7e54"))
	draw_arc(Vector2(760, 355), 25.0, PI * 0.95, TAU + 0.05, 16, Color("1e293b"), 6.0)
	draw_circle(Vector2(751, 351), 5.0, Color.WHITE)
	draw_circle(Vector2(769, 351), 5.0, Color.WHITE)
	draw_circle(Vector2(751, 351), 2.3, Color("0f172a"))
	draw_circle(Vector2(769, 351), 2.3, Color("0f172a"))
	draw_arc(Vector2(751, 351), 6.2, 0.0, TAU, 14, Color("f59e0b"), 1.6)
	draw_arc(Vector2(769, 351), 6.2, 0.0, TAU, 14, Color("f59e0b"), 1.6)
	draw_line(Vector2(754, 360), Vector2(766, 360), Color("1e293b"), 3.0)
	draw_arc(Vector2(760, 364), 6.0, 0.2, PI - 0.2, 10, Color("451a03"), 1.8)
	draw_rect(Rect2(726, 384, 68, 74), Color("0f766e"))
	draw_rect(Rect2(746, 384, 28, 12), Color("fcd34d"))
	draw_rect(Rect2(638, 458, 224, 98), Color("522c18"))
	draw_rect(Rect2(648, 468, 204, 46), Color(0.58, 0.85, 0.96, 0.24))
	draw_rect(Rect2(632, 452, 234, 12), Color("d97706"))

	# Overhead warm spotlight cones + pendant lamps
	for sx: float in [260.0, 520.0, 760.0]:
		draw_line(Vector2(sx, 0.0), Vector2(sx, 54.0), Color("1e293b"), 3.0)
		draw_colored_polygon(PackedVector2Array([Vector2(sx - 20.0, 64.0), Vector2(sx + 20.0, 64.0), Vector2(sx + 10.0, 50.0), Vector2(sx - 10.0, 50.0)]), Color("d97706"))
		var cone := PackedVector2Array([
			Vector2(sx - 18.0, 64.0), Vector2(sx + 18.0, 64.0),
			Vector2(sx + 130.0, 560.0), Vector2(sx - 130.0, 560.0),
		])
		draw_colored_polygon(cone, Color(1.0, 0.85, 0.48, 0.05))


func _draw_family_salon() -> void:
	# Warm cream & olive-gold Egyptian Salon Walls
	draw_rect(Rect2(0, 0, 1280, 435), Color("32241c"))
	draw_rect(Rect2(140, 55, 1000, 380), Color("3e2d22"))
	draw_rect(Rect2(140, 360, 1000, 75), Color("523a28"))

	# Ornate Lace & Mashrabiya Window overlooking Cairo Night
	draw_rect(Rect2(215, 115, 195, 210), Color("0f172a"))
	draw_rect(Rect2(215, 115, 195, 210), Color("b45309"), false, 5.0)
	draw_line(Vector2(312, 115), Vector2(312, 325), Color("b45309"), 3.0)
	for my: float in [165.0, 215.0, 265.0]:
		draw_line(Vector2(215, my), Vector2(410, my), Color("92400e"), 1.6)
	draw_circle(Vector2(355, 160), 14.0, Color("fde68a"))
	# Lace drapes
	draw_colored_polygon(PackedVector2Array([Vector2(215, 115), Vector2(265, 115), Vector2(242, 325), Vector2(215, 325)]), Color(0.95, 0.90, 0.82, 0.35))
	draw_colored_polygon(PackedVector2Array([Vector2(360, 115), Vector2(410, 115), Vector2(410, 325), Vector2(382, 325)]), Color(0.95, 0.90, 0.82, 0.35))

	# Framed 8-Point Islamic Geometric Star Medallion Wall Art
	draw_rect(Rect2(550, 125, 180, 110), Color("1e1b18"))
	draw_rect(Rect2(550, 125, 180, 110), Color("d97706"), false, 5.0)
	draw_rect(Rect2(558, 133, 164, 94), Color("78350f"), false, 1.5)
	var mc := Vector2(640, 180)
	draw_rect(Rect2(mc - Vector2(22, 22), Vector2(44, 44)), Color("f59e0b"), false, 2.2)
	var diamond_m := PackedVector2Array([
		mc + Vector2(0, -31), mc + Vector2(31, 0), mc + Vector2(0, 31), mc + Vector2(-31, 0), mc + Vector2(0, -31)
	])
	draw_polyline(diamond_m, Color("fcd34d"), 2.2)
	draw_circle(mc, 8.0, Color("f59e0b"))

	# Glowing Brass Fanous Lantern in Left Salon Corner
	draw_circle(Vector2(150, 412), 48.0, Color(0.98, 0.78, 0.25, 0.14))
	draw_colored_polygon(PackedVector2Array([Vector2(138, 392), Vector2(162, 392), Vector2(156, 434), Vector2(144, 434)]), Color("f59e0b"))
	draw_colored_polygon(PackedVector2Array([Vector2(138, 392), Vector2(150, 372), Vector2(162, 392)]), Color("d97706"))
	draw_rect(Rect2(141, 434, 18, 6), Color("92400e"))

	# 2.5D Salon Floor + Ornate Persian Rug with Medallion
	draw_colored_polygon(PackedVector2Array([Vector2(140, 435), Vector2(1140, 435), Vector2(1280, 720), Vector2(0, 720)]), Color("4a2f20"))
	var rug := PackedVector2Array([Vector2(250, 465), Vector2(1030, 465), Vector2(1170, 680), Vector2(110, 680)])
	draw_colored_polygon(rug, Color("7f1d1d"))
	draw_polyline(PackedVector2Array([Vector2(265, 476), Vector2(1015, 476), Vector2(1140, 668), Vector2(140, 668), Vector2(265, 476)]), Color("f59e0b"), 3.0)
	draw_colored_polygon(PackedVector2Array([Vector2(640, 520), Vector2(735, 572), Vector2(640, 624), Vector2(545, 572)]), Color("991b1b"))
	draw_polyline(PackedVector2Array([Vector2(640, 520), Vector2(735, 572), Vector2(640, 624), Vector2(545, 572), Vector2(640, 520)]), Color("fcd34d"), 2.0)

	# Gilded Salon Sofa in Center-Back
	draw_rect(Rect2(445, 290, 390, 145), Color("78350f"))
	draw_rect(Rect2(460, 305, 360, 95), Color("991b1b"))
	draw_rect(Rect2(455, 390, 370, 40), Color("b45309"))

	# Golden Chandelier with arms & glints
	draw_line(Vector2(640, 0), Vector2(640, 52), Color("b45309"), 4.0)
	draw_line(Vector2(598, 52), Vector2(682, 52), Color("d97706"), 4.0)
	draw_circle(Vector2(640, 58), 165.0, Color(1.0, 0.86, 0.45, 0.09))
	for cx_bulbs: float in [598.0, 640.0, 682.0]:
		draw_circle(Vector2(cx_bulbs, 48.0), 8.0, Color("fef08a"))

	# Marble Coffee Table + Shai Glasses + Ahwa Finjan Cups + El-Abd Sweets Box
	draw_rect(Rect2(540, 452, 200, 34), Color("e2e8f0"))
	draw_rect(Rect2(560, 486, 14, 34), Color("78350f"))
	draw_rect(Rect2(706, 486, 14, 34), Color("78350f"))
	# Silver Coffee Tray & Ahwa Finjans (Proposal Coffee!)
	draw_rect(Rect2(548, 444, 52, 8), Color("cbd5e1"))
	draw_rect(Rect2(556, 434, 12, 12), Color("78350f"))
	draw_rect(Rect2(578, 434, 12, 12), Color("78350f"))
	draw_rect(Rect2(706, 434, 12, 18), Color(0.95, 0.62, 0.22, 0.88))
	draw_rect(Rect2(706, 434, 12, 18), Color.WHITE, false, 1.2)
	if show_sweets_box:
		draw_rect(Rect2(614, 428, 70, 26), Color("f59e0b"))
		draw_rect(Rect2(614, 428, 70, 26), Color("78350f"), false, 2.0)
		draw_line(Vector2(649, 428), Vector2(649, 454), Color("dc2626"), 5.0)
		draw_line(Vector2(614, 441), Vector2(684, 441), Color("dc2626"), 4.0)


func _draw_deep_space() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Palette.ARENA_BG)
	# Subtle nebula bloom
	draw_circle(Vector2(300, 220), 260.0, Color(0.12, 0.28, 0.65, 0.06))
	draw_circle(Vector2(980, 520), 290.0, Color(0.08, 0.45, 0.45, 0.05))

	# Parallax starfield
	for st: Dictionary in _stars:
		var a: float = float(st["alpha"])
		draw_circle(Vector2(float(st["x"]), float(st["y"])), float(st["size"]), Color(0.85, 0.92, 1.0, a * 0.6))

	# 2.5D flanking tactical perspective grid lines
	for i: int in range(6):
		var offset: float = float(i) * 42.0
		draw_line(Vector2(0.0, 120.0 + offset * 2.0), Vector2(210.0, 220.0 + offset), Color(0.15, 0.42, 0.85, 0.14), 1.0)
		draw_line(Vector2(1280.0, 120.0 + offset * 2.0), Vector2(1070.0, 220.0 + offset), Color(0.15, 0.42, 0.85, 0.14), 1.0)
