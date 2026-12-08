extends MinigameBase
## Minigame 3: Color Code
## SCAMPER Lens: Adapt | HCI Principle: Consistency
## Race through zone-tile sectors (lane=safe, rush=green speed, push=purple shove, mirror=magenta invert).
## Sector 3 corrupts color consistency: green shoves and purple boosts!

@onready var ant_grid: AntGrid = $AntGrid
@onready var vanguard: Vanguard = %Vanguard
@onready var status_label: Label = %StatusLabel
@onready var legend_label: Label = %LegendLabel
@onready var glitch_rect: ColorRect = %GlitchOverlay

var _sector: int = 0
var _corrupted: bool = false
var _betrayal_triggered: bool = false
var _exit_cell: Vector2i = Vector2i(13, 4)
var _exit_marker: Node2D = null
var _coins: Array[EgyptianPound] = []
var _wardens: Array[Dictionary] = []
var _streaks: Array[Dictionary] = []
var _streak_drawer: _StreakDrawer = null
var _invuln_timer: float = 0.0
var _vel: Vector2 = Vector2.ZERO
var _rush_linger: float = 0.0
var _mirror_latch: float = 0.0
var _t: float = 0.0


func _init() -> void:
	minigame_id = "mg_03_color_code"
	minigame_title = "Color Code"
	scamper_lens = "Adapt"
	hci_principle = "Consistency"
	hci_takeaway = "Sectors 1 & 2 taught you green = speed and purple = shove. When Sector 3 swapped them silently, your reflexes betrayed you."
	patron_name = "Tarek"
	pc_station_label = "PC 03"
	patron_win_line = "Wallahi that Sector 3 flip caught me too — clean recovery dash!"
	patron_fail_line = "Sector 3 jammed our speedrun record into the bulkhead..."


func _ready() -> void:
	super._ready()
	var strip := get_node_or_null("StripLayer/TopStrip") as PanelContainer
	if strip != null:
		strip.theme = CyberTheme.get_theme()
	var bot := get_node_or_null("StripLayer/BottomLegend") as PanelContainer
	if bot != null:
		bot.theme = CyberTheme.get_theme()

	if glitch_rect != null and ResourceLoader.exists("res://assets/shaders/glitch_corrupt.gdshader"):
		var mat := ShaderMaterial.new()
		mat.shader = ResourceLoader.load("res://assets/shaders/glitch_corrupt.gdshader") as Shader
		mat.set_shader_parameter("intensity", 0.0)
		glitch_rect.material = mat

	_streak_drawer = _StreakDrawer.new(self)
	_streak_drawer.z_index = 8
	ant_grid.add_child(_streak_drawer)

	_exit_marker = _SectorPortal.new()
	ant_grid.add_child(_exit_marker)
	_load_sector(0)
	show_patron_quip("Tarek · PC 03", "Speedrun these sector tracks with WASD! Green zooms, Purple conveys, Magenta flips steering!")


func _process(delta: float) -> void:
	super._process(delta)
	_t += delta
	for i: int in range(_streaks.size() - 1, -1, -1):
		var st: Dictionary = _streaks[i]
		st["life"] = float(st["life"]) - delta
		if float(st["life"]) <= 0.0:
			_streaks.remove_at(i)
	if _streak_drawer != null:
		_streak_drawer.queue_redraw()

	if not is_running or is_hitstopped():
		return

	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)
	if _rush_linger > 0.0:
		_rush_linger = maxf(0.0, _rush_linger - delta)
	if _mirror_latch > 0.0:
		_mirror_latch = maxf(0.0, _mirror_latch - delta)

	var input_dir := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
	)
	if input_dir.length_squared() > 1.0:
		input_dir = input_dir.normalized()

	var ship_cell: Vector2i = ant_grid.local_to_grid(vanguard.position)
	var zone: AntGrid.ZoneType = ant_grid.get_zone(ship_cell)
	var speed: float = 220.0
	var push_vec := Vector2.ZERO
	var boosting: bool = false

	if zone == AntGrid.ZoneType.MIRROR:
		_mirror_latch = 0.55
	if _mirror_latch > 0.0:
		input_dir = -input_dir

	if zone == AntGrid.ZoneType.RUSH:
		if _corrupted and not _betrayal_triggered:
			_trigger_silent_betrayal()
		if not _corrupted:
			_rush_linger = 0.24
			boosting = true
		else:
			# Uniform perpendicular shove down into Warden patrol lane (no opposing-row 60Hz jitter!)
			push_vec = Vector2(0.0, 285.0)
	elif zone == AntGrid.ZoneType.PUSH:
		if _corrupted and not _betrayal_triggered:
			_trigger_silent_betrayal()
		if not _corrupted:
			push_vec = Vector2(ant_grid.get_push_dir(ship_cell)) * 275.0
		else:
			speed = 425.0
			boosting = true
	elif zone == AntGrid.ZoneType.LANE:
		speed = 250.0

	if _rush_linger > 0.0 and not _corrupted:
		speed = 395.0
		boosting = true

	var target_vel: Vector2 = input_dir * speed + push_vec
	_vel = _vel.lerp(target_vel, clampf(delta * 13.0, 0.0, 1.0))

	var grid_px: Vector2 = ant_grid.get_pixel_size()
	var old_pos: Vector2 = vanguard.position
	var try_x: float = clampf(old_pos.x + _vel.x * delta, 20.0, grid_px.x - 20.0)
	var cx: Vector2i = ant_grid.local_to_grid(Vector2(try_x, old_pos.y))
	if ant_grid.get_zone(cx) != AntGrid.ZoneType.WALL:
		vanguard.position.x = try_x
	else:
		_vel.x = 0.0

	var try_y: float = clampf(old_pos.y + _vel.y * delta, 20.0, grid_px.y - 20.0)
	var cy: Vector2i = ant_grid.local_to_grid(Vector2(vanguard.position.x, try_y))
	if ant_grid.get_zone(cy) != AntGrid.ZoneType.WALL:
		vanguard.position.y = try_y
	else:
		_vel.y = 0.0

	if _vel.length_squared() > 16.0:
		vanguard.rotation = _vel.angle() + PI * 0.5
		if boosting and _streaks.size() < 18:
			_streaks.append({
				"pos": vanguard.position,
				"dir": _vel.normalized(),
				"color": Palette.ZONE_PUSH_PURPLE if _corrupted else Palette.ZONE_RUSH_GREEN,
				"life": 0.24,
			})

	for i: int in range(_coins.size() - 1, -1, -1):
		var sh: EgyptianPound = _coins[i]
		if vanguard.position.distance_to(sh.position) <= 28.0:
			var gained: int = award_egp(4)
			spawn_popup(ant_grid.to_global(sh.position), "+%d EGP" % gained, Palette.EGP_GOLD)
			SfxSynth.play("coin_pickup")
			sh.queue_free()
			_coins.remove_at(i)

	for w: Dictionary in _wardens:
		var wn: WardenDrone = w["node"]
		var base_p: Vector2 = Vector2(w["base"])
		var amp: Vector2 = Vector2(w["amp"])
		wn.position = base_p + amp * sin(_t * float(w["freq"]) + float(w["phase"]))
		if _invuln_timer <= 0.0 and vanguard.position.distance_to(wn.position) <= 27.0:
			_invuln_timer = 1.1
			vanguard.flash_hit()
			wn.flash_hit()
			trigger_hitstop(0.045)
			trigger_shake(7.5)
			SfxSynth.play("pod_alarm")
			award_egp(-6)
			spawn_popup(ant_grid.to_global(vanguard.position), "-6 EGP HIT!", Palette.WARDEN_CRIMSON)

	if vanguard.position.distance_to(_exit_marker.position) <= 30.0:
		var bonus: int = award_egp(10)
		spawn_popup(ant_grid.to_global(_exit_marker.position), "SECTOR +%d EGP" % bonus, Color("34d399"))
		SfxSynth.play("coin_pickup", 1.2, -5.0)
		if _sector + 1 < 3:
			_load_sector(_sector + 1)
		else:
			var time_bonus: int = clampi(int(time_remaining * 0.4), 0, 14)
			if time_bonus > 0:
				award_egp(time_bonus)
			complete_minigame()


func _trigger_silent_betrayal() -> void:
	_betrayal_triggered = true
	ant_grid.corrupted_visual = true
	if glitch_rect != null and glitch_rect.material is ShaderMaterial:
		var mat := glitch_rect.material as ShaderMaterial
		mat.set_shader_parameter("intensity", 0.22)
		mat.set_shader_parameter("scan_jitter", 0.008)
		mat.set_shader_parameter("rgb_split", 0.004)
	trigger_hitstop(0.07)
	trigger_shake(9.0)
	SfxSynth.play("glitch_buzz", 1.0, -6.0)
	spawn_popup(ant_grid.to_global(vanguard.position), "SIGNAL BETRAYAL!!", Color("fb7185"))
	status_label.text = "SECTOR 3/3 · COLORS INVERTED!! Ride PURPLE Turbo to Exit!"
	status_label.add_theme_color_override("font_color", Color("fb7185"))
	legend_label.text = "[GREEN: SHOVE!!]  ·  [PURPLE: OVERDRIVE!!]  ·  [MAGENTA: MIRROR]"
	legend_label.add_theme_color_override("font_color", Color("fb7185"))
	show_patron_quip("Tarek · PC 03", "WALLAHI GREEN JUST SHOVED YOU!! PURPLE IS TURBO NOW — ADAPT!", Color("fb7185"))


func _load_sector(idx: int) -> void:
	_sector = idx
	_corrupted = (_sector == 2)
	_betrayal_triggered = false
	_vel = Vector2.ZERO
	_rush_linger = 0.0
	_mirror_latch = 0.0
	ant_grid.clear_grid()
	# Keep Sector 3 visually clean BEFORE touching Green/Purple for a true consistency ambush!
	ant_grid.corrupted_visual = false

	if glitch_rect != null and glitch_rect.material is ShaderMaterial:
		var mat := glitch_rect.material as ShaderMaterial
		mat.set_shader_parameter("intensity", 0.0)

	for sh: EgyptianPound in _coins:
		sh.queue_free()
	_coins.clear()
	for w: Dictionary in _wardens:
		var wn: WardenDrone = w["node"]
		wn.queue_free()
	_wardens.clear()

	vanguard.position = ant_grid.grid_to_local(Vector2i(0, 4))
	_exit_cell = Vector2i(13, 4)
	_exit_marker.position = ant_grid.grid_to_local(_exit_cell)

	var coin_cells: Array[Vector2i] = []
	var warden_specs: Array[Dictionary] = []

	if _sector == 0:
		# Forced S-chicane with steel WALL bulkheads (no Row 0 cheese!)
		for wy: int in range(0, 4):
			ant_grid.set_zone(Vector2i(4, wy), AntGrid.ZoneType.WALL)
		for wy2: int in range(4, 9):
			ant_grid.set_zone(Vector2i(8, wy2), AntGrid.ZoneType.WALL)
		for rx: int in [1, 2, 3]:
			ant_grid.set_zone(Vector2i(rx, 4), AntGrid.ZoneType.RUSH)
		for lx: int in [1, 2, 3]:
			ant_grid.set_zone(Vector2i(lx, 5), AntGrid.ZoneType.LANE)
		for py: int in [4, 5, 6]:
			ant_grid.set_zone(Vector2i(6, py), AntGrid.ZoneType.PUSH, Vector2i.UP)
			ant_grid.set_zone(Vector2i(7, py), AntGrid.ZoneType.PUSH, Vector2i.UP)
		for rx2: int in [8, 9, 10, 11]:
			ant_grid.set_zone(Vector2i(rx2, 2), AntGrid.ZoneType.RUSH)
		coin_cells = [Vector2i(3, 4), Vector2i(5, 6), Vector2i(6, 3), Vector2i(10, 2), Vector2i(12, 4)]
		warden_specs = [
			{"cell": Vector2i(5, 5), "amp": Vector2(0, 82), "freq": 2.2, "phase": 0.0},
			{"cell": Vector2i(11, 5), "amp": Vector2(0, 85), "freq": 2.5, "phase": 1.3},
		]
	elif _sector == 1:
		# Forced Magenta Mirror chamber -> Purple Push Express -> Green Finish
		for wy: int in range(0, 3):
			ant_grid.set_zone(Vector2i(4, wy), AntGrid.ZoneType.WALL)
		for wy2: int in range(6, 9):
			ant_grid.set_zone(Vector2i(4, wy2), AntGrid.ZoneType.WALL)
		for wy3: int in range(0, 4):
			ant_grid.set_zone(Vector2i(9, wy3), AntGrid.ZoneType.WALL)
		ant_grid.set_zone(Vector2i(2, 4), AntGrid.ZoneType.RUSH)
		for mx: int in [4, 5]:
			for my: int in [3, 4, 5]:
				ant_grid.set_zone(Vector2i(mx, my), AntGrid.ZoneType.MIRROR)
		for px: int in [8, 9, 10]:
			ant_grid.set_zone(Vector2i(px, 6), AntGrid.ZoneType.PUSH, Vector2i.RIGHT)
		for rx: int in [11, 12]:
			ant_grid.set_zone(Vector2i(rx, 4), AntGrid.ZoneType.RUSH)
		coin_cells = [Vector2i(2, 4), Vector2i(5, 3), Vector2i(7, 6), Vector2i(10, 6), Vector2i(12, 4)]
		warden_specs = [
			{"cell": Vector2i(7, 3), "amp": Vector2(0, 85), "freq": 2.4, "phase": 0.5},
			{"cell": Vector2i(11, 2), "amp": Vector2(0, 95), "freq": 2.7, "phase": 1.8},
			{"cell": Vector2i(9, 7), "amp": Vector2(70, 0), "freq": 2.2, "phase": 2.4},
		]
	else:
		# Sector 3: Top ceiling WALL forces entry onto inviting Green highway above Warden lane,
		# then Purple Overdrive corridor along bottom-right leads to Exit!
		for wx: int in range(2, 12):
			ant_grid.set_zone(Vector2i(wx, 0), AntGrid.ZoneType.WALL)
			ant_grid.set_zone(Vector2i(wx, 1), AntGrid.ZoneType.WALL)
		ant_grid.set_zone(Vector2i(6, 7), AntGrid.ZoneType.WALL)
		ant_grid.set_zone(Vector2i(6, 8), AntGrid.ZoneType.WALL)
		ant_grid.set_zone(Vector2i(10, 2), AntGrid.ZoneType.WALL)
		ant_grid.set_zone(Vector2i(10, 3), AntGrid.ZoneType.WALL)
		for gx: int in [2, 3, 4, 5]:
			ant_grid.set_zone(Vector2i(gx, 2), AntGrid.ZoneType.RUSH)
			ant_grid.set_zone(Vector2i(gx, 3), AntGrid.ZoneType.RUSH)
		for px: int in [7, 8, 9, 10, 11]:
			ant_grid.set_zone(Vector2i(px, 6), AntGrid.ZoneType.PUSH, Vector2i.RIGHT)
		ant_grid.set_zone(Vector2i(11, 5), AntGrid.ZoneType.PUSH, Vector2i.UP)
		ant_grid.set_zone(Vector2i(3, 5), AntGrid.ZoneType.MIRROR)
		coin_cells = [Vector2i(3, 2), Vector2i(5, 2), Vector2i(7, 6), Vector2i(9, 6), Vector2i(12, 4)]
		warden_specs = [
			{"cell": Vector2i(4, 5), "amp": Vector2(85, 0), "freq": 2.4, "phase": 0.0},
			{"cell": Vector2i(8, 4), "amp": Vector2(0, 75), "freq": 2.6, "phase": 1.4},
			{"cell": Vector2i(11, 3), "amp": Vector2(0, 82), "freq": 2.8, "phase": 2.2},
		]

	for sc: Vector2i in coin_cells:
		var sh := EgyptianPound.new()
		sh.position = ant_grid.grid_to_local(sc)
		ant_grid.add_child(sh)
		_coins.append(sh)

	for ws: Dictionary in warden_specs:
		var wn := WardenDrone.new()
		var bp: Vector2 = ant_grid.grid_to_local(Vector2i(ws["cell"]))
		wn.position = bp
		ant_grid.add_child(wn)
		_wardens.append({
			"node": wn,
			"base": bp,
			"amp": ws["amp"],
			"freq": ws["freq"],
			"phase": ws["phase"],
		})

	status_label.text = "Sector %d/3 · Reach Exit Portal [WASD]" % (_sector + 1)
	status_label.add_theme_color_override("font_color", Color("93c5fd"))
	legend_label.text = "[GREEN: RUSH SPEED]  ·  [PURPLE: PUSH]  ·  [MAGENTA: MIRROR]  ·  [GREY: LANE]"
	legend_label.add_theme_color_override("font_color", Color("cbd5e1"))


class _StreakDrawer extends Node2D:
	var _mg: Node2D

	func _init(mg: Node2D) -> void:
		_mg = mg

	func _draw() -> void:
		for st: Dictionary in _mg._streaks:
			var p: Vector2 = Vector2(st["pos"])
			var d: Vector2 = Vector2(st["dir"])
			var a: float = clampf(float(st["life"]) / 0.24, 0.0, 1.0)
			var c: Color = Color(st["color"])
			c.a = a * 0.78
			draw_line(p, p - d * 24.0, c, 3.0)
		if _mg._mirror_latch > 0.0:
			var sp: Vector2 = _mg.vanguard.position
			draw_arc(sp, 24.0, _mg._t * 6.0, _mg._t * 6.0 + PI * 1.4, 20, Palette.ZONE_MIRROR_MAGENTA, 2.6)


class _SectorPortal extends Node2D:
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var r: float = 19.0 + sin(_t * 6.0) * 3.0
		draw_circle(Vector2.ZERO, r, Color(0.20, 0.83, 0.60, 0.25))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 24, Color("34d399"), 3.0)
		draw_circle(Vector2.ZERO, 8.0, Color("a7f3d0"))
