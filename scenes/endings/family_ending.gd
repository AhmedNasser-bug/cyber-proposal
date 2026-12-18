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
	main_menu_button.pressed.connect(func() -> void:
		SfxSynth.play("ui_click")
		SceneRouter.go_to("main_menu")
	)
	album_button.pressed.connect(func() -> void: endings_gallery.open())
	quit_button.pressed.connect(func() -> void:
		confirm_dialog.open("Exit Game?", "Are you sure you want to close Cyber Proposal?", "Exit")
	)
	endings_gallery.closed.connect(func() -> void: album_button.grab_focus())
	endings_gallery.album_reset.connect(_refresh_album_label)
	confirm_dialog.confirmed.connect(func() -> void: get_tree().quit())
	confirm_dialog.cancelled.connect(func() -> void: quit_button.grab_focus())
	cutscene_box.cutscene_finished.connect(_on_ending_cutscene_finished)
	cutscene_box.beat_shown.connect(_on_beat_shown)

	_play_ending_sequence()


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
	if GameState.late_tier == GameState.LateTier.STOOD_UP:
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

	if GameState.late_tier == GameState.LateTier.STOOD_UP:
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
	var pkg: Dictionary = build_ending_package()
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
	ending_label.text = str(pkg["title"])
	stats_label.text = str(pkg["stats"])
	if album_grid_label != null:
		album_grid_label.text = str(pkg["album"])
	_inject_ending_cg_in_card(summary_card, str(pkg.get("art_path", "")))
	summary_card.visible = true
	play_again_button.grab_focus()


func _refresh_album_label() -> void:
	if album_grid_label != null:
		var pkg: Dictionary = build_ending_package(false)
		album_grid_label.text = str(pkg["album"])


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
