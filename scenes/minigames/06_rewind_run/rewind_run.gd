extends MinigameBase
## Minigame 6: Rewind Run
## SCAMPER Lens: Reverse | HCI Principle: User control and freedom
## Fly through hazard fields on the reversible AntGrid; press [Z] or Rewind to undo step-by-step!
## Rewinds tighten across stages: Unlimited -> 3 -> 1 -> 0.

const STAGES: Array[Dictionary] = [
	{
		"rewinds": -1,
		"label": "Stage 1/4 · Chrono-Vault (Unlimited [Z])",
		"start": Vector2i(1, 4),
		"dir": Vector2i.RIGHT,
		"exit": Vector2i(7, 4),
		"switch": Vector2i(3, 4),
		"charged": [Vector2i(1, 4), Vector2i(2, 4), Vector2i(4, 4), Vector2i(5, 4), Vector2i(6, 4)],
		"coins": [Vector2i(4, 3), Vector2i(5, 3), Vector2i(7, 4)],
		"wardens": [Vector2i(3, 5), Vector2i(5, 2), Vector2i(6, 5)],
	},
	{
		"rewinds": 3,
		"label": "Stage 2/4 · Cloaked Tunnel",
		"start": Vector2i(2, 5),
		"dir": Vector2i.RIGHT,
		"exit": Vector2i(9, 4),
		"switch": Vector2i(3, 7),
		"charged": [Vector2i(2, 6), Vector2i(4, 5), Vector2i(5, 4), Vector2i(6, 4), Vector2i(7, 4), Vector2i(8, 4)],
		"coins": [Vector2i(4, 4), Vector2i(6, 3), Vector2i(7, 3)],
		"wardens": [Vector2i(2, 7), Vector2i(4, 6), Vector2i(7, 5), Vector2i(8, 2)],
	},
	{
		"rewinds": 1,
		"label": "Stage 3/4 · High-Wire Switch",
		"start": Vector2i(2, 2),
		"dir": Vector2i.RIGHT,
		"exit": Vector2i(8, 4),
		"switch": Vector2i(3, 3),
		"charged": [Vector2i(2, 3), Vector2i(4, 3), Vector2i(5, 4), Vector2i(6, 4), Vector2i(7, 4)],
		"coins": [Vector2i(3, 2), Vector2i(5, 3), Vector2i(8, 4)],
		"wardens": [Vector2i(3, 4), Vector2i(5, 2), Vector2i(7, 5), Vector2i(6, 5)],
	},
	{
		"rewinds": 0,
		"label": "Stage 4/4 · Ironman Vault (ZERO [Z]!)",
		"start": Vector2i(2, 4),
		"dir": Vector2i.RIGHT,
		"exit": Vector2i(8, 4),
		"switch": Vector2i(-1, -1),
		"charged": [Vector2i(2, 5), Vector2i(3, 5), Vector2i(5, 5), Vector2i(6, 5), Vector2i(7, 5)],
		"coins": [Vector2i(4, 4), Vector2i(5, 4), Vector2i(7, 4)],
		"wardens": [Vector2i(4, 6), Vector2i(3, 2), Vector2i(6, 2), Vector2i(8, 5)],
	},
]

@onready var ant_grid: AntGrid = $AntGrid
@onready var vanguard: Vanguard = %Vanguard
@onready var status_label: Label = %StatusLabel
@onready var step_button: Button = %StepButton
@onready var auto_button: Button = %AutoButton
@onready var rewind_button: Button = %RewindButton
@onready var rewind_glitch: ColorRect = %RewindGlitch

var _stage_idx: int = 0
var _ship_cell: Vector2i = Vector2i(1, 4)
var _ship_dir: Vector2i = Vector2i.RIGHT
var _exit_cell: Vector2i = Vector2i(7, 4)
var _switch_cell: Vector2i = Vector2i(-1, -1)
var _gate_unlocked: bool = true
var _rewinds_left: int = -1
var _history: Array[Dictionary] = []
var _revealed_traps: Dictionary[Vector2i, bool] = {}
var _stage_pending_egp: int = 0
var _is_crashed: bool = false
var _crash_reset_timer: float = 0.0
var _auto_fly: bool = false
var _auto_timer: float = 0.0
var _glitch_flash: float = 0.0
var _coin_nodes: Dictionary[Vector2i, EgyptianPound] = {}
var _warden_nodes: Dictionary[Vector2i, WardenDrone] = {}
var _exit_marker: _RewindGoal = null
var _heist_overlay: _HeistOverlayDrawer = null


func _init() -> void:
	minigame_id = "mg_06_rewind_run"
	minigame_title = "Rewind Run"
	scamper_lens = "Reverse"
	hci_principle = "User control and freedom"
	hci_takeaway = "With unlimited [Z] Undo you dived blindly into fog, tripped Chrono-Switches, and rewound past ambushes; with 0 rewinds every step triggered cold sweat."
	patron_name = "Mona"
	pc_station_label = "PC 06"
	patron_win_line = "Cleanest vault extraction in Cairo! That Chrono-Switch paradox saved the archive!"
	patron_fail_line = "No Undo left when that cloaked Warden popped — whole stage data rolled back!"


func _ready() -> void:
	super._ready()
	var strip := get_node_or_null("StripLayer/TopStrip") as PanelContainer
	if strip != null:
		strip.theme = CyberTheme.get_theme()
	if rewind_glitch != null and ResourceLoader.exists("res://assets/shaders/glitch_corrupt.gdshader"):
		var mat := ShaderMaterial.new()
		mat.shader = ResourceLoader.load("res://assets/shaders/glitch_corrupt.gdshader") as Shader
		mat.set_shader_parameter("intensity", 0.0)
		rewind_glitch.material = mat

	step_button.pressed.connect(_step_forward)
	auto_button.pressed.connect(_toggle_auto_fly)
	rewind_button.pressed.connect(_step_rewind)

	_exit_marker = _RewindGoal.new(self)
	ant_grid.add_child(_exit_marker)
	_heist_overlay = _HeistOverlayDrawer.new(self)
	_heist_overlay.z_index = 14
	ant_grid.add_child(_heist_overlay)
	_load_stage(0)
	show_patron_quip("Mona · PC 06", "Blind Fog Heist! Hit the Cyan Switch to unlock Exit, then press [Z] Rewind to slip past cloaked Wardens!")


func _process(delta: float) -> void:
	super._process(delta)
	if _glitch_flash > 0.0:
		_glitch_flash = maxf(0.0, _glitch_flash - delta * 4.5)
		if rewind_glitch != null and rewind_glitch.material is ShaderMaterial:
			(rewind_glitch.material as ShaderMaterial).set_shader_parameter("intensity", _glitch_flash)

	if not is_running or is_hitstopped():
		return

	if _crash_reset_timer > 0.0:
		_crash_reset_timer -= delta
		if _crash_reset_timer <= 0.0:
			_load_stage(_stage_idx)
		return

	if _auto_fly and not _is_crashed:
		_auto_timer += delta
		if _auto_timer >= 0.28:
			_auto_timer = 0.0
			_step_forward()

	var target_pos: Vector2 = ant_grid.grid_to_local(_ship_cell)
	vanguard.position = vanguard.position.lerp(target_pos, clampf(delta * 16.0, 0.0, 1.0))

	# Fog-of-war reveals nearby cloaked Wardens within 2.5 tiles
	for wc: Vector2i in _warden_nodes.keys():
		var wn: WardenDrone = _warden_nodes[wc]
		var dist: float = Vector2(wc).distance_to(Vector2(_ship_cell))
		if dist <= 2.5 or _revealed_traps.has(wc):
			_revealed_traps[wc] = true
			wn.cloak_alpha = 1.0
		else:
			wn.cloak_alpha = 0.08
	if _heist_overlay != null:
		_heist_overlay.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not is_running or _crash_reset_timer > 0.0:
		return
	if event is InputEventMouseMotion:
		ant_grid.hover_cell = ant_grid.local_to_grid(ant_grid.to_local((event as InputEventMouseMotion).position))
	elif event.is_action_pressed("fire"):
		if not _is_crashed:
			_toggle_auto_fly()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_Q:
		_step_forward()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("rewind"):
		_step_rewind()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not _is_crashed:
			var cell: Vector2i = ant_grid.local_to_grid(ant_grid.to_local(mb.position))
			if ant_grid.is_in_bounds(cell) and (not _auto_fly or cell != _ship_cell) and cell != _exit_cell and not _revealed_traps.has(cell):
				ant_grid.toggle_cell(cell)
				SfxSynth.play("cell_flip", 1.05, -8.0)


func _load_stage(idx: int) -> void:
	_stage_idx = idx
	_history.clear()
	_revealed_traps.clear()
	_stage_pending_egp = 0
	_is_crashed = false
	_crash_reset_timer = 0.0
	_auto_fly = false
	_auto_timer = 0.0
	ant_grid.clear_grid()

	for s: EgyptianPound in _coin_nodes.values():
		s.queue_free()
	_coin_nodes.clear()
	for w: WardenDrone in _warden_nodes.values():
		w.queue_free()
	_warden_nodes.clear()

	var st: Dictionary = STAGES[_stage_idx]
	_rewinds_left = int(st["rewinds"])
	_ship_cell = Vector2i(st["start"])
	_ship_dir = Vector2i(st["dir"])
	_exit_cell = Vector2i(st["exit"])
	_switch_cell = Vector2i(st["switch"])
	_gate_unlocked = (_switch_cell == Vector2i(-1, -1))

	for c: Vector2i in st["charged"]:
		ant_grid.set_charged(c, true)
	for sc: Vector2i in st["coins"]:
		var coin := EgyptianPound.new()
		coin.position = ant_grid.grid_to_local(sc)
		ant_grid.add_child(coin)
		_coin_nodes[sc] = coin
	for wc: Vector2i in st["wardens"]:
		var wn := WardenDrone.new()
		wn.position = ant_grid.grid_to_local(wc)
		wn.cloak_alpha = 0.08
		ant_grid.add_child(wn)
		_warden_nodes[wc] = wn

	_exit_marker.position = ant_grid.grid_to_local(_exit_cell)
	vanguard.position = ant_grid.grid_to_local(_ship_cell)
	vanguard.rotation = Vector2(_ship_dir).angle() + PI * 0.5
	_update_status()
	if _stage_idx == 2:
		show_patron_quip("Mona · PC 06", "ONLY 1 REWIND LEFT! Scout carefully before launching!", Color("fcd34d"))
	elif _stage_idx == 3:
		show_patron_quip("Mona · PC 06", "ZERO REWINDS! A single crash wipes this vault's unbanked coins!", Color("fb7185"))


func _toggle_auto_fly() -> void:
	if _is_crashed:
		return
	_auto_fly = not _auto_fly
	_auto_timer = 0.20
	_update_status()


func _step_forward() -> void:
	if _is_crashed:
		SfxSynth.play("jam_buzz", 0.9, -9.0)
		return

	var old_pos: Vector2i = _ship_cell
	var old_dir: Vector2i = _ship_dir
	var prev_charged: bool = ant_grid.is_charged(old_pos)
	var res: Dictionary = ant_grid.step_ant(_ship_cell, _ship_dir)
	_ship_cell = Vector2i(res["pos"])
	_ship_dir = Vector2i(res["dir"])
	vanguard.rotation = Vector2(_ship_dir).angle() + PI * 0.5
	SfxSynth.play("cell_flip", 1.15, -10.0)

	var picked_coin: bool = false
	if _coin_nodes.has(_ship_cell):
		var coin: EgyptianPound = _coin_nodes[_ship_cell]
		_stage_pending_egp += 4
		picked_coin = true
		spawn_popup(ant_grid.to_global(coin.position), "VAULT +4 (BANK ON EXIT)", Palette.EGP_GOLD)
		SfxSynth.play("coin_pickup")
		coin.queue_free()
		_coin_nodes.erase(_ship_cell)

	_history.append({
		"pos": old_pos,
		"dir": old_dir,
		"prev_charged": prev_charged,
		"picked_coin": picked_coin,
		"coin_cell": _ship_cell,
	})

	# Check Chrono-Switch unlock (persists across Rewind — Braid Paradox mechanic!)
	if _switch_cell != Vector2i(-1, -1) and _ship_cell == _switch_cell and not _gate_unlocked:
		_gate_unlocked = true
		trigger_hitstop(0.04)
		SfxSynth.play("ui_confirm", 1.35, -6.0)
		spawn_popup(ant_grid.to_global(vanguard.position), "CHRONO GATE UNLOCKED! [Z] TO REWIND!", Color("38bdf8"))

	var hit_warden: bool = _warden_nodes.has(_ship_cell)
	var hit_oob: bool = not ant_grid.is_in_bounds(_ship_cell)
	var hit_locked_gate: bool = (_ship_cell == _exit_cell and not _gate_unlocked)

	if hit_oob or hit_warden or hit_locked_gate:
		_auto_fly = false
		_is_crashed = true
		if hit_warden:
			_revealed_traps[_ship_cell] = true
			(_warden_nodes[_ship_cell] as WardenDrone).cloak_alpha = 1.0
		vanguard.flash_hit()
		trigger_hitstop(0.05)
		trigger_shake(7.5)
		SfxSynth.play("pod_alarm", 0.95, -7.0)
		if _rewinds_left == 0:
			award_egp(-4)
			_crash_reset_timer = 0.45
			spawn_popup(ant_grid.to_global(vanguard.position), "WIPEOUT! NO UNDO LEFT!", Palette.WARDEN_CRIMSON)
			_update_status()
			return
		var crash_msg: String = "LASER GATE LOCKED! [Z] UNDO" if hit_locked_gate else "AMBUSHED! PRESS [Z] TO REWIND!"
		spawn_popup(ant_grid.to_global(vanguard.position), crash_msg, Color("fb7185"))
		_update_status()
		return

	if _ship_cell == _exit_cell and _gate_unlocked:
		var unused_bonus: int = 10 if _rewinds_left < 0 else mini(12, _rewinds_left * 3)
		var total_gained: int = award_egp(_stage_pending_egp + 10 + unused_bonus)
		spawn_popup(ant_grid.to_global(_exit_marker.position), "EXTRACTED +%d EGP!" % total_gained, Color("34d399"))
		SfxSynth.play("coin_pickup", 1.3, -5.0)
		if _stage_idx + 1 < STAGES.size():
			_load_stage(_stage_idx + 1)
		else:
			complete_minigame()
		return

	_update_status()


func _step_rewind() -> void:
	if _history.is_empty():
		SfxSynth.play("ui_click", 0.65, -11.0)
		return
	if _rewinds_left == 0:
		SfxSynth.play("pod_alarm", 0.7, -9.0)
		spawn_popup(ant_grid.to_global(vanguard.position), "NO REWINDS LEFT!", Color("fb7185"))
		return

	_auto_fly = false
	_is_crashed = false
	var snap: Dictionary = _history.pop_back()
	_ship_cell = Vector2i(snap["pos"])
	_ship_dir = Vector2i(snap["dir"])
	ant_grid.set_charged(_ship_cell, bool(snap["prev_charged"]))
	if bool(snap["picked_coin"]):
		var cc: Vector2i = Vector2i(snap["coin_cell"])
		_stage_pending_egp = maxi(0, _stage_pending_egp - 4)
		var coin := EgyptianPound.new()
		coin.position = ant_grid.grid_to_local(cc)
		ant_grid.add_child(coin)
		_coin_nodes[cc] = coin

	if _rewinds_left > 0:
		_rewinds_left -= 1
	_glitch_flash = 0.72
	vanguard.rotation = Vector2(_ship_dir).angle() + PI * 0.5
	SfxSynth.play("rewind_zip", 1.0, -7.0)
	spawn_popup(ant_grid.to_global(vanguard.position), "REWIND!", Color("38bdf8"))
	_update_status()


func _update_status() -> void:
	var st: Dictionary = STAGES[_stage_idx]
	var rw_txt: String = "∞" if _rewinds_left < 0 else str(_rewinds_left)
	var gate_txt: String = "OPEN" if _gate_unlocked else "LOCKED (Find Cyan Switch!)"
	status_label.text = "%s · Left: %s · Gate: %s · [Z] Rewind" % [str(st["label"]), rw_txt, gate_txt]
	auto_button.text = "Pause Fly" if _auto_fly else "Launch [Space]"
	auto_button.disabled = _is_crashed
	rewind_button.disabled = (_history.is_empty() or _rewinds_left == 0)
	rewind_button.text = "Rewind [Z] (%s)" % rw_txt


class _RewindGoal extends Node2D:
	var _mg: Node2D
	var _t: float = 0.0

	func _init(mg: Node2D) -> void:
		_mg = mg

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var pulse: float = 0.75 + 0.25 * sin(_t * 5.0)
		var col: Color = Color("34d399") if _mg._gate_unlocked else Color("f87171")
		draw_circle(Vector2.ZERO, 20.0, Color(col.r, col.g, col.b, 0.22 * pulse))
		draw_rect(Rect2(-16, -16, 32, 32), col, false, 3.0)
		draw_circle(Vector2.ZERO, 7.0, col.lightened(0.25))


class _HeistOverlayDrawer extends Node2D:
	var _mg: Node2D

	func _init(mg: Node2D) -> void:
		_mg = mg

	func _draw() -> void:
		# Subtle fog-of-war scanner ring around Vanguard (no ghost path spoilers!)
		var sp: Vector2 = _mg.ant_grid.grid_to_local(_mg._ship_cell)
		draw_arc(sp, float(_mg.ant_grid.cell_size) * 2.5, 0.0, TAU, 36, Color(0.22, 0.74, 0.97, 0.28), 2.0)

		# Chrono-Switch marker
		if _mg._switch_cell != Vector2i(-1, -1):
			var swp: Vector2 = _mg.ant_grid.grid_to_local(_mg._switch_cell)
			var scol: Color = Color("34d399") if _mg._gate_unlocked else Color("38bdf8")
			draw_arc(swp, 19.0, 0.0, TAU, 24, scol, 2.5)
			draw_circle(swp, 6.0, scol)

		# Revealed Chrono-Memory Ghosts (remembered ambushes)
		for tc: Vector2i in _mg._revealed_traps.keys():
			var tp: Vector2 = _mg.ant_grid.grid_to_local(tc)
			draw_arc(tp, 20.0, 0.0, TAU, 20, Color("fb7185"), 2.0)
