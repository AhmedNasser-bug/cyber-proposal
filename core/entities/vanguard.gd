class_name Vanguard
extends Area2D
## The Vanguard: cobalt-blue starfighter representing the player across all minigames.

@export var ship_scale: float = 1.0:
	set(value):
		ship_scale = value
		queue_redraw()

var bank_tilt: float = 0.0
var _time: float = 0.0
var _hit_flash: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	if _hit_flash > 0.0:
		_hit_flash = maxf(0.0, _hit_flash - delta * 4.5)
	queue_redraw()


func flash_hit() -> void:
	_hit_flash = 1.0


func _draw() -> void:
	var s: float = ship_scale
	var pulse: float = 0.85 + 0.25 * sin(_time * 24.0)
	var hull_col: Color = Palette.VANGUARD_COBALT.lerp(Color.WHITE, _hit_flash * 0.8)

	# Engine exhaust plume
	var flame := PackedVector2Array([
		Vector2(-6.0 * s, 12.0 * s),
		Vector2(0.0, (24.0 + 6.0 * pulse) * s),
		Vector2(6.0 * s, 12.0 * s),
	])
	draw_colored_polygon(flame, Color(0.22, 0.85, 1.0, 0.85))
	draw_circle(Vector2(0.0, 14.0 * s), 10.0 * s, Color(0.15, 0.55, 1.0, 0.22))

	# Swept starfighter wings
	var ship := PackedVector2Array([
		Vector2(0.0, -21.0 * s),
		Vector2(18.0 * s, 12.0 * s),
		Vector2(7.0 * s, 9.0 * s),
		Vector2(4.0 * s, 15.0 * s),
		Vector2(-4.0 * s, 15.0 * s),
		Vector2(-7.0 * s, 9.0 * s),
		Vector2(-18.0 * s, 12.0 * s),
	])
	draw_colored_polygon(ship, hull_col)
	draw_polyline(ship, Color("93c5fd"), 2.0)

	# Canopy
	var canopy := PackedVector2Array([
		Vector2(0.0, -10.0 * s),
		Vector2(4.5 * s, 2.0 * s),
		Vector2(-4.5 * s, 2.0 * s),
	])
	draw_colored_polygon(canopy, Color("bae6fd"))
