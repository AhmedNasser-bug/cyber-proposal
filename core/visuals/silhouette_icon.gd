class_name SilhouetteIcon
extends Control
## Draws crisp vector clothing/sweets silhouettes for Outfit Hunt recognition-over-recall panels
## and cluttered shop objects.

@export var item_id: String = "formal_suit":
	set(value):
		item_id = value
		queue_redraw()

@export var silhouette_mode: bool = true:
	set(value):
		silhouette_mode = value
		queue_redraw()

@export var fill_color: Color = Color("1e3a8a"):
	set(value):
		fill_color = value
		queue_redraw()


func _ready() -> void:
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(44, 44)


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var cx: float = w * 0.5
	var cy: float = h * 0.5
	var s: float = minf(w, h) / 48.0
	var col: Color = Color("0f172a") if silhouette_mode else fill_color
	var edge: Color = Color("94a3b8") if silhouette_mode else fill_color.lightened(0.45)

	match item_id:
		"formal_suit", "casual_blazer":
			var jacket := PackedVector2Array([
				Vector2(cx - 16 * s, cy - 12 * s), Vector2(cx - 6 * s, cy - 18 * s),
				Vector2(cx, cy - 8 * s), Vector2(cx + 6 * s, cy - 18 * s),
				Vector2(cx + 16 * s, cy - 12 * s), Vector2(cx + 18 * s, cy + 12 * s),
				Vector2(cx + 11 * s, cy + 12 * s), Vector2(cx + 10 * s, cy + 18 * s),
				Vector2(cx - 10 * s, cy + 18 * s), Vector2(cx - 11 * s, cy + 12 * s),
				Vector2(cx - 18 * s, cy + 12 * s),
			])
			draw_colored_polygon(jacket, col)
			draw_polyline(jacket, edge, 1.8)
		"formal_tie":
			var tie := PackedVector2Array([
				Vector2(cx - 5 * s, cy - 18 * s), Vector2(cx + 5 * s, cy - 18 * s),
				Vector2(cx + 3 * s, cy - 10 * s), Vector2(cx + 7 * s, cy + 10 * s),
				Vector2(cx, cy + 19 * s), Vector2(cx - 7 * s, cy + 10 * s),
				Vector2(cx - 3 * s, cy - 10 * s),
			])
			draw_colored_polygon(tie, col)
			draw_polyline(tie, edge, 1.8)
		"formal_shoes", "casual_sneakers":
			var shoe := PackedVector2Array([
				Vector2(cx - 16 * s, cy + 10 * s), Vector2(cx - 16 * s, cy - 6 * s),
				Vector2(cx - 4 * s, cy - 8 * s), Vector2(cx + 4 * s, cy + 1 * s),
				Vector2(cx + 18 * s, cy + 3 * s), Vector2(cx + 18 * s, cy + 12 * s),
			])
			draw_colored_polygon(shoe, col)
			draw_polyline(shoe, edge, 1.8)
		"casual_jeans":
			var pants := PackedVector2Array([
				Vector2(cx - 12 * s, cy - 16 * s), Vector2(cx + 12 * s, cy - 16 * s),
				Vector2(cx + 14 * s, cy + 18 * s), Vector2(cx + 3 * s, cy + 18 * s),
				Vector2(cx, cy - 1 * s), Vector2(cx - 3 * s, cy + 18 * s),
				Vector2(cx - 14 * s, cy + 18 * s),
			])
			draw_colored_polygon(pants, col)
			draw_polyline(pants, edge, 1.8)
		"wild_jersey":
			var tee := PackedVector2Array([
				Vector2(cx - 18 * s, cy - 8 * s), Vector2(cx - 8 * s, cy - 16 * s),
				Vector2(cx, cy - 11 * s), Vector2(cx + 8 * s, cy - 16 * s),
				Vector2(cx + 18 * s, cy - 8 * s), Vector2(cx + 14 * s, cy),
				Vector2(cx + 10 * s, cy - 2 * s), Vector2(cx + 10 * s, cy + 17 * s),
				Vector2(cx - 10 * s, cy + 17 * s), Vector2(cx - 10 * s, cy - 2 * s),
				Vector2(cx - 14 * s, cy),
			])
			draw_colored_polygon(tee, col)
			draw_polyline(tee, edge, 1.8)
		"wild_shorts":
			var shorts := PackedVector2Array([
				Vector2(cx - 13 * s, cy - 13 * s), Vector2(cx + 13 * s, cy - 13 * s),
				Vector2(cx + 16 * s, cy + 10 * s), Vector2(cx + 3 * s, cy + 10 * s),
				Vector2(cx, cy), Vector2(cx - 3 * s, cy + 10 * s),
				Vector2(cx - 16 * s, cy + 10 * s),
			])
			draw_colored_polygon(shorts, col)
			draw_polyline(shorts, edge, 1.8)
		"wild_shibshib":
			draw_rect(Rect2(cx - 16 * s, cy - 7 * s, 32 * s, 16 * s), col)
			draw_rect(Rect2(cx - 16 * s, cy - 7 * s, 32 * s, 16 * s), edge, false, 1.8)
			draw_line(Vector2(cx - 4 * s, cy - 7 * s), Vector2(cx + 8 * s, cy + 1 * s), edge, 2.2)
			draw_line(Vector2(cx - 4 * s, cy + 9 * s), Vector2(cx + 8 * s, cy + 1 * s), edge, 2.2)
		_:
			# Sweets Box (Basbousa gift box with ribbon)
			draw_rect(Rect2(cx - 16 * s, cy - 10 * s, 32 * s, 22 * s), col)
			draw_rect(Rect2(cx - 16 * s, cy - 10 * s, 32 * s, 22 * s), edge, false, 1.8)
			draw_line(Vector2(cx, cy - 10 * s), Vector2(cx, cy + 12 * s), Color("f43f5e") if not silhouette_mode else edge, 3.0)
			draw_line(Vector2(cx - 16 * s, cy + 1 * s), Vector2(cx + 16 * s, cy + 1 * s), Color("f43f5e") if not silhouette_mode else edge, 3.0)
			draw_circle(Vector2(cx, cy - 11 * s), 4.0 * s, Color("f43f5e") if not silhouette_mode else edge)
