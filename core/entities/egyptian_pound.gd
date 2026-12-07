class_name EgyptianPound
extends Area2D
## Egyptian Pound (1 EGP): iconic bi-metallic gold-and-silver coin representing
## both score and spendable currency across all minigames.

signal collected(base_value: int)

@export var base_value: int = 20
@export var coin_scale: float = 1.0

var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var bob: float = sin(_time * 4.0) * 2.5
	var s: float = coin_scale
	var center := Vector2(0.0, bob)

	# Warm golden aura
	draw_circle(center, 18.0 * s, Color(Palette.EGP_GOLD, 0.18))

	# Outer brass-gold ring + bright rim
	draw_circle(center, 14.2 * s, Palette.EGP_GOLD)
	draw_arc(center, 14.2 * s, 0.0, TAU, 28, Color("fef3c7"), 1.8)

	# Inner silver-nickel core + recessed groove
	draw_circle(center, 9.6 * s, Palette.EGP_SILVER)
	draw_arc(center, 9.6 * s, 0.0, TAU, 24, Color("94a3b8"), 1.3)

	# Geometric golden "1" emblem inside the silver disc
	var stamp := Color("b45309")
	draw_line(center + Vector2(-2.2 * s, -3.2 * s), center + Vector2(0.4 * s, -5.2 * s), stamp, 2.2 * s)
	draw_line(center + Vector2(0.4 * s, -5.2 * s), center + Vector2(0.4 * s, 4.8 * s), stamp, 2.4 * s)
	draw_line(center + Vector2(-3.0 * s, 4.8 * s), center + Vector2(3.6 * s, 4.8 * s), stamp, 2.0 * s)

	# Rotating sparkle glint on top-right rim
	var glint_alpha: float = 0.45 + 0.55 * absf(sin(_time * 3.2))
	var glint_pos: Vector2 = center + Vector2(9.5 * s, -9.5 * s)
	var glint_col := Color(1.0, 0.98, 0.85, glint_alpha)
	draw_line(glint_pos - Vector2(3.5 * s, 0.0), glint_pos + Vector2(3.5 * s, 0.0), glint_col, 1.5)
	draw_line(glint_pos - Vector2(0.0, 3.5 * s), glint_pos + Vector2(0.0, 3.5 * s), glint_col, 1.5)
