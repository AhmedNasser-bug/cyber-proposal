class_name SharedHUD
extends CanvasLayer
## Persistent status HUD shared across 3D Overworld and Outfit Shop:
## Proposal Clock / Overtime +LATE, Lifetime Score, Clothes Wallet EGP, Farah SMS,
## and clickable Help / Pause buttons.

var _pending_gig_egp: int = 0
var _score_syncing: bool = false
var _chat_panel: PanelContainer = null
var _chat_label: Label = null
var _chat_timer: float = 0.0

@onready var bar_panel: PanelContainer = %BarPanel
@onready var global_clock_label: Label = %GlobalClockLabel
@onready var minigame_timer_label: Label = %MinigameTimerLabel
@onready var earned_label: Label = %EarnedLabel
@onready var wallet_label: Label = %WalletLabel
@onready var zone_label: Label = %ZoneLabel
@onready var help_button: Button = %HelpButton
@onready var pause_button: Button = %PauseButton


func _ready() -> void:
	bar_panel.theme = CyberTheme.get_theme()
	bar_panel.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("f59e0b"), 0.92, 0.0))
	var mono: Font = CyberTheme.get_mono_font()
	if mono != null:
		for lbl: Label in [global_clock_label, minigame_timer_label, earned_label, wallet_label]:
			lbl.add_theme_font_override("font", mono)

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
	_sync_settings_labels()
	refresh_all()


func _exit_tree() -> void:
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
	for lbl: Label in [global_clock_label, minigame_timer_label, earned_label, wallet_label, zone_label]:
		lbl.add_theme_font_size_override("font_size", scaled_px)
	if _chat_label != null:
		_chat_label.add_theme_font_size_override("font_size", int(round(12.0 * text_scale)))


func _process(delta: float) -> void:
	if _chat_timer > 0.0:
		_chat_timer -= delta
		if _chat_panel != null:
			_chat_panel.modulate.a = clampf(_chat_timer / 0.5, 0.0, 1.0) if _chat_timer < 0.5 else 1.0
			if _chat_timer <= 0.0:
				_chat_panel.visible = false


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

	var badge := Label.new()
	badge.text = "● FARAH SMS"
	badge.add_theme_color_override("font_color", Color("4ade80"))
	badge.add_theme_font_size_override("font_size", 11)
	hbox.add_child(badge)

	_chat_label = Label.new()
	_chat_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chat_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_chat_label.add_theme_color_override("font_color", Color("f1f5f9"))
	_chat_label.add_theme_font_size_override("font_size", 12)
	hbox.add_child(_chat_label)

	_chat_panel.visible = false
	add_child(_chat_panel)


func show_farah_chat(message: String, chat_id: String = "") -> void:
	if not chat_id.is_empty():
		if GameState.shown_farah_chats.has(chat_id):
			return
		GameState.shown_farah_chats.append(chat_id)
	if _chat_panel == null or _chat_label == null:
		return
	_chat_label.text = message
	_chat_panel.visible = true
	_chat_panel.modulate.a = 1.0
	_chat_timer = 5.2
	SfxSynth.play("phone_ping", 1.0, -7.0)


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
	zone_label.text = "Zone: %s" % zone_name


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
		global_clock_label.add_theme_color_override("font_color", Color("fde68a"))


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
		earned_label.text = "Pot Sync..."
		earned_label.add_theme_color_override("font_color", Color("94a3b8"))
		return
	earned_label.add_theme_color_override("font_color", Color("f59e0b"))
	if _pending_gig_egp > 0:
		earned_label.text = "Run Pot: %d EGP" % _pending_gig_egp
	else:
		earned_label.text = "Total Won: %d EGP" % new_total


func _on_wallet_changed(new_balance: int) -> void:
	wallet_label.text = "Clothes EGP: %d" % new_balance
