class_name CivilianPod
extends Area2D
## Civilian Pod: rounded white vessel that must be protected and never shot.

signal pod_damaged

@export var pod_scale: float = 1.0
var danger_alert: bool = false
var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var s: float = pod_scale
	if danger_alert and int(_time * 10.0) % 2 == 0:
		draw_arc(Vector2.ZERO, 22.0 * s, 0.0, TAU, 24, Color("f87171"), 2.5)
	draw_circle(Vector2.ZERO, 15.0 * s, Palette.CIVILIAN_WHITE)
	draw_circle(Vector2.ZERO, 15.0 * s, Color("94a3b8"), false, 2.0)
	draw_circle(Vector2(0.0, -2.0 * s), 7.0 * s, Color("38bdf8"))
	draw_circle(Vector2(-2.0 * s, -4.0 * s), 2.2 * s, Color.WHITE)
