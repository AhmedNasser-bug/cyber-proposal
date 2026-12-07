extends MinigameBase
## Minigame 4: Frequency Overload
## SCAMPER Lens: Modify | HCI Principle: Simplicity (Hick's law)
## Fire matching frequency keys (1..8) to break Warden shields.
## Waves grow 2 -> 4 -> 8 keys, then "SIMPLIFY" collapses them back to 2 smart keys!

const FREQ_SPECS: Array[Dictionary] = [
	{"key": 1, "name": "Amber", "color": Color("f59e0b"), "smart_group": 1},
	{"key": 2, "name": "Cyan", "color": Color("06b6d4"), "smart_group": 2},
	{"key": 3, "name": "Emerald", "color": Color("22c55e"), "smart_group": 2},
	{"key": 4, "name": "Purple", "color": Color("a855f7"), "smart_group": 2},
	{"key": 5, "name": "Rose", "color": Color("f43f5e"), "smart_group": 1},
	{"key": 6, "name": "Lime", "color": Color("84cc16"), "smart_group": 2},
	{"key": 7, "name": "Indigo", "color": Color("6366f1"), "smart_group": 2},
	{"key": 8, "name": "Coral", "color": Color("fb923c"), "smart_group": 1},
]

const LANES_X: Array[float] = [300.0, 470.0, 640.0, 810.0, 980.0]

@onready var vanguard: Vanguard = %Vanguard
@onready var status_label: Label = %StatusLabel
@onready var console_row: HBoxContainer = %ConsoleRow
@onready var arena_layer: Node2D = %ArenaLayer

var _active_keys: int = 2
var _simplified: bool = false
var _total_duration: float = 60.0
var _spawn_timer: float = 0.7
var _wardens: Array[Dictionary] = []
var _beams: Array[Dictionary] = []
var _match_times: Array[float] = []
var _last_match_sec: float = 0.0
var _beam_drawer: _BeamDrawer = null


func _init() -> void:
	minigame_id = "mg_04_frequency_overload"
	minigame_title = "Frequency Overload"
	scamper_lens = "Modify"
	hci_principle = "Simplicity (Hick's law)"
	hci_takeaway = "As weapon keys climbed 2 -> 4 -> 8, choice reaction time slowed down. Collapsing back to 2 smart keys restored instant speed."


func _ready() -> void:
	super._ready()
	_total_duration = maxf(1.0, time_remaining)
	var strip := get_node_or_null("TopStrip") as PanelContainer
	if strip != null:
		strip.theme = CyberTheme.get_theme()
	var con_panel := get_node_or_null("ConsolePanel") as PanelContainer
	if con_panel != null:
		con_panel.theme = CyberTheme.get_theme()

	_beam_drawer = _BeamDrawer.new(self)
	_beam_drawer.z_index = 8
	arena_layer.add_child(_beam_drawer)

	vanguard.position = Vector2(640.0, 540.0)
	_rebuild_console()
	_spawn_shielded_warden()


func _process(delta: float) -> void:
	super._process(delta)
	if not is_running:
		return

	_update_wave_tier()

	_spawn_timer -= delta
	if _spawn_timer <= 0.0 and _wardens.size() < 6:
		_spawn_timer = 1.35 if _active_keys <= 4 else 1.05
		_spawn_shielded_warden()

	for i: int in range(_wardens.size() - 1, -1, -1):
		var w: Dictionary = _wardens[i]
		var node: WardenDrone = w["node"]
		w["age"] = float(w["age"]) + delta
		node.position.y += float(w["speed"]) * delta
		if node.position.y >= 515.0:
			vanguard.flash_hit()
			trigger_shake(5.5)
			SfxSynth.play("pod_alarm", 1.0, -9.0)
			award_egp(-10)
			spawn_popup(node.position, "BREACH -10 EGP", Palette.WARDEN_CRIMSON)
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
	for k: int in range(1, 9):
		if event.is_action_pressed("freq_%d" % k):
			_fire_frequency(k)
			get_viewport().set_input_as_handled()
			return


func _update_wave_tier() -> void:
	var frac: float = 1.0 - (time_remaining / _total_duration)
	var target_keys: int = 2
	var target_simp: bool = false
	if frac < 0.25:
		target_keys = 2
	elif frac < 0.52:
		target_keys = 4
	elif frac < 0.80:
		target_keys = 8
	else:
		target_keys = 2
		target_simp = true

	if target_keys != _active_keys or target_simp != _simplified:
		_active_keys = target_keys
		_simplified = target_simp
		if _simplified:
			SfxSynth.play("victory", 1.15, -7.0)
			spawn_popup(Vector2(640, 320), "SIMPLIFY UPGRADE ACTIVE!", Color("34d399"))
		else:
			SfxSynth.play("glitch_buzz", 1.1, -10.0)
		_rebuild_console()


func _rebuild_console() -> void:
	for child: Node in console_row.get_children():
		child.queue_free()

	if _simplified:
		var smart_labels: Array[Dictionary] = [
			{"key": 1, "label": "[1] WARM", "color": Color("f59e0b")},
			{"key": 2, "label": "[2] COOL", "color": Color("06b6d4")},
		]
		for sl: Dictionary in smart_labels:
			var btn := _make_freq_button(int(sl["key"]), str(sl["label"]), Color(sl["color"]))
			console_row.add_child(btn)
	else:
		for i: int in range(_active_keys):
			var spec: Dictionary = FREQ_SPECS[i]
			var btn := _make_freq_button(int(spec["key"]), "[%d] %s" % [int(spec["key"]), str(spec["name"])], Color(spec["color"]))
			console_row.add_child(btn)
	_refresh_status_text()


func _refresh_status_text() -> void:
	var latency_txt: String = ""
	if not _match_times.is_empty():
		var sum_t: float = 0.0
		for t: float in _match_times:
			sum_t += t
		var avg_t: float = sum_t / float(_match_times.size())
		latency_txt = "  |  Last: %.2fs · Avg: %.2fs" % [_last_match_sec, avg_t]

	if _simplified:
		status_label.text = "SIMPLIFY UPGRADE · 2 Smart Keys ([1] Warm · [2] Cool)%s" % latency_txt
		status_label.add_theme_color_override("font_color", Color("34d399"))
	else:
		status_label.text = "Hick's Law Wave: %d Active Keys [1-%d]%s" % [_active_keys, _active_keys, latency_txt]
		status_label.add_theme_color_override("font_color", Color("fcd34d") if _active_keys >= 8 else Color("93c5fd"))


func _make_freq_button(key_num: int, label_text: String, col: Color) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(108, 42)
	btn.modulate = col.lightened(0.25)
	btn.pressed.connect(func() -> void: _fire_frequency(key_num))
	return btn


func _spawn_shielded_warden() -> void:
	var max_idx: int = 7 if _simplified else (_active_keys - 1)
	var spec: Dictionary = FREQ_SPECS[randi_range(0, max_idx)]
	var lane_x: float = LANES_X[randi_range(0, LANES_X.size() - 1)]
	var wn := WardenDrone.new()
	wn.has_shield = true
	wn.shield_color = Color(spec["color"])
	wn.shield_key_label = str(spec["smart_group"]) if _simplified else str(spec["key"])
	wn.position = Vector2(lane_x, 145.0)
	arena_layer.add_child(wn)

	_wardens.append({
		"node": wn,
		"key": int(spec["key"]),
		"smart_group": int(spec["smart_group"]),
		"color": Color(spec["color"]),
		"speed": randf_range(58.0, 82.0),
		"age": 0.0,
	})


func _fire_frequency(pressed_key: int) -> void:
	if not _simplified and pressed_key > _active_keys:
		return
	if _simplified and pressed_key > 2:
		return

	var best_idx: int = -1
	var best_y: float = -1.0
	for i: int in range(_wardens.size()):
		var w: Dictionary = _wardens[i]
		var matches: bool = (int(w["smart_group"]) == pressed_key) if _simplified else (int(w["key"]) == pressed_key)
		if matches:
			var wn: WardenDrone = w["node"]
			if wn.position.y > best_y:
				best_y = wn.position.y
				best_idx = i

	if best_idx < 0:
		SfxSynth.play("ui_click", 0.55, -10.0)
		award_egp(-5)
		spawn_popup(vanguard.position + Vector2(0, -35), "MISS -5 EGP", Color("fb7185"))
		return

	var target: Dictionary = _wardens[best_idx]
	var tnode: WardenDrone = target["node"]
	var age_sec: float = float(target["age"])
	_last_match_sec = age_sec
	_match_times.append(age_sec)

	vanguard.position.x = lerpf(vanguard.position.x, tnode.position.x, 0.55)
	_beams.append({
		"from": vanguard.position + Vector2(0, -18),
		"to": tnode.position,
		"color": Color(target["color"]),
		"life": 0.16,
	})

	var fast_bonus: int = 12 if age_sec <= 2.2 else 0
	var gained: int = award_egp(22 + fast_bonus)
	var label_txt: String = "+%d EGP FAST!" % gained if fast_bonus > 0 else "+%d EGP" % gained
	spawn_popup(tnode.position, label_txt, Palette.EGP_GOLD)
	SfxSynth.play("shield_break", randf_range(0.95, 1.15), -6.0)
	trigger_shake(3.5)

	tnode.queue_free()
	_wardens.remove_at(best_idx)
	_refresh_status_text()


class _BeamDrawer extends Node2D:
	var _mg: Node2D

	func _init(mg: Node2D) -> void:
		_mg = mg

	func _draw() -> void:
		for x: float in LANES_X:
			draw_line(Vector2(x, 128.0), Vector2(x, 555.0), Color(0.18, 0.35, 0.65, 0.16), 2.0)
		for bm: Dictionary in _mg._beams:
			var c: Color = Color(bm["color"])
			c.a = clampf(float(bm["life"]) / 0.16, 0.0, 1.0)
			draw_line(Vector2(bm["from"]), Vector2(bm["to"]), c, 5.0)
			draw_circle(Vector2(bm["to"]), 16.0, Color(c, c.a * 0.5))
