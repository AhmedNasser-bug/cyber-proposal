class_name ArenaGenerator
extends Node2D
## Data-driven, Easily Expandable Streaming Archipelago Arena Generator.
## Loads modular sectors & calm eye-comfortable biome palettes from data/arena_sectors.json.
## Features windowed bidirectional streaming, crumble recovery, solid island floor queries, and radar telemetry.

signal chunk_crumbled(chunk_index: int)

const SECTORS_JSON_PATH: String = "res://data/arena_sectors.json"
const DEFAULT_CHUNK_WIDTH: float = 880.0
const SAFE_SPAWN_Y: float = 352.0
const KEEP_AHEAD_PX: float = 1760.0
const KEEP_BEHIND_PX: float = 2800.0
const FALL_DEATH_Y: float = 580.0
const REDRAW_FPS: float = 20.0

var CHUNK_WIDTH: float = DEFAULT_CHUNK_WIDTH
var chunks: Dictionary[int, Dictionary] = {}
var next_chunk_index: int = -1
var min_chunk_index: int = -1
var min_active_chunk: int = -1
var crystal_zone_chance: float = 0.28
var jump_pad_boost: float = 1.0

var _biomes: Array[Dictionary] = []
var _templates: Array[Dictionary] = []
var _data_loaded: bool = false
var _jump_pads: Array[Dictionary] = []
var _crumble_fx_time: float = 0.0
var _draw_accum: float = 0.0


func _ready() -> void:
	_ensure_loaded()


func reload_sectors_json() -> bool:
	_data_loaded = false
	_ensure_loaded()
	return not _templates.is_empty()


func _ensure_loaded() -> void:
	if _data_loaded:
		return
	_data_loaded = true
	_biomes.clear()
	_templates.clear()

	if FileAccess.file_exists(SECTORS_JSON_PATH):
		var raw: String = FileAccess.get_file_as_string(SECTORS_JSON_PATH)
		var parsed: Variant = JSON.parse_string(raw)
		if parsed is Dictionary:
			var d := parsed as Dictionary
			CHUNK_WIDTH = maxf(320.0, float(d.get("sector_width", DEFAULT_CHUNK_WIDTH)))
			for b_item: Variant in d.get("biomes", []):
				if b_item is Dictionary:
					_biomes.append((b_item as Dictionary).duplicate(true))
			for t_item: Variant in d.get("templates", []):
				if t_item is Dictionary:
					register_sector_template(t_item as Dictionary)
		else:
			push_warning("ArenaGenerator: malformed JSON in %s; using fallback template" % SECTORS_JSON_PATH)

	if _biomes.is_empty():
		_biomes.append({
			"id": "midnight_slate",
			"name": "Cairo Skyline Deck",
			"bg_top": "#0b1324",
			"bg_bottom": "#132038",
			"rock": "#1f2e47",
			"brick": "#2c3f60",
			"cap": "#eaf7ff",
			"trim": "#22d3ee",
		})
	if _templates.is_empty():
		_templates.append({
			"id": "fallback_colosseum",
			"islands": [{"x": 30.0, "y": 392.0, "w": 800.0, "h": 46.0, "crystal": false}],
			"ledges": [{"x": 75.0, "y": 310.0, "w": 225.0}, {"x": 570.0, "y": 310.0, "w": 225.0}],
			"jump_pads": [{"x": 140.0, "y": 392.0}, {"x": 730.0, "y": 392.0}],
			"enemy_spawns": [{"x": 240.0, "y": 374.0}, {"x": 640.0, "y": 374.0}],
			"tower_anchors": [{"x": 640.0, "y": 392.0, "high_yield": false}],
		})


## Registers or updates a validated sector template at runtime for easy expansion.
func register_sector_template(template_dict: Dictionary) -> bool:
	_ensure_loaded()
	if template_dict.is_empty() or not template_dict.has("islands"):
		return false
	var raw_islands: Variant = template_dict.get("islands", [])
	if not (raw_islands is Array) or (raw_islands as Array).is_empty():
		return false
	var tid: String = str(template_dict.get("id", "custom_%d" % _templates.size()))
	var valid_islands: Array[Dictionary] = []
	for isl: Variant in raw_islands:
		if isl is Dictionary:
			var d := isl as Dictionary
			if float(d.get("w", 0.0)) >= 48.0 and float(d.get("h", 0.0)) >= 16.0:
				valid_islands.append(d.duplicate(true))
	if valid_islands.is_empty():
		return false

	var clean: Dictionary = template_dict.duplicate(true)
	clean["id"] = tid
	clean["islands"] = valid_islands
	for i: int in range(_templates.size()):
		if str(_templates[i].get("id", "")) == tid:
			_templates[i] = clean
			return true
	_templates.append(clean)
	return true


func get_template_count() -> int:
	_ensure_loaded()
	return _templates.size()


func get_active_biome(chunk_idx: int) -> Dictionary:
	_ensure_loaded()
	var b_idx: int = posmod(int(floor(float(chunk_idx) / 2.0)), _biomes.size())
	return _biomes[b_idx]


func reset_arena(crystal_chance: float = 0.28, pad_boost: float = 1.0) -> void:
	_ensure_loaded()
	for k: int in chunks.keys():
		var c: Dictionary = chunks[k]
		var root: Node2D = c.get("root", null)
		if root != null and is_instance_valid(root):
			root.queue_free()
	chunks.clear()
	_jump_pads.clear()
	crystal_zone_chance = crystal_chance
	jump_pad_boost = pad_boost
	min_chunk_index = -1
	next_chunk_index = 3
	min_active_chunk = -1

	for i: int in range(-1, 3):
		_spawn_chunk(i)
	queue_redraw()


## Windowed bidirectional streaming: spawns missing chunks around player in both directions & recovers crumbling on return.
func update_streaming(player_x: float, delta: float) -> void:
	_crumble_fx_time += delta
	var topology_changed: bool = false

	var left_idx: int = int(floor((player_x - KEEP_AHEAD_PX) / CHUNK_WIDTH)) - 1
	var right_idx: int = int(floor((player_x + KEEP_AHEAD_PX) / CHUNK_WIDTH)) + 1
	for idx: int in range(left_idx, right_idx + 1):
		if not chunks.has(idx):
			_spawn_chunk(idx)
			topology_changed = true
	min_chunk_index = mini(min_chunk_index, left_idx)
	next_chunk_index = maxi(next_chunk_index, right_idx + 1)

	var to_remove: Array[int] = []
	for idx: int in chunks.keys():
		var c: Dictionary = chunks[idx]
		var root: Node2D = c.get("root", null)
		var chunk_mid_x: float = float(c.get("ox", 0.0)) + CHUNK_WIDTH * 0.5
		if absf(chunk_mid_x - player_x) > (KEEP_BEHIND_PX + CHUNK_WIDTH) and chunks.size() > 5 and idx != 0:
			if not bool(c.get("crumbling", false)):
				c["crumbling"] = true
				c["crumble_timer"] = 2.4
			c["crumble_timer"] = float(c.get("crumble_timer", 0.0)) - delta
			if root != null:
				root.visible = int(floor(_crumble_fx_time * 12.0)) % 2 == 0
			if float(c.get("crumble_timer", 0.0)) <= 0.0:
				to_remove.append(idx)
		elif bool(c.get("crumbling", false)):
			c["crumbling"] = false
			c["crumble_timer"] = 0.0
			if root != null:
				root.visible = true

	for idx: int in to_remove:
		_remove_chunk(idx)
		topology_changed = true

	_draw_accum += delta
	if topology_changed or _draw_accum >= (1.0 / REDRAW_FPS):
		_draw_accum = fmod(_draw_accum, 1.0 / REDRAW_FPS)
		queue_redraw()


func _remove_chunk(idx: int) -> void:
	if not chunks.has(idx):
		return
	var c: Dictionary = chunks[idx]
	var root: Node2D = c.get("root", null)
	if root != null and is_instance_valid(root):
		root.queue_free()
	chunks.erase(idx)
	_jump_pads = _jump_pads.filter(func(p: Dictionary) -> bool: return int(p.get("chunk", -999)) != idx)
	if not chunks.is_empty():
		var sorted_keys: Array = chunks.keys()
		sorted_keys.sort()
		min_active_chunk = int(sorted_keys[0])
	chunk_crumbled.emit(idx)


func _spawn_chunk(chunk_idx: int) -> void:
	_ensure_loaded()
	var ox: float = float(chunk_idx) * CHUNK_WIDTH
	var root := Node2D.new()
	root.name = "Chunk_%d" % chunk_idx
	add_child(root)

	var template_idx: int = 0 if chunk_idx == 0 else posmod(abs(chunk_idx) * 3 + randi() % maxi(1, _templates.size() - 1), _templates.size())
	if chunk_idx != 0 and _templates.size() > 1 and template_idx == 0 and abs(chunk_idx) % 2 == 1:
		template_idx = posmod(abs(chunk_idx), _templates.size())
	var tpl: Dictionary = _templates[template_idx]
	var is_crystal_zone: bool = chunk_idx != 0 and (abs(chunk_idx) % 3 == 2 or randf() < crystal_zone_chance)

	var islands: Array[Dictionary] = []
	var ledges: Array[Dictionary] = []
	var enemy_spawns: Array[Vector2] = []
	var tower_anchors: Array[Dictionary] = []

	for isl_raw: Variant in tpl.get("islands", []):
		if isl_raw is Dictionary:
			var d := isl_raw as Dictionary
			var rect := Rect2(ox + float(d.get("x", 24.0)), float(d.get("y", 286.0)), float(d.get("w", 240.0)), float(d.get("h", 40.0)))
			var cryst: bool = bool(d.get("crystal", false)) or (is_crystal_zone and islands.is_empty())
			islands.append({"rect": rect, "wall": true, "crystal": cryst})

	for ldg_raw: Variant in tpl.get("ledges", []):
		if ldg_raw is Dictionary:
			var d := ldg_raw as Dictionary
			var lw: float = float(d.get("w", 150.0))
			if lw > 12.0:
				ledges.append({"rect": Rect2(ox + float(d.get("x", 80.0)), float(d.get("y", 224.0)), lw, 8.0)})

	for jp_raw: Variant in tpl.get("jump_pads", []):
		if jp_raw is Dictionary:
			var d := jp_raw as Dictionary
			_add_jump_pad(ox + float(d.get("x", 120.0)), float(d.get("y", 286.0)), chunk_idx)

	for sp_raw: Variant in tpl.get("enemy_spawns", []):
		if sp_raw is Dictionary:
			var d := sp_raw as Dictionary
			enemy_spawns.append(Vector2(ox + float(d.get("x", 180.0)), float(d.get("y", 268.0))))

	for ta_raw: Variant in tpl.get("tower_anchors", []):
		if ta_raw is Dictionary:
			var d := ta_raw as Dictionary
			var anch_y: float = maxf(280.0, float(d.get("y", 392.0)))
			tower_anchors.append({
				"pos": Vector2(ox + float(d.get("x", 450.0)), anch_y),
				"high_yield": bool(d.get("high_yield", false)) or is_crystal_zone,
				"chunk": chunk_idx,
			})

	# Procedural high-altitude Sky Archipelago Tiers for vertical Archery escalation!
	var sky_spawns: Array[Vector2] = []
	var sky_tier_1_x: float = ox + 170.0 + float(posmod(chunk_idx * 97, 140))
	var sky_tier_2_x: float = ox + 510.0 + float(posmod(chunk_idx * 61, 130))
	ledges.append({"rect": Rect2(sky_tier_1_x, 156.0, 175.0, 8.0), "sky": true})
	ledges.append({"rect": Rect2(sky_tier_2_x, 72.0, 165.0, 8.0), "sky": true})
	ledges.append({"rect": Rect2(ox + 335.0, -18.0, 195.0, 8.0), "sky": true})
	_add_jump_pad(sky_tier_1_x + 88.0, 156.0, chunk_idx)
	_add_jump_pad(sky_tier_2_x + 82.0, 72.0, chunk_idx)
	sky_spawns.append(Vector2(sky_tier_1_x + 88.0, 140.0))
	sky_spawns.append(Vector2(sky_tier_2_x + 82.0, 56.0))
	sky_spawns.append(Vector2(ox + 432.0, -34.0))

	for isl: Dictionary in islands:
		_create_static_box(root, isl["rect"] as Rect2, false)
	for ldg: Dictionary in ledges:
		_create_static_box(root, ldg["rect"] as Rect2, true)

	chunks[chunk_idx] = {
		"index": chunk_idx,
		"root": root,
		"ox": ox,
		"biome": get_active_biome(chunk_idx),
		"islands": islands,
		"ledges": ledges,
		"enemy_spawns": enemy_spawns,
		"sky_spawns": sky_spawns,
		"tower_anchors": tower_anchors,
		"crystal_zone": is_crystal_zone,
		"crumbling": false,
		"crumble_timer": 0.0,
	}


func get_east_tier(world_x: float) -> int:
	return maxi(0, int(floor(maxf(0.0, world_x) / maxf(1.0, CHUNK_WIDTH))))


func get_altitude_tier(world_y: float) -> int:
	if world_y < 95.0:
		return 2
	if world_y < 220.0:
		return 1
	return 0


func get_all_sky_spawns() -> Array[Vector2]:
	var result: Array[Vector2] = []
	for idx: int in chunks.keys():
		var c: Dictionary = chunks[idx]
		if bool(c.get("crumbling", false)):
			continue
		for sp: Vector2 in c.get("sky_spawns", []):
			result.append(sp)
	return result


func get_weapon_pod_anchors() -> Array[Vector2]:
	var result: Array[Vector2] = []
	for idx: int in chunks.keys():
		var c: Dictionary = chunks[idx]
		if bool(c.get("crumbling", false)):
			continue
		for isl: Dictionary in c.get("islands", []):
			var r: Rect2 = isl["rect"] as Rect2
			result.append(Vector2(r.position.x + r.size.x * 0.5, r.position.y - 24.0))
		for sp: Vector2 in c.get("sky_spawns", []):
			result.append(sp - Vector2(0.0, 10.0))
	return result


func _create_static_box(parent: Node2D, rect: Rect2, one_way: bool) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape_node := CollisionShape2D.new()
	var rect_shape := RectangleShape2D.new()
	rect_shape.size = rect.size
	shape_node.shape = rect_shape
	shape_node.position = rect.position + rect.size * 0.5
	shape_node.one_way_collision = one_way
	shape_node.one_way_collision_margin = 5.0
	body.add_child(shape_node)
	parent.add_child(body)


func _add_jump_pad(x_pos: float, floor_y: float, chunk_idx: int) -> void:
	_jump_pads.append({
		"pos": Vector2(x_pos, floor_y),
		"chunk": chunk_idx,
	})


## Returns upward launch impulse when hero steps on a green jump vent.
func check_jump_pad(world_pos: Vector2) -> float:
	for p: Dictionary in _jump_pads:
		var pos: Vector2 = p["pos"] as Vector2
		if absf(world_pos.x - pos.x) <= 18.0 and absf(world_pos.y - pos.y) <= 14.0:
			return -540.0 * jump_pad_boost
	return 0.0


## Detects vertical cliff-face impact below the walkable lip for Brawlhalla Wall-Splat & ricochet!
func check_wall_hit(pos: Vector2, half_w: float = 8.0) -> int:
	for idx: int in chunks.keys():
		var c: Dictionary = chunks[idx]
		var ox: float = float(c.get("ox", 0.0))
		if pos.x < ox - 120.0 or pos.x > ox + CHUNK_WIDTH + 120.0:
			continue
		for isl: Dictionary in c.get("islands", []):
			var r: Rect2 = isl["rect"] as Rect2
			if pos.y >= r.position.y + 4.0 and pos.y <= r.end.y - 2.0:
				if pos.x + half_w >= r.position.x and pos.x - half_w <= r.position.x + 12.0:
					return -1
				if pos.x - half_w <= r.end.x and pos.x + half_w >= r.end.x - 12.0:
					return 1
	return 0


## Returns the solid island (and optionally one-way ledge) surface Y if pos is resting/falling onto a top deck, else NAN.
func get_floor_surface_at(pos: Vector2, prev_y: float, include_ledges: bool = false, half_h: float = 0.0) -> float:
	var best_y: float = INF
	var prev_foot: float = prev_y + half_h
	var cur_foot: float = pos.y + half_h
	for idx: int in chunks.keys():
		var c: Dictionary = chunks[idx]
		var ox: float = float(c.get("ox", 0.0))
		if pos.x < ox - 120.0 or pos.x > ox + CHUNK_WIDTH + 120.0:
			continue
		for isl: Dictionary in c.get("islands", []):
			var r: Rect2 = isl["rect"] as Rect2
			if pos.x >= r.position.x - 4.0 and pos.x <= r.end.x + 4.0:
				if prev_foot <= r.position.y + 8.0 and cur_foot >= r.position.y - 2.0 and r.position.y < best_y:
					best_y = r.position.y
		if include_ledges:
			for ldg: Dictionary in c.get("ledges", []):
				var lr: Rect2 = ldg["rect"] as Rect2
				if pos.x >= lr.position.x - 2.0 and pos.x <= lr.end.x + 2.0:
					if prev_foot <= lr.position.y + 8.0 and cur_foot >= lr.position.y - 2.0 and lr.position.y < best_y:
						best_y = lr.position.y
	return best_y if best_y < INF else NAN


## Resolves AABB overlap against solid island rects so enemies cannot sit inside walls or clip through corners.
func resolve_solid_island_collision(pos: Vector2, half_size: Vector2, prev_pos: Vector2) -> Dictionary:
	var p: Vector2 = pos
	var hit_wall: int = 0
	var hit_floor: bool = false
	var hit_ceil: bool = false
	for _pass: int in range(2):
		var moved: bool = false
		for idx: int in chunks.keys():
			var c: Dictionary = chunks[idx]
			var ox: float = float(c.get("ox", 0.0))
			if p.x < ox - 120.0 or p.x > ox + CHUNK_WIDTH + 120.0:
				continue
			for isl: Dictionary in c.get("islands", []):
				var r: Rect2 = isl["rect"] as Rect2
				var actor := Rect2(p - half_size, half_size * 2.0)
				if not actor.intersects(r):
					continue
				var pen_top: float = (p.y + half_size.y) - r.position.y
				var pen_bot: float = r.end.y - (p.y - half_size.y)
				var pen_left: float = (p.x + half_size.x) - r.position.x
				var pen_right: float = r.end.x - (p.x - half_size.x)
				if (prev_pos.y + half_size.y <= r.position.y + 6.0 and pen_top <= pen_left + 8.0 and pen_top <= pen_right + 8.0) or pen_top <= 14.0:
					p.y = r.position.y - half_size.y
					hit_floor = true
					moved = true
				elif minf(pen_left, pen_right) <= pen_bot:
					if pen_left <= pen_right:
						p.x = r.position.x - half_size.x
						hit_wall = -1
					else:
						p.x = r.end.x + half_size.x
						hit_wall = 1
					moved = true
				else:
					p.y = r.end.y + half_size.y
					hit_ceil = true
					moved = true
		if not moved:
			break
	return {"pos": p, "hit_wall": hit_wall, "hit_floor": hit_floor, "hit_ceil": hit_ceil}


## Returns true if there is an island or one-way ledge directly ahead within step-down range.
func has_ground_ahead(pos: Vector2, dir_x: float, look_ahead: float, half_h: float) -> bool:
	var probe_x: float = pos.x + dir_x * look_ahead
	var foot_y: float = pos.y + half_h
	for idx: int in chunks.keys():
		var c: Dictionary = chunks[idx]
		var ox: float = float(c.get("ox", 0.0))
		if probe_x < ox - 120.0 or probe_x > ox + CHUNK_WIDTH + 120.0:
			continue
		for isl: Dictionary in c.get("islands", []):
			var r: Rect2 = isl["rect"] as Rect2
			if probe_x >= r.position.x and probe_x <= r.end.x and r.position.y >= foot_y - 8.0 and r.position.y <= foot_y + 26.0:
				return true
		for ldg: Dictionary in c.get("ledges", []):
			var lr: Rect2 = ldg["rect"] as Rect2
			if probe_x >= lr.position.x and probe_x <= lr.end.x and lr.position.y >= foot_y - 8.0 and lr.position.y <= foot_y + 26.0:
				return true
	return false


## Returns true if a solid island wall blocks the enemy horizontally ahead.
func has_wall_ahead(pos: Vector2, dir_x: float, look_ahead: float, half_size: Vector2) -> bool:
	var probe_rect := Rect2(
		pos.x + dir_x * look_ahead - half_size.x,
		pos.y - half_size.y + 2.0,
		half_size.x * 2.0,
		maxf(4.0, half_size.y * 2.0 - 4.0)
	)
	var px: float = probe_rect.position.x + probe_rect.size.x * 0.5
	for idx: int in chunks.keys():
		var c: Dictionary = chunks[idx]
		var ox: float = float(c.get("ox", 0.0))
		if px < ox - 120.0 or px > ox + CHUNK_WIDTH + 120.0:
			continue
		for isl: Dictionary in c.get("islands", []):
			var r: Rect2 = isl["rect"] as Rect2
			if probe_rect.intersects(r):
				return true
	return false


## Returns true if pos sits underneath any solid island overhang.
func is_under_solid_island(pos: Vector2) -> bool:
	for idx: int in chunks.keys():
		var c: Dictionary = chunks[idx]
		var ox: float = float(c.get("ox", 0.0))
		if pos.x < ox - 120.0 or pos.x > ox + CHUNK_WIDTH + 120.0:
			continue
		for isl: Dictionary in c.get("islands", []):
			var r: Rect2 = isl["rect"] as Rect2
			if pos.x >= r.position.x - 6.0 and pos.x <= r.end.x + 6.0 and pos.y >= r.end.y - 4.0:
				return true
	return false


func get_nearest_safe_spawn(target_x: float) -> Vector2:
	var best_pos := Vector2(260.0, SAFE_SPAWN_Y)
	var best_dist: float = INF
	for idx: int in chunks.keys():
		var c: Dictionary = chunks[idx]
		if bool(c.get("crumbling", false)):
			continue
		for isl: Dictionary in c.get("islands", []):
			var r: Rect2 = isl["rect"] as Rect2
			var top_mid := Vector2(r.position.x + r.size.x * 0.5, r.position.y - 18.0)
			var d: float = absf(top_mid.x - target_x)
			if d < best_dist:
				best_dist = d
				best_pos = top_mid
	return best_pos


func get_all_tower_anchors() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for idx: int in chunks.keys():
		var c: Dictionary = chunks[idx]
		if bool(c.get("crumbling", false)):
			continue
		for a: Dictionary in c.get("tower_anchors", []):
			result.append(a)
	return result


func get_all_enemy_spawns() -> Array[Vector2]:
	var result: Array[Vector2] = []
	for idx: int in chunks.keys():
		var c: Dictionary = chunks[idx]
		if bool(c.get("crumbling", false)):
			continue
		for p: Vector2 in c.get("enemy_spawns", []):
			result.append(p)
	return result


func get_radar_snapshot(center_x: float, half_span: float) -> Dictionary:
	var islands_out: Array[Dictionary] = []
	var ledges_out: Array[Rect2] = []
	var pads_out: Array[Vector2] = []
	for idx: int in chunks.keys():
		var c: Dictionary = chunks[idx]
		var ox: float = float(c.get("ox", 0.0))
		if ox + CHUNK_WIDTH < center_x - half_span or ox > center_x + half_span:
			continue
		var crumb: bool = bool(c.get("crumbling", false))
		for isl: Dictionary in c.get("islands", []):
			islands_out.append({"rect": isl["rect"] as Rect2, "crystal": bool(isl.get("crystal", false)), "crumbling": crumb})
		for ldg: Dictionary in c.get("ledges", []):
			ledges_out.append(ldg["rect"] as Rect2)
	for p: Dictionary in _jump_pads:
		var pp: Vector2 = p["pos"] as Vector2
		if absf(pp.x - center_x) <= half_span:
			pads_out.append(pp)
	return {"islands": islands_out, "ledges": ledges_out, "jump_pads": pads_out}


func _draw() -> void:
	for idx: int in chunks.keys():
		var c: Dictionary = chunks[idx]
		var crumbling: bool = bool(c.get("crumbling", false))
		var blink: bool = crumbling and int(floor(_crumble_fx_time * 12.0)) % 2 == 1
		if blink:
			continue

		var biome: Dictionary = c.get("biome", {})
		var rock_col := Color(str(biome.get("rock", "#1f2e47")))
		var brick_col := Color(str(biome.get("brick", "#2c3f60")))
		var cap_col := Color(str(biome.get("cap", "#eaf7ff")))
		var base_trim := Color(str(biome.get("trim", "#22d3ee")))

		var ox: float = float(c.get("ox", 0.0))
		draw_line(Vector2(ox, 42.0), Vector2(ox, 330.0), Color(base_trim.r, base_trim.g, base_trim.b, 0.10), 1.0)

		for isl: Dictionary in c.get("islands", []):
			var r: Rect2 = isl["rect"] as Rect2
			var cryst: bool = bool(isl.get("crystal", false))
			var accent: Color = Color("fbbf24") if cryst else base_trim
			if crumbling:
				accent = Color("ff2e63")

			draw_rect(Rect2(r.position.x + 3.0, r.position.y + 4.0, r.size.x, r.size.y), Color(0.03, 0.05, 0.09, 0.65))
			draw_rect(r, rock_col)

			draw_line(Vector2(r.position.x + 6.0, r.position.y + r.size.y * 0.5), Vector2(r.end.x - 6.0, r.position.y + r.size.y * 0.5), brick_col, 1.0)
			var bx: int = int(r.position.x + 28.0)
			while float(bx) < r.end.x - 14.0:
				draw_line(Vector2(float(bx), r.position.y + 8.0), Vector2(float(bx), r.end.y - 4.0), brick_col, 1.0)
				bx += 32

			draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 4.0), cap_col)
			draw_rect(Rect2(r.position.x + 1.0, r.position.y + 4.0, r.size.x - 2.0, 2.2), accent)

			var y_step: int = int(r.position.y + 10.0)
			while float(y_step) < r.end.y - 5.0:
				draw_rect(Rect2(r.position.x, float(y_step), 3.5, 4.0), accent)
				draw_rect(Rect2(r.end.x - 3.5, float(y_step), 3.5, 4.0), accent)
				y_step += 9

			var x_tooth: int = int(r.position.x + 12.0)
			while float(x_tooth) < r.end.x - 12.0:
				var th: float = 4.0 + float((x_tooth * 3) % 6)
				draw_rect(Rect2(float(x_tooth), r.end.y, 6.0, th), rock_col.darkened(0.28))
				x_tooth += 18

			if cryst:
				for k: int in range(3):
					var cx: float = r.position.x + 28.0 + float(k) * (r.size.x * 0.28)
					var pts := PackedVector2Array([
						Vector2(cx - 5.5, r.position.y),
						Vector2(cx, r.position.y - 14.0),
						Vector2(cx + 5.5, r.position.y),
					])
					draw_colored_polygon(pts, Color("fde047" if k % 2 == 0 else "f59e0b"))

		for ldg: Dictionary in c.get("ledges", []):
			var r: Rect2 = ldg["rect"] as Rect2
			var dx: int = int(r.position.x)
			while float(dx) < r.end.x:
				var seg_w: float = minf(12.0, r.end.x - float(dx))
				draw_rect(Rect2(float(dx), r.position.y, seg_w, 2.5), Color("a5f3fc"))
				draw_rect(Rect2(float(dx), r.position.y + 2.5, seg_w, 2.0), Color("0284c7"))
				dx += 16
			var mid_x: float = r.position.x + r.size.x * 0.5
			draw_line(Vector2(mid_x - 4.0, r.position.y + 6.0), Vector2(mid_x, r.position.y + 9.5), Color("38bdf8"), 1.2)
			draw_line(Vector2(mid_x + 4.0, r.position.y + 6.0), Vector2(mid_x, r.position.y + 9.5), Color("38bdf8"), 1.2)

	for p: Dictionary in _jump_pads:
		var pos: Vector2 = p["pos"] as Vector2
		var pulse: float = 0.65 + 0.35 * sin(_crumble_fx_time * 9.0)
		draw_rect(Rect2(pos.x - 13.0, pos.y - 4.5, 26.0, 4.5), Color("34d399"))
		draw_rect(Rect2(pos.x - 9.0, pos.y - 5.5, 18.0, 2.0), Color("ecfdf5"))
		draw_line(Vector2(pos.x - 7.0, pos.y - 9.0), Vector2(pos.x, pos.y - 16.0), Color(0.25, 0.95, 0.65, pulse), 2.0)
		draw_line(Vector2(pos.x + 7.0, pos.y - 9.0), Vector2(pos.x, pos.y - 16.0), Color(0.25, 0.95, 0.65, pulse), 2.0)
