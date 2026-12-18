class_name EndingsGallery
extends CanvasLayer
## 3x3 Salon Verdicts Album displaying all 9 alignment endings, unlock status, and unlock hints.

signal closed
signal album_reset

@onready var menu_root: Control = %MenuRoot
@onready var main_panel: PanelContainer = %MainPanel
@onready var title_label: Label = %TitleLabel
@onready var verdict_grid: GridContainer = %VerdictGrid
@onready var reset_album_button: Button = %ResetAlbumButton
@onready var close_button: Button = %CloseButton
@onready var confirm_dialog: ConfirmDialog = %ConfirmDialog


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	menu_root.theme = CyberTheme.get_theme()
	menu_root.visible = false
	main_panel.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("f59e0b"), 0.96, 0.0))

	var display_font: Font = CyberTheme.get_display_font()
	if display_font != null:
		title_label.add_theme_font_override("font", display_font)

	CyberTheme.style_racing_button(reset_album_button, Color("fb7185"), false, 14)
	CyberTheme.style_racing_button(close_button, Color("f59e0b"), true, 15)

	reset_album_button.pressed.connect(_on_reset_pressed)
	close_button.pressed.connect(close)
	confirm_dialog.confirmed.connect(_on_reset_confirmed)
	confirm_dialog.cancelled.connect(func() -> void: close_button.grab_focus())
	refresh()


func _input(event: InputEvent) -> void:
	if not menu_root.visible:
		return
	if confirm_dialog.visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func open() -> void:
	visible = true
	refresh()
	menu_root.visible = true
	_play_sfx("ui_click", 1.05, -8.0)
	close_button.grab_focus()


func close() -> void:
	confirm_dialog.visible = false
	menu_root.visible = false
	_play_sfx("ui_click", 0.9, -8.0)
	closed.emit()


func is_open() -> bool:
	return menu_root.visible


func refresh() -> void:
	for ch: Node in verdict_grid.get_children():
		ch.queue_free()

	var gs: Node = _game_state()
	var unlocked_list: Array = gs.unlocked_endings if gs != null else []
	var count: int = unlocked_list.size()
	title_label.text = "SALON VERDICTS // %d OF 9 UNLOCKED" % count
	reset_album_button.disabled = count <= 0

	var mono: Font = CyberTheme.get_mono_font()
	var meta_list: Array = gs.ENDING_ALBUM_META if gs != null else []
	for entry_v: Variant in meta_list:
		if not (entry_v is Dictionary):
			continue
		var meta := entry_v as Dictionary
		var key: String = str(meta.get("key", ""))
		var short_code: String = str(meta.get("short", "??"))
		var is_unlocked: bool = unlocked_list.has(key)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var accent: Color = Color("f59e0b") if is_unlocked else Color("334155")
		var sb := CyberTheme.create_racing_panel_style(accent, 0.90 if is_unlocked else 0.58, 0.0)
		sb.border_width_left = 6 if is_unlocked else 3
		sb.set_content_margin_all(10)
		card.add_theme_stylebox_override("panel", sb)

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 5)
		card.add_child(vbox)

		var top_row := HBoxContainer.new()
		vbox.add_child(top_row)

		var code_lbl := Label.new()
		code_lbl.text = "[%s] %s · %s" % [short_code, str(meta.get("order_label", "")), str(meta.get("moral_label", ""))]
		code_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		code_lbl.add_theme_color_override("font_color", Color("22d3ee") if is_unlocked else Color("64748b"))
		code_lbl.add_theme_font_size_override("font_size", 11)
		if mono != null:
			code_lbl.add_theme_font_override("font", mono)
		top_row.add_child(code_lbl)

		var badge_lbl := Label.new()
		badge_lbl.text = "UNLOCKED ✓" if is_unlocked else "LOCKED"
		badge_lbl.add_theme_color_override("font_color", Color("4ade80") if is_unlocked else Color("64748b"))
		badge_lbl.add_theme_font_size_override("font_size", 11)
		if mono != null:
			badge_lbl.add_theme_font_override("font", mono)
		top_row.add_child(badge_lbl)

		var title_lbl := Label.new()
		var t_en: String = str(meta.get("title", "UNKNOWN"))
		var t_ar: String = str(meta.get("title_ar", t_en))
		title_lbl.text = Loc.bi(t_en, t_ar) if is_unlocked else Loc.bi("??? // UNDISCOVERED", "؟؟؟ // نهاية سرية")
		title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title_lbl.add_theme_color_override("font_color", Color("fef08a") if is_unlocked else Color("94a3b8"))
		title_lbl.add_theme_font_size_override("font_size", 14)
		vbox.add_child(title_lbl)

		if is_unlocked:
			var art_p: String = str(meta.get("art", ""))
			if not art_p.is_empty() and ResourceLoader.exists(art_p):
				var thumb := TextureRect.new()
				thumb.custom_minimum_size = Vector2(0, 72)
				thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				thumb.texture = ResourceLoader.load(art_p) as Texture2D
				vbox.add_child(thumb)

		var hint_lbl := Label.new()
		hint_lbl.text = str(meta.get("hint", ""))
		hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		hint_lbl.add_theme_color_override("font_color", Color("cbd5e1") if is_unlocked else Color("64748b"))
		hint_lbl.add_theme_font_size_override("font_size", 12)
		vbox.add_child(hint_lbl)

		verdict_grid.add_child(card)


func _on_reset_pressed() -> void:
	confirm_dialog.open(
		"Reset Verdict Album?",
		"Clear all %d unlocked Salon Verdicts? This cannot be undone." % (_game_state().get_unlocked_ending_count() if _game_state() != null else 0),
		"Clear Album"
	)


func _on_reset_confirmed() -> void:
	var gs: Node = _game_state()
	if gs != null and gs.has_method("reset_unlocked_endings"):
		gs.reset_unlocked_endings()
	refresh()
	album_reset.emit()
	close_button.grab_focus()


func _game_state() -> Node:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		return (ml as SceneTree).root.get_node_or_null("GameState")
	return null


func _play_sfx(cue: String, pitch: float = 1.0, db: float = -8.0) -> void:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var sfx: Node = (ml as SceneTree).root.get_node_or_null("SfxSynth")
		if sfx != null:
			sfx.play(cue, pitch, db)
