class_name CyberTheme
extends RefCounted
## Unified Motorsport / Racing-Game Telemetry UI Design System for Cyber Proposal.
## Zero generic rounded bubbles: sharp 0px bevels, slanted skew accents, crisp cyan/amber
## left-edge stripes, monospace telemetry, and screen-edge atmospheric vignette helper.

const VIGNETTE_SHADER_PATH: String = "res://assets/shaders/screen_vignette.gdshader"

const PORTRAIT_PATHS: Dictionary[int, String] = {
	0: "res://assets/art/portraits/portrait_youssef.png",
	1: "res://assets/art/portraits/portrait_farah.png",
	2: "res://assets/art/portraits/portrait_ammo_sayed.png",
	3: "res://assets/art/portraits/portrait_ammo_sayed.png",
	4: "res://assets/art/portraits/portrait_baba.png",
	5: "res://assets/art/portraits/portrait_mama.png",
}

static var _cached_theme: Theme = null
static var _cached_vignette_shader: Shader = null


static func get_theme() -> Theme:
	if _cached_theme != null:
		return _cached_theme

	var t := Theme.new()
	var body_font: Font = _load_font("res://assets/fonts/Cairo-Bold.ttf")
	var display_font: Font = _load_font("res://assets/fonts/ChakraPetch-Bold.ttf")
	if body_font != null:
		t.default_font = body_font
	t.default_font_size = 16

	var panel_sb: StyleBoxFlat = create_racing_panel_style(Color("22d3ee"), 0.94, 0.0)
	t.set_stylebox("panel", "PanelContainer", panel_sb)

	var btn_normal: StyleBoxFlat = _make_button_sb(Color(0.08, 0.11, 0.17, 0.95), Color("334155"), 5, -0.07)
	var btn_hover: StyleBoxFlat = _make_button_sb(Color(0.11, 0.20, 0.30, 0.98), Color("22d3ee"), 9, -0.07)
	var btn_pressed: StyleBoxFlat = _make_button_sb(Color(0.16, 0.28, 0.40, 1.0), Color("fbbf24"), 11, -0.07)
	var btn_disabled: StyleBoxFlat = _make_button_sb(Color(0.06, 0.07, 0.10, 0.65), Color("1e293b"), 3, -0.07)

	t.set_stylebox("normal", "Button", btn_normal)
	t.set_stylebox("hover", "Button", btn_hover)
	t.set_stylebox("focus", "Button", btn_hover)
	t.set_stylebox("pressed", "Button", btn_pressed)
	t.set_stylebox("disabled", "Button", btn_disabled)

	t.set_color("font_color", "Button", Color("e2e8f0"))
	t.set_color("font_hover_color", "Button", Color("ffffff"))
	t.set_color("font_focus_color", "Button", Color("ffffff"))
	t.set_color("font_pressed_color", "Button", Color("fef08a"))
	t.set_color("font_disabled_color", "Button", Color("64748b"))

	if display_font != null:
		t.set_font("font", "Button", display_font)

	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color("05070c")
	bar_bg.border_color = Color("334155")
	bar_bg.set_border_width_all(1)
	bar_bg.set_corner_radius_all(0)

	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color("22d3ee")
	bar_fill.set_corner_radius_all(0)

	t.set_stylebox("background", "ProgressBar", bar_bg)
	t.set_stylebox("fill", "ProgressBar", bar_fill)

	_cached_theme = t
	return _cached_theme


static func create_racing_panel_style(accent: Color = Color("22d3ee"), bg_alpha: float = 0.94, skew_x: float = 0.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.055, 0.072, 0.115, bg_alpha)
	sb.border_color = accent
	sb.border_width_left = 5
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(0)
	sb.skew = Vector2(skew_x, 0.0)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 4)
	return sb


static func style_racing_button(btn: Button, accent: Color = Color("22d3ee"), primary: bool = false, font_size: int = 16) -> void:
	var base_bg: Color = accent.darkened(0.76) if primary else Color(0.075, 0.10, 0.155, 0.96)
	var hov_bg: Color = accent.darkened(0.56)
	var prs_bg: Color = accent.darkened(0.40)

	var normal: StyleBoxFlat = _make_button_sb(base_bg, accent, 8 if primary else 5, -0.07)
	var hover: StyleBoxFlat = _make_button_sb(hov_bg, Color("ffffff").lerp(accent, 0.35), 11, -0.07)
	var pressed: StyleBoxFlat = _make_button_sb(prs_bg, Color("fbbf24"), 12, -0.07)
	var disabled: StyleBoxFlat = _make_button_sb(Color(0.05, 0.06, 0.09, 0.55), Color("334155"), 3, -0.07)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_color_override("font_color", Color("fef9c3") if primary else Color("f1f5f9"))
	btn.add_theme_color_override("font_hover_color", Color("ffffff"))
	btn.add_theme_color_override("font_focus_color", Color("ffffff"))
	btn.add_theme_font_size_override("font_size", font_size)
	var display_font: Font = get_display_font()
	if display_font != null:
		btn.add_theme_font_override("font", display_font)


static func attach_vignette_layer(parent: Node, intensity: float = 0.44, amber_warmth: float = 0.03, layer_idx: int = 8) -> CanvasLayer:
	var existing: Node = parent.get_node_or_null("ScreenVignetteLayer")
	if existing is CanvasLayer:
		return existing as CanvasLayer

	var layer := CanvasLayer.new()
	layer.name = "ScreenVignetteLayer"
	layer.layer = layer_idx
	parent.add_child(layer)

	var rect := ColorRect.new()
	rect.name = "VignetteRect"
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color.WHITE

	if _cached_vignette_shader == null and ResourceLoader.exists(VIGNETTE_SHADER_PATH):
		_cached_vignette_shader = ResourceLoader.load(VIGNETTE_SHADER_PATH) as Shader

	if _cached_vignette_shader != null:
		var mat := ShaderMaterial.new()
		mat.shader = _cached_vignette_shader
		mat.set_shader_parameter("intensity", intensity)
		mat.set_shader_parameter("amber_warmth", amber_warmth)
		rect.material = mat
	else:
		rect.color = Color(0.0, 0.0, 0.0, 0.0)

	layer.add_child(rect)
	return layer


static func get_portrait_texture(char_idx: int) -> Texture2D:
	var path: String = str(PORTRAIT_PATHS.get(char_idx, ""))
	if path != "" and ResourceLoader.exists(path):
		return ResourceLoader.load(path) as Texture2D
	return null


static func get_mono_font() -> Font:
	return _load_font("res://assets/fonts/JetBrainsMono-Medium.ttf")


static func get_display_font() -> Font:
	return _load_font("res://assets/fonts/ChakraPetch-Bold.ttf")


static func _make_button_sb(bg: Color, accent: Color, left_w: int, skew_x: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = accent
	sb.border_width_left = left_w
	sb.border_width_top = 1
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(0)
	sb.skew = Vector2(skew_x, 0.0)
	sb.set_content_margin_all(10)
	sb.content_margin_left = 18
	sb.content_margin_right = 16
	return sb


static func _load_font(path: String) -> Font:
	if ResourceLoader.exists(path):
		return ResourceLoader.load(path) as Font
	return null
