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
@onready var mute_button: Button = %MuteButton
@onready var confirm_dialog: ConfirmDialog = %ConfirmDialog


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	menu_root.theme = CyberTheme.get_theme()
	menu_root.visible = false
	CyberTheme.style_racing_button(resume_button, Color("22d3ee"), true, 16)
	CyberTheme.style_racing_button(restart_button, Color("f59e0b"), false, 15)
	CyberTheme.style_racing_button(main_menu_button, Color("38bdf8"), false, 15)
	CyberTheme.style_racing_button(exit_button, Color("fb7185"), false, 15)
	CyberTheme.style_racing_button(mute_button, Color("94a3b8"), false, 14)
	resume_button.pressed.connect(resume_game)
	restart_button.pressed.connect(_on_restart_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	exit_button.pressed.connect(_on_exit_pressed)
	mute_button.pressed.connect(_on_mute_pressed)
	confirm_dialog.confirmed.connect(_on_dialog_confirmed)
	confirm_dialog.cancelled.connect(_on_dialog_cancelled)
	_sync_mute_label()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		# If a confirmation modal is open inside PauseMenu, Esc dismisses just the modal.
		if menu_root.visible and confirm_dialog.visible:
			confirm_dialog.visible = false
			_on_dialog_cancelled()
			get_viewport().set_input_as_handled()
			return
		# Ignore Esc when another modal (e.g., Leave Gig dialog) already paused the tree.
		if not menu_root.visible and get_tree().paused:
			return
		toggle_pause()
		get_viewport().set_input_as_handled()


func _sync_mute_label() -> void:
	if mute_button != null:
		mute_button.text = "SFX: MUTED" if SfxSynth.muted else "SFX: ON"


func _on_mute_pressed() -> void:
	SfxSynth.muted = not SfxSynth.muted
	_sync_mute_label()
	if not SfxSynth.muted:
		SfxSynth.play("ui_click", 1.0, -7.0)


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
