extends Node2D
## Outfit Hunt: Sherlock Holmes-inspired hidden-object proposal shop.
## SCAMPER Lens: Put to other use | HCI Principle: Recognition over recall.
## Match silhouettes on the right panel to hidden clothing & sweets inside El-Anaqa Boutique!

const ITEM_PLACEMENTS: Dictionary[String, Vector2] = {
	"formal_suit": Vector2(180, 276),
	"casual_blazer": Vector2(246, 276),
	"wild_jersey": Vector2(314, 276),
	"formal_tie": Vector2(500, 224),
	"casual_jeans": Vector2(215, 114),
	"wild_shorts": Vector2(342, 114),
	"formal_shoes": Vector2(178, 466),
	"casual_sneakers": Vector2(312, 466),
	"wild_shibshib": Vector2(424, 468),
	"sweets_box": Vector2(724, 336),
}

const DECOY_PROPS: Array[Dictionary] = [
	{"pos": Vector2(598, 128), "label": "Dusty PS2 Controller", "color": Color("64748b"), "kind": 0},
	{"pos": Vector2(772, 342), "label": "Brass Shai Teapot", "color": Color("d97706"), "kind": 1},
	{"pos": Vector2(675, 128), "label": "Retro Tarboosh Hat", "color": Color("991b1b"), "kind": 2},
	{"pos": Vector2(760, 128), "label": "90s Amr Diab Cassette", "color": Color("0284c7"), "kind": 3},
	{"pos": Vector2(276, 118), "label": "Neon Shades", "color": Color("ec4899"), "kind": 4},
	{"pos": Vector2(508, 472), "label": "Al-Ahly Leather Football", "color": Color("e2e8f0"), "kind": 5},
	{"pos": Vector2(650, 342), "label": "Vintage Rotary Phone", "color": Color("ca8a04"), "kind": 6},
	{"pos": Vector2(540, 130), "label": "Wooden Gift Hatbox", "color": Color("b45309"), "kind": 7},
	{"pos": Vector2(382, 278), "label": "Folded Linen Stack", "color": Color("475569"), "kind": 8},
	{"pos": Vector2(245, 470), "label": "Spare Heel Polishing Kit", "color": Color("78350f"), "kind": 9},
]

const ADEL_QUIPS: Dictionary[String, String] = {
	"formal_suit": "Ammo Adel: \"Wallahi Navy Suit! Instant Baba approval, ya basha!\"",
	"formal_tie": "Ammo Adel: \"Silk Burgundy! Tied like an engineer on payday!\"",
	"formal_shoes": "Ammo Adel: \"Polished Oxfords — Mama checks your shoes first, smart choice!\"",
	"casual_blazer": "Ammo Adel: \"Linen Blazer! Respectful, breezy, pure Zamalek energy!\"",
	"casual_jeans": "Ammo Adel: \"Clean dark denim — zero tears, Baba won't blink!\"",
	"casual_sneakers": "Ammo Adel: \"Crisp white kicks! Smooth smart-casual flex!\"",
	"wild_jersey": "Ammo Adel: \"An Ahly jersey to propose?! Brave man, Youssef!\"",
	"wild_shorts": "Ammo Adel: \"Cargo shorts?! Are you proposing in Sahel or Nasr City?!\"",
	"wild_shibshib": "Ammo Adel: \"Plastic shibshib?! Ya ibni hide your toes behind the rug!\"",
	"sweets_box": "Ammo Adel: \"El-Abd Gateau & Oriental Sweets! Red ribbon and all — genius!\"",
}

@onready var shop_ui: Control = %ShopUI
@onready var scene_canvas: Control = %SceneCanvas
@onready var item_list: VBoxContainer = %ItemList
@onready var hero_preview: PortraitRig = %HeroPreview
@onready var style_badge: Label = %StyleBadge
@onready var hint_button: Button = %HintButton
@onready var checkout_button: Button = %CheckoutButton
@onready var back_button: Button = %BackButton
@onready var confirm_dialog: ConfirmDialog = %ConfirmDialog
@onready var cutscene_box: CutsceneBox = %CutsceneBox
@onready var shared_hud: SharedHUD = $SharedHUD

var _panel_rows: Dictionary[String, Dictionary] = {}
var _scene_buttons: Dictionary[String, Button] = {}
var _hint_cooldown: float = 0.0
var _hint_target_id: String = ""
var _hint_ring_timer: float = 0.0
var _popup_label: Label = null
var _hint_drawer: _HintRingDrawer = null


func _ready() -> void:
	shop_ui.theme = CyberTheme.get_theme()
	CyberTheme.attach_vignette_layer(self, 0.42, 0.05, 4)
	var rp: PanelContainer = shop_ui.get_node_or_null("RightPanel") as PanelContainer
	if rp != null:
		rp.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("22d3ee"), 0.94, 0.0))
	var hb: PanelContainer = shop_ui.get_node_or_null("%HeaderBanner") as PanelContainer
	if hb != null:
		hb.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("f59e0b"), 0.92, 0.0))
	var pf: PanelContainer = shop_ui.get_node_or_null("%PreviewFrame") as PanelContainer
	if pf != null:
		pf.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("22d3ee"), 0.96, 0.0))
	CyberTheme.style_racing_button(hint_button, Color("f59e0b"), false, 14)
	CyberTheme.style_racing_button(back_button, Color("64748b"), false, 14)
	CyberTheme.style_racing_button(checkout_button, Color("22c55e"), true, 16)
	GameState.current_zone_label = "El-Anaqa Boutique · Outfit Hunt"
	shared_hud.refresh_all()
	shared_hud.set_minigame_timer_visible(false)

	_hint_drawer = _HintRingDrawer.new(self)
	_hint_drawer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_drawer.set_anchors_preset(Control.PRESET_FULL_RECT)
	scene_canvas.add_child(_hint_drawer)

	var quip_bar := PanelContainer.new()
	quip_bar.position = Vector2(14, 586)
	quip_bar.custom_minimum_size = Vector2(832, 42)
	quip_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var qb_sb: StyleBoxFlat = CyberTheme.create_racing_panel_style(Color("f59e0b"), 0.90, 0.0)
	qb_sb.set_content_margin_all(8)
	quip_bar.add_theme_stylebox_override("panel", qb_sb)
	scene_canvas.add_child(quip_bar)

	_popup_label = Label.new()
	_popup_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_popup_label.add_theme_font_size_override("font_size", 14)
	_popup_label.add_theme_color_override("font_color", Color("fef08a"))
	_popup_label.text = "Ammo Adel: \"Welcome! Spot a silhouette on the right to see your look update live!\""
	quip_bar.add_child(_popup_label)

	_spawn_scene_objects()
	_build_silhouette_panel()
	_refresh_ui()

	hint_button.pressed.connect(_trigger_hint)
	checkout_button.pressed.connect(_on_checkout_pressed)
	back_button.pressed.connect(func() -> void: SceneRouter.go_to("boutique_3d"))
	confirm_dialog.confirmed.connect(_on_checkout_confirmed)
	confirm_dialog.cancelled.connect(func() -> void: checkout_button.grab_focus())

	if not GameState.shop_intro_seen:
		GameState.shop_intro_seen = true
		_play_shop_intro()


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	if not cutscene_box.visible and not confirm_dialog.visible:
		GameState.tick_global_clock(delta * 0.5)

	if _hint_cooldown > 0.0:
		_hint_cooldown = maxf(0.0, _hint_cooldown - delta)
		hint_button.text = "Hint (%.0fs)" % ceil(_hint_cooldown)
		hint_button.disabled = true
	else:
		hint_button.text = "Sherlock Hint"
		hint_button.disabled = false

	if _hint_ring_timer > 0.0:
		_hint_ring_timer = maxf(0.0, _hint_ring_timer - delta)
		if _hint_drawer != null:
			_hint_drawer.queue_redraw()
	elif _hint_drawer != null and not _hint_target_id.is_empty():
		_hint_target_id = ""
		_hint_drawer.queue_redraw()


func _spawn_scene_objects() -> void:
	# Playful decoy Cairo shop junk
	for decoy_idx: int in range(DECOY_PROPS.size()):
		var decoy: Dictionary = DECOY_PROPS[decoy_idx]
		var btn := Button.new()
		btn.position = Vector2(decoy["pos"])
		btn.custom_minimum_size = Vector2(48, 48)
		btn.pivot_offset = btn.custom_minimum_size * 0.5
		btn.flat = true
		var prop_draw := _DecoyPropDraw.new(int(decoy["kind"]), Color(decoy["color"]))
		prop_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		prop_draw.set_anchors_preset(Control.PRESET_FULL_RECT)
		btn.add_child(prop_draw)
		var msg: String = str(decoy["label"])
		btn.mouse_entered.connect(func() -> void: btn.scale = Vector2(1.08, 1.08))
		btn.mouse_exited.connect(func() -> void: btn.scale = Vector2.ONE)
		btn.pressed.connect(func() -> void:
			SfxSynth.play("ui_click", 0.75, -10.0)
			_popup_label.text = "Ammo Adel: \"Nah that's just my %s — match the silhouettes on the board!\"" % msg
		)
		scene_canvas.add_child(btn)

	# Actual 9 outfit pieces + sweets box hidden among boutique shelves, hangers & counter
	var all_items: Array[Dictionary] = GameState.OUTFIT_CATALOG.duplicate()
	all_items.append({
		"id": "sweets_box",
		"name": "El-Abd Gateau & Sweets Box",
		"price_egp": GameState.SWEETS_BOX_PRICE,
		"color": Color("f59e0b"),
	})

	for item: Dictionary in all_items:
		var item_id: String = str(item["id"])
		var btn := Button.new()
		btn.position = ITEM_PLACEMENTS.get(item_id, Vector2(300, 300))
		btn.custom_minimum_size = Vector2(54, 54)
		btn.pivot_offset = btn.custom_minimum_size * 0.5
		btn.flat = true

		var icon := SilhouetteIcon.new()
		icon.item_id = item_id
		icon.silhouette_mode = false
		icon.fill_color = Color(item["color"])
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		btn.add_child(icon)

		# Uniform hover scale (matches decoys!) without spoiling hidden item names
		btn.mouse_entered.connect(func() -> void: btn.scale = Vector2(1.08, 1.08))
		btn.mouse_exited.connect(func() -> void: btn.scale = Vector2.ONE)
		btn.pressed.connect(func() -> void: _on_scene_item_clicked(item_id))
		scene_canvas.add_child(btn)
		_scene_buttons[item_id] = btn


func _build_silhouette_panel() -> void:
	var all_items: Array[Dictionary] = GameState.OUTFIT_CATALOG.duplicate()
	all_items.append({
		"id": "sweets_box",
		"name": "El-Abd Gateau Box",
		"price_egp": GameState.SWEETS_BOX_PRICE,
		"style": -1,
	})

	for item: Dictionary in all_items:
		var item_id: String = str(item["id"])
		var price_val: int = int(item["price_egp"])
		var item_name_str: String = str(item["name"])
		var style_tag: String = _style_hint_tag(int(item.get("style", -1)))

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)

		var sil := SilhouetteIcon.new()
		sil.item_id = item_id
		sil.silhouette_mode = true
		sil.fill_color = Color(item.get("color", Color("f59e0b")))
		sil.custom_minimum_size = Vector2(28, 28)
		row.add_child(sil)

		var name_btn := Button.new()
		name_btn.flat = true
		name_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		name_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_btn.add_theme_font_size_override("font_size", 12)
		name_btn.text = "??? · %s" % style_tag
		name_btn.pressed.connect(func() -> void:
			if item_id != "sweets_box" and GameState.has_outfit_piece(item_id):
				GameState.toggle_equip_piece(item_id)
				SfxSynth.play("ui_click", 1.1, -8.0)
				_refresh_ui()
			elif item_id == "sweets_box" and GameState.has_sweets_box:
				SfxSynth.play("ui_click", 1.0, -9.0)
				_popup_label.text = "El-Abd Sweets Box is packed and ready for Mama!"
			else:
				SfxSynth.play("ui_click", 0.9, -11.0)
				_popup_label.text = "Match the %s silhouette (%d EGP) in Ammo Adel's shop! Need a hand? Press HINT." % [style_tag, price_val]
		)
		var hover_cb := func() -> void: _on_panel_row_focus(item_id, item_name_str, style_tag, price_val)
		name_btn.mouse_entered.connect(hover_cb)
		name_btn.focus_entered.connect(hover_cb)
		row.add_child(name_btn)

		var price_lbl := Label.new()
		price_lbl.add_theme_font_size_override("font_size", 12)
		price_lbl.text = "%d EGP" % price_val
		row.add_child(price_lbl)

		var refund_btn := Button.new()
		refund_btn.text = "↩"
		refund_btn.tooltip_text = "Refund item (+%d EGP)" % price_val
		refund_btn.custom_minimum_size = Vector2(28, 24)
		refund_btn.visible = false
		CyberTheme.style_pill_button(refund_btn, Color("fb7185"), 11)
		refund_btn.pressed.connect(func() -> void: _on_refund_clicked(item_id, item_name_str, price_val))
		row.add_child(refund_btn)

		item_list.add_child(row)
		_panel_rows[item_id] = {
			"row": row,
			"sil": sil,
			"name": name_btn,
			"price": price_lbl,
			"refund": refund_btn,
			"price_egp": price_val,
			"item_name": item_name_str,
			"style_tag": style_tag,
		}


func _on_panel_row_focus(item_id: String, item_name: String, style_tag: String, price: int) -> void:
	var owned: bool = GameState.has_sweets_box if item_id == "sweets_box" else GameState.has_outfit_piece(item_id)
	if owned:
		if item_id == "sweets_box":
			_popup_label.text = "%s (Owned · Click [↩] to refund +%d EGP)" % [item_name, price]
		else:
			_popup_label.text = "%s (%s · Click to Equip/Unequip or [↩] to refund +%d EGP)" % [item_name, style_tag, price]
	else:
		_popup_label.text = "%s Item (%d EGP) — Match this silhouette in the shop!" % [style_tag, price]


func _on_refund_clicked(item_id: String, item_name: String, price: int) -> void:
	var ok: bool = GameState.refund_sweets_box() if item_id == "sweets_box" else GameState.refund_outfit_piece(item_id)
	if ok:
		SfxSynth.play("ui_click", 0.9, -7.0)
		_popup_label.text = "Ammo Adel: \"Returned %s — here's your +%d EGP back!\"" % [item_name, price]
		_refresh_ui()


func _style_hint_tag(style_val: int) -> String:
	match style_val:
		GameState.OutfitStyle.FORMAL:
			return "Formal"
		GameState.OutfitStyle.SMART_CASUAL:
			return "Smart Casual"
		GameState.OutfitStyle.WILD:
			return "Wild"
		_:
			return "Gift"


func _on_scene_item_clicked(item_id: String) -> void:
	var row_info: Dictionary = _panel_rows.get(item_id, {})
	var price: int = int(row_info.get("price_egp", 0))
	var item_name: String = str(row_info.get("item_name", item_id))

	if item_id == "sweets_box":
		if GameState.has_sweets_box:
			return
		if GameState.buy_sweets_box():
			SfxSynth.play("coin_pickup", 1.15)
			_popup_label.text = ADEL_QUIPS.get("sweets_box", "Bought El-Abd Gateau Box!")
			_hint_ring_timer = 0.0
			_refresh_ui()
		else:
			SfxSynth.play("pod_alarm", 0.85, -9.0)
			_popup_label.text = "Not enough EGP for %s (need %d EGP)!" % [item_name, price]
		return

	if GameState.has_outfit_piece(item_id):
		return
	if GameState.buy_outfit_piece(item_id):
		SfxSynth.play("coin_pickup")
		_popup_label.text = ADEL_QUIPS.get(item_id, "Picked up %s! Preview updated." % item_name)
		if item_id == "wild_shibshib":
			shared_hud.show_farah_chat("Wait why did Ammo Adel's nephew just post you holding orange shibshib???", "shop_shibshib")
		elif item_id == "formal_suit":
			shared_hud.show_farah_chat("Ammo Adel texted Mama a wink emoji — yalla hurry over!!", "shop_suit")
		_hint_ring_timer = 0.0
		_refresh_ui()
	else:
		SfxSynth.play("pod_alarm", 0.85, -9.0)
		_popup_label.text = "Can't afford %s yet (need %d EGP)!" % [item_name, price]


func _trigger_hint() -> void:
	if _hint_cooldown > 0.0:
		return
	var affordable: Array[String] = []
	for item_id: String in _panel_rows.keys():
		var owned: bool = GameState.has_sweets_box if item_id == "sweets_box" else GameState.has_outfit_piece(item_id)
		var price: int = int(_panel_rows[item_id]["price_egp"])
		if not owned and GameState.egp_balance >= price:
			affordable.append(item_id)
	if affordable.is_empty():
		_popup_label.text = Loc.bi("No affordable hidden items left — ready for checkout!", "مفيش قطع تانية في ميزانيتك — جاهز للخروج!")
		SfxSynth.play("ui_click")
		return
	var prev_idx: int = affordable.find(_hint_target_id)
	var candidate: String = affordable[(prev_idx + 1) % affordable.size()]

	_hint_target_id = candidate
	_hint_ring_timer = 3.2
	_hint_cooldown = GameState.get_hint_cooldown()
	SfxSynth.play("ui_confirm", 1.2, -7.0)
	_popup_label.text = Loc.bi("Sherlock Spotlight: Find & Click!", "عدسة شيرلوك: دور واضغط!")


func _refresh_ui() -> void:
	shared_hud.refresh_all()
	hero_preview.queue_redraw()

	var style_name: String = "Default Streetwear (Broke -> Chaotic)" if (GameState.owned_outfit_pieces.is_empty() and GameState.egp_balance <= 0) else "Smart Casual (Neutral)"
	if not GameState.owned_outfit_pieces.is_empty():
		match GameState.get_order_axis():
			GameState.OrderAxis.LAWFUL:
				style_name = "Formal (Lawful)"
			GameState.OrderAxis.CHAOTIC:
				style_name = "Wild (Chaotic)"
	style_badge.text = "Look: %s | Sweets: %s" % [
		style_name, "Yes" if GameState.has_sweets_box else "No"
	]

	for item_id: String in _panel_rows.keys():
		var info: Dictionary = _panel_rows[item_id]
		var owned: bool = GameState.has_sweets_box if item_id == "sweets_box" else GameState.has_outfit_piece(item_id)
		var equipped: bool = (item_id == "sweets_box" and GameState.has_sweets_box) or GameState.is_piece_equipped(item_id)
		var price: int = int(info["price_egp"])
		var row: HBoxContainer = info["row"]
		var name_btn: Button = info["name"]
		var price_lbl: Label = info["price"]
		var sil: SilhouetteIcon = info["sil"]
		var refund_btn: Button = info["refund"]

		if _scene_buttons.has(item_id):
			_scene_buttons[item_id].visible = not owned
		if refund_btn != null:
			refund_btn.visible = owned

		if owned:
			row.modulate = Color("6ee7b7") if equipped else Color("cbd5e1")
			name_btn.text = str(info["item_name"])
			price_lbl.text = "WORN ✓" if (equipped and item_id != "sweets_box") else ("OWNED" if item_id == "sweets_box" else "EQUIP")
			sil.silhouette_mode = false
		elif GameState.egp_balance < price:
			row.modulate = Color(0.55, 0.58, 0.65, 0.55)
			name_btn.text = "Locked · %s" % str(info["style_tag"])
			price_lbl.text = "%d EGP" % price
			sil.silhouette_mode = true
		else:
			row.modulate = Color.WHITE
			name_btn.text = "Match Shape · %s" % str(info["style_tag"])
			price_lbl.text = "%d EGP" % price
			sil.silhouette_mode = true


func _current_style_clean_name() -> String:
	match GameState.get_order_axis():
		GameState.OrderAxis.LAWFUL:
			return "Formal (Lawful)"
		GameState.OrderAxis.CHAOTIC:
			return "Wild (Chaotic)"
		_:
			return "Smart Casual (Neutral)"


func _on_checkout_pressed() -> void:
	confirm_dialog.open(
		"Wear Outfit & Walk to Farah's Building?",
		"Outfit Style: %s · Sweets Box: %s\nStep outside onto Cairo Street and navigate north to Farah's family home!" % [
			_current_style_clean_name(), "El-Abd Box Included" if GameState.has_sweets_box else "None"
		],
		"Suit Up & Walk!"
	)


func _on_checkout_confirmed() -> void:
	GameState.overworld_spawn_id = "from_boutique"
	SceneRouter.go_to("overworld_3d")


func _play_shop_intro() -> void:
	var beats: Array[Dictionary] = [
		{
			"speaker": "Ammo Adel",
			"side": "right",
			"char": PortraitRig.Character.SHOPKEEPER,
			"emotion": PortraitRig.Emotion.EXCITED,
			"left_char": PortraitRig.Character.YOUSSEF,
			"left_emotion": PortraitRig.Emotion.NERVOUS,
			"text": "Ahlan! Proposal emergency? Everything's piled across the racks — scan the silhouettes on my board and click pieces in the shop to try them on!",
		},
		{
			"speaker": "Youssef",
			"side": "left",
			"char": PortraitRig.Character.YOUSSEF,
			"emotion": PortraitRig.Emotion.HAPPY,
			"text": "Baba's already cleaning his good glasses! Hook me up fast, Ammo Adel — let me match what I can afford off your display board.",
		},
	]
	cutscene_box.play_beats(beats)


class _HintRingDrawer extends Control:
	var _shop: Node2D

	func _init(shop: Node2D) -> void:
		_shop = shop

	func _draw() -> void:
		if _shop._hint_ring_timer <= 0.0 or _shop._hint_target_id.is_empty():
			return
		var pos: Vector2 = ITEM_PLACEMENTS.get(_shop._hint_target_id, Vector2.ZERO) + Vector2(28, 28)
		var pulse: float = 1.0 + 0.18 * sin(_shop._hint_ring_timer * 10.0)
		draw_circle(pos, 46.0 * pulse, Color(0.98, 0.78, 0.20, 0.16))
		draw_arc(pos, 42.0 * pulse, 0.0, TAU, 32, Color("fcd34d"), 3.5)


class _DecoyPropDraw extends Control:
	var _kind: int
	var _col: Color

	func _init(kind: int, col: Color) -> void:
		_kind = kind
		_col = col

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		match _kind:
			0: # Retro game controller
				draw_rect(Rect2(c - Vector2(14, 7), Vector2(28, 14)), _col)
				draw_circle(c - Vector2(7, 0), 3.0, Color("cbd5e1"))
				draw_circle(c + Vector2(7, 0), 3.0, Color("ef4444"))
			1: # Brass teapot
				draw_circle(c + Vector2(0, 3), 11.0, _col)
				draw_line(c + Vector2(8, 0), c + Vector2(16, -6), _col, 3.0)
				draw_arc(c + Vector2(-9, 2), 6.0, PI * 0.5, PI * 1.5, 10, _col, 2.5)
			2: # Tarboosh hat
				draw_rect(Rect2(c - Vector2(10, 10), Vector2(20, 18)), _col)
				draw_line(c + Vector2(4, -10), c + Vector2(12, 4), Color("0f172a"), 2.5)
			3: # Cassette tape
				draw_rect(Rect2(c - Vector2(14, 9), Vector2(28, 18)), _col)
				draw_circle(c - Vector2(6, 0), 3.5, Color("0f172a"))
				draw_circle(c + Vector2(6, 0), 3.5, Color("0f172a"))
			4: # Neon Sunglasses
				draw_circle(c - Vector2(7, 0), 6.5, _col)
				draw_circle(c + Vector2(7, 0), 6.5, _col)
				draw_line(c - Vector2(2, 0), c + Vector2(2, 0), Color("e2e8f0"), 2.0)
			5: # Hexagonal Leather Football
				draw_circle(c, 13.5, _col)
				draw_circle(c, 13.5, Color("0f172a"), false, 2.0)
				draw_circle(c, 4.2, Color("0f172a"))
				for ai: int in range(5):
					var ang: float = float(ai) * TAU / 5.0
					draw_line(c + Vector2(cos(ang), sin(ang)) * 4.2, c + Vector2(cos(ang), sin(ang)) * 13.0, Color("0f172a"), 1.6)
			6: # Vintage Rotary Telephone
				draw_rect(Rect2(c - Vector2(12, 3), Vector2(24, 15)), _col)
				draw_rect(Rect2(c - Vector2(15, -10), Vector2(30, 6)), Color("1e293b"))
				draw_circle(c + Vector2(0, 4), 5.5, Color("fef3c7"))
				draw_circle(c + Vector2(0, 4), 2.5, Color("0f172a"))
			7: # Stripe Gift Hatbox
				draw_circle(c, 13.0, _col)
				draw_rect(Rect2(c - Vector2(14, 4), Vector2(28, 6)), _col.lightened(0.2))
				draw_line(Vector2(c.x - 13, c.y + 4), Vector2(c.x + 13, c.y + 4), Color("fef08a"), 2.0)
			8: # Folded Shirt Stack
				for sy: float in [-8.0, 0.0, 8.0]:
					draw_rect(Rect2(c + Vector2(-14.0, sy - 3.0), Vector2(28, 6)), _col.lightened(absf(sy) * 0.02))
					draw_rect(Rect2(c + Vector2(-14.0, sy - 3.0), Vector2(28, 6)), Color("94a3b8"), false, 1.2)
			_: # Shoe Wax / Polish Tin
				draw_circle(c + Vector2(0, 4), 10.5, _col)
				draw_circle(c + Vector2(0, 4), 7.0, Color("f59e0b"), false, 1.6)
