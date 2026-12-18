class_name HowToPlayMenu
extends CanvasLayer
## Interactive 4-tab Field Manual & Controls Guide with live keycap badges synced to SettingsManager.

signal closed

@onready var menu_root: Control = %MenuRoot
@onready var main_panel: PanelContainer = %MainPanel
@onready var title_label: Label = %TitleLabel
@onready var version_label: Label = %VersionLabel
@onready var tabs: TabContainer = %Tabs
@onready var loop_vbox: VBoxContainer = %LoopVBox
@onready var overworld_vbox: VBoxContainer = %OverworldVBox
@onready var arcade_vbox: VBoxContainer = %ArcadeVBox
@onready var shop_vbox: VBoxContainer = %ShopVBox
@onready var close_button: Button = %CloseButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	menu_root.theme = CyberTheme.get_theme()
	menu_root.visible = false
	main_panel.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("f59e0b"), 0.96, 0.0))

	var display_font: Font = CyberTheme.get_display_font()
	var mono_font: Font = CyberTheme.get_mono_font()
	if display_font != null:
		title_label.add_theme_font_override("font", display_font)
	if mono_font != null:
		version_label.add_theme_font_override("font", mono_font)
	version_label.text = "v%s" % GameState.APP_VERSION

	CyberTheme.style_racing_button(close_button, Color("f59e0b"), true, 15)
	close_button.pressed.connect(close)
	_rebuild_contents()


func _input(event: InputEvent) -> void:
	if not menu_root.visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func open(initial_tab: int = 0) -> void:
	_rebuild_contents()
	tabs.current_tab = clampi(initial_tab, 0, tabs.get_tab_count() - 1)
	menu_root.visible = true
	_play_sfx("ui_click", 1.05, -8.0)
	close_button.grab_focus()


func close() -> void:
	menu_root.visible = false
	_play_sfx("ui_click", 0.9, -8.0)
	closed.emit()


func is_open() -> bool:
	return menu_root.visible


func apply_theme_override(custom_theme: Theme) -> void:
	if custom_theme != null and menu_root != null:
		menu_root.theme = custom_theme


func _rebuild_contents() -> void:
	for box: VBoxContainer in [loop_vbox, overworld_vbox, arcade_vbox, shop_vbox]:
		for ch: Node in box.get_children():
			ch.queue_free()

	var k_up: String = _key("move_up", "W")
	var k_dn: String = _key("move_down", "S")
	var k_lt: String = _key("move_left", "A")
	var k_rt: String = _key("move_right", "D")
	var k_jmp: String = _key("jump", "Space")
	var k_dsh: String = _key("dash", "Shift")
	var k_int: String = _key("interact", "E")
	var k_mel: String = _key("melee", "J")
	var k_sht: String = _key("shoot", "K")
	var k_bmb: String = _key("throwable", "Q")
	var k_csh: String = _key("cash_out", "C")
	var k_pse: String = _key("pause", "Esc")
	var move_keys: String = "%s/%s/%s/%s" % [k_up, k_lt, k_dn, k_rt]

	# TAB 0: GAME LOOP
	loop_vbox.add_child(_make_info_card(
		"01 // THE PROPOSAL RUN (3 STAGES)",
		"1. PHONE CALL: Answer Farah and pick your arrival pace.\n"
		+ "2. CYBER EL-SA3ADA ARCADE: Jack into the CRT cabinet, survive streaming waves, shatter Crystal Towers to bank EGP, and Cash Out safely.\n"
		+ "3. EL-ANAQA BOUTIQUE & SALON: Buy your outfit + optional El-Abd Sweets Box, then face Baba, Mama, and Farah for 1 of 9 verdicts!",
		Color("f59e0b")
	))
	loop_vbox.add_child(_make_info_card(
		"02 // 4 DIFFICULTY MODES",
		"• EASY (7:00 Clock · x1.0 EGP): Relaxed bank targets, forgiving enemy aggro.\n"
		+ "• MEDIUM (4:30 Clock · x1.5 EGP): Standard Cairo rush.\n"
		+ "• HARD (2:45 Clock · x2.2 EGP): Turbo sprint for max payouts.\n"
		+ "• COZY (Endless · No Clock): Raincheck mode — endless waves, zero overtime or salon pressure.",
		Color("22d3ee")
	))
	loop_vbox.add_child(_make_info_card(
		"03 // VOLUNTARY OVERTIME WARNING",
		"When the Proposal Clock hits 00:00 in timed modes, the game DOES NOT end — you keep playing in crimson +LATE Overtime! "
		+ "Farah's SMS alerts escalate across FASHIONABLY LATE -> BABA IS FUMING (+35s) -> STOOD THEM UP (+75s), changing salon dialogue.",
		Color("fb7185")
	))
	loop_vbox.add_child(_make_info_card(
		"CREDITS & ASSETS",
		"Cyber Proposal v%s · Built in Godot 4.7.2 for CS310 HCI.\n" % GameState.APP_VERSION
		+ "3D Models, 1-Bit Sprites & OGG SFX: Kenney.nl (CC0 Public Domain). Custom gouache, CRT shaders & 9 Ending CGs.",
		Color("64748b")
	))

	# TAB 1: 3D OVERWORLD
	overworld_vbox.add_child(_make_controls_grid([
		{"keys": move_keys, "desc": "Walk along Cairo Dusk Street & inside Café"},
		{"keys": k_jmp, "desc": "Jump (coyote-time assisted)"},
		{"keys": k_dsh, "desc": "Sprint Dash with FOV burst"},
		{"keys": "RMB Drag / Arrow Keys", "desc": "Orbit third-person 3D camera"},
		{"keys": k_int, "desc": "Enter Café / Boutique / Salon or talk to NPCs"},
		{"keys": k_pse, "desc": "Open Pause Menu"},
	], Color("22d3ee")))
	overworld_vbox.add_child(_make_info_card(
		"OVERWORLD LANDMARKS",
		"• CYBER EL-SA3ADA CAFÉ (West / Left Door): Enter and walk to the glowing orange CRT Arcade Rig.\n"
		+ "• AMMO SAYED (Inside Café Counter): Chat for live status tips based on your clock and wallet.\n"
		+ "• EL-ANAQA BOUTIQUE (East / Right Door): Browse outfits (Wild 90 / Casual 250 / Formal 440) + El-Abd Sweets (60 EGP).\n"
		+ "• FARAH'S FAMILY BUILDING (North End): Arrive here once your outfit is ready (disabled in Cozy Endless).",
		Color("f59e0b")
	))

	# TAB 2: CAFÉ ARCADE
	arcade_vbox.add_child(_make_controls_grid([
		{"keys": "%s / %s" % [k_lt, k_rt], "desc": "Run & steer mid-air (wall-slide on island edges)"},
		{"keys": k_dn, "desc": "Drop through teal one-way platforms"},
		{"keys": k_jmp, "desc": "Jump & Wall-Jump (hold for full arc)"},
		{"keys": k_dsh, "desc": "Invulnerable Dash through hazards"},
		{"keys": "%s / LMB" % k_mel, "desc": "Brawlhalla Combos (2x Tower DMG, Guard-Break & Domino Bowling)"},
		{"keys": "%s / RMB" % k_sht, "desc": "Heavy Signature Blow (or fires limited Weapon Drop when equipped!)"},
		{"keys": "%s / L" % k_bmb, "desc": "Throw Held Weapon (high stun) or arcing Void Bomb"},
		{"keys": "T", "desc": "Toggle 3D Overworld Task List"},
		{"keys": "F11 / Alt+Enter", "desc": "Toggle Borderless Fullscreen"},
		{"keys": k_csh, "desc": "Cash Out Run Pot safely back inside Cyber El-Sa3ada Café"},
		{"keys": "1..5 / Z X V B / F", "desc": "Pick Card / Pot Stats (40% Rebate) / Blood Forge (between waves)"},
		{"keys": k_pse, "desc": "Pause Arcade & Clock"},
	], Color("ff551a")))
	arcade_vbox.add_child(_make_info_card(
		"CONTINUOUS HORDE, SCORE WAVES & BLOOD FORGE",
		"• BRAWLHALLA COMBOS: Melee [J/LMB] deals 2x Crystal Tower damage, GUARD-BREAKS Shield Wardens, triggers WALL-SPLATS + DOMINO STRIKES, and scores 1.45x RING-OUT orbs!\n"
		+ "• CONTINUOUS SCORE WAVES: Enemies spawn non-stop across the spacious archipelago — every KO, Strike, Orb & Shatter builds SCORE to trigger the next Draft Wave!\n"
		+ "• CARRYING ORBS & [Z/X/V/B] POT STATS: Shatter a Crystal Tower to bank staged orbs + blast Bosses for 30% max HP. Pot Stats give a 40% Cash Out rebate; Blood Forge [F] fuses 2 cards with Wallet EGP.",
		Color("fde047")
	))

	# TAB 3: SHOP & ENDINGS
	shop_vbox.add_child(_make_info_card(
		"EL-ANAQA BOUTIQUE // OUTFIT HUNT",
		"• SILHOUETTE MATCHING: Scan the masked silhouettes on the right checklist and click matching items hidden across Ammo Adel's racks, mannequin, and counter.\n"
		+ "• EQUIP & REFUND: Click any owned item on the right list to wear/unwear it, or click [↩] to refund an accidental purchase.\n"
		+ "• EL-ABD SWEETS BOX (60 EGP): Optional gift on the counter — Mama adds huge bonus points!\n"
		+ "• SHERLOCK HINT: Highlights one affordable unfound item with a glowing pulse ring.",
		Color("34d399")
	))
	shop_vbox.add_child(_make_info_card(
		"3x3 FAMILY SALON ALIGNMENT MATRIX",
		"• ORDER AXIS (Worn Outfit): FORMAL (Suit/Tie/Oxfords) = Lawful  |  SMART CASUAL (Blazer/Jeans/Sneakers) = Neutral  |  WILD (Jersey/Shorts/Shibshib or Broke) = Chaotic.\n"
		+ "• MORAL AXIS (Total EGP Earned): GOOD (>=70% EGP & Wave 2+)  |  NEUTRAL (35%-69% EGP)  |  EVIL (<35% EGP).\n"
		+ "• UNLOCK ALL 9: View unlocked verdicts and hints anytime from the Salon Verdicts Gallery!",
		Color("f59e0b")
	))


func _make_info_card(header: String, body: String, accent: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	var sb := CyberTheme.create_racing_panel_style(accent, 0.80, 0.0)
	sb.border_width_left = 4
	sb.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", sb)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	var hdr := Label.new()
	hdr.text = header
	hdr.add_theme_color_override("font_color", accent.lightened(0.25))
	hdr.add_theme_font_size_override("font_size", 14)
	vbox.add_child(hdr)

	var lbl := Label.new()
	lbl.text = body
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_color_override("font_color", Color("e2e8f0"))
	lbl.add_theme_font_size_override("font_size", int(round(13.0 * _text_scale())))
	vbox.add_child(lbl)
	return panel


func _make_controls_grid(entries: Array[Dictionary], accent: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	var sb := CyberTheme.create_racing_panel_style(accent, 0.80, 0.0)
	sb.border_width_left = 4
	sb.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", sb)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	var hdr := Label.new()
	hdr.text = "ACTIVE CONTROLS"
	hdr.add_theme_color_override("font_color", accent.lightened(0.25))
	hdr.add_theme_font_size_override("font_size", 14)
	vbox.add_child(hdr)

	var mono: Font = CyberTheme.get_mono_font()
	var scale_f: float = _text_scale()
	for entry: Dictionary in entries:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		vbox.add_child(row)

		var key_panel := PanelContainer.new()
		var ksb := StyleBoxFlat.new()
		ksb.bg_color = Color("0f172a")
		ksb.border_color = accent
		ksb.set_border_width_all(1)
		ksb.content_margin_left = 8
		ksb.content_margin_right = 8
		ksb.content_margin_top = 3
		ksb.content_margin_bottom = 3
		key_panel.add_theme_stylebox_override("panel", ksb)
		key_panel.custom_minimum_size = Vector2(150, 0)
		row.add_child(key_panel)

		var k_lbl := Label.new()
		k_lbl.text = str(entry["keys"]).to_upper()
		k_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		k_lbl.add_theme_color_override("font_color", Color("fef08a"))
		k_lbl.add_theme_font_size_override("font_size", 12)
		if mono != null:
			k_lbl.add_theme_font_override("font", mono)
		key_panel.add_child(k_lbl)

		var d_lbl := Label.new()
		d_lbl.text = str(entry["desc"])
		d_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_lbl.add_theme_color_override("font_color", Color("f1f5f9"))
		d_lbl.add_theme_font_size_override("font_size", int(round(13.0 * scale_f)))
		row.add_child(d_lbl)

	return panel


func _key(action_name: String, fallback: String) -> String:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var sm: Node = (ml as SceneTree).root.get_node_or_null("SettingsManager")
		if sm != null and sm.has_method("get_action_key_label"):
			return str(sm.get_action_key_label(action_name))
	return fallback


func _text_scale() -> float:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var sm: Node = (ml as SceneTree).root.get_node_or_null("SettingsManager")
		if sm != null and sm.has_method("get_ui_text_scale"):
			return float(sm.get_ui_text_scale())
	return 1.0


func _play_sfx(cue: String, pitch: float = 1.0, db: float = -8.0) -> void:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var sfx: Node = (ml as SceneTree).root.get_node_or_null("SfxSynth")
		if sfx != null:
			sfx.play(cue, pitch, db)
