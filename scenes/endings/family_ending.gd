extends Control
## Family Ending: 3x3 Alignment Cutscene & Verdict Card inside Farah's Family Salon.
## Combines Outfit Style (Lawful / Neutral / Chaotic) x EGP % (Good / Neutral / Evil)
## plus an optional Box of Sweets reaction beat.

const ENDINGS: Dictionary[String, Dictionary] = {
	"lawful_good": {
		"title": "THE GOLDEN GROOM (Lawful Good)",
		"baba_emo": PortraitRig.Emotion.PROUD,
		"mama_emo": PortraitRig.Emotion.HAPPY,
		"farah_emo": PortraitRig.Emotion.EXCITED,
		"baba": "Mashallah, Youssef! Tailored suit, sharp tie, and Ammo Sayed just called saying you saved six patrons' projects today.",
		"mama": "Look at him, Farah! Respectful, hardworking, and dressed like a gentleman — ahlan ya ibni, welcome to the family!",
	},
	"lawful_neutral": {
		"title": "POLISHED & EARNEST (Lawful Neutral)",
		"baba_emo": PortraitRig.Emotion.HAPPY,
		"mama_emo": PortraitRig.Emotion.HAPPY,
		"farah_emo": PortraitRig.Emotion.HAPPY,
		"baba": "Clean look, steady manners. You looked a bit exhausted walking in, son, so let's sit and catch your breath.",
		"mama": "A respectable suit says you took tonight seriously — sit down, Youssef, I saved the warm tea for you.",
	},
	"lawful_evil": {
		"title": "SUSPICIOUSLY SMOOTH (Lawful Evil)",
		"baba_emo": PortraitRig.Emotion.SKEPTICAL,
		"mama_emo": PortraitRig.Emotion.NERVOUS,
		"farah_emo": PortraitRig.Emotion.SHOCKED,
		"baba": "Nice suit, Youssef. Quick question: why did three cyber-café customers say you pocketed their money and left their rigs broken?",
		"mama": "Ya sater... crisp collar outside, shady hustle underneath? We need a long, honest talk before any rings come out.",
	},
	"neutral_good": {
		"title": "WARM & AUTHENTIC (Neutral Good)",
		"baba_emo": PortraitRig.Emotion.HAPPY,
		"mama_emo": PortraitRig.Emotion.PROUD,
		"farah_emo": PortraitRig.Emotion.EXCITED,
		"baba": "Smart casual, zero pretense, and you aced every gig in record time. I respect a man who delivers.",
		"mama": "He looks comfortable, genuine, and everyone at the café sings his praises — Mabrouk, my dear!",
	},
	"neutral_neutral": {
		"title": "THE HONEST EFFORT (Neutral Neutral)",
		"baba_emo": PortraitRig.Emotion.NEUTRAL,
		"mama_emo": PortraitRig.Emotion.HAPPY,
		"farah_emo": PortraitRig.Emotion.HAPPY,
		"baba": "Alright, you made it on time, kept things tidy, and didn't overpromise. Not bad at all for one crazy afternoon.",
		"mama": "He's polite, Farah, and you can tell he tried his best today — let's talk over tea!",
	},
	"neutral_evil": {
		"title": "HALF-BROKE & FLAKY (Neutral Evil)",
		"baba_emo": PortraitRig.Emotion.SKEPTICAL,
		"mama_emo": PortraitRig.Emotion.NERVOUS,
		"farah_emo": PortraitRig.Emotion.NERVOUS,
		"baba": "Look, the blazer is fine... until we talk about the patrons you left hanging at the cyber café.",
		"mama": "Checking your watch won't help, Youssef. Try finishing what you start next time.",
	},
	"chaotic_good": {
		"title": "THE LEGEND IN FLIP-FLOPS (Chaotic Good)",
		"baba_emo": PortraitRig.Emotion.SHOCKED,
		"mama_emo": PortraitRig.Emotion.EXCITED,
		"farah_emo": PortraitRig.Emotion.HAPPY,
		"baba": "Did you seriously walk into my salon wearing a football jersey and shibshib?! ...Wait, you carried the whole neighborhood's gigs?!",
		"mama": "Hahaha! Baba is stunned, Youssef — completely shameless outfit, golden heart, and somehow it works!",
	},
	"chaotic_neutral": {
		"title": "BOLDLY UNDERDRESSED (Chaotic Neutral)",
		"baba_emo": PortraitRig.Emotion.SKEPTICAL,
		"mama_emo": PortraitRig.Emotion.SHOCKED,
		"farah_emo": PortraitRig.Emotion.NERVOUS,
		"baba": "Shorts and flip-flops to propose to my daughter? Either you have fearless confidence or zero laundry done.",
		"mama": "Farah is hiding behind the cushion, Youssef — good thing you're charming, because that jersey needs explaining!",
	},
	"chaotic_evil": {
		"title": "SALON CATASTROPHE (Chaotic Evil)",
		"baba_emo": PortraitRig.Emotion.PANICKED,
		"mama_emo": PortraitRig.Emotion.SHOCKED,
		"farah_emo": PortraitRig.Emotion.PANICKED,
		"baba": "Plastic shibshib, gaming jersey, zero completed gigs, AND you owe Ammo Sayed's regulars refunds?! Door's behind you, ya fandem!",
		"mama": "Youssef!! Not even a lint roller could save tonight — go back to the café and try proposing again tomorrow!",
	},
}

@onready var backdrop: SceneBackdrop25D = $Backdrop25D
@onready var salon_stage: Control = %SalonStage
@onready var baba_rig: PortraitRig = %BabaRig
@onready var mama_rig: PortraitRig = %MamaRig
@onready var farah_rig: PortraitRig = %FarahRig
@onready var youssef_rig: PortraitRig = %YoussefRig
@onready var cutscene_box: CutsceneBox = %CutsceneBox
@onready var summary_card: PanelContainer = %SummaryCard
@onready var ending_label: Label = %EndingLabel
@onready var stats_label: Label = %StatsLabel
@onready var play_again_button: Button = %PlayAgainButton
@onready var main_menu_button: Button = %MainMenuButton


func _ready() -> void:
	theme = CyberTheme.get_theme()
	backdrop.show_sweets_box = GameState.has_sweets_box
	summary_card.visible = false
	cutscene_box.show_portraits = false

	play_again_button.pressed.connect(func() -> void:
		SfxSynth.play("ui_confirm")
		SceneRouter.go_to("phone_call")
	)
	main_menu_button.pressed.connect(func() -> void:
		SfxSynth.play("ui_click")
		SceneRouter.go_to("main_menu")
	)
	cutscene_box.cutscene_finished.connect(_on_ending_cutscene_finished)
	cutscene_box.beat_shown.connect(_on_beat_shown)

	_play_ending_sequence()


func _play_ending_sequence() -> void:
	var key: String = GameState.get_ending_key()
	var data: Dictionary = ENDINGS.get(key, ENDINGS["neutral_neutral"])

	baba_rig.emotion = data["baba_emo"]
	mama_rig.emotion = data["mama_emo"]
	farah_rig.emotion = data["farah_emo"]
	youssef_rig.emotion = PortraitRig.Emotion.HAPPY if GameState.get_moral_axis() == GameState.MoralAxis.GOOD else PortraitRig.Emotion.NERVOUS
	baba_rig.is_active = false
	mama_rig.is_active = false
	farah_rig.is_active = true
	youssef_rig.is_active = true

	SfxSynth.play("doorbell", 1.0, -6.0)

	var beats: Array[Dictionary] = [
		{
			"speaker": "Youssef",
			"side": "left",
			"char": PortraitRig.Character.YOUSSEF,
			"emotion": youssef_rig.emotion,
			"left_char": PortraitRig.Character.YOUSSEF,
			"right_char": PortraitRig.Character.FARAH,
			"right_emotion": data["farah_emo"],
			"text": "Assalamu alaikum! Sorry if I cut it close — I'm finally here to ask properly.",
		},
		{
			"speaker": "Baba",
			"side": "right",
			"char": PortraitRig.Character.BABA,
			"emotion": data["baba_emo"],
			"text": str(data["baba"]),
		},
		{
			"speaker": "Mama",
			"side": "right",
			"char": PortraitRig.Character.MAMA,
			"emotion": data["mama_emo"],
			"text": str(data["mama"]),
		},
	]

	if GameState.has_sweets_box:
		beats.append({
			"speaker": "Mama (Bonus: Box of Sweets!)",
			"side": "right",
			"char": PortraitRig.Character.MAMA,
			"emotion": PortraitRig.Emotion.EXCITED,
			"sfx": "victory",
			"text": "Wait — he remembered a fresh box of basbousa with the red ribbon?! Okay, Baba, add ten extra points immediately!",
		})

	cutscene_box.play_beats(beats)


func _on_beat_shown(beat: Dictionary) -> void:
	var ch: int = int(beat.get("char", PortraitRig.Character.YOUSSEF))
	var rigs: Array[PortraitRig] = [youssef_rig, baba_rig, mama_rig, farah_rig]
	for r: PortraitRig in rigs:
		var speaking: bool = int(r.character) == ch
		r.is_active = speaking
		r.is_talking = speaking


func _on_ending_cutscene_finished() -> void:
	baba_rig.is_active = true
	mama_rig.is_active = true
	farah_rig.is_active = true
	youssef_rig.is_active = true
	baba_rig.is_talking = false
	mama_rig.is_talking = false
	farah_rig.is_talking = false
	youssef_rig.is_talking = false
	var key: String = GameState.get_ending_key()
	var data: Dictionary = ENDINGS.get(key, ENDINGS["neutral_neutral"])
	var pct: float = GameState.get_egp_percentage()

	ending_label.text = str(data["title"])
	stats_label.text = "Alignment: %s\nTotal Earned: %d / %d EGP (%.1f%%) · Remaining Wallet: %d EGP · Gigs Cleared: %d/6 · Sweets Box: %s" % [
		key.replace("_", " / ").to_upper(),
		GameState.total_egp_earned,
		GameState.max_possible_egp,
		pct,
		GameState.egp_balance,
		GameState.completed_minigames.size(),
		"Yes (+Reaction!)" if GameState.has_sweets_box else "No",
	]
	summary_card.visible = true
	play_again_button.grab_focus()
