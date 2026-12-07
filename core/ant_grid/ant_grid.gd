class_name AntGrid
extends Node2D
## Shared Langton's-ant rule grid and zone tile container.
## Reused by Autopilot Route, Ripple Fire, Color Code, and Rewind Run.
##
## Rule:
## - Dark (uncharged) cell -> turn right, flip to charged (teal)
## - Teal (charged) cell -> turn left, flip to dark (uncharged)

enum ZoneType {
	NONE,
	LANE,
	RUSH,
	PUSH,
	MIRROR,
}

@export var grid_size: Vector2i = Vector2i(16, 10)
@export var cell_size: int = 48

var _charged_cells: Dictionary[Vector2i, bool] = {}
var _zone_tiles: Dictionary[Vector2i, int] = {}


func is_in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < grid_size.x and cell.y < grid_size.y


func is_charged(cell: Vector2i) -> bool:
	return _charged_cells.get(cell, false)


func set_charged(cell: Vector2i, charged: bool) -> void:
	if charged:
		_charged_cells[cell] = true
	else:
		_charged_cells.erase(cell)


func toggle_cell(cell: Vector2i) -> bool:
	var next_state: bool = not is_charged(cell)
	set_charged(cell, next_state)
	return next_state


func get_zone(cell: Vector2i) -> ZoneType:
	var raw_zone: int = _zone_tiles.get(cell, ZoneType.NONE)
	return raw_zone as ZoneType


func set_zone(cell: Vector2i, zone: ZoneType) -> void:
	if zone == ZoneType.NONE:
		_zone_tiles.erase(cell)
	else:
		_zone_tiles[cell] = int(zone)


## Advances one Langton's-ant step from `pos` facing cardinal `dir`.
## Returns {"pos": Vector2i, "dir": Vector2i}.
## TODO(shared-kit): Integrate zone tile modifiers and emit visual redraw hooks.
func step_ant(pos: Vector2i, dir: Vector2i) -> Dictionary:
	var charged: bool = is_charged(pos)
	var next_dir: Vector2i = Vector2i(dir.y, -dir.x) if charged else Vector2i(-dir.y, dir.x)
	toggle_cell(pos)
	return {
		"pos": pos + next_dir,
		"dir": next_dir,
	}


## Reverses one Langton's-ant step for Rewind Run.
## Returns {"pos": Vector2i, "dir": Vector2i}.
## TODO(shared-kit): Verify exact inverse order with Rewind Run history stack.
func step_ant_reverse(pos: Vector2i, dir: Vector2i) -> Dictionary:
	var prev_pos: Vector2i = pos - dir
	var was_flipped_state: bool = toggle_cell(prev_pos)
	var prev_dir: Vector2i = Vector2i(dir.y, -dir.x) if was_flipped_state else Vector2i(-dir.y, dir.x)
	return {
		"pos": prev_pos,
		"dir": prev_dir,
	}
