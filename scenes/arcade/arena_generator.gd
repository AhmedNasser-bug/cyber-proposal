class_name ArenaGenerator
extends Node2D
## Streaming Archipelago Procedural Arena Generator (640x360 Brawlhalla-style suspended islands).
## Spacious multi-tiered floating islands with clear semantic visual coding:
##   - Solid Islands: dark slate obsidian with bright bone landing trim & electric-cyan wall-jump rungs
##   - Drop-Through Catwalks: thin dashed sky-teal bridges (pass-through)
##   - Jump Pads: glowing emerald launch vents
##   - High-Density Crystal Pockets: faceted gold spires

signal chunk_crumbled(chunk_index: int)

const CHUNK_WIDTH: float = 520.0
const SAFE_SPAWN_Y: float = 248.0
const KEEP_AHEAD_PX: float = 1050.0
const KEEP_BEHIND_PX: float = 950.0
const FALL_DEATH_Y: float = 470.0
const REDRAW_FPS: float = 9.0

var chunks: Dictionary[int, Dictionary] = {}
var next_chunk_index: int = -1
var min_active_chunk: int = -1
var crystal_zone_chance: float = 0.28
var jump_pad_boost: float = 1.0
var _jump_pads: Array[Dictionary] = []
var _crumble_fx_time: float = 0.0
var _draw_accum: float = 0.0


func reset_arena(crystal_chance: float = 0.28, pad_boost: float = 1.0) -> void:
	for k: int in chunks.keys():
		var c: Dictionary = chunks[k]
		var root: Node2D = c.get("root", null)
		if root != null and is_instance_valid(root):
			root.queue_free()
	chunks.clear()
	_jump_pads.clear()
	crystal_zone_chance = crystal_chance
	jump_pad_boost = pad_boost
	next_chunk_index = -1
	min_active_chunk = -1

	# Seed 4 generous connected archipelago chunks (-1, 0, 1, 2)
	for i: int in range(-1, 3):
		_spawn_chunk(i)
	next_chunk_index = 3
	queue_redraw()


## Extends islands ahead of player_x, crumbles depleted chunks far behind, and redraws at 9 FPS.
func update_streaming(player_x: float, delta: float) -> void:
	_crumble_fx_time += delta
	var topology_changed: bool = false
	var target_ahead_idx: int = int(floor((player_x + KEEP_AHEAD_PX) / CHUNK_WIDTH)) + 1
	while next_chunk_index <= target_ahead_idx:
		_spawn_chunk(next_chunk_index)
		next_chunk_index += 1
		topology_changed = true

	var cull_before_idx: int = int(floor((player_x - KEEP_BEHIND_PX) / CHUNK_WIDTH))
	var to_remove: Array[int] = []
	for idx: int in chunks.keys():
		if idx < cull_before_idx and chunks.size() > 4:
			var c: Dictionary = chunks[idx]
			if not bool(c.get("crumbling", false)):
				c["crumbling"] = true
				c["crumble_timer"] = 2.4
			c["crumble_timer"] = float(c.get("crumble_timer", 0.0)) - delta
			var root: Node2D = c.get("root", null)
			if root != null:
				root.visible = int(floor(_crumble_fx_time * 12.0)) % 2 == 0
			if float(c.get("crumble_timer", 0.0)) <= 0.0:
				to_remove.append(idx)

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
	var ox: float = float(chunk_idx) * CHUNK_WIDTH
	var root := Node2D.new()
	root.name = "Chunk_%d" % chunk_idx
	add_child(root)

	var is_crystal_zone: bool = chunk_idx != 0 and (abs(chunk_idx) % 3 == 2 or randf() < crystal_zone_chance)
	var is_anchor_stage: bool = (chunk_idx == 0)

	var islands: Array[Dictionary] = []
	var ledges: Array[Dictionary] = []
	var enemy_spawns: Array[Vector2] = []
	var tower_anchors: Array[Dictionary] = []

	if is_anchor_stage:
		# Grand Brawlhalla centerpiece battleground: wide main deck, flanking sky bridges & top overlook
		islands.append({"rect": Rect2(ox + 60.0, 282.0, 400.0, 38.0), "wall": true, "crystal": false})
		ledges.append({"rect": Rect2(ox + 34.0, 206.0, 128.0, 8.0)})
		ledges.append({"rect": Rect2(ox + 358.0, 206.0, 128.0, 8.0)})
		ledges.append({"rect": Rect2(ox + 186.0, 134.0, 148.0, 8.0)})
		_add_jump_pad(ox + 78.0, 282.0, chunk_idx)
		_add_jump_pad(ox + 442.0, 282.0, chunk_idx)
		enemy_spawns.append(Vector2(ox + 95.0, 188.0))
		enemy_spawns.append(Vector2(ox + 260.0, 116.0))
		enemy_spawns.append(Vector2(ox + 420.0, 188.0))
		enemy_spawns.append(Vector2(ox + 145.0, 264.0))
		tower_anchors.append({"pos": Vector2(ox + 402.0, 282.0), "high_yield": false})
	else:
		var template_id: int = posmod(chunk_idx * 7 + randi() % 3, 3)
		match template_id:
			0:
				# Dual wide tiered islands + high crystal catwalk
				var y1: float = randf_range(272.0, 296.0)
				var y2: float = randf_range(228.0, 258.0)
				islands.append({"rect": Rect2(ox + 26.0, y1, 205.0, 34.0), "wall": true, "crystal": false})
				islands.append({"rect": Rect2(ox + 276.0, y2, 212.0, 36.0), "wall": true, "crystal": is_crystal_zone})
				ledges.append({"rect": Rect2(ox + 168.0, 174.0, 160.0, 8.0)})
				if is_crystal_zone:
					ledges.append({"rect": Rect2(ox + 312.0, 118.0, 140.0, 8.0)})
				_add_jump_pad(ox + 206.0, y1, chunk_idx)
				enemy_spawns.append(Vector2(ox + 84.0, y1 - 18.0))
				enemy_spawns.append(Vector2(ox + 245.0, 156.0))
				enemy_spawns.append(Vector2(ox + 345.0, y2 - 18.0))
				enemy_spawns.append(Vector2(ox + 445.0, y2 - 18.0))
				tower_anchors.append({"pos": Vector2(ox + 392.0, y2), "high_yield": is_crystal_zone})
			1:
				# Spacious wall-jump spire + twin promenade ledges
				islands.append({"rect": Rect2(ox + 28.0, 284.0, 196.0, 34.0), "wall": true, "crystal": false})
				islands.append({"rect": Rect2(ox + 252.0, 176.0, 44.0, 108.0), "wall": true, "crystal": false})
				islands.append({"rect": Rect2(ox + 324.0, 224.0, 170.0, 36.0), "wall": true, "crystal": is_crystal_zone})
				ledges.append({"rect": Rect2(ox + 104.0, 198.0, 128.0, 8.0)})
				ledges.append({"rect": Rect2(ox + 306.0, 134.0, 146.0, 8.0)})
				_add_jump_pad(ox + 196.0, 284.0, chunk_idx)
				enemy_spawns.append(Vector2(ox + 95.0, 266.0))
				enemy_spawns.append(Vector2(ox + 165.0, 180.0))
				enemy_spawns.append(Vector2(ox + 365.0, 206.0))
				enemy_spawns.append(Vector2(ox + 380.0, 116.0))
				tower_anchors.append({"pos": Vector2(ox + 412.0, 224.0), "high_yield": is_crystal_zone})
			_:
				# Split sky bridges with spacious lower stage + high crystal bastion
				islands.append({"rect": Rect2(ox + 22.0, 250.0, 168.0, 32.0), "wall": true, "crystal": false})
				islands.append({"rect": Rect2(ox + 230.0, 288.0, 256.0, 36.0), "wall": true, "crystal": false})
				islands.append({"rect": Rect2(ox + 266.0, 148.0, 172.0, 26.0), "wall": true, "crystal": is_crystal_zone})
				ledges.append({"rect": Rect2(ox + 130.0, 186.0, 120.0, 8.0)})
				_add_jump_pad(ox + 448.0, 288.0, chunk_idx)
				enemy_spawns.append(Vector2(ox + 96.0, 232.0))
				enemy_spawns.append(Vector2(ox + 305.0, 270.0))
				enemy_spawns.append(Vector2(ox + 390.0, 270.0))
				enemy_spawns.append(Vector2(ox + 350.0, 130.0))
				tower_anchors.append({"pos": Vector2(ox + 352.0, 148.0 if is_crystal_zone else 288.0), "high_yield": is_crystal_zone})

	for isl: Dictionary in islands:
		_create_static_box(root, isl["rect"] as Rect2, false)
	for ldg: Dictionary in ledges:
		_create_static_box(root, ldg["rect"] as Rect2, true)

	chunks[chunk_idx] = {
		"index": chunk_idx,
		"root": root,
		"ox": ox,
		"islands": islands,
		"ledges": ledges,
		"enemy_spawns": enemy_spawns,
		"tower_anchors": tower_anchors,
		"crystal_zone": is_crystal_zone,
		"crumbling": false,
		"crumble_timer": 0.0,
	}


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
		if absf(world_pos.x - pos.x) <= 16.0 and absf(world_pos.y - pos.y) <= 12.0:
			return -465.0 * jump_pad_boost
	return 0.0


func get_nearest_safe_spawn(target_x: float) -> Vector2:
	var best_pos := Vector2(260.0, SAFE_SPAWN_Y)
	var best_dist: float = INF
	for idx: int in chunks.keys():
		var c: Dictionary = chunks[idx]
		if bool(c.get("crumbling", false)):
			continue
		var islands: Array = c.get("islands", [])
		for isl: Dictionary in islands:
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


func _draw() -> void:
	for idx: int in chunks.keys():
		var c: Dictionary = chunks[idx]
		var crumbling: bool = bool(c.get("crumbling", false))
		var blink: bool = crumbling and int(floor(_crumble_fx_time * 12.0)) % 2 == 1
		if blink:
			continue

		for isl: Dictionary in c.get("islands", []):
			var r: Rect2 = isl["rect"] as Rect2
			var cryst: bool = bool(isl.get("crystal", false))
			# Distinct Solid Island Rock: deep indigo-slate core + bone top landing deck
			draw_rect(r, Color("131a29"))
			var accent: Color = Color("fbbf24") if cryst else Color("22d3ee")
			if crumbling:
				accent = Color("ff2e63")

			# Crisp stone block brickwork inside island
			draw_line(Vector2(r.position.x + 4.0, r.position.y + r.size.y * 0.5), Vector2(r.end.x - 4.0, r.position.y + r.size.y * 0.5), Color("1f2b42"), 1.0)
			var bx: int = int(r.position.x + 24.0)
			while float(bx) < r.end.x - 12.0:
				draw_line(Vector2(float(bx), r.position.y + 7.0), Vector2(float(bx), r.end.y - 4.0), Color("1f2b42"), 1.0)
				bx += 28

			# High-contrast bone-white solid landing cap + colored rim undertrim
			draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 3.5), Color("f1f5f9"))
			draw_rect(Rect2(r.position.x + 1.0, r.position.y + 3.5, r.size.x - 2.0, 2.0), accent)

			# Electric-cyan wall-jumpable grip rungs along left/right cliff faces
			var y_step: int = int(r.position.y + 9.0)
			while float(y_step) < r.end.y - 5.0:
				draw_rect(Rect2(r.position.x, float(y_step), 3.0, 3.5), accent)
				draw_rect(Rect2(r.end.x - 3.0, float(y_step), 3.0, 3.5), accent)
				y_step += 8

			# Jagged stalactite teeth underneath floating rock
			var x_tooth: int = int(r.position.x + 8.0)
			while float(x_tooth) < r.end.x - 8.0:
				var th: float = 5.0 + float((x_tooth * 5) % 9)
				draw_rect(Rect2(float(x_tooth), r.end.y, 5.0, th), Color("0d121d"))
				x_tooth += 14

			if cryst:
				# High-density golden crystal cluster spires
				for k: int in range(3):
					var cx: float = r.position.x + 24.0 + float(k) * (r.size.x * 0.30)
					var pts := PackedVector2Array([
						Vector2(cx - 6.0, r.position.y),
						Vector2(cx, r.position.y - 16.0),
						Vector2(cx + 6.0, r.position.y),
					])
					draw_colored_polygon(pts, Color("fde047" if k % 2 == 0 else "f59e0b"))

		for ldg: Dictionary in c.get("ledges", []):
			var r: Rect2 = ldg["rect"] as Rect2
			# Unmistakable thin dashed sky-teal drop-through catwalk (never mistaken for solid rock!)
			var dx: int = int(r.position.x)
			while float(dx) < r.end.x:
				var seg_w: float = minf(10.0, r.end.x - float(dx))
				draw_rect(Rect2(float(dx), r.position.y, seg_w, 2.5), Color("7dd3fc"))
				draw_rect(Rect2(float(dx), r.position.y + 2.5, seg_w, 2.0), Color("0284c7"))
				dx += 14

	# Bright Emerald Green Phosphor Jump Vents
	for p: Dictionary in _jump_pads:
		var pos: Vector2 = p["pos"] as Vector2
		var pulse: float = 0.65 + 0.35 * sin(_crumble_fx_time * 9.0)
		draw_rect(Rect2(pos.x - 12.0, pos.y - 4.0, 24.0, 4.0), Color("34d399"))
		draw_rect(Rect2(pos.x - 8.0, pos.y - 5.0, 16.0, 2.0), Color("ecfdf5"))
		draw_line(Vector2(pos.x - 6.0, pos.y - 8.0), Vector2(pos.x, pos.y - 14.0), Color(0.25, 0.95, 0.65, pulse), 1.8)
		draw_line(Vector2(pos.x + 6.0, pos.y - 8.0), Vector2(pos.x, pos.y - 14.0), Color(0.25, 0.95, 0.65, pulse), 1.8)
