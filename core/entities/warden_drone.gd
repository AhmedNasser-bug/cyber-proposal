class_name WardenDrone
extends Area2D
## Void Warden / Drone: jagged crimson-eyed hazard, obstruction, and penalty source.

@export var drone_scale: float = 1.0
@export var has_shield: bool = false
@export var shield_color: Color = Color("f59e0b")
@export var shield_key_label: String = ""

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
	var eye_pulse: float = 0.75 + 0.25 * sin(_time * 8.0)
	var hull_col: Color = Color("2a121b").lerp(Color.WHITE, _hit_flash * 0.85)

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
	draw_polyline(body, Palette.WARDEN_CRIMSON, 2.2)

	# Glowing crimson eyes
	var eye_col := Color(Palette.WARDEN_CRIMSON.r, 0.15, 0.22, eye_pulse)
	draw_circle(Vector2(-5.5 * s, -1.0 * s), 3.3 * s, eye_col)
	draw_circle(Vector2(5.5 * s, -1.0 * s), 3.3 * s, eye_col)

	if has_shield:
		draw_circle(Vector2.ZERO, 24.0 * s, Color(shield_color, 0.18))
		draw_arc(Vector2.ZERO, 24.0 * s, 0.0, TAU, 28, shield_color, 3.0)
		if not shield_key_label.is_empty():
			var font: Font = CyberTheme.get_mono_font()
			if font == null:
				font = ThemeDB.fallback_font
			draw_circle(Vector2(0.0, -28.0 * s), 11.0, Color("0f172a"))
			draw_circle(Vector2(0.0, -28.0 * s), 11.0, shield_color, false, 2.0)
			draw_string(font, Vector2(-5.0, -23.0 * s), shield_key_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
