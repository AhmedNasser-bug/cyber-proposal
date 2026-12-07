class_name AetherShard
extends Area2D
## Aether Shard: glowing amber crystal representing score and convertible EGP money.

signal collected(base_value: int)

@export var base_value: int = 20
@export var crystal_scale: float = 1.0

var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var bob: float = sin(_time * 4.0) * 3.0
	var s: float = crystal_scale
	var center := Vector2(0.0, bob)

	draw_circle(center, 16.0 * s, Color(Palette.SHARD_AMBER, 0.18))
	var poly := PackedVector2Array([
		center + Vector2(0.0, -14.0 * s),
		center + Vector2(10.0 * s, 0.0),
		center + Vector2(0.0, 14.0 * s),
		center + Vector2(-10.0 * s, 0.0),
	])
	draw_colored_polygon(poly, Palette.SHARD_AMBER)
	draw_polyline(poly, Color("fef3c7"), 1.6)
	draw_circle(center + Vector2(-2.0 * s, -3.0 * s), 2.5 * s, Color("fef3c7"))
