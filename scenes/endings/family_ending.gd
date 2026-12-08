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
		"baba": "Mashallah, Youssef! Tailored navy suit, crisp collar, and Ammo Sayed called singing your praises across the whole café.",
		"mama": "Look at him, Farah! Respectful, hardworking, and dressed like a true ibn el-nas — ahlan ya ibni, welcome to the family!",
		"farah": "(Slides him a steaming cup of ahwa mazbout) I knew you'd pull it off! Say yes already, Baba!",
	},
	"lawful_neutral": {
		"title": "POLISHED & EARNEST (Lawful Neutral)",
		"baba_emo": PortraitRig.Emotion.HAPPY,
		"mama_emo": PortraitRig.Emotion.HAPPY,
		"farah_emo": PortraitRig.Emotion.HAPPY,
		"baba": "Clean suit, steady manners. You looked a bit breathless walking in, son, so let's sit and catch your breath.",
		"mama": "A respectable suit says you took tonight seriously — sit down, Youssef, I saved the warm tea for you.",
		"farah": "(Hands him the ahwa cup with a soft smile) Take a deep breath — Mama's already smiling, you did fine.",
	},
	"lawful_evil": {
		"title": "EMPTY-WALLET TAILORING (Lawful Evil)",
		"baba_emo": PortraitRig.Emotion.SKEPTICAL,
		"mama_emo": PortraitRig.Emotion.NERVOUS,
		"farah_emo": PortraitRig.Emotion.SHOCKED,
		"baba": "Nice collar, Youssef... though you dipped out on the cyber gigs so early Ammo Sayed's phone is still ringing off the hook.",
		"mama": "Crisp sleeves can't hide an empty gig ledger, son — finish your commitments before coming back for the fatiha.",
		"farah": "(Sighs, tapping his ahwa cup) Why did you bail on half the café?! Clear those stations next time and come back properly!",
	},
	"neutral_good": {
		"title": "WARM & AUTHENTIC (Neutral Good)",
		"baba_emo": PortraitRig.Emotion.HAPPY,
		"mama_emo": PortraitRig.Emotion.PROUD,
		"farah_emo": PortraitRig.Emotion.EXCITED,
		"baba": "Smart casual, zero pretense, and you aced the neighborhood's gigs in record time. I respect a man who delivers.",
		"mama": "He looks comfortable, genuine, and everyone at El-Sa3ada bragged about him — Mabrouk, my dear!",
		"farah": "(Grinning ear-to-ear while serving ahwa mazbout) See Baba?! No stiff tuxedo needed when his work speaks first!",
	},
	"neutral_neutral": {
		"title": "THE HONEST EFFORT (Neutral Neutral)",
		"baba_emo": PortraitRig.Emotion.NEUTRAL,
		"mama_emo": PortraitRig.Emotion.HAPPY,
		"farah_emo": PortraitRig.Emotion.HAPPY,
		"baba": "Alright, you kept things tidy, earned your fair share, and didn't overpromise. Honest start for one chaotic afternoon.",
		"mama": "He's polite, Farah, and you can tell he tried his best today — let's talk over ahwa!",
		"farah": "(Whispers as she passes the coffee tray) Honest ahwa mazbout, no salt today — you earned another date with Baba!",
	},
	"neutral_evil": {
		"title": "HALF-BROKE & FLAKY (Neutral Evil)",
		"baba_emo": PortraitRig.Emotion.SKEPTICAL,
		"mama_emo": PortraitRig.Emotion.NERVOUS,
		"farah_emo": PortraitRig.Emotion.NERVOUS,
		"baba": "The blazer is fine, ya ibni... until we ask why you rage-quit half the cyber café desks before five o'clock.",
		"mama": "Checking your watch won't help, Youssef. Finish what you start before asking for my daughter's hand.",
		"farah": "(Passes extra-bitter dark ahwa) Look, I'm rooting for you, habibi... just finish the gigs before dinner next time!",
	},
	"chaotic_good": {
		"title": "THE LEGEND IN FLIP-FLOPS (Chaotic Good)",
		"baba_emo": PortraitRig.Emotion.SHOCKED,
		"mama_emo": PortraitRig.Emotion.EXCITED,
		"farah_emo": PortraitRig.Emotion.HAPPY,
		"baba": "Did you seriously walk into my salon wearing an Ahly jersey and orange shibshib?! ...Wait, you saved the WHOLE street's servers?!",
		"mama": "Hahaha! Baba is stunned, Youssef — completely shameless outfit, golden heart, and somehow it works!",
		"farah": "(Crying laughing behind her hands) Baba, he literally saved six regulars' deadlines in beach sandals — honestly I respect it!",
	},
	"chaotic_neutral": {
		"title": "BOLDLY UNDERDRESSED (Chaotic Neutral)",
		"baba_emo": PortraitRig.Emotion.SKEPTICAL,
		"mama_emo": PortraitRig.Emotion.SHOCKED,
		"farah_emo": PortraitRig.Emotion.NERVOUS,
		"baba": "Cargo shorts and shibshib to propose to my daughter? Either you have fearless confidence or zero laundry done.",
		"mama": "Farah is hiding behind the cushion, Youssef — good thing you're charming, because that jersey needs explaining!",
		"farah": "(Peeks over the teacup laughing nervously) Youssef!! Couldn't you at least swap the plastic shibshib for white sneakers?!",
	},
	"chaotic_evil": {
		"title": "SALON CATASTROPHE (Chaotic Evil)",
		"baba_emo": PortraitRig.Emotion.PANICKED,
		"mama_emo": PortraitRig.Emotion.SHOCKED,
		"farah_emo": PortraitRig.Emotion.PANICKED,
		"baba": "Plastic shibshib, neon jersey, barely a gig finished, AND late for the basbousa?! Door's behind you, ya fandem!",
		"mama": "Youssef!! Not even a miracle lint roller could save tonight — head back to the café and try again tomorrow!",
		"farah": "(Hands him his coffee cup and whispers) I put three spoons of salt in that ahwa. Run!!",
	},
}

const ALIGNMENT_LABELS: Array[Dictionary] = [
	{"key": "lawful_good", "short": "LG"}, {"key": "lawful_neutral", "short": "LN"}, {"key": "lawful_evil", "short": "LE"},
	{"key": "neutral_good", "short": "NG"}, {"key": "neutral_neutral", "short": "NN"}, {"key": "neutral_evil", "short": "NE"},
	{"key": "chaotic_good", "short": "CG"}, {"key": "chaotic_neutral", "short": "CN"}, {"key": "chaotic_evil", "short": "CE"},
]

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
@onready var album_grid_label: Label = %AlbumGridLabel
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
	GameState.record_ending_unlocked(key)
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

	var baba_line: String = str(data["baba"])
	if GameState.completed_minigames.size() < 4 and GameState.get_moral_axis() == GameState.MoralAxis.GOOD:
		baba_line = "Clean look and solid payday — though Ammo Sayed says a couple desks are still warm back at the café!"

	var opening_line: String = "Assalamu alaikum, ya 'ammi! Sorry the Cairo traffic nearly ended me — I'm here to ask for Farah's hand!"
	if GameState.arrived_late:
		opening_line = "Assalamu alaikum! I know the deadline clock hit zero, please don't lock the salon door!"

	var beats: Array[Dictionary] = [
		{
			"speaker": "Youssef",
			"side": "left",
			"char": PortraitRig.Character.YOUSSEF,
			"emotion": youssef_rig.emotion,
			"left_char": PortraitRig.Character.YOUSSEF,
			"right_char": PortraitRig.Character.FARAH,
			"right_emotion": data["farah_emo"],
			"text": opening_line,
		},
		{
			"speaker": "Baba",
			"side": "right",
			"char": PortraitRig.Character.BABA,
			"emotion": data["baba_emo"],
			"text": baba_line,
		},
		{
			"speaker": "Mama",
			"side": "right",
			"char": PortraitRig.Character.MAMA,
			"emotion": data["mama_emo"],
			"text": str(data["mama"]),
		},
		{
			"speaker": "Farah (Ahwa El-Arees)",
			"side": "right",
			"char": PortraitRig.Character.FARAH,
			"emotion": data["farah_emo"],
			"sfx": "victory" if GameState.get_moral_axis() == GameState.MoralAxis.GOOD else "ui_click",
			"text": str(data["farah"]),
		},
	]

	if GameState.arrived_late:
		beats.insert(2, {
			"speaker": "Baba (Tapping His Watch)",
			"side": "right",
			"char": PortraitRig.Character.BABA,
			"emotion": PortraitRig.Emotion.SKEPTICAL,
			"text": "And look at the wall clock — past curfew! Even the basbousa cooled down waiting for you!",
		})

	if GameState.has_sweets_box:
		beats.append({
			"speaker": "Mama (Bonus: El-Abd Gateau Box!)",
			"side": "right",
			"char": PortraitRig.Character.MAMA,
			"emotion": PortraitRig.Emotion.EXCITED,
			"sfx": "victory",
			"text": "Wait — an El-Abd Gateau & Oriental Sweets box with the red ribbon?! Okay, Baba, add ten extra points immediately!",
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
	var pace_tag: String = "OVERTIME" if GameState.arrived_late else "On Time"
	stats_label.text = "Alignment: %s (%s)   ·   Earned: %d / %d EGP (%.1f%%)   ·   Gigs: %d/6   ·   El-Abd Box: %s" % [
		key.replace("_", " / ").to_upper(),
		pace_tag,
		GameState.total_egp_earned,
		GameState.max_possible_egp,
		pct,
		GameState.completed_minigames.size(),
		"Included!" if GameState.has_sweets_box else "None",
	]
	if album_grid_label != null:
		var stamps: Array[String] = []
		for al: Dictionary in ALIGNMENT_LABELS:
			var ak: String = str(al["key"])
			var short_code: String = str(al["short"])
			stamps.append("[%s ✓]" % short_code if GameState.unlocked_endings.has(ak) else "[ %s ]" % short_code)
		album_grid_label.text = "Salon Verdict Album (%d / 9):  %s" % [GameState.get_unlocked_ending_count(), "  ".join(stamps)]
	summary_card.visible = true
	play_again_button.grab_focus()
