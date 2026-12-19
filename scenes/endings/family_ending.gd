class_name FamilyEnding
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
		"baba": "Mashallah, Youssef! Tailored navy suit, crisp collar, and Ammo Sayed said you shattered every CRT wave in El-Sa3ada.",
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
		"baba": "Nice collar, Youssef... though you cashed out of the CRT cabinet so early Ammo Sayed thought the power tripped.",
		"mama": "Crisp sleeves can't hide an empty Arcade Pot, son — clear a few real waves before coming back for the fatiha.",
		"farah": "(Sighs, tapping his ahwa cup) Why did you bail on Wave 1?! Shatter a Crystal Tower next time and come back properly!",
	},
	"neutral_good": {
		"title": "WARM & AUTHENTIC (Neutral Good)",
		"baba_emo": PortraitRig.Emotion.HAPPY,
		"mama_emo": PortraitRig.Emotion.PROUD,
		"farah_emo": PortraitRig.Emotion.EXCITED,
		"baba": "Smart casual, zero pretense, and you conquered the Café Arcade's waves in record time. I respect a man who delivers.",
		"mama": "He looks comfortable, genuine, and everyone at El-Sa3ada bragged about his run — Mabrouk, my dear!",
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
		"baba": "The blazer is fine, ya ibni... until we ask why you quit the arcade rig half-empty before dinner.",
		"mama": "Checking your watch won't help, Youssef. Finish your arcade waves before asking for my daughter's hand.",
		"farah": "(Passes extra-bitter dark ahwa) Look, I'm rooting for you, habibi... just earn a proper pot before dinner next time!",
	},
	"chaotic_good": {
		"title": "THE LEGEND IN FLIP-FLOPS (Chaotic Good)",
		"baba_emo": PortraitRig.Emotion.SHOCKED,
		"mama_emo": PortraitRig.Emotion.EXCITED,
		"farah_emo": PortraitRig.Emotion.HAPPY,
		"baba": "Did you seriously walk into my salon wearing an Ahly jersey and orange shibshib?! ...Wait, you beat the Math-Art Bosses in THOSE?!",
		"mama": "Hahaha! Baba is stunned, Youssef — completely shameless outfit, golden heart, and somehow it works!",
		"farah": "(Crying laughing behind her hands) Baba, he literally cleared the Café Arcade in beach sandals — honestly I respect it!",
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
		"baba": "Plastic shibshib, neon jersey, barely an orb banked, AND late for the basbousa?! Door's behind you, ya fandem!",
		"mama": "Youssef!! Not even a miracle lint roller could save tonight — head back to the café and try again tomorrow!",
		"farah": "(Hands him his coffee cup and whispers) I put three spoons of salt in that ahwa. Run!!",
	},
	"secret_high": {
		"title": "COOKED IN THE SALON (Secret Ending)",
		"baba_emo": PortraitRig.Emotion.PANICKED,
		"mama_emo": PortraitRig.Emotion.SHOCKED,
		"farah_emo": PortraitRig.Emotion.PANICKED,
		"baba": "OBJECTION!! Why are your pupils spinning like ceiling fans, son?! Did you visit the purple alley before knocking on my door?!",
		"mama": "Ya sater!! He just offered an empty glass to the chandelier and told it 'mabrouk'! Get the cold water, Farah!",
		"farah": "(Buries face in both hands) Youssef!! I told you to WAIT for the buzz cooldown to expire before coming upstairs!!",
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
@onready var youssef_card: PanelContainer = %YoussefCard
@onready var baba_card: PanelContainer = %BabaCard
@onready var mama_card: PanelContainer = %MamaCard
@onready var farah_card: PanelContainer = %FarahCard
@onready var cutscene_box: CutsceneBox = %CutsceneBox
@onready var summary_card: PanelContainer = %SummaryCard
@onready var ending_label: Label = %EndingLabel
@onready var stats_label: Label = %StatsLabel
@onready var album_grid_label: Label = %AlbumGridLabel
@onready var play_again_button: Button = %PlayAgainButton
@onready var main_menu_button: Button = %MainMenuButton
@onready var album_button: Button = %AlbumButton
@onready var quit_button: Button = %QuitButton
@onready var endings_gallery: EndingsGallery = %EndingsGallery
@onready var confirm_dialog: ConfirmDialog = %ConfirmDialog

var _was_new_unlock: bool = false
var _current_ending_key: String = "neutral_neutral"
var _ending_ui_layer: CanvasLayer = null
var _bento_root: Control = null
var _bento_stage: Control = null
var _bento_cards: Array[Control] = []
var _insert_overlay: EndingInsertOverlay = null
var _bento_continue_btn: Button = null
var _bento_play_again_btn: Button = null
var _bento_album_btn: Button = null
var _bento_quit_btn: Button = null
var _bento_lang_btn: Button = null
var _bento_pkg: Dictionary = {}


func _ready() -> void:
	theme = CyberTheme.get_theme()
	CyberTheme.attach_vignette_layer(self, 0.40, 0.08, 6)
	var plate_sb := StyleBoxFlat.new()
	plate_sb.bg_color = Color(0.03, 0.04, 0.075, 0.96)
	plate_sb.set_content_margin_all(4)
	for card: PanelContainer in [youssef_card, baba_card, mama_card, farah_card]:
		var nb: PanelContainer = card.get_node_or_null("VBox/NameBg") as PanelContainer
		if nb != null:
			nb.add_theme_stylebox_override("panel", plate_sb)
	summary_card.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("f59e0b"), 0.94, 0.0))
	CyberTheme.style_racing_button(play_again_button, Color("22d3ee"), true, 15)
	CyberTheme.style_racing_button(main_menu_button, Color("f59e0b"), false, 15)
	CyberTheme.style_racing_button(album_button, Color("a78bfa"), false, 15)
	CyberTheme.style_racing_button(quit_button, Color("fb7185"), false, 14)
	backdrop.show_sweets_box = GameState.has_sweets_box
	summary_card.visible = false
	cutscene_box.show_portraits = false

	play_again_button.pressed.connect(func() -> void:
		SfxSynth.play("ui_confirm")
		SceneRouter.go_to("phone_call")
	)
	main_menu_button.pressed.connect(_trigger_insert_and_menu)
	album_button.pressed.connect(func() -> void: endings_gallery.open())
	quit_button.pressed.connect(func() -> void:
		confirm_dialog.open("Exit Game?", "Are you sure you want to close Cyber Proposal?", "Exit")
	)
	endings_gallery.closed.connect(func() -> void:
		if _bento_album_btn != null and _bento_root != null and _bento_root.visible:
			_bento_album_btn.grab_focus()
		else:
			album_button.grab_focus()
	)
	endings_gallery.album_reset.connect(_refresh_album_label)
	confirm_dialog.confirmed.connect(func() -> void: get_tree().quit())
	confirm_dialog.cancelled.connect(func() -> void:
		if _bento_quit_btn != null and _bento_root != null and _bento_root.visible:
			_bento_quit_btn.grab_focus()
		else:
			quit_button.grab_focus()
	)
	cutscene_box.cutscene_finished.connect(_on_ending_cutscene_finished)
	cutscene_box.beat_shown.connect(_on_beat_shown)

	var loc_n: Node = get_tree().root.get_node_or_null("Loc")
	if loc_n != null and loc_n.has_signal("language_changed"):
		loc_n.connect("language_changed", Callable(self, "_on_lang_changed"))

	_ending_ui_layer = CanvasLayer.new()
	_ending_ui_layer.name = "EndingUILayer"
	_ending_ui_layer.layer = 8 # Above CutsceneBox (0) & Vignette (6), below PauseMenu (10) & Gallery (12)
	add_child(_ending_ui_layer)

	_insert_overlay = EndingInsertOverlay.new()
	_insert_overlay.name = "EndingInsertOverlay"
	_insert_overlay.visible = false
	_ending_ui_layer.add_child(_insert_overlay)

	_play_ending_sequence()


func _exit_tree() -> void:
	var loc_n: Node = get_tree().root.get_node_or_null("Loc") if get_tree() != null else null
	if loc_n != null and loc_n.has_signal("language_changed") and loc_n.is_connected("language_changed", Callable(self, "_on_lang_changed")):
		loc_n.disconnect("language_changed", Callable(self, "_on_lang_changed"))


func _on_lang_changed(_lang: String) -> void:
	if _bento_root != null and _bento_root.visible and not _bento_pkg.is_empty():
		_show_bento_verdict(_bento_pkg, false)


static func build_ending_package(record_unlock: bool = true) -> Dictionary:
	var key: String = GameState.get_ending_key()
	if record_unlock:
		GameState.record_ending_unlocked(key)
	var data: Dictionary = ENDINGS.get(key, ENDINGS["neutral_neutral"])
	var youssef_emo: int = PortraitRig.Emotion.HAPPY if GameState.get_moral_axis() == GameState.MoralAxis.GOOD else PortraitRig.Emotion.NERVOUS
	var art_path: String = "res://assets/art/endings/ending_%s.png" % key

	var baba_line: String = str(data["baba"])
	var opening_line: String = Loc.bi(
		"Assalamu alaikum, ya 'ammi! Straight from Cyber El-Sa3ada — I'm here to ask for Farah's hand!",
		"السلام عليكم يا عمي! جاي لك طوالي من سايبر السعادة عشان أطلب إيد فرح!"
	)
	if key == GameState.SECRET_ENDING_KEY:
		opening_line = Loc.bi(
			"Assalamu... whoaaa, ya 'ammi! Your living room chandelier is rendering at 144 FPS!!",
			"السلام... وااااو يا عمي! النجفة بتاعتكم شغالة 144 فريم في الثانية!!"
		)
	elif GameState.late_tier == GameState.LateTier.STOOD_UP:
		opening_line = Loc.bi(
			"Assalamu alaikum?! Please tell me there's still a spark left in the oven — the Math-Art Boss kept spawning!",
			"السلام عليكم؟! قولوا لي إن البسبوسة لسه دافية — البوس بتاع الماث أرت مش عايز يموت!"
		)
	elif GameState.late_tier == GameState.LateTier.BABA_FUMING:
		opening_line = Loc.bi(
			"Assalamu alaikum, ya 'ammi! Just ONE extra wave at the café took longer than expected!",
			"السلام عليكم يا عمي! جولة زيادة واحدة في السايبر طولت شوية غصب عني!"
		)
	elif GameState.arrived_late:
		opening_line = "Assalamu alaikum! I know the proposal clock hit zero, please don't lock the salon door!"

	var beats: Array[Dictionary] = [
		{
			"speaker": "Youssef",
			"side": "left",
			"char": PortraitRig.Character.YOUSSEF,
			"emotion": youssef_emo,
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
			"sfx": "victory" if GameState.get_moral_axis() == GameState.MoralAxis.GOOD and not GameState.arrived_late else "ui_click",
			"text": str(data["farah"]),
		},
	]

	if key == GameState.SECRET_ENDING_KEY:
		beats.insert(1, {
			"speaker": Loc.bi("Baba (Slamming the Table)", "بابا (بيخبط على الترابيزة)"),
			"side": "right",
			"char": PortraitRig.Character.BABA,
			"emotion": PortraitRig.Emotion.PANICKED,
			"drama": "objection",
			"callout": Loc.t("callout_objection"),
			"text": Loc.bi("HOLD EVERYTHING!! He didn't even wait for the Back-Alley Plug's cooldown to expire before proposing (%s)!", "استنى عندك!! ده داخل يتقدم ومفعول الزقاق لسه شغال في دمه (%s)!") % GameState.get_active_drug_summary(Loc.is_ar()),
		})
	elif GameState.late_tier == GameState.LateTier.STOOD_UP:
		beats.insert(2, {
			"speaker": Loc.bi("Baba (Standing by the Locked Gate)", "بابا (واقف عند الباب)"),
			"side": "right",
			"char": PortraitRig.Character.BABA,
			"emotion": PortraitRig.Emotion.PANICKED,
			"drama": "objection",
			"callout": Loc.t("callout_objection"),
			"text": Loc.bi("STOOD US UP?! (+%.0fs OVERTIME!) Mama already put the basbousa in Tupperware while you gambled orbs in El-Sa3ada!!", "سبتنا نستنى كل ده؟! (+%.0f ثانية تأخير!) ماما شالت البسبوسة في العلب وأنت بتضرب في السايبر!!") % GameState.overtime_seconds,
		})
	elif GameState.late_tier == GameState.LateTier.BABA_FUMING:
		beats.insert(2, {
			"speaker": Loc.bi("Baba (Fuming at the Wall Clock)", "بابا (بيبص للساعة بغضب)"),
			"side": "right",
			"char": PortraitRig.Character.BABA,
			"emotion": PortraitRig.Emotion.SHOCKED,
			"drama": "objection",
			"callout": Loc.t("callout_objection"),
			"text": Loc.bi("Farah called you THREE TIMES!! Never keep a Cairo salon waiting over an arcade streak (+%.0fs LATE)!", "فرح كلمتك تلات مرات!! مينفعش تخلي صالون مصري يستنى عشان ستريك أركيد (+%.0f ثانية)!") % GameState.overtime_seconds,
		})
	elif GameState.arrived_late:
		beats.insert(2, {
			"speaker": Loc.bi("Baba (Tapping His Watch)", "بابا (بيخبط على ساعته)"),
			"side": "right",
			"char": PortraitRig.Character.BABA,
			"emotion": PortraitRig.Emotion.SKEPTICAL,
			"drama": "hold_it",
			"callout": Loc.t("callout_hold_it"),
			"text": Loc.bi("And look at the wall clock — past curfew! Even the basbousa cooled down waiting for you!", "وبص على الساعة — اتأخرت! حتى البسبوسة بردت وهي مستنياك!"),
		})

	if GameState.dealer_fake_label_owned:
		beats.append({
			"speaker": Loc.bi("Baba (Squinting at Your Collar Tag)", "بابا (بيدقق في التيكيت)"),
			"side": "right",
			"char": PortraitRig.Character.BABA,
			"emotion": PortraitRig.Emotion.SKEPTICAL,
			"drama": "hold_it",
			"callout": Loc.t("callout_hold_it"),
			"text": Loc.bi("Wait... is that Italian brand label taped on with duct tape from the back alley behind El-Sa3ada?!", "استنى كده... هو التيكيت الإيطالي ده ملزوق بلزق كهربا من الزقاق اللي ورا السايبر؟!"),
		})

	if GameState.egp_burned_on_merges > 0:
		beats.append({
			"speaker": Loc.bi("Farah (Checking His Receipt)", "فرح (بتشوف الفاتورة)"),
			"side": "right",
			"char": PortraitRig.Character.FARAH,
			"emotion": PortraitRig.Emotion.SHOCKED,
			"drama": "shock",
			"callout": Loc.t("callout_ya_sater"),
			"text": Loc.bi("Wait... did you seriously BURN %d EGP of your suit money fusing corrupted arcade cards?!", "استنى... إنت حرقت بجد %d ج من فلوس البدلة عشان تدمج كروت أركيد؟!") % GameState.egp_burned_on_merges,
		})

	if GameState.has_sweets_box:
		beats.append({
			"speaker": Loc.bi("Mama (Bonus: El-Abd Gateau Box!)", "ماما (مفاجأة: علبة العبد!)"),
			"side": "right",
			"char": PortraitRig.Character.MAMA,
			"emotion": PortraitRig.Emotion.EXCITED,
			"drama": "take_that",
			"callout": Loc.t("callout_take_that"),
			"sfx": "victory",
			"text": Loc.bi("Wait — an El-Abd Gateau & Oriental Sweets box with the red ribbon?! Okay, Baba, add ten extra points immediately!", "إيه ده — علبة حلويات العبد بالشريط الأحمر؟! خلاص يا بابا، زوده عشر درجات فوراً!"),
		})

	var title_txt: String = str(data["title"])
	if GameState.late_tier == GameState.LateTier.STOOD_UP:
		title_txt = "%s — STOOD THEM UP AT THE ARCADE!" % title_txt
	elif GameState.late_tier == GameState.LateTier.BABA_FUMING:
		title_txt = "%s — BABA IS FUMING!" % title_txt

	var pct: float = GameState.get_egp_percentage()
	var pace_tag: String = GameState.get_late_tier_label() if not GameState.arrived_late else GameState.get_overtime_display()
	var stats_txt: String = "Alignment: %s (%s) · Earned: %d EGP (%.1f%%) · Best Wave: %d · Bosses: %d · Merged EGP Burned: %d · Sweets: %s" % [
		key.replace("_", " / ").to_upper(),
		pace_tag,
		GameState.total_egp_earned,
		pct,
		GameState.best_wave_reached,
		GameState.bosses_defeated,
		GameState.egp_burned_on_merges,
		"Included!" if GameState.has_sweets_box else "None",
	]

	var stamps: Array[String] = []
	for al: Dictionary in ALIGNMENT_LABELS:
		var ak: String = str(al["key"])
		var short_code: String = str(al["short"])
		stamps.append("[%s ✓]" % short_code if GameState.unlocked_endings.has(ak) else "[ %s ]" % short_code)
	var album_txt: String = "Salon Verdict Album (%d / 9):  %s" % [GameState.get_unlocked_ending_count(), "  ".join(stamps)]

	return {
		"key": key,
		"art_path": art_path,
		"data": data,
		"youssef_emo": youssef_emo,
		"beats": beats,
		"title": title_txt,
		"stats": stats_txt,
		"album": album_txt,
	}


func _play_ending_sequence() -> void:
	_current_ending_key = GameState.get_ending_key()
	_was_new_unlock = (not GameState.secret_high_unlocked) if _current_ending_key == GameState.SECRET_ENDING_KEY else (not GameState.unlocked_endings.has(_current_ending_key))
	var pkg: Dictionary = build_ending_package(true)
	var data: Dictionary = pkg["data"] as Dictionary

	baba_rig.emotion = data["baba_emo"]
	mama_rig.emotion = data["mama_emo"]
	farah_rig.emotion = data["farah_emo"]
	youssef_rig.emotion = int(pkg["youssef_emo"])
	baba_rig.is_active = false
	mama_rig.is_active = false
	farah_rig.is_active = true
	youssef_rig.is_active = true
	if GameState.late_tier == GameState.LateTier.STOOD_UP:
		baba_rig.emotion = PortraitRig.Emotion.PANICKED
		farah_rig.emotion = PortraitRig.Emotion.PANICKED

	SfxSynth.play("doorbell", 1.0, -6.0)
	cutscene_box.play_beats(pkg["beats"] as Array[Dictionary])


func _on_beat_shown(beat: Dictionary) -> void:
	var ch: int = int(beat.get("char", PortraitRig.Character.YOUSSEF))
	var rigs: Array[PortraitRig] = [youssef_rig, baba_rig, mama_rig, farah_rig]
	var cards: Array[PanelContainer] = [youssef_card, baba_card, mama_card, farah_card]
	for i: int in range(rigs.size()):
		var r: PortraitRig = rigs[i]
		var card: PanelContainer = cards[i]
		var speaking: bool = int(r.character) == ch
		r.is_active = speaking
		r.is_talking = speaking
		var accent: Color = Color("f59e0b") if speaking else Color("334155")
		card.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(accent, 0.94, 0.0))
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(card, "scale", Vector2(1.07, 1.07) if speaking else Vector2(0.93, 0.93), 0.20)
		tw.tween_property(card, "modulate", Color(1.0, 1.0, 1.0, 1.0) if speaking else Color(0.62, 0.66, 0.74, 0.88), 0.18)


func _on_ending_cutscene_finished() -> void:
	baba_rig.is_active = true
	mama_rig.is_active = true
	farah_rig.is_active = true
	youssef_rig.is_active = true
	baba_rig.is_talking = false
	mama_rig.is_talking = false
	farah_rig.is_talking = false
	youssef_rig.is_talking = false
	for card: PanelContainer in [youssef_card, baba_card, mama_card, farah_card]:
		card.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("22d3ee"), 0.94, 0.0))
		card.scale = Vector2.ONE
		card.modulate = Color.WHITE
	var pkg: Dictionary = build_ending_package(false)
	_current_ending_key = str(pkg.get("key", GameState.get_ending_key()))
	_bento_pkg = pkg
	ending_label.text = str(pkg["title"])
	stats_label.text = str(pkg["stats"])
	if album_grid_label != null:
		album_grid_label.text = str(pkg["album"])
	# Keep legacy card hidden so the new Bento Verdict owns the stage cleanly (text stays synced for QA).
	summary_card.visible = false
	_show_bento_verdict(pkg, true)


func _refresh_album_label() -> void:
	var pkg: Dictionary = build_ending_package(false)
	_bento_pkg = pkg
	if album_grid_label != null:
		album_grid_label.text = str(pkg["album"])
	if _bento_root != null and _bento_root.visible:
		_show_bento_verdict(pkg, false)


func _trigger_insert_and_menu() -> void:
	if _insert_overlay == null:
		SceneRouter.go_to("main_menu")
		return
	SfxSynth.play("ui_confirm", 1.08, -6.0)
	if cutscene_box != null:
		cutscene_box.visible = false
	if salon_stage != null:
		salon_stage.visible = false
	if _bento_root != null:
		_bento_root.visible = false
	var unlocked_copy: Array[String] = []
	for s: String in GameState.unlocked_endings:
		unlocked_copy.append(s)
	_insert_overlay.setup(_current_ending_key, unlocked_copy, _was_new_unlock)


func _show_bento_verdict(pkg: Dictionary, animate: bool) -> void:
	if cutscene_box != null:
		cutscene_box.visible = false
	if salon_stage != null:
		salon_stage.visible = false
	if _bento_root != null:
		_bento_root.queue_free()
	_bento_cards.clear()

	var key: String = str(pkg.get("key", "neutral_neutral"))
	var data: Dictionary = pkg.get("data", {}) as Dictionary
	var accent: Color = EndingInsertOverlay.ACCENTS.get(key, Color("facc15"))
	var rtl_dir: int = Control.TEXT_DIRECTION_RTL if Loc.is_ar() else Control.TEXT_DIRECTION_AUTO
	var disp: Font = CyberTheme.get_display_font()
	var mono: Font = CyberTheme.get_mono_font()

	_bento_root = Control.new()
	_bento_root.name = "EndingBentoVerdict"
	_bento_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bento_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_ending_ui_layer.add_child(_bento_root)
	# Keep insert overlay above BentoVerdict inside layer 8
	if _insert_overlay != null and _insert_overlay.get_parent() == _ending_ui_layer:
		_ending_ui_layer.move_child(_insert_overlay, _ending_ui_layer.get_child_count() - 1)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.04, 0.08, 0.94)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_bento_root.add_child(bg)

	var top_bar := ColorRect.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 4.0
	top_bar.color = accent
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bento_root.add_child(top_bar)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_bottom", 20)
	_bento_root.add_child(margin)

	var main_vbox := VBoxContainer.new()
	main_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_vbox.add_theme_constant_override("separation", 12)
	margin.add_child(main_vbox)

	# --- HEADER ---
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 14)
	hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_vbox.add_child(hdr)

	var tbox := VBoxContainer.new()
	tbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tbox.add_theme_constant_override("separation", 2)
	hdr.add_child(tbox)

	var meta: Dictionary = _find_ending_meta(key)
	var short_code: String = str(meta.get("short", "??"))
	var tag_lbl := Label.new()
	tag_lbl.text_direction = rtl_dir
	var new_str: String = Loc.bi("  ·  ★ NEW UNLOCK!", "  ·  ★ نهاية جديدة!") if _was_new_unlock else ""
	if key == GameState.SECRET_ENDING_KEY:
		tag_lbl.text = Loc.bi("★ SECRET ENDING // YOU'RE COOKED!%s", "★ نهاية سرية // اتطبخت في الصالون!%s") % new_str
	else:
		tag_lbl.text = Loc.bi("FINAL VERDICT // %s%s", "القرار النهائي // %s%s") % [key.replace("_", " ").to_upper(), new_str]
	tag_lbl.add_theme_font_size_override("font_size", 11)
	tag_lbl.add_theme_color_override("font_color", accent)
	if mono != null:
		tag_lbl.add_theme_font_override("font", mono)
	tbox.add_child(tag_lbl)

	var title_lbl := Label.new()
	title_lbl.text_direction = rtl_dir
	title_lbl.text = str(meta.get("title_ar", pkg["title"])) if Loc.is_ar() else str(pkg["title"])
	title_lbl.add_theme_font_size_override("font_size", 26)
	title_lbl.add_theme_color_override("font_color", Color("f8fafc"))
	title_lbl.clip_text = true
	if disp != null:
		title_lbl.add_theme_font_override("font", disp)
	tbox.add_child(title_lbl)

	var hdr_btns := HBoxContainer.new()
	hdr_btns.alignment = BoxContainer.ALIGNMENT_END
	hdr_btns.add_theme_constant_override("separation", 8)
	hdr.add_child(hdr_btns)

	_bento_lang_btn = Button.new()
	_bento_lang_btn.text = Loc.bi("عربي", "EN")
	_bento_lang_btn.custom_minimum_size = Vector2(72, 32)
	CyberTheme.style_pill_button(_bento_lang_btn, Color("38bdf8"), 11)
	_bento_lang_btn.pressed.connect(func() -> void:
		var sm: Node = get_tree().root.get_node_or_null("SettingsManager")
		if sm != null and sm.has_method("set_language"):
			sm.call("set_language", "en" if Loc.is_ar() else "ar")
		else:
			Loc.toggle_lang()
		SfxSynth.play("ui_click", 1.12, -8.0)
	)
	hdr_btns.add_child(_bento_lang_btn)

	var unlock_pill := PanelContainer.new()
	var upsb := StyleBoxFlat.new()
	upsb.bg_color = Color(0.06, 0.09, 0.16, 0.95)
	upsb.border_color = accent
	upsb.set_border_width_all(2)
	upsb.set_corner_radius_all(3)
	upsb.content_margin_left = 12
	upsb.content_margin_right = 12
	upsb.content_margin_top = 4
	upsb.content_margin_bottom = 4
	unlock_pill.add_theme_stylebox_override("panel", upsb)
	var u_lbl := Label.new()
	u_lbl.text = "%d / 9" % GameState.get_unlocked_ending_count()
	u_lbl.add_theme_font_size_override("font_size", 14)
	u_lbl.add_theme_color_override("font_color", accent)
	if disp != null:
		u_lbl.add_theme_font_override("font", disp)
	unlock_pill.add_child(u_lbl)
	hdr_btns.add_child(unlock_pill)

	# --- BENTO STAGE (locked plain Panels so zero height blowout!) ---
	_bento_stage = Control.new()
	_bento_stage.name = "VerdictBentoStage"
	_bento_stage.clip_contents = true
	_bento_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bento_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bento_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bento_stage.resized.connect(_layout_bento_verdict_tiles)
	main_vbox.add_child(_bento_stage)

	# Tile 1: Left Hero Ending CG (0.58 x 1.0)
	var hero_card := _make_verdict_panel(accent, 4)
	_bento_stage.add_child(hero_card)
	_bento_cards.append(hero_card)

	var hero_vb := VBoxContainer.new()
	hero_vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hero_vb.offset_left = 4.0
	hero_vb.offset_top = 2.0
	hero_vb.offset_right = -2.0
	hero_vb.offset_bottom = -2.0
	hero_vb.add_theme_constant_override("separation", 0)
	hero_card.add_child(hero_vb)

	var art_holder := Control.new()
	art_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art_holder.clip_contents = true
	hero_vb.add_child(art_holder)

	var art_path: String = str(pkg.get("art_path", ""))
	if not art_path.is_empty() and ResourceLoader.exists(art_path):
		var cg_tex := TextureRect.new()
		cg_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		cg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		cg_tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		cg_tex.texture = ResourceLoader.load(art_path) as Texture2D
		art_holder.add_child(cg_tex)

	var badge := Label.new()
	badge.text = (" %s  ·  NEW! " % short_code) if _was_new_unlock else (" %s " % short_code)
	badge.position = Vector2(12, 10)
	badge.add_theme_font_size_override("font_size", 11)
	badge.add_theme_color_override("font_color", Color("090d16"))
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = accent
	bsb.set_corner_radius_all(3)
	bsb.content_margin_left = 6
	bsb.content_margin_right = 6
	bsb.content_margin_top = 2
	bsb.content_margin_bottom = 2
	badge.add_theme_stylebox_override("normal", bsb)
	art_holder.add_child(badge)

	var hero_cap := PanelContainer.new()
	var hcsb := StyleBoxFlat.new()
	hcsb.bg_color = Color(0.03, 0.05, 0.09, 0.98)
	hcsb.border_color = Color(accent.r, accent.g, accent.b, 0.40)
	hcsb.border_width_top = 1
	hcsb.content_margin_left = 14
	hcsb.content_margin_right = 14
	hcsb.content_margin_top = 8
	hcsb.content_margin_bottom = 9
	hero_cap.add_theme_stylebox_override("panel", hcsb)
	hero_vb.add_child(hero_cap)

	var farah_vb := VBoxContainer.new()
	farah_vb.add_theme_constant_override("separation", 2)
	hero_cap.add_child(farah_vb)
	var f_who := Label.new()
	f_who.text_direction = rtl_dir
	f_who.text = Loc.bi("FARAH'S REACTION", "رد فعل فرح")
	f_who.add_theme_font_size_override("font_size", 10)
	f_who.add_theme_color_override("font_color", Color("f472b6"))
	if mono != null:
		f_who.add_theme_font_override("font", mono)
	farah_vb.add_child(f_who)
	var f_line := Label.new()
	f_line.text_direction = Control.TEXT_DIRECTION_LTR
	f_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	f_line.text = str(data.get("farah", ""))
	f_line.add_theme_font_size_override("font_size", 12)
	f_line.add_theme_color_override("font_color", Color("f1f5f9"))
	farah_vb.add_child(f_line)

	# Tile 2: Top-Right — Baba & Mama Verdict Summary (0.40 x 0.36)
	var verdict_card := _make_verdict_panel(Color("fb7185"), 3)
	_bento_stage.add_child(verdict_card)
	_bento_cards.append(verdict_card)
	var v_vb := _make_card_vbox(verdict_card, 14, 10)
	_add_kicker(v_vb, Loc.bi("FAMILY VERDICT", "رأي الأهل"), Color("fb7185"), mono, rtl_dir)
	var baba_q := Label.new()
	baba_q.text_direction = Control.TEXT_DIRECTION_LTR
	baba_q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	baba_q.text = "BABA: %s" % str(data.get("baba", ""))
	baba_q.add_theme_font_size_override("font_size", 11)
	baba_q.add_theme_color_override("font_color", Color("fde68a"))
	v_vb.add_child(baba_q)
	var mama_q := Label.new()
	mama_q.text_direction = Control.TEXT_DIRECTION_LTR
	mama_q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mama_q.text = "MAMA: %s" % str(data.get("mama", ""))
	mama_q.add_theme_font_size_override("font_size", 11)
	mama_q.add_theme_color_override("font_color", Color("e2e8f0"))
	v_vb.add_child(mama_q)

	var chip_row := HFlowContainer.new()
	chip_row.add_theme_constant_override("h_separation", 6)
	chip_row.add_theme_constant_override("v_separation", 4)
	v_vb.add_child(chip_row)
	if GameState.has_sweets_box:
		_add_chip(chip_row, Loc.bi("EL-ABD SWEETS +10", "حلويات العبد +10"), Color("34d399"))
	if key == GameState.SECRET_ENDING_KEY:
		_add_chip(chip_row, Loc.bi("COOKED / STILL HIGH!", "مطبوخ / لسه شارب!"), Color("d946ef"))
	if GameState.arrived_late:
		_add_chip(chip_row, GameState.get_late_tier_label(), Color("ef4444"))
	else:
		_add_chip(chip_row, Loc.bi("ON TIME", "في الميعاد"), Color("38bdf8"))
	if GameState.dealer_fake_label_owned:
		_add_chip(chip_row, Loc.bi("ALLEY TAG", "تيكيت الزقاق"), Color("c084fc"))

	# Tile 3: Mid-Right — Run Ledger (0.40 x 0.35)
	var ledger_card := _make_verdict_panel(Color("f59e0b"), 3)
	_bento_stage.add_child(ledger_card)
	_bento_cards.append(ledger_card)
	var l_vb := _make_card_vbox(ledger_card, 14, 10)
	_add_kicker(l_vb, Loc.bi("RUN LEDGER // EGP & COMBAT", "حساب الجولة // الجنيه والقتال"), Color("f59e0b"), mono, rtl_dir)

	var egp_big := Label.new()
	egp_big.text = "%d EGP  (%.0f%%)" % [GameState.total_egp_earned, GameState.get_egp_percentage()]
	egp_big.add_theme_font_size_override("font_size", 24)
	egp_big.add_theme_color_override("font_color", Color("fde047"))
	if disp != null:
		egp_big.add_theme_font_override("font", disp)
	l_vb.add_child(egp_big)

	var stat_grid := GridContainer.new()
	stat_grid.columns = 2
	stat_grid.add_theme_constant_override("h_separation", 18)
	stat_grid.add_theme_constant_override("v_separation", 4)
	l_vb.add_child(stat_grid)
	var stats_pairs: Array[Array] = [
		[Loc.bi("BEST WAVE", "أعلى موجة"), str(GameState.best_wave_reached)],
		[Loc.bi("BOSSES SLAIN", "البوسات"), str(GameState.bosses_defeated)],
		[Loc.bi("MERGE BURN", "فلوس الدمج"), "%d EGP" % GameState.egp_burned_on_merges],
		[Loc.bi("STYLE AXIS", "أسلوب اللبس"), str(meta.get("order_label", ""))],
	]
	for sp: Array in stats_pairs:
		var sl := Label.new()
		sl.text = "%s: %s" % [str(sp[0]), str(sp[1])]
		sl.add_theme_font_size_override("font_size", 11)
		sl.add_theme_color_override("font_color", Color("cbd5e1"))
		if mono != null:
			sl.add_theme_font_override("font", mono)
		stat_grid.add_child(sl)

	# Tile 4: Bottom-Right — Mini 3x3 Matrix Preview (0.40 x 0.25)
	var map_card := _make_verdict_panel(Color("22d3ee"), 3)
	_bento_stage.add_child(map_card)
	_bento_cards.append(map_card)
	var m_row := HBoxContainer.new()
	m_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	m_row.offset_left = 14.0
	m_row.offset_top = 8.0
	m_row.offset_right = -14.0
	m_row.offset_bottom = -8.0
	m_row.add_theme_constant_override("separation", 14)
	map_card.add_child(m_row)

	var mini_grid := GridContainer.new()
	mini_grid.columns = 3
	mini_grid.add_theme_constant_override("h_separation", 4)
	mini_grid.add_theme_constant_override("v_separation", 4)
	mini_grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	m_row.add_child(mini_grid)
	for entry_v: Variant in GameState.ENDING_ALBUM_META:
		var em := entry_v as Dictionary
		var ek: String = str(em.get("key", ""))
		var found: bool = GameState.unlocked_endings.has(ek)
		var is_cur: bool = ek == key
		var cell_c := ColorRect.new()
		cell_c.custom_minimum_size = Vector2(36, 22)
		var col_e: Color = EndingInsertOverlay.ACCENTS.get(ek, Color("facc15"))
		cell_c.color = col_e if is_cur else (Color(col_e.r, col_e.g, col_e.b, 0.55) if found else Color("111827"))
		var cl := Label.new()
		cl.set_anchors_preset(Control.PRESET_FULL_RECT)
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cl.text = str(em.get("short", "?")) if found else "?"
		cl.add_theme_font_size_override("font_size", 9)
		cl.add_theme_color_override("font_color", Color("090d16") if found else Color("475569"))
		cell_c.add_child(cl)
		mini_grid.add_child(cell_c)

	var m_txt_vb := VBoxContainer.new()
	m_txt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_txt_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	m_txt_vb.add_theme_constant_override("separation", 2)
	m_row.add_child(m_txt_vb)
	_add_kicker(m_txt_vb, Loc.bi("3x3 SALON ARCHIVE", "أرشيف 3×3"), Color("22d3ee"), mono, rtl_dir)
	var m_desc := Label.new()
	m_desc.text_direction = rtl_dir
	m_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m_desc.text = Loc.bi("Click Continue to slot this ending into your 3x3 collection!", "اضغط متابعة عشان تحط النهاية دي في شبكة الـ3×3!")
	m_desc.add_theme_font_size_override("font_size", 11)
	m_desc.add_theme_color_override("font_color", Color("cbd5e1"))
	m_txt_vb.add_child(m_desc)

	# --- FOOTER ---
	var ftr := HBoxContainer.new()
	ftr.add_theme_constant_override("separation", 10)
	main_vbox.add_child(ftr)

	_bento_quit_btn = Button.new()
	_bento_quit_btn.text = Loc.bi("Quit", "خروج")
	_bento_quit_btn.custom_minimum_size = Vector2(96, 42)
	CyberTheme.style_racing_button(_bento_quit_btn, Color("fb7185"), false, 14)
	_bento_quit_btn.pressed.connect(func() -> void:
		confirm_dialog.open(Loc.bi("Exit Game?", "تخرج من اللعبة؟"), Loc.bi("Close Cyber Proposal?", "تقفل Cyber Proposal؟"), Loc.bi("Exit", "خروج"))
	)
	ftr.add_child(_bento_quit_btn)

	_bento_album_btn = Button.new()
	_bento_album_btn.text = Loc.bi("Album (%d/9)", "الألبوم (%d/9)") % GameState.get_unlocked_ending_count()
	_bento_album_btn.custom_minimum_size = Vector2(148, 42)
	CyberTheme.style_racing_button(_bento_album_btn, Color("a78bfa"), false, 14)
	_bento_album_btn.pressed.connect(func() -> void: endings_gallery.open())
	ftr.add_child(_bento_album_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ftr.add_child(spacer)

	_bento_play_again_btn = Button.new()
	_bento_play_again_btn.text = Loc.bi("Play Again", "العب تاني")
	_bento_play_again_btn.custom_minimum_size = Vector2(150, 42)
	CyberTheme.style_racing_button(_bento_play_again_btn, Color("22d3ee"), false, 14)
	_bento_play_again_btn.pressed.connect(func() -> void:
		SfxSynth.play("ui_confirm")
		SceneRouter.go_to("phone_call")
	)
	ftr.add_child(_bento_play_again_btn)

	_bento_continue_btn = Button.new()
	_bento_continue_btn.name = "ContinueToMenuButton"
	_bento_continue_btn.text = Loc.bi("Continue to Menu >>", "متابعة للقائمة >>")
	_bento_continue_btn.custom_minimum_size = Vector2(236, 44)
	CyberTheme.style_racing_button(_bento_continue_btn, accent, true, 15)
	_bento_continue_btn.pressed.connect(_trigger_insert_and_menu)
	ftr.add_child(_bento_continue_btn)

	_layout_bento_verdict_tiles()
	_bento_continue_btn.grab_focus()

	if animate and not _is_reduce_flashes():
		for i: int in range(_bento_cards.size()):
			var c: Control = _bento_cards[i]
			c.modulate.a = 0.0
			c.scale = Vector2(0.93, 0.93)
			var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(c, "modulate:a", 1.0, 0.20).set_delay(float(i) * 0.08)
			tw.tween_property(c, "scale", Vector2.ONE, 0.26).set_delay(float(i) * 0.08)


func _layout_bento_verdict_tiles() -> void:
	if _bento_stage == null or _bento_cards.size() < 4:
		return
	var sz: Vector2 = _bento_stage.size
	if sz.x < 40.0 or sz.y < 40.0:
		sz = Vector2(1208.0, 520.0)
	var rects: Array[Rect2] = [
		Rect2(0.0, 0.0, 0.56, 1.0),
		Rect2(0.58, 0.0, 0.42, 0.37),
		Rect2(0.58, 0.40, 0.42, 0.33),
		Rect2(0.58, 0.76, 0.42, 0.24),
	]
	for i: int in range(4):
		var c: Control = _bento_cards[i]
		var rr: Rect2 = rects[i]
		c.position = Vector2(rr.position.x * sz.x, rr.position.y * sz.y)
		c.size = Vector2(rr.size.x * sz.x, rr.size.y * sz.y)
		c.pivot_offset = c.size * 0.5


func _make_verdict_panel(accent: Color, left_w: int) -> Panel:
	var p := Panel.new()
	p.clip_contents = true
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.06, 0.11, 0.98)
	sb.border_color = accent
	sb.border_width_left = left_w
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(4)
	p.add_theme_stylebox_override("panel", sb)
	return p


func _make_card_vbox(parent_panel: Panel, pad_x: int, pad_y: int) -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = float(pad_x)
	vb.offset_top = float(pad_y)
	vb.offset_right = -float(pad_x)
	vb.offset_bottom = -float(pad_y)
	vb.add_theme_constant_override("separation", 5)
	parent_panel.add_child(vb)
	return vb


func _add_kicker(vb: VBoxContainer, txt: String, col: Color, mono: Font, rtl_dir: int) -> void:
	var l := Label.new()
	l.text_direction = rtl_dir
	l.text = txt
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", col)
	if mono != null:
		l.add_theme_font_override("font", mono)
	vb.add_child(l)


func _add_chip(parent: HFlowContainer, txt: String, col: Color) -> void:
	var lbl := Label.new()
	lbl.text = " %s " % txt
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", Color("090d16"))
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	lbl.add_theme_stylebox_override("normal", sb)
	parent.add_child(lbl)


func _find_ending_meta(key: String) -> Dictionary:
	if key == GameState.SECRET_ENDING_KEY:
		return {
			"key": GameState.SECRET_ENDING_KEY,
			"short": "★",
			"order_label": "SECRET",
			"moral_label": "COOKED",
			"title": "COOKED IN THE SALON",
			"title_ar": "مطبوخ في الصالون",
			"art": "res://assets/art/endings/ending_secret_high.png",
		}
	for entry_v: Variant in GameState.ENDING_ALBUM_META:
		if entry_v is Dictionary and str((entry_v as Dictionary).get("key", "")) == key:
			return entry_v as Dictionary
	return {}


func _is_reduce_flashes() -> bool:
	var sm: Node = get_tree().root.get_node_or_null("SettingsManager")
	return bool(sm.get("reduce_flashes")) if sm != null else false


static func _inject_ending_cg_in_card(card: PanelContainer, art_path: String) -> void:
	if card == null or art_path.is_empty() or not ResourceLoader.exists(art_path):
		return
	var vbox: VBoxContainer = card.get_node_or_null("Margin/VBox") as VBoxContainer
	if vbox == null:
		return
	var frame: PanelContainer = vbox.get_node_or_null("EndingCGFrame") as PanelContainer
	var tex_rect: TextureRect = null
	if frame == null:
		frame = PanelContainer.new()
		frame.name = "EndingCGFrame"
		frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var f_sb := StyleBoxFlat.new()
		f_sb.bg_color = Color("090b10")
		f_sb.border_color = Color("facc15")
		f_sb.set_border_width_all(3)
		f_sb.set_content_margin_all(4)
		frame.add_theme_stylebox_override("panel", f_sb)
		tex_rect = TextureRect.new()
		tex_rect.name = "EndingCGTex"
		tex_rect.custom_minimum_size = Vector2(448, 252)
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		frame.add_child(tex_rect)
		vbox.add_child(frame)
		vbox.move_child(frame, mini(1, vbox.get_child_count() - 1))
	else:
		tex_rect = frame.get_node_or_null("EndingCGTex") as TextureRect
	if tex_rect != null:
		tex_rect.texture = ResourceLoader.load(art_path) as Texture2D
