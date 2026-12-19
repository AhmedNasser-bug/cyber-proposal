extends Control
## Dual-style Main Menu:
## Radiantly sunlit hand-painted Cairo morning illustration that creepily flashes
## into the lo-fi Bayer-dithered dark-fantasy CRT aesthetic for split-second bursts
## (respecting SettingsManager.reduce_flashes for photosensitivity).

const FLASH_PHRASES: Array[String] = [
	"CYBER PROPOSAL // FEED THE MACHINE",
	"ONE MORE WAVE // BABA IS WAITING",
	"BURN YOUR SUIT MONEY FOR POWER",
	"DON'T CHECK THE CLOCK // KEEP PLAYING",
]

@onready var sunlit_art: TextureRect = %SunlitArt
@onready var sunlit_card: PanelContainer = %SunlitCard
@onready var eyebrow_label: Label = %EyebrowLabel
@onready var title_label: Label = %TitleLabel
@onready var subtitle_label: Label = %SubtitleLabel
@onready var album_badge_label: Label = %AlbumBadgeLabel
@onready var play_button: Button = %PlayButton
@onready var cozy_button: Button = %CozyButton
@onready var how_to_play_button: Button = %HowToPlayButton
@onready var settings_button: Button = %SettingsButton
@onready var verdicts_button: Button = %VerdictsButton
@onready var exit_button: Button = %ExitButton
@onready var quick_mute_button: Button = %QuickMuteButton
@onready var quick_flash_button: Button = %QuickFlashButton
@onready var version_label: Label = %VersionLabel
@onready var horror_flash_layer: Control = %HorrorFlashLayer
@onready var horror_title_label: Label = %HorrorTitleLabel
@onready var horror_sub_label: Label = %HorrorSubLabel
@onready var how_to_play_menu: HowToPlayMenu = %HowToPlayMenu
@onready var settings_menu: SettingsMenu = %SettingsMenu
@onready var endings_gallery: EndingsGallery = %EndingsGallery
@onready var confirm_dialog: ConfirmDialog = %ConfirmDialog

var _time: float = 0.0
var _next_flash_in: float = 2.6
var _flash_remaining: float = 0.0
var _double_blink_queued: bool = false
var _capture_locked_flash: bool = false
var _sparkles: _SunlitSparkleOverlay = null


func _ready() -> void:
	CyberTheme.attach_vignette_layer(self, 0.36, 0.06, 2)
	_apply_racing_painterly_theme()
	_refresh_verdict_labels()

	_sparkles = _SunlitSparkleOverlay.new()
	_sparkles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sparkles.set_anchors_preset(Control.PRESET_FULL_RECT)
	sunlit_art.add_child(_sparkles)

	play_button.pressed.connect(_on_play_pressed)
	if play_button.get_parent() != null:
		var qs_btn := Button.new()
		qs_btn.name = "QuickStartButton"
		qs_btn.text = Loc.bi("SKIP INTRO -> CALL FARAH", "تخطي المقدمة -> كلم فرح")
		qs_btn.custom_minimum_size = Vector2(0, 32)
		CyberTheme.style_pill_button(qs_btn, Color("4ade80"), 11)
		qs_btn.pressed.connect(func() -> void:
			SfxSynth.play("ui_confirm")
			SceneRouter.go_to("phone_call")
		)
		play_button.get_parent().add_child(qs_btn)
		play_button.get_parent().move_child(qs_btn, play_button.get_index() + 1)
	cozy_button.pressed.connect(_on_cozy_pressed)
	how_to_play_button.pressed.connect(_on_how_to_play_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	verdicts_button.pressed.connect(_on_verdicts_pressed)
	exit_button.pressed.connect(_on_exit_pressed)
	quick_mute_button.pressed.connect(_on_quick_mute_pressed)
	quick_flash_button.pressed.connect(_on_quick_flash_pressed)

	confirm_dialog.confirmed.connect(_on_exit_confirmed)
	confirm_dialog.cancelled.connect(func() -> void: exit_button.grab_focus())
	how_to_play_menu.closed.connect(func() -> void: how_to_play_button.grab_focus())
	settings_menu.closed.connect(func() -> void: settings_button.grab_focus())
	endings_gallery.closed.connect(func() -> void: verdicts_button.grab_focus())
	endings_gallery.album_reset.connect(_refresh_verdict_labels)

	for btn: Button in [play_button, cozy_button, how_to_play_button, settings_button, verdicts_button, exit_button]:
		btn.mouse_entered.connect(_on_button_hover_flicker)
		btn.focus_entered.connect(_on_button_focus_sfx)

	var sm: Node = _settings()
	if sm != null:
		if sm.has_signal("audio_changed"):
			sm.audio_changed.connect(_sync_quick_toggles)
		if sm.has_signal("accessibility_changed"):
			sm.accessibility_changed.connect(_sync_quick_toggles)

	_sync_quick_toggles()
	horror_flash_layer.visible = false
	play_button.grab_focus()


func _exit_tree() -> void:
	var sm: Node = _settings()
	if sm != null:
		if sm.has_signal("audio_changed") and sm.audio_changed.is_connected(_sync_quick_toggles):
			sm.audio_changed.disconnect(_sync_quick_toggles)
		if sm.has_signal("accessibility_changed") and sm.accessibility_changed.is_connected(_sync_quick_toggles):
			sm.accessibility_changed.disconnect(_sync_quick_toggles)


func _unhandled_input(event: InputEvent) -> void:
	if settings_menu.is_open() or how_to_play_menu.is_open() or endings_gallery.is_open() or confirm_dialog.visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_exit_pressed()


var _quick_lang_btn: Button = null


func _apply_racing_painterly_theme() -> void:
	theme = CyberTheme.get_theme()
	var display_font: Font = CyberTheme.get_display_font()
	var mono_font: Font = CyberTheme.get_mono_font()
	if display_font != null:
		title_label.add_theme_font_override("font", display_font)
		horror_title_label.add_theme_font_override("font", display_font)
	if mono_font != null:
		eyebrow_label.add_theme_font_override("font", mono_font)
		album_badge_label.add_theme_font_override("font", mono_font)
		horror_sub_label.add_theme_font_override("font", mono_font)
		version_label.add_theme_font_override("font", mono_font)
	version_label.text = "v%s  ·  [F11] FULLSCREEN" % GameState.APP_VERSION

	sunlit_card.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("f59e0b"), 0.91, 0.0))

	eyebrow_label.add_theme_color_override("font_color", Color("22d3ee"))
	eyebrow_label.add_theme_font_size_override("font_size", 12)
	title_label.add_theme_color_override("font_color", Color("f8fafc"))
	subtitle_label.add_theme_color_override("font_color", Color("cbd5e1"))
	subtitle_label.add_theme_font_size_override("font_size", 13)
	album_badge_label.add_theme_color_override("font_color", Color("fbbf24"))
	album_badge_label.add_theme_font_size_override("font_size", 12)

	CyberTheme.style_racing_button(play_button, Color("f59e0b"), true, 17)
	CyberTheme.style_racing_button(cozy_button, Color("22d3ee"), false, 14)
	CyberTheme.style_racing_button(how_to_play_button, Color("38bdf8"), false, 14)
	CyberTheme.style_racing_button(settings_button, Color("a78bfa"), false, 14)
	CyberTheme.style_racing_button(verdicts_button, Color("fbbf24"), false, 14)
	CyberTheme.style_racing_button(exit_button, Color("fb7185"), false, 14)
	CyberTheme.style_pill_button(quick_mute_button, Color("22d3ee"), 11)
	CyberTheme.style_pill_button(quick_flash_button, Color("f59e0b"), 11)
	if _quick_lang_btn == null and quick_flash_button.get_parent() != null:
		_quick_lang_btn = Button.new()
		_quick_lang_btn.name = "QuickLangButton"
		_quick_lang_btn.focus_mode = Control.FOCUS_ALL
		_quick_lang_btn.custom_minimum_size = Vector2(78, 28)
		_quick_lang_btn.pressed.connect(func() -> void:
			var sm_l: Node = _settings()
			if sm_l != null and sm_l.has_method("set_language"):
				sm_l.call("set_language", "en" if Loc.is_ar() else "ar")
			else:
				Loc.toggle_lang()
			SfxSynth.play("ui_click", 1.15, -8.0)
			_apply_lang_labels()
		)
		quick_flash_button.get_parent().add_child(_quick_lang_btn)
	_apply_lang_labels()


func _apply_lang_labels() -> void:
	var ar: bool = Loc.is_ar()
	title_label.text = Loc.bi("CYBER PROPOSAL", "خطوبة السايبر")
	subtitle_label.text = Loc.bi("Earn EGP in the Cairo cyber café. Dress right. Face Farah's family.", "اجمع فلوس في السايبر، البس صح، وواجه أهل فرح!")
	play_button.text = Loc.bi("01 // START PROPOSAL", "01 // ابدأ الخطوبة")
	cozy_button.text = Loc.bi("02 // COZY ENDLESS ARCADE", "02 // أركيد رايق بلا وقت")
	how_to_play_button.text = Loc.bi("03 // HOW TO PLAY", "03 // طريقة اللعب")
	settings_button.text = Loc.bi("04 // SETTINGS", "04 // الإعدادات")
	exit_button.text = Loc.bi("06 // EXIT GAME", "06 // خروج")
	_refresh_verdict_labels()
	if _quick_lang_btn != null:
		_quick_lang_btn.text = Loc.bi("عربي", "EN")
		CyberTheme.style_pill_button(_quick_lang_btn, Color("22c55e") if ar else Color("38bdf8"), 11)


func _refresh_verdict_labels() -> void:
	var count: int = GameState.get_unlocked_ending_count()
	album_badge_label.text = Loc.bi("SALON VERDICTS // %d OF 9 UNLOCKED", "نهايات الصالون // %d من 9 مفتوحة") % count
	verdicts_button.text = Loc.bi("05 // SALON VERDICTS (%d / 9)", "05 // نهايات الصالون (%d / 9)") % count


func _sync_quick_toggles() -> void:
	quick_mute_button.text = "AUDIO: MUTED" if SfxSynth.muted else "AUDIO: ON"
	CyberTheme.style_pill_button(quick_mute_button, Color("fb7185") if SfxSynth.muted else Color("22d3ee"), 11)

	var reduced: bool = _is_reduce_flashes()
	quick_flash_button.text = "FLASHES: OFF" if reduced else "FLASHES: ON"
	CyberTheme.style_pill_button(quick_flash_button, Color("64748b") if reduced else Color("f59e0b"), 11)
	if reduced and not _capture_locked_flash:
		_flash_remaining = 0.0
		_double_blink_queued = false
		horror_flash_layer.visible = false
		horror_flash_layer.position = Vector2.ZERO
		sunlit_art.scale = Vector2.ONE


func _process(delta: float) -> void:
	_time += delta
	var reduced: bool = _is_reduce_flashes()
	if not _capture_locked_flash:
		sunlit_art.pivot_offset = sunlit_art.size * 0.5
		if reduced:
			sunlit_art.scale = Vector2.ONE
		else:
			var breathe: float = 1.015 + sin(_time * 0.45) * 0.012
			sunlit_art.scale = Vector2(breathe, breathe)

	if _sparkles != null:
		_sparkles.visible = not reduced
		if not reduced:
			_sparkles.advance(_time)

	if _capture_locked_flash or reduced:
		return

	if _flash_remaining > 0.0:
		_flash_remaining -= delta
		horror_flash_layer.position = Vector2(randf_range(-5.0, 5.0), randf_range(-2.0, 2.0))
		if _flash_remaining <= 0.0:
			horror_flash_layer.visible = false
			horror_flash_layer.position = Vector2.ZERO
			if _double_blink_queued:
				_double_blink_queued = false
				_next_flash_in = 0.07
			else:
				_next_flash_in = randf_range(2.8, 5.8)
	else:
		_next_flash_in -= delta
		if _next_flash_in <= 0.0:
			_trigger_split_second_flash(randf_range(0.09, 0.18), randf() < 0.36)


func _trigger_split_second_flash(duration: float, queue_double_blink: bool = false) -> void:
	if _is_reduce_flashes() or confirm_dialog.visible or settings_menu.is_open() or how_to_play_menu.is_open() or endings_gallery.is_open():
		return
	var phrase_idx: int = randi() % FLASH_PHRASES.size()
	horror_title_label.text = FLASH_PHRASES[phrase_idx]
	horror_flash_layer.visible = true
	_flash_remaining = duration
	_double_blink_queued = queue_double_blink
	SfxSynth.play("glitch_buzz", randf_range(0.9, 1.25), -11.0)


func _on_button_hover_flicker() -> void:
	SfxSynth.play("ui_click", 1.15, -12.0)
	if not _capture_locked_flash and not _is_reduce_flashes() and _flash_remaining <= 0.0 and randf() < 0.30:
		_trigger_split_second_flash(0.075, false)


func _on_button_focus_sfx() -> void:
	SfxSynth.play("ui_click", 1.05, -14.0)


## Helper used by automated verification & visual capture harnesses to freeze onto CRT flash state.
func set_horror_flash_state(active: bool) -> void:
	_capture_locked_flash = active
	horror_flash_layer.visible = active
	horror_flash_layer.position = Vector2.ZERO
	if active:
		horror_title_label.text = FLASH_PHRASES[0]


func _on_play_pressed() -> void:
	SfxSynth.play("ui_confirm")
	SceneRouter.go_to("intro_bento")


func _on_cozy_pressed() -> void:
	SfxSynth.play("ui_confirm")
	GameState.reset_run(GameState.Difficulty.COZY)
	SceneRouter.go_to("overworld_3d")


func _on_how_to_play_pressed() -> void:
	how_to_play_menu.open(0)


func _on_settings_pressed() -> void:
	settings_menu.open(0)


func _on_verdicts_pressed() -> void:
	endings_gallery.open()


func _on_quick_mute_pressed() -> void:
	SfxSynth.set_muted(not SfxSynth.muted)
	_sync_quick_toggles()
	if not SfxSynth.muted:
		SfxSynth.play("ui_click", 1.0, -7.0)


func _on_quick_flash_pressed() -> void:
	var sm: Node = _settings()
	if sm != null:
		sm.reduce_flashes = not bool(sm.get("reduce_flashes"))
		sm.accessibility_changed.emit()
		sm.settings_changed.emit()
		sm.save_settings()
	SfxSynth.play("ui_click", 1.0, -8.0)
	_sync_quick_toggles()


func _on_exit_pressed() -> void:
	confirm_dialog.open("Exit Game?", "Are you sure you want to close Cyber Proposal?", "Exit")


func _on_exit_confirmed() -> void:
	get_tree().quit()


func _is_reduce_flashes() -> bool:
	var sm: Node = _settings()
	if sm != null:
		return bool(sm.get("reduce_flashes"))
	return false


func _settings() -> Node:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		return (ml as SceneTree).root.get_node_or_null("SettingsManager")
	return null


class _SunlitSparkleOverlay extends Control:
	var _t: float = 0.0
	var _last_step: int = -1

	func advance(t: float) -> void:
		_t = t
		var step: int = int(floor(t * 24.0))
		if step != _last_step:
			_last_step = step
			queue_redraw()

	func _draw() -> void:
		if size.x <= 10.0:
			return
		for i: int in range(18):
			var fi: float = float(i)
			var px: float = fposmod(0.08 * size.x + fi * 71.0 + sin(_t * 0.4 + fi) * 26.0, size.x)
			var py: float = fposmod(0.14 * size.y + fi * 43.0 - _t * (10.0 + fmod(fi, 4.0) * 3.0), size.y)
			var pulse: float = 0.35 + 0.45 * absf(sin(_t * 1.4 + fi * 1.7))
			var col := Color(1.0, 0.96, 0.78, pulse * 0.65)
			var r: float = 2.0 + fmod(fi, 3.0)
			draw_line(Vector2(px - r * 2.0, py), Vector2(px + r * 2.0, py), col, 1.5)
			draw_line(Vector2(px, py - r * 2.0), Vector2(px, py + r * 2.0), col, 1.5)
