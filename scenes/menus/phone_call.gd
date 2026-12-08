extends Control
## Opening Phone Call & Cutscene: Farah calls Youssef to ask when he is arriving.
## His answer sets difficulty, minigame countdown, and EGP pay multiplier.

enum Stage {
	RINGING,
	INTRO_CHAT,
	CHOOSE_TIME,
	REACTION_CHAT,
}

var _stage: Stage = Stage.RINGING
var _ring_timer: float = 0.0
var _call_elapsed: float = 0.0
var _chosen_difficulty: GameState.Difficulty = GameState.Difficulty.NORMAL
var _phone_frame: _PhoneFrameOverlay = null
var _call_timer_lbl: Label = null

@onready var ring_card: PanelContainer = %RingCard
@onready var answer_button: Button = %AnswerButton
@onready var choice_card: PanelContainer = %ChoiceCard
@onready var relaxed_button: Button = %RelaxedButton
@onready var normal_button: Button = %NormalButton
@onready var rush_button: Button = %RushButton
@onready var back_button: Button = %BackButton
@onready var cutscene_box: CutsceneBox = %CutsceneBox


func _ready() -> void:
	theme = CyberTheme.get_theme()
	ring_card.visible = true
	choice_card.visible = false

	answer_button.pressed.connect(_on_answer_pressed)
	relaxed_button.pressed.connect(func() -> void: _pick_difficulty(GameState.Difficulty.RELAXED))
	normal_button.pressed.connect(func() -> void: _pick_difficulty(GameState.Difficulty.NORMAL))
	rush_button.pressed.connect(func() -> void: _pick_difficulty(GameState.Difficulty.RUSH))
	back_button.pressed.connect(func() -> void: SceneRouter.go_to("main_menu"))
	cutscene_box.cutscene_finished.connect(_on_cutscene_finished)

	SfxSynth.play("phone_ring", 1.0, -8.0)
	_build_smartphone_frame()
	answer_button.grab_focus()


func _build_smartphone_frame() -> void:
	_phone_frame = _PhoneFrameOverlay.new()
	_phone_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phone_frame.visible = false
	# Frame directly inside CutsceneBox right above DimBackdrop so DimBackdrop never dims the phone screen!
	_phone_frame.offset_left = 948.0
	_phone_frame.offset_top = 186.0
	_phone_frame.offset_right = 1228.0
	_phone_frame.offset_bottom = 486.0
	cutscene_box.add_child(_phone_frame)
	cutscene_box.move_child(_phone_frame, 1)

	_call_timer_lbl = Label.new()
	_call_timer_lbl.position = Vector2(18, 10)
	_call_timer_lbl.add_theme_font_size_override("font_size", 12)
	_call_timer_lbl.add_theme_color_override("font_color", Color("4ade80"))
	_call_timer_lbl.text = "● CALL  00:00   4G  13%"
	_phone_frame.add_child(_call_timer_lbl)


func _process(delta: float) -> void:
	if _stage == Stage.RINGING:
		_ring_timer += delta
		ring_card.rotation = sin(_ring_timer * 24.0) * 0.015 if fposmod(_ring_timer, 1.8) < 0.45 else 0.0
		if _ring_timer >= 2.2:
			_ring_timer = 0.0
			SfxSynth.play("phone_ring", 1.0, -9.0)
	elif _stage == Stage.INTRO_CHAT or _stage == Stage.REACTION_CHAT:
		_call_elapsed += delta
		if _call_timer_lbl != null:
			var sec: int = int(_call_elapsed)
			_call_timer_lbl.text = "● FARAH  00:%02d   4G  13%%" % (sec % 60)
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
			"text": "Youssef!! Tell me you didn't forget what today is. Mama literally just put the basbousa tray in the oven!",
		},
		{
			"speaker": "Youssef",
			"side": "left",
			"char": PortraitRig.Character.YOUSSEF,
			"emotion": PortraitRig.Emotion.PANICKED,
			"text": "Forget?! No way! I'm... totally ready. Just standing outside El-Sa3ada Cyber Café checking my—uh—tailoring options.",
		},
		{
			"speaker": "Farah",
			"side": "right",
			"char": PortraitRig.Character.FARAH,
			"emotion": PortraitRig.Emotion.SKEPTICAL,
			"text": "Uh-huh. Look, Baba already put on his good glasses and claimed the center armchair. So be honest with me: when are you getting here?!",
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
	var farah_emo: int = PortraitRig.Emotion.HAPPY
	match chosen:
		GameState.Difficulty.RELAXED:
			reaction_text = "9 PM? Smart — take your time, finish your gigs clean, and please wear real shoes. See you tonight!"
			farah_emo = PortraitRig.Emotion.HAPPY
		GameState.Difficulty.NORMAL:
			reaction_text = "7 PM works! That gives you just enough time at Ammo Sayed's café and the boutique. Don't ghost any clients!"
			farah_emo = PortraitRig.Emotion.EXCITED
		GameState.Difficulty.RUSH:
			reaction_text = "5 PM?! Youssef, that's in FOUR MINUTES! Either you're insane or you're about to pull off the fastest hustle in Cairo!"
			farah_emo = PortraitRig.Emotion.SHOCKED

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
			"text": "Say less, habibti! Going inside Ammo Sayed's cyber café RIGHT NOW — save me a plate of that basbousa, I'll look like a million bucks!",
		},
	]
	cutscene_box.play_beats(beats)


func _on_cutscene_finished() -> void:
	if _stage == Stage.INTRO_CHAT:
		_stage = Stage.CHOOSE_TIME
		choice_card.visible = true
		normal_button.grab_focus()
	elif _stage == Stage.REACTION_CHAT:
		SceneRouter.go_to("hub")


class _PhoneFrameOverlay extends Control:
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.07, 0.14, 0.92))
		draw_rect(Rect2(Vector2.ZERO, size), Color("38bdf8"), false, 3.0)
		draw_rect(Rect2(Vector2(10, 34), size - Vector2(20, 44)), Color(0.08, 0.16, 0.28, 0.85))
		# Weak 4G signal bars + battery indicator
		for i: int in range(3):
			var bh: float = float(i + 1) * 4.0
			draw_rect(Rect2(size.x - 62.0 + float(i) * 6.0, 22.0 - bh, 4.0, bh), Color("38bdf8"))
		draw_rect(Rect2(size.x - 36.0, 12.0, 20.0, 10.0), Color("475569"), false, 1.5)
		draw_rect(Rect2(size.x - 34.0, 14.0, 5.0, 6.0), Color("f87171"))
