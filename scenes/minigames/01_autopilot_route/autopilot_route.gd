extends MinigameBase
## Minigame 1: Autopilot Route
## SCAMPER Lens: Substitute | HCI Principle: Visibility of system status
## Steering is replaced by Langton's-ant rules; toggle teal cells to steer the Vanguard
## while the Ghost Route preview shrinks from 20 steps -> 11 steps -> 5 steps across stages.

const STAGES: Array[Dictionary] = [
	{
		"horizon": 20,
		"label": "Stage 1/3 · Radar Range: 20",
		"start": Vector2i(2, 4),
		"dir": Vector2i.RIGHT,
		"exit": Vector2i(10, 4),
		"charged": [Vector2i(2, 5), Vector2i(4, 5), Vector2i(5, 5), Vector2i(6, 5), Vector2i(8, 5), Vector2i(9, 5)],
		"coins": [Vector2i(4, 4), Vector2i(6, 4), Vector2i(8, 4), Vector2i(9, 5)],
		"wardens": [Vector2i(3, 6), Vector2i(7, 6), Vector2i(5, 2), Vector2i(10, 6)],
	},
	{
		"horizon": 10,
		"label": "Stage 2/3 · Radar Range: 10",
		"start": Vector2i(2, 5),
		"dir": Vector2i.RIGHT,
		"exit": Vector2i(11, 3),
		"charged": [Vector2i(2, 6), Vector2i(4, 6), Vector2i(5, 6), Vector2i(7, 5), Vector2i(8, 5), Vector2i(10, 4), Vector2i(11, 4)],
		"coins": [Vector2i(4, 5), Vector2i(7, 4), Vector2i(10, 3), Vector2i(11, 4)],
		"wardens": [Vector2i(3, 7), Vector2i(6, 6), Vector2i(9, 5), Vector2i(5, 3)],
	},
	{
		"horizon": 5,
		"label": "Stage 3/3 · Radar Range: 5",
		"start": Vector2i(2, 2),
		"dir": Vector2i.RIGHT,
		"exit": Vector2i(11, 6),
		"charged": [Vector2i(3, 4), Vector2i(5, 6), Vector2i(6, 6), Vector2i(7, 6), Vector2i(9, 6), Vector2i(10, 6)],
		"coins": [Vector2i(3, 3), Vector2i(5, 5), Vector2i(7, 5), Vector2i(9, 5)],
		"wardens": [Vector2i(1, 3), Vector2i(3, 5), Vector2i(8, 7), Vector2i(6, 3), Vector2i(10, 3)],
	},
]

const STEP_INTERVAL: float = 0.27
const FLIGHT_TOGGLE_COOLDOWN: float = 0.45

@onready var ant_grid: AntGrid = $AntGrid
@onready var status_label: Label = %StatusLabel
@onready var sonar_button: Button = %SonarButton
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
var _sonar_charges: int = 2
var _sonar_boost_timer: float = 0.0
var _sonar_wave_t: float = 0.0
var _crash_freeze_timer: float = 0.0
var _crash_tile := Vector2i(-1, -1)
var _collected_stage_coins: Dictionary[int, Array] = {}

var _coin_nodes: Dictionary[Vector2i, EgyptianPound] = {}
var _warden_nodes: Dictionary[Vector2i, WardenDrone] = {}
var _exit_marker: Node2D = null
var _radar_overlay: _RadarOverlayDrawer = null


func _init() -> void:
	minigame_id = "mg_01_autopilot_route"
	minigame_title = "Autopilot Route"
	scamper_lens = "Substitute"
	hci_principle = "Visibility of system status"
	hci_takeaway = "With a 20-step Ghost Route you planned calmly; at 5 steps ahead every turn felt blind. Visibility keeps players in control."
	patron_name = "Kareem"
	pc_station_label = "PC 01"
	patron_win_line = "Koshary delivered piping hot! Here's your full cut, ya bashmohandes!"
	patron_fail_line = "My Talabat order went cold while the drone kissed a wall..."


func _ready() -> void:
	super._ready()
	var hud_panel := get_node_or_null("StripLayer/TopStrip") as PanelContainer
	if hud_panel != null:
		hud_panel.theme = CyberTheme.get_theme()
	launch_button.pressed.connect(_toggle_launch)
	sonar_button.pressed.connect(_trigger_sonar_ping)
	reset_button.pressed.connect(func() -> void: _load_stage(_stage_idx))

	_exit_marker = _ExitGateMarker.new()
	ant_grid.add_child(_exit_marker)
	_radar_overlay = _RadarOverlayDrawer.new(self)
	_radar_overlay.z_index = 18
	ant_grid.add_child(_radar_overlay)
	_load_stage(0)
	show_patron_quip("Kareem · PC 01", "Bend my delivery drone's grid route to the green gate! [Space] Launch · [E] Sonar · [Shift] Slow-Mo")


func _process(delta: float) -> void:
	super._process(delta)
	if not is_running or is_hitstopped():
		return

	if _crash_freeze_timer > 0.0:
		_crash_freeze_timer -= delta
		if _radar_overlay != null:
			_radar_overlay.queue_redraw()
		if _crash_freeze_timer <= 0.0:
			_crash_tile = Vector2i(-1, -1)
			_load_stage(_stage_idx)
		return

	if _toggle_cooldown > 0.0:
		_toggle_cooldown = maxf(0.0, _toggle_cooldown - delta)
	if _sonar_wave_t > 0.0:
		_sonar_wave_t = maxf(0.0, _sonar_wave_t - delta * 1.4)
	if _sonar_boost_timer > 0.0:
		_sonar_boost_timer = maxf(0.0, _sonar_boost_timer - delta)
		if _sonar_boost_timer <= 0.0:
			_refresh_ghost()

	if _flying:
		var time_scale: float = 1.0
		if Input.is_key_pressed(KEY_SHIFT):
			time_scale = 0.35
		elif Input.is_key_pressed(KEY_F):
			time_scale = 2.2
		_step_timer += delta * time_scale
		if _step_timer >= STEP_INTERVAL:
			_step_timer = 0.0
			_advance_ship()
		var target_pos: Vector2 = ant_grid.grid_to_local(_ship_cell)
		vanguard.position = vanguard.position.lerp(target_pos, clampf(delta * 16.0, 0.0, 1.0))

	if _radar_overlay != null:
		_radar_overlay.queue_redraw()
	_update_status_line()


func _unhandled_input(event: InputEvent) -> void:
	if not is_running or _crash_freeze_timer > 0.0:
		return
	if event is InputEventMouseMotion:
		var local_m: Vector2 = ant_grid.to_local((event as InputEventMouseMotion).position)
		ant_grid.hover_cell = ant_grid.local_to_grid(local_m)
	elif event.is_action_pressed("fire"):
		_toggle_launch()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_E:
		_trigger_sonar_ping()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var local_pos: Vector2 = ant_grid.to_local(mb.position)
			var cell: Vector2i = ant_grid.local_to_grid(local_pos)
			_try_toggle_cell(cell)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
			_trigger_sonar_ping()


func _load_stage(idx: int) -> void:
	_stage_idx = idx
	_flying = false
	_step_timer = 0.0
	_toggle_cooldown = 0.0
	_sonar_boost_timer = 0.0
	_sonar_charges = 2
	_crash_tile = Vector2i(-1, -1)
	ant_grid.clear_grid()

	for s: EgyptianPound in _coin_nodes.values():
		s.queue_free()
	_coin_nodes.clear()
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

	var already_collected: Array = _collected_stage_coins.get(_stage_idx, [])
	for sc: Vector2i in st["coins"]:
		if already_collected.has(sc):
			continue
		var coin := EgyptianPound.new()
		coin.position = ant_grid.grid_to_local(sc)
		ant_grid.add_child(coin)
		_coin_nodes[sc] = coin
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
	if _stage_idx == 2:
		show_patron_quip("Kareem · PC 01", "Wallahi my GPS signal just dropped to 5 tiles! Tap [E] Sonar or Shift Slow-Mo!", Color("fb7185"))


func _trigger_sonar_ping() -> void:
	if _sonar_charges <= 0:
		SfxSynth.play("ui_click", 0.65, -10.0)
		return
	_sonar_charges -= 1
	_sonar_boost_timer = 1.85
	_sonar_wave_t = 1.0
	SfxSynth.play("sonar_ping", 1.0, -6.0)
	spawn_popup(ant_grid.to_global(vanguard.position), "SONAR PING! (14 steps)", Color("38bdf8"))
	_refresh_ghost()


func _try_toggle_cell(cell: Vector2i) -> void:
	if not ant_grid.is_in_bounds(cell):
		return
	if (_flying and cell == _ship_cell) or cell == _exit_cell or _warden_nodes.has(cell):
		return
	if _flying and _toggle_cooldown > 0.0:
		SfxSynth.play("ui_click", 0.6, -12.0)
		return
	ant_grid.toggle_cell(cell)
	SfxSynth.play("cell_flip", 1.1 if ant_grid.is_charged(cell) else 0.85, -8.0)
	if _flying:
		_toggle_cooldown = FLIGHT_TOGGLE_COOLDOWN
		if cell == _ship_cell + _ship_dir:
			var bonus: int = award_egp(4)
			trigger_hitstop(0.035)
			SfxSynth.play("coin_pickup", 1.35, -7.0)
			spawn_popup(ant_grid.to_global(ant_grid.grid_to_local(cell)), "CLOSE CALL! +%d EGP" % bonus, Color("38bdf8"))
	_refresh_ghost()


func _toggle_launch() -> void:
	if _flying:
		return
	_flying = true
	_step_timer = STEP_INTERVAL * 0.78
	launch_button.text = "Autopilot Active..."
	SfxSynth.play("ui_confirm", 1.15, -7.0)


func _advance_ship() -> void:
	var res: Dictionary = ant_grid.step_ant(_ship_cell, _ship_dir)
	_ship_cell = Vector2i(res["pos"])
	_ship_dir = Vector2i(res["dir"])
	vanguard.rotation = Vector2(_ship_dir).angle() + PI * 0.5

	if not ant_grid.is_in_bounds(_ship_cell):
		_on_crash("Boundary Crash!")
		return

	if _warden_nodes.has(_ship_cell):
		var w: WardenDrone = _warden_nodes[_ship_cell]
		w.flash_hit()
		_on_crash("Warden Impact!")
		return

	if _coin_nodes.has(_ship_cell):
		var coin: EgyptianPound = _coin_nodes[_ship_cell]
		var gained: int = award_egp(5)
		spawn_popup(ant_grid.to_global(coin.position), "+%d EGP" % gained, Palette.EGP_GOLD)
		SfxSynth.play("coin_pickup")
		if not _collected_stage_coins.has(_stage_idx):
			_collected_stage_coins[_stage_idx] = []
		_collected_stage_coins[_stage_idx].append(_ship_cell)
		coin.queue_free()
		_coin_nodes.erase(_ship_cell)

	if _ship_cell == _exit_cell:
		var bonus: int = award_egp(14)
		spawn_popup(ant_grid.to_global(_exit_marker.position), "GATE +%d EGP" % bonus, Color("34d399"))
		SfxSynth.play("coin_pickup", 1.25, -5.0)
		if _stage_idx + 1 < STAGES.size():
			_load_stage(_stage_idx + 1)
		else:
			var speed_bonus: int = clampi(int(time_remaining * 0.25), 0, 10)
			if speed_bonus > 0:
				award_egp(speed_bonus)
			complete_minigame()
		return

	_refresh_ghost()


func _on_crash(reason: String) -> void:
	_flying = false
	vanguard.flash_hit()
	trigger_hitstop(0.05)
	trigger_shake(8.5)
	SfxSynth.play("pod_alarm", 0.9, -8.0)
	award_egp(-4)
	_crash_tile = _ship_cell
	_crash_freeze_timer = 0.45
	spawn_popup(ant_grid.to_global(vanguard.position), reason, Palette.WARDEN_CRIMSON)


func _refresh_ghost() -> void:
	var eff_horizon: int = maxi(_horizon, 14) if _sonar_boost_timer > 0.0 else _horizon
	var hazards: Array[Vector2i] = []
	for wc: Vector2i in _warden_nodes.keys():
		hazards.append(wc)
	var coins: Array[Vector2i] = []
	for cc: Vector2i in _coin_nodes.keys():
		coins.append(cc)
	var info: Dictionary = ant_grid.predict_route_info(_ship_cell, _ship_dir, eff_horizon, hazards, _exit_cell, coins)
	ant_grid.set_ghost_route_info(info)


func _update_status_line() -> void:
	var st: Dictionary = STAGES[_stage_idx]
	var eff_h: int = maxi(_horizon, 14) if _sonar_boost_timer > 0.0 else _horizon
	var cd_text: String = "Ready" if _toggle_cooldown <= 0.0 else "CD %.1fs" % _toggle_cooldown
	var hold_hint: String = "SLOW-MO" if Input.is_key_pressed(KEY_SHIFT) else ("TURBO" if Input.is_key_pressed(KEY_F) else cd_text)
	status_label.text = "%s (Live:%d) · %s · [Shift] Slow [F] Fast" % [str(st["label"]), eff_h, hold_hint]
	if sonar_button != null:
		sonar_button.text = "Sonar [E] (%d)" % _sonar_charges
		sonar_button.disabled = (_sonar_charges <= 0)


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


class _RadarOverlayDrawer extends Node2D:
	var _mg: Node2D

	func _init(mg: Node2D) -> void:
		_mg = mg

	func _draw() -> void:
		var ship_p: Vector2 = _mg.vanguard.position
		var grid_sz: Vector2 = _mg.ant_grid.get_pixel_size()
		# Diegetic radar fog aura around grid borders on narrower radar stages
		if _mg._horizon <= 10 and _mg._sonar_boost_timer <= 0.0:
			var rad: float = 280.0 if _mg._horizon == 10 else 170.0
			draw_arc(ship_p, rad, 0.0, TAU, 48, Color(0.22, 0.74, 0.97, 0.25), 2.0)

		# Expanding Sonar wave
		if _mg._sonar_wave_t > 0.0:
			var sr: float = (1.0 - _mg._sonar_wave_t) * 420.0
			draw_arc(ship_p, sr, 0.0, TAU, 48, Color(0.22, 0.88, 0.98, _mg._sonar_wave_t), 3.2)

		# Crash tile freeze highlight
		if _mg._crash_freeze_timer > 0.0 and _mg.ant_grid.is_in_bounds(_mg._crash_tile):
			var cp: Vector2 = _mg.ant_grid.grid_to_local(_mg._crash_tile)
			draw_circle(cp, 22.0, Color(0.95, 0.2, 0.28, 0.45))
			draw_line(cp + Vector2(-12, -12), cp + Vector2(12, 12), Color("f87171"), 3.5)
			draw_line(cp + Vector2(12, -12), cp + Vector2(-12, 12), Color("f87171"), 3.5)

		# Cursor radial flip cooldown ring while flying
		if _mg._flying and _mg._toggle_cooldown > 0.0:
			var mp: Vector2 = _mg.ant_grid.get_local_mouse_position()
			if Rect2(Vector2.ZERO, grid_sz).has_point(mp):
				var frac: float = clampf(_mg._toggle_cooldown / 0.45, 0.0, 1.0)
				draw_arc(mp, 16.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - frac), 24, Color("38bdf8"), 2.8)
