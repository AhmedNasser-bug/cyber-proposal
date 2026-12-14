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
@onready var left_portrait_tex: TextureRect = %LeftPortraitTex
@onready var right_portrait_tex: TextureRect = %RightPortraitTex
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
var _active_tween: Tween = null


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
	if _reveal_progress < 1.0:
		var chars: int = maxi(1, _full_text.length())
		_reveal_progress = minf(1.0, _reveal_progress + (_reveal_speed * delta) / float(chars))
		dialogue_label.visible_ratio = _reveal_progress
		if _reveal_progress >= 1.0:
			next_button.text = "Finish >>" if _index >= _beats.size() - 1 else "Continue >>"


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
	var ch: int = int(beat.get("char", PortraitRig.Character.YOUSSEF))
	var emo: int = int(beat.get("emotion", PortraitRig.Emotion.NEUTRAL))

	speaker_label.text = speaker.to_upper()
	beat_index_label.text = "%02d / %02d" % [_index + 1, _beats.size()]
	_full_text = str(beat.get("text", ""))
	dialogue_label.text = _full_text
	dialogue_label.add_theme_font_size_override("font_size", int(round(18.0 * _text_scale())))
	if _is_instant_dialogue():
		_reveal_progress = 1.0
		dialogue_label.visible_ratio = 1.0
		next_button.text = "Finish >>" if _index >= _beats.size() - 1 else "Continue >>"
	else:
		_reveal_progress = 0.0
		dialogue_label.visible_ratio = 0.0
		next_button.text = "Reveal >>"

	if beat.has("sfx"):
		_play_sfx(str(beat["sfx"]), 1.0, -7.0)
	else:
		_play_sfx("ui_click", 1.08, -12.0)

	left_frame.visible = show_portraits
	right_frame.visible = show_portraits
	if show_portraits:
		if side == "right":
			right_portrait.character = ch as PortraitRig.Character
			right_portrait.emotion = emo as PortraitRig.Emotion
			if beat.has("left_char"):
				left_portrait.character = int(beat["left_char"]) as PortraitRig.Character
			if beat.has("left_emotion"):
				left_portrait.emotion = int(beat["left_emotion"]) as PortraitRig.Emotion
			_apply_frame_state(left_frame, left_portrait_tex, int(left_portrait.character), false)
			_apply_frame_state(right_frame, right_portrait_tex, int(right_portrait.character), true)
			box_panel.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("22d3ee"), 0.96, 0.0))
			speaker_label.add_theme_color_override("font_color", Color("38bdf8"))
		else:
			left_portrait.character = ch as PortraitRig.Character
			left_portrait.emotion = emo as PortraitRig.Emotion
			if beat.has("right_char"):
				right_portrait.character = int(beat["right_char"]) as PortraitRig.Character
			if beat.has("right_emotion"):
				right_portrait.emotion = int(beat["right_emotion"]) as PortraitRig.Emotion
			_apply_frame_state(left_frame, left_portrait_tex, int(left_portrait.character), true)
			_apply_frame_state(right_frame, right_portrait_tex, int(right_portrait.character), false)
			box_panel.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("f59e0b"), 0.96, 0.0))
			speaker_label.add_theme_color_override("font_color", Color("fbbf24"))

	beat_shown.emit(beat)


func _apply_frame_state(frame: PanelContainer, tex_rect: TextureRect, char_idx: int, is_active: bool) -> void:
	tex_rect.texture = CyberTheme.get_portrait_texture(char_idx)
	var accent: Color = Color("f59e0b") if frame == left_frame else Color("22d3ee")
	if not is_active:
		accent = Color("334155")
	frame.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(accent, 0.95, 0.0))

	var target_scale: Vector2 = Vector2(1.04, 1.04) if is_active else Vector2(0.91, 0.91)
	var target_mod: Color = Color(1.0, 1.0, 1.0, 1.0) if is_active else Color(0.55, 0.60, 0.70, 0.85)
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(frame, "scale", target_scale, 0.22)
	tw.tween_property(frame, "modulate", target_mod, 0.20)


func _on_next_pressed() -> void:
	if _reveal_progress < 1.0:
		_reveal_progress = 1.0
		dialogue_label.visible_ratio = 1.0
		next_button.text = "Finish >>" if _index >= _beats.size() - 1 else "Continue >>"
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
