extends Control
## Dual-style Main Menu:
## Radiantly sunlit hand-painted Cairo morning illustration that creepily flashes
## into the lo-fi Bayer-dithered dark-fantasy CRT aesthetic for split-second bursts.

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
@onready var exit_button: Button = %ExitButton
@onready var horror_flash_layer: Control = %HorrorFlashLayer
@onready var horror_title_label: Label = %HorrorTitleLabel
@onready var horror_sub_label: Label = %HorrorSubLabel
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
	album_badge_label.text = "SALON VERDICTS // %d OF 9 UNLOCKED" % GameState.get_unlocked_ending_count()

	_sparkles = _SunlitSparkleOverlay.new()
	_sparkles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sparkles.set_anchors_preset(Control.PRESET_FULL_RECT)
	sunlit_art.add_child(_sparkles)

	play_button.pressed.connect(_on_play_pressed)
	cozy_button.pressed.connect(_on_cozy_pressed)
	exit_button.pressed.connect(_on_exit_pressed)
	confirm_dialog.confirmed.connect(_on_exit_confirmed)

	for btn: Button in [play_button, cozy_button, exit_button]:
		btn.mouse_entered.connect(_on_button_hover_flicker)

	horror_flash_layer.visible = false
	play_button.grab_focus()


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

	# Consistent Racing Telemetry Sidebar over sunlit Cairo backdrop
	sunlit_card.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("f59e0b"), 0.91, 0.0))

	eyebrow_label.add_theme_color_override("font_color", Color("22d3ee"))
	eyebrow_label.add_theme_font_size_override("font_size", 12)
	title_label.add_theme_color_override("font_color", Color("f8fafc"))
	subtitle_label.add_theme_color_override("font_color", Color("cbd5e1"))
	subtitle_label.add_theme_font_size_override("font_size", 13)
	album_badge_label.add_theme_color_override("font_color", Color("fbbf24"))
	album_badge_label.add_theme_font_size_override("font_size", 13)

	CyberTheme.style_racing_button(play_button, Color("f59e0b"), true, 17)
	CyberTheme.style_racing_button(cozy_button, Color("22d3ee"), false, 15)
	CyberTheme.style_racing_button(exit_button, Color("fb7185"), false, 14)


func _process(delta: float) -> void:
	_time += delta
	# Gentle sunlit painterly breathing motion
	if not _capture_locked_flash:
		sunlit_art.pivot_offset = sunlit_art.size * 0.5
		var breathe: float = 1.015 + sin(_time * 0.45) * 0.012
		sunlit_art.scale = Vector2(breathe, breathe)

	if _sparkles != null:
		_sparkles.advance(_time)

	if _capture_locked_flash:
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
	if confirm_dialog.visible:
		return
	var phrase_idx: int = randi() % FLASH_PHRASES.size()
	horror_title_label.text = FLASH_PHRASES[phrase_idx]
	horror_flash_layer.visible = true
	_flash_remaining = duration
	_double_blink_queued = queue_double_blink
	SfxSynth.play("glitch_buzz", randf_range(0.9, 1.25), -11.0)


func _on_button_hover_flicker() -> void:
	SfxSynth.play("ui_click", 1.15, -12.0)
	if not _capture_locked_flash and _flash_remaining <= 0.0 and randf() < 0.30:
		_trigger_split_second_flash(0.075, false)


## Helper used by automated verification & visual capture harnesses to freeze onto CRT flash state.
func set_horror_flash_state(active: bool) -> void:
	_capture_locked_flash = active
	horror_flash_layer.visible = active
	horror_flash_layer.position = Vector2.ZERO
	if active:
		horror_title_label.text = FLASH_PHRASES[0]


func _on_play_pressed() -> void:
	SfxSynth.play("ui_confirm")
	SceneRouter.go_to("phone_call")


func _on_cozy_pressed() -> void:
	SfxSynth.play("ui_confirm")
	GameState.reset_run(GameState.Difficulty.COZY)
	SceneRouter.go_to("overworld_3d")


func _on_exit_pressed() -> void:
	confirm_dialog.open("Exit Game?", "Are you sure you want to close Cyber Proposal?", "Exit")


func _on_exit_confirmed() -> void:
	get_tree().quit()


class _SunlitSparkleOverlay extends Control:
	var _t: float = 0.0

	func advance(t: float) -> void:
		_t = t
		queue_redraw()

	func _draw() -> void:
		if size.x <= 10.0:
			return
		# Airy painterly sunbeam flecks drifting slowly in warm golden light
		for i: int in range(18):
			var fi: float = float(i)
			var px: float = fposmod(0.08 * size.x + fi * 71.0 + sin(_t * 0.4 + fi) * 26.0, size.x)
			var py: float = fposmod(0.14 * size.y + fi * 43.0 - _t * (10.0 + fmod(fi, 4.0) * 3.0), size.y)
			var pulse: float = 0.35 + 0.45 * absf(sin(_t * 1.4 + fi * 1.7))
			var col := Color(1.0, 0.96, 0.78, pulse * 0.65)
			var r: float = 2.0 + fmod(fi, 3.0)
			draw_line(Vector2(px - r * 2.0, py), Vector2(px + r * 2.0, py), col, 1.5)
			draw_line(Vector2(px, py - r * 2.0), Vector2(px, py + r * 2.0), col, 1.5)
