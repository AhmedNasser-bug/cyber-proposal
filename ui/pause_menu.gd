class_name PauseMenu
extends CanvasLayer
## Global Esc pause overlay providing Resume, Restart, Main Menu, and Exit
## with confirmation prompts on destructive actions.

enum PendingAction {
	NONE,
	RESTART,
	MAIN_MENU,
	EXIT,
}

var _pending_action: PendingAction = PendingAction.NONE

@onready var menu_root: Control = %MenuRoot
@onready var resume_button: Button = %ResumeButton
@onready var restart_button: Button = %RestartButton
@onready var main_menu_button: Button = %MainMenuButton
@onready var exit_button: Button = %ExitButton
@onready var confirm_dialog: ConfirmDialog = %ConfirmDialog


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	menu_root.theme = CyberTheme.get_theme()
	menu_root.visible = false
	resume_button.pressed.connect(resume_game)
	restart_button.pressed.connect(_on_restart_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	exit_button.pressed.connect(_on_exit_pressed)
	confirm_dialog.confirmed.connect(_on_dialog_confirmed)
	confirm_dialog.cancelled.connect(_on_dialog_cancelled)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		toggle_pause()
		get_viewport().set_input_as_handled()


func toggle_pause() -> void:
	if menu_root.visible:
		resume_game()
	else:
		pause_game()


func pause_game() -> void:
	get_tree().paused = true
	menu_root.visible = true
	SfxSynth.play("ui_click", 0.9, -7.0)
	resume_button.grab_focus()


func resume_game() -> void:
	confirm_dialog.visible = false
	menu_root.visible = false
	_pending_action = PendingAction.NONE
	SfxSynth.play("ui_click", 1.1, -7.0)
	get_tree().paused = false


func _on_restart_pressed() -> void:
	_pending_action = PendingAction.RESTART
	confirm_dialog.open("Restart Scene?", "Current progress in this scene will be lost.", "Restart")


func _on_main_menu_pressed() -> void:
	_pending_action = PendingAction.MAIN_MENU
	confirm_dialog.open("Return to Main Menu?", "Unsaved run progress will be lost.", "Main Menu")


func _on_exit_pressed() -> void:
	_pending_action = PendingAction.EXIT
	confirm_dialog.open("Exit Game?", "Are you sure you want to quit Cyber Proposal?", "Exit")


func _on_dialog_confirmed() -> void:
	var action: PendingAction = _pending_action
	_pending_action = PendingAction.NONE
	match action:
		PendingAction.RESTART:
			menu_root.visible = false
			SceneRouter.reload_current()
		PendingAction.MAIN_MENU:
			menu_root.visible = false
			SceneRouter.go_to("main_menu")
		PendingAction.EXIT:
			get_tree().quit()


func _on_dialog_cancelled() -> void:
	_pending_action = PendingAction.NONE
	resume_button.grab_focus()
