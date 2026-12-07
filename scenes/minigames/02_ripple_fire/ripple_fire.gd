extends MinigameBase
## Minigame 2: Ripple Fire
## SCAMPER Lens: Combine | HCI Principle: Feedback
## Shoot Warden drones moving along AntGrid; missed shots flip the target cell and bend drone paths!
## Waves shift feedback: Instant -> 0.5s Delayed -> Muted -> Restored Instant.

enum FeedbackMode {
	INSTANT,
	DELAYED,
	MUTED,
	RESTORED,
}

@onready var ant_grid: AntGrid = $AntGrid
@onready var vanguard: Vanguard = %Vanguard
@onready var status_label: Label = %StatusLabel

var _drones: Array[Dictionary] = []
var _bolts: Array[Dictionary] = []
var _bursts: Array[Dictionary] = []
var _muzzle_flash: float = 0.0
var _drone_step_timer: float = 0.0
var _spawn_timer: float = 0.0
var _fire_cooldown: float = 0.0
var _combo: int = 0
var _feedback_mode: FeedbackMode = FeedbackMode.INSTANT
var _total_duration: float = 60.0
var _bolt_layer: _BoltDrawer = null


func _init() -> void:
	minigame_id = "mg_02_ripple_fire"
	minigame_title = "Ripple Fire"
	scamper_lens = "Combine"
	hci_principle = "Feedback"
	hci_takeaway = "When hit flash and sound lagged by 0.5s or went silent, aiming fell apart — and snapped right back when instant feedback returned."


func _ready() -> void:
	super._ready()
	_total_duration = maxf(1.0, time_remaining)
	var strip := get_node_or_null("TopStrip") as PanelContainer
	if strip != null:
		strip.theme = CyberTheme.get_theme()

	_bolt_layer = _BoltDrawer.new(self)
	_bolt_layer.z_index = 15
	ant_grid.add_child(_bolt_layer)

	vanguard.position = Vector2(ant_grid.get_pixel_size().x * 0.5, ant_grid.get_pixel_size().y - 34.0)
	for i: int in range(4):
		_spawn_drone()
	_update_status()


func _process(delta: float) -> void:
	super._process(delta)
	if not is_running:
		return

	_update_feedback_wave()
	if _fire_cooldown > 0.0:
		_fire_cooldown = maxf(0.0, _fire_cooldown - delta)
	if _muzzle_flash > 0.0:
		_muzzle_flash = maxf(0.0, _muzzle_flash - delta * 9.0)

	for i: int in range(_bursts.size() - 1, -1, -1):
		var br: Dictionary = _bursts[i]
		br["life"] = float(br["life"]) - delta
		if float(br["life"]) <= 0.0:
			_bursts.remove_at(i)

	var move := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
	)
	if move.length_squared() > 0.0:
		move = move.normalized()
	var grid_px: Vector2 = ant_grid.get_pixel_size()
	vanguard.position.x = clampf(vanguard.position.x + move.x * 340.0 * delta, 30.0, grid_px.x - 30.0)
	vanguard.position.y = clampf(vanguard.position.y + move.y * 220.0 * delta, grid_px.y - 110.0, grid_px.y - 24.0)

	var mouse_local: Vector2 = ant_grid.get_local_mouse_position()
	var aim_dir: Vector2 = (mouse_local - vanguard.position).normalized()
	if aim_dir.y > -0.15:
		aim_dir = Vector2.UP
	vanguard.rotation = aim_dir.angle() + PI * 0.5

	if Input.is_action_pressed("fire") and _fire_cooldown <= 0.0:
		_fire_bolt(Vector2.UP)
	elif Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _fire_cooldown <= 0.0:
		var target_cell: Vector2i = ant_grid.local_to_grid(mouse_local)
		if ant_grid.is_in_bounds(target_cell):
			_fire_bolt(aim_dir, mouse_local)

	_update_bolts(delta)

	_drone_step_timer += delta
	if _drone_step_timer >= 0.58:
		_drone_step_timer = 0.0
		_step_all_drones()

	_spawn_timer += delta
	if _spawn_timer >= 2.4 and _drones.size() < 6:
		_spawn_timer = 0.0
		_spawn_drone()

	for d: Dictionary in _drones:
		var node: WardenDrone = d["node"]
		var target_p: Vector2 = ant_grid.grid_to_local(Vector2i(d["cell"]))
		node.position = node.position.lerp(target_p, clampf(delta * 10.0, 0.0, 1.0))

	_bolt_layer.queue_redraw()


func _update_feedback_wave() -> void:
	var elapsed_frac: float = 1.0 - (time_remaining / _total_duration)
	var prev: FeedbackMode = _feedback_mode
	if elapsed_frac < 0.25:
		_feedback_mode = FeedbackMode.INSTANT
	elif elapsed_frac < 0.55:
		_feedback_mode = FeedbackMode.DELAYED
	elif elapsed_frac < 0.80:
		_feedback_mode = FeedbackMode.MUTED
	else:
		_feedback_mode = FeedbackMode.RESTORED

	if prev != _feedback_mode:
		_update_status()


func _fire_bolt(dir: Vector2, target_pos: Vector2 = Vector2(-1, -1)) -> void:
	_fire_cooldown = 0.22
	_bolts.append({
		"pos": vanguard.position + dir * 20.0,
		"vel": dir * 680.0,
		"target_pos": target_pos,
		"has_target": target_pos.x >= 0.0,
	})
	if _feedback_mode == FeedbackMode.INSTANT or _feedback_mode == FeedbackMode.RESTORED:
		_muzzle_flash = 1.0
		SfxSynth.play("shoot", randf_range(0.95, 1.08), -10.0)
	elif _feedback_mode == FeedbackMode.DELAYED:
		SfxSynth.play("shoot", randf_range(0.95, 1.08), -10.0, 0.5)


func _update_bolts(delta: float) -> void:
	var grid_px: Vector2 = ant_grid.get_pixel_size()
	for i: int in range(_bolts.size() - 1, -1, -1):
		var b: Dictionary = _bolts[i]
		var next_pos: Vector2 = Vector2(b["pos"]) + Vector2(b["vel"]) * delta
		b["pos"] = next_pos

		var hit_drone_idx: int = -1
		for di: int in range(_drones.size()):
			var dn: WardenDrone = _drones[di]["node"]
			if next_pos.distance_to(dn.position) <= 24.0:
				hit_drone_idx = di
				break

		if hit_drone_idx >= 0:
			_handle_drone_hit(hit_drone_idx)
			_bolts.remove_at(i)
			continue

		var reached_cursor: bool = bool(b["has_target"]) and next_pos.distance_to(Vector2(b["target_pos"])) <= 18.0
		var exited_top: bool = next_pos.y <= 14.0 or next_pos.x < 0.0 or next_pos.x > grid_px.x
		if reached_cursor or exited_top:
			var flip_pos: Vector2 = Vector2(b["target_pos"]) if reached_cursor else Vector2(clampf(next_pos.x, 10.0, grid_px.x - 10.0), float(ant_grid.cell_size) * 2.5)
			var cell: Vector2i = ant_grid.local_to_grid(flip_pos)
			if ant_grid.is_in_bounds(cell):
				ant_grid.toggle_cell(cell)
				if _feedback_mode != FeedbackMode.MUTED:
					var delay: float = 0.5 if _feedback_mode == FeedbackMode.DELAYED else 0.0
					SfxSynth.play("cell_flip", 0.9, -11.0, delay)
			_combo = 0
			_update_status()
			_bolts.remove_at(i)


func _handle_drone_hit(idx: int) -> void:
	var drone: Dictionary = _drones[idx]
	var node: WardenDrone = drone["node"]
	var hit_local: Vector2 = node.position
	var hit_global: Vector2 = ant_grid.to_global(hit_local)
	_combo += 1
	var bonus: int = 20 if _combo >= 3 and _combo % 3 == 0 else 0
	var gained: int = award_shards(25 + bonus)
	var text_msg: String = "+%d COMBO!" % gained if bonus > 0 else "+%d" % gained

	node.queue_free()
	_drones.remove_at(idx)
	_update_status()

	match _feedback_mode:
		FeedbackMode.INSTANT, FeedbackMode.RESTORED:
			trigger_shake(4.5)
			SfxSynth.play("hit", randf_range(0.95, 1.1), -6.0)
			_spawn_burst(hit_local, Palette.SHARD_AMBER if bonus > 0 else Palette.WARDEN_CRIMSON)
			spawn_popup(hit_global, text_msg, Palette.SHARD_AMBER)
		FeedbackMode.DELAYED:
			SfxSynth.play("hit", 0.9, -6.0, 0.5)
			_delayed_visual_hit(hit_local, hit_global, text_msg)
		FeedbackMode.MUTED:
			pass


func _spawn_burst(local_pos: Vector2, col: Color) -> void:
	_bursts.append({
		"pos": local_pos,
		"color": col,
		"life": 0.28,
		"max_life": 0.28,
	})


func _delayed_visual_hit(hit_local: Vector2, hit_global: Vector2, msg: String) -> void:
	await get_tree().create_timer(0.5, false).timeout
	if not is_inside_tree() or not is_running:
		return
	trigger_shake(4.0)
	_spawn_burst(hit_local, Palette.WARDEN_CRIMSON)
	spawn_popup(hit_global, msg, Palette.SHARD_AMBER)


func _spawn_drone() -> void:
	var c := Vector2i(randi_range(1, ant_grid.grid_size.x - 2), randi_range(0, 4))
	var dirs: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]
	var d: Vector2i = dirs[randi_range(0, dirs.size() - 1)]
	var node := WardenDrone.new()
	node.position = ant_grid.grid_to_local(c)
	ant_grid.add_child(node)
	_drones.append({
		"cell": c,
		"dir": d,
		"node": node,
	})


func _step_all_drones() -> void:
	for d: Dictionary in _drones:
		var c: Vector2i = Vector2i(d["cell"])
		var dir: Vector2i = Vector2i(d["dir"])
		var res: Dictionary = ant_grid.step_ant(c, dir)
		var next_c: Vector2i = Vector2i(res["pos"])
		var next_d: Vector2i = Vector2i(res["dir"])
		if next_c.x < 0:
			next_c.x = ant_grid.grid_size.x - 1
		elif next_c.x >= ant_grid.grid_size.x:
			next_c.x = 0
		if next_c.y < 0:
			next_c.y = 5
		elif next_c.y > 6:
			next_c.y = 0
		d["cell"] = next_c
		d["dir"] = next_d


func _update_status() -> void:
	var wave_desc: String = ""
	match _feedback_mode:
		FeedbackMode.INSTANT:
			wave_desc = "Wave 1: INSTANT Feedback"
		FeedbackMode.DELAYED:
			wave_desc = "Wave 2: 0.5s DELAYED Feedback"
		FeedbackMode.MUTED:
			wave_desc = "Wave 3: MUTED Feedback (No Flash/Audio)"
		FeedbackMode.RESTORED:
			wave_desc = "Wave 4: RESTORED Instant Feedback!"
	status_label.text = "%s · Combo: %d/3 · Click/Space to shoot (misses flip grid!)" % [wave_desc, _combo % 3 if _combo > 0 else 0]


class _BoltDrawer extends Node2D:
	var _mg: Node2D

	func _init(mg: Node2D) -> void:
		_mg = mg

	func _draw() -> void:
		if _mg._muzzle_flash > 0.0:
			var ship: Node2D = _mg.vanguard
			var tip: Vector2 = ship.position + Vector2(0, -22).rotated(ship.rotation)
			draw_circle(tip, 12.0 * _mg._muzzle_flash, Color(0.55, 0.85, 1.0, _mg._muzzle_flash * 0.85))
		for br: Dictionary in _mg._bursts:
			var ratio: float = clampf(float(br["life"]) / float(br["max_life"]), 0.0, 1.0)
			var rad: float = 12.0 + (1.0 - ratio) * 28.0
			var c: Color = Color(br["color"])
			c.a = ratio
			draw_arc(Vector2(br["pos"]), rad, 0.0, TAU, 24, c, 3.0)
		for b: Dictionary in _mg._bolts:
			var p: Vector2 = Vector2(b["pos"])
			var v: Vector2 = Vector2(b["vel"]).normalized()
			draw_line(p - v * 12.0, p + v * 6.0, Color("60a5fa"), 4.0)
			draw_circle(p + v * 6.0, 3.5, Color("dbeafe"))
