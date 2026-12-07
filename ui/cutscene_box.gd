class_name CutsceneBox
extends Control
## Cinematic two-portrait dialogue stage with typewriter text, voice blips,
## speaker emphasis, and click/Space advance or Skip support.

signal cutscene_finished
signal beat_shown(beat: Dictionary)

var _beats: Array[Dictionary] = []
var _beat_index: int = 0
var _full_text: String = ""
var _visible_chars: float = 0.0
var _is_typing: bool = false
var _blip_accum: float = 0.0
var _active: bool = false

@export var show_portraits: bool = true

@onready var dim_backdrop: ColorRect = $DimBackdrop
@onready var left_portrait: PortraitRig = %LeftPortrait
@onready var right_portrait: PortraitRig = %RightPortrait
@onready var speaker_label: Label = %SpeakerLabel
@onready var dialogue_label: Label = %DialogueLabel
@onready var next_button: Button = %NextButton
@onready var skip_button: Button = %SkipButton
@onready var box_panel: PanelContainer = %BoxPanel


func _ready() -> void:
	theme = CyberTheme.get_theme()
	visible = false
	next_button.pressed.connect(_advance)
	skip_button.pressed.connect(_finish_cutscene)


func _process(delta: float) -> void:
	if not _active or not _is_typing:
		return
	_visible_chars += delta * 54.0
	var count: int = mini(_full_text.length(), int(_visible_chars))
	dialogue_label.visible_characters = count

	_blip_accum += delta
	if _blip_accum >= 0.065:
		_blip_accum = 0.0
		SfxSynth.play("voice_blip", randf_range(0.92, 1.15), -16.0)

	if count >= _full_text.length():
		_finish_typing()


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	if event.is_action_pressed("fire") or event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		_advance()
		get_viewport().set_input_as_handled()


## Starts playing an array of dialogue beat dictionaries:
## {"speaker": String, "side": "left"|"right", "char": PortraitRig.Character,
##  "emotion": PortraitRig.Emotion, "text": String, "sfx": String (optional)}
func play_beats(beats: Array[Dictionary]) -> void:
	_beats = beats
	_beat_index = 0
	if _beats.is_empty():
		cutscene_finished.emit()
		return
	_active = true
	visible = true
	left_portrait.visible = show_portraits
	right_portrait.visible = show_portraits
	dim_backdrop.color = Color(0.02, 0.03, 0.06, 0.72 if show_portraits else 0.12)
	_show_beat(0)
	next_button.grab_focus()


func _show_beat(idx: int) -> void:
	var beat: Dictionary = _beats[idx]
	var side: String = str(beat.get("side", "left"))
	var char_id: int = int(beat.get("char", PortraitRig.Character.YOUSSEF))
	var emo_id: int = int(beat.get("emotion", PortraitRig.Emotion.NEUTRAL))

	if beat.has("left_char"):
		left_portrait.character = int(beat.get("left_char", PortraitRig.Character.YOUSSEF)) as PortraitRig.Character
	if beat.has("right_char"):
		right_portrait.character = int(beat.get("right_char", PortraitRig.Character.FARAH)) as PortraitRig.Character
	if beat.has("left_emotion"):
		left_portrait.emotion = int(beat.get("left_emotion", PortraitRig.Emotion.NEUTRAL)) as PortraitRig.Emotion
	if beat.has("right_emotion"):
		right_portrait.emotion = int(beat.get("right_emotion", PortraitRig.Emotion.NEUTRAL)) as PortraitRig.Emotion

	if side == "left":
		left_portrait.character = char_id as PortraitRig.Character
		left_portrait.emotion = emo_id as PortraitRig.Emotion
		left_portrait.is_active = true
		left_portrait.is_talking = true
		right_portrait.is_active = false
		right_portrait.is_talking = false
	else:
		right_portrait.character = char_id as PortraitRig.Character
		right_portrait.emotion = emo_id as PortraitRig.Emotion
		right_portrait.is_active = true
		right_portrait.is_talking = true
		left_portrait.is_active = false
		left_portrait.is_talking = false

	speaker_label.text = str(beat.get("speaker", ""))
	_full_text = str(beat.get("text", ""))
	dialogue_label.text = _full_text
	dialogue_label.visible_characters = 0
	_visible_chars = 0.0
	_is_typing = true
	next_button.text = "Next" if idx < _beats.size() - 1 else "Continue"

	var optional_sfx: String = str(beat.get("sfx", ""))
	if not optional_sfx.is_empty():
		SfxSynth.play(optional_sfx)
	beat_shown.emit(beat)


func _finish_typing() -> void:
	_is_typing = false
	dialogue_label.visible_characters = -1
	left_portrait.is_talking = false
	right_portrait.is_talking = false


func _advance() -> void:
	if _is_typing:
		_finish_typing()
		SfxSynth.play("ui_click", 1.1, -12.0)
		return
	SfxSynth.play("ui_click", 1.0, -10.0)
	_beat_index += 1
	if _beat_index >= _beats.size():
		_finish_cutscene()
	else:
		_show_beat(_beat_index)


func _finish_cutscene() -> void:
	_active = false
	_is_typing = false
	left_portrait.is_talking = false
	right_portrait.is_talking = false
	visible = false
	cutscene_finished.emit()
