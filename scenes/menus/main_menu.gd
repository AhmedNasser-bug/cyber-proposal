extends Control
## Main Menu entry screen for Cyber Proposal.

@onready var play_button: Button = %PlayButton
@onready var exit_button: Button = %ExitButton
@onready var confirm_dialog: ConfirmDialog = %ConfirmDialog


func _ready() -> void:
	play_button.pressed.connect(_on_play_pressed)
	exit_button.pressed.connect(_on_exit_pressed)
	confirm_dialog.confirmed.connect(_on_exit_confirmed)
	play_button.grab_focus()


func _on_play_pressed() -> void:
	SceneRouter.go_to("phone_call")


func _on_exit_pressed() -> void:
	confirm_dialog.open("Exit Game?", "Are you sure you want to close Cyber Proposal?", "Exit")


func _on_exit_confirmed() -> void:
	get_tree().quit()
