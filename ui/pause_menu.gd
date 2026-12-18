class_name PauseMenu
extends CanvasLayer
## Global Esc pause overlay providing Resume, How to Play, Settings, context-aware Restart,
## Main Menu, Exit, and Audio Mute with layered confirmation dialogs.

enum PendingAction {
	NONE,
	RESTART_SCENE,
	RESTART_FULL_RUN,
	MAIN_MENU,
	EXIT,
}

@export var context_help_tab: int = 0
@export var is_arcade_scene: bool = false

var _pending_action: PendingAction = PendingAction.NONE
var _unpause_on_help_close: bool = false

@onready var menu_root: Control = %MenuRoot
@onready var panel_container: PanelContainer = %PanelContainer
@onready var title_label: Label = %TitleLabel
@onready var run_telemetry_label: Label = %RunTelemetryLabel
@onready var resume_button: Button = %ResumeButton
@onready var how_to_play_button: Button = %HowToPlayButton
@onready var settings_button: Button = %SettingsButton
@onready var restart_button: Button = %RestartButton
@onready var restart_full_run_button: Button = %RestartFullRunButton
@onready var main_menu_button: Button = %MainMenuButton
@onready var exit_button: Button = %ExitButton
@onready var mute_button: Button = %MuteButton
@onready var controls_hint: Label = %ControlsHint
@onready var how_to_play_menu: HowToPlayMenu = %HowToPlayMenu
@onready var settings_menu: SettingsMenu = %SettingsMenu
@onready var confirm_dialog: ConfirmDialog = %ConfirmDialog


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("pause_menu")
	menu_root.theme = CyberTheme.get_theme()
	menu_root.visible = false
	panel_container.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("22d3ee"), 0.96, 0.0))

	var display_font: Font = CyberTheme.get_display_font()
	var mono_font: Font = CyberTheme.get_mono_font()
	if display_font != null:
		title_label.add_theme_font_override("font", display_font)
	if mono_font != null:
		run_telemetry_label.add_theme_font_override("font", mono_font)

	CyberTheme.style_racing_button(resume_button, Color("22d3ee"), true, 16)
	CyberTheme.style_racing_button(how_to_play_button, Color("f59e0b"), false, 15)
	CyberTheme.style_racing_button(settings_button, Color("38bdf8"), false, 15)
	CyberTheme.style_racing_button(restart_button, Color("f59e0b"), false, 15)
	CyberTheme.style_racing_button(restart_full_run_button, Color("fb923c"), false, 14)
	CyberTheme.style_racing_button(main_menu_button, Color("38bdf8"), false, 15)
	CyberTheme.style_racing_button(exit_button, Color("fb7185"), false, 15)
	CyberTheme.style_racing_button(mute_button, Color("94a3b8"), false, 14)

	var lang_btn := Button.new()
	lang_btn.name = "PauseLangButton"
	lang_btn.text = Loc.bi("LANGUAGE: EN / عربي", "اللغة: عربي / EN")
	CyberTheme.style_racing_button(lang_btn, Color("22c55e"), false, 13)
	lang_btn.pressed.connect(func() -> void:
		var sm_l: Node = _settings()
		if sm_l != null and sm_l.has_method("set_language"):
			sm_l.call("set_language", "en" if Loc.is_ar() else "ar")
		else:
			Loc.toggle_lang()
		lang_btn.text = Loc.bi("LANGUAGE: EN / عربي", "اللغة: عربي / EN")
		SfxSynth.play("ui_click", 1.15, -8.0)
	)
	if mute_button.get_parent() != null:
		mute_button.get_parent().add_child(lang_btn)

	resume_button.pressed.connect(resume_game)
	how_to_play_button.pressed.connect(func() -> void: open_how_to_play(context_help_tab))
	settings_button.pressed.connect(_on_settings_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	restart_full_run_button.pressed.connect(_on_restart_full_run_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	exit_button.pressed.connect(_on_exit_pressed)
	mute_button.pressed.connect(_on_mute_pressed)

	confirm_dialog.confirmed.connect(_on_dialog_confirmed)
	confirm_dialog.cancelled.connect(_on_dialog_cancelled)
	how_to_play_menu.closed.connect(_on_how_to_play_closed)
	settings_menu.closed.connect(_on_settings_closed)

	var sm: Node = _settings()
	if sm != null:
		if sm.has_signal("audio_changed"):
			sm.audio_changed.connect(_sync_mute_label)
		if sm.has_signal("controls_changed"):
			sm.controls_changed.connect(_refresh_controls_hint)

	_sync_restart_buttons()
	_sync_mute_label()
	_refresh_controls_hint()


func _exit_tree() -> void:
	var sm: Node = _settings()
	if sm != null:
		if sm.has_signal("audio_changed") and sm.audio_changed.is_connected(_sync_mute_label):
			sm.audio_changed.disconnect(_sync_mute_label)
		if sm.has_signal("controls_changed") and sm.controls_changed.is_connected(_refresh_controls_hint):
			sm.controls_changed.disconnect(_refresh_controls_hint)


func _unhandled_input(event: InputEvent) -> void:
	if settings_menu.is_open() or how_to_play_menu.is_open():
		return
	if menu_root.visible and confirm_dialog.visible:
		return
	if event.is_action_pressed("pause"):
		if not menu_root.visible and (_any_confirm_dialog_open() or get_tree().paused):
			return
		toggle_pause()
		get_viewport().set_input_as_handled()


func _any_confirm_dialog_open() -> bool:
	for node: Node in get_tree().get_nodes_in_group("confirm_dialog"):
		if node is CanvasItem and (node as CanvasItem).visible:
			return true
	return false


func apply_theme_override(custom_theme: Theme) -> void:
	if custom_theme == null:
		return
	if menu_root != null:
		menu_root.theme = custom_theme
	if panel_container != null and custom_theme.has_stylebox("panel", "PanelContainer"):
		panel_container.add_theme_stylebox_override("panel", custom_theme.get_stylebox("panel", "PanelContainer"))
	if confirm_dialog != null:
		confirm_dialog.set_theme_override(custom_theme)
	if settings_menu != null:
		settings_menu.apply_theme_override(custom_theme)
	if how_to_play_menu != null:
		how_to_play_menu.apply_theme_override(custom_theme)


func _sync_restart_buttons() -> void:
	if is_arcade_scene:
		restart_button.text = "04 // RESTART ARCADE"
		restart_full_run_button.visible = true
	else:
		restart_button.text = "04 // RESTART FULL RUN"
		restart_full_run_button.visible = false


func _sync_mute_label() -> void:
	if mute_button != null:
		mute_button.text = "AUDIO: MUTED" if SfxSynth.muted else "AUDIO: ON"


func _refresh_telemetry() -> void:
	var mode_str: String = GameState.get_difficulty_short_label()
	if GameState.is_cozy_mode() or not GameState.has_clock():
		run_telemetry_label.text = "MODE: %s  ·  WALLET: %d EGP  ·  ENDLESS" % [mode_str, GameState.egp_balance]
	elif GameState.global_time_remaining <= 0.0:
		run_telemetry_label.text = "MODE: %s  ·  WALLET: %d EGP  ·  %s" % [mode_str, GameState.egp_balance, GameState.get_overtime_display()]
	else:
		var t_sec: int = int(ceil(GameState.global_time_remaining))
		run_telemetry_label.text = "MODE: %s  ·  WALLET: %d EGP  ·  CLOCK %02d:%02d" % [mode_str, GameState.egp_balance, t_sec / 60, t_sec % 60]


func _refresh_controls_hint() -> void:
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

	match context_help_tab:
		1: # 3D Overworld
			controls_hint.text = "%s/%s/%s/%s Move · %s Jump · %s Dash · RMB Orbit · %s Interact · %s Pause" % [k_up, k_lt, k_dn, k_rt, k_jmp, k_dsh, k_int, k_pse]
		2: # Café Arcade
			controls_hint.text = "%s/%s Move · %s Drop · %s Jump · %s Dash · %s/LMB Melee · %s/RMB Fire · %s Bomb · Tab Aim · %s Cash Out" % [k_lt, k_rt, k_dn, k_jmp, k_dsh, k_mel, k_sht, k_bmb, k_csh]
		3: # Boutique
			controls_hint.text = "Click Items to Buy · Click Right List to Equip/Swap · [↩] Refund · %s Pause" % k_pse
		_:
			controls_hint.text = "Space / Enter / Click Advance · Tab Skip Cutscene · %s Pause" % k_pse


func _on_mute_pressed() -> void:
	SfxSynth.set_muted(not SfxSynth.muted)
	_sync_mute_label()
	if not SfxSynth.muted:
		SfxSynth.play("ui_click", 1.0, -7.0)


func toggle_pause() -> void:
	if menu_root.visible:
		resume_game()
	else:
		pause_game()


func pause_game() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_sync_restart_buttons()
	_refresh_telemetry()
	_sync_mute_label()
	_refresh_controls_hint()
	get_tree().paused = true
	menu_root.visible = true
	SfxSynth.play("ui_click", 0.9, -7.0)
	resume_button.grab_focus()


func resume_game() -> void:
	confirm_dialog.visible = false
	settings_menu.close()
	how_to_play_menu.close()
	menu_root.visible = false
	_pending_action = PendingAction.NONE
	_unpause_on_help_close = false
	SfxSynth.play("ui_click", 1.1, -7.0)
	get_tree().paused = false


func open_how_to_play(tab_override: int = -1) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var target_tab: int = context_help_tab if tab_override < 0 else tab_override
	if not menu_root.visible:
		_unpause_on_help_close = not get_tree().paused
		get_tree().paused = true
	else:
		_unpause_on_help_close = false
	how_to_play_menu.open(target_tab)


func _on_how_to_play_closed() -> void:
	if _unpause_on_help_close and not menu_root.visible:
		_unpause_on_help_close = false
		get_tree().paused = false
	elif menu_root.visible:
		how_to_play_button.grab_focus()


func _on_settings_pressed() -> void:
	settings_menu.open(0)


func _on_settings_closed() -> void:
	if menu_root.visible:
		_sync_mute_label()
		_refresh_controls_hint()
		settings_button.grab_focus()


func _on_restart_pressed() -> void:
	if is_arcade_scene:
		_pending_action = PendingAction.RESTART_SCENE
		confirm_dialog.open(
			"Restart Arcade Cabinet?",
			"Current Run Pot & drafted cards will be lost.\nProposal clock & Blood Forge EGP burns remain.",
			"Restart Arcade"
		)
	else:
		_on_restart_full_run_pressed()


func _on_restart_full_run_pressed() -> void:
	_pending_action = PendingAction.RESTART_FULL_RUN
	confirm_dialog.open(
		"Restart Full Proposal Run?",
		"Reset Proposal Clock, Clothes Wallet EGP, and outfits back to the start?",
		"Restart Run"
	)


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
		PendingAction.RESTART_SCENE:
			menu_root.visible = false
			SceneRouter.reload_current()
		PendingAction.RESTART_FULL_RUN:
			menu_root.visible = false
			var cur: Node = get_tree().current_scene
			var on_phone: bool = cur != null and cur.scene_file_path.ends_with("phone_call.tscn")
			GameState.restart_current_run()
			if on_phone:
				SceneRouter.go_to("phone_call")
			else:
				SceneRouter.go_to("overworld_3d")
		PendingAction.MAIN_MENU:
			menu_root.visible = false
			SceneRouter.go_to("main_menu")
		PendingAction.EXIT:
			get_tree().quit()


func _on_dialog_cancelled() -> void:
	_pending_action = PendingAction.NONE
	resume_button.grab_focus()


func _settings() -> Node:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		return (ml as SceneTree).root.get_node_or_null("SettingsManager")
	return null


func _key(action_name: String, fallback: String) -> String:
	var sm: Node = _settings()
	if sm != null and sm.has_method("get_action_key_label"):
		return str(sm.get_action_key_label(action_name))
	return fallback
