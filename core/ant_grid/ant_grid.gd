class_name AntGrid
extends Node2D
## Shared Langton's-ant rule grid and zone tile container.
## Reused by Autopilot Route, Ripple Fire, Color Code, and Rewind Run.
##
## Rule (screen coords: +X right, +Y down):
## - Dark (uncharged) cell -> turn right (-dir.y, dir.x), flip to charged (teal)
## - Teal (charged) cell -> turn left (dir.y, -dir.x), flip to dark (uncharged)

signal cell_toggled(cell: Vector2i, is_charged_now: bool)

enum ZoneType {
	NONE,
	LANE,
	RUSH,
	PUSH,
	MIRROR,
}

@export var grid_size: Vector2i = Vector2i(14, 9)
@export var cell_size: int = 56
@export var allow_click_toggle: bool = false

var _charged_cells: Dictionary[Vector2i, bool] = {}
var _zone_tiles: Dictionary[Vector2i, int] = {}
var _push_dirs: Dictionary[Vector2i, Vector2i] = {}
var _flip_ripples: Dictionary[Vector2i, float] = {}
var _ghost_route: Array[Vector2i] = []
var corrupted_visual: bool = false
var _anim_time: float = 0.0


func _process(delta: float) -> void:
	_anim_time += delta
	var to_erase: Array[Vector2i] = []
	for cell: Vector2i in _flip_ripples.keys():
		var t: float = float(_flip_ripples[cell]) - delta * 2.8
		if t <= 0.0:
			to_erase.append(cell)
		else:
			_flip_ripples[cell] = t
	for cell: Vector2i in to_erase:
		_flip_ripples.erase(cell)
	queue_redraw()


func clear_grid() -> void:
	_charged_cells.clear()
	_zone_tiles.clear()
	_push_dirs.clear()
	_flip_ripples.clear()
	_ghost_route.clear()
	queue_redraw()


func is_in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < grid_size.x and cell.y < grid_size.y


func grid_to_local(cell: Vector2i) -> Vector2:
	return Vector2(
		(float(cell.x) + 0.5) * float(cell_size),
		(float(cell.y) + 0.5) * float(cell_size)
	)


func local_to_grid(pos: Vector2) -> Vector2i:
	return Vector2i(
		int(floor(pos.x / float(cell_size))),
		int(floor(pos.y / float(cell_size)))
	)


func get_pixel_size() -> Vector2:
	return Vector2(float(grid_size.x * cell_size), float(grid_size.y * cell_size))


func is_charged(cell: Vector2i) -> bool:
	return _charged_cells.get(cell, false)


func set_charged(cell: Vector2i, charged: bool) -> void:
	if not is_in_bounds(cell):
		return
	if charged:
		_charged_cells[cell] = true
	else:
		_charged_cells.erase(cell)
	_flip_ripples[cell] = 1.0
	queue_redraw()


func toggle_cell(cell: Vector2i) -> bool:
	var next_state: bool = not is_charged(cell)
	set_charged(cell, next_state)
	cell_toggled.emit(cell, next_state)
	return next_state


func get_zone(cell: Vector2i) -> ZoneType:
	var raw_zone: int = _zone_tiles.get(cell, ZoneType.NONE)
	return raw_zone as ZoneType


func set_zone(cell: Vector2i, zone: ZoneType, push_dir: Vector2i = Vector2i.RIGHT) -> void:
	if not is_in_bounds(cell):
		return
	if zone == ZoneType.NONE:
		_zone_tiles.erase(cell)
		_push_dirs.erase(cell)
	else:
		_zone_tiles[cell] = int(zone)
		if zone == ZoneType.PUSH:
			_push_dirs[cell] = push_dir
	queue_redraw()


func get_push_dir(cell: Vector2i) -> Vector2i:
	return _push_dirs.get(cell, Vector2i.RIGHT)


func set_ghost_route(cells: Array[Vector2i]) -> void:
	_ghost_route = cells.duplicate()
	queue_redraw()


## Advances one Langton's-ant step from `pos` facing cardinal `dir`.
func step_ant(pos: Vector2i, dir: Vector2i) -> Dictionary:
	var charged: bool = is_charged(pos)
	var next_dir: Vector2i = Vector2i(dir.y, -dir.x) if charged else Vector2i(-dir.y, dir.x)
	toggle_cell(pos)
	return {
		"pos": pos + next_dir,
		"dir": next_dir,
	}


## Mathematically exact inverse of step_ant() for Rewind Run.
func step_ant_reverse(pos: Vector2i, dir: Vector2i) -> Dictionary:
	var prev_pos: Vector2i = pos - dir
	var restored_state: bool = toggle_cell(prev_pos)
	var prev_dir: Vector2i = Vector2i(-dir.y, dir.x) if restored_state else Vector2i(dir.y, -dir.x)
	return {
		"pos": prev_pos,
		"dir": prev_dir,
	}


## Non-mutating prediction of `steps` future cells following the Langton's-ant rule.
func predict_path(start_pos: Vector2i, start_dir: Vector2i, steps: int) -> Array[Vector2i]:
	var sim_charged: Dictionary[Vector2i, bool] = _charged_cells.duplicate()
	var path: Array[Vector2i] = [start_pos]
	var cur_pos: Vector2i = start_pos
	var cur_dir: Vector2i = start_dir

	for i: int in range(steps):
		if not is_in_bounds(cur_pos):
			break
		var charged: bool = sim_charged.get(cur_pos, false)
		cur_dir = Vector2i(cur_dir.y, -cur_dir.x) if charged else Vector2i(-cur_dir.y, cur_dir.x)
		if charged:
			sim_charged.erase(cur_pos)
		else:
			sim_charged[cur_pos] = true
		cur_pos += cur_dir
		path.append(cur_pos)
		if not is_in_bounds(cur_pos):
			break

	return path


func _draw() -> void:
	var total_sz: Vector2 = get_pixel_size()
	# Outer 2.5D bevel arena shadow & border
	draw_rect(Rect2(Vector2(-8, -6), total_sz + Vector2(16, 16)), Color(0.02, 0.04, 0.08, 0.85))
	draw_rect(Rect2(Vector2(-3, -3), total_sz + Vector2(6, 6)), Color(0.18, 0.45, 0.88, 0.45), false, 2.5)

	for gy: int in range(grid_size.y):
		for gx: int in range(grid_size.x):
			var cell := Vector2i(gx, gy)
			var tl := Vector2(float(gx * cell_size), float(gy * cell_size))
			var inner := Rect2(tl + Vector2(2, 2), Vector2(float(cell_size - 4), float(cell_size - 4)))
			var charged: bool = is_charged(cell)

			# Base cell fill + 2.5D bevel
			if charged:
				draw_rect(inner, Palette.CELL_CHARGED_TEAL.darkened(0.28))
				draw_rect(inner.grow(-4.0), Palette.CELL_CHARGED_TEAL.lightened(0.08))
				draw_rect(inner, Color("5eead4"), false, 1.5)
			else:
				draw_rect(inner, Palette.CELL_DARK)
				draw_rect(inner, Color(0.16, 0.24, 0.38, 0.55), false, 1.0)

			# Zone tile overlay
			var zone: ZoneType = get_zone(cell)
			if zone != ZoneType.NONE:
				_draw_zone_cell(inner, cell, zone)

			# Flip ripple pulse
			if _flip_ripples.has(cell):
				var rt: float = float(_flip_ripples[cell])
				var center: Vector2 = tl + Vector2(float(cell_size) * 0.5, float(cell_size) * 0.5)
				draw_arc(center, float(cell_size) * (0.25 + (1.0 - rt) * 0.45), 0.0, TAU, 20, Color(0.38, 0.92, 0.84, rt), 2.5)

	# Ghost Route Dotted Cobalt Line
	if _ghost_route.size() >= 2:
		for i: int in range(_ghost_route.size() - 1):
			var a: Vector2 = grid_to_local(_ghost_route[i])
			var b: Vector2 = grid_to_local(_ghost_route[i + 1])
			var fade: float = clampf(1.0 - (float(i) / float(maxi(1, _ghost_route.size()))) * 0.65, 0.25, 1.0)
			var col := Color(Palette.GHOST_ROUTE_COBALT.r, Palette.GHOST_ROUTE_COBALT.g, Palette.GHOST_ROUTE_COBALT.b, fade)
			draw_dashed_line(a, b, col, 3.0, 6.0)
			draw_circle(b, 4.0, Color(0.58, 0.78, 1.0, fade))


func _draw_zone_cell(rect: Rect2, cell: Vector2i, zone: ZoneType) -> void:
	var c: Vector2 = rect.get_center()
	match zone:
		ZoneType.LANE:
			draw_rect(rect, Color(Palette.ZONE_LANE_GREY, 0.25))
			for s: int in range(-1, 3):
				var sx: float = rect.position.x + float(s) * 14.0 + 10.0
				draw_line(
					Vector2(clampf(sx, rect.position.x, rect.end.x), rect.position.y + 4.0),
					Vector2(clampf(sx + 10.0, rect.position.x, rect.end.x), rect.end.y - 4.0),
					Color(Palette.ZONE_LANE_GREY, 0.65),
					2.0
				)
		ZoneType.RUSH:
			draw_rect(rect, Color(Palette.ZONE_RUSH_GREEN, 0.22))
			var shift: float = fposmod(_anim_time * 24.0, 14.0) - 7.0
			for k: int in [-1, 0, 1]:
				var cy: float = clampf(c.y + float(k) * 12.0 + shift * 0.4, rect.position.y + 8.0, rect.end.y - 6.0)
				draw_polyline(PackedVector2Array([
					Vector2(c.x - 10.0, cy + 5.0),
					Vector2(c.x, cy - 4.0),
					Vector2(c.x + 10.0, cy + 5.0),
				]), Palette.ZONE_RUSH_GREEN, 2.2)
		ZoneType.PUSH:
			draw_rect(rect, Color(Palette.ZONE_PUSH_PURPLE, 0.24))
			var pdir: Vector2 = Vector2(get_push_dir(cell)).normalized()
			var tip: Vector2 = c + pdir * 13.0
			var tail: Vector2 = c - pdir * 11.0
			var perp := Vector2(-pdir.y, pdir.x)
			draw_line(tail, tip, Palette.ZONE_PUSH_PURPLE, 2.6)
			draw_line(tip, tip - pdir * 7.0 + perp * 6.0, Palette.ZONE_PUSH_PURPLE, 2.4)
			draw_line(tip, tip - pdir * 7.0 - perp * 6.0, Palette.ZONE_PUSH_PURPLE, 2.4)
		ZoneType.MIRROR:
			draw_rect(rect, Color(Palette.ZONE_MIRROR_MAGENTA, 0.18))
			draw_rect(rect.grow(-3.0), Palette.ZONE_MIRROR_MAGENTA, false, 2.2)
			draw_polyline(PackedVector2Array([
				Vector2(c.x, c.y - 11.0),
				Vector2(c.x + 11.0, c.y),
				Vector2(c.x, c.y + 11.0),
				Vector2(c.x - 11.0, c.y),
				Vector2(c.x, c.y - 11.0),
			]), Color("f472b6"), 1.8)

	if corrupted_visual and int(_anim_time * 18.0 + float(cell.x + cell.y)) % 7 == 0:
		draw_rect(rect, Color(0.95, 0.25, 0.55, 0.28), false, 2.0)
