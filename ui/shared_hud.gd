class_name SharedHUD
extends CanvasLayer
## Persistent status HUD shared across minigames, hub, and shop:
## Global Clock, Minigame Timer, Earned EGP Score, Spendable Wallet EGP, Zone, and Pause hint.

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
@onready var pause_hint_label: Label = %PauseHintLabel


func _ready() -> void:
	bar_panel.theme = CyberTheme.get_theme()
	var mono: Font = CyberTheme.get_mono_font()
	if mono != null:
		for lbl: Label in [global_clock_label, minigame_timer_label, earned_label, wallet_label]:
			lbl.add_theme_font_override("font", mono)
	GameState.egp_earned_changed.connect(_on_egp_earned_changed)
	GameState.egp_changed.connect(_on_wallet_changed)
	GameState.clock_updated.connect(_on_clock_updated)
	GameState.global_deadline_reached.connect(_on_global_deadline_reached)
	_build_farah_chat_pill()
	refresh_all()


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
	_chat_panel.offset_left = -396.0
	_chat_panel.offset_top = 64.0
	_chat_panel.offset_right = -16.0
	_chat_panel.offset_bottom = 112.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.14, 0.22, 0.94)
	sb.border_color = Color("22c55e")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(8)
	_chat_panel.add_theme_stylebox_override("panel", sb)

	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 8)
	_chat_panel.add_child(hbox)

	var badge := Label.new()
	badge.text = "● FARAH"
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
	_chat_timer = 4.6
	SfxSynth.play("chat_pop", 1.0, -7.0)


func refresh_all() -> void:
	_pending_gig_egp = 0
	_score_syncing = false
	_on_clock_updated(GameState.global_time_remaining)
	_on_egp_earned_changed(GameState.total_egp_earned)
	_on_wallet_changed(GameState.egp_balance)
	set_zone_text(GameState.current_zone_label)
	set_minigame_timer(GameState.get_minigame_duration())


func set_pending_gig_egp(delta_egp: int) -> void:
	_pending_gig_egp = maxi(0, delta_egp)
	_on_egp_earned_changed(GameState.total_egp_earned)


func set_score_syncing(syncing: bool) -> void:
	_score_syncing = syncing
	_on_egp_earned_changed(GameState.total_egp_earned)


func set_minigame_timer(seconds: float) -> void:
	minigame_timer_label.text = "Gig: %ds" % int(ceil(maxf(0.0, seconds)))
	if seconds <= 10.0 and seconds > 0.0:
		minigame_timer_label.add_theme_color_override("font_color", Color("f87171"))
	else:
		minigame_timer_label.add_theme_color_override("font_color", Color("e2e8f0"))


func set_minigame_timer_visible(is_visible: bool) -> void:
	minigame_timer_label.visible = is_visible


func set_zone_text(zone_name: String) -> void:
	zone_label.text = "Zone: %s" % zone_name


func _on_clock_updated(seconds_remaining: float) -> void:
	if seconds_remaining <= 0.0:
		global_clock_label.text = "OVERTIME! 00:00"
		global_clock_label.add_theme_color_override("font_color", Color("f87171"))
		return
	var total_sec: int = int(ceil(maxf(0.0, seconds_remaining)))
	var mins: int = total_sec / 60
	var secs: int = total_sec % 60
	global_clock_label.text = "Deadline: %02d:%02d" % [mins, secs]
	if total_sec <= 60:
		global_clock_label.add_theme_color_override("font_color", Color("fb923c"))
	else:
		global_clock_label.add_theme_color_override("font_color", Color("fde68a"))


func _on_global_deadline_reached() -> void:
	show_farah_chat("BABA IS STANDING BY THE DOOR!! Finish up & get to the Salon NOW!", "deadline_overtime")


func _on_egp_earned_changed(new_total: int) -> void:
	if _score_syncing:
		earned_label.text = "Earned: [SYNCING...]"
		earned_label.add_theme_color_override("font_color", Color("94a3b8"))
		return
	earned_label.add_theme_color_override("font_color", Color("f59e0b"))
	if _pending_gig_egp > 0:
		earned_label.text = "Earned: %d (+%d) EGP" % [new_total, _pending_gig_egp]
	else:
		earned_label.text = "Earned: %d EGP" % new_total


func _on_wallet_changed(new_balance: int) -> void:
	wallet_label.text = "Wallet: %d EGP" % new_balance
