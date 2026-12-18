class_name SettingsMenu
extends CanvasLayer
## Persistent Settings overlay covering Graphics, Audio, Controls (with keybind remapping),
## and Accessibility options. Works seamlessly in MainMenu and inside PauseMenu.

signal closed

@onready var menu_root: Control = %MenuRoot
@onready var main_panel: PanelContainer = %MainPanel
@onready var title_label: Label = %TitleLabel
@onready var hint_label: Label = %HintLabel
@onready var tabs: TabContainer = %Tabs
@onready var graphics_vbox: VBoxContainer = %GraphicsVBox
@onready var audio_vbox: VBoxContainer = %AudioVBox
@onready var controls_vbox: VBoxContainer = %ControlsVBox
@onready var access_vbox: VBoxContainer = %AccessVBox
@onready var reset_all_button: Button = %ResetAllButton
@onready var close_button: Button = %CloseButton
@onready var confirm_dialog: ConfirmDialog = %ConfirmDialog

var _window_mode_opt: OptionButton = null
var _resolution_opt: OptionButton = null
var _vsync_chk: CheckButton = null
var _shadows_chk: CheckButton = null
var _bloom_chk: CheckButton = null
var _crt_chk: CheckButton = null
var _vignette_chk: CheckButton = null

var _master_slider: HSlider = null
var _master_val_lbl: Label = null
var _sfx_slider: HSlider = null
var _sfx_val_lbl: Label = null
var _ui_slider: HSlider = null
var _ui_val_lbl: Label = null
var _mute_chk: CheckButton = null

var _auto_aim_chk: CheckButton = null
var _sens_slider: HSlider = null
var _sens_val_lbl: Label = null
var _invert_y_chk: CheckButton = null
var _keybind_buttons: Dictionary[String, Button] = {}
var _capturing_action: String = ""

var _reduce_flashes_chk: CheckButton = null
var _shake_slider: HSlider = null
var _shake_val_lbl: Label = null
var _relaxed_draft_chk: CheckButton = null
var _instant_dialogue_chk: CheckButton = null
var _text_scale_opt: OptionButton = null

var _syncing_ui: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	menu_root.theme = CyberTheme.get_theme()
	menu_root.visible = false
	main_panel.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("22d3ee"), 0.96, 0.0))

	var display_font: Font = CyberTheme.get_display_font()
	var mono_font: Font = CyberTheme.get_mono_font()
	if display_font != null:
		title_label.add_theme_font_override("font", display_font)
	if mono_font != null:
		hint_label.add_theme_font_override("font", mono_font)

	CyberTheme.style_racing_button(reset_all_button, Color("fb7185"), false, 14)
	CyberTheme.style_racing_button(close_button, Color("22d3ee"), true, 15)

	_build_graphics_tab()
	_build_audio_tab()
	_build_controls_tab()
	_build_accessibility_tab()

	reset_all_button.pressed.connect(_on_reset_all_pressed)
	close_button.pressed.connect(close)
	confirm_dialog.confirmed.connect(_on_reset_all_confirmed)
	confirm_dialog.cancelled.connect(func() -> void: close_button.grab_focus())

	var sm: Node = _settings()
	if sm != null and sm.has_signal("settings_changed"):
		sm.settings_changed.connect(_sync_from_settings)
	_sync_from_settings()


func _input(event: InputEvent) -> void:
	if not menu_root.visible:
		return

	if not _capturing_action.is_empty():
		if event is InputEventKey:
			var ke := event as InputEventKey
			if ke.pressed and not ke.echo:
				get_viewport().set_input_as_handled()
				var code: Key = ke.physical_keycode if ke.physical_keycode != KEY_NONE else ke.keycode
				if code == KEY_ESCAPE and _capturing_action != "pause":
					_cancel_capture()
					return
				var sm: Node = _settings()
				if sm != null and code != KEY_NONE:
					sm.rebind_action(_capturing_action, int(code))
				_capturing_action = ""
				_play_sfx("ui_confirm", 1.1, -8.0)
				_sync_from_settings()
				return
		return

	if confirm_dialog.visible:
		return

	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func open(initial_tab: int = 0) -> void:
	_capturing_action = ""
	tabs.current_tab = clampi(initial_tab, 0, tabs.get_tab_count() - 1)
	_sync_from_settings()
	menu_root.visible = true
	_play_sfx("ui_click", 1.05, -8.0)
	close_button.grab_focus()


func close() -> void:
	_capturing_action = ""
	confirm_dialog.visible = false
	menu_root.visible = false
	_play_sfx("ui_click", 0.9, -8.0)
	closed.emit()


func is_open() -> bool:
	return menu_root.visible


func apply_theme_override(custom_theme: Theme) -> void:
	if custom_theme != null and menu_root != null:
		menu_root.theme = custom_theme
		if confirm_dialog != null:
			confirm_dialog.set_theme_override(custom_theme)


func _build_graphics_tab() -> void:
	_window_mode_opt = OptionButton.new()
	_window_mode_opt.add_item("Windowed", 0)
	_window_mode_opt.add_item("Borderless Fullscreen", 1)
	_window_mode_opt.add_item("Exclusive Fullscreen", 2)
	_window_mode_opt.custom_minimum_size = Vector2(240, 36)
	_window_mode_opt.item_selected.connect(func(idx: int) -> void:
		if _syncing_ui:
			return
		var sm: Node = _settings()
		if sm != null:
			sm.window_mode = idx
			sm.apply_graphics()
			sm.save_settings()
	)
	graphics_vbox.add_child(_make_setting_row("Display Mode", "Switch between Windowed, Borderless, or Fullscreen", _window_mode_opt))

	_resolution_opt = OptionButton.new()
	var sm: Node = _settings()
	var res_list: Array = sm.RESOLUTIONS if sm != null else [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(960, 540)]
	for r: Variant in res_list:
		if r is Vector2i:
			var rv := r as Vector2i
			_resolution_opt.add_item("%d x %d" % [rv.x, rv.y])
	_resolution_opt.custom_minimum_size = Vector2(240, 36)
	_resolution_opt.item_selected.connect(func(idx: int) -> void:
		if _syncing_ui:
			return
		var s: Node = _settings()
		if s != null:
			s.resolution_index = idx
			s.apply_graphics()
			s.save_settings()
	)
	graphics_vbox.add_child(_make_setting_row("Window Resolution", "Applies when Display Mode is set to Windowed", _resolution_opt))

	_vsync_chk = _make_toggle(func(on: bool) -> void:
		var s: Node = _settings()
		if s != null:
			s.vsync_enabled = on
			s.apply_graphics()
			s.save_settings()
	)
	graphics_vbox.add_child(_make_setting_row("VSync", "Sync frame rate to display refresh to reduce tearing", _vsync_chk))

	_shadows_chk = _make_toggle(func(on: bool) -> void:
		var s: Node = _settings()
		if s != null:
			s.shadows_enabled = on
			s.apply_graphics()
			s.save_settings()
	)
	graphics_vbox.add_child(_make_setting_row("3D Directional Shadows", "Cast real-time sun shadows on Cairo Dusk Street", _shadows_chk))

	_bloom_chk = _make_toggle(func(on: bool) -> void:
		var s: Node = _settings()
		if s != null:
			s.bloom_enabled = on
			s.apply_graphics()
			s.save_settings()
	)
	graphics_vbox.add_child(_make_setting_row("ACES Glow & Bloom", "Selective HDR bloom on street lamps and CRT cabinet", _bloom_chk))

	_crt_chk = _make_toggle(func(on: bool) -> void:
		var s: Node = _settings()
		if s != null:
			s.crt_effects_enabled = on
			s.apply_graphics()
			s.save_settings()
	)
	graphics_vbox.add_child(_make_setting_row("Arcade CRT Curvature & Scanlines", "Disable for razor-flat pixel presentation inside Café Arcade", _crt_chk))

	_vignette_chk = _make_toggle(func(on: bool) -> void:
		var s: Node = _settings()
		if s != null:
			s.vignette_enabled = on
			s.apply_graphics()
			s.save_settings()
	)
	graphics_vbox.add_child(_make_setting_row("Atmospheric Screen Vignette", "Subtle dark-edge cinematic framing across scenes", _vignette_chk))


func _build_audio_tab() -> void:
	var master_pack: Dictionary = _make_slider_row(0.0, 100.0, 5.0, func(val: float) -> void:
		if _master_val_lbl != null:
			_master_val_lbl.text = "%d%%" % int(round(val))
		if _syncing_ui:
			return
		var s: Node = _settings()
		if s != null:
			s.master_volume = val / 100.0
			s.apply_audio()
			s.save_settings()
	)
	_master_slider = master_pack["slider"] as HSlider
	_master_val_lbl = master_pack["label"] as Label
	audio_vbox.add_child(_make_setting_row("Master Volume", "Global output volume across all buses", master_pack["control"] as Control))

	var sfx_pack: Dictionary = _make_slider_row(0.0, 100.0, 5.0, func(val: float) -> void:
		if _sfx_val_lbl != null:
			_sfx_val_lbl.text = "%d%%" % int(round(val))
		if _syncing_ui:
			return
		var s: Node = _settings()
		if s != null:
			s.sfx_volume = val / 100.0
			s.apply_audio()
			s.save_settings()
	)
	_sfx_slider = sfx_pack["slider"] as HSlider
	_sfx_val_lbl = sfx_pack["label"] as Label
	audio_vbox.add_child(_make_setting_row("Gameplay & Combat SFX", "Footsteps, jumps, slashes, gunfire, and explosions", sfx_pack["control"] as Control))

	var ui_pack: Dictionary = _make_slider_row(0.0, 100.0, 5.0, func(val: float) -> void:
		if _ui_val_lbl != null:
			_ui_val_lbl.text = "%d%%" % int(round(val))
		if _syncing_ui:
			return
		var s: Node = _settings()
		if s != null:
			s.ui_volume = val / 100.0
			s.apply_audio()
			s.save_settings()
	)
	_ui_slider = ui_pack["slider"] as HSlider
	_ui_val_lbl = ui_pack["label"] as Label
	audio_vbox.add_child(_make_setting_row("UI, Phone & Pager Alerts", "Menu clicks, Farah SMS pings, phone rings, and card picks", ui_pack["control"] as Control))

	_mute_chk = _make_toggle(func(on: bool) -> void:
		var s: Node = _settings()
		if s != null:
			s.muted = on
			s.apply_audio()
			s.save_settings()
	)
	audio_vbox.add_child(_make_setting_row("Mute All Audio", "Silences all sound effects and alerts immediately", _mute_chk))

	var test_btn := Button.new()
	test_btn.text = "PLAY TEST CHIME"
	test_btn.custom_minimum_size = Vector2(200, 36)
	CyberTheme.style_pill_button(test_btn, Color("f59e0b"), 13)
	test_btn.pressed.connect(func() -> void: _play_sfx("ui_confirm", 1.0, -6.0))
	audio_vbox.add_child(_make_setting_row("Audio Check", "Preview current Master & UI volume levels", test_btn))


func _build_controls_tab() -> void:
	_auto_aim_chk = _make_toggle(func(on: bool) -> void:
		var s: Node = _settings()
		if s != null:
			s.auto_aim_default = on
			s.save_settings()
			s.controls_changed.emit()
			s.settings_changed.emit()
	)
	controls_vbox.add_child(_make_setting_row("Smart Auto-Aim Default", "Start Café Arcade runs with lock-on aiming enabled ([Tab] toggles mid-run)", _auto_aim_chk))

	var sens_pack: Dictionary = _make_slider_row(25.0, 250.0, 5.0, func(val: float) -> void:
		var mult: float = val / 100.0
		if _sens_val_lbl != null:
			_sens_val_lbl.text = "%.2fx" % mult
		if _syncing_ui:
			return
		var s: Node = _settings()
		if s != null:
			s.mouse_sensitivity = mult
			s.save_settings()
			s.controls_changed.emit()
			s.settings_changed.emit()
	)
	_sens_slider = sens_pack["slider"] as HSlider
	_sens_val_lbl = sens_pack["label"] as Label
	controls_vbox.add_child(_make_setting_row("3D Camera Sensitivity", "Adjusts Right-Mouse-Drag camera orbit speed in Cairo Street", sens_pack["control"] as Control))

	_invert_y_chk = _make_toggle(func(on: bool) -> void:
		var s: Node = _settings()
		if s != null:
			s.invert_y = on
			s.save_settings()
			s.controls_changed.emit()
			s.settings_changed.emit()
	)
	controls_vbox.add_child(_make_setting_row("Invert 3D Camera Y-Axis", "Inverts vertical pitch when orbiting camera with Right Mouse", _invert_y_chk))

	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 10)
	var hdr_lbl := Label.new()
	hdr_lbl.text = "KEYBINDINGS  (Click a key, then press replacement key — Esc cancels)"
	hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_lbl.add_theme_color_override("font_color", Color("fbbf24"))
	hdr_lbl.add_theme_font_size_override("font_size", 13)
	hdr_row.add_child(hdr_lbl)

	var reset_ctrl_btn := Button.new()
	reset_ctrl_btn.text = "RESET CONTROLS"
	reset_ctrl_btn.custom_minimum_size = Vector2(150, 30)
	CyberTheme.style_pill_button(reset_ctrl_btn, Color("fb7185"), 12)
	reset_ctrl_btn.pressed.connect(func() -> void:
		var s: Node = _settings()
		if s != null:
			s.reset_controls_to_defaults(true)
			_play_sfx("ui_click", 1.0, -8.0)
			_sync_from_settings()
	)
	hdr_row.add_child(reset_ctrl_btn)
	controls_vbox.add_child(hdr_row)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 8)
	controls_vbox.add_child(grid)

	var sm: Node = _settings()
	var actions_list: Array = sm.REBINDABLE_ACTIONS if sm != null else []
	for entry: Variant in actions_list:
		if not (entry is Dictionary):
			continue
		var d := entry as Dictionary
		var action_name: String = str(d.get("action", ""))
		var label_text: String = str(d.get("label", action_name))

		var cell := HBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", 8)

		var lbl := Label.new()
		lbl.text = label_text
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", Color("e2e8f0"))
		cell.add_child(lbl)

		var key_btn := Button.new()
		key_btn.custom_minimum_size = Vector2(118, 32)
		CyberTheme.style_pill_button(key_btn, Color("22d3ee"), 12)
		var captured_action: String = action_name
		key_btn.pressed.connect(func() -> void: _begin_capture(captured_action))
		cell.add_child(key_btn)
		_keybind_buttons[action_name] = key_btn
		grid.add_child(cell)


func _build_accessibility_tab() -> void:
	_reduce_flashes_chk = _make_toggle(func(on: bool) -> void:
		var s: Node = _settings()
		if s != null:
			s.reduce_flashes = on
			s.accessibility_changed.emit()
			s.settings_changed.emit()
			s.save_settings()
	)
	access_vbox.add_child(_make_setting_row("Reduce Flashes & Horror Strobes", "Disables Main Menu CRT jump-flashes and high-intensity glitch bursts", _reduce_flashes_chk))

	var shake_pack: Dictionary = _make_slider_row(0.0, 100.0, 10.0, func(val: float) -> void:
		if _shake_val_lbl != null:
			_shake_val_lbl.text = "%d%%" % int(round(val))
		if _syncing_ui:
			return
		var s: Node = _settings()
		if s != null:
			s.screen_shake_scale = val / 100.0
			s.accessibility_changed.emit()
			s.settings_changed.emit()
			s.save_settings()
	)
	_shake_slider = shake_pack["slider"] as HSlider
	_shake_val_lbl = shake_pack["label"] as Label
	access_vbox.add_child(_make_setting_row("Screen Shake Intensity", "Scales camera impact shake inside Café Arcade (0% when Flashes Reduced)", shake_pack["control"] as Control))

	_relaxed_draft_chk = _make_toggle(func(on: bool) -> void:
		var s: Node = _settings()
		if s != null:
			s.relaxed_draft_timer = on
			s.accessibility_changed.emit()
			s.settings_changed.emit()
			s.save_settings()
	)
	access_vbox.add_child(_make_setting_row("Relaxed Wave Draft Timer", "Removes the 12s / 18s auto-pick countdown between Café Arcade waves", _relaxed_draft_chk))

	var lang_opt := OptionButton.new()
	lang_opt.add_item("English (EN)", 0)
	lang_opt.add_item("العربية (Arabic)", 1)
	lang_opt.custom_minimum_size = Vector2(240, 36)
	lang_opt.selected = 1 if Loc.is_ar() else 0
	lang_opt.item_selected.connect(func(idx: int) -> void:
		if _syncing_ui:
			return
		var s: Node = _settings()
		if s != null and s.has_method("set_language"):
			s.call("set_language", "ar" if idx == 1 else "en")
		else:
			Loc.set_lang("ar" if idx == 1 else "en")
	)
	access_vbox.add_child(_make_setting_row("Language / اللغة", "Switch UI, cutscenes & task list between English and Arabic", lang_opt))

	_instant_dialogue_chk = _make_toggle(func(on: bool) -> void:
		var s: Node = _settings()
		if s != null:
			s.instant_dialogue = on
			s.accessibility_changed.emit()
			s.settings_changed.emit()
			s.save_settings()
	)
	access_vbox.add_child(_make_setting_row("Instant Cutscene Text", "Shows dialogue lines immediately instead of typewriter reveal", _instant_dialogue_chk))

	_text_scale_opt = OptionButton.new()
	_text_scale_opt.add_item("100% (Standard)", 0)
	_text_scale_opt.add_item("115% (Large)", 1)
	_text_scale_opt.add_item("130% (Extra Large)", 2)
	_text_scale_opt.custom_minimum_size = Vector2(240, 36)
	_text_scale_opt.item_selected.connect(func(idx: int) -> void:
		if _syncing_ui:
			return
		var s: Node = _settings()
		if s != null:
			s.ui_text_scale_index = idx
			s.accessibility_changed.emit()
			s.settings_changed.emit()
			s.save_settings()
	)
	access_vbox.add_child(_make_setting_row("HUD & Cutscene Text Scale", "Enlarges dialogue and status bar text for readability", _text_scale_opt))


func _begin_capture(action_name: String) -> void:
	_capturing_action = action_name
	_play_sfx("ui_click", 1.15, -9.0)
	for act: String in _keybind_buttons.keys():
		var btn: Button = _keybind_buttons[act]
		if act == action_name:
			btn.text = "PRESS KEY..."
			CyberTheme.style_pill_button(btn, Color("fbbf24"), 12)
		else:
			CyberTheme.style_pill_button(btn, Color("22d3ee"), 12)


func _cancel_capture() -> void:
	_capturing_action = ""
	_play_sfx("ui_click", 0.85, -9.0)
	_sync_from_settings()


func _sync_from_settings() -> void:
	var sm: Node = _settings()
	if sm == null:
		return
	_syncing_ui = true

	if _window_mode_opt != null:
		_window_mode_opt.selected = clampi(int(sm.get("window_mode")), 0, 2)
	if _resolution_opt != null:
		_resolution_opt.selected = clampi(int(sm.get("resolution_index")), 0, _resolution_opt.item_count - 1)
		_resolution_opt.disabled = int(sm.get("window_mode")) != 0
	if _vsync_chk != null:
		_vsync_chk.button_pressed = bool(sm.get("vsync_enabled"))
	if _shadows_chk != null:
		_shadows_chk.button_pressed = bool(sm.get("shadows_enabled"))
	if _bloom_chk != null:
		_bloom_chk.button_pressed = bool(sm.get("bloom_enabled"))
	if _crt_chk != null:
		_crt_chk.button_pressed = bool(sm.get("crt_effects_enabled"))
	if _vignette_chk != null:
		_vignette_chk.button_pressed = bool(sm.get("vignette_enabled"))

	if _master_slider != null:
		var mv: float = float(sm.get("master_volume")) * 100.0
		_master_slider.value = mv
		_master_val_lbl.text = "%d%%" % int(round(mv))
	if _sfx_slider != null:
		var sv: float = float(sm.get("sfx_volume")) * 100.0
		_sfx_slider.value = sv
		_sfx_val_lbl.text = "%d%%" % int(round(sv))
	if _ui_slider != null:
		var uv: float = float(sm.get("ui_volume")) * 100.0
		_ui_slider.value = uv
		_ui_val_lbl.text = "%d%%" % int(round(uv))
	if _mute_chk != null:
		_mute_chk.button_pressed = bool(sm.get("muted"))

	if _auto_aim_chk != null:
		_auto_aim_chk.button_pressed = bool(sm.get("auto_aim_default"))
	if _sens_slider != null:
		var sens: float = float(sm.get("mouse_sensitivity"))
		_sens_slider.value = sens * 100.0
		_sens_val_lbl.text = "%.2fx" % sens
	if _invert_y_chk != null:
		_invert_y_chk.button_pressed = bool(sm.get("invert_y"))

	for act: String in _keybind_buttons.keys():
		var btn: Button = _keybind_buttons[act]
		if act != _capturing_action:
			btn.text = str(sm.get_action_key_label(act)).to_upper()
			CyberTheme.style_pill_button(btn, Color("22d3ee"), 12)

	if _reduce_flashes_chk != null:
		_reduce_flashes_chk.button_pressed = bool(sm.get("reduce_flashes"))
	if _shake_slider != null:
		var shk: float = float(sm.get("screen_shake_scale")) * 100.0
		_shake_slider.value = shk
		_shake_val_lbl.text = "%d%%" % int(round(shk))
	if _relaxed_draft_chk != null:
		_relaxed_draft_chk.button_pressed = bool(sm.get("relaxed_draft_timer"))
	if _instant_dialogue_chk != null:
		_instant_dialogue_chk.button_pressed = bool(sm.get("instant_dialogue"))
	if _text_scale_opt != null:
		_text_scale_opt.selected = clampi(int(sm.get("ui_text_scale_index")), 0, 2)

	_syncing_ui = false


func _make_setting_row(title_txt: String, desc_txt: String, right_ctrl: Control) -> PanelContainer:
	var row_panel := PanelContainer.new()
	var sb := CyberTheme.create_racing_panel_style(Color("334155"), 0.72, 0.0)
	sb.border_width_left = 3
	sb.set_content_margin_all(10)
	row_panel.add_theme_stylebox_override("panel", sb)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	row_panel.add_child(hbox)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.add_theme_constant_override("separation", 2)
	hbox.add_child(text_col)

	var lbl := Label.new()
	lbl.text = title_txt
	lbl.add_theme_color_override("font_color", Color("f8fafc"))
	lbl.add_theme_font_size_override("font_size", 14)
	text_col.add_child(lbl)

	var sub := Label.new()
	sub.text = desc_txt
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_color_override("font_color", Color("94a3b8"))
	sub.add_theme_font_size_override("font_size", 11)
	text_col.add_child(sub)

	right_ctrl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox.add_child(right_ctrl)
	return row_panel


func _make_toggle(on_toggled: Callable) -> CheckButton:
	var chk := CheckButton.new()
	chk.text = "ON / OFF"
	chk.custom_minimum_size = Vector2(130, 34)
	chk.toggled.connect(func(pressed: bool) -> void:
		chk.text = "ENABLED" if pressed else "DISABLED"
		if _syncing_ui:
			return
		_play_sfx("ui_click", 1.05 if pressed else 0.9, -9.0)
		on_toggled.call(pressed)
	)
	return chk


func _make_slider_row(min_val: float, max_val: float, step_val: float, on_changed: Callable) -> Dictionary:
	var hbox := HBoxContainer.new()
	hbox.custom_minimum_size = Vector2(260, 32)
	hbox.add_theme_constant_override("separation", 10)

	var slider := HSlider.new()
	slider.min_value = min_val
	slider.max_value = max_val
	slider.step = step_val
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox.add_child(slider)

	var val_lbl := Label.new()
	val_lbl.custom_minimum_size = Vector2(54, 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.add_theme_color_override("font_color", Color("22d3ee"))
	val_lbl.add_theme_font_size_override("font_size", 13)
	var mono: Font = CyberTheme.get_mono_font()
	if mono != null:
		val_lbl.add_theme_font_override("font", mono)
	hbox.add_child(val_lbl)

	slider.value_changed.connect(on_changed)
	return {"control": hbox, "slider": slider, "label": val_lbl}


func _on_reset_all_pressed() -> void:
	confirm_dialog.open(
		"Reset All Settings?",
		"Restore Graphics, Audio, Controls, and Accessibility options to factory defaults?",
		"Reset All"
	)


func _on_reset_all_confirmed() -> void:
	var sm: Node = _settings()
	if sm != null:
		sm.reset_to_defaults(true)
	_sync_from_settings()
	close_button.grab_focus()


func _settings() -> Node:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		return (ml as SceneTree).root.get_node_or_null("SettingsManager")
	return null


func _play_sfx(cue: String, pitch: float = 1.0, db: float = -8.0) -> void:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var sfx: Node = (ml as SceneTree).root.get_node_or_null("SfxSynth")
		if sfx != null:
			sfx.play(cue, pitch, db)
