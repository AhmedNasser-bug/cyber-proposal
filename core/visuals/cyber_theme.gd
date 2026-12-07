class_name CyberTheme
extends RefCounted
## Programmatic sleek dark-obsidian / warm-amber / cobalt-trimmed Godot Theme.
## Loads open-licensed fonts if present under assets/fonts/ with safe fallback.

static var _cached_theme: Theme = null


static func get_theme() -> Theme:
	if _cached_theme != null:
		return _cached_theme

	var theme := Theme.new()

	var body_font: Font = _load_font("res://assets/fonts/Cairo-Bold.ttf")
	var display_font: Font = _load_font("res://assets/fonts/ChakraPetch-Bold.ttf")
	if body_font != null:
		theme.default_font = body_font
	elif display_font != null:
		theme.default_font = display_font
	theme.default_font_size = 17

	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.055, 0.085, 0.145, 0.92)
	panel_sb.border_color = Color(0.18, 0.45, 0.88, 0.65)
	panel_sb.set_border_width_all(2)
	panel_sb.set_corner_radius_all(12)
	panel_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.48)
	panel_sb.shadow_size = 10
	panel_sb.shadow_offset = Vector2(0, 4)
	theme.set_stylebox("panel", "PanelContainer", panel_sb)

	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = Color(0.09, 0.14, 0.24, 0.96)
	btn_normal.border_color = Color(0.22, 0.50, 0.95, 0.72)
	btn_normal.set_border_width_all(2)
	btn_normal.set_corner_radius_all(9)
	btn_normal.content_margin_left = 14.0
	btn_normal.content_margin_right = 14.0
	btn_normal.content_margin_top = 8.0
	btn_normal.content_margin_bottom = 8.0

	var btn_hover := btn_normal.duplicate() as StyleBoxFlat
	btn_hover.bg_color = Color(0.14, 0.23, 0.39, 0.98)
	btn_hover.border_color = Color("f59e0b")

	var btn_pressed := btn_normal.duplicate() as StyleBoxFlat
	btn_pressed.bg_color = Color(0.06, 0.10, 0.18, 1.0)
	btn_pressed.border_color = Color("14b8a6")

	var btn_disabled := btn_normal.duplicate() as StyleBoxFlat
	btn_disabled.bg_color = Color(0.08, 0.09, 0.12, 0.65)
	btn_disabled.border_color = Color(0.3, 0.35, 0.42, 0.35)

	theme.set_stylebox("normal", "Button", btn_normal)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("focus", "Button", btn_hover)
	theme.set_stylebox("pressed", "Button", btn_pressed)
	theme.set_stylebox("disabled", "Button", btn_disabled)

	theme.set_color("font_color", "Button", Color("f8fafc"))
	theme.set_color("font_hover_color", "Button", Color("fef3c7"))
	theme.set_color("font_focus_color", "Button", Color("fef3c7"))
	theme.set_color("font_pressed_color", "Button", Color("5eead4"))
	theme.set_color("font_disabled_color", "Button", Color("64748b"))
	theme.set_color("font_color", "Label", Color("f1f5f9"))

	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = Color(0.04, 0.06, 0.10, 0.9)
	pb_bg.border_color = Color(0.25, 0.34, 0.48, 0.6)
	pb_bg.set_border_width_all(1)
	pb_bg.set_corner_radius_all(6)

	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = Color("14b8a6")
	pb_fill.set_corner_radius_all(5)

	theme.set_stylebox("background", "ProgressBar", pb_bg)
	theme.set_stylebox("fill", "ProgressBar", pb_fill)

	_cached_theme = theme
	return _cached_theme


static func get_mono_font() -> Font:
	return _load_font("res://assets/fonts/JetBrainsMono-Medium.ttf")


static func get_display_font() -> Font:
	return _load_font("res://assets/fonts/ChakraPetch-Bold.ttf")


static func _load_font(path: String) -> Font:
	if ResourceLoader.exists(path):
		var loaded := ResourceLoader.load(path) as Font
		return loaded
	return null
