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
var _chosen_difficulty: GameState.Difficulty = GameState.Difficulty.NORMAL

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
	answer_button.grab_focus()


func _process(delta: float) -> void:
	if _stage == Stage.RINGING:
		_ring_timer += delta
		ring_card.rotation = sin(_ring_timer * 24.0) * 0.015 if fposmod(_ring_timer, 1.8) < 0.45 else 0.0
		if _ring_timer >= 2.2:
			_ring_timer = 0.0
			SfxSynth.play("phone_ring", 1.0, -9.0)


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
			"text": "Time to clock in at the cyber café, stack up Egyptian Pounds, and earn a proposal outfit worthy of the family salon.",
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
