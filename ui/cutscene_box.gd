class_name CutsceneBox
extends Control
## Cinematic letterboxed dialogue box featuring painted bust portraits,
## speaker spotlight easing, and type-stepped telemetry dialogue strips.

signal cutscene_finished
signal beat_shown(beat: Dictionary)

@export var show_portraits: bool = true

@onready var dim_backdrop: ColorRect = $DimBackdrop
@onready var top_letterbox: ColorRect = %TopLetterboxBar
@onready var bottom_letterbox: ColorRect = %BottomLetterboxBar
@onready var left_portrait: PortraitRig = %LeftPortrait
@onready var right_portrait: PortraitRig = %RightPortrait
@onready var left_frame: PanelContainer = %LeftFrame
@onready var right_frame: PanelContainer = %RightFrame
@onready var speaker_label: Label = %SpeakerLabel
@onready var beat_index_label: Label = %BeatIndexLabel
@onready var dialogue_label: Label = %DialogueLabel
@onready var next_button: Button = %NextButton
@onready var skip_button: Button = %SkipButton
@onready var box_panel: PanelContainer = %BoxPanel

var _beats: Array[Dictionary] = []
var _index: int = 0
var _reveal_progress: float = 1.0
var _full_text: String = ""
var _reveal_speed: float = 52.0
var _active_side: String = "left"
var _active_tween: Tween = null
var _active_char: int = 0
var _active_emo: int = 0
var _last_voiced_idx: int = -1
var _drama_overlay: _AceAttorneyOverlay = null
var _shake_timer: float = 0.0
var _box_base_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	theme = CyberTheme.get_theme()
	visible = false
	box_panel.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("f59e0b"), 0.96, 0.0))
	CyberTheme.style_racing_button(next_button, Color("22d3ee"), true, 15)
	CyberTheme.style_racing_button(skip_button, Color("64748b"), false, 13)
	var mono: Font = CyberTheme.get_mono_font()
	if mono != null:
		beat_index_label.add_theme_font_override("font", mono)
	var display_font: Font = CyberTheme.get_display_font()
	if display_font != null:
		speaker_label.add_theme_font_override("font", display_font)

	next_button.pressed.connect(_on_next_pressed)
	skip_button.pressed.connect(_finish)
	box_panel.gui_input.connect(_on_box_gui_input)

	_drama_overlay = _AceAttorneyOverlay.new()
	_drama_overlay.name = "AceAttorneyOverlay"
	_drama_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drama_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_drama_overlay)
	move_child(_drama_overlay, dim_backdrop.get_index() + 1)


func _on_box_gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			get_viewport().set_input_as_handled()
			_on_next_pressed()


func _process(delta: float) -> void:
	if not visible:
		return
	if _drama_overlay != null:
		_drama_overlay.advance(delta)
	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		if _shake_timer > 0.0:
			var amp: float = 8.0 * (_shake_timer / 0.24)
			box_panel.position = _box_base_pos + Vector2(randf_range(-amp, amp), randf_range(-amp, amp))
		else:
			box_panel.position = _box_base_pos
	if _reveal_progress < 1.0:
		var chars: int = maxi(1, _full_text.length())
		_reveal_progress = minf(1.0, _reveal_progress + (_reveal_speed * delta) / float(chars))
		dialogue_label.visible_ratio = _reveal_progress
		var vis_idx: int = mini(_full_text.length() - 1, int(floor(_reveal_progress * float(chars))))
		if vis_idx >= _last_voiced_idx + 2 and vis_idx >= 0:
			var ch_str: String = _full_text.substr(vis_idx, 1)
			if ch_str != " " and ch_str != "." and ch_str != "," and ch_str != "!" and ch_str != "?" and ch_str != "،" and ch_str != "؟":
				_last_voiced_idx = vis_idx
				var ml: MainLoop = Engine.get_main_loop()
				if ml is SceneTree:
					var sfx: Node = (ml as SceneTree).root.get_node_or_null("SfxSynth")
					if sfx != null and sfx.has_method("play_npc_voice"):
						sfx.call("play_npc_voice", _active_char, _active_emo, ch_str.unicode_at(0))
		if _reveal_progress >= 1.0:
			next_button.text = Loc.bi("Finish >>", "إنهاء >>") if _index >= _beats.size() - 1 else Loc.bi("Continue >>", "التالي >>")
			left_portrait.is_talking = false
			right_portrait.is_talking = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_TAB:
			get_viewport().set_input_as_handled()
			_finish()
			return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("jump"):
		get_viewport().set_input_as_handled()
		_on_next_pressed()


## Starts playing an array of beat dicts cleanly with letterbox easing.
func play_beats(beats: Array[Dictionary]) -> void:
	_beats = beats
	_index = 0
	if _beats.is_empty():
		visible = false
		cutscene_finished.emit()
		return
	visible = true
	_animate_letterbox_entrance()
	_show_current_beat()
	next_button.grab_focus()


func _animate_letterbox_entrance() -> void:
	if _active_tween != null:
		_active_tween.kill()
	top_letterbox.offset_bottom = 0.0
	bottom_letterbox.offset_top = 0.0
	box_panel.modulate.a = 0.0
	_active_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_active_tween.tween_property(top_letterbox, "offset_bottom", 62.0, 0.28)
	_active_tween.tween_property(bottom_letterbox, "offset_top", -34.0, 0.28)
	_active_tween.tween_property(box_panel, "modulate:a", 1.0, 0.22)


func _show_current_beat() -> void:
	var beat: Dictionary = _beats[_index]
	var speaker: String = str(beat.get("speaker", "Narration"))
	var side: String = str(beat.get("side", "left"))
	_active_side = side
	var ch: int = int(beat.get("char", PortraitRig.Character.YOUSSEF))
	var emo: int = int(beat.get("emotion", PortraitRig.Emotion.NEUTRAL))
	_active_char = ch
	_active_emo = emo
	_last_voiced_idx = -2

	speaker_label.text = speaker.to_upper()
	beat_index_label.text = "%02d / %02d" % [_index + 1, _beats.size()]
	_full_text = str(beat.get("text", ""))
	dialogue_label.text = _full_text
	dialogue_label.text_direction = Control.TEXT_DIRECTION_RTL if Loc.is_ar() else Control.TEXT_DIRECTION_AUTO
	dialogue_label.add_theme_font_size_override("font_size", int(round(18.0 * _text_scale())))
	var instant_dlg: bool = _is_instant_dialogue()
	if instant_dlg:
		_reveal_progress = 1.0
		dialogue_label.visible_ratio = 1.0
		next_button.text = Loc.bi("Finish >>", "إنهاء >>") if _index >= _beats.size() - 1 else Loc.bi("Continue >>", "التالي >>")
	else:
		_reveal_progress = 0.0
		dialogue_label.visible_ratio = 0.0
		next_button.text = Loc.bi("Reveal >>", "اكشف >>")

	var drama_kind: String = str(beat.get("drama", ""))
	var callout_txt: String = str(beat.get("callout", ""))
	var want_lines: bool = bool(beat.get("speedlines", false)) or not drama_kind.is_empty()
	if _drama_overlay != null:
		if want_lines or not callout_txt.is_empty():
			var d_col: Color = Color("ef4444") if drama_kind == "objection" or drama_kind == "shock" else (Color("facc15") if drama_kind == "hold_it" else Color("22d3ee"))
			_drama_overlay.trigger(callout_txt, d_col, want_lines, not callout_txt.is_empty())
			if not callout_txt.is_empty():
				_play_sfx("objection_slam", 1.0, -5.0)
				_box_base_pos = box_panel.position
				_shake_timer = 0.24
		else:
			_drama_overlay.clear()

	if beat.has("sfx"):
		_play_sfx(str(beat["sfx"]), 1.0, -7.0)
	elif callout_txt.is_empty():
		_play_sfx("ui_click", 1.08, -12.0)

	var show_both: bool = bool(beat.get("show_both", false))
	left_frame.visible = show_portraits and (show_both or side != "right")
	right_frame.visible = show_portraits and (show_both or side == "right")
	if show_portraits:
		if side == "right":
			right_portrait.character = ch as PortraitRig.Character
			right_portrait.emotion = emo as PortraitRig.Emotion
			if beat.has("left_char"):
				left_portrait.character = int(beat["left_char"]) as PortraitRig.Character
			if beat.has("left_emotion"):
				left_portrait.emotion = int(beat["left_emotion"]) as PortraitRig.Emotion
			_apply_frame_state(left_frame, left_portrait, false, false)
			_apply_frame_state(right_frame, right_portrait, true, not instant_dlg)
			box_panel.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("22d3ee"), 0.96, 0.0))
			speaker_label.add_theme_color_override("font_color", Color("38bdf8"))
		else:
			left_portrait.character = ch as PortraitRig.Character
			left_portrait.emotion = emo as PortraitRig.Emotion
			if beat.has("right_char"):
				right_portrait.character = int(beat["right_char"]) as PortraitRig.Character
			if beat.has("right_emotion"):
				right_portrait.emotion = int(beat["right_emotion"]) as PortraitRig.Emotion
			_apply_frame_state(left_frame, left_portrait, true, not instant_dlg)
			_apply_frame_state(right_frame, right_portrait, false, false)
			box_panel.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("f59e0b"), 0.96, 0.0))
			speaker_label.add_theme_color_override("font_color", Color("fbbf24"))

	beat_shown.emit(beat)


func _apply_frame_state(frame: PanelContainer, rig: PortraitRig, is_active: bool, talking: bool) -> void:
	rig.is_active = is_active
	rig.is_talking = talking
	rig.queue_redraw()
	var accent: Color = Color("f59e0b") if frame == left_frame else Color("22d3ee")
	if not is_active:
		accent = Color("334155")
	frame.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(accent, 0.95, 0.0))

	var target_scale: Vector2 = Vector2(1.04, 1.04) if is_active else Vector2(0.91, 0.91)
	var target_mod: Color = Color(1.0, 1.0, 1.0, 1.0) if is_active else Color(0.65, 0.70, 0.78, 0.88)
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(frame, "scale", target_scale, 0.22)
	tw.tween_property(frame, "modulate", target_mod, 0.20)


func _on_next_pressed() -> void:
	if _reveal_progress < 1.0:
		_reveal_progress = 1.0
		dialogue_label.visible_ratio = 1.0
		left_portrait.is_talking = false
		right_portrait.is_talking = false
		next_button.text = Loc.bi("Finish >>", "إنهاء >>") if _index >= _beats.size() - 1 else Loc.bi("Continue >>", "التالي >>")
		return
	_index += 1
	if _index >= _beats.size():
		_finish()
	else:
		_show_current_beat()


func _finish() -> void:
	visible = false
	cutscene_finished.emit()


func _play_sfx(cue: String, pitch: float = 1.0, db: float = -8.0) -> void:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var sfx: Node = (ml as SceneTree).root.get_node_or_null("SfxSynth")
		if sfx != null:
			sfx.play(cue, pitch, db)


func _is_instant_dialogue() -> bool:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var sm: Node = (ml as SceneTree).root.get_node_or_null("SettingsManager")
		if sm != null:
			return bool(sm.get("instant_dialogue"))
	return false


func _text_scale() -> float:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var sm: Node = (ml as SceneTree).root.get_node_or_null("SettingsManager")
		if sm != null and sm.has_method("get_ui_text_scale"):
			return float(sm.get_ui_text_scale())
	return 1.0


class _AceAttorneyOverlay extends Control:
	var _t: float = 0.0
	var _callout: String = ""
	var _accent: Color = Color("22d3ee")
	var _speedlines: bool = false
	var _callout_timer: float = 0.0
	var _flash_timer: float = 0.0

	func trigger(callout_txt: String, col: Color, show_lines: bool, show_callout: bool) -> void:
		_callout = callout_txt
		_accent = col
		_speedlines = show_lines
		_callout_timer = 1.05 if show_callout else 0.0
		_flash_timer = 0.16 if show_callout else 0.0
		queue_redraw()

	func clear() -> void:
		_callout = ""
		_speedlines = false
		_callout_timer = 0.0
		_flash_timer = 0.0
		queue_redraw()

	func advance(delta: float) -> void:
		_t += delta
		var dirty: bool = _speedlines
		if _callout_timer > 0.0:
			_callout_timer = maxf(0.0, _callout_timer - delta)
			dirty = true
		if _flash_timer > 0.0:
			_flash_timer = maxf(0.0, _flash_timer - delta)
			dirty = true
		if dirty:
			queue_redraw()

	func _draw() -> void:
		if _speedlines:
			# Stylized Ace Attorney angled teal/crimson speedlines behind active speaker
			var band_y: float = size.y * 0.24
			var band_h: float = size.y * 0.34
			draw_rect(Rect2(0.0, band_y, size.x, band_h), Color(_accent.r, _accent.g, _accent.b, 0.22))
			for i: int in range(18):
				var ly: float = band_y + fposmod(float(i) * 21.0 + _t * 48.0, band_h)
				var lx: float = fposmod(float(i) * 173.0 + _t * 1100.0, size.x + 260.0) - 220.0
				var lw: float = 120.0 + float((i * 47) % 180)
				var lh: float = 2.0 + float(i % 3) * 1.5
				draw_rect(Rect2(lx, ly, lw, lh), Color(1.0, 1.0, 1.0, 0.52 if i % 2 == 0 else 0.28))
				draw_rect(Rect2(lx, ly + lh, lw * 0.75, 2.0), Color(_accent.r, _accent.g, _accent.b, 0.55))

		if _callout_timer > 0.0 and not _callout.is_empty():
			var center := Vector2(size.x * 0.5, size.y * 0.38)
			var pop: float = 1.0 + maxf(0.0, (_callout_timer - 0.85) * 2.2)
			var pts := PackedVector2Array()
			var spikes: int = 16
			for s: int in range(spikes):
				var ang: float = TAU * float(s) / float(spikes) - 0.12
				var rx: float = (182.0 if s % 2 == 0 else 128.0) * pop
				var ry: float = (84.0 if s % 2 == 0 else 48.0) * pop
				pts.append(center + Vector2(cos(ang) * rx, sin(ang) * ry))
			var shadow_pts := PackedVector2Array()
			for p: Vector2 in pts:
				shadow_pts.append(p + Vector2(6.0, 6.0))
			draw_colored_polygon(shadow_pts, Color(0.02, 0.02, 0.04, 0.85))
			draw_colored_polygon(pts, Color("ffffff"))
			for k: int in range(pts.size()):
				draw_line(pts[k], pts[(k + 1) % pts.size()], _accent, 4.0)
			var fnt: Font = CyberTheme.get_display_font()
			if fnt == null:
				fnt = ThemeDB.fallback_font
			var fsize: int = int(round(46.0 * pop))
			draw_string(fnt, Vector2(center.x - 190.0, center.y + 16.0 * pop), _callout, HORIZONTAL_ALIGNMENT_CENTER, 380, fsize, Color("09090b"))
			draw_string(fnt, Vector2(center.x - 193.0, center.y + 13.0 * pop), _callout, HORIZONTAL_ALIGNMENT_CENTER, 380, fsize, _accent)

		if _flash_timer > 0.0:
			draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 1.0, 1.0, (_flash_timer / 0.16) * 0.55))
