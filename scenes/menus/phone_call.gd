extends Control
## Opening Phone Call & Cutscene: Farah calls Youssef to ask when he is arriving.
## His answer sets difficulty: Easy, Medium, Hard, or Cozy (Endless Raincheck).

enum Stage {
	RINGING,
	INTRO_CHAT,
	CHOOSE_TIME,
	REACTION_CHAT,
}

var _stage: Stage = Stage.RINGING
var _ring_timer: float = 0.0
var _call_elapsed: float = 0.0
var _chosen_difficulty: GameState.Difficulty = GameState.Difficulty.MEDIUM
var _phone_frame: _PhoneFrameOverlay = null
var _call_timer_lbl: Label = null

@onready var ring_card: PanelContainer = %RingCard
@onready var caller_frame: PanelContainer = %CallerFrame
@onready var caller_avatar_rig: PortraitRig = %CallerAvatarRig
@onready var answer_button: Button = %AnswerButton
@onready var ring_back_button: Button = %RingBackButton
@onready var choice_card: PanelContainer = %ChoiceCard
@onready var easy_button: Button = %EasyButton
@onready var medium_button: Button = %MediumButton
@onready var hard_button: Button = %HardButton
@onready var cozy_button: Button = %CozyButton
@onready var back_button: Button = %BackButton
@onready var cutscene_box: CutsceneBox = %CutsceneBox


func _ready() -> void:
	theme = CyberTheme.get_theme()
	CyberTheme.attach_vignette_layer(self, 0.44, 0.03, 4)
	ring_card.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("34d399"), 0.95, 0.0))
	caller_frame.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("22d3ee"), 0.96, 0.0))
	choice_card.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("f59e0b"), 0.95, 0.0))
	CyberTheme.style_racing_button(answer_button, Color("34d399"), true, 16)
	CyberTheme.style_racing_button(ring_back_button, Color("64748b"), false, 14)
	CyberTheme.style_racing_button(easy_button, Color("4ade80"), false, 15)
	CyberTheme.style_racing_button(medium_button, Color("f59e0b"), true, 15)
	CyberTheme.style_racing_button(hard_button, Color("fb7185"), false, 15)
	CyberTheme.style_racing_button(cozy_button, Color("22d3ee"), false, 15)
	CyberTheme.style_racing_button(back_button, Color("64748b"), false, 14)

	ring_card.visible = true
	choice_card.visible = false

	answer_button.pressed.connect(_on_answer_pressed)
	ring_back_button.pressed.connect(func() -> void: SceneRouter.go_to("main_menu"))
	easy_button.pressed.connect(func() -> void: _pick_difficulty(GameState.Difficulty.EASY))
	medium_button.pressed.connect(func() -> void: _pick_difficulty(GameState.Difficulty.MEDIUM))
	hard_button.pressed.connect(func() -> void: _pick_difficulty(GameState.Difficulty.HARD))
	cozy_button.pressed.connect(func() -> void: _pick_difficulty(GameState.Difficulty.COZY))
	back_button.pressed.connect(func() -> void: SceneRouter.go_to("main_menu"))
	cutscene_box.cutscene_finished.connect(_on_cutscene_finished)

	SfxSynth.play("phone_ring", 1.0, -8.0)
	_build_smartphone_frame()
	answer_button.grab_focus()


func _build_smartphone_frame() -> void:
	_phone_frame = _PhoneFrameOverlay.new()
	_phone_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phone_frame.visible = false
	_phone_frame.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_phone_frame.offset_left = -268.0
	_phone_frame.offset_top = 74.0
	_phone_frame.offset_right = -24.0
	_phone_frame.offset_bottom = 112.0
	cutscene_box.add_child(_phone_frame)
	cutscene_box.move_child(_phone_frame, 1)

	_call_timer_lbl = Label.new()
	_call_timer_lbl.position = Vector2(12, 10)
	_call_timer_lbl.add_theme_font_size_override("font_size", 12)
	_call_timer_lbl.add_theme_color_override("font_color", Color("4ade80"))
	_call_timer_lbl.text = "● FARAH  00:00   4G  13%"
	_phone_frame.add_child(_call_timer_lbl)


func _process(delta: float) -> void:
	if _stage == Stage.RINGING:
		_ring_timer += delta
		var ringing_burst: bool = _ring_timer < 0.45
		ring_card.rotation = sin(_ring_timer * 24.0) * 0.015 if ringing_burst else 0.0
		if caller_avatar_rig != null:
			caller_avatar_rig.is_talking = ringing_burst
		if _ring_timer >= 2.2:
			_ring_timer = 0.0
			SfxSynth.play("phone_ring", 1.0, -9.0)
	elif _stage == Stage.INTRO_CHAT or _stage == Stage.REACTION_CHAT:
		_call_elapsed += delta
		if _call_timer_lbl != null:
			var sec: int = int(_call_elapsed)
			_call_timer_lbl.text = "● FARAH  %02d:%02d   4G  13%%" % [sec / 60, sec % 60]
	if _phone_frame != null:
		_phone_frame.visible = cutscene_box.visible and (_stage == Stage.INTRO_CHAT or _stage == Stage.REACTION_CHAT)


func _on_answer_pressed() -> void:
	if _stage != Stage.RINGING:
		return
	_stage = Stage.INTRO_CHAT
	ring_card.visible = false
	ring_card.rotation = 0.0
	SfxSynth.play("ui_confirm")

	var beats: Array[Dictionary] = [
		{
			"speaker": "Farah",
			"side": "right",
			"char": PortraitRig.Character.FARAH,
			"emotion": PortraitRig.Emotion.EXCITED,
			"left_char": PortraitRig.Character.YOUSSEF,
			"left_emotion": PortraitRig.Emotion.NERVOUS,
			"text": "Youssef!! Mama already put the basbousa tray in the oven and Baba claimed his favorite salon armchair. When are you getting here?!",
		},
		{
			"speaker": "Youssef",
			"side": "left",
			"char": PortraitRig.Character.YOUSSEF,
			"emotion": PortraitRig.Emotion.PANICKED,
			"text": "I'm—uh—literally walking down El-Sa3ada Street right now! Just making one quick stop by Ammo Sayed's cyber café for suit money!",
		},
	]
	cutscene_box.play_beats(beats)


func _pick_difficulty(chosen: GameState.Difficulty) -> void:
	_chosen_difficulty = chosen
	GameState.reset_run(chosen)
	choice_card.visible = false
	_stage = Stage.REACTION_CHAT
	SfxSynth.play("ui_confirm")

	var reaction_text: String = ""
	var youssef_text: String = "Walking into Cyber El-Sa3ada right now — wish me luck on that CRT rig!"
	var farah_emo: int = PortraitRig.Emotion.HAPPY
	match chosen:
		GameState.Difficulty.EASY:
			reaction_text = "A few hours? Okay, habibi — plenty of time to win the café pot and shop properly. Just don't lose track of time!"
			farah_emo = PortraitRig.Emotion.HAPPY
		GameState.Difficulty.MEDIUM:
			reaction_text = "This afternoon works! Just remember: if the clock hits 00:00 and you stay addicted to that arcade cabinet, Baba WILL notice!"
			farah_emo = PortraitRig.Emotion.EXCITED
		GameState.Difficulty.HARD:
			reaction_text = "Leaving the house RIGHT NOW?! Youssef, you have less than three minutes!! Don't even breathe slow!"
			farah_emo = PortraitRig.Emotion.SHOCKED
		GameState.Difficulty.COZY:
			reaction_text = "Wait—raincheck today?! Alright, take a mental health day then! Mama will freeze the basbousa while you grind endless waves."
			youssef_text = "Legend. Zero clock, zero suit pressure — straight into Ammo Sayed's endless Café Arcade!"
			farah_emo = PortraitRig.Emotion.HAPPY

	var beats: Array[Dictionary] = [
		{
			"speaker": "Farah",
			"side": "right",
			"char": PortraitRig.Character.FARAH,
			"emotion": farah_emo,
			"left_char": PortraitRig.Character.YOUSSEF,
			"left_emotion": PortraitRig.Emotion.HAPPY,
			"text": reaction_text,
		},
		{
			"speaker": "Youssef",
			"side": "left",
			"char": PortraitRig.Character.YOUSSEF,
			"emotion": PortraitRig.Emotion.EXCITED,
			"text": youssef_text,
		},
	]
	cutscene_box.play_beats(beats)


func _on_cutscene_finished() -> void:
	if _stage == Stage.INTRO_CHAT:
		_stage = Stage.CHOOSE_TIME
		choice_card.visible = true
		medium_button.grab_focus()
	elif _stage == Stage.REACTION_CHAT:
		SceneRouter.go_to("overworld_3d")


class _PhoneFrameOverlay extends Control:
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.055, 0.08, 0.13, 0.94))
		draw_rect(Rect2(Vector2.ZERO, size), Color("22d3ee"), false, 2.0)
		draw_rect(Rect2(0, 0, 5, size.y), Color("4ade80"))
		for i: int in range(3):
			var bh: float = float(i + 1) * 3.5
			draw_rect(Rect2(size.x - 54.0 + float(i) * 5.0, 22.0 - bh, 3.5, bh), Color("22d3ee"))
		draw_rect(Rect2(size.x - 30.0, 12.0, 18.0, 10.0), Color("475569"), false, 1.5)
		draw_rect(Rect2(size.x - 28.0, 14.0, 5.0, 6.0), Color("f87171"))
