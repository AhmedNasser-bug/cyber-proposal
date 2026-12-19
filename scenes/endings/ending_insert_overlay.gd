class_name EndingInsertOverlay
extends Control
## Full-screen 3x3 Ending Grid Insertion Animation.
## Darkens undiscovered endings, lights up discovered ones, and flies the just-earned
## ending card cleanly into its exact (row, col) alignment slot with particles & fanfare.

signal finished

const ACCENTS: Dictionary[String, Color] = {
	"lawful_good": Color("facc15"),
	"lawful_neutral": Color("38bdf8"),
	"lawful_evil": Color("f97316"),
	"neutral_good": Color("34d399"),
	"neutral_neutral": Color("2dd4bf"),
	"neutral_evil": Color("fb7185"),
	"chaotic_good": Color("22d3ee"),
	"chaotic_neutral": Color("c084fc"),
	"chaotic_evil": Color("ef4444"),
	"secret_high": Color("d946ef"),
}

const ROW_LABELS_EN: Array[String] = ["LAWFUL\nFormal", "NEUTRAL\nCasual", "CHAOTIC\nWild"]
const ROW_LABELS_AR: Array[String] = ["ملتزم\nبدلة", "متوازن\nكاجوال", "فوضوي\nشبشب"]
const COL_LABELS_EN: Array[String] = ["GOOD  (>=70%)", "NEUTRAL  (35-69%)", "EVIL  (<35%)"]
const COL_LABELS_AR: Array[String] = ["كسبان (70%+)", "معقول (35-69%)", "مفلس (أقل من 35%)"]

var _target_key: String = "neutral_neutral"
var _is_new_unlock: bool = false
var _unlocked_before: Array[String] = []
var _unlocked_after: Array[String] = []
var _anim_done: bool = false
var _exiting: bool = false
var _has_built: bool = false
var _auto_continue_enabled: bool = false
var _auto_timer: float = 0.0
const AUTO_CONTINUE_DELAY: float = 4.2

var _grid_root: Control
var _cells: Dictionary[String, Panel] = {}
var _secret_slot_panel: Panel = null
var _cell_dim_overlays: Dictionary[String, ColorRect] = {}
var _cell_art_rects: Dictionary[String, TextureRect] = {}
var _cell_locks: Dictionary[String, Label] = {}
var _cell_titles: Dictionary[String, Label] = {}
var _flying_card: Panel
var _fx_layer: _BurstFxLayer
var _header_status_lbl: Label
var _main_title_lbl: Label
var _counter_lbl: Label
var _continue_btn: Button
var _play_again_btn: Button
var _skip_hint_lbl: Label
var _active_tween: Tween = null


func setup(target_key: String, unlocked_after: Array[String], is_new_unlock: bool) -> void:
	_target_key = target_key
	_is_new_unlock = is_new_unlock
	_unlocked_after = []
	for k: String in unlocked_after:
		if k != "secret_high" and not _unlocked_after.has(k):
			_unlocked_after.append(k)
	_unlocked_before = _unlocked_after.duplicate()
	if _is_new_unlock and _target_key != "secret_high":
		_unlocked_before.erase(_target_key)
	_build_ui()
	_has_built = true
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_start_insertion_sequence()


func _build_ui() -> void:
	for ch: Node in get_children():
		ch.queue_free()
	_cells.clear()
	_cell_dim_overlays.clear()
	_cell_art_rects.clear()
	_cell_locks.clear()
	_cell_titles.clear()

	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.025, 0.035, 0.065, 1.0)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

	# Click anywhere once settled (or during animation to snap-skip)
	var click_catcher := Control.new()
	click_catcher.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	click_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	click_catcher.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				if not _anim_done:
					snap_to_complete()
				else:
					_finish_and_go()
	)
	add_child(click_catcher)

	var accent: Color = ACCENTS.get(_target_key, Color("facc15"))
	var top_bar := ColorRect.new()
	top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 4.0
	top_bar.color = accent
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_bar)

	# Explicit anchored HEADER band (top 20..82) — impossible for footer/grid to collide!
	var hdr := HBoxContainer.new()
	hdr.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hdr.offset_left = 42.0
	hdr.offset_right = -42.0
	hdr.offset_top = 18.0
	hdr.offset_bottom = 82.0
	hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hdr)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_box.add_theme_constant_override("separation", 2)
	hdr.add_child(title_box)

	var rtl_dir: int = Control.TEXT_DIRECTION_RTL if Loc.is_ar() else Control.TEXT_DIRECTION_AUTO
	_header_status_lbl = Label.new()
	_header_status_lbl.text_direction = rtl_dir
	_header_status_lbl.text = Loc.bi("SALON VERDICT ARCHIVE // 3x3 ALIGNMENT MATRIX", "أرشيف نهايات الصالون // مصفوفة 3×3")
	_header_status_lbl.add_theme_font_size_override("font_size", 11)
	_header_status_lbl.add_theme_color_override("font_color", accent)
	var mono: Font = CyberTheme.get_mono_font()
	if mono != null:
		_header_status_lbl.add_theme_font_override("font", mono)
	title_box.add_child(_header_status_lbl)

	_main_title_lbl = Label.new()
	_main_title_lbl.text_direction = rtl_dir
	_main_title_lbl.text = Loc.bi("INSERTING YOUR ENDING...", "جاري تسجيل نهايتك...") if _is_new_unlock else Loc.bi("ENDING CONFIRMED", "تم تأكيد النهاية")
	_main_title_lbl.add_theme_font_size_override("font_size", 26)
	_main_title_lbl.add_theme_color_override("font_color", Color("f8fafc"))
	var disp: Font = CyberTheme.get_display_font()
	if disp != null:
		_main_title_lbl.add_theme_font_override("font", disp)
	title_box.add_child(_main_title_lbl)

	var count_pill := PanelContainer.new()
	count_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.06, 0.09, 0.16, 0.96)
	psb.border_color = accent
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(4)
	psb.content_margin_left = 18
	psb.content_margin_right = 18
	psb.content_margin_top = 8
	psb.content_margin_bottom = 8
	count_pill.add_theme_stylebox_override("panel", psb)
	hdr.add_child(count_pill)

	var show_secret_slot: bool = (_target_key == "secret_high") or GameState.secret_high_unlocked
	var secret_lit_before: bool = GameState.secret_high_unlocked and not (_target_key == "secret_high" and _is_new_unlock)
	_counter_lbl = Label.new()
	_counter_lbl.text = ("%d / 9  +  ★" % _unlocked_before.size()) if secret_lit_before else ("%d / 9" % _unlocked_before.size())
	_counter_lbl.add_theme_font_size_override("font_size", 24)
	_counter_lbl.add_theme_color_override("font_color", accent)
	if disp != null:
		_counter_lbl.add_theme_font_override("font", disp)
	_counter_lbl.pivot_offset = Vector2(36, 16)
	count_pill.add_child(_counter_lbl)

	# --- 3x3 GRID STAGE (explicit middle band: top 90 .. bottom -74) ---
	_grid_root = Control.new()
	_grid_root.name = "InsertGridRoot"
	_grid_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_grid_root.offset_left = 42.0
	_grid_root.offset_right = -42.0
	_grid_root.offset_top = 88.0
	_grid_root.offset_bottom = -74.0
	_grid_root.clip_contents = true
	_grid_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid_root.resized.connect(_layout_grid)
	add_child(_grid_root)

	# Column Headers
	for c: int in range(3):
		var clbl := Label.new()
		clbl.name = "ColHdr_%d" % c
		clbl.text = COL_LABELS_AR[c] if Loc.is_ar() else COL_LABELS_EN[c]
		clbl.text_direction = rtl_dir
		clbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		clbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		clbl.add_theme_font_size_override("font_size", 12)
		clbl.add_theme_color_override("font_color", Color("fde68a") if c == 0 else (Color("cbd5e1") if c == 1 else Color("fda4af")))
		if mono != null:
			clbl.add_theme_font_override("font", mono)
		clbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_grid_root.add_child(clbl)

	# Row Headers
	for r: int in range(3):
		var rlbl := Label.new()
		rlbl.name = "RowHdr_%d" % r
		rlbl.text = ROW_LABELS_AR[r] if Loc.is_ar() else ROW_LABELS_EN[r]
		rlbl.text_direction = rtl_dir
		rlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rlbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rlbl.add_theme_font_size_override("font_size", 12)
		rlbl.add_theme_color_override("font_color", Color("93c5fd") if r == 0 else (Color("cbd5e1") if r == 1 else Color("e879f9")))
		if disp != null:
			rlbl.add_theme_font_override("font", disp)
		rlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_grid_root.add_child(rlbl)

	# Build 9 locked Panel cells (no PanelContainer stretch blowouts!)
	var meta_list: Array = GameState.ENDING_ALBUM_META
	for idx: int in range(mini(9, meta_list.size())):
		var meta: Dictionary = meta_list[idx] as Dictionary
		var key: String = str(meta.get("key", ""))
		var cell_accent: Color = ACCENTS.get(key, Color("facc15"))
		var discovered_before: bool = _unlocked_before.has(key)
		var is_target: bool = key == _target_key

		var cell := Panel.new()
		cell.name = "Cell_%s" % key
		cell.clip_contents = true
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("0a0f1a")
		sb.border_color = cell_accent if discovered_before else Color("1f2937")
		sb.set_border_width_all(3 if discovered_before else 2)
		sb.set_corner_radius_all(5)
		cell.add_theme_stylebox_override("panel", sb)
		_grid_root.add_child(cell)
		_cells[key] = cell

		# Ending CG art (visible immediately if discovered_before, hidden behind dark veil otherwise!)
		var tex_rect := TextureRect.new()
		tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		tex_rect.offset_left = 2.0
		tex_rect.offset_top = 2.0
		tex_rect.offset_right = -2.0
		tex_rect.offset_bottom = -28.0
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var art_path: String = str(meta.get("art", ""))
		if not art_path.is_empty() and ResourceLoader.exists(art_path):
			tex_rect.texture = ResourceLoader.load(art_path) as Texture2D
		tex_rect.modulate = Color.WHITE if discovered_before else Color(0.14, 0.16, 0.22, 0.45)
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(tex_rect)
		_cell_art_rects[key] = tex_rect

		# Dark shroud overlay for undiscovered slots (makes contrast crystal clear!)
		var shroud := ColorRect.new()
		shroud.set_anchors_preset(Control.PRESET_FULL_RECT)
		shroud.color = Color(0.02, 0.03, 0.055, 0.86)
		shroud.visible = not discovered_before
		shroud.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(shroud)
		_cell_dim_overlays[key] = shroud

		# Lock / mystery icon on undiscovered cell
		var lock_lbl := Label.new()
		lock_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		lock_lbl.offset_bottom = -26.0
		lock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lock_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lock_lbl.text = ("[ %s ]\n?" % str(meta.get("short", "??"))) if not is_target else ("[ %s ]\n..." % str(meta.get("short", "??")))
		lock_lbl.add_theme_font_size_override("font_size", 18)
		lock_lbl.add_theme_color_override("font_color", Color(cell_accent.r, cell_accent.g, cell_accent.b, 0.72) if is_target else Color(0.38, 0.45, 0.56, 0.70))
		if mono != null:
			lock_lbl.add_theme_font_override("font", mono)
		lock_lbl.visible = not discovered_before
		lock_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(lock_lbl)
		_cell_locks[key] = lock_lbl

		# Short code badge top-left
		var badge := Label.new()
		badge.text = " %s " % str(meta.get("short", "??"))
		badge.position = Vector2(7, 6)
		badge.add_theme_font_size_override("font_size", 10)
		badge.add_theme_color_override("font_color", Color("090d16") if discovered_before else Color("64748b"))
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = cell_accent if discovered_before else Color("1e293b")
		bsb.set_corner_radius_all(2)
		bsb.content_margin_left = 4
		bsb.content_margin_right = 4
		bsb.content_margin_top = 1
		bsb.content_margin_bottom = 1
		badge.add_theme_stylebox_override("normal", bsb)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.name = "Badge"
		cell.add_child(badge)

		# Bottom caption strip
		var cap_bg := ColorRect.new()
		cap_bg.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		cap_bg.offset_top = -28.0
		cap_bg.color = Color(0.03, 0.05, 0.09, 0.96) if discovered_before else Color(0.04, 0.05, 0.08, 0.96)
		cap_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(cap_bg)

		var t_lbl := Label.new()
		t_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		t_lbl.offset_left = 8.0
		t_lbl.offset_right = -8.0
		t_lbl.offset_top = -26.0
		t_lbl.offset_bottom = -2.0
		t_lbl.text_direction = rtl_dir
		t_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		t_lbl.clip_text = true
		var title_txt: String = str(meta.get("title_ar" if Loc.is_ar() else "title", key))
		t_lbl.text = title_txt if discovered_before else Loc.bi("UNDISCOVERED", "غير مكتشفة")
		t_lbl.add_theme_font_size_override("font_size", 11)
		t_lbl.add_theme_color_override("font_color", Color("f8fafc") if discovered_before else Color("475569"))
		t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(t_lbl)
		_cell_titles[key] = t_lbl

	# --- FX Layer + Flying Card Overlay ---
	_fx_layer = _BurstFxLayer.new()
	_fx_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx_layer)

	_flying_card = _build_flying_card()
	_flying_card.visible = false
	add_child(_flying_card)

	# --- FOOTER (explicit bottom band: bottom -62 .. -16) ---
	var ftr := HBoxContainer.new()
	ftr.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	ftr.offset_left = 42.0
	ftr.offset_right = -42.0
	ftr.offset_top = -62.0
	ftr.offset_bottom = -16.0
	ftr.alignment = BoxContainer.ALIGNMENT_CENTER
	ftr.add_theme_constant_override("separation", 12)
	add_child(ftr)

	# --- Bonus SECRET slot card tucked cleanly on the left of the footer when discovered or inserting secret_high ---
	_secret_slot_panel = null
	if show_secret_slot:
		var s_meta: Dictionary = _find_meta("secret_high")
		var s_col: Color = ACCENTS["secret_high"]
		_secret_slot_panel = Panel.new()
		_secret_slot_panel.name = "Cell_secret_high"
		_secret_slot_panel.clip_contents = true
		_secret_slot_panel.custom_minimum_size = Vector2(216, 46)
		_secret_slot_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ssb := StyleBoxFlat.new()
		ssb.bg_color = Color(0.14, 0.04, 0.18, 0.96) if secret_lit_before else Color("0a0f1a")
		ssb.border_color = s_col if secret_lit_before else Color("4a1d5e")
		ssb.set_border_width_all(2)
		ssb.set_corner_radius_all(4)
		_secret_slot_panel.add_theme_stylebox_override("panel", ssb)

		var stex := TextureRect.new()
		stex.set_anchors_preset(Control.PRESET_LEFT_WIDE)
		stex.offset_right = 76.0
		stex.offset_left = 2.0
		stex.offset_top = 2.0
		stex.offset_bottom = -2.0
		stex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		stex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var sap: String = str(s_meta.get("art", ""))
		if not sap.is_empty() and ResourceLoader.exists(sap):
			stex.texture = ResourceLoader.load(sap) as Texture2D
		stex.modulate = Color.WHITE if secret_lit_before else Color(0.2, 0.12, 0.25, 0.45)
		stex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_secret_slot_panel.add_child(stex)
		_cell_art_rects["secret_high"] = stex

		var sdim := ColorRect.new()
		sdim.set_anchors_preset(Control.PRESET_FULL_RECT)
		sdim.color = Color(0.03, 0.01, 0.05, 0.85)
		sdim.visible = not secret_lit_before
		sdim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_secret_slot_panel.add_child(sdim)
		_cell_dim_overlays["secret_high"] = sdim

		var slbl := Label.new()
		slbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		slbl.offset_left = 84.0
		slbl.offset_right = -6.0
		slbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		slbl.text = ("★ " + str(s_meta.get("title_ar" if Loc.is_ar() else "title", "SECRET"))) if secret_lit_before else "★ SECRET ???"
		slbl.add_theme_font_size_override("font_size", 10)
		slbl.add_theme_color_override("font_color", s_col if secret_lit_before else Color("9333ea"))
		slbl.clip_text = true
		slbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_secret_slot_panel.add_child(slbl)
		_cell_titles["secret_high"] = slbl

		_cells["secret_high"] = _secret_slot_panel
		ftr.add_child(_secret_slot_panel)

	_skip_hint_lbl = Label.new()
	_skip_hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skip_hint_lbl.text_direction = rtl_dir
	_skip_hint_lbl.text = Loc.bi("Inserting ending into your 3x3 Salon Archive...", "جاري وضع النهاية في أرشيف 3×3...")
	_skip_hint_lbl.add_theme_font_size_override("font_size", 12)
	_skip_hint_lbl.add_theme_color_override("font_color", Color("94a3b8"))
	ftr.add_child(_skip_hint_lbl)

	_play_again_btn = Button.new()
	_play_again_btn.text = Loc.bi("Play Again", "العب تاني")
	_play_again_btn.custom_minimum_size = Vector2(150, 42)
	_play_again_btn.visible = false
	CyberTheme.style_racing_button(_play_again_btn, Color("22d3ee"), false, 14)
	_play_again_btn.pressed.connect(func() -> void:
		if _exiting:
			return
		_exiting = true
		SfxSynth.play("ui_confirm")
		SceneRouter.go_to("phone_call")
	)
	ftr.add_child(_play_again_btn)

	_continue_btn = Button.new()
	_continue_btn.text = Loc.bi("Main Menu >>", "القائمة الرئيسية >>")
	_continue_btn.custom_minimum_size = Vector2(210, 42)
	_continue_btn.visible = false
	CyberTheme.style_racing_button(_continue_btn, accent, true, 15)
	_continue_btn.pressed.connect(_finish_and_go)
	ftr.add_child(_continue_btn)

	_layout_grid()


func _build_flying_card() -> Panel:
	var meta: Dictionary = _find_meta(_target_key)
	var accent: Color = ACCENTS.get(_target_key, Color("facc15"))
	var card := Panel.new()
	card.clip_contents = true
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("080d18")
	sb.border_color = accent
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(6)
	sb.shadow_color = Color(accent.r, accent.g, accent.b, 0.55)
	sb.shadow_size = 18
	card.add_theme_stylebox_override("panel", sb)

	var tex := TextureRect.new()
	tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	tex.offset_left = 3.0
	tex.offset_top = 3.0
	tex.offset_right = -3.0
	tex.offset_bottom = -30.0
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var ap: String = str(meta.get("art", ""))
	if not ap.is_empty() and ResourceLoader.exists(ap):
		tex.texture = ResourceLoader.load(ap) as Texture2D
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(tex)

	var cap := ColorRect.new()
	cap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	cap.offset_top = -30.0
	cap.color = Color(0.03, 0.05, 0.09, 0.98)
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(cap)

	var lbl := Label.new()
	lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	lbl.offset_left = 8.0
	lbl.offset_right = -8.0
	lbl.offset_top = -28.0
	lbl.offset_bottom = -2.0
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.clip_text = true
	lbl.text = str(meta.get("title_ar" if Loc.is_ar() else "title", _target_key))
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", accent)
	var disp: Font = CyberTheme.get_display_font()
	if disp != null:
		lbl.add_theme_font_override("font", disp)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(lbl)

	return card


func _layout_grid() -> void:
	if _grid_root == null:
		return
	var sz: Vector2 = _grid_root.size
	if sz.x < 40.0 or sz.y < 40.0:
		sz = Vector2(1196.0, 540.0)
	var row_hdr_w: float = 112.0
	var col_hdr_h: float = 28.0
	var gap: float = 12.0
	var cell_w: float = (sz.x - row_hdr_w - gap * 3.0) / 3.0
	var cell_h: float = (sz.y - col_hdr_h - gap * 3.0) / 3.0

	for c: int in range(3):
		var cl: Label = _grid_root.get_node_or_null("ColHdr_%d" % c) as Label
		if cl != null:
			cl.position = Vector2(row_hdr_w + gap + float(c) * (cell_w + gap), 0.0)
			cl.size = Vector2(cell_w, col_hdr_h)
	for r: int in range(3):
		var rl: Label = _grid_root.get_node_or_null("RowHdr_%d" % r) as Label
		if rl != null:
			rl.position = Vector2(0.0, col_hdr_h + gap + float(r) * (cell_h + gap))
			rl.size = Vector2(row_hdr_w, cell_h)

	var meta_list: Array = GameState.ENDING_ALBUM_META
	for idx: int in range(mini(9, meta_list.size())):
		var key: String = str((meta_list[idx] as Dictionary).get("key", ""))
		var cell: Panel = _cells.get(key)
		if cell == null:
			continue
		var r: int = idx / 3
		var c: int = idx % 3
		cell.position = Vector2(row_hdr_w + gap + float(c) * (cell_w + gap), col_hdr_h + gap + float(r) * (cell_h + gap))
		cell.size = Vector2(cell_w, cell_h)
		cell.pivot_offset = cell.size * 0.5


func _start_insertion_sequence() -> void:
	_anim_done = false
	_auto_timer = 0.0
	# Force layout once so target cell global rect is exact
	_layout_grid()
	await get_tree().process_frame
	if not is_inside_tree() or _anim_done:
		return
	_layout_grid()

	var target_cell: Panel = _cells.get(_target_key)
	if target_cell == null or _is_reduce_flashes():
		snap_to_complete()
		return

	var target_global: Vector2 = target_cell.global_position
	var target_size: Vector2 = target_cell.size
	var vp_size: Vector2 = get_viewport_rect().size
	var start_size: Vector2 = target_size * 1.48
	var start_pos: Vector2 = (vp_size - start_size) * 0.5

	_flying_card.visible = true
	_flying_card.size = start_size
	_flying_card.position = start_pos
	_flying_card.pivot_offset = start_size * 0.5
	_flying_card.scale = Vector2(0.75, 0.75)
	_flying_card.modulate.a = 0.0
	SfxSynth.play("card_pick", 1.05, -6.0)

	_active_tween = create_tween()
	# Step 1: Pop card up prominently in center
	_active_tween.tween_property(_flying_card, "modulate:a", 1.0, 0.22)
	_active_tween.parallel().tween_property(_flying_card, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Step 2: Brief savor hold
	_active_tween.tween_interval(0.38)
	# Step 3: Swoop & resize smoothly straight into the exact 3x3 slot
	var local_target_pos: Vector2 = target_global - global_position
	_active_tween.tween_property(_flying_card, "position", local_target_pos, 0.52).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_active_tween.parallel().tween_property(_flying_card, "size", target_size, 0.52).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_active_tween.tween_callback(_on_card_slotted)


func _on_card_slotted() -> void:
	if _anim_done:
		return
	_anim_done = true
	_flying_card.visible = false
	_light_up_target_cell()

	var target_cell: Panel = _cells.get(_target_key)
	var accent: Color = ACCENTS.get(_target_key, Color("facc15"))
	if target_cell != null:
		target_cell.pivot_offset = target_cell.size * 0.5
		target_cell.scale = Vector2(1.12, 1.12)
		var pop := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pop.tween_property(target_cell, "scale", Vector2.ONE, 0.28)
		var center_pt: Vector2 = (target_cell.global_position - global_position) + target_cell.size * 0.5
		if _fx_layer != null:
			_fx_layer.trigger_burst(center_pt, accent, _is_new_unlock)

	_update_post_insert_ui()
	if _is_new_unlock:
		SfxSynth.play("victory", 1.0, -5.0)
	else:
		SfxSynth.play("ui_confirm", 1.1, -6.0)


func snap_to_complete() -> void:
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	_active_tween = null
	_anim_done = true
	if _flying_card != null:
		_flying_card.visible = false
	_light_up_target_cell()
	_update_post_insert_ui()


func _light_up_target_cell() -> void:
	var cell: Panel = _cells.get(_target_key)
	if cell == null:
		return
	var accent: Color = ACCENTS.get(_target_key, Color("facc15"))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("0a0f1a")
	sb.border_color = accent
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(5)
	sb.shadow_color = Color(accent.r, accent.g, accent.b, 0.65)
	sb.shadow_size = 14
	cell.add_theme_stylebox_override("panel", sb)

	var tex_rect: TextureRect = _cell_art_rects.get(_target_key)
	if tex_rect != null:
		tex_rect.modulate = Color.WHITE
	var shroud: ColorRect = _cell_dim_overlays.get(_target_key)
	if shroud != null:
		shroud.visible = false
	var lock_lbl: Label = _cell_locks.get(_target_key)
	if lock_lbl != null:
		lock_lbl.visible = false
	var badge: Label = cell.get_node_or_null("Badge") as Label
	if badge != null:
		badge.add_theme_color_override("font_color", Color("090d16"))
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = accent
		bsb.set_corner_radius_all(2)
		bsb.content_margin_left = 4
		bsb.content_margin_right = 4
		bsb.content_margin_top = 1
		bsb.content_margin_bottom = 1
		badge.add_theme_stylebox_override("normal", bsb)
	var meta: Dictionary = _find_meta(_target_key)
	var t_lbl: Label = _cell_titles.get(_target_key)
	if t_lbl != null:
		t_lbl.text = str(meta.get("title_ar" if Loc.is_ar() else "title", _target_key))
		t_lbl.add_theme_color_override("font_color", accent)


func _update_post_insert_ui() -> void:
	var has_secret: bool = (_target_key == "secret_high") or GameState.secret_high_unlocked
	_counter_lbl.text = ("%d / 9  +  ★" % _unlocked_after.size()) if has_secret else ("%d / 9" % _unlocked_after.size())
	if _target_key == "secret_high":
		var tw_s := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_counter_lbl.scale = Vector2(1.38, 1.38)
		tw_s.tween_property(_counter_lbl, "scale", Vector2.ONE, 0.28)
		_header_status_lbl.text = Loc.bi("★ SECRET ENDING UNLOCKED  //  ENTERED ON ALLEY BUZZ!", "★ نهاية سرية! دخلت البيت وانت شارب!")
		if _main_title_lbl != null:
			_main_title_lbl.text = Loc.bi("COOKED IN THE SALON", "مطبوخ في الصالون")
		_skip_hint_lbl.text = Loc.bi("Next time, wait for the alley cooldown before knocking on Farah's door!", "المرة الجاية استنى المفعول يروح قبل ما تخبط على باب فرح!")
	elif _is_new_unlock:
		var tw_c := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_counter_lbl.scale = Vector2(1.38, 1.38)
		tw_c.tween_property(_counter_lbl, "scale", Vector2.ONE, 0.28)
		_header_status_lbl.text = Loc.bi("NEW ENDING UNLOCKED  //  SAVED TO ARCHIVE", "تم فتح نهاية جديدة // اتحفظت في الأرشيف")
		if _main_title_lbl != null:
			var meta_u: Dictionary = _find_meta(_target_key)
			_main_title_lbl.text = str(meta_u.get("title_ar" if Loc.is_ar() else "title", _target_key))
		_skip_hint_lbl.text = Loc.bi("Darkened slots remain undiscovered — try different outfits & EGP!", "الخانة المظلمة لسه مكتشفتهاش — جرب لبس ومبلغ مختلفين!")
	else:
		_header_status_lbl.text = Loc.bi("VERDICT ALREADY DISCOVERED  //  %d OF 9", "نهاية مكتشفة مسبقاً // %d من 9") % _unlocked_after.size()
		if _main_title_lbl != null:
			var meta_r: Dictionary = _find_meta(_target_key)
			_main_title_lbl.text = str(meta_r.get("title_ar" if Loc.is_ar() else "title", _target_key))
		_skip_hint_lbl.text = Loc.bi("Click anywhere or press [Enter] to return to the Main Menu.", "اضغط في أي مكان أو [Enter] للرجوع للقائمة الرئيسية.")
	_continue_btn.visible = true
	_play_again_btn.visible = true
	_continue_btn.grab_focus()


func _process(delta: float) -> void:
	if _auto_continue_enabled and _anim_done and not _exiting and visible:
		_auto_timer += delta
		if _auto_timer >= AUTO_CONTINUE_DELAY:
			_finish_and_go()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _exiting:
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_SPACE or ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
				get_viewport().set_input_as_handled()
				if not _anim_done:
					snap_to_complete()
				else:
					_finish_and_go()


func _finish_and_go() -> void:
	if _exiting:
		return
	_exiting = true
	SfxSynth.play("ui_click", 1.0, -7.0)
	finished.emit()
	SceneRouter.go_to("main_menu")


func _find_meta(key: String) -> Dictionary:
	if key == "secret_high":
		return {
			"key": "secret_high",
			"short": "★",
			"order_label": "SECRET",
			"moral_label": "COOKED",
			"title": "COOKED IN THE SALON",
			"title_ar": "مطبوخ في الصالون",
			"art": "res://assets/art/endings/ending_secret_high.png",
		}
	for entry_v: Variant in GameState.ENDING_ALBUM_META:
		if entry_v is Dictionary and str((entry_v as Dictionary).get("key", "")) == key:
			return entry_v as Dictionary
	return {}


func _is_reduce_flashes() -> bool:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var sm: Node = (ml as SceneTree).root.get_node_or_null("SettingsManager")
		if sm != null:
			return bool(sm.get("reduce_flashes"))
	return false


class _BurstFxLayer extends Control:
	var _active: bool = false
	var _center: Vector2 = Vector2.ZERO
	var _accent: Color = Color("facc15")
	var _elapsed: float = 0.0
	var _particles: Array[Dictionary] = []

	func trigger_burst(center_pt: Vector2, col: Color, big: bool) -> void:
		_active = true
		_center = center_pt
		_accent = col
		_elapsed = 0.0
		_particles.clear()
		var n: int = 24 if big else 12
		for i: int in range(n):
			var ang: float = (TAU * float(i)) / float(n) + randf_range(-0.12, 0.12)
			var spd: float = randf_range(90.0, 290.0 if big else 180.0)
			_particles.append({
				"vel": Vector2(cos(ang), sin(ang)) * spd,
				"sz": randf_range(4.0, 9.0),
			})
		set_process(true)
		queue_redraw()

	func _process(delta: float) -> void:
		if not _active:
			set_process(false)
			return
		_elapsed += delta
		if _elapsed > 0.78:
			_active = false
			set_process(false)
		queue_redraw()

	func _draw() -> void:
		if not _active:
			return
		var t: float = clampf(_elapsed / 0.78, 0.0, 1.0)
		var ring_r: float = 36.0 + t * 210.0
		draw_arc(_center, ring_r, 0.0, TAU, 48, Color(_accent.r, _accent.g, _accent.b, (1.0 - t) * 0.72), 4.0 * (1.0 - t) + 1.0)
		for p: Dictionary in _particles:
			var vel: Vector2 = p["vel"] as Vector2
			var pos: Vector2 = _center + vel * _elapsed * (1.0 - 0.35 * t)
			var s: float = float(p["sz"]) * (1.0 - t * 0.65)
			var pts := PackedVector2Array([
				pos + Vector2(0, -s),
				pos + Vector2(s, 0),
				pos + Vector2(0, s),
				pos + Vector2(-s, 0),
			])
			draw_colored_polygon(pts, Color(_accent.r, _accent.g, _accent.b, 1.0 - t))
