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
var _exit_cell: Vector2i = Vector2i(13, 4)
var _exit_marker: Node2D = null
var _shards: Array[AetherShard] = []
var _wardens: Array[Dictionary] = []
var _streaks: Array[Dictionary] = []
var _streak_drawer: _StreakDrawer = null
var _invuln_timer: float = 0.0
var _t: float = 0.0


func _init() -> void:
	minigame_id = "mg_03_color_code"
	minigame_title = "Color Code"
	scamper_lens = "Adapt"
	hci_principle = "Consistency"
	hci_takeaway = "Sectors 1 & 2 taught you green = speed and purple = shove. When Sector 3 swapped them silently, your reflexes betrayed you."


func _ready() -> void:
	super._ready()
	var strip := get_node_or_null("TopStrip") as PanelContainer
	if strip != null:
		strip.theme = CyberTheme.get_theme()
	var bot := get_node_or_null("BottomLegend") as PanelContainer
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

	if not is_running:
		return

	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)

	var input_dir := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
	)
	if input_dir.length_squared() > 1.0:
		input_dir = input_dir.normalized()

	var ship_cell: Vector2i = ant_grid.local_to_grid(vanguard.position)
	var zone: AntGrid.ZoneType = ant_grid.get_zone(ship_cell)
	var speed: float = 215.0
	var push_vec := Vector2.ZERO
	var boosting: bool = false

	if zone == AntGrid.ZoneType.MIRROR:
		input_dir = -input_dir
	elif zone == AntGrid.ZoneType.RUSH:
		if not _corrupted:
			speed = 395.0
			boosting = true
		else:
			push_vec = Vector2(0.0, -290.0 if ship_cell.y >= 4 else 290.0)
	elif zone == AntGrid.ZoneType.PUSH:
		if not _corrupted:
			push_vec = Vector2(ant_grid.get_push_dir(ship_cell)) * 280.0
		else:
			speed = 430.0
			boosting = true
	elif zone == AntGrid.ZoneType.LANE:
		speed = 250.0

	var vel: Vector2 = input_dir * speed + push_vec
	var grid_px: Vector2 = ant_grid.get_pixel_size()
	vanguard.position.x = clampf(vanguard.position.x + vel.x * delta, 20.0, grid_px.x - 20.0)
	vanguard.position.y = clampf(vanguard.position.y + vel.y * delta, 20.0, grid_px.y - 20.0)
	if vel.length_squared() > 10.0:
		vanguard.rotation = vel.angle() + PI * 0.5
		if boosting and _streaks.size() < 16:
			_streaks.append({
				"pos": vanguard.position,
				"dir": vel.normalized(),
				"color": Palette.ZONE_PUSH_PURPLE if _corrupted else Palette.ZONE_RUSH_GREEN,
				"life": 0.22,
			})

	for i: int in range(_shards.size() - 1, -1, -1):
		var sh: AetherShard = _shards[i]
		if vanguard.position.distance_to(sh.position) <= 28.0:
			var gained: int = award_shards(25)
			spawn_popup(ant_grid.to_global(sh.position), "+%d" % gained, Palette.SHARD_AMBER)
			SfxSynth.play("shard_pickup")
			sh.queue_free()
			_shards.remove_at(i)

	for w: Dictionary in _wardens:
		var wn: WardenDrone = w["node"]
		var base_p: Vector2 = Vector2(w["base"])
		var amp: Vector2 = Vector2(w["amp"])
		wn.position = base_p + amp * sin(_t * float(w["freq"]) + float(w["phase"]))
		if _invuln_timer <= 0.0 and vanguard.position.distance_to(wn.position) <= 27.0:
			_invuln_timer = 1.1
			vanguard.flash_hit()
			wn.flash_hit()
			trigger_shake(7.5)
			SfxSynth.play("pod_alarm")
			award_shards(-15)
			spawn_popup(ant_grid.to_global(vanguard.position), "-15 HIT!", Palette.WARDEN_CRIMSON)

	if vanguard.position.distance_to(_exit_marker.position) <= 30.0:
		var bonus: int = award_shards(55)
		spawn_popup(ant_grid.to_global(_exit_marker.position), "SECTOR +%d" % bonus, Color("34d399"))
		SfxSynth.play("shield_break")
		if _sector + 1 < 3:
			_load_sector(_sector + 1)
		else:
			complete_minigame()


func _load_sector(idx: int) -> void:
	_sector = idx
	_corrupted = (_sector == 2)
	ant_grid.clear_grid()
	ant_grid.corrupted_visual = _corrupted

	if glitch_rect != null and glitch_rect.material is ShaderMaterial:
		var mat := glitch_rect.material as ShaderMaterial
		mat.set_shader_parameter("intensity", 0.28 if _corrupted else 0.0)
		mat.set_shader_parameter("scan_jitter", 0.008)
		mat.set_shader_parameter("rgb_split", 0.004)

	for sh: AetherShard in _shards:
		sh.queue_free()
	_shards.clear()
	for w: Dictionary in _wardens:
		var wn: WardenDrone = w["node"]
		wn.queue_free()
	_wardens.clear()

	vanguard.position = ant_grid.grid_to_local(Vector2i(0, 4))
	_exit_cell = Vector2i(13, 4)
	_exit_marker.position = ant_grid.grid_to_local(_exit_cell)

	for x: int in range(2, 12):
		if _sector == 0:
			if x in [2, 3, 4]:
				ant_grid.set_zone(Vector2i(x, 4), AntGrid.ZoneType.RUSH)
				ant_grid.set_zone(Vector2i(x, 3), AntGrid.ZoneType.LANE)
			elif x in [6, 7]:
				ant_grid.set_zone(Vector2i(x, 4), AntGrid.ZoneType.PUSH, Vector2i.DOWN)
				ant_grid.set_zone(Vector2i(x, 5), AntGrid.ZoneType.PUSH, Vector2i.RIGHT)
			elif x in [9, 10]:
				ant_grid.set_zone(Vector2i(x, 5), AntGrid.ZoneType.RUSH)
		elif _sector == 1:
			if x in [2, 3]:
				ant_grid.set_zone(Vector2i(x, 4), AntGrid.ZoneType.RUSH)
			elif x in [5, 6]:
				ant_grid.set_zone(Vector2i(x, 4), AntGrid.ZoneType.MIRROR)
				ant_grid.set_zone(Vector2i(x, 2), AntGrid.ZoneType.LANE)
			elif x in [8, 9, 10]:
				ant_grid.set_zone(Vector2i(x, 2), AntGrid.ZoneType.RUSH)
				ant_grid.set_zone(Vector2i(x, 4), AntGrid.ZoneType.PUSH, Vector2i.UP)
		else:
			SfxSynth.play("glitch_buzz", 1.0, -7.0)
			if x in [2, 3, 4, 5]:
				ant_grid.set_zone(Vector2i(x, 4), AntGrid.ZoneType.RUSH)
				ant_grid.set_zone(Vector2i(x, 3), AntGrid.ZoneType.RUSH)
			if x in [7, 8, 9, 10]:
				ant_grid.set_zone(Vector2i(x, 5), AntGrid.ZoneType.PUSH, Vector2i.DOWN)
				ant_grid.set_zone(Vector2i(x, 4), AntGrid.ZoneType.PUSH, Vector2i.RIGHT)
			ant_grid.set_zone(Vector2i(6, 2), AntGrid.ZoneType.MIRROR)

	var shard_cells: Array[Vector2i] = [
		Vector2i(3, 4), Vector2i(5, 2), Vector2i(7, 5), Vector2i(10, 4), Vector2i(11, 3)
	]
	for sc: Vector2i in shard_cells:
		var sh := AetherShard.new()
		sh.position = ant_grid.grid_to_local(sc)
		ant_grid.add_child(sh)
		_shards.append(sh)

	var warden_specs: Array[Dictionary] = [
		{"cell": Vector2i(4, 2), "amp": Vector2(0, 75), "freq": 2.1, "phase": 0.0},
		{"cell": Vector2i(8, 6), "amp": Vector2(0, 85), "freq": 2.4, "phase": 1.4},
		{"cell": Vector2i(11, 5), "amp": Vector2(0, 90), "freq": 2.8, "phase": 2.5},
	]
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

	if _corrupted:
		status_label.text = "SECTOR 3/3 · [CORRUPTED SIGNAL!] WASD to Exit Portal"
		status_label.add_theme_color_override("font_color", Color("fb7185"))
		legend_label.text = "[GREEN: ???]  ·  [PURPLE: ???]  ·  [MAGENTA: MIRROR]  ·  [GREY: LANE]"
		legend_label.add_theme_color_override("font_color", Color("fb7185"))
	else:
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
			var a: float = clampf(float(st["life"]) / 0.22, 0.0, 1.0)
			var c: Color = Color(st["color"])
			c.a = a * 0.75
			draw_line(p, p - d * 24.0, c, 3.0)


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
