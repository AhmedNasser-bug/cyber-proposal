class_name ConfirmDialog
extends Control
## Reusable confirmation modal dialog for destructive/irreversible actions:
## Restart, Exit, leaving a gig early, and Outfit Hunt checkout.

signal confirmed
signal cancelled

@onready var title_label: Label = %TitleLabel
@onready var body_label: Label = %BodyLabel
@onready var confirm_button: Button = %ConfirmButton
@onready var cancel_button: Button = %CancelButton


func _ready() -> void:
	add_to_group("confirm_dialog")
	theme = CyberTheme.get_theme()
	visible = false
	CyberTheme.style_racing_button(cancel_button, Color("64748b"), false, 15)
	CyberTheme.style_racing_button(confirm_button, Color("f59e0b"), true, 15)
	confirm_button.pressed.connect(_on_confirm_pressed)
	cancel_button.pressed.connect(_on_cancel_pressed)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_cancel_pressed()


func set_theme_override(custom_theme: Theme) -> void:
	if custom_theme != null:
		theme = custom_theme


## Opens the confirmation modal with custom copy and button label.
func open(title_text: String, body_text: String, confirm_label: String = "Confirm") -> void:
	title_label.text = title_text
	body_label.text = body_text
	confirm_button.text = confirm_label
	visible = true
	_play_sfx("ui_click", 0.95, -8.0)
	cancel_button.grab_focus()


func _on_confirm_pressed() -> void:
	visible = false
	_play_sfx("ui_confirm", 1.0, -7.0)
	confirmed.emit()


func _on_cancel_pressed() -> void:
	visible = false
	_play_sfx("ui_click", 0.85, -8.0)
	cancelled.emit()


func _play_sfx(cue: String, pitch: float = 1.0, db: float = -8.0) -> void:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var sfx: Node = (ml as SceneTree).root.get_node_or_null("SfxSynth")
		if sfx != null:
			sfx.play(cue, pitch, db)
