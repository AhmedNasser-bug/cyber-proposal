extends Node
## Persistent user preferences singleton for Cyber Proposal.
## Manages Graphics, Audio, Controls (including keybind remapping), and Accessibility,
## saved to user://settings.cfg.

signal settings_changed
signal graphics_changed
signal audio_changed
signal accessibility_changed
signal controls_changed
signal language_changed(locale: String)

const SETTINGS_SAVE_PATH: String = "user://settings.cfg"

const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(960, 540),
]

const TEXT_SCALES: Array[float] = [1.0, 1.15, 1.30]

const REBINDABLE_ACTIONS: Array[Dictionary] = [
	{"action": "move_up", "label": "Move Up", "default_key": KEY_W},
	{"action": "move_down", "label": "Move Down / Drop", "default_key": KEY_S},
	{"action": "move_left", "label": "Move Left", "default_key": KEY_A},
	{"action": "move_right", "label": "Move Right", "default_key": KEY_D},
	{"action": "jump", "label": "Jump / Wall-Jump", "default_key": KEY_SPACE},
	{"action": "dash", "label": "Dash", "default_key": KEY_SHIFT},
	{"action": "interact", "label": "Interact (3D)", "default_key": KEY_E},
	{"action": "melee", "label": "Melee Attack", "default_key": KEY_J},
	{"action": "shoot", "label": "Heavy Signature / Weapon Fire", "default_key": KEY_K},
	{"action": "throwable", "label": "Weapon Throw / Void Bomb", "default_key": KEY_Q},
	{"action": "cash_out", "label": "Cash Out (Arcade)", "default_key": KEY_C},
	{"action": "pause", "label": "Pause Menu", "default_key": KEY_ESCAPE},
]

# Graphics
var window_mode: int = 0 # 0=Windowed, 1=Borderless, 2=Fullscreen
var resolution_index: int = 0
var vsync_enabled: bool = true
var shadows_enabled: bool = true
var bloom_enabled: bool = true
var crt_effects_enabled: bool = true
var vignette_enabled: bool = true

# Audio
var master_volume: float = 0.85
var sfx_volume: float = 0.90
var ui_volume: float = 0.85
var muted: bool = false

# Accessibility
var reduce_flashes: bool = false
var screen_shake_scale: float = 1.0
var relaxed_draft_timer: bool = false
var instant_dialogue: bool = false
var ui_text_scale_index: int = 0
var language: String = "en"

# Controls
var auto_aim_default: bool = true
var mouse_sensitivity: float = 1.0
var invert_y: bool = false
var keybinds: Dictionary[String, int] = {}

var _default_action_events: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_snapshot_default_inputs()
	load_settings()
	apply_all()


func _input(event: InputEvent) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			var toggle_fs: bool = (ke.keycode == KEY_F11) or (ke.keycode == KEY_ENTER and ke.alt_pressed)
			if toggle_fs:
				window_mode = 1 if window_mode == 0 else 0
				apply_graphics()
				save_settings()
				var ml: MainLoop = Engine.get_main_loop()
				if ml is SceneTree:
					var sfx: Node = (ml as SceneTree).root.get_node_or_null("SfxSynth")
					if sfx != null and sfx.has_method("play"):
						sfx.call("play", "ui_click", 1.1, -9.0)
				get_viewport().set_input_as_handled()


func toggle_fullscreen() -> void:
	window_mode = 1 if window_mode == 0 else 0
	apply_graphics()
	save_settings()


func set_language(code: String, save_now: bool = true) -> void:
	language = "ar" if code == "ar" else "en"
	_sync_loc_autoload()
	language_changed.emit(language)
	settings_changed.emit()
	if save_now:
		save_settings()


func _sync_loc_autoload() -> void:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var loc_n: Node = (ml as SceneTree).root.get_node_or_null("Loc")
		if loc_n != null and loc_n.has_method("set_lang"):
			loc_n.call("set_lang", language)


func _snapshot_default_inputs() -> void:
	_default_action_events.clear()
	for entry: Dictionary in REBINDABLE_ACTIONS:
		var action_name: String = str(entry["action"])
		var saved: Array[InputEvent] = []
		if InputMap.has_action(action_name):
			for ev: InputEvent in InputMap.action_get_events(action_name):
				saved.append(ev.duplicate())
		_default_action_events[action_name] = saved
		keybinds[action_name] = int(entry["default_key"])


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_SAVE_PATH) != OK:
		return

	window_mode = clampi(int(cfg.get_value("graphics", "window_mode", 0)), 0, 2)
	resolution_index = clampi(int(cfg.get_value("graphics", "resolution_index", 0)), 0, RESOLUTIONS.size() - 1)
	vsync_enabled = bool(cfg.get_value("graphics", "vsync_enabled", true))
	shadows_enabled = bool(cfg.get_value("graphics", "shadows_enabled", true))
	bloom_enabled = bool(cfg.get_value("graphics", "bloom_enabled", true))
	crt_effects_enabled = bool(cfg.get_value("graphics", "crt_effects_enabled", true))
	vignette_enabled = bool(cfg.get_value("graphics", "vignette_enabled", true))

	master_volume = clampf(float(cfg.get_value("audio", "master_volume", 0.85)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", 0.90)), 0.0, 1.0)
	ui_volume = clampf(float(cfg.get_value("audio", "ui_volume", 0.85)), 0.0, 1.0)
	muted = bool(cfg.get_value("audio", "muted", false))

	reduce_flashes = bool(cfg.get_value("accessibility", "reduce_flashes", false))
	screen_shake_scale = clampf(float(cfg.get_value("accessibility", "screen_shake_scale", 1.0)), 0.0, 1.0)
	relaxed_draft_timer = bool(cfg.get_value("accessibility", "relaxed_draft_timer", false))
	instant_dialogue = bool(cfg.get_value("accessibility", "instant_dialogue", false))
	ui_text_scale_index = clampi(int(cfg.get_value("accessibility", "ui_text_scale_index", 0)), 0, TEXT_SCALES.size() - 1)
	language = "ar" if str(cfg.get_value("accessibility", "language", "en")) == "ar" else "en"

	auto_aim_default = bool(cfg.get_value("controls", "auto_aim_default", true))
	mouse_sensitivity = clampf(float(cfg.get_value("controls", "mouse_sensitivity", 1.0)), 0.25, 2.5)
	invert_y = bool(cfg.get_value("controls", "invert_y", false))

	for entry: Dictionary in REBINDABLE_ACTIONS:
		var action_name: String = str(entry["action"])
		var def_key: int = int(entry["default_key"])
		var loaded_key: int = int(cfg.get_value("keybinds", action_name, def_key))
		if loaded_key > 0:
			keybinds[action_name] = loaded_key


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("graphics", "window_mode", window_mode)
	cfg.set_value("graphics", "resolution_index", resolution_index)
	cfg.set_value("graphics", "vsync_enabled", vsync_enabled)
	cfg.set_value("graphics", "shadows_enabled", shadows_enabled)
	cfg.set_value("graphics", "bloom_enabled", bloom_enabled)
	cfg.set_value("graphics", "crt_effects_enabled", crt_effects_enabled)
	cfg.set_value("graphics", "vignette_enabled", vignette_enabled)

	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("audio", "ui_volume", ui_volume)
	cfg.set_value("audio", "muted", muted)

	cfg.set_value("accessibility", "reduce_flashes", reduce_flashes)
	cfg.set_value("accessibility", "screen_shake_scale", screen_shake_scale)
	cfg.set_value("accessibility", "relaxed_draft_timer", relaxed_draft_timer)
	cfg.set_value("accessibility", "instant_dialogue", instant_dialogue)
	cfg.set_value("accessibility", "ui_text_scale_index", ui_text_scale_index)
	cfg.set_value("accessibility", "language", language)

	cfg.set_value("controls", "auto_aim_default", auto_aim_default)
	cfg.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value("controls", "invert_y", invert_y)

	for action_name: String in keybinds.keys():
		cfg.set_value("keybinds", action_name, int(keybinds[action_name]))

	cfg.save(SETTINGS_SAVE_PATH)


func reset_to_defaults(save_now: bool = true) -> void:
	window_mode = 0
	resolution_index = 0
	vsync_enabled = true
	shadows_enabled = true
	bloom_enabled = true
	crt_effects_enabled = true
	vignette_enabled = true

	master_volume = 0.85
	sfx_volume = 0.90
	ui_volume = 0.85
	muted = false

	reduce_flashes = false
	screen_shake_scale = 1.0
	relaxed_draft_timer = false
	instant_dialogue = false
	ui_text_scale_index = 0
	language = "en"

	reset_controls_to_defaults(false)
	apply_all()
	if save_now:
		save_settings()


func reset_controls_to_defaults(save_now: bool = true) -> void:
	auto_aim_default = true
	mouse_sensitivity = 1.0
	invert_y = false
	for entry: Dictionary in REBINDABLE_ACTIONS:
		var action_name: String = str(entry["action"])
		keybinds[action_name] = int(entry["default_key"])
	apply_controls()
	if save_now:
		save_settings()


func apply_all() -> void:
	_sync_loc_autoload()
	apply_graphics()
	apply_audio()
	apply_controls()
	language_changed.emit(language)
	accessibility_changed.emit()
	settings_changed.emit()


func apply_graphics() -> void:
	if DisplayServer.get_name() != "headless":
		match window_mode:
			1:
				DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
			2:
				DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
			_:
				DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				var res: Vector2i = RESOLUTIONS[clampi(resolution_index, 0, RESOLUTIONS.size() - 1)]
				DisplayServer.window_set_size(res)
		DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED
		)
	graphics_changed.emit()
	settings_changed.emit()


func apply_audio() -> void:
	var bus_idx: int = AudioServer.get_bus_index(&"Master")
	if bus_idx >= 0:
		var vol_db: float = linear_to_db(maxf(0.001, master_volume))
		AudioServer.set_bus_volume_db(bus_idx, vol_db)
		AudioServer.set_bus_mute(bus_idx, muted or master_volume <= 0.001)

	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var sfx: Node = (ml as SceneTree).root.get_node_or_null("SfxSynth")
		if sfx != null:
			sfx.muted = muted
			if sfx.has_method("refresh_audio_settings"):
				sfx.call("refresh_audio_settings")

	audio_changed.emit()
	settings_changed.emit()


func apply_controls() -> void:
	for entry: Dictionary in REBINDABLE_ACTIONS:
		var action_name: String = str(entry["action"])
		var def_key: int = int(entry["default_key"])
		var target_key: int = int(keybinds.get(action_name, def_key))
		_apply_action_key(action_name, target_key)
	controls_changed.emit()
	settings_changed.emit()


func rebind_action(action_name: String, physical_keycode: int) -> void:
	if not InputMap.has_action(action_name) or physical_keycode <= 0:
		return
	keybinds[action_name] = physical_keycode
	_apply_action_key(action_name, physical_keycode)
	save_settings()
	controls_changed.emit()
	settings_changed.emit()


func _apply_action_key(action_name: String, physical_keycode: int) -> void:
	if not InputMap.has_action(action_name):
		return
	var base_events: Array = _default_action_events.get(action_name, [])
	InputMap.action_erase_events(action_name)

	var primary_ev := InputEventKey.new()
	primary_ev.physical_keycode = physical_keycode as Key
	InputMap.action_add_event(action_name, primary_ev)

	var default_key: int = _get_default_key_for(action_name)
	for ev_v: Variant in base_events:
		if not (ev_v is InputEvent):
			continue
		var ev: InputEvent = ev_v as InputEvent
		if ev is InputEventKey:
			var kev := ev as InputEventKey
			var code: int = int(kev.physical_keycode) if int(kev.physical_keycode) != 0 else int(kev.keycode)
			# Replace the primary default key, keep secondary keys (arrows, L) if they don't collide.
			if code == default_key or code == physical_keycode:
				continue
		InputMap.action_add_event(action_name, ev.duplicate())


func _get_default_key_for(action_name: String) -> int:
	for entry: Dictionary in REBINDABLE_ACTIONS:
		if str(entry["action"]) == action_name:
			return int(entry["default_key"])
	return 0


func get_action_key_label(action_name: String) -> String:
	if InputMap.has_action(action_name):
		for ev: InputEvent in InputMap.action_get_events(action_name):
			if ev is InputEventKey:
				var kev := ev as InputEventKey
				var code: Key = kev.physical_keycode if kev.physical_keycode != KEY_NONE else kev.keycode
				if code != KEY_NONE:
					return _format_key_label(code)
	var stored: int = int(keybinds.get(action_name, _get_default_key_for(action_name)))
	if stored > 0:
		return _format_key_label(stored as Key)
	return "?"


func _format_key_label(code: Key) -> String:
	match code:
		KEY_ESCAPE:
			return "Esc"
		KEY_SPACE:
			return "Space"
		KEY_SHIFT:
			return "Shift"
		KEY_CTRL:
			return "Ctrl"
		KEY_ALT:
			return "Alt"
		KEY_TAB:
			return "Tab"
		KEY_ENTER, KEY_KP_ENTER:
			return "Enter"
		_:
			var s: String = OS.get_keycode_string(code)
			return s if not s.is_empty() else "Key%d" % int(code)


func get_effective_shake_scale() -> float:
	if reduce_flashes:
		return 0.0
	return clampf(screen_shake_scale, 0.0, 1.0)


func get_ui_text_scale() -> float:
	return TEXT_SCALES[clampi(ui_text_scale_index, 0, TEXT_SCALES.size() - 1)]
