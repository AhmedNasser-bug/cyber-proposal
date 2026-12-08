class_name WardenDrone
extends Area2D
## Void Warden / Drone: jagged crimson-eyed hazard, obstruction, and penalty source.

@export var drone_scale: float = 1.0
@export var has_shield: bool = false
@export var shield_color: Color = Color("f59e0b")
@export var shield_key_label: String = ""
@export var shield_glyph_id: int = -1
@export var hp_ratio: float = 1.0
@export var cloak_alpha: float = 1.0

var _time: float = 0.0
var _hit_flash: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	if _hit_flash > 0.0:
		_hit_flash = maxf(0.0, _hit_flash - delta * 5.0)
	queue_redraw()


func flash_hit() -> void:
	_hit_flash = 1.0


func _draw() -> void:
	var s: float = drone_scale
	var ca: float = clampf(cloak_alpha, 0.05, 1.0)
	var eye_pulse: float = 0.75 + 0.25 * sin(_time * 8.0)
	var hull_col: Color = Color("2a121b").lerp(Color.WHITE, _hit_flash * 0.85)
	hull_col.a = ca

	var body := PackedVector2Array([
		Vector2(0.0, -16.0 * s),
		Vector2(12.0 * s, -8.0 * s),
		Vector2(19.0 * s, 6.0 * s),
		Vector2(8.0 * s, 15.0 * s),
		Vector2(0.0, 9.0 * s),
		Vector2(-8.0 * s, 15.0 * s),
		Vector2(-19.0 * s, 6.0 * s),
		Vector2(-12.0 * s, -8.0 * s),
	])
	draw_colored_polygon(body, hull_col)
	var rim_col := Palette.WARDEN_CRIMSON
	rim_col.a = ca
	draw_polyline(body, rim_col, 2.2)

	# Glowing crimson eyes
	var eye_col := Color(Palette.WARDEN_CRIMSON.r, 0.15, 0.22, eye_pulse * ca)
	draw_circle(Vector2(-5.5 * s, -1.0 * s), 3.3 * s, eye_col)
	draw_circle(Vector2(5.5 * s, -1.0 * s), 3.3 * s, eye_col)

	# Damage cracks when HP reduced
	if hp_ratio < 0.99:
		var crack := Color(0.98, 0.75, 0.2, 0.9 * ca)
		draw_line(Vector2(-10.0 * s, -6.0 * s), Vector2(2.0 * s, 4.0 * s), crack, 2.0)
		draw_line(Vector2(2.0 * s, 4.0 * s), Vector2(12.0 * s, -2.0 * s), crack, 1.8)

	if has_shield:
		draw_circle(Vector2.ZERO, 24.0 * s, Color(shield_color, 0.20 * ca))
		draw_arc(Vector2.ZERO, 24.0 * s, 0.0, TAU, 28, Color(shield_color, ca), 3.2)
		if shield_glyph_id >= 0:
			var gcenter := Vector2(0.0, -29.0 * s)
			draw_circle(gcenter, 12.5 * s, Color("090f1d"))
			draw_circle(gcenter, 12.5 * s, shield_color, false, 2.2)
			_draw_shield_glyph(gcenter, 6.8 * s, shield_glyph_id, shield_color)


func _draw_shield_glyph(c: Vector2, r: float, glyph_id: int, col: Color) -> void:
	match glyph_id:
		0: # Triangle (Warm Amber)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(0.0, -r), c + Vector2(r * 0.9, r * 0.8), c + Vector2(-r * 0.9, r * 0.8)
			]), col)
		1: # Diamond (Warm Crimson)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(0.0, -r), c + Vector2(r, 0.0), c + Vector2(0.0, r), c + Vector2(-r, 0.0)
			]), col)
		2: # Hexagon (Cool Emerald)
			var hex := PackedVector2Array()
			for i: int in range(6):
				var ang: float = float(i) * TAU / 6.0
				hex.append(c + Vector2(cos(ang), sin(ang)) * r * 0.9)
			draw_colored_polygon(hex, col)
		3: # Plus/Cross (Cool Violet)
			draw_line(c + Vector2(-r * 0.8, 0.0), c + Vector2(r * 0.8, 0.0), col, 3.0)
			draw_line(c + Vector2(0.0, -r * 0.8), c + Vector2(0.0, r * 0.8), col, 3.0)
		4: # Double Ring (Cool Cyan)
			draw_arc(c, r * 0.85, 0.0, TAU, 18, col, 2.2)
			draw_circle(c, r * 0.35, col)
		5: # Hourglass (Cool Sky)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-r * 0.75, -r * 0.85), c + Vector2(r * 0.75, -r * 0.85), c
			]), col)
			draw_colored_polygon(PackedVector2Array([
				c, c + Vector2(r * 0.75, r * 0.85), c + Vector2(-r * 0.75, r * 0.85)
			]), col)
		6: # 4-Point Star (Warm Gold)
			var star := PackedVector2Array([
				c + Vector2(0.0, -r), c + Vector2(r * 0.3, -r * 0.3),
				c + Vector2(r, 0.0), c + Vector2(r * 0.3, r * 0.3),
				c + Vector2(0.0, r), c + Vector2(-r * 0.3, r * 0.3),
				c + Vector2(-r, 0.0), c + Vector2(-r * 0.3, -r * 0.3),
			])
			draw_colored_polygon(star, col)
		7: # Lightning Bolt (Warm Coral)
			draw_polyline(PackedVector2Array([
				c + Vector2(r * 0.35, -r * 0.9),
				c + Vector2(-r * 0.45, 0.0),
				c + Vector2(r * 0.3, 0.0),
				c + Vector2(-r * 0.35, r * 0.9),
			]), col, 2.6)
		10: # Simplify SOLAR badge (Warm sun/triangle)
			draw_circle(c, r * 0.55, col)
			for i: int in range(6):
				var ang: float = float(i) * TAU / 6.0
				draw_line(c + Vector2(cos(ang), sin(ang)) * r * 0.7, c + Vector2(cos(ang), sin(ang)) * r * 1.05, col, 1.8)
		11: # Simplify CRYO badge (Cool snow-ring)
			draw_arc(c, r * 0.75, 0.0, TAU, 16, col, 2.2)
			draw_line(c + Vector2(-r * 0.65, 0.0), c + Vector2(r * 0.65, 0.0), col, 1.8)
			draw_line(c + Vector2(0.0, -r * 0.65), c + Vector2(0.0, r * 0.65), col, 1.8)
