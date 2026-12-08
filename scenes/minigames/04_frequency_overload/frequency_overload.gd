extends MinigameBase
## Minigame 4: Frequency Overload
## SCAMPER Lens: Modify | HCI Principle: Simplicity (Hick's law)
## Fire matching frequency keys (1..8) to break Warden shields.
## Waves grow 2 -> 4 -> 8 keys, then "SIMPLIFY" collapses them back to 2 smart keys!

## Waves cleanly split 50/50 Warm Solar (smart_group=1) vs Cool Cryo (smart_group=2),
## with distinct geometric glyphs (NO digit cheats on Wardens!).
const FREQ_SPECS: Array[Dictionary] = [
	{"key": 1, "name": "Amber", "color": Color("f59e0b"), "smart_group": 1, "glyph_id": 0},
	{"key": 2, "name": "Cyan", "color": Color("06b6d4"), "smart_group": 2, "glyph_id": 4},
	{"key": 3, "name": "Crimson", "color": Color("ef4444"), "smart_group": 1, "glyph_id": 1},
	{"key": 4, "name": "Emerald", "color": Color("10b981"), "smart_group": 2, "glyph_id": 2},
	{"key": 5, "name": "Gold", "color": Color("facc15"), "smart_group": 1, "glyph_id": 6},
	{"key": 6, "name": "Violet", "color": Color("a855f7"), "smart_group": 2, "glyph_id": 3},
	{"key": 7, "name": "Coral", "color": Color("fb7185"), "smart_group": 1, "glyph_id": 7},
	{"key": 8, "name": "Sky", "color": Color("38bdf8"), "smart_group": 2, "glyph_id": 5},
]

const LANES_X: Array[float] = [300.0, 470.0, 640.0, 810.0, 980.0]

@onready var vanguard: Vanguard = %Vanguard
@onready var status_label: Label = %StatusLabel
@onready var console_row: HBoxContainer = %ConsoleRow
@onready var simplify_button: Button = %SimplifyButton
@onready var arena_layer: Node2D = %ArenaLayer

var _active_keys: int = 2
var _simplified: bool = false
var _manual_simplified: bool = false
var _total_duration: float = 60.0
var _spawn_timer: float = 0.65
var _jam_timer: float = 0.0
var _focus_lane: int = 2
var _mod_charge: float = 0.0
var _time_since_last_clear: float = 0.0
var _wardens: Array[Dictionary] = []
var _beams: Array[Dictionary] = []
var _rt_by_tier: Dictionary[int, Array] = {2: [], 4: [], 8: [], 1: []}
var _last_match_sec: float = 0.0
var _beam_drawer: _BeamDrawer = null


func _init() -> void:
	minigame_id = "mg_04_frequency_overload"
	minigame_title = "Frequency Overload"
	scamper_lens = "Modify"
	hci_principle = "Simplicity (Hick's law)"
	hci_takeaway = "As weapon channels climbed 2 -> 4 -> 8, matching geometric glyphs slowed choice reaction time. Collapsing back into 2 Solar/Cryo keys restored instant speed."
	patron_name = "Salma"
	pc_station_label = "PC 04"
	patron_win_line = "8 channels down to 2 smart buttons — our IT queue cleared twice as fast!"
	patron_fail_line = "Too many glowing channel buttons locked up the whole desk!"


func _ready() -> void:
	super._ready()
	_total_duration = maxf(1.0, time_remaining)
	var strip := get_node_or_null("StripLayer/TopStrip") as PanelContainer
	if strip != null:
		strip.theme = CyberTheme.get_theme()
	var con_panel := get_node_or_null("StripLayer/ConsolePanel") as PanelContainer
	if con_panel != null:
		con_panel.theme = CyberTheme.get_theme()
	simplify_button.theme = CyberTheme.get_theme()
	simplify_button.pressed.connect(_trigger_simplify_mod)

	_beam_drawer = _BeamDrawer.new(self)
	_beam_drawer.z_index = 8
	arena_layer.add_child(_beam_drawer)

	vanguard.position = Vector2(LANES_X[_focus_lane], 470.0)
	_rebuild_console()
	_spawn_shielded_warden()
	show_patron_quip("Salma · PC 04", "Match shield COLOR & SHAPE to [1-8] buttons! Use [A/D] or Mouse to Focus-Pierce a lane!")


func _process(delta: float) -> void:
	super._process(delta)
	if not is_running or is_hitstopped():
		return

	_time_since_last_clear += delta
	if _jam_timer > 0.0:
		_jam_timer = maxf(0.0, _jam_timer - delta)
		if _jam_timer <= 0.0:
			_set_console_jammed(false)

	# Move focus lane via keyboard or mouse X
	if Input.is_action_just_pressed("move_left"):
		_focus_lane = maxi(0, _focus_lane - 1)
	elif Input.is_action_just_pressed("move_right"):
		_focus_lane = mini(LANES_X.size() - 1, _focus_lane + 1)
	vanguard.position.x = lerpf(vanguard.position.x, LANES_X[_focus_lane], clampf(delta * 16.0, 0.0, 1.0))

	_update_wave_tier()

	_spawn_timer -= delta
	var base_interval: float = 1.35 if _active_keys <= 4 else 1.05
	if _simplified:
		base_interval = 0.62
	var norm_interval: float = GameState.get_normalized_spawn_interval(base_interval)
	var max_alive: int = 8 if _simplified else 6
	if _wardens.size() <= 1:
		norm_interval = minf(norm_interval, 0.35)
	if _spawn_timer <= 0.0 and _wardens.size() < max_alive:
		_spawn_timer = norm_interval
		_spawn_shielded_warden()

	for i: int in range(_wardens.size() - 1, -1, -1):
		var w: Dictionary = _wardens[i]
		var node: WardenDrone = w["node"]
		w["age"] = float(w["age"]) + delta
		node.position.y += float(w["speed"]) * delta
		if node.position.y >= 452.0:
			vanguard.flash_hit()
			trigger_shake(6.0)
			SfxSynth.play("pod_alarm", 1.0, -9.0)
			award_egp(-6)
			spawn_popup(node.position, "BREACH -6 EGP", Palette.WARDEN_CRIMSON)
			node.queue_free()
			_wardens.remove_at(i)

	for i: int in range(_beams.size() - 1, -1, -1):
		var bm: Dictionary = _beams[i]
		bm["life"] = float(bm["life"]) - delta
		if float(bm["life"]) <= 0.0:
			_beams.remove_at(i)
	_beam_drawer.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not is_running:
		return
	if event is InputEventMouseMotion:
		var mx: float = (event as InputEventMouseMotion).position.x
		var best_lane: int = _focus_lane
		var best_d: float = 9999.0
		for li: int in range(LANES_X.size()):
			var d: float = absf(mx - LANES_X[li])
			if d < best_d:
				best_d = d
				best_lane = li
		_focus_lane = best_lane
	elif event.is_action_pressed("fire") and _can_trigger_simplify():
		_trigger_simplify_mod()
		get_viewport().set_input_as_handled()
		return
	for k: int in range(1, 9):
		if event.is_action_pressed("freq_%d" % k):
			_fire_frequency(k)
			get_viewport().set_input_as_handled()
			return


func _can_trigger_simplify() -> bool:
	return not _simplified and _active_keys >= 8 and (_mod_charge >= 100.0 or (1.0 - (time_remaining / _total_duration)) >= 0.58)


func _update_wave_tier() -> void:
	var frac: float = 1.0 - (time_remaining / _total_duration)
	simplify_button.visible = _can_trigger_simplify()

	if _manual_simplified:
		if not _simplified:
			_activate_simplify_mode()
		return

	var target_keys: int = 2
	var target_simp: bool = false
	if frac < 0.24:
		target_keys = 2
	elif frac < 0.50:
		target_keys = 4
	elif frac < 0.78:
		target_keys = 8
	else:
		target_keys = 2
		target_simp = true

	if target_keys != _active_keys or target_simp != _simplified:
		_active_keys = target_keys
		_simplified = target_simp
		if _simplified:
			_activate_simplify_mode()
		else:
			SfxSynth.play("glitch_buzz", 1.1, -10.0)
			if _active_keys == 8:
				show_patron_quip("Salma · PC 04", "8 DIFFERENT GLYPHS?! Hit [SPACE] as soon as the SIMPLIFY MOD is ready!", Color("fcd34d"))
			_rebuild_console()


func _trigger_simplify_mod() -> void:
	if _simplified:
		return
	_manual_simplified = true
	_activate_simplify_mode()


func _activate_simplify_mode() -> void:
	_simplified = true
	_active_keys = 2
	simplify_button.visible = false
	# Immediately morph all living Wardens on screen into Solar / Cryo!
	for w: Dictionary in _wardens:
		var wn: WardenDrone = w["node"]
		var grp: int = int(w["smart_group"])
		var col := Color("f59e0b") if grp == 1 else Color("06b6d4")
		w["color"] = col
		wn.shield_color = col
		wn.shield_glyph_id = 10 if grp == 1 else 11
		wn.shield_key_label = ""
		wn.flash_hit()
	trigger_hitstop(0.05)
	SfxSynth.play("victory", 1.2, -6.0)
	spawn_popup(Vector2(640, 300), "SIMPLIFY MOD INSTALLED! OVERDRIVE!", Color("34d399"))
	show_patron_quip("Salma · PC 04", "SOLAR [1] vs CRYO [2]! Shred everything in Overdrive!!", Color("34d399"))
	_rebuild_console()


func _rebuild_console() -> void:
	for child: Node in console_row.get_children():
		child.queue_free()

	if _simplified:
		var smart_labels: Array[Dictionary] = [
			{"key": 1, "label": "[1] SOLAR (Warm)", "color": Color("f59e0b"), "glyph": 10},
			{"key": 2, "label": "[2] CRYO (Cool)", "color": Color("06b6d4"), "glyph": 11},
		]
		for sl: Dictionary in smart_labels:
			var btn := _make_freq_button(int(sl["key"]), str(sl["label"]), Color(sl["color"]), int(sl["glyph"]))
			btn.custom_minimum_size = Vector2(220, 56)
			console_row.add_child(btn)
	else:
		for i: int in range(_active_keys):
			var spec: Dictionary = FREQ_SPECS[i]
			var btn := _make_freq_button(int(spec["key"]), "[%d] %s" % [int(spec["key"]), str(spec["name"])], Color(spec["color"]), int(spec["glyph_id"]))
			console_row.add_child(btn)
	_refresh_status_text()


func _tier_avg(tier_key: int) -> String:
	var arr: Array = _rt_by_tier.get(tier_key, [])
	if arr.is_empty():
		return "--"
	var sum_v: float = 0.0
	for v: Variant in arr:
		sum_v += float(v)
	return "%.2fs" % (sum_v / float(arr.size()))


func _refresh_status_text() -> void:
	var mode_txt: String = "MOD OVERDRIVE [1-2]" if _simplified else "Weapons Console: %d Channels [1-%d]" % [_active_keys, _active_keys]
	status_label.text = "%s  |  RT 2K:%s  4K:%s  8K:%s  MOD:%s" % [
		mode_txt, _tier_avg(2), _tier_avg(4), _tier_avg(8), _tier_avg(1)
	]
	if _simplified:
		status_label.add_theme_color_override("font_color", Color("34d399"))
	else:
		status_label.add_theme_color_override("font_color", Color("fcd34d") if _active_keys >= 8 else Color("93c5fd"))


func _make_freq_button(key_num: int, label_text: String, col: Color, glyph_id: int) -> Button:
	var btn := Button.new()
	btn.text = "   " + label_text
	btn.custom_minimum_size = Vector2(118, 52)
	var sb := StyleBoxFlat.new()
	sb.bg_color = col.darkened(0.55)
	sb.border_color = col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(6)
	btn.add_theme_stylebox_override("normal", sb)
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = col.darkened(0.32)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_h)

	var badge := _GlyphBadge.new(glyph_id, col)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.position = Vector2(6, 16)
	badge.size = Vector2(20, 20)
	btn.add_child(badge)

	btn.pressed.connect(func() -> void: _fire_frequency(key_num))
	return btn


func _set_console_jammed(jammed: bool) -> void:
	console_row.modulate = Color("fb7185") if jammed else Color.WHITE


func _spawn_shielded_warden() -> void:
	var max_idx: int = 7 if _simplified else (_active_keys - 1)
	var spec: Dictionary = FREQ_SPECS[randi_range(0, max_idx)]

	# Pick a lane whose highest drone is cleanly below y=215 so shields never overlap!
	var open_lanes: Array[int] = []
	for li: int in range(LANES_X.size()):
		var lx: float = LANES_X[li]
		var clear: bool = true
		for ew: Dictionary in _wardens:
			var ewn: WardenDrone = ew["node"]
			if absf(ewn.position.x - lx) < 20.0 and ewn.position.y < 215.0:
				clear = false
				break
		if clear:
			open_lanes.append(li)
	var chosen_lane: int = open_lanes[randi_range(0, open_lanes.size() - 1)] if not open_lanes.is_empty() else randi_range(0, LANES_X.size() - 1)
	var lane_x: float = LANES_X[chosen_lane]

	# Clamp speed to trailing <= leader in that lane so fast drones never overtake & cover badges
	var speed: float = randf_range(62.0, 86.0)
	for ew2: Dictionary in _wardens:
		var ewn2: WardenDrone = ew2["node"]
		if absf(ewn2.position.x - lane_x) < 20.0:
			speed = minf(speed, float(ew2["speed"]))

	var wn := WardenDrone.new()
	wn.has_shield = true
	var grp: int = int(spec["smart_group"])
	var col: Color = (Color("f59e0b") if grp == 1 else Color("06b6d4")) if _simplified else Color(spec["color"])
	wn.shield_color = col
	wn.shield_key_label = ""
	wn.shield_glyph_id = (10 if grp == 1 else 11) if _simplified else int(spec["glyph_id"])
	wn.position = Vector2(lane_x, 145.0)
	arena_layer.add_child(wn)

	_wardens.append({
		"node": wn,
		"lane": chosen_lane,
		"key": int(spec["key"]),
		"smart_group": grp,
		"color": col,
		"speed": speed,
		"age": 0.0,
	})


func _fire_frequency(pressed_key: int) -> void:
	if _jam_timer > 0.0:
		SfxSynth.play("jam_buzz", 0.85, -10.0)
		return
	if not _simplified and pressed_key > _active_keys:
		return
	if _simplified and pressed_key > 2:
		return

	var focus_matches: Array[int] = []
	var best_idx: int = -1
	var best_y: float = -1.0
	for i: int in range(_wardens.size()):
		var w: Dictionary = _wardens[i]
		var matches: bool = (int(w["smart_group"]) == pressed_key) if _simplified else (int(w["key"]) == pressed_key)
		if matches:
			var wn: WardenDrone = w["node"]
			if int(w["lane"]) == _focus_lane:
				focus_matches.append(i)
			if wn.position.y > best_y:
				best_y = wn.position.y
				best_idx = i

	if best_idx < 0:
		_jam_timer = 0.36
		_set_console_jammed(true)
		SfxSynth.play("jam_buzz", 1.0, -7.0)
		trigger_shake(4.0)
		spawn_popup(vanguard.position + Vector2(0, -35), "JAMMED! 0.35s", Color("fb7185"))
		return

	# Focus Lane Pierce destroys ALL matching wardens in the focused lane at once!
	var targets_to_clear: Array[int] = focus_matches if not focus_matches.is_empty() else [best_idx]
	targets_to_clear.sort()
	targets_to_clear.reverse()

	var tier_bucket: int = 1 if _simplified else _active_keys
	var primary: Dictionary = _wardens[targets_to_clear[0]]
	var rt: float = minf(float(primary["age"]), _time_since_last_clear)
	_time_since_last_clear = 0.0
	_last_match_sec = rt
	(_rt_by_tier[tier_bucket] as Array).append(rt)

	_mod_charge = minf(100.0, _mod_charge + 14.0 * float(targets_to_clear.size()))
	var focus_hit: bool = not focus_matches.is_empty()

	for idx: int in targets_to_clear:
		var target: Dictionary = _wardens[idx]
		var tnode: WardenDrone = target["node"]
		_beams.append({
			"from": vanguard.position + Vector2(0, -18),
			"to": tnode.position,
			"color": Color(target["color"]),
			"life": 0.16,
		})
		var fast_bonus: int = 2 if rt <= 1.5 else 0
		var pierce_bonus: int = 2 if focus_hit else 0
		var gained: int = award_egp(3 + fast_bonus + pierce_bonus)
		var label_txt: String = "+%d FOCUS!" % gained if focus_hit else ("+%d FAST!" % gained if fast_bonus > 0 else "+%d EGP" % gained)
		spawn_popup(tnode.position, label_txt, Palette.EGP_GOLD)
		tnode.queue_free()
		_wardens.remove_at(idx)

	trigger_hitstop(0.03)
	SfxSynth.play("shield_break", randf_range(0.95, 1.18), -6.0)
	trigger_shake(3.5 if targets_to_clear.size() == 1 else 6.0)
	_refresh_status_text()


class _GlyphBadge extends Control:
	var _glyph: int
	var _col: Color

	func _init(glyph_id: int, col: Color) -> void:
		_glyph = glyph_id
		_col = col

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.42
		match _glyph:
			0:
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, r * 0.8), c + Vector2(-r, r * 0.8)]), _col)
			1:
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), _col)
			2:
				var hex := PackedVector2Array()
				for i: int in range(6):
					hex.append(c + Vector2(cos(float(i) * TAU / 6.0), sin(float(i) * TAU / 6.0)) * r)
				draw_colored_polygon(hex, _col)
			3:
				draw_line(c + Vector2(-r, 0), c + Vector2(r, 0), _col, 2.8)
				draw_line(c + Vector2(0, -r), c + Vector2(0, r), _col, 2.8)
			4:
				draw_arc(c, r * 0.85, 0.0, TAU, 16, _col, 2.2)
				draw_circle(c, r * 0.35, _col)
			5:
				draw_colored_polygon(PackedVector2Array([c + Vector2(-r, -r), c + Vector2(r, -r), c]), _col)
				draw_colored_polygon(PackedVector2Array([c, c + Vector2(r, r), c + Vector2(-r, r)]), _col)
			6:
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(0, -r), c + Vector2(r * 0.3, -r * 0.3), c + Vector2(r, 0), c + Vector2(r * 0.3, r * 0.3),
					c + Vector2(0, r), c + Vector2(-r * 0.3, r * 0.3), c + Vector2(-r, 0), c + Vector2(-r * 0.3, -r * 0.3),
				]), _col)
			7:
				draw_polyline(PackedVector2Array([c + Vector2(r * 0.3, -r), c + Vector2(-r * 0.4, 0), c + Vector2(r * 0.3, 0), c + Vector2(-r * 0.3, r)]), _col, 2.5)
			10:
				draw_circle(c, r * 0.65, _col)
			_:
				draw_arc(c, r * 0.78, 0.0, TAU, 16, _col, 2.2)


class _BeamDrawer extends Node2D:
	var _mg: Node2D

	func _init(mg: Node2D) -> void:
		_mg = mg

	func _draw() -> void:
		for li: int in range(LANES_X.size()):
			var x: float = LANES_X[li]
			var is_focus: bool = (li == _mg._focus_lane)
			draw_line(Vector2(x, 128.0), Vector2(x, 510.0), Color(0.22, 0.75, 0.98, 0.38) if is_focus else Color(0.18, 0.35, 0.65, 0.16), 3.0 if is_focus else 2.0)
		for bm: Dictionary in _mg._beams:
			var c: Color = Color(bm["color"])
			c.a = clampf(float(bm["life"]) / 0.16, 0.0, 1.0)
			draw_line(Vector2(bm["from"]), Vector2(bm["to"]), c, 5.0)
			draw_circle(Vector2(bm["to"]), 16.0, Color(c, c.a * 0.5))
