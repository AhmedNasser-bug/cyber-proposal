class_name SharedHUD
extends CanvasLayer
## Persistent status HUD shared across minigames, hub, and shop:
## Global Clock, Minigame Timer, Earned EGP Score, Spendable Wallet EGP, Zone, and Pause hint.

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
	refresh_all()


func refresh_all() -> void:
	_on_clock_updated(GameState.global_time_remaining)
	_on_egp_earned_changed(GameState.total_egp_earned)
	_on_wallet_changed(GameState.egp_balance)
	set_zone_text(GameState.current_zone_label)
	set_minigame_timer(GameState.get_minigame_duration())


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
	var total_sec: int = int(ceil(maxf(0.0, seconds_remaining)))
	var mins: int = total_sec / 60
	var secs: int = total_sec % 60
	global_clock_label.text = "Deadline: %02d:%02d" % [mins, secs]


func _on_egp_earned_changed(new_total: int) -> void:
	earned_label.text = "Earned: %d EGP" % new_total


func _on_wallet_changed(new_balance: int) -> void:
	wallet_label.text = "Wallet: %d EGP" % new_balance
