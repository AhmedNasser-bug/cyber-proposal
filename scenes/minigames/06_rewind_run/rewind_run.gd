extends MinigameBase
## Minigame 6: Rewind Run
## SCAMPER Lens: Reverse | HCI Principle: User control and freedom
## Fly through hazard fields on the reversible AntGrid; press [Z] or Rewind to undo step-by-step!
## Rewinds tighten across stages: Unlimited -> 3 -> 1 -> 0.

const STAGES: Array[Dictionary] = [
	{
		"rewinds": -1,
		"label": "Stage 1/4 · UNLIMITED Rewinds",
		"start": Vector2i(2, 4),
		"dir": Vector2i.RIGHT,
		"exit": Vector2i(8, 4),
		"charged": [Vector2i(2, 5), Vector2i(4, 5), Vector2i(5, 5), Vector2i(6, 5)],
		"coins": [Vector2i(4, 4), Vector2i(6, 4), Vector2i(7, 5)],
		"wardens": [Vector2i(3, 6), Vector2i(7, 6), Vector2i(5, 2)],
	},
	{
		"rewinds": 3,
		"label": "Stage 2/4 · 3 Rewinds Remaining",
		"start": Vector2i(2, 5),
		"dir": Vector2i.RIGHT,
		"exit": Vector2i(9, 3),
		"charged": [Vector2i(2, 6), Vector2i(4, 6), Vector2i(5, 6), Vector2i(7, 5), Vector2i(8, 5), Vector2i(9, 4)],
		"coins": [Vector2i(4, 5), Vector2i(7, 4), Vector2i(9, 4)],
		"wardens": [Vector2i(3, 7), Vector2i(6, 6), Vector2i(5, 3)],
	},
	{
		"rewinds": 1,
		"label": "Stage 3/4 · ONLY 1 Rewind!",
		"start": Vector2i(2, 2),
		"dir": Vector2i.RIGHT,
		"exit": Vector2i(9, 5),
		"charged": [Vector2i(3, 4), Vector2i(5, 6), Vector2i(6, 6), Vector2i(7, 6), Vector2i(8, 6)],
		"coins": [Vector2i(3, 3), Vector2i(5, 5), Vector2i(7, 5)],
		"wardens": [Vector2i(1, 3), Vector2i(3, 5), Vector2i(8, 7)],
	},
	{
		"rewinds": 0,
		"label": "Stage 4/4 · ZERO Rewinds! No Undo!",
		"start": Vector2i(2, 4),
		"dir": Vector2i.RIGHT,
		"exit": Vector2i(10, 4),
		"charged": [Vector2i(2, 5), Vector2i(4, 5), Vector2i(5, 5), Vector2i(6, 5), Vector2i(8, 5), Vector2i(9, 5)],
		"coins": [Vector2i(4, 4), Vector2i(6, 4), Vector2i(8, 4)],
		"wardens": [Vector2i(3, 6), Vector2i(7, 6), Vector2i(5, 2), Vector2i(9, 2)],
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
var _ship_cell: Vector2i = Vector2i(2, 4)
var _ship_dir: Vector2i = Vector2i.RIGHT
var _exit_cell: Vector2i = Vector2i(8, 4)
var _rewinds_left: int = -1
var _history_count: int = 0
var _auto_fly: bool = false
var _auto_timer: float = 0.0
var _glitch_flash: float = 0.0
var _coin_nodes: Dictionary[Vector2i, EgyptianPound] = {}
var _warden_nodes: Dictionary[Vector2i, WardenDrone] = {}
var _exit_marker: _RewindGoal = null


func _init() -> void:
	minigame_id = "mg_06_rewind_run"
	minigame_title = "Rewind Run"
	scamper_lens = "Reverse"
	hci_principle = "User control and freedom"
	hci_takeaway = "With unlimited undo you experimented boldly; with 1 or 0 rewinds every click felt paralyzing. Undo gives players freedom."


func _ready() -> void:
	super._ready()
	var strip := get_node_or_null("TopStrip") as PanelContainer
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

	_exit_marker = _RewindGoal.new()
	ant_grid.add_child(_exit_marker)
	_load_stage(0)


func _process(delta: float) -> void:
	super._process(delta)
	if _glitch_flash > 0.0:
		_glitch_flash = maxf(0.0, _glitch_flash - delta * 4.5)
		if rewind_glitch != null and rewind_glitch.material is ShaderMaterial:
			(rewind_glitch.material as ShaderMaterial).set_shader_parameter("intensity", _glitch_flash)

	if not is_running:
		return

	if _auto_fly:
		_auto_timer += delta
		if _auto_timer >= 0.28:
			_auto_timer = 0.0
			_step_forward()

	var target_pos: Vector2 = ant_grid.grid_to_local(_ship_cell)
	vanguard.position = vanguard.position.lerp(target_pos, clampf(delta * 16.0, 0.0, 1.0))


func _unhandled_input(event: InputEvent) -> void:
	if not is_running:
		return
	if event.is_action_pressed("fire"):
		_step_forward()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("rewind"):
		_step_rewind()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var cell: Vector2i = ant_grid.local_to_grid(ant_grid.to_local(mb.position))
			if ant_grid.is_in_bounds(cell) and cell != _ship_cell and cell != _exit_cell and not _warden_nodes.has(cell):
				ant_grid.toggle_cell(cell)
				SfxSynth.play("cell_flip", 1.05, -8.0)
				_refresh_ghost()


func _load_stage(idx: int) -> void:
	_stage_idx = idx
	_history_count = 0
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
		ant_grid.add_child(wn)
		_warden_nodes[wc] = wn

	_exit_marker.position = ant_grid.grid_to_local(_exit_cell)
	vanguard.position = ant_grid.grid_to_local(_ship_cell)
	vanguard.rotation = Vector2(_ship_dir).angle() + PI * 0.5
	_refresh_ghost()
	_update_status()


func _toggle_auto_fly() -> void:
	_auto_fly = not _auto_fly
	_auto_timer = 0.0
	_update_status()


func _step_forward() -> void:
	var res: Dictionary = ant_grid.step_ant(_ship_cell, _ship_dir)
	_ship_cell = Vector2i(res["pos"])
	_ship_dir = Vector2i(res["dir"])
	_history_count += 1
	vanguard.rotation = Vector2(_ship_dir).angle() + PI * 0.5
	SfxSynth.play("cell_flip", 1.15, -10.0)

	if not ant_grid.is_in_bounds(_ship_cell) or _warden_nodes.has(_ship_cell):
		_auto_fly = false
		vanguard.flash_hit()
		trigger_shake(7.0)
		SfxSynth.play("pod_alarm", 0.95, -7.0)
		if _rewinds_left == 0:
			award_egp(-10)
			spawn_popup(ant_grid.to_global(vanguard.position), "TRAPPED! RESET", Palette.WARDEN_CRIMSON)
			_load_stage(_stage_idx)
			return
		spawn_popup(ant_grid.to_global(vanguard.position), "DANGER! PRESS [Z] TO UNDO!", Color("fb7185"))
		_refresh_ghost()
		_update_status()
		return

	if _coin_nodes.has(_ship_cell):
		var coin: EgyptianPound = _coin_nodes[_ship_cell]
		var gained: int = award_egp(25)
		spawn_popup(ant_grid.to_global(coin.position), "+%d EGP" % gained, Palette.EGP_GOLD)
		SfxSynth.play("coin_pickup")
		coin.queue_free()
		_coin_nodes.erase(_ship_cell)

	if _ship_cell == _exit_cell:
		var unused_bonus: int = 25 if _rewinds_left < 0 else _rewinds_left * 15
		var total_gained: int = award_egp(45 + unused_bonus)
		spawn_popup(ant_grid.to_global(_exit_marker.position), "CLEAR +%d EGP" % total_gained, Color("34d399"))
		SfxSynth.play("shield_break")
		if _stage_idx + 1 < STAGES.size():
			_load_stage(_stage_idx + 1)
		else:
			complete_minigame()
		return

	_refresh_ghost()
	_update_status()


func _step_rewind() -> void:
	if _history_count <= 0:
		SfxSynth.play("ui_click", 0.65, -11.0)
		return
	if _rewinds_left == 0:
		SfxSynth.play("pod_alarm", 0.7, -9.0)
		spawn_popup(ant_grid.to_global(vanguard.position), "NO REWINDS LEFT!", Color("fb7185"))
		return

	_auto_fly = false
	var res: Dictionary = ant_grid.step_ant_reverse(_ship_cell, _ship_dir)
	_ship_cell = Vector2i(res["pos"])
	_ship_dir = Vector2i(res["dir"])
	_history_count -= 1
	if _rewinds_left > 0:
		_rewinds_left -= 1
	_glitch_flash = 0.75
	vanguard.rotation = Vector2(_ship_dir).angle() + PI * 0.5
	SfxSynth.play("rewind_zip", 1.0, -7.0)
	spawn_popup(ant_grid.to_global(vanguard.position), "REWIND", Color("38bdf8"))
	_refresh_ghost()
	_update_status()


func _refresh_ghost() -> void:
	var route: Array[Vector2i] = ant_grid.predict_path(_ship_cell, _ship_dir, 6)
	ant_grid.set_ghost_route(route)


func _update_status() -> void:
	var st: Dictionary = STAGES[_stage_idx]
	var rw_txt: String = "UNLIMITED" if _rewinds_left < 0 else str(_rewinds_left)
	status_label.text = "%s · Click cell, [Space] Step, [Z] Undo" % str(st["label"])
	auto_button.text = "Pause Fly" if _auto_fly else "Auto-Fly"
	rewind_button.disabled = (_history_count <= 0 or _rewinds_left == 0)
	rewind_button.text = "Rewind [Z] (%s)" % rw_txt


class _RewindGoal extends Node2D:
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var pulse: float = 0.75 + 0.25 * sin(_t * 5.0)
		draw_circle(Vector2.ZERO, 20.0, Color(0.20, 0.83, 0.60, 0.22 * pulse))
		draw_rect(Rect2(-16, -16, 32, 32), Color("34d399"), false, 3.0)
		draw_circle(Vector2.ZERO, 7.0, Color("6ee7b7"))
