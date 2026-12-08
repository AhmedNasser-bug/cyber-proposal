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
	WALL,
}

@export var grid_size: Vector2i = Vector2i(14, 9)
@export var cell_size: int = 56
@export var allow_click_toggle: bool = false
@export var show_turn_hints: bool = false

var _charged_cells: Dictionary[Vector2i, bool] = {}
var _zone_tiles: Dictionary[Vector2i, int] = {}
var _push_dirs: Dictionary[Vector2i, Vector2i] = {}
var _flip_ripples: Dictionary[Vector2i, float] = {}
var _ghost_route: Array[Vector2i] = []
var _ghost_crash_cell: Vector2i = Vector2i(-1, -1)
var _ghost_locked_exit: bool = false
var _ghost_coin_hits: Array[Vector2i] = []
var hover_cell: Vector2i = Vector2i(-1, -1)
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
	_ghost_crash_cell = Vector2i(-1, -1)
	_ghost_locked_exit = false
	_ghost_coin_hits.clear()
	hover_cell = Vector2i(-1, -1)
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
	_ghost_crash_cell = Vector2i(-1, -1)
	_ghost_locked_exit = false
	_ghost_coin_hits.clear()
	queue_redraw()


func set_ghost_route_info(info: Dictionary) -> void:
	var raw_path: Variant = info.get("path", [])
	_ghost_route.clear()
	if raw_path is Array:
		for c: Variant in raw_path:
			if c is Vector2i:
				_ghost_route.append(c)
	_ghost_crash_cell = info.get("crash_cell", Vector2i(-1, -1))
	_ghost_locked_exit = bool(info.get("reached_exit", false))
	_ghost_coin_hits.clear()
	var raw_coins: Variant = info.get("coin_hits", [])
	if raw_coins is Array:
		for cc: Variant in raw_coins:
			if cc is Vector2i:
				_ghost_coin_hits.append(cc)
	queue_redraw()


## Collision-aware tactical prediction returning path, crash_cell, reached_exit, and coin_hits.
func predict_route_info(
	start_pos: Vector2i,
	start_dir: Vector2i,
	steps: int,
	hazards: Array[Vector2i] = [],
	exit_cell: Vector2i = Vector2i(-1, -1),
	coins: Array[Vector2i] = []
) -> Dictionary:
	var sim_charged: Dictionary[Vector2i, bool] = _charged_cells.duplicate()
	var path: Array[Vector2i] = [start_pos]
	var cur_pos: Vector2i = start_pos
	var cur_dir: Vector2i = start_dir
	var crash_cell := Vector2i(-1, -1)
	var crash_step: int = -1
	var reached_exit: bool = false
	var coin_hits: Array[Vector2i] = []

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
		if not is_in_bounds(cur_pos) or get_zone(cur_pos) == ZoneType.WALL or hazards.has(cur_pos):
			if is_in_bounds(cur_pos):
				path.append(cur_pos)
				crash_cell = cur_pos
			else:
				crash_cell = path[path.size() - 1]
			crash_step = i + 1
			break
		path.append(cur_pos)
		if coins.has(cur_pos) and not coin_hits.has(cur_pos):
			coin_hits.append(cur_pos)
		if exit_cell != Vector2i(-1, -1) and cur_pos == exit_cell:
			reached_exit = true
			break

	return {
		"path": path,
		"crash_cell": crash_cell,
		"crash_step": crash_step,
		"reached_exit": reached_exit,
		"coin_hits": coin_hits,
	}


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

			# Base cell fill + 2.5D bevel + flip bounce
			var draw_rect_box: Rect2 = inner
			if _flip_ripples.has(cell):
				var bounce: float = sin(float(_flip_ripples[cell]) * PI) * 2.5
				draw_rect_box = inner.grow(-bounce)

			if charged:
				draw_rect(draw_rect_box, Palette.CELL_CHARGED_TEAL.darkened(0.28))
				draw_rect(draw_rect_box.grow(-4.0), Palette.CELL_CHARGED_TEAL.lightened(0.08))
				draw_rect(draw_rect_box, Color("5eead4"), false, 1.5)
			else:
				draw_rect(draw_rect_box, Palette.CELL_DARK)
				draw_rect(draw_rect_box, Color(0.16, 0.24, 0.38, 0.55), false, 1.0)

			# Subtle geometric CW / CCW Langton turn cue when enabled
			if show_turn_hints and get_zone(cell) != ZoneType.WALL:
				var tc: Vector2 = draw_rect_box.get_center()
				var tr: float = float(cell_size) * 0.22
				if charged:
					# CCW turn left
					draw_arc(tc, tr, 0.3, PI * 1.45, 10, Color(0.8, 0.98, 0.94, 0.34), 1.6)
					var arrow_p: Vector2 = tc + Vector2(cos(0.3), sin(0.3)) * tr
					draw_circle(arrow_p, 2.2, Color(0.8, 0.98, 0.94, 0.48))
				else:
					# CW turn right
					draw_arc(tc, tr, -PI * 0.45, PI * 0.7, 10, Color(0.58, 0.72, 0.9, 0.26), 1.5)
					var arrow_p2: Vector2 = tc + Vector2(cos(PI * 0.7), sin(PI * 0.7)) * tr
					draw_circle(arrow_p2, 2.1, Color(0.58, 0.72, 0.9, 0.4))

			# Zone tile overlay
			var zone: ZoneType = get_zone(cell)
			if zone != ZoneType.NONE:
				_draw_zone_cell(draw_rect_box, cell, zone)

			if allow_click_toggle and cell == hover_cell and zone != ZoneType.WALL:
				draw_rect(inner.grow(1.0), Color("38bdf8"), false, 2.2)

			# Flip ripple pulse
			if _flip_ripples.has(cell):
				var rt: float = float(_flip_ripples[cell])
				var center: Vector2 = tl + Vector2(float(cell_size) * 0.5, float(cell_size) * 0.5)
				draw_arc(center, float(cell_size) * (0.25 + (1.0 - rt) * 0.45), 0.0, TAU, 20, Color(0.38, 0.92, 0.84, rt), 2.5)

	# Coin interception golden rings
	for ch_cell: Vector2i in _ghost_coin_hits:
		var ch_pos: Vector2 = grid_to_local(ch_cell)
		draw_arc(ch_pos, float(cell_size) * 0.36, 0.0, TAU, 20, Color("facc15"), 2.2)

	# Ghost Route Dotted Line
	if _ghost_route.size() >= 2:
		var base_line_col: Color = Color("34d399") if _ghost_locked_exit else Palette.GHOST_ROUTE_COBALT
		for i: int in range(_ghost_route.size() - 1):
			var a: Vector2 = grid_to_local(_ghost_route[i])
			var b: Vector2 = grid_to_local(_ghost_route[i + 1])
			var fade: float = clampf(1.0 - (float(i) / float(maxi(1, _ghost_route.size()))) * 0.65, 0.28, 1.0)
			var is_crash_seg: bool = _ghost_crash_cell != Vector2i(-1, -1) and i == _ghost_route.size() - 2
			var col: Color = Color("f87171") if is_crash_seg else Color(base_line_col.r, base_line_col.g, base_line_col.b, fade)
			draw_dashed_line(a, b, col, 3.2, 6.0)
			draw_circle(b, 4.0, Color("f87171") if is_crash_seg else Color(base_line_col.r, base_line_col.g, base_line_col.b, fade))

	if _ghost_crash_cell != Vector2i(-1, -1) and is_in_bounds(_ghost_crash_cell):
		var xp: Vector2 = grid_to_local(_ghost_crash_cell)
		var pulse_x: float = 0.72 + 0.28 * sin(_anim_time * 12.0)
		var xc := Color(0.98, 0.25, 0.32, pulse_x)
		draw_circle(xp, 16.0, Color(0.95, 0.15, 0.2, 0.22))
		draw_line(xp + Vector2(-9, -9), xp + Vector2(9, 9), xc, 3.2)
		draw_line(xp + Vector2(9, -9), xp + Vector2(-9, 9), xc, 3.2)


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
			# Omnidirectional pulsing concentric speed diamonds (avoids misleading UP arrow affordance)
			draw_rect(rect, Color(Palette.ZONE_RUSH_GREEN, 0.24))
			var pulse_phase: float = fposmod(_anim_time * 1.4, 1.0)
			for ring_i: int in [0, 1]:
				var t: float = fposmod(pulse_phase + float(ring_i) * 0.5, 1.0)
				var rad: float = 5.0 + t * 14.0
				var rc := Color(Palette.ZONE_RUSH_GREEN.r, Palette.ZONE_RUSH_GREEN.g, Palette.ZONE_RUSH_GREEN.b, 1.0 - t * 0.75)
				draw_polyline(PackedVector2Array([
					Vector2(c.x, c.y - rad),
					Vector2(c.x + rad, c.y),
					Vector2(c.x, c.y + rad),
					Vector2(c.x - rad, c.y),
					Vector2(c.x, c.y - rad),
				]), rc, 2.2)
			draw_circle(c, 3.2, Palette.ZONE_RUSH_GREEN)
		ZoneType.PUSH:
			draw_rect(rect, Color(Palette.ZONE_PUSH_PURPLE, 0.24))
			var pdir: Vector2 = Vector2(get_push_dir(cell)).normalized()
			var anim_off: Vector2 = pdir * (fposmod(_anim_time * 18.0, 10.0) - 5.0)
			var tip: Vector2 = c + pdir * 12.0 + anim_off * 0.5
			var tail: Vector2 = c - pdir * 11.0 + anim_off * 0.5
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
		ZoneType.WALL:
			draw_rect(rect, Color("1e293b"))
			draw_rect(rect.grow(-4.0), Color("334155"))
			draw_rect(rect, Color("64748b"), false, 2.0)
			draw_line(rect.position + Vector2(6, 6), rect.end - Vector2(6, 6), Color("475569"), 2.0)
			draw_line(Vector2(rect.end.x - 6, rect.position.y + 6), Vector2(rect.position.x + 6, rect.end.y - 6), Color("475569"), 2.0)

	if corrupted_visual and int(_anim_time * 18.0 + float(cell.x + cell.y)) % 7 == 0:
		draw_rect(rect, Color(0.95, 0.25, 0.55, 0.28), false, 2.0)
