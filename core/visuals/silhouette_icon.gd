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
		"formal_suit":
			# Structured broad-shoulder tuxedo/suit with peak lapels & waist button taper
			var suit := PackedVector2Array([
				Vector2(cx - 19 * s, cy - 11 * s), Vector2(cx - 8 * s, cy - 19 * s),
				Vector2(cx, cy - 5 * s), Vector2(cx + 8 * s, cy - 19 * s),
				Vector2(cx + 19 * s, cy - 11 * s), Vector2(cx + 19 * s, cy + 12 * s),
				Vector2(cx + 13 * s, cy + 12 * s), Vector2(cx + 12 * s, cy + 20 * s),
				Vector2(cx + 1 * s, cy + 20 * s), Vector2(cx, cy + 14 * s),
				Vector2(cx - 1 * s, cy + 20 * s), Vector2(cx - 12 * s, cy + 20 * s),
				Vector2(cx - 13 * s, cy + 12 * s), Vector2(cx - 19 * s, cy + 12 * s),
			])
			draw_colored_polygon(suit, col)
			draw_polyline(suit, edge, 1.8)
			draw_line(Vector2(cx - 5 * s, cy - 14 * s), Vector2(cx, cy - 1 * s), edge, 1.6)
			draw_line(Vector2(cx + 5 * s, cy - 14 * s), Vector2(cx, cy - 1 * s), edge, 1.6)
			draw_circle(Vector2(cx, cy + 4 * s), 1.8 * s, edge)
			draw_circle(Vector2(cx, cy + 10 * s), 1.8 * s, edge)
		"casual_blazer":
			# Relaxed open-front linen blazer with rolled 3/4 sleeves & curved hem
			var blazer := PackedVector2Array([
				Vector2(cx - 16 * s, cy - 12 * s), Vector2(cx - 7 * s, cy - 17 * s),
				Vector2(cx - 3 * s, cy - 10 * s), Vector2(cx - 3 * s, cy + 15 * s),
				Vector2(cx - 11 * s, cy + 16 * s), Vector2(cx - 12 * s, cy + 4 * s),
				Vector2(cx - 18 * s, cy + 5 * s),
			])
			var blazer_r := PackedVector2Array([
				Vector2(cx + 16 * s, cy - 12 * s), Vector2(cx + 7 * s, cy - 17 * s),
				Vector2(cx + 3 * s, cy - 10 * s), Vector2(cx + 3 * s, cy + 15 * s),
				Vector2(cx + 11 * s, cy + 16 * s), Vector2(cx + 12 * s, cy + 4 * s),
				Vector2(cx + 18 * s, cy + 5 * s),
			])
			draw_colored_polygon(blazer, col)
			draw_polyline(blazer, edge, 1.8)
			draw_colored_polygon(blazer_r, col)
			draw_polyline(blazer_r, edge, 1.8)
			draw_line(Vector2(cx - 3 * s, cy - 10 * s), Vector2(cx + 3 * s, cy - 10 * s), edge, 1.6)
		"formal_tie":
			var tie := PackedVector2Array([
				Vector2(cx - 5 * s, cy - 18 * s), Vector2(cx + 5 * s, cy - 18 * s),
				Vector2(cx + 3 * s, cy - 10 * s), Vector2(cx + 7 * s, cy + 10 * s),
				Vector2(cx, cy + 19 * s), Vector2(cx - 7 * s, cy + 10 * s),
				Vector2(cx - 3 * s, cy - 10 * s),
			])
			draw_colored_polygon(tie, col)
			draw_polyline(tie, edge, 1.8)
		"formal_shoes":
			# Sleek pointed Oxford dress silhouette with defined stacked heel & instep arch
			var oxford := PackedVector2Array([
				Vector2(cx - 16 * s, cy + 12 * s), Vector2(cx - 16 * s, cy - 5 * s),
				Vector2(cx - 7 * s, cy - 6 * s), Vector2(cx - 2 * s, cy + 1 * s),
				Vector2(cx + 19 * s, cy + 6 * s), Vector2(cx + 17 * s, cy + 10 * s),
				Vector2(cx - 4 * s, cy + 10 * s), Vector2(cx - 6 * s, cy + 12 * s),
			])
			draw_colored_polygon(oxford, col)
			draw_polyline(oxford, edge, 1.8)
		"casual_sneakers":
			# High-top sneaker with thick flat white cup sole & rounded toe cap
			var sneak := PackedVector2Array([
				Vector2(cx - 15 * s, cy + 8 * s), Vector2(cx - 14 * s, cy - 11 * s),
				Vector2(cx - 4 * s, cy - 12 * s), Vector2(cx + 3 * s, cy),
				Vector2(cx + 16 * s, cy + 2 * s), Vector2(cx + 17 * s, cy + 12 * s),
				Vector2(cx - 15 * s, cy + 12 * s),
			])
			draw_colored_polygon(sneak, col)
			draw_polyline(sneak, edge, 1.8)
			draw_line(Vector2(cx - 15 * s, cy + 8 * s), Vector2(cx + 17 * s, cy + 8 * s), edge, 2.2)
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
			# El-Abd Gateau & Oriental Sweets Gift Box with bow
			draw_rect(Rect2(cx - 16 * s, cy - 8 * s, 32 * s, 21 * s), col)
			draw_rect(Rect2(cx - 16 * s, cy - 8 * s, 32 * s, 21 * s), edge, false, 1.8)
			var rcol: Color = edge if silhouette_mode else Color("f43f5e")
			draw_line(Vector2(cx, cy - 8 * s), Vector2(cx, cy + 13 * s), rcol, 3.0)
			draw_line(Vector2(cx - 16 * s, cy + 2 * s), Vector2(cx + 16 * s, cy + 2 * s), rcol, 3.0)
			draw_arc(Vector2(cx - 5 * s, cy - 11 * s), 4.0 * s, 0.0, TAU, 12, rcol, 2.0)
			draw_arc(Vector2(cx + 5 * s, cy - 11 * s), 4.0 * s, 0.0, TAU, 12, rcol, 2.0)
