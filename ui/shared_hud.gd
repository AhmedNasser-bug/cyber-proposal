class_name SharedHUD
extends CanvasLayer
## Persistent status HUD shared across 3D Overworld and Outfit Shop:
## Proposal Clock / Overtime +LATE, Lifetime Score, Clothes Wallet EGP, Farah SMS,
## and clickable Help / Pause buttons.

var _pending_gig_egp: int = 0
var _score_syncing: bool = false
var _chat_panel: PanelContainer = null
var _chat_badge: Label = null
var _chat_label: Label = null
var _chat_timer: float = 0.0
var _task_panel: PanelContainer = null
var _task_toggle_btn: Button = null
var _task_title: Label = null
var _task_next_lbl: Label = null
var _task_body: Label = null
var _task_steps_box: VBoxContainer = null
var _task_segs: Array[ColorRect] = []
var _drug_badge_panel: PanelContainer = null
var _drug_badge_lbl: Label = null
var _task_list_enabled: bool = false
var _task_collapsed: bool = true
var _task_refresh_accum: float = 0.0

@onready var bar_panel: PanelContainer = %BarPanel
@onready var global_clock_label: Label = %GlobalClockLabel
@onready var minigame_timer_label: Label = %MinigameTimerLabel
@onready var earned_label: Label = %EarnedLabel
@onready var wallet_pill: PanelContainer = %WalletPill
@onready var wallet_label: Label = %WalletLabel
@onready var zone_label: Label = %ZoneLabel
@onready var help_button: Button = %HelpButton
@onready var pause_button: Button = %PauseButton


func _ready() -> void:
	bar_panel.theme = CyberTheme.get_theme()
	bar_panel.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("f59e0b"), 0.92, 0.0))
	var mono: Font = CyberTheme.get_mono_font()
	var disp: Font = CyberTheme.get_display_font()
	if mono != null:
		for lbl: Label in [global_clock_label, minigame_timer_label]:
			lbl.add_theme_font_override("font", mono)
	if disp != null:
		earned_label.add_theme_font_override("font", disp)
		wallet_label.add_theme_font_override("font", disp)
	global_clock_label.add_theme_color_override("font_color", Color("f1f5f9"))
	zone_label.add_theme_color_override("font_color", Color("94a3b8"))

	if wallet_pill != null:
		var wp_sb := StyleBoxFlat.new()
		wp_sb.bg_color = Color(0.04, 0.14, 0.09, 0.94)
		wp_sb.border_color = Color("facc15")
		wp_sb.border_width_left = 3
		wp_sb.border_width_top = 1
		wp_sb.border_width_right = 1
		wp_sb.border_width_bottom = 1
		wp_sb.set_corner_radius_all(3)
		wp_sb.content_margin_left = 8
		wp_sb.content_margin_right = 9
		wp_sb.content_margin_top = 2
		wp_sb.content_margin_bottom = 2
		wallet_pill.add_theme_stylebox_override("panel", wp_sb)
		var wrow: HBoxContainer = wallet_pill.get_node_or_null("WalletRow") as HBoxContainer
		if wrow != null:
			var coin := _EgpCoinBadge.new()
			coin.custom_minimum_size = Vector2(18, 18)
			coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
			wrow.add_child(coin)
			wrow.move_child(coin, 0)

	CyberTheme.style_pill_button(help_button, Color("f59e0b"), 12)
	CyberTheme.style_pill_button(pause_button, Color("22d3ee"), 12)
	help_button.pressed.connect(_on_help_pressed)
	pause_button.pressed.connect(_on_pause_pressed)

	GameState.egp_earned_changed.connect(_on_egp_earned_changed)
	GameState.egp_changed.connect(_on_wallet_changed)
	GameState.clock_updated.connect(_on_clock_updated)
	GameState.global_deadline_reached.connect(_on_global_deadline_reached)
	GameState.overtime_tier_changed.connect(_on_overtime_tier_changed)

	var sm: Node = _settings()
	if sm != null:
		if sm.has_signal("controls_changed"):
			sm.controls_changed.connect(_sync_settings_labels)
		if sm.has_signal("accessibility_changed"):
			sm.accessibility_changed.connect(_sync_settings_labels)

	_build_farah_chat_pill()
	_build_task_list_card()
	if Loc != null:
		Loc.language_changed.connect(_on_lang_changed)
	_sync_settings_labels()
	refresh_all()


func _exit_tree() -> void:
	if Loc != null and Loc.language_changed.is_connected(_on_lang_changed):
		Loc.language_changed.disconnect(_on_lang_changed)
	var sm: Node = _settings()
	if sm != null:
		if sm.has_signal("controls_changed") and sm.controls_changed.is_connected(_sync_settings_labels):
			sm.controls_changed.disconnect(_sync_settings_labels)
		if sm.has_signal("accessibility_changed") and sm.accessibility_changed.is_connected(_sync_settings_labels):
			sm.accessibility_changed.disconnect(_sync_settings_labels)


func _sync_settings_labels() -> void:
	var sm: Node = _settings()
	var pause_key: String = "Esc"
	var text_scale: float = 1.0
	if sm != null:
		if sm.has_method("get_action_key_label"):
			pause_key = str(sm.get_action_key_label("pause"))
		if sm.has_method("get_ui_text_scale"):
			text_scale = float(sm.get_ui_text_scale())

	pause_button.text = "[%s] PAUSE" % pause_key
	var scaled_px: int = int(round(14.0 * text_scale))
	for lbl: Label in [global_clock_label, minigame_timer_label, earned_label, zone_label]:
		lbl.add_theme_font_size_override("font_size", scaled_px)
	wallet_label.add_theme_font_size_override("font_size", int(round(16.0 * text_scale)))
	if _chat_label != null:
		_chat_label.add_theme_font_size_override("font_size", int(round(12.0 * text_scale)))


func _process(delta: float) -> void:
	if _chat_timer > 0.0:
		_chat_timer -= delta
		if _chat_panel != null:
			_chat_panel.modulate.a = clampf(_chat_timer / 0.5, 0.0, 1.0) if _chat_timer < 0.5 else 1.0
			if _chat_timer <= 0.0:
				_chat_panel.visible = false
	if _task_list_enabled and _task_panel != null and _task_panel.visible:
		var chat_vis: bool = _chat_panel != null and _chat_panel.visible
		var target_top: float = (_chat_panel.offset_top + maxf(_chat_panel.size.y, 48.0) + 10.0) if chat_vis else 66.0
		_task_panel.offset_top = lerpf(_task_panel.offset_top, target_top, minf(1.0, delta * 12.0))
		_task_refresh_accum += delta
		if _task_refresh_accum >= 0.4:
			_task_refresh_accum = 0.0
			_refresh_task_list()


func _unhandled_input(event: InputEvent) -> void:
	if _task_list_enabled and event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo and ke.keycode == KEY_T:
			_toggle_task_list()


func _toggle_task_list() -> void:
	_task_collapsed = not _task_collapsed
	_refresh_task_list()
	SfxSynth.play("ui_click", 1.1, -10.0)


func set_task_list_visible(is_vis: bool) -> void:
	_task_list_enabled = is_vis
	if _task_panel != null:
		_task_panel.visible = is_vis
		if is_vis:
			var chat_vis: bool = _chat_panel != null and _chat_panel.visible
			_task_panel.offset_top = (_chat_panel.offset_top + maxf(_chat_panel.size.y, 48.0) + 10.0) if chat_vis else 66.0
			_refresh_task_list()


func _on_lang_changed(_code: String) -> void:
	_sync_settings_labels()
	refresh_all()
	if _task_list_enabled:
		_refresh_task_list()


func _build_task_list_card() -> void:
	_task_panel = PanelContainer.new()
	_task_panel.name = "OverworldTaskList"
	_task_panel.visible = false
	_task_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	# Anchor TOP-RIGHT (zero overlap with left ControlsHint & WayfinderBanner!)
	_task_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_task_panel.offset_right = -18.0
	_task_panel.offset_left = -316.0
	_task_panel.offset_top = 66.0
	_task_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.035, 0.055, 0.095, 0.95)
	sb.border_color = Color("22d3ee")
	sb.border_width_left = 4
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 9
	_task_panel.add_theme_stylebox_override("panel", sb)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	_task_panel.add_child(vbox)

	# Clickable header row (mouse-accessible + [T] key shortcut!)
	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 8)
	vbox.add_child(hdr_row)

	_task_title = Label.new()
	_task_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_task_title.add_theme_color_override("font_color", Color("38bdf8"))
	_task_title.add_theme_font_size_override("font_size", 11)
	hdr_row.add_child(_task_title)

	_task_toggle_btn = Button.new()
	_task_toggle_btn.flat = true
	_task_toggle_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_task_toggle_btn.focus_mode = Control.FOCUS_NONE
	_task_toggle_btn.add_theme_font_size_override("font_size", 11)
	_task_toggle_btn.add_theme_color_override("font_color", Color("94a3b8"))
	_task_toggle_btn.add_theme_color_override("font_hover_color", Color("f8fafc"))
	_task_toggle_btn.pressed.connect(_toggle_task_list)
	hdr_row.add_child(_task_toggle_btn)

	# Simple 4-segment visual progress bar
	var seg_row := HBoxContainer.new()
	seg_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seg_row.add_theme_constant_override("separation", 4)
	vbox.add_child(seg_row)
	_task_segs.clear()
	for _i: int in range(4):
		var seg := ColorRect.new()
		seg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		seg.custom_minimum_size = Vector2(0, 4)
		seg.color = Color("1e293b")
		seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		seg_row.add_child(seg)
		_task_segs.append(seg)

	# Primary readable single active objective (always visible!)
	_task_next_lbl = Label.new()
	_task_next_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_task_next_lbl.add_theme_color_override("font_color", Color("f8fafc"))
	_task_next_lbl.add_theme_font_size_override("font_size", 13)
	_task_next_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_task_next_lbl)

	# Expandable clean step list (shown when toggled open via click or [T])
	_task_steps_box = VBoxContainer.new()
	_task_steps_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_task_steps_box.add_theme_constant_override("separation", 4)
	vbox.add_child(_task_steps_box)

	# Live neon cooldown pill right inside the Task Card whenever Back-Alley effects are still ticking!
	_drug_badge_panel = PanelContainer.new()
	_drug_badge_panel.name = "DrugCooldownBadge"
	_drug_badge_panel.visible = false
	_drug_badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dsb := StyleBoxFlat.new()
	dsb.bg_color = Color(0.18, 0.04, 0.24, 0.94)
	dsb.border_color = Color("d946ef")
	dsb.set_border_width_all(1)
	dsb.set_corner_radius_all(3)
	dsb.content_margin_left = 7
	dsb.content_margin_right = 7
	dsb.content_margin_top = 3
	dsb.content_margin_bottom = 3
	_drug_badge_panel.add_theme_stylebox_override("panel", dsb)
	_drug_badge_lbl = Label.new()
	_drug_badge_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_drug_badge_lbl.add_theme_font_size_override("font_size", 11)
	_drug_badge_lbl.add_theme_color_override("font_color", Color("f0abfc"))
	_drug_badge_panel.add_child(_drug_badge_lbl)
	vbox.add_child(_drug_badge_panel)

	# Legacy hidden text ref kept empty for compatibility
	_task_body = Label.new()
	_task_body.visible = false
	vbox.add_child(_task_body)

	add_child(_task_panel)


func _refresh_task_list() -> void:
	if _task_title == null or _task_next_lbl == null or _task_steps_box == null:
		return
	var text_scale: float = 1.0
	var sm: Node = _settings()
	if sm != null and sm.has_method("get_ui_text_scale"):
		text_scale = float(sm.call("get_ui_text_scale"))
	var rtl_dir: int = Control.TEXT_DIRECTION_RTL if Loc.is_ar() else Control.TEXT_DIRECTION_AUTO

	var done_cafe: bool = GameState.arcade_runs_played > 0 or GameState.net_cafe_visited
	var has_cash: bool = GameState.egp_balance >= 90 or not GameState.owned_outfit_pieces.is_empty()
	var has_outfit: bool = not GameState.owned_outfit_pieces.is_empty()
	var steps: Array[Dictionary] = [
		{"done": done_cafe, "text": Loc.t("task_cafe")},
		{"done": has_cash, "text": Loc.t("task_earn", [GameState.egp_balance, 190])},
		{"done": has_outfit, "text": Loc.t("task_boutique")},
		{"done": false, "text": Loc.t("task_propose")},
	]

	var done_count: int = 0
	var active_idx: int = -1
	for i: int in range(steps.size()):
		if bool(steps[i]["done"]):
			done_count += 1
		elif active_idx == -1:
			active_idx = i
	if active_idx == -1:
		active_idx = 3

	for s_i: int in range(mini(steps.size(), _task_segs.size())):
		if bool(steps[s_i]["done"]):
			_task_segs[s_i].color = Color("34d399")
		elif s_i == active_idx:
			_task_segs[s_i].color = Color("22d3ee")
		else:
			_task_segs[s_i].color = Color("1e293b")

	_task_title.text = Loc.bi("NEXT  ·  %d/%d" % [mini(done_count + 1, 4), 4], "التالي  ·  %d/%d" % [mini(done_count + 1, 4), 4])
	_task_title.text_direction = rtl_dir
	_task_title.add_theme_font_size_override("font_size", int(round(11.0 * text_scale)))
	if _task_toggle_btn != null:
		_task_toggle_btn.text = ("[T] " + (Loc.bi("List", "القائمة") if _task_collapsed else Loc.bi("Hide", "إخفاء")))

	_task_next_lbl.visible = _task_collapsed
	_task_next_lbl.text = str(steps[active_idx]["text"])
	_task_next_lbl.text_direction = rtl_dir
	_task_next_lbl.add_theme_font_size_override("font_size", int(round(13.0 * text_scale)))

	_task_steps_box.visible = not _task_collapsed
	if not _task_collapsed:
		for ch: Node in _task_steps_box.get_children():
			ch.queue_free()
		for i: int in range(steps.size()):
			var is_done: bool = bool(steps[i]["done"])
			var is_cur: bool = (i == active_idx) and not is_done
			var row_l := Label.new()
			row_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			row_l.text_direction = rtl_dir
			var glyph: String = "✓ " if is_done else ("● " if is_cur else "○ ")
			row_l.text = glyph + str(steps[i]["text"])
			row_l.add_theme_font_size_override("font_size", int(round(12.5 * text_scale)))
			row_l.add_theme_color_override("font_color", Color("34d399") if is_done else (Color("f8fafc") if is_cur else Color("64748b")))
			_task_steps_box.add_child(row_l)
		var sep := ColorRect.new()
		sep.custom_minimum_size = Vector2(0, 1)
		sep.color = Color(0.20, 0.28, 0.40, 0.65)
		_task_steps_box.add_child(sep)
		var sec_l := Label.new()
		sec_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sec_l.text_direction = rtl_dir
		var found_plug: bool = GameState.discovered_alley_dealer
		sec_l.text = ("★ " if found_plug else "") + Loc.t("task_dealer_done" if found_plug else "task_dealer_hidden")
		sec_l.add_theme_font_size_override("font_size", int(round(11.5 * text_scale)))
		sec_l.add_theme_color_override("font_color", Color("c084fc") if found_plug else Color("94a3b8"))
		_task_steps_box.add_child(sec_l)

	if _drug_badge_panel != null and _drug_badge_lbl != null:
		var high_now: bool = GameState.is_on_drugs()
		_drug_badge_panel.visible = high_now
		if high_now:
			var sum_txt: String = GameState.get_active_drug_summary(Loc.is_ar())
			_drug_badge_lbl.text = Loc.bi("⚠ COOKED IF HOME: %s", "⚠ هتتفضح لو دخلت: %s") % sum_txt
			_drug_badge_lbl.text_direction = rtl_dir
			_drug_badge_lbl.add_theme_font_size_override("font_size", int(round(11.0 * text_scale)))


func _build_farah_chat_pill() -> void:
	_chat_panel = PanelContainer.new()
	_chat_panel.theme = CyberTheme.get_theme()
	_chat_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chat_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_chat_panel.offset_left = -430.0
	_chat_panel.offset_top = 56.0
	_chat_panel.offset_right = -16.0
	_chat_panel.offset_bottom = 104.0
	var sb: StyleBoxFlat = CyberTheme.create_racing_panel_style(Color("22c55e"), 0.94, -0.04)
	sb.set_content_margin_all(8)
	_chat_panel.add_theme_stylebox_override("panel", sb)

	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 8)
	_chat_panel.add_child(hbox)

	_chat_badge = Label.new()
	_chat_badge.text = Loc.t("farah_sms")
	_chat_badge.add_theme_color_override("font_color", Color("4ade80"))
	_chat_badge.add_theme_font_size_override("font_size", 11)
	hbox.add_child(_chat_badge)

	_chat_label = Label.new()
	_chat_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chat_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_chat_label.add_theme_color_override("font_color", Color("f1f5f9"))
	_chat_label.add_theme_font_size_override("font_size", 12)
	hbox.add_child(_chat_label)

	_chat_panel.visible = false
	add_child(_chat_panel)


func show_farah_chat(message: String, chat_id: String = "", sender_label: String = "", voice_char: int = 1) -> void:
	if not chat_id.is_empty():
		if GameState.shown_farah_chats.has(chat_id):
			return
		GameState.shown_farah_chats.append(chat_id)
	if _chat_panel == null or _chat_label == null:
		return
	if _chat_badge != null:
		_chat_badge.text = sender_label if not sender_label.is_empty() else Loc.t("farah_sms")
	_chat_label.text = message
	_chat_label.text_direction = Control.TEXT_DIRECTION_RTL if Loc.is_ar() else Control.TEXT_DIRECTION_AUTO
	_chat_panel.visible = true
	_chat_panel.modulate.a = 1.0
	_chat_timer = 5.2
	SfxSynth.play("phone_ping", 1.0, -7.0)
	SfxSynth.play_npc_voice(voice_char, 1, message.length())


func refresh_all() -> void:
	_pending_gig_egp = 0
	_score_syncing = false
	_on_clock_updated(GameState.global_time_remaining if GameState.global_time_remaining > 0.0 else -GameState.overtime_seconds)
	_on_egp_earned_changed(GameState.total_egp_earned)
	_on_wallet_changed(GameState.egp_balance)
	set_zone_text(GameState.current_zone_label)
	set_minigame_timer_visible(false)


func set_pending_gig_egp(delta_egp: int) -> void:
	_pending_gig_egp = maxi(0, delta_egp)
	_on_egp_earned_changed(GameState.total_egp_earned)


func set_score_syncing(syncing: bool) -> void:
	_score_syncing = syncing
	_on_egp_earned_changed(GameState.total_egp_earned)


func set_status_pill(text_value: String, highlight: Color = Color("e2e8f0")) -> void:
	minigame_timer_label.visible = true
	minigame_timer_label.text = text_value
	minigame_timer_label.add_theme_color_override("font_color", highlight)


func set_minigame_timer_visible(is_visible: bool) -> void:
	minigame_timer_label.visible = is_visible


func set_zone_text(zone_name: String) -> void:
	zone_label.text = zone_name


func _on_help_pressed() -> void:
	var pm: Node = _find_pause_menu()
	if pm != null and pm.has_method("open_how_to_play"):
		pm.open_how_to_play()


func _on_pause_pressed() -> void:
	var pm: Node = _find_pause_menu()
	if pm != null and pm.has_method("toggle_pause"):
		pm.toggle_pause()


func _find_pause_menu() -> Node:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group("pause_menu")


func _settings() -> Node:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		return (ml as SceneTree).root.get_node_or_null("SettingsManager")
	return null


func _on_clock_updated(seconds_remaining: float) -> void:
	if GameState.is_cozy_mode() or not GameState.has_clock():
		global_clock_label.text = "COZY · ENDLESS"
		global_clock_label.add_theme_color_override("font_color", Color("34d399"))
		return
	if seconds_remaining <= 0.0:
		global_clock_label.text = "%s · %s" % [GameState.get_overtime_display(), GameState.get_late_tier_label()]
		global_clock_label.add_theme_color_override("font_color", Color("f87171"))
		return
	var total_sec: int = int(ceil(maxf(0.0, seconds_remaining)))
	var mins: int = total_sec / 60
	var secs: int = total_sec % 60
	global_clock_label.text = "Proposal: %02d:%02d" % [mins, secs]
	if total_sec <= 60:
		global_clock_label.add_theme_color_override("font_color", Color("fb923c"))
	else:
		global_clock_label.add_theme_color_override("font_color", Color("f1f5f9"))


func _on_global_deadline_reached() -> void:
	show_farah_chat("Youssef!! It's PAST TIME! Step away from that arcade cabinet RIGHT NOW!!", "deadline_overtime")


func _on_overtime_tier_changed(new_tier: GameState.LateTier) -> void:
	match new_tier:
		GameState.LateTier.BABA_FUMING:
			show_farah_chat("BABA JUST STOOD UP BY THE FRONT DOOR! Are you STILL playing in El-Sa3ada?!", "overtime_fuming")
		GameState.LateTier.STOOD_UP:
			show_farah_chat("Mama is packing the basbousa away!! You literally STOOD US UP for pixels!!", "overtime_stood_up")


func _on_egp_earned_changed(new_total: int) -> void:
	if _score_syncing:
		earned_label.text = "POT SYNC..."
		earned_label.add_theme_color_override("font_color", Color("94a3b8"))
		return
	earned_label.add_theme_color_override("font_color", Color("fde047"))
	if _pending_gig_egp > 0:
		earned_label.text = "RUN POT %d EGP" % _pending_gig_egp
	elif GameState.has_clock() and GameState.max_possible_egp > 0:
		var pct: int = int(round(clampf(float(new_total) / float(GameState.max_possible_egp), 0.0, 2.0) * 100.0))
		earned_label.text = "EARNED %d · %d%%" % [new_total, pct]
	else:
		earned_label.text = "EARNED %d EGP" % new_total


func _on_wallet_changed(new_balance: int) -> void:
	wallet_label.text = "%d EGP" % new_balance


class _EgpCoinBadge extends Control:
	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.44
		draw_circle(c, r, Color("f59e0b"))
		draw_circle(c, r - 1.5, Color("fde047"))
		draw_arc(c + Vector2(-r * 0.16, -r * 0.16), r * 0.52, PI * 1.05, PI * 1.68, 8, Color("ffffff"), 1.4)
		var fnt: Font = ThemeDB.fallback_font
		draw_string(fnt, Vector2(0.0, c.y + 4.0), "E", HORIZONTAL_ALIGNMENT_CENTER, int(size.x), int(maxf(8.0, r * 1.1)), Color("78350f"))
