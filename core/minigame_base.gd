class_name MinigameBase
extends Node2D
## Shared lifecycle base class for all 6 SCAMPER paid-gig minigames.
## Provides live countdown, global clock sync, CRT vignette, screen shake,
## floating world popups, Leave Gig confirmation, and end-of-gig HCI summary card.

signal minigame_completed(shards: int)
signal minigame_aborted

@export var minigame_id: String = ""
@export var minigame_title: String = ""
@export var scamper_lens: String = ""
@export var hci_principle: String = ""
@export var hci_takeaway: String = ""

var time_remaining: float = 0.0
var earned_shards: int = 0
var is_running: bool = false

var _shake_strength: float = 0.0
var _popups: Array[Dictionary] = []
var _popup_layer: Node2D = null
var _hud: SharedHUD = null
var _confirm_dialog: ConfirmDialog = null
var _results_layer: CanvasLayer = null


func _ready() -> void:
	_setup_vignette_and_layers()
	_setup_confirm_and_leave()
	start_minigame()


func _process(delta: float) -> void:
	if _shake_strength > 0.0:
		_shake_strength = maxf(0.0, _shake_strength - delta * 28.0)
		position = Vector2(
			randf_range(-_shake_strength, _shake_strength),
			randf_range(-_shake_strength, _shake_strength)
		)
	else:
		position = Vector2.ZERO

	_update_popups(delta)

	if not is_running:
		return

	time_remaining = maxf(0.0, time_remaining - delta)
	GameState.tick_global_clock(delta)
	if _hud != null:
		_hud.set_minigame_timer(time_remaining)

	if time_remaining <= 0.0:
		complete_minigame()


func start_minigame() -> void:
	time_remaining = GameState.get_minigame_duration()
	earned_shards = 0
	is_running = true
	if not scamper_lens.is_empty():
		GameState.current_zone_label = "%s — %s" % [scamper_lens, hci_principle]
	if _hud != null:
		_hud.refresh_all()
		_hud.set_minigame_timer(time_remaining)


func award_shards(base_amount: int) -> int:
	var scaled: int = int(round(float(base_amount) * GameState.get_shard_multiplier()))
	if scaled >= 0:
		earned_shards += scaled
		GameState.add_shards(scaled)
	else:
		earned_shards = maxi(0, earned_shards + scaled)
		GameState.add_shards(scaled)
	return scaled


func trigger_shake(strength: float = 7.0) -> void:
	_shake_strength = maxf(_shake_strength, strength)


func spawn_popup(world_pos: Vector2, text: String, col: Color = Color("f59e0b")) -> void:
	_popups.append({
		"pos": world_pos,
		"text": text,
		"color": col,
		"life": 0.85,
		"max_life": 0.85,
	})


func complete_minigame() -> void:
	if not is_running:
		return
	is_running = false
	GameState.mark_minigame_completed(minigame_id)
	GameState.record_minigame_score(minigame_id, earned_shards)
	SfxSynth.play("victory", 1.0, -6.0)
	minigame_completed.emit(earned_shards)
	_show_results_overlay()


func abort_minigame() -> void:
	if not is_running:
		return
	is_running = false
	minigame_aborted.emit()
	SceneRouter.go_to("hub")


func _setup_vignette_and_layers() -> void:
	_hud = get_node_or_null("SharedHUD") as SharedHUD
	var backdrop := SceneBackdrop25D.new()
	backdrop.mode = SceneBackdrop25D.Mode.DEEP_SPACE
	add_child(backdrop)
	move_child(backdrop, 0)

	# Subtle CRT vignette layer + monitor bezel corner brackets
	var vig_layer := CanvasLayer.new()
	vig_layer.layer = 3
	if ResourceLoader.exists("res://assets/shaders/crt_vignette.gdshader"):
		var rect := ColorRect.new()
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := ShaderMaterial.new()
		mat.shader = ResourceLoader.load("res://assets/shaders/crt_vignette.gdshader") as Shader
		rect.material = mat
		vig_layer.add_child(rect)
	var bezel := _MonitorBezelDrawer.new()
	bezel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bezel.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig_layer.add_child(bezel)
	add_child(vig_layer)

	_popup_layer = _PopupDrawer.new(self)
	_popup_layer.z_index = 40
	add_child(_popup_layer)


func _setup_confirm_and_leave() -> void:
	_confirm_dialog = get_node_or_null("%ConfirmDialog") as ConfirmDialog
	var leave_btn := get_node_or_null("%LeaveStubButton") as Button
	if leave_btn == null:
		# Inject a compact Leave Gig button in bottom-right corner
		var corner_layer := CanvasLayer.new()
		corner_layer.layer = 6
		var btn := Button.new()
		btn.text = "Leave Gig"
		btn.theme = CyberTheme.get_theme()
		btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		btn.offset_left = -142.0
		btn.offset_top = -54.0
		btn.offset_right = -16.0
		btn.offset_bottom = -14.0
		corner_layer.add_child(btn)
		add_child(corner_layer)
		leave_btn = btn

	if _confirm_dialog != null:
		leave_btn.pressed.connect(func() -> void:
			if is_running:
				get_tree().paused = true
				_confirm_dialog.open("Leave Gig Early?", "Abandon this gig and head back to Ammo Sayed's café?", "Leave Gig")
		)
		_confirm_dialog.confirmed.connect(func() -> void:
			get_tree().paused = false
			abort_minigame()
		)
		_confirm_dialog.cancelled.connect(func() -> void:
			get_tree().paused = false
		)
	else:
		leave_btn.pressed.connect(abort_minigame)


func _show_results_overlay() -> void:
	_results_layer = CanvasLayer.new()
	_results_layer.layer = 12
	var root := Control.new()
	root.theme = CyberTheme.get_theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.08, 0.82)
	root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(540, 0)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_bottom", 24)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)

	var title := Label.new()
	title.text = "GIG COMPLETE — %s" % (minigame_title if not minigame_title.is_empty() else name)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color("fcd34d"))
	box.add_child(title)

	var earned_egp: int = int(round(float(earned_shards) * GameState.SHARDS_TO_EGP_RATE))
	var score_lbl := Label.new()
	score_lbl.text = "Shards Earned: %d  (x%.1f Difficulty)   |   Converted: +%d EGP" % [
		earned_shards, GameState.get_shard_multiplier(), earned_egp
	]
	score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_lbl.add_theme_color_override("font_color", Color("34d399"))
	box.add_child(score_lbl)

	if not hci_takeaway.is_empty():
		var hci_lbl := Label.new()
		hci_lbl.text = "[%s · %s]\n%s" % [scamper_lens, hci_principle, hci_takeaway]
		hci_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hci_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hci_lbl.add_theme_color_override("font_color", Color("93c5fd"))
		box.add_child(hci_lbl)

	var return_btn := Button.new()
	return_btn.text = "Collect EGP & Return to Cyber Café"
	return_btn.custom_minimum_size = Vector2(0, 44)
	return_btn.pressed.connect(func() -> void:
		SfxSynth.play("ui_confirm")
		SceneRouter.go_to("hub")
	)
	box.add_child(return_btn)

	_results_layer.add_child(root)
	add_child(_results_layer)
	return_btn.grab_focus()


func _update_popups(delta: float) -> void:
	for i: int in range(_popups.size() - 1, -1, -1):
		var p: Dictionary = _popups[i]
		p["life"] = float(p["life"]) - delta
		p["pos"] = Vector2(p["pos"]) + Vector2(0.0, -34.0 * delta)
		if float(p["life"]) <= 0.0:
			_popups.remove_at(i)
	if _popup_layer != null:
		_popup_layer.queue_redraw()


class _PopupDrawer extends Node2D:
	var _owner_mg: MinigameBase

	func _init(owner_mg: MinigameBase) -> void:
		_owner_mg = owner_mg

	func _draw() -> void:
		var font: Font = ThemeDB.fallback_font
		for p: Dictionary in _owner_mg._popups:
			var ratio: float = clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
			var c: Color = p["color"]
			c.a = ratio
			draw_string(font, Vector2(p["pos"]), str(p["text"]), HORIZONTAL_ALIGNMENT_CENTER, -1, 18, c)


class _MonitorBezelDrawer extends Control:
	func _draw() -> void:
		var bcol := Color(0.18, 0.45, 0.88, 0.35)
		var arm: float = 28.0
		var pad: float = 10.0
		# Four subtle CRT monitor corner brackets
		draw_line(Vector2(pad, 66.0), Vector2(pad + arm, 66.0), bcol, 2.5)
		draw_line(Vector2(pad, 66.0), Vector2(pad, 66.0 + arm), bcol, 2.5)
		draw_line(Vector2(1280.0 - pad, 66.0), Vector2(1280.0 - pad - arm, 66.0), bcol, 2.5)
		draw_line(Vector2(1280.0 - pad, 66.0), Vector2(1280.0 - pad, 66.0 + arm), bcol, 2.5)
		draw_line(Vector2(pad, 720.0 - pad), Vector2(pad + arm, 720.0 - pad), bcol, 2.5)
		draw_line(Vector2(pad, 720.0 - pad), Vector2(pad, 720.0 - pad - arm), bcol, 2.5)
		draw_line(Vector2(1280.0 - pad, 720.0 - pad), Vector2(1280.0 - pad - arm, 720.0 - pad), bcol, 2.5)
		draw_line(Vector2(1280.0 - pad, 720.0 - pad), Vector2(1280.0 - pad, 720.0 - pad - arm), bcol, 2.5)
		# CRT green power LED indicator in bottom-left
		draw_circle(Vector2(26.0, 696.0), 5.0, Color("22c55e"))
		draw_circle(Vector2(26.0, 696.0), 9.0, Color(0.13, 0.77, 0.37, 0.25))
