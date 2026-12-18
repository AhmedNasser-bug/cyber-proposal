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
static var _cached_fonts: Dictionary[String, Font] = {}


static func clear_cache() -> void:
	_cached_theme = null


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

	# TabContainer styling
	var tab_panel: StyleBoxFlat = create_racing_panel_style(Color("334155"), 0.96, 0.0)
	tab_panel.set_content_margin_all(14)
	var tab_sel: StyleBoxFlat = _make_button_sb(Color(0.11, 0.20, 0.30, 0.98), Color("22d3ee"), 6, 0.0)
	tab_sel.set_content_margin_all(8)
	tab_sel.content_margin_left = 14
	tab_sel.content_margin_right = 14
	var tab_unsel: StyleBoxFlat = _make_button_sb(Color(0.055, 0.075, 0.12, 0.90), Color("334155"), 3, 0.0)
	tab_unsel.set_content_margin_all(8)
	tab_unsel.content_margin_left = 14
	tab_unsel.content_margin_right = 14
	var tab_hov: StyleBoxFlat = _make_button_sb(Color(0.085, 0.14, 0.22, 0.96), Color("f59e0b"), 5, 0.0)
	tab_hov.set_content_margin_all(8)
	tab_hov.content_margin_left = 14
	tab_hov.content_margin_right = 14

	t.set_stylebox("panel", "TabContainer", tab_panel)
	t.set_stylebox("tab_selected", "TabContainer", tab_sel)
	t.set_stylebox("tab_unselected", "TabContainer", tab_unsel)
	t.set_stylebox("tab_hovered", "TabContainer", tab_hov)
	t.set_stylebox("tab_focus", "TabContainer", tab_sel)
	t.set_color("font_selected_color", "TabContainer", Color("ffffff"))
	t.set_color("font_unselected_color", "TabContainer", Color("94a3b8"))
	t.set_color("font_hovered_color", "TabContainer", Color("fef08a"))
	t.set_font_size("font_size", "TabContainer", 13)
	if display_font != null:
		t.set_font("font", "TabContainer", display_font)

	# HSlider styling
	var slider_track := StyleBoxFlat.new()
	slider_track.bg_color = Color("0f172a")
	slider_track.border_color = Color("334155")
	slider_track.set_border_width_all(1)
	slider_track.content_margin_top = 4
	slider_track.content_margin_bottom = 4
	var slider_fill := StyleBoxFlat.new()
	slider_fill.bg_color = Color("22d3ee")
	slider_fill.content_margin_top = 4
	slider_fill.content_margin_bottom = 4
	var slider_hi := StyleBoxFlat.new()
	slider_hi.bg_color = Color("fbbf24")
	slider_hi.content_margin_top = 4
	slider_hi.content_margin_bottom = 4
	t.set_stylebox("slider", "HSlider", slider_track)
	t.set_stylebox("grabber_area", "HSlider", slider_fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", slider_hi)

	# CheckButton & CheckBox styling
	for chk_type: String in ["CheckButton", "CheckBox"]:
		t.set_stylebox("normal", chk_type, _make_button_sb(Color(0.06, 0.085, 0.14, 0.90), Color("334155"), 4, 0.0))
		t.set_stylebox("hover", chk_type, _make_button_sb(Color(0.09, 0.16, 0.25, 0.96), Color("22d3ee"), 6, 0.0))
		t.set_stylebox("focus", chk_type, _make_button_sb(Color(0.09, 0.16, 0.25, 0.96), Color("22d3ee"), 6, 0.0))
		t.set_stylebox("pressed", chk_type, _make_button_sb(Color(0.11, 0.20, 0.30, 0.98), Color("f59e0b"), 6, 0.0))
		t.set_color("font_color", chk_type, Color("e2e8f0"))
		t.set_color("font_hover_color", chk_type, Color("ffffff"))
		t.set_color("font_pressed_color", chk_type, Color("fef08a"))

	# OptionButton & PopupMenu styling
	t.set_stylebox("normal", "OptionButton", _make_button_sb(Color(0.075, 0.10, 0.16, 0.95), Color("22d3ee"), 5, 0.0))
	t.set_stylebox("hover", "OptionButton", _make_button_sb(Color(0.11, 0.20, 0.30, 0.98), Color("fbbf24"), 7, 0.0))
	t.set_stylebox("focus", "OptionButton", _make_button_sb(Color(0.11, 0.20, 0.30, 0.98), Color("22d3ee"), 7, 0.0))
	var pop_panel: StyleBoxFlat = create_racing_panel_style(Color("22d3ee"), 0.98, 0.0)
	pop_panel.set_content_margin_all(6)
	var pop_hov := StyleBoxFlat.new()
	pop_hov.bg_color = Color(0.14, 0.26, 0.38, 1.0)
	t.set_stylebox("panel", "PopupMenu", pop_panel)
	t.set_stylebox("hover", "PopupMenu", pop_hov)
	t.set_color("font_color", "PopupMenu", Color("e2e8f0"))
	t.set_color("font_hover_color", "PopupMenu", Color("ffffff"))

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


static func style_pill_button(btn: Button, accent: Color = Color("22d3ee"), font_size: int = 12) -> void:
	var normal: StyleBoxFlat = _make_button_sb(Color(0.07, 0.095, 0.15, 0.94), accent, 4, 0.0)
	normal.set_content_margin_all(4)
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	var hover: StyleBoxFlat = _make_button_sb(accent.darkened(0.62), Color("ffffff").lerp(accent, 0.3), 6, 0.0)
	hover.set_content_margin_all(4)
	hover.content_margin_left = 10
	hover.content_margin_right = 10
	var pressed: StyleBoxFlat = _make_button_sb(accent.darkened(0.45), Color("fbbf24"), 6, 0.0)
	pressed.set_content_margin_all(4)
	pressed.content_margin_left = 10
	pressed.content_margin_right = 10

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_color_override("font_color", Color("e2e8f0"))
	btn.add_theme_color_override("font_hover_color", Color("ffffff"))
	btn.add_theme_color_override("font_focus_color", Color("ffffff"))
	btn.add_theme_font_size_override("font_size", font_size)
	var mono_font: Font = get_mono_font()
	if mono_font != null:
		btn.add_theme_font_override("font", mono_font)


static func attach_vignette_layer(parent: Node, intensity: float = 0.44, amber_warmth: float = 0.03, layer_idx: int = 8) -> CanvasLayer:
	var existing: Node = parent.get_node_or_null("ScreenVignetteLayer")
	if existing is CanvasLayer:
		return existing as CanvasLayer

	var layer := _VignetteLayer.new()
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
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var loc_n: Node = (ml as SceneTree).root.get_node_or_null("Loc")
		if loc_n != null and loc_n.has_method("is_ar") and bool(loc_n.call("is_ar")):
			return _load_font("res://assets/fonts/Cairo-Bold.ttf")
	return _load_font("res://assets/fonts/ChakraPetch-Bold.ttf")


static func get_arabic_font() -> Font:
	return _load_font("res://assets/fonts/Cairo-Bold.ttf")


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
	if _cached_fonts.has(path):
		return _cached_fonts[path]
	if ResourceLoader.exists(path):
		var loaded: Font = ResourceLoader.load(path) as Font
		if loaded is FontFile and path != "res://assets/fonts/Cairo-Bold.ttf" and ResourceLoader.exists("res://assets/fonts/Cairo-Bold.ttf"):
			var cairo_fb: Font = _load_font("res://assets/fonts/Cairo-Bold.ttf")
			if cairo_fb != null:
				var ff := loaded as FontFile
				if ff.fallbacks.is_empty():
					var fb_arr: Array[Font] = [cairo_fb]
					ff.fallbacks = fb_arr
		_cached_fonts[path] = loaded
		return loaded
	return null


class _VignetteLayer extends CanvasLayer:
	func _ready() -> void:
		_sync()
		var sm: Node = _settings()
		if sm != null and sm.has_signal("graphics_changed"):
			sm.graphics_changed.connect(_sync)

	func _exit_tree() -> void:
		var sm: Node = _settings()
		if sm != null and sm.has_signal("graphics_changed") and sm.graphics_changed.is_connected(_sync):
			sm.graphics_changed.disconnect(_sync)

	func _sync() -> void:
		var sm: Node = _settings()
		if sm != null:
			visible = bool(sm.get("vignette_enabled"))

	func _settings() -> Node:
		var ml: MainLoop = Engine.get_main_loop()
		if ml is SceneTree:
			return (ml as SceneTree).root.get_node_or_null("SettingsManager")
		return null
