class_name MinigameBase
extends Node2D
## Shared lifecycle base class for all 6 SCAMPER paid-gig minigames.
## Provides live countdown, global clock sync, CRT vignette, screen shake,
## floating world popups, Leave Gig confirmation, and end-of-gig HCI summary card.

signal minigame_completed(egp: int)
signal minigame_aborted

@export var minigame_id: String = ""
@export var minigame_title: String = ""
@export var scamper_lens: String = ""
@export var hci_principle: String = ""
@export var hci_takeaway: String = ""
@export var patron_name: String = ""
@export var pc_station_label: String = ""
@export var patron_win_line: String = ""
@export var patron_fail_line: String = ""

var time_remaining: float = 0.0
var earned_egp: int = 0
var is_running: bool = false

var _shake_strength: float = 0.0
var _hitstop_timer: float = 0.0
var _popups: Array[Dictionary] = []
var _popup_layer: Node2D = null
var _hud: SharedHUD = null
var _confirm_dialog: ConfirmDialog = null
var _results_layer: CanvasLayer = null
var _patron_panel: PanelContainer = null
var _patron_speaker_lbl: Label = null
var _patron_text_lbl: Label = null
var _patron_timer: float = 0.0
var _bezel_tag_lbl: Label = null
var _last_commit_delta: int = 0


func _ready() -> void:
	_setup_vignette_and_layers()
	_setup_confirm_and_leave()
	start_minigame()


func _process(delta: float) -> void:
	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - delta)

	if _shake_strength > 0.0:
		_shake_strength = maxf(0.0, _shake_strength - delta * 28.0)
		position = Vector2(
			randf_range(-_shake_strength, _shake_strength),
			randf_range(-_shake_strength, _shake_strength)
		)
	else:
		position = Vector2.ZERO

	_update_popups(delta)
	_update_patron_quip(delta)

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
	earned_egp = 0
	_last_commit_delta = 0
	is_running = true
	# Show, don't lecture: keep live HUD strictly diegetic during active play.
	GameState.current_zone_label = minigame_title if not minigame_title.is_empty() else "Cairo Cyber Gig"
	if _bezel_tag_lbl != null:
		var station: String = pc_station_label if not pc_station_label.is_empty() else "CRT-01"
		var client: String = patron_name.to_upper() if not patron_name.is_empty() else "CYBER EL-SA3ADA"
		_bezel_tag_lbl.text = "● CRT ON  |  %s · %s" % [station, client]
	if _hud != null:
		_hud.refresh_all()
		_hud.set_minigame_timer(time_remaining)


func award_egp(base_amount: int) -> int:
	var scaled: int = int(round(float(base_amount) * GameState.get_egp_multiplier()))
	earned_egp = maxi(0, earned_egp + scaled)
	if _hud != null:
		var prev_best: int = GameState.minigame_scores.get(minigame_id, 0)
		_hud.set_pending_gig_egp(maxi(0, earned_egp - prev_best))
	return scaled


func trigger_hitstop(duration: float = 0.045) -> void:
	_hitstop_timer = maxf(_hitstop_timer, duration)


func is_hitstopped() -> bool:
	return _hitstop_timer > 0.0


func show_patron_quip(speaker: String, text: String, accent: Color = Color("38bdf8"), duration: float = 3.8) -> void:
	if _patron_panel == null or _patron_speaker_lbl == null or _patron_text_lbl == null:
		return
	_patron_speaker_lbl.text = speaker.to_upper()
	_patron_speaker_lbl.add_theme_color_override("font_color", accent)
	_patron_text_lbl.text = text
	var sb: StyleBoxFlat = _patron_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if sb != null:
		sb.border_color = accent
	_patron_panel.visible = true
	_patron_panel.modulate.a = 1.0
	_patron_timer = duration


func _update_patron_quip(delta: float) -> void:
	if _patron_timer <= 0.0:
		return
	_patron_timer -= delta
	if _patron_panel != null:
		_patron_panel.modulate.a = clampf(_patron_timer / 0.45, 0.0, 1.0) if _patron_timer < 0.45 else 1.0
		if _patron_timer <= 0.0:
			_patron_panel.visible = false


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
	_hitstop_timer = 0.0
	_last_commit_delta = GameState.commit_minigame_result(minigame_id, earned_egp)
	if _hud != null:
		_hud.set_score_syncing(false)
		_hud.set_pending_gig_egp(0)
		_hud.set_minigame_timer(time_remaining)
	if earned_egp > 0:
		SfxSynth.play("victory", 1.0, -6.0)
	else:
		SfxSynth.play("pod_alarm", 0.9, -7.0)
	minigame_completed.emit(earned_egp)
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

	_bezel_tag_lbl = Label.new()
	_bezel_tag_lbl.theme = CyberTheme.get_theme()
	_bezel_tag_lbl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_bezel_tag_lbl.offset_left = 18.0
	_bezel_tag_lbl.offset_top = -32.0
	_bezel_tag_lbl.offset_right = 340.0
	_bezel_tag_lbl.offset_bottom = -10.0
	_bezel_tag_lbl.add_theme_font_size_override("font_size", 11)
	_bezel_tag_lbl.add_theme_color_override("font_color", Color("86efac"))
	_bezel_tag_lbl.text = "● CRT ON  |  CYBER EL-SA3ADA"
	vig_layer.add_child(_bezel_tag_lbl)

	_patron_panel = PanelContainer.new()
	_patron_panel.theme = CyberTheme.get_theme()
	_patron_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_patron_panel.offset_left = 14.0
	_patron_panel.offset_top = 156.0
	_patron_panel.offset_right = 212.0
	_patron_panel.offset_bottom = 266.0
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color(0.05, 0.09, 0.16, 0.92)
	p_sb.border_color = Color("38bdf8")
	p_sb.set_border_width_all(2)
	p_sb.set_corner_radius_all(8)
	p_sb.set_content_margin_all(9)
	_patron_panel.add_theme_stylebox_override("panel", p_sb)

	var pvbox := VBoxContainer.new()
	pvbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pvbox.add_theme_constant_override("separation", 4)
	_patron_panel.add_child(pvbox)

	_patron_speaker_lbl = Label.new()
	_patron_speaker_lbl.add_theme_font_size_override("font_size", 11)
	_patron_speaker_lbl.add_theme_color_override("font_color", Color("38bdf8"))
	pvbox.add_child(_patron_speaker_lbl)

	_patron_text_lbl = Label.new()
	_patron_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_patron_text_lbl.add_theme_font_size_override("font_size", 12)
	_patron_text_lbl.add_theme_color_override("font_color", Color("e2e8f0"))
	pvbox.add_child(_patron_text_lbl)

	_patron_panel.visible = false
	vig_layer.add_child(_patron_panel)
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
	if earned_egp > 0:
		title.text = "GIG COMPLETE — %s" % (minigame_title if not minigame_title.is_empty() else name)
		title.add_theme_color_override("font_color", Color("fcd34d"))
	else:
		title.text = "TIME'S UP — NO PAYOUT (%s)" % (minigame_title if not minigame_title.is_empty() else name)
		title.add_theme_color_override("font_color", Color("f87171"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 23)
	box.add_child(title)

	if not patron_name.is_empty():
		var reaction_txt: String = patron_win_line if earned_egp > 0 else patron_fail_line
		if reaction_txt.is_empty():
			reaction_txt = "Nice hustle, Youssef! Here's your cut." if earned_egp > 0 else "Ya lahwy, my deadline just burned! Next time!"
		var patron_lbl := Label.new()
		patron_lbl.text = "%s: \"%s\"" % [patron_name, reaction_txt]
		patron_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		patron_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		patron_lbl.add_theme_color_override("font_color", Color("fde68a"))
		box.add_child(patron_lbl)

	var score_lbl := Label.new()
	var suit_pct: int = mini(100, int(round((float(GameState.egp_balance) / 440.0) * 100.0)))
	var bonus_tag: String = "  |  New Best: +%d EGP!" % _last_commit_delta if _last_commit_delta > 0 else "  |  Best Kept: %d EGP" % GameState.minigame_scores.get(minigame_id, earned_egp)
	score_lbl.text = "Run: %d EGP (x%.1f)%s\nWallet: %d EGP (%d%% toward Navy Suit Set)" % [
		earned_egp, GameState.get_egp_multiplier(), bonus_tag, GameState.egp_balance, suit_pct
	]
	score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_lbl.add_theme_color_override("font_color", Color("34d399"))
	box.add_child(score_lbl)

	if not hci_takeaway.is_empty():
		var note_panel := PanelContainer.new()
		var nsb := StyleBoxFlat.new()
		nsb.bg_color = Color(0.06, 0.11, 0.2, 0.85)
		nsb.border_color = Color("3b82f6")
		nsb.set_border_width_all(1)
		nsb.set_corner_radius_all(8)
		nsb.set_content_margin_all(10)
		note_panel.add_theme_stylebox_override("panel", nsb)
		var hci_lbl := Label.new()
		hci_lbl.text = "CYBER DEV NOTE · [%s · %s]\n%s" % [scamper_lens, hci_principle, hci_takeaway]
		hci_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hci_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hci_lbl.add_theme_color_override("font_color", Color("93c5fd"))
		hci_lbl.add_theme_font_size_override("font_size", 13)
		note_panel.add_child(hci_lbl)
		box.add_child(note_panel)

	var return_btn := Button.new()
	return_btn.text = "Pocket EGP & Return to Cyber Café" if _last_commit_delta > 0 else "Return to Cyber Café"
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
			var shadow := Color(0.02, 0.04, 0.08, ratio * 0.9)
			var pos: Vector2 = Vector2(p["pos"])
			var txt: String = str(p["text"])
			draw_string(font, pos + Vector2(1.5, 1.5), txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 18, shadow)
			draw_string(font, pos, txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 18, c)


class _MonitorBezelDrawer extends Control:
	func _draw() -> void:
		var vs: Vector2 = get_viewport_rect().size
		var bcol := Color(0.18, 0.45, 0.88, 0.35)
		var arm: float = 28.0
		var pad: float = 10.0
		draw_line(Vector2(pad, 66.0), Vector2(pad + arm, 66.0), bcol, 2.5)
		draw_line(Vector2(pad, 66.0), Vector2(pad, 66.0 + arm), bcol, 2.5)
		draw_line(Vector2(vs.x - pad, 66.0), Vector2(vs.x - pad - arm, 66.0), bcol, 2.5)
		draw_line(Vector2(vs.x - pad, 66.0), Vector2(vs.x - pad, 66.0 + arm), bcol, 2.5)
		draw_line(Vector2(pad, vs.y - pad), Vector2(pad + arm, vs.y - pad), bcol, 2.5)
		draw_line(Vector2(pad, vs.y - pad), Vector2(pad, vs.y - pad - arm), bcol, 2.5)
		draw_line(Vector2(vs.x - pad, vs.y - pad), Vector2(vs.x - pad - arm, vs.y - pad), bcol, 2.5)
		draw_line(Vector2(vs.x - pad, vs.y - pad), Vector2(vs.x - pad, vs.y - pad - arm), bcol, 2.5)
