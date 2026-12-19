extends Control
## Interactive Bento Grid Pre-Run Introduction Presentation.
## 3 themed slides x 4 asymmetric bento tiles each:
##   1) THE STORY — Youssef, professional net-café bum
##   2) THE ARCADE — Pure Brawlhalla combat, temp weapon pods, East/Sky scaling, Bosses
##   3) THE FAMILY — Boutique outfits, Baba, Mama, and 9 endings (+ dark alley hint)
## Each click / Space / Enter reveals the next bento tile; clicking when full advances slides,
## and completing Slide 3 transitions directly into Farah's Phone Call (`phone_call`).

signal intro_finished

@onready var pause_menu: PauseMenu = %PauseMenu

var _slides: Array[Dictionary] = []
var _slide_idx: int = 0
var _revealed_count: int = 0
var _tile_cards: Array[Control] = []
var _tile_slot_frames: Array[Panel] = []
var _transitioning: bool = false

var _bg_rect: ColorRect = null
var _accent_bar: ColorRect = null
var _slide_tag_lbl: Label = null
var _slide_title_lbl: Label = null
var _slide_sub_lbl: Label = null
var _step_dots: Array[Panel] = []
var _bento_area: Control = null
var _progress_bar: ProgressBar = null
var _progress_fill: StyleBoxFlat = null
var _counter_lbl: Label = null
var _hint_lbl: Label = null
var _next_btn: Button = null
var _back_btn: Button = null
var _skip_btn: Button = null
var _lang_btn: Button = null
var _is_ready: bool = false


func _ready() -> void:
	theme = CyberTheme.get_theme()
	CyberTheme.attach_vignette_layer(self, 0.36, 0.04, 4)
	_build_slides_data()
	_build_ui()
	_is_ready = true
	if Loc != null:
		Loc.language_changed.connect(_on_lang_changed)
	_show_slide(0, true)
	# Immediately reveal tile 1 on entrance so the player sees vibrant art right away!
	reveal_next()


func _exit_tree() -> void:
	if Loc != null and Loc.language_changed.is_connected(_on_lang_changed):
		Loc.language_changed.disconnect(_on_lang_changed)


func _on_lang_changed(_code: String) -> void:
	if not _is_ready:
		return
	var saved_slide: int = _slide_idx
	var saved_rev: int = _revealed_count
	_build_slides_data()
	_show_slide(saved_slide, false)
	for i: int in range(mini(saved_rev, _tile_cards.size())):
		_reveal_tile_instant(i)
	_revealed_count = mini(saved_rev, _tile_cards.size())
	_refresh_chrome()


func _build_slides_data() -> void:
	_slides = [
		{
			"id": "story",
			"tag": Loc.bi("SLIDE 01 // THE STORY", "شريحة 01 // الحكاية"),
			"title": Loc.bi("MEET YOUSSEF: PROFESSIONAL NET-CAFÉ BUM", "تعرّف على يوسف: بطل السايبر العاطل"),
			"sub": Loc.bi("0 EGP in his pocket. 10,000 hours on CRT-04. One proposal tonight.", "صفر جنيه في جيبه. 10,000 ساعة على الأركيد. وخطوبة النهارده بالليل."),
			"bg": Color("101726"),
			"accent": Color("f59e0b"),
			"accent_b": Color("22d3ee"),
			"tiles": [
				{
					"rect": Rect2(0.0, 0.0, 0.31, 1.0),
					"art": "res://assets/art/portraits/portrait_youssef.png",
					"diagram": "",
					"badge": Loc.bi("THE HERO", "البطل"),
					"heading": Loc.bi("Just a Café Bum", "ملك السايبر"),
					"body": Loc.bi("No fancy job, no savings — the only place Youssef actually knows his way around is Cyber El-Sa3ada Net Café.", "لا شغلانة فخمة ولا تحويشة — المكان الوحيد اللي يوسف فاهمه في حياته هو سايبر السعادة."),
					"accent": Color("22d3ee"),
					"voice": PortraitRig.Character.YOUSSEF,
					"stretch": TextureRect.STRETCH_KEEP_ASPECT_CENTERED,
				},
				{
					"rect": Rect2(0.33, 0.0, 0.67, 0.50),
					"art": "res://assets/art/menu_sunlit_cairo.png",
					"diagram": "",
					"badge": Loc.bi("THE WORLD", "الشارع"),
					"heading": Loc.bi("Cairo Dusk Boulevard", "شارع القاهرة وقت الغروب"),
					"body": Loc.bi("One street holds everything: Cyber El-Sa3ada (left), El-Anaqa Boutique (right), and Farah's building straight ahead.", "شارع واحد فيه كل حاجة: السايبر على الشمال، بوتيك الأناقة على اليمين، وعمارة فرح في الآخر."),
					"accent": Color("f59e0b"),
					"voice": -1,
					"stretch": TextureRect.STRETCH_KEEP_ASPECT_COVERED,
				},
				{
					"rect": Rect2(0.33, 0.535, 0.325, 0.465),
					"art": "res://assets/art/portraits/portrait_ammo_sayed.png",
					"diagram": "",
					"badge": Loc.bi("THE HUSTLE", "السبوبة"),
					"heading": Loc.bi("Ammo Sayed's Rig", "جهاز عم سيد"),
					"body": Loc.bi("Win EGP on CRT-04! Cash out safely before you wipe or run out of time.", "اكسب جنيهات من جهاز CRT-04! اسحب فلوسك قبل ما تخسر أو الوقت يخلص."),
					"accent": Color("fb923c"),
					"voice": PortraitRig.Character.AMMO_SAYED,
					"stretch": TextureRect.STRETCH_KEEP_ASPECT_CENTERED,
				},
				{
					"rect": Rect2(0.675, 0.535, 0.325, 0.465),
					"art": "res://assets/art/portraits/portrait_farah.png",
					"diagram": "",
					"badge": Loc.bi("THE STAKES", "الخطر"),
					"heading": Loc.bi("Farah Is Calling!", "فرح بترن!"),
					"body": Loc.bi("Her reply sets your deadline clock. Be late… and her family knows you stayed gaming!", "ردّك عليها بيحدد الوقت. لو اتأخرت… أهلها هيعرفوا إنك كنت بتلعب!"),
					"accent": Color("f472b6"),
					"voice": PortraitRig.Character.FARAH,
					"stretch": TextureRect.STRETCH_KEEP_ASPECT_CENTERED,
				},
			],
		},
		{
			"id": "arcade",
			"tag": Loc.bi("SLIDE 02 // CAFÉ ARCADE", "شريحة 02 // لعبة السايبر"),
			"title": Loc.bi("PURE BRAWLHALLA FIGHTING, RISK & REWARD", "خناق برولهالا، مجازفة، وفلوس"),
			"sub": Loc.bi("Fight hordes on CRT-04, gamble your Run Pot, and conquer the endless sky.", "اضرب الوحوش في الأركيد، راهن بحصالتك، واطلع لفوق للسما."),
			"bg": Color("0a0d16"),
			"accent": Color("ff551a"),
			"accent_b": Color("34d399"),
			"tiles": [
				{
					"rect": Rect2(0.0, 0.0, 0.54, 0.54),
					"art": "res://assets/art/menu_crt_horror_flash.png",
					"diagram": "",
					"badge": Loc.bi("COMBAT", "القتال"),
					"heading": Loc.bi("No Infinite Guns — Pure Brawl!", "مفيش سلاح دائم — خناق صافي!"),
					"body": Loc.bi("Punch [J/LMB], Dash [Shift], Uppercut, Air Spike & Heavy Sig [K/RMB]. Grab glowing Weapon Pods for limited Blasters, Sky Bow & Rocket Lance — or throw them [Q]!", "اضرب [J/LMB] وداش [Shift] وتقيلة [K/RMB]. القط صناديق السلاح عشان تاخد مسدس أو قوس أو رمح لوقت محدود — أو ارميه [Q]!"),
					"accent": Color("ff551a"),
					"voice": -1,
					"stretch": TextureRect.STRETCH_KEEP_ASPECT_COVERED,
				},
				{
					"rect": Rect2(0.56, 0.0, 0.44, 0.54),
					"art": "",
					"diagram": "towers",
					"badge": Loc.bi("ORBS & TOWERS", "الكور والأبراج"),
					"heading": Loc.bi("Carry Risky Orbs → Break Towers", "شيل الكور ← كسّر الأبراج"),
					"body": Loc.bi("Defeated foes drop golden orbs into your limited slots. They stay UNSAFE until you smash a Crystal Tower to bank them into your Run Pot!", "الأعداء بيوقعوا كور دهب في جيبك. الفلوس بتفضل في خطر لحد ما تكسّر برج كريستال عشان تحولها لحصالتك!"),
					"accent": Color("fde047"),
					"voice": -1,
					"stretch": TextureRect.STRETCH_KEEP_ASPECT_CENTERED,
				},
				{
					"rect": Rect2(0.0, 0.575, 0.49, 0.425),
					"art": "",
					"diagram": "tiers",
					"badge": Loc.bi("MAP SCALING", "تدرّج الخريطة"),
					"heading": Loc.bi("Go East for Brawlers · Go High for Archers", "امشي شرق للوحوش · اطلع فوق للرماة"),
					"body": Loc.bi("Moving East spawns bigger, tougher melee packs with richer payouts. Climbing Sky Tiers brings deadly Sky Archers & huge multipliers!", "كل ما تبعد شرق الوحوش تكتر وتغلى. وكل ما تطلع لفوق للسما هتلاقي رماة السهم ومضاعفات ضخمة!"),
					"accent": Color("34d399"),
					"voice": -1,
					"stretch": TextureRect.STRETCH_KEEP_ASPECT_CENTERED,
				},
				{
					"rect": Rect2(0.51, 0.575, 0.49, 0.425),
					"art": "",
					"diagram": "cards",
					"badge": Loc.bi("UPGRADES & BOSSES", "التطويرات والبوسات"),
					"heading": Loc.bi("Exponential Power & 5 Math-Art Bosses", "قوة أسّية و5 بوسات ماث أرت"),
					"body": Loc.bi("Score triggers card drafts, Pot Stats (exponential costs, 40% Cash-Out rebate) & Blood Forge fusions. Watch 5 moving bosses telegraph attacks from the sky!", "السكور بيفتح كروت وتطويرات أسّية (استرداد 40% عند السحب) ودمج كروت. خد بالك من 5 بوسات بيتحركوا في السما!"),
					"accent": Color("22d3ee"),
					"voice": -1,
					"stretch": TextureRect.STRETCH_KEEP_ASPECT_CENTERED,
				},
			],
		},
		{
			"id": "family",
			"tag": Loc.bi("SLIDE 03 // THE FAMILY", "شريحة 03 // أهل العروسة"),
			"title": Loc.bi("DRESS RIGHT, BRING SWEETS, SURVIVE THE SALON", "البس صح، هات حلويات، واطلع سليم"),
			"sub": Loc.bi("Your outfit sets Style. Your café EGP sets Honor. Together they pick 1 of 9 verdicts.", "لبسك بيحدد الأسلوب. فلوسك بتحدد الشرف. والاتنين مع بعض يطلعوا 1 من 9 نهايات."),
			"bg": Color("1a1019"),
			"accent": Color("fbbf24"),
			"accent_b": Color("fb7185"),
			"tiles": [
				{
					"rect": Rect2(0.0, 0.0, 1.0, 0.49),
					"art": "res://assets/art/salon_backdrop.png",
					"diagram": "",
					"badge": Loc.bi("THE SALON", "الصالون"),
					"heading": Loc.bi("El-Anaqa Boutique → Farah's Living Room", "بوتيك الأناقة ← صالون فرح"),
					"body": Loc.bi("Spend your Wallet EGP on Formal (Lawful), Smart Casual (Neutral), or Wild flip-flops & jersey (Chaotic). Grab El-Abd Basbousa (60 EGP) for bonus mercy!", "اصرف فلوس المحفظة في البوتيك: بدلة فورمال، سمارت كاجوال، أو شبشب وتيشيرت جيمينج. وهات علبة حلويات العبد (60 ج) للنجدة!"),
					"accent": Color("fbbf24"),
					"voice": PortraitRig.Character.SHOPKEEPER,
					"stretch": TextureRect.STRETCH_KEEP_ASPECT_COVERED,
				},
				{
					"rect": Rect2(0.0, 0.525, 0.32, 0.475),
					"art": "res://assets/art/portraits/portrait_baba.png",
					"diagram": "",
					"badge": Loc.bi("BABA", "بابا"),
					"heading": Loc.bi("The Prosecutor", "وكيل النيابة"),
					"body": Loc.bi("Stares at your shoes, your wallet, and the wall clock. Keep him waiting and hear OBJECTION!", "بيبص على جزمتك وجيبك والساعة. لو اتأخرت هيسمعك أحلى إعتراض!"),
					"accent": Color("ef4444"),
					"voice": PortraitRig.Character.BABA,
					"stretch": TextureRect.STRETCH_KEEP_ASPECT_CENTERED,
				},
				{
					"rect": Rect2(0.34, 0.525, 0.32, 0.475),
					"art": "res://assets/art/portraits/portrait_mama.png",
					"diagram": "",
					"badge": Loc.bi("MAMA", "ماما"),
					"heading": Loc.bi("The Gatekeeper", "الحكم الحقيقي"),
					"body": Loc.bi("Quietly judges every word… unless you walk in holding a red-ribbon El-Abd sweets box!", "بتقيّم كل كلمة بهدوء… إلا لو داخل عليها بعلبة حلويات العبد!"),
					"accent": Color("c084fc"),
					"voice": PortraitRig.Character.MAMA,
					"stretch": TextureRect.STRETCH_KEEP_ASPECT_CENTERED,
				},
				{
					"rect": Rect2(0.68, 0.525, 0.32, 0.475),
					"art": "res://assets/art/portraits/portrait_baba_mama.png",
					"diagram": "",
					"badge": Loc.bi("9 VERDICTS + SECRET", "9 نهايات + سر"),
					"heading": Loc.bi("Illustrated Endings", "نهايات مصوّرة"),
					"body": Loc.bi("Unlock all 9 wild comic endings in the Album! Psst… check the purple alley behind the café too.", "افتح كل الـ9 نهايات الكوميدية في الألبوم! وبسسس… شوف الزقاق البنفسجي اللي ورا السايبر."),
					"accent": Color("4ade80"),
					"voice": -1,
					"stretch": TextureRect.STRETCH_KEEP_ASPECT_CENTERED,
				},
			],
		},
	]


func _build_ui() -> void:
	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_rect.color = Color("101726")
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_rect)
	move_child(_bg_rect, 0)

	# Full-screen click catcher behind buttons so clicking anywhere reveals the next tile!
	var click_catcher := Control.new()
	click_catcher.name = "ClickCatcher"
	click_catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
	click_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	click_catcher.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				reveal_next()
	)
	add_child(click_catcher)

	_accent_bar = ColorRect.new()
	_accent_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_accent_bar.offset_bottom = 4.0
	_accent_bar.color = Color("f59e0b")
	_accent_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_accent_bar)

	var root_margin := MarginContainer.new()
	root_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_margin.add_theme_constant_override("margin_left", 36)
	root_margin.add_theme_constant_override("margin_top", 20)
	root_margin.add_theme_constant_override("margin_right", 36)
	root_margin.add_theme_constant_override("margin_bottom", 20)
	add_child(root_margin)

	var main_vbox := VBoxContainer.new()
	main_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_vbox.add_theme_constant_override("separation", 12)
	root_margin.add_child(main_vbox)

	# --- HEADER ---
	var hdr_row := HBoxContainer.new()
	hdr_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hdr_row.add_theme_constant_override("separation", 14)
	main_vbox.add_child(hdr_row)

	var title_vbox := VBoxContainer.new()
	title_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_vbox.add_theme_constant_override("separation", 2)
	hdr_row.add_child(title_vbox)

	_slide_tag_lbl = Label.new()
	_slide_tag_lbl.add_theme_font_size_override("font_size", 11)
	var mono: Font = CyberTheme.get_mono_font()
	if mono != null:
		_slide_tag_lbl.add_theme_font_override("font", mono)
	title_vbox.add_child(_slide_tag_lbl)

	_slide_title_lbl = Label.new()
	_slide_title_lbl.add_theme_font_size_override("font_size", 26)
	_slide_title_lbl.add_theme_color_override("font_color", Color("f8fafc"))
	title_vbox.add_child(_slide_title_lbl)

	_slide_sub_lbl = Label.new()
	_slide_sub_lbl.add_theme_font_size_override("font_size", 13)
	_slide_sub_lbl.add_theme_color_override("font_color", Color("cbd5e1"))
	title_vbox.add_child(_slide_sub_lbl)

	# Right header controls: Step Dots + EN/AR + Skip
	var hdr_right := VBoxContainer.new()
	hdr_right.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr_right.add_theme_constant_override("separation", 6)
	hdr_row.add_child(hdr_right)

	var top_btns := HBoxContainer.new()
	top_btns.alignment = BoxContainer.ALIGNMENT_END
	top_btns.add_theme_constant_override("separation", 8)
	hdr_right.add_child(top_btns)

	_lang_btn = Button.new()
	_lang_btn.name = "IntroLangButton"
	_lang_btn.custom_minimum_size = Vector2(72, 30)
	_lang_btn.pressed.connect(func() -> void:
		var sm: Node = _settings()
		if sm != null and sm.has_method("set_language"):
			sm.call("set_language", "en" if Loc.is_ar() else "ar")
		else:
			Loc.toggle_lang()
		SfxSynth.play("ui_click", 1.15, -8.0)
	)
	CyberTheme.style_pill_button(_lang_btn, Color("38bdf8"), 11)
	top_btns.add_child(_lang_btn)

	_skip_btn = Button.new()
	_skip_btn.name = "SkipIntroButton"
	_skip_btn.custom_minimum_size = Vector2(138, 30)
	_skip_btn.pressed.connect(_finish_intro)
	CyberTheme.style_pill_button(_skip_btn, Color("64748b"), 11)
	top_btns.add_child(_skip_btn)

	var dots_row := HBoxContainer.new()
	dots_row.alignment = BoxContainer.ALIGNMENT_END
	dots_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dots_row.add_theme_constant_override("separation", 6)
	hdr_right.add_child(dots_row)
	_step_dots.clear()
	for i: int in range(3):
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(46, 7)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dots_row.add_child(dot)
		_step_dots.append(dot)

	# --- BENTO GRID STAGE ---
	_bento_area = Control.new()
	_bento_area.name = "BentoStage"
	_bento_area.clip_contents = true
	_bento_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bento_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bento_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bento_area.resized.connect(_layout_current_tiles)
	main_vbox.add_child(_bento_area)

	# --- FOOTER ---
	var ftr_row := HBoxContainer.new()
	ftr_row.add_theme_constant_override("separation", 12)
	main_vbox.add_child(ftr_row)

	_back_btn = Button.new()
	_back_btn.name = "BackSlideButton"
	_back_btn.custom_minimum_size = Vector2(126, 40)
	_back_btn.pressed.connect(_on_back_pressed)
	CyberTheme.style_racing_button(_back_btn, Color("64748b"), false, 13)
	ftr_row.add_child(_back_btn)

	var prog_vbox := VBoxContainer.new()
	prog_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prog_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	prog_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prog_vbox.add_theme_constant_override("separation", 4)
	ftr_row.add_child(prog_vbox)

	var meta_row := HBoxContainer.new()
	meta_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prog_vbox.add_child(meta_row)

	_hint_lbl = Label.new()
	_hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint_lbl.add_theme_font_size_override("font_size", 12)
	_hint_lbl.add_theme_color_override("font_color", Color("94a3b8"))
	meta_row.add_child(_hint_lbl)

	_counter_lbl = Label.new()
	_counter_lbl.add_theme_font_size_override("font_size", 12)
	if mono != null:
		_counter_lbl.add_theme_font_override("font", mono)
	meta_row.add_child(_counter_lbl)

	_progress_bar = ProgressBar.new()
	_progress_bar.show_percentage = false
	_progress_bar.custom_minimum_size = Vector2(0, 7)
	_progress_bar.value = 0.0
	_progress_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pbg := StyleBoxFlat.new()
	pbg.bg_color = Color("0f172a")
	pbg.set_corner_radius_all(2)
	_progress_fill = StyleBoxFlat.new()
	_progress_fill.bg_color = Color("f59e0b")
	_progress_fill.set_corner_radius_all(2)
	_progress_bar.add_theme_stylebox_override("background", pbg)
	_progress_bar.add_theme_stylebox_override("fill", _progress_fill)
	prog_vbox.add_child(_progress_bar)

	_next_btn = Button.new()
	_next_btn.name = "NextRevealButton"
	_next_btn.custom_minimum_size = Vector2(230, 42)
	_next_btn.pressed.connect(reveal_next)
	CyberTheme.style_racing_button(_next_btn, Color("f59e0b"), true, 15)
	ftr_row.add_child(_next_btn)


func _show_slide(idx: int, reset_revealed: bool) -> void:
	_slide_idx = clampi(idx, 0, _slides.size() - 1)
	if reset_revealed:
		_revealed_count = 0
	var slide: Dictionary = _slides[_slide_idx]
	var accent: Color = slide["accent"] as Color
	var bg_col: Color = slide["bg"] as Color

	if _bg_rect != null:
		var tw_bg := create_tween()
		tw_bg.tween_property(_bg_rect, "color", bg_col, 0.25)
	_accent_bar.color = accent
	_progress_fill.bg_color = accent

	var disp: Font = CyberTheme.get_display_font()
	if disp != null:
		_slide_title_lbl.add_theme_font_override("font", disp)
	_slide_tag_lbl.text = str(slide["tag"])
	_slide_tag_lbl.add_theme_color_override("font_color", accent)
	_slide_title_lbl.text = str(slide["title"])
	_slide_sub_lbl.text = str(slide["sub"])

	var rtl_dir: int = Control.TEXT_DIRECTION_RTL if Loc.is_ar() else Control.TEXT_DIRECTION_AUTO
	_slide_title_lbl.text_direction = rtl_dir
	_slide_sub_lbl.text_direction = rtl_dir

	for ch: Node in _bento_area.get_children():
		ch.queue_free()
	_tile_cards.clear()
	_tile_slot_frames.clear()

	var tiles: Array = slide["tiles"] as Array
	for ti: int in range(tiles.size()):
		var t_data: Dictionary = tiles[ti] as Dictionary
		var slot := _build_empty_slot(ti, t_data["accent"] as Color)
		_bento_area.add_child(slot)
		_tile_slot_frames.append(slot)

		var card := _build_bento_card(t_data)
		card.modulate.a = 0.0
		card.scale = Vector2(0.92, 0.92)
		card.visible = false
		_bento_area.add_child(card)
		_tile_cards.append(card)

	_layout_current_tiles()
	_refresh_chrome()
	_next_btn.grab_focus()


func _build_empty_slot(tile_num: int, accent: Color) -> Panel:
	var slot := Panel.new()
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.13, 0.58)
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.46)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	slot.add_theme_stylebox_override("panel", sb)

	var num_lbl := Label.new()
	num_lbl.text = Loc.bi("0%d · CLICK TO REVEAL" % (tile_num + 1), "0%d · اضغط للإظهار" % (tile_num + 1))
	num_lbl.set_anchors_preset(Control.PRESET_CENTER)
	num_lbl.offset_left = -120.0
	num_lbl.offset_right = 120.0
	num_lbl.offset_top = -14.0
	num_lbl.offset_bottom = 14.0
	num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	num_lbl.add_theme_color_override("font_color", Color(accent.r, accent.g, accent.b, 0.85))
	num_lbl.add_theme_font_size_override("font_size", 12)
	num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(num_lbl)
	return slot


func _build_bento_card(t_data: Dictionary) -> Panel:
	var accent: Color = t_data["accent"] as Color
	# Plain Panel (NOT PanelContainer) guarantees the card NEVER expands past its bento Rect2!
	var card := Panel.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.clip_contents = true
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.06, 0.11, 0.98)
	sb.border_color = accent
	sb.border_width_left = 4
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(4)
	card.add_theme_stylebox_override("panel", sb)

	var outer_vbox := VBoxContainer.new()
	outer_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer_vbox.offset_left = 4.0
	outer_vbox.offset_top = 2.0
	outer_vbox.offset_right = -2.0
	outer_vbox.offset_bottom = -2.0
	outer_vbox.add_theme_constant_override("separation", 0)
	card.add_child(outer_vbox)

	# Visual top area (either real PNG art or crisp vector diagram!)
	var art_path: String = str(t_data.get("art", ""))
	var diag_kind: String = str(t_data.get("diagram", ""))
	var visual_holder := Control.new()
	visual_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visual_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	visual_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	visual_holder.clip_contents = true
	outer_vbox.add_child(visual_holder)

	# Seamless dark navy backing behind square portraits so they blend cleanly with zero box seams
	var art_bg := ColorRect.new()
	art_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	art_bg.color = Color("0e1420") if not art_path.is_empty() else Color("070c17")
	art_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visual_holder.add_child(art_bg)

	if not art_path.is_empty() and ResourceLoader.exists(art_path):
		var tex_rect := TextureRect.new()
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = int(t_data.get("stretch", TextureRect.STRETCH_KEEP_ASPECT_COVERED))
		tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		tex_rect.texture = ResourceLoader.load(art_path) as Texture2D
		visual_holder.add_child(tex_rect)
	elif not diag_kind.is_empty():
		var diag := _BentoDiagram.new()
		diag.kind = diag_kind
		diag.accent = accent
		diag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		diag.set_anchors_preset(Control.PRESET_FULL_RECT)
		visual_holder.add_child(diag)

	# Corner badge overlaid cleanly onto top-left of visual area
	var badge_lbl := Label.new()
	badge_lbl.text = " %s " % str(t_data.get("badge", ""))
	badge_lbl.position = Vector2(10, 8)
	badge_lbl.add_theme_font_size_override("font_size", 10)
	badge_lbl.add_theme_color_override("font_color", Color("090d16"))
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = accent
	bsb.set_corner_radius_all(2)
	bsb.content_margin_left = 5
	bsb.content_margin_right = 5
	bsb.content_margin_top = 2
	bsb.content_margin_bottom = 2
	badge_lbl.add_theme_stylebox_override("normal", bsb)
	badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visual_holder.add_child(badge_lbl)

	# Crisp dark caption strip at bottom of bento tile
	var caption_bg := PanelContainer.new()
	caption_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.03, 0.05, 0.09, 0.98)
	csb.border_color = Color(accent.r, accent.g, accent.b, 0.35)
	csb.border_width_top = 1
	csb.content_margin_left = 12
	csb.content_margin_top = 7
	csb.content_margin_right = 12
	csb.content_margin_bottom = 8
	caption_bg.add_theme_stylebox_override("panel", csb)
	outer_vbox.add_child(caption_bg)

	var tvbox := VBoxContainer.new()
	tvbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tvbox.add_theme_constant_override("separation", 2)
	caption_bg.add_child(tvbox)

	var t_scale: float = _text_scale()
	var rtl_dir: int = Control.TEXT_DIRECTION_RTL if Loc.is_ar() else Control.TEXT_DIRECTION_AUTO
	var h_lbl := Label.new()
	h_lbl.text = str(t_data.get("heading", ""))
	h_lbl.text_direction = rtl_dir
	h_lbl.add_theme_color_override("font_color", accent)
	h_lbl.add_theme_font_size_override("font_size", int(round(14.0 * t_scale)))
	var disp: Font = CyberTheme.get_display_font()
	if disp != null:
		h_lbl.add_theme_font_override("font", disp)
	tvbox.add_child(h_lbl)

	var b_lbl := Label.new()
	b_lbl.text = str(t_data.get("body", ""))
	b_lbl.text_direction = rtl_dir
	b_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b_lbl.add_theme_color_override("font_color", Color("e2e8f0"))
	b_lbl.add_theme_font_size_override("font_size", int(round(11.5 * t_scale)))
	tvbox.add_child(b_lbl)

	return card


func _layout_current_tiles() -> void:
	if _bento_area == null or _slide_idx >= _slides.size():
		return
	var stage_sz: Vector2 = _bento_area.size
	if stage_sz.x < 10.0 or stage_sz.y < 10.0:
		stage_sz = Vector2(1208.0, 520.0)
	var tiles: Array = _slides[_slide_idx]["tiles"] as Array
	for i: int in range(mini(tiles.size(), _tile_cards.size())):
		var rel: Rect2 = (tiles[i] as Dictionary)["rect"] as Rect2
		var target_pos := Vector2(rel.position.x * stage_sz.x, rel.position.y * stage_sz.y)
		var target_sz := Vector2(rel.size.x * stage_sz.x, rel.size.y * stage_sz.y)
		if i < _tile_slot_frames.size():
			_tile_slot_frames[i].position = target_pos
			_tile_slot_frames[i].size = target_sz
		var card: Control = _tile_cards[i]
		card.position = target_pos
		card.size = target_sz
		card.pivot_offset = target_sz * 0.5


func _reveal_tile_instant(idx: int) -> void:
	if idx < 0 or idx >= _tile_cards.size():
		return
	var card: Control = _tile_cards[idx]
	card.visible = true
	card.modulate.a = 1.0
	card.scale = Vector2.ONE
	if idx < _tile_slot_frames.size():
		_tile_slot_frames[idx].visible = false


func _animate_reveal_tile(idx: int) -> void:
	if idx < 0 or idx >= _tile_cards.size():
		return
	var card: Control = _tile_cards[idx]
	card.visible = true
	card.pivot_offset = card.size * 0.5
	if idx < _tile_slot_frames.size():
		_tile_slot_frames[idx].visible = false
	var reduced: bool = _is_reduce_flashes()
	if reduced:
		card.modulate.a = 1.0
		card.scale = Vector2.ONE
	else:
		card.modulate.a = 0.0
		card.scale = Vector2(0.90, 0.90)
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(card, "modulate:a", 1.0, 0.18)
		tw.tween_property(card, "scale", Vector2.ONE, 0.24)
	var t_data: Dictionary = (_slides[_slide_idx]["tiles"] as Array)[idx] as Dictionary
	var voice_id: int = int(t_data.get("voice", -1))
	SfxSynth.play("card_pick", 0.96 + float(idx) * 0.07, -8.0)
	if voice_id >= 0:
		SfxSynth.play_npc_voice(voice_id, 1, idx * 3)


func _refresh_chrome() -> void:
	var slide: Dictionary = _slides[_slide_idx]
	var total_tiles: int = (slide["tiles"] as Array).size()
	var slide_full: bool = _revealed_count >= total_tiles
	var is_last_slide: bool = _slide_idx >= _slides.size() - 1
	var accent: Color = slide["accent"] as Color

	_lang_btn.text = Loc.bi("عربي", "EN")
	_skip_btn.text = Loc.bi("Skip Intro [Tab]", "تخطي المقدمة [Tab]")
	_back_btn.text = Loc.bi("<- Back", "رجوع ->")
	_back_btn.disabled = (_slide_idx == 0 and _revealed_count <= 1)

	for i: int in range(_step_dots.size()):
		var dsb := StyleBoxFlat.new()
		dsb.bg_color = accent if i == _slide_idx else (Color("4ade80") if i < _slide_idx else Color("334155"))
		dsb.set_corner_radius_all(2)
		_step_dots[i].add_theme_stylebox_override("panel", dsb)

	_progress_bar.value = (float(_revealed_count) / float(maxi(1, total_tiles))) * 100.0
	_counter_lbl.text = "%d / %d  ·  %02d/%02d" % [_revealed_count, total_tiles, _slide_idx + 1, _slides.size()]
	_counter_lbl.add_theme_color_override("font_color", accent)

	if not slide_full:
		_hint_lbl.text = Loc.bi("Click anywhere or press [Space / Enter] to reveal the next tile", "اضغط في أي مكان أو [Space / Enter] لكشف الجزء اللي بعده")
		_next_btn.text = Loc.bi("Reveal Next (%d/%d) >>", "اكشف التالي (%d/%d) >>") % [_revealed_count, total_tiles]
		CyberTheme.style_racing_button(_next_btn, accent, true, 15)
	elif not is_last_slide:
		_hint_lbl.text = Loc.bi("Slide full! Click to advance to the next chapter", "الشريحة اكتملت! اضغط للانتقال للفصل اللي بعده")
		_next_btn.text = Loc.bi("Next Slide >>", "الشريحة التالية >>")
		CyberTheme.style_racing_button(_next_btn, Color("4ade80"), true, 15)
	else:
		_hint_lbl.text = Loc.bi("Ready to face Farah's call and start your run!", "جاهز ترد على فرح وتبدأ الجولة!")
		_next_btn.text = Loc.bi("Answer Farah's Call >>", "رد على مكالمة فرح >>")
		CyberTheme.style_racing_button(_next_btn, Color("f472b6"), true, 15)


func _is_paused() -> bool:
	return get_tree().paused or (pause_menu != null and pause_menu.menu_root != null and pause_menu.menu_root.visible)


## Advances the bento presentation by 1 step: reveals next tile, or advances slide when full.
func reveal_next() -> void:
	if _transitioning or _is_paused():
		return
	var tiles: Array = _slides[_slide_idx]["tiles"] as Array
	if _revealed_count < tiles.size():
		_animate_reveal_tile(_revealed_count)
		_revealed_count += 1
		_refresh_chrome()
		return
	if _slide_idx < _slides.size() - 1:
		SfxSynth.play("ui_confirm", 1.08, -7.0)
		_show_slide(_slide_idx + 1, true)
		# Auto-pop first tile of the new slide for crisp flow!
		_animate_reveal_tile(0)
		_revealed_count = 1
		_refresh_chrome()
	else:
		_finish_intro()


func _on_back_pressed() -> void:
	if _transitioning or _is_paused():
		return
	if _slide_idx > 0:
		SfxSynth.play("ui_click", 0.92, -8.0)
		_show_slide(_slide_idx - 1, false)
		var prev_tiles: int = (_slides[_slide_idx]["tiles"] as Array).size()
		for i: int in range(prev_tiles):
			_reveal_tile_instant(i)
		_revealed_count = prev_tiles
		_refresh_chrome()
	elif _revealed_count > 1:
		_revealed_count -= 1
		var c: Control = _tile_cards[_revealed_count]
		c.visible = false
		if _revealed_count < _tile_slot_frames.size():
			_tile_slot_frames[_revealed_count].visible = true
		_refresh_chrome()


func _finish_intro() -> void:
	if _transitioning:
		return
	_transitioning = true
	SfxSynth.play("ui_confirm", 1.15, -6.0)
	intro_finished.emit()
	SceneRouter.go_to("phone_call")


func _unhandled_input(event: InputEvent) -> void:
	if _transitioning or _is_paused():
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_TAB:
				get_viewport().set_input_as_handled()
				_finish_intro()
			elif ke.keycode == KEY_SPACE or ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER or ke.keycode == KEY_RIGHT:
				get_viewport().set_input_as_handled()
				reveal_next()
			elif ke.keycode == KEY_LEFT or ke.keycode == KEY_BACKSPACE:
				get_viewport().set_input_as_handled()
				_on_back_pressed()


func _settings() -> Node:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		return (ml as SceneTree).root.get_node_or_null("SettingsManager")
	return null


func _is_reduce_flashes() -> bool:
	var sm: Node = _settings()
	return bool(sm.get("reduce_flashes")) if sm != null else false


func _text_scale() -> float:
	var sm: Node = _settings()
	if sm != null and sm.has_method("get_ui_text_scale"):
		return float(sm.call("get_ui_text_scale"))
	return 1.0


class _BentoDiagram extends Control:
	var kind: String = "towers"
	var accent: Color = Color("fde047")

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		draw_rect(Rect2(0, 0, w, h), Color("070c17"))
		# Subtle technical grid
		var gx: float = 0.0
		while gx < w:
			draw_line(Vector2(gx, 0), Vector2(gx, h), Color(0.18, 0.25, 0.36, 0.22), 1.0)
			gx += 28.0
		var gy: float = 0.0
		while gy < h:
			draw_line(Vector2(0, gy), Vector2(w, gy), Color(0.18, 0.25, 0.36, 0.22), 1.0)
			gy += 28.0

		var cx: float = w * 0.5
		var cy: float = h * 0.54
		match kind:
			"towers":
				# Floating golden orbs -> arrow -> Crystal Tower -> EGP Coin Vault
				var orbs_p: Array[Vector2] = [Vector2(cx - 120, cy + 16), Vector2(cx - 94, cy - 12), Vector2(cx - 72, cy + 18)]
				for op: Vector2 in orbs_p:
					draw_circle(op, 10.0, Color("fde047"))
					draw_circle(op - Vector2(3, 3), 3.0, Color("ffffff"))
				draw_line(Vector2(cx - 48, cy + 4), Vector2(cx - 12, cy + 4), Color("fde047"), 3.5)
				draw_colored_polygon(PackedVector2Array([Vector2(cx - 12, cy - 5), Vector2(cx + 2, cy + 4), Vector2(cx - 12, cy + 13)]), Color("fde047"))
				# Crystal Tower silhouette
				var tw_pts := PackedVector2Array([Vector2(cx + 38, cy - 48), Vector2(cx + 62, cy - 18), Vector2(cx + 56, cy + 42), Vector2(cx + 20, cy + 42), Vector2(cx + 14, cy - 18)])
				draw_colored_polygon(tw_pts, Color("0284c7"))
				draw_polyline(tw_pts, Color("a5f3fc"), 2.5, true)
				draw_line(Vector2(cx + 38, cy - 40), Vector2(cx + 38, cy + 32), Color("ffffff"), 2.0)
				# Coin bank burst
				draw_circle(Vector2(cx + 114, cy + 4), 22.0, Color("f59e0b"))
				draw_circle(Vector2(cx + 114, cy + 4), 17.0, Color("fde047"))
				var fnt: Font = ThemeDB.fallback_font
				draw_string(fnt, Vector2(cx + 96, cy + 10), "EGP", HORIZONTAL_ALIGNMENT_CENTER, 36, 13, Color("78350f"))
			"tiers":
				# L-shaped axes showing Eastward Melee Hordes vs Vertical Sky Archers
				var ox: float = 34.0
				var oy: float = h - 22.0
				var top_y: float = 34.0
				draw_line(Vector2(ox, oy), Vector2(w - 28.0, oy), Color("fb923c"), 3.0)
				draw_line(Vector2(ox, oy), Vector2(ox, top_y), Color("34d399"), 3.0)
				# Arrowheads
				draw_colored_polygon(PackedVector2Array([Vector2(ox - 5.0, top_y + 6.0), Vector2(ox, top_y - 4.0), Vector2(ox + 5.0, top_y + 6.0)]), Color("34d399"))
				draw_colored_polygon(PackedVector2Array([Vector2(w - 30.0, oy - 5.0), Vector2(w - 20.0, oy), Vector2(w - 30.0, oy + 5.0)]), Color("fb923c"))
				# Sky Archers platforms climbing UP (cleanly framed below badge & label)
				for i: int in range(3):
					var px: float = ox + 28.0 + float(i) * 44.0
					var py: float = oy - 18.0 - float(i) * 18.0
					draw_rect(Rect2(px, py, 56.0, 4.5), Color("6ee7b7"))
					draw_arc(Vector2(px + 28.0, py - 8.0), 5.5, -1.1, 1.1, 8, Color("34d399"), 2.0)
				# Eastward wave bars growing taller (above axis baseline)
				for j: int in range(4):
					var bx: float = cx + 22.0 + float(j) * 46.0
					var bh: float = 16.0 + float(j) * 16.0
					draw_rect(Rect2(bx, oy - bh - 16.0, 26.0, bh), Color("ff551a" if j >= 2 else "f59e0b"))
				var fnt2: Font = ThemeDB.fallback_font
				draw_string(fnt2, Vector2(ox + 84.0, 22.0), "SKY ARCHERS (UP)", HORIZONTAL_ALIGNMENT_LEFT, 180, 11, Color("6ee7b7"))
				draw_string(fnt2, Vector2(cx + 22.0, oy - 4.0), "EAST +LOOT ->", HORIZONTAL_ALIGNMENT_LEFT, 180, 11, Color("fde047"))
			_:
				# Exponential curve + 3 mini upgrade cards + Boss halo icon
				var base_y: float = h - 22.0
				var pts := PackedVector2Array()
				for k: int in range(12):
					var t: float = float(k) / 11.0
					pts.append(Vector2(36.0 + t * (w * 0.42), base_y - pow(t, 2.2) * (h - 54.0)))
				draw_polyline(pts, Color("22d3ee"), 3.2)
				for c_i: int in range(3):
					var rx: float = cx + 18.0 + float(c_i) * 58.0
					var col_c: Color = Color("f59e0b") if c_i == 0 else (Color("22d3ee") if c_i == 1 else Color("f43f5e"))
					draw_rect(Rect2(rx, cy - 30.0 + float(c_i % 2) * 8.0, 46.0, 62.0), Color("0f172a"))
					draw_rect(Rect2(rx, cy - 30.0 + float(c_i % 2) * 8.0, 46.0, 62.0), col_c, false, 2.2)
					draw_circle(Vector2(rx + 23.0, cy - 8.0 + float(c_i % 2) * 8.0), 8.0, col_c)
