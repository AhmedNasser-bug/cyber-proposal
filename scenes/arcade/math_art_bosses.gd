class_name MathArtBosses
extends Node2D
## All 5 Real-Time Procedural Background Math-Art Bosses for The Café Arcade.
## Rendered in stepped low-FPS (~9 FPS) geometric formations behind foreground islands.
## Communicates attacks & phase timing solely via math motion & brightness (Visibility of System Status).

signal boss_attack_hazard(hazard: Dictionary)
signal boss_defeated(boss_index: int, boss_name: String, reward_egp: int)

enum BossType {
	GOLDEN_BLOOM = 0,      # Spiral + Rose Curve
	STRANGE_DRIFT = 1,     # Chaotic Attractor + Velocity Color Mapping
	TESSELLATED_HIVE = 2,  # Hexagonal Grid + Superformula
	PHASE_SHIFTER = 3,     # Dual Counter-Rotating Animated Moiré
	RECURSIVE_CANOPY = 4,  # Recursive Fractal Trees on Hex Lattice
}

const BOSS_NAMES: Array[String] = [
	"THE GOLDEN BLOOM",
	"THE STRANGE DRIFT",
	"THE TESSELLATED HIVE",
	"THE PHASE SHIFTER",
	"THE RECURSIVE CANOPY",
]

const STEP_FPS: float = 9.0
const GOLDEN_ANGLE: float = 2.39996323

var active: bool = false
var current_type: BossType = BossType.GOLDEN_BLOOM
var hp: float = 100.0
var max_hp: float = 100.0
var arena_wave: int = 1
var camera_center: Vector2 = Vector2(240.0, 135.0)
var active_hazards: Array[Dictionary] = []

var _anim_time: float = 0.0
var _stepped_time: float = 0.0
var _step_accum: float = 0.0
var _attack_timer: float = 3.2
var _telegraph_progress: float = 0.0
var _attack_index: int = 0
var _hit_flash: float = 0.0
var _attractor_pts: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	_prewarm_attractor()


func spawn_boss(boss_idx: int, wave_num: int, center_pos: Vector2) -> void:
	current_type = posmod(boss_idx, 5) as BossType
	arena_wave = maxi(1, wave_num)
	max_hp = 95.0 + float(wave_num) * 30.0
	hp = max_hp
	camera_center = center_pos
	active = true
	active_hazards.clear()
	_attack_timer = 3.2
	_telegraph_progress = 0.0
	_attack_index = 0
	_hit_flash = 0.0
	visible = true
	queue_redraw()


func dismiss_boss() -> void:
	active = false
	active_hazards.clear()
	visible = false
	queue_redraw()


func damage_boss(amount: float) -> void:
	if not active:
		return
	hp = maxf(0.0, hp - amount)
	_hit_flash = 0.14
	if hp <= 0.0:
		var defeated_idx: int = int(current_type)
		var defeated_name: String = BOSS_NAMES[defeated_idx]
		var ml: MainLoop = Engine.get_main_loop()
		var gs: Node = (ml as SceneTree).root.get_node_or_null("GameState") if ml is SceneTree else null
		var mult: float = float(gs.get_egp_multiplier()) if gs != null else 1.0
		var reward: int = int(round((140.0 + float(arena_wave) * 35.0) * mult))
		dismiss_boss()
		boss_defeated.emit(defeated_idx, defeated_name, reward)


func _prewarm_attractor() -> void:
	_attractor_pts.clear()
	var x: float = 0.1
	var y: float = 0.1
	for i: int in range(180):
		var nx: float = sin(-1.4 * y) + 1.0 * cos(-1.4 * x)
		var ny: float = sin(1.6 * x) + 0.7 * cos(1.6 * y)
		x = nx
		y = ny
		_attractor_pts.append(Vector2(x, y))


func step_boss(delta: float, focus_center: Vector2) -> void:
	if not active:
		return
	camera_center = focus_center
	_anim_time += delta
	_hit_flash = maxf(0.0, _hit_flash - delta)

	# Stepped 9 FPS quantization for raw retro dark-fantasy grit
	_step_accum += delta
	if _step_accum >= (1.0 / STEP_FPS):
		_step_accum = fmod(_step_accum, 1.0 / STEP_FPS)
		_stepped_time = _anim_time
		queue_redraw()

	# Update live telegraphing + attack emission (generous 1.55s warning telegraph)
	_attack_timer -= delta
	if _attack_timer <= 1.55 and _attack_timer > 0.0:
		_telegraph_progress = clampf(1.0 - (_attack_timer / 1.55), 0.0, 1.0)
	elif _attack_timer <= 0.0:
		_fire_procedural_attack()
		_attack_index += 1
		_telegraph_progress = 0.0
		_attack_timer = maxf(2.25, 3.85 - float(arena_wave) * 0.07)

	# Advance & cull active foreground hazard beams/sweeps
	var remaining: Array[Dictionary] = []
	for h: Dictionary in active_hazards:
		h["life"] = float(h.get("life", 0.0)) - delta
		h["age"] = float(h.get("age", 0.0)) + delta
		if h.has("vel"):
			h["pos"] = (h["pos"] as Vector2) + (h["vel"] as Vector2) * delta
		if float(h["life"]) > 0.0:
			remaining.append(h)
	active_hazards = remaining


func _fire_procedural_attack() -> void:
	var c: Vector2 = camera_center
	var origin_top: Vector2 = get_boss_anchor()
	match current_type:
		BossType.GOLDEN_BLOOM:
			# Expanding golden-spiral petal volley (fair spacing & readable velocity)
			var petals: int = 7 + (arena_wave % 3)
			var base_a: float = _stepped_time * 0.7
			for i: int in range(petals):
				var ang: float = base_a + TAU * float(i) / float(petals)
				var h: Dictionary = {
					"kind": "orb",
					"pos": origin_top + Vector2(0.0, 18.0),
					"vel": Vector2.from_angle(ang) * 70.0,
					"radius": 5.0,
					"life": 3.8,
					"age": 0.0,
					"warm": 0.65,
				}
				active_hazards.append(h)
				boss_attack_hazard.emit(h)
		BossType.STRANGE_DRIFT:
			# High-velocity horizontal sweep dash band at player altitude band
			var lane_y: float = c.y + float((_attack_index % 3) - 1) * 44.0
			var dir_x: float = 1.0 if (_attack_index % 2 == 0) else -1.0
			var start_x: float = c.x - dir_x * 230.0
			var h: Dictionary = {
				"kind": "orb",
				"pos": Vector2(start_x, lane_y),
				"vel": Vector2(dir_x * 136.0, 0.0),
				"radius": 8.0,
				"life": 3.2,
				"age": 0.0,
				"warm": 1.0,
			}
			active_hazards.append(h)
			boss_attack_hazard.emit(h)
		BossType.TESSELLATED_HIVE:
			# Two vertical hexagonal lane pillars leaving safe middle gap
			for k: int in [-1, 1]:
				var bx: float = c.x + float(k) * (68.0 + float((_attack_index * 31) % 70))
				var h: Dictionary = {
					"kind": "beam",
					"pos": Vector2(bx, c.y),
					"half_w": 9.0,
					"half_h": 140.0,
					"life": 0.68,
					"age": 0.0,
					"warm": 0.9,
				}
				active_hazards.append(h)
				boss_attack_hazard.emit(h)
		BossType.PHASE_SHIFTER:
			# Moiré sweeping interference blade columns
			for k: int in range(-2, 3, 2):
				var sweep_x: float = c.x + float(k) * 82.0 + sin(_stepped_time * 1.4) * 24.0
				var h: Dictionary = {
					"kind": "beam",
					"pos": Vector2(sweep_x, c.y),
					"half_w": 8.0,
					"half_h": 140.0,
					"life": 0.64,
					"age": 0.0,
					"warm": 0.8,
				}
				active_hazards.append(h)
				boss_attack_hazard.emit(h)
		BossType.RECURSIVE_CANOPY:
			# Upward fractal spikes rising through platform gaps
			for k: int in range(3):
				var rx: float = c.x + float(k - 1) * 95.0 + sin(_stepped_time + float(k)) * 22.0
				var h: Dictionary = {
					"kind": "beam",
					"pos": Vector2(rx, c.y + 42.0),
					"half_w": 9.5,
					"half_h": 85.0,
					"life": 0.80,
					"age": 0.0,
					"warm": 0.75,
				}
				active_hazards.append(h)
				boss_attack_hazard.emit(h)


## Upper-sky backdrop anchor so bosses crown the horizon instead of blocking platforms.
func get_boss_anchor() -> Vector2:
	return camera_center + Vector2(0.0, -78.0)


## Returns weakspot position where player attacks directly hurt the boss core.
func get_core_world_pos() -> Vector2:
	return camera_center + Vector2(0.0, -56.0)


func _draw() -> void:
	if not active:
		return
	var c: Vector2 = get_boss_anchor()
	var telegraph: float = _telegraph_progress
	# Keep background boss translucent & tucked into upper sky so foreground action stays crisp
	var idle_a: float = 0.22 + telegraph * 0.44
	var bright: Color = Color("ffffff") if _hit_flash > 0.0 else Color(1.0, 0.88, 0.58, 0.48 + telegraph * 0.48)
	var mid: Color = Color(0.85, 0.42, 0.16, idle_a)
	var dim: Color = Color(0.32, 0.14, 0.36, 0.16 + telegraph * 0.22)

	match current_type:
		BossType.GOLDEN_BLOOM:
			_draw_golden_bloom(c, telegraph, bright, mid, dim)
		BossType.STRANGE_DRIFT:
			_draw_strange_drift(c, telegraph, bright, mid, dim)
		BossType.TESSELLATED_HIVE:
			_draw_tessellated_hive(c, telegraph, bright, mid, dim)
		BossType.PHASE_SHIFTER:
			_draw_phase_shifter(c, telegraph, bright, mid, dim)
		BossType.RECURSIVE_CANOPY:
			_draw_recursive_canopy(c, telegraph, bright, mid, dim)

	# Draw exposed target ring around weakspot core + vivid hazard attacks
	draw_arc(get_core_world_pos(), 14.0 + telegraph * 5.0, 0.0, TAU, 16, Color(1.0, 0.96, 0.72, 0.65), 1.5)
	if telegraph > 0.05:
		var pulse_a: float = 0.25 + telegraph * 0.65
		if current_type == BossType.STRANGE_DRIFT:
			var lane_y: float = camera_center.y + float((_attack_index % 3) - 1) * 44.0
			draw_line(Vector2(camera_center.x - 320.0, lane_y), Vector2(camera_center.x + 320.0, lane_y), Color(1.0, 0.9, 0.6, pulse_a), 2.0)

	for h: Dictionary in active_hazards:
		var hp_pos: Vector2 = h["pos"] as Vector2
		if str(h.get("kind", "orb")) == "orb":
			var r: float = float(h.get("radius", 6.0))
			draw_circle(hp_pos, r + 2.0, Color("fb923c"))
			draw_circle(hp_pos, r * 0.65, Color("fffbe6"))
		else:
			var hw: float = float(h.get("half_w", 10.0))
			var hh: float = float(h.get("half_h", 140.0))
			var rect := Rect2(hp_pos.x - hw, hp_pos.y - hh, hw * 2.0, hh * 2.0)
			draw_rect(rect, Color(1.0, 0.35, 0.1, 0.55))
			draw_rect(Rect2(hp_pos.x - hw * 0.4, hp_pos.y - hh, hw * 0.8, hh * 2.0), Color("fffbe6"))


func _draw_golden_bloom(c: Vector2, telegraph: float, bright: Color, mid: Color, dim: Color) -> void:
	# Compact golden spiral placing rose curve blooms in upper sky backdrop
	for i: int in range(1, 18):
		var fi: float = float(i)
		var r: float = sqrt(fi) * 14.5 * (1.0 + telegraph * 0.12)
		var a: float = fi * GOLDEN_ANGLE + _stepped_time * 0.32
		var p: Vector2 = c + Vector2.from_angle(a) * r
		var rose_r: float = 4.2 + fi * 0.28
		var col: Color = bright if i <= 4 else (mid if i % 2 == 0 else dim)
		var k: float = 5.0
		var pts := PackedVector2Array()
		for s: int in range(14):
			var th: float = TAU * float(s) / 14.0
			var rr: float = rose_r * absf(cos(k * th + _stepped_time))
			pts.append(p + Vector2.from_angle(th + a) * rr)
		draw_polyline(pts, col, 1.3, false)
	draw_circle(c, 9.0 + telegraph * 4.5, bright)


func _draw_strange_drift(c: Vector2, telegraph: float, bright: Color, mid: Color, dim: Color) -> void:
	# Chaotic attractor particles scaled compactly above foreground lanes
	var spin: float = _stepped_time * 0.55
	for i: int in range(1, _attractor_pts.size()):
		var p0: Vector2 = _attractor_pts[i - 1].rotated(spin) * 38.0 + c
		var p1: Vector2 = _attractor_pts[i].rotated(spin) * 38.0 + c
		var vel: float = p0.distance_to(p1)
		var col: Color = dim
		if vel > 16.0 or telegraph > 0.65:
			col = bright
		elif vel > 8.0:
			col = mid
		draw_line(p0, p1, col, 1.3)
	draw_circle(c, 7.5 + telegraph * 4.0, bright)


func _draw_tessellated_hive(c: Vector2, telegraph: float, bright: Color, mid: Color, dim: Color) -> void:
	# Compact hexagonal superformula crown
	var spacing: float = 27.0
	for row: int in range(-2, 3):
		for col_i: int in range(-3, 4):
			var hx: float = c.x + float(col_i) * spacing + (spacing * 0.5 if abs(row) % 2 == 1 else 0.0)
			var hy: float = c.y + float(row) * spacing * 0.85
			var dist: float = Vector2(hx, hy).distance_to(c)
			if dist > 86.0:
				continue
			var m_val: float = 6.0 if (row + col_i) % 2 == 0 else 4.0
			var rad: float = 10.5 + 2.8 * sin(_stepped_time * 2.2 + dist * 0.05)
			var pts := PackedVector2Array()
			for s: int in range(13):
				var th: float = TAU * float(s) / 12.0
				var sf: float = pow(absf(cos(m_val * th * 0.25)) + absf(sin(m_val * th * 0.25)), -0.35)
				pts.append(Vector2(hx, hy) + Vector2.from_angle(th) * rad * clampf(sf, 0.5, 1.35))
			var col: Color = bright if dist < 30.0 or (telegraph > 0.5 and abs(col_i) == 1) else (mid if dist < 64.0 else dim)
			draw_polyline(pts, col, 1.3, false)


func _draw_phase_shifter(c: Vector2, telegraph: float, bright: Color, mid: Color, dim: Color) -> void:
	# Compact rotating concentric moiré mesh
	var count: int = 8
	var span: float = 86.0
	var a1: float = _stepped_time * 0.42
	var a2: float = -_stepped_time * (0.48 + telegraph * 0.45)
	for pass_i: int in range(2):
		var ang: float = a1 if pass_i == 0 else a2
		var dir: Vector2 = Vector2.from_angle(ang)
		var perp: Vector2 = dir.orthogonal()
		var col: Color = bright if (pass_i == 0 and telegraph > 0.6) else (mid if pass_i == 0 else dim)
		for k: int in range(-count / 2, count / 2 + 1):
			var off: Vector2 = perp * float(k) * 14.0
			draw_line(c + off - dir * span, c + off + dir * span, col, 1.2)
			var p2: Vector2 = dir * float(k) * 14.0
			draw_line(c + p2 - perp * span, c + p2 + perp * span, col, 1.1)


func _draw_recursive_canopy(c: Vector2, telegraph: float, bright: Color, mid: Color, dim: Color) -> void:
	# Compact fractal branches rising in upper background canopy
	var roots: Array[float] = [-85.0, 0.0, 85.0]
	for idx: int in range(roots.size()):
		var rx: float = c.x + roots[idx]
		var ry: float = c.y + 46.0
		_draw_fractal_branch(Vector2(rx, ry), -PI * 0.5 + sin(_stepped_time * 1.1 + float(idx)) * 0.08, 30.0 + telegraph * 6.0, 3, bright, mid, dim)


func _draw_fractal_branch(origin: Vector2, angle: float, length: float, depth: int, bright: Color, mid: Color, dim: Color) -> void:
	if depth <= 0 or length < 5.0:
		return
	var tip: Vector2 = origin + Vector2.from_angle(angle) * length
	var col: Color = bright if depth == 1 else (mid if depth == 2 else dim)
	draw_line(origin, tip, col, maxf(1.2, float(depth) * 1.1))
	var spread: float = 0.46 + 0.08 * sin(_stepped_time * 2.0)
	_draw_fractal_branch(tip, angle - spread, length * 0.68, depth - 1, bright, mid, dim)
	_draw_fractal_branch(tip, angle + spread, length * 0.68, depth - 1, bright, mid, dim)
