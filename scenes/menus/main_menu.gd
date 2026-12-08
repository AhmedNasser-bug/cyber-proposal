extends Control
## Main Menu entry screen featuring 2.5D Cairo dusk skyline, hovering Vanguard, and crisp UI.

@onready var play_button: Button = %PlayButton
@onready var exit_button: Button = %ExitButton
@onready var confirm_dialog: ConfirmDialog = %ConfirmDialog
@onready var title_label: Label = %TitleLabel
@onready var album_badge_label: Label = %AlbumBadgeLabel
@onready var hero_ship: Vanguard = %HeroShip

var _time: float = 0.0


func _ready() -> void:
	theme = CyberTheme.get_theme()
	var display_font: Font = CyberTheme.get_display_font()
	if display_font != null:
		title_label.add_theme_font_override("font", display_font)
	if album_badge_label != null:
		album_badge_label.text = "SCAMPER x HCI Showcase  ·  Salon Verdicts Unlocked: %d / 9" % GameState.get_unlocked_ending_count()

	play_button.pressed.connect(_on_play_pressed)
	exit_button.pressed.connect(_on_exit_pressed)
	confirm_dialog.confirmed.connect(_on_exit_confirmed)
	play_button.grab_focus()


func _process(delta: float) -> void:
	_time += delta
	if hero_ship != null:
		hero_ship.position = Vector2(640.0 + sin(_time * 1.4) * 36.0, 148.0 + cos(_time * 2.1) * 10.0)
		hero_ship.rotation = sin(_time * 1.4) * 0.08


func _on_play_pressed() -> void:
	SfxSynth.play("ui_confirm")
	SceneRouter.go_to("phone_call")


func _on_exit_pressed() -> void:
	confirm_dialog.open("Exit Game?", "Are you sure you want to close Cyber Proposal?", "Exit")


func _on_exit_confirmed() -> void:
	get_tree().quit()
