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

const OVERLOAD_PADS: Array[Vector2i] = [Vector2i(3, 3), Vector2i(10, 3)]

@onready var ant_grid: AntGrid = $AntGrid
@onready var vanguard: Vanguard = %Vanguard
@onready var status_label: Label = %StatusLabel

var _drones: Array[Dictionary] = []
var _ghost_pops: Array[Dictionary] = []
var _bolts: Array[Dictionary] = []
var _bursts: Array[Dictionary] = []
var _muzzle_flash: float = 0.0
var _recoil_offset: float = 0.0
var _emp_cooldown: float = 0.0
var _drone_step_timer: float = 0.0
var _spawn_timer: float = 0.0
var _fire_cooldown: float = 0.0
var _combo: int = 0
var _feedback_mode: FeedbackMode = FeedbackMode.INSTANT
var _total_duration: float = 60.0
var _bolt_layer: _BoltDrawer = null
var _firewall_flash: float = 0.0
var _synced_banked_display: bool = true
var _mouse_active: bool = false


func _init() -> void:
	minigame_id = "mg_02_ripple_fire"
	minigame_title = "Ripple Fire"
	scamper_lens = "Combine"
	hci_principle = "Feedback"
	hci_takeaway = "When hit flash and sound lagged by 0.5s or went silent (while hiding score sync), aiming fell apart — and snapped right back when instant feedback returned."
	patron_name = "Nour"
	pc_station_label = "PC 02"
	patron_win_line = "Bug tracker wiped clean and the ant-chain test caught all regression paths!"
	patron_fail_line = "Three drones broke past my QA firewall while comms went dark..."


func _ready() -> void:
	super._ready()
	_total_duration = maxf(1.0, time_remaining)
	var strip := get_node_or_null("StripLayer/TopStrip") as PanelContainer
	if strip != null:
		strip.theme = CyberTheme.get_theme()

	for pad: Vector2i in OVERLOAD_PADS:
		ant_grid.set_charged(pad, true)

	_bolt_layer = _BoltDrawer.new(self)
	_bolt_layer.z_index = 15
	ant_grid.add_child(_bolt_layer)

	vanguard.position = Vector2(ant_grid.get_pixel_size().x * 0.5, ant_grid.get_pixel_size().y - 34.0)
	for i: int in range(4):
		_spawn_drone(i % 2 == 0)
	_update_status()
	show_patron_quip("Nour · PC 02", "Defend the bottom Firewall! [Space/LMB] Shoot · [RMB] EMP Flipper (steer drones into cyan Pads for Chain Booms!)")


func _unhandled_input(event: InputEvent) -> void:
	if not is_running:
		return
	if event is InputEventMouseMotion:
		_mouse_active = true
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT and _emp_cooldown <= 0.0:
			var local_pos: Vector2 = ant_grid.to_local(mb.position)
			var cell: Vector2i = ant_grid.local_to_grid(local_pos)
			if ant_grid.is_in_bounds(cell):
				_emp_cooldown = 0.65
				ant_grid.toggle_cell(cell)
				if _feedback_mode != FeedbackMode.MUTED:
					SfxSynth.play("cell_flip", 1.25, -8.0)
				_spawn_burst(ant_grid.grid_to_local(cell), Color("38bdf8"))


func _process(delta: float) -> void:
	super._process(delta)
	if not is_running or is_hitstopped():
		return

	_update_feedback_wave()
	if _fire_cooldown > 0.0:
		_fire_cooldown = maxf(0.0, _fire_cooldown - delta)
	if _emp_cooldown > 0.0:
		_emp_cooldown = maxf(0.0, _emp_cooldown - delta)
	if _muzzle_flash > 0.0:
		_muzzle_flash = maxf(0.0, _muzzle_flash - delta * 9.0)
	if _recoil_offset > 0.0:
		_recoil_offset = maxf(0.0, _recoil_offset - delta * 28.0)
	if _firewall_flash > 0.0:
		_firewall_flash = maxf(0.0, _firewall_flash - delta * 2.5)

	for i: int in range(_bursts.size() - 1, -1, -1):
		var br: Dictionary = _bursts[i]
		br["life"] = float(br["life"]) - delta
		if float(br["life"]) <= 0.0:
			_bursts.remove_at(i)

	# Process Wave 2 ghost-frozen drones and Wave 3 silent fade-out ghosts
	for i: int in range(_ghost_pops.size() - 1, -1, -1):
		var gp: Dictionary = _ghost_pops[i]
		gp["timer"] = float(gp["timer"]) - delta
		var gnode: WardenDrone = gp["node"]
		if is_instance_valid(gnode):
			if gp.get("silent_fade", false):
				gnode.cloak_alpha = clampf(float(gp["timer"]) / 0.28, 0.05, 0.65)
			if float(gp["timer"]) <= 0.0:
				gnode.queue_free()
				_ghost_pops.remove_at(i)
		elif float(gp["timer"]) <= 0.0:
			_ghost_pops.remove_at(i)

	var move := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
	)
	if move.length_squared() > 0.0:
		move = move.normalized()
	var grid_px: Vector2 = ant_grid.get_pixel_size()
	vanguard.position.x = clampf(vanguard.position.x + move.x * 360.0 * delta, 30.0, grid_px.x - 30.0)
	vanguard.position.y = clampf(vanguard.position.y + move.y * 220.0 * delta + _recoil_offset * 0.15, grid_px.y - 108.0, grid_px.y - 30.0)

	var aim_dir := Vector2.UP
	if _mouse_active:
		var mouse_local: Vector2 = ant_grid.get_local_mouse_position()
		if Rect2(Vector2.ZERO, grid_px).has_point(mouse_local):
			var dvec: Vector2 = (mouse_local - vanguard.position).normalized()
			if dvec.y <= -0.15:
				aim_dir = dvec
	vanguard.rotation = aim_dir.angle() + PI * 0.5

	if Input.is_action_pressed("fire") and _fire_cooldown <= 0.0:
		_fire_bolt(aim_dir)
	elif Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _fire_cooldown <= 0.0:
		var mouse_local2: Vector2 = ant_grid.get_local_mouse_position()
		if Rect2(Vector2.ZERO, grid_px).has_point(mouse_local2):
			_fire_bolt(aim_dir)

	_update_bolts(delta)

	_drone_step_timer += delta
	if _drone_step_timer >= 0.56:
		_drone_step_timer = 0.0
		_step_all_drones()

	_spawn_timer += delta
	var target_interval: float = GameState.get_normalized_spawn_interval(1.9)
	if _drones.size() < 2:
		target_interval = minf(target_interval, 0.45)
	if _spawn_timer >= target_interval and _drones.size() < 6:
		_spawn_timer = 0.0
		_spawn_drone(false)

	for d: Dictionary in _drones:
		var node: WardenDrone = d["node"]
		var target_p: Vector2 = ant_grid.grid_to_local(Vector2i(d["cell"]))
		node.position = node.position.lerp(target_p, clampf(delta * 10.0, 0.0, 1.0))

	_bolt_layer.queue_redraw()


func _update_feedback_wave() -> void:
	var elapsed_frac: float = 1.0 - (time_remaining / _total_duration)
	var prev: FeedbackMode = _feedback_mode
	if elapsed_frac < 0.28:
		_feedback_mode = FeedbackMode.INSTANT
	elif elapsed_frac < 0.55:
		_feedback_mode = FeedbackMode.DELAYED
	elif elapsed_frac < 0.80:
		_feedback_mode = FeedbackMode.MUTED
	else:
		_feedback_mode = FeedbackMode.RESTORED

	if prev != _feedback_mode:
		if _hud != null:
			_hud.set_score_syncing(_feedback_mode == FeedbackMode.MUTED)
		if _feedback_mode == FeedbackMode.DELAYED:
			show_patron_quip("Nour · PC 02", "Wait — why is telemetry buffering?! Shots feel weird...", Color("f59e0b"))
		elif _feedback_mode == FeedbackMode.MUTED:
			show_patron_quip("Nour · PC 02", "Sensor bus just dropped offline! Keep firing blind!", Color("fb7185"))
		elif _feedback_mode == FeedbackMode.RESTORED:
			trigger_hitstop(0.05)
			SfxSynth.play("ui_confirm", 1.25, -5.0)
			spawn_popup(ant_grid.to_global(vanguard.position) + Vector2(0, -40), "TELEMETRY SYNCED!", Color("34d399"))
			show_patron_quip("Nour · PC 02", "WE ARE BACK ONLINE! Crisp hits locked!", Color("34d399"))
		_update_status()


func _fire_bolt(dir: Vector2) -> void:
	_fire_cooldown = 0.21
	_bolts.append({
		"pos": vanguard.position + dir * 20.0,
		"vel": dir * 700.0,
	})
	match _feedback_mode:
		FeedbackMode.INSTANT, FeedbackMode.RESTORED:
			_muzzle_flash = 1.0
			_recoil_offset = 6.0
			SfxSynth.play("shoot", randf_range(0.95, 1.08), -10.0)
		FeedbackMode.DELAYED:
			SfxSynth.play("shoot", randf_range(0.95, 1.08), -10.0, 0.5)
			_delayed_muzzle_fx()
		FeedbackMode.MUTED:
			pass


func _delayed_muzzle_fx() -> void:
	await get_tree().create_timer(0.5, false).timeout
	if is_inside_tree() and is_running and _feedback_mode == FeedbackMode.DELAYED:
		_muzzle_flash = 0.85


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
			_handle_drone_hit(hit_drone_idx, false)
			_bolts.remove_at(i)
			continue

		var exited: bool = next_pos.y <= 8.0 or next_pos.x <= 4.0 or next_pos.x >= grid_px.x - 4.0
		if exited:
			var clamped := Vector2(clampf(next_pos.x, 12.0, grid_px.x - 12.0), clampf(next_pos.y, 12.0, grid_px.y - 12.0))
			var cell: Vector2i = ant_grid.local_to_grid(clamped)
			if ant_grid.is_in_bounds(cell):
				ant_grid.toggle_cell(cell)
				if _feedback_mode != FeedbackMode.MUTED:
					var delay: float = 0.5 if _feedback_mode == FeedbackMode.DELAYED else 0.0
					SfxSynth.play("cell_flip", 0.9, -11.0, delay)
			_combo = 0
			_update_status()
			_bolts.remove_at(i)


func _handle_drone_hit(idx: int, force_kill: bool = true) -> void:
	if idx < 0 or idx >= _drones.size():
		return
	var drone: Dictionary = _drones[idx]
	var node: WardenDrone = drone["node"]
	var hit_local: Vector2 = node.position
	var hit_global: Vector2 = ant_grid.to_global(hit_local)

	var hp: int = int(drone.get("hp", 2))
	if not force_kill and hp > 1:
		drone["hp"] = hp - 1
		var chip_gain: int = award_egp(1)
		match _feedback_mode:
			FeedbackMode.INSTANT, FeedbackMode.RESTORED:
				node.hp_ratio = 0.5
				node.flash_hit()
				SfxSynth.play("hit", 1.35, -10.0)
				_spawn_burst(hit_local, Color("fb923c"))
				spawn_popup(hit_global, "ARMOR CRACK +%d" % chip_gain, Color("fb923c"))
			FeedbackMode.DELAYED:
				SfxSynth.play("hit", 1.35, -10.0, 0.5)
				_delayed_crack_hit(node, hit_local)
			FeedbackMode.MUTED:
				# Zero visual or audio clue on armor hit!
				pass
		return

	_combo += 1
	var bonus: int = 5 if _combo >= 3 and _combo % 3 == 0 else 0
	var gained: int = award_egp(4 + bonus)
	var text_msg: String = "+%d EGP x3 STREAK!" % gained if bonus > 0 else "+%d EGP" % gained
	_drones.remove_at(idx)

	match _feedback_mode:
		FeedbackMode.INSTANT, FeedbackMode.RESTORED:
			node.queue_free()
			trigger_hitstop(0.035 if bonus == 0 else 0.05)
			trigger_shake(4.5 if bonus == 0 else 7.0)
			SfxSynth.play("hit", 1.0 + minf(float(_combo) * 0.06, 0.45), -6.0)
			_spawn_burst(hit_local, Palette.EGP_GOLD if bonus > 0 else Palette.WARDEN_CRIMSON)
			spawn_popup(hit_global, text_msg, Palette.EGP_GOLD)
			_update_status()
		FeedbackMode.DELAYED:
			# Ghost-freeze the dead drone for 0.5s before popping, delaying HUD & VFX!
			node.cloak_alpha = 0.55
			_ghost_pops.append({"node": node, "timer": 0.5, "silent_fade": false})
			SfxSynth.play("hit", 0.9, -6.0, 0.5)
			_delayed_visual_hit(hit_local, hit_global, text_msg)
		FeedbackMode.MUTED:
			# Silent fade without SFX, flash, bursts, or live popup!
			_ghost_pops.append({"node": node, "timer": 0.28, "silent_fade": true})
			_update_status()


func _delayed_crack_hit(node: WardenDrone, hit_local: Vector2) -> void:
	await get_tree().create_timer(0.5, false).timeout
	if is_inside_tree() and is_running and is_instance_valid(node):
		node.hp_ratio = 0.5
		node.flash_hit()
		_spawn_burst(hit_local, Color("fb923c"))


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
	spawn_popup(hit_global, msg, Palette.EGP_GOLD)
	_update_status()


func _spawn_drone(top_only: bool = false) -> void:
	var c := Vector2i(randi_range(1, ant_grid.grid_size.x - 2), randi_range(0, 1 if top_only else 3))
	var dirs: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN]
	var d: Vector2i = dirs[randi_range(0, dirs.size() - 1)]
	var node := WardenDrone.new()
	node.position = ant_grid.grid_to_local(c)
	ant_grid.add_child(node)
	_drones.append({
		"cell": c,
		"dir": d,
		"hp": 2,
		"node": node,
	})


func _step_all_drones() -> void:
	for i: int in range(_drones.size() - 1, -1, -1):
		if i >= _drones.size():
			continue
		var d: Dictionary = _drones[i]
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
			next_c.y = 1
			next_d = Vector2i.DOWN

		# Check bottom Firewall breach
		if next_c.y >= ant_grid.grid_size.y - 1:
			_firewall_flash = 1.0
			_combo = 0
			award_egp(-6)
			trigger_shake(6.5)
			if _feedback_mode != FeedbackMode.MUTED:
				SfxSynth.play("pod_alarm", 0.85, -8.0)
				spawn_popup(ant_grid.to_global(ant_grid.grid_to_local(next_c)), "FIREWALL BREACH -6 EGP!", Palette.WARDEN_CRIMSON)
			next_c = Vector2i(randi_range(1, ant_grid.grid_size.x - 2), 0)
			next_d = Vector2i.DOWN

		d["cell"] = next_c
		d["dir"] = next_d

		# Ant-Chain trigger: landed on charged Overload Pad!
		if OVERLOAD_PADS.has(next_c) and ant_grid.is_charged(next_c):
			_trigger_ant_chain(next_c)
			return

	# Check head-on drone collision -> Ant Chain explosion!
	for a_idx: int in range(_drones.size()):
		for b_idx: int in range(a_idx + 1, _drones.size()):
			if Vector2i(_drones[a_idx]["cell"]) == Vector2i(_drones[b_idx]["cell"]):
				_trigger_ant_chain(Vector2i(_drones[a_idx]["cell"]))
				return


func _trigger_ant_chain(center_cell: Vector2i) -> void:
	var blast_local: Vector2 = ant_grid.grid_to_local(center_cell)
	var killed: int = 0
	for i: int in range(_drones.size() - 1, -1, -1):
		var dc: Vector2i = Vector2i(_drones[i]["cell"])
		if abs(dc.x - center_cell.x) <= 1 and abs(dc.y - center_cell.y) <= 1:
			var wn: WardenDrone = _drones[i]["node"]
			wn.queue_free()
			_drones.remove_at(i)
			killed += 1
	for ox: int in [-1, 0, 1]:
		var cx := Vector2i(center_cell.x + ox, center_cell.y)
		var cy := Vector2i(center_cell.x, center_cell.y + ox)
		if ant_grid.is_in_bounds(cx):
			ant_grid.toggle_cell(cx)
		if ox != 0 and ant_grid.is_in_bounds(cy):
			ant_grid.toggle_cell(cy)
	var chain_egp: int = award_egp(8 + killed * 2)
	trigger_hitstop(0.05)
	trigger_shake(8.0)
	if _feedback_mode != FeedbackMode.MUTED:
		SfxSynth.play("chain_boom", 1.0, -5.0)
		_spawn_burst(blast_local, Color("38bdf8"))
		spawn_popup(ant_grid.to_global(blast_local), "ANT CHAIN x%d! +%d EGP" % [killed, chain_egp], Color("38bdf8"))


func _update_status() -> void:
	var wave_desc: String = ""
	match _feedback_mode:
		FeedbackMode.INSTANT:
			wave_desc = "Wave 1/4 · Telemetry Nominal"
		FeedbackMode.DELAYED:
			wave_desc = "Wave 2/4 · Signal Drift"
		FeedbackMode.MUTED:
			wave_desc = "Wave 3/4 · Sensor Bus Offline"
		FeedbackMode.RESTORED:
			wave_desc = "Wave 4/4 · Telemetry Restored!"
	var streak_str: String = "SYNCING..." if _feedback_mode == FeedbackMode.MUTED else ("Streak %d" % _combo)
	status_label.text = "%s · %s · [LMB/Space] Shoot · [RMB] EMP Flip" % [wave_desc, streak_str]


class _BoltDrawer extends Node2D:
	var _mg: Node2D

	func _init(mg: Node2D) -> void:
		_mg = mg

	func _draw() -> void:
		var gsz: Vector2 = _mg.ant_grid.get_pixel_size()
		# 2x2 Teal Overload Pads highlight
		for pad: Vector2i in OVERLOAD_PADS:
			var ppos: Vector2 = _mg.ant_grid.grid_to_local(pad)
			var is_hot: bool = _mg.ant_grid.is_charged(pad)
			draw_arc(ppos, 22.0, 0.0, TAU, 24, Color("38bdf8") if is_hot else Color(0.3, 0.5, 0.7, 0.4), 2.4)

		# 3-Segment Cyber Firewall line across bottom of Row 7
		var fw_y: float = float((_mg.ant_grid.grid_size.y - 1) * _mg.ant_grid.cell_size) - 2.0
		var fw_col: Color = Color("f87171") if _mg._firewall_flash > 0.0 else Color("22d3ee")
		var seg_w: float = (gsz.x - 40.0) / 3.0
		for seg: int in range(3):
			var sx: float = 12.0 + float(seg) * (seg_w + 8.0)
			draw_line(Vector2(sx, fw_y), Vector2(sx + seg_w, fw_y), fw_col, 4.0)

		# Short 3-step ant-turn preview stubs under each drone
		for d: Dictionary in _mg._drones:
			var stubs: Array[Vector2i] = _mg.ant_grid.predict_path(Vector2i(d["cell"]), Vector2i(d["dir"]), 3)
			if stubs.size() >= 2:
				for si: int in range(stubs.size() - 1):
					var p0: Vector2 = _mg.ant_grid.grid_to_local(stubs[si])
					var p1: Vector2 = _mg.ant_grid.grid_to_local(stubs[si + 1])
					draw_dashed_line(p0, p1, Color(0.98, 0.45, 0.55, 0.42), 2.0, 4.0)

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
