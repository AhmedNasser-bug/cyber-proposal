extends MinigameBase
## Minigame 1: Autopilot Route
## SCAMPER Lens: Substitute | HCI Principle: Visibility of system status
## Steering is replaced by Langton's-ant rules; toggle teal cells to steer the Vanguard
## while the Ghost Route preview shrinks from 20 steps -> 11 steps -> 5 steps across stages.

const STAGES: Array[Dictionary] = [
	{
		"horizon": 20,
		"label": "Stage 1/3 · Full Radar (20-step Ghost)",
		"start": Vector2i(2, 4),
		"dir": Vector2i.RIGHT,
		"exit": Vector2i(10, 4),
		"charged": [Vector2i(2, 5), Vector2i(4, 5), Vector2i(5, 5), Vector2i(6, 5), Vector2i(8, 5), Vector2i(9, 5)],
		"shards": [Vector2i(4, 4), Vector2i(6, 4), Vector2i(8, 4), Vector2i(9, 5)],
		"wardens": [Vector2i(3, 6), Vector2i(7, 6), Vector2i(5, 2), Vector2i(10, 6)],
	},
	{
		"horizon": 11,
		"label": "Stage 2/3 · Narrow Radar (11-step Ghost)",
		"start": Vector2i(2, 5),
		"dir": Vector2i.RIGHT,
		"exit": Vector2i(11, 3),
		"charged": [Vector2i(2, 6), Vector2i(4, 6), Vector2i(5, 6), Vector2i(7, 5), Vector2i(8, 5), Vector2i(10, 4), Vector2i(11, 4)],
		"shards": [Vector2i(4, 5), Vector2i(7, 4), Vector2i(10, 3), Vector2i(11, 4)],
		"wardens": [Vector2i(3, 7), Vector2i(6, 6), Vector2i(9, 5), Vector2i(5, 3)],
	},
	{
		"horizon": 5,
		"label": "Stage 3/3 · Blind Fog! (5-step Ghost)",
		"start": Vector2i(2, 2),
		"dir": Vector2i.RIGHT,
		"exit": Vector2i(11, 6),
		"charged": [Vector2i(3, 4), Vector2i(5, 6), Vector2i(6, 6), Vector2i(7, 6), Vector2i(9, 6), Vector2i(10, 6)],
		"shards": [Vector2i(3, 3), Vector2i(5, 5), Vector2i(7, 5), Vector2i(9, 5)],
		"wardens": [Vector2i(1, 3), Vector2i(3, 5), Vector2i(8, 7), Vector2i(6, 3), Vector2i(10, 3)],
	},
]

const STEP_INTERVAL: float = 0.27
const FLIGHT_TOGGLE_COOLDOWN: float = 0.85

@onready var ant_grid: AntGrid = $AntGrid
@onready var status_label: Label = %StatusLabel
@onready var launch_button: Button = %LaunchButton
@onready var reset_button: Button = %ResetButton
@onready var vanguard: Vanguard = %Vanguard

var _stage_idx: int = 0
var _flying: bool = false
var _ship_cell: Vector2i = Vector2i(1, 4)
var _ship_dir: Vector2i = Vector2i.RIGHT
var _exit_cell: Vector2i = Vector2i(12, 4)
var _step_timer: float = 0.0
var _toggle_cooldown: float = 0.0
var _horizon: int = 20

var _shard_nodes: Dictionary[Vector2i, AetherShard] = {}
var _warden_nodes: Dictionary[Vector2i, WardenDrone] = {}
var _exit_marker: Node2D = null


func _init() -> void:
	minigame_id = "mg_01_autopilot_route"
	minigame_title = "Autopilot Route"
	scamper_lens = "Substitute"
	hci_principle = "Visibility of system status"
	hci_takeaway = "With a 20-step Ghost Route you planned calmly; at 5 steps ahead every turn felt blind. Visibility keeps players in control."


func _ready() -> void:
	super._ready()
	var hud_panel := get_node_or_null("TopStrip") as PanelContainer
	if hud_panel != null:
		hud_panel.theme = CyberTheme.get_theme()
	launch_button.pressed.connect(_toggle_launch)
	reset_button.pressed.connect(func() -> void: _load_stage(_stage_idx))

	_exit_marker = _ExitGateMarker.new()
	ant_grid.add_child(_exit_marker)
	_load_stage(0)


func _process(delta: float) -> void:
	super._process(delta)
	if not is_running:
		return

	if _toggle_cooldown > 0.0:
		_toggle_cooldown = maxf(0.0, _toggle_cooldown - delta)

	if _flying:
		_step_timer += delta
		if _step_timer >= STEP_INTERVAL:
			_step_timer = 0.0
			_advance_ship()
		var target_pos: Vector2 = ant_grid.grid_to_local(_ship_cell)
		vanguard.position = vanguard.position.lerp(target_pos, clampf(delta * 14.0, 0.0, 1.0))
	_update_status_line()


func _unhandled_input(event: InputEvent) -> void:
	if not is_running:
		return
	if event.is_action_pressed("fire"):
		_toggle_launch()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var local_pos: Vector2 = ant_grid.to_local(mb.position)
			var cell: Vector2i = ant_grid.local_to_grid(local_pos)
			_try_toggle_cell(cell)


func _load_stage(idx: int) -> void:
	_stage_idx = idx
	_flying = false
	_step_timer = 0.0
	_toggle_cooldown = 0.0
	ant_grid.clear_grid()

	for s: AetherShard in _shard_nodes.values():
		s.queue_free()
	_shard_nodes.clear()
	for w: WardenDrone in _warden_nodes.values():
		w.queue_free()
	_warden_nodes.clear()

	var st: Dictionary = STAGES[_stage_idx]
	_horizon = int(st["horizon"])
	_ship_cell = Vector2i(st["start"])
	_ship_dir = Vector2i(st["dir"])
	_exit_cell = Vector2i(st["exit"])

	for c: Vector2i in st["charged"]:
		ant_grid.set_charged(c, true)
	for sc: Vector2i in st["shards"]:
		var shard := AetherShard.new()
		shard.position = ant_grid.grid_to_local(sc)
		ant_grid.add_child(shard)
		_shard_nodes[sc] = shard
	for wc: Vector2i in st["wardens"]:
		var warden := WardenDrone.new()
		warden.position = ant_grid.grid_to_local(wc)
		ant_grid.add_child(warden)
		_warden_nodes[wc] = warden

	_exit_marker.position = ant_grid.grid_to_local(_exit_cell)
	vanguard.position = ant_grid.grid_to_local(_ship_cell)
	vanguard.rotation = Vector2(_ship_dir).angle() + PI * 0.5
	launch_button.text = "Launch [Space]"
	_refresh_ghost()
	_update_status_line()


func _try_toggle_cell(cell: Vector2i) -> void:
	if not ant_grid.is_in_bounds(cell):
		return
	if cell == _ship_cell or cell == _exit_cell or _warden_nodes.has(cell):
		return
	if _flying and _toggle_cooldown > 0.0:
		SfxSynth.play("ui_click", 0.6, -12.0)
		return
	ant_grid.toggle_cell(cell)
	SfxSynth.play("cell_flip", 1.1 if ant_grid.is_charged(cell) else 0.85, -8.0)
	if _flying:
		_toggle_cooldown = FLIGHT_TOGGLE_COOLDOWN
	_refresh_ghost()


func _toggle_launch() -> void:
	if _flying:
		return
	_flying = true
	_step_timer = 0.0
	launch_button.text = "Autopilot Active..."
	SfxSynth.play("ui_confirm", 1.15, -7.0)


func _advance_ship() -> void:
	var res: Dictionary = ant_grid.step_ant(_ship_cell, _ship_dir)
	_ship_cell = Vector2i(res["pos"])
	_ship_dir = Vector2i(res["dir"])
	vanguard.rotation = Vector2(_ship_dir).angle() + PI * 0.5

	if not ant_grid.is_in_bounds(_ship_cell):
		_on_crash("Out of Grid!")
		return

	if _warden_nodes.has(_ship_cell):
		var w: WardenDrone = _warden_nodes[_ship_cell]
		w.flash_hit()
		_on_crash("Warden Hit!")
		return

	if _shard_nodes.has(_ship_cell):
		var shard: AetherShard = _shard_nodes[_ship_cell]
		var gained: int = award_shards(30)
		spawn_popup(ant_grid.to_global(shard.position), "+%d" % gained, Palette.SHARD_AMBER)
		SfxSynth.play("shard_pickup")
		shard.queue_free()
		_shard_nodes.erase(_ship_cell)

	if _ship_cell == _exit_cell:
		var bonus: int = award_shards(65)
		spawn_popup(ant_grid.to_global(_exit_marker.position), "GATE +%d" % bonus, Color("34d399"))
		SfxSynth.play("shield_break")
		if _stage_idx + 1 < STAGES.size():
			_load_stage(_stage_idx + 1)
		else:
			complete_minigame()
		return

	_refresh_ghost()


func _on_crash(reason: String) -> void:
	vanguard.flash_hit()
	trigger_shake(8.0)
	SfxSynth.play("pod_alarm", 0.9, -8.0)
	award_shards(-10)
	spawn_popup(ant_grid.to_global(vanguard.position), reason, Palette.WARDEN_CRIMSON)
	_load_stage(_stage_idx)


func _refresh_ghost() -> void:
	var route: Array[Vector2i] = ant_grid.predict_path(_ship_cell, _ship_dir, _horizon)
	ant_grid.set_ghost_route(route)


func _update_status_line() -> void:
	var st: Dictionary = STAGES[_stage_idx]
	var cd_text: String = "Ready" if _toggle_cooldown <= 0.0 else "CD %.1fs" % _toggle_cooldown
	status_label.text = "%s · Click cells (%s)" % [str(st["label"]), cd_text]


class _ExitGateMarker extends Node2D:
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var pulse: float = 0.75 + 0.25 * sin(_t * 5.0)
		draw_circle(Vector2.ZERO, 22.0, Color(0.20, 0.83, 0.60, 0.22 * pulse))
		draw_rect(Rect2(-18, -18, 36, 36), Color("34d399"), false, 3.0)
		draw_circle(Vector2.ZERO, 8.0, Color("6ee7b7"))
