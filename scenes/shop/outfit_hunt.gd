extends Node2D
## Outfit Hunt: Sherlock Holmes-inspired hidden-object proposal shop.
## SCAMPER Lens: Put to other use | HCI Principle: Recognition over recall.
## Match silhouettes on the right panel to hidden clothing & sweets inside El-Anaqa Boutique!

const ITEM_PLACEMENTS: Dictionary[String, Vector2] = {
	"formal_suit": Vector2(128, 175),
	"formal_tie": Vector2(675, 198),
	"formal_shoes": Vector2(215, 560),
	"casual_blazer": Vector2(360, 172),
	"casual_jeans": Vector2(468, 485),
	"casual_sneakers": Vector2(738, 565),
	"wild_jersey": Vector2(548, 295),
	"wild_shorts": Vector2(180, 345),
	"wild_shibshib": Vector2(560, 595),
	"sweets_box": Vector2(745, 365),
}

const DECOY_PROPS: Array[Dictionary] = [
	{"pos": Vector2(265, 290), "label": "Dusty PS2 Controller", "color": Color("64748b")},
	{"pos": Vector2(430, 192), "label": "Brass Shai Teapot", "color": Color("d97706")},
	{"pos": Vector2(620, 445), "label": "Retro Tarboosh Hat", "color": Color("991b1b")},
	{"pos": Vector2(325, 535), "label": "Old Cassette Tape", "color": Color("0284c7")},
	{"pos": Vector2(142, 465), "label": "Neon Sunglasses", "color": Color("ec4899")},
	{"pos": Vector2(655, 285), "label": "Leather Football", "color": Color("e2e8f0")},
	{"pos": Vector2(485, 382), "label": "Rotary Phone", "color": Color("ca8a04")},
]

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
	GameState.current_zone_label = "El-Anaqa Boutique · Outfit Hunt"
	shared_hud.refresh_all()
	shared_hud.set_minigame_timer_visible(false)

	_hint_drawer = _HintRingDrawer.new(self)
	_hint_drawer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_drawer.set_anchors_preset(Control.PRESET_FULL_RECT)
	scene_canvas.add_child(_hint_drawer)

	_popup_label = Label.new()
	_popup_label.position = Vector2(24, 606)
	_popup_label.add_theme_font_size_override("font_size", 16)
	_popup_label.add_theme_color_override("font_color", Color("fef08a"))
	scene_canvas.add_child(_popup_label)

	_spawn_scene_objects()
	_build_silhouette_panel()
	_refresh_ui()

	hint_button.pressed.connect(_trigger_hint)
	checkout_button.pressed.connect(_on_checkout_pressed)
	back_button.pressed.connect(func() -> void: SceneRouter.go_to("hub"))
	confirm_dialog.confirmed.connect(_on_checkout_confirmed)

	if not GameState.shop_intro_seen:
		GameState.shop_intro_seen = true
		_play_shop_intro()


func _process(delta: float) -> void:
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
		btn.custom_minimum_size = Vector2(46, 46)
		btn.flat = true
		var prop_draw := _DecoyPropDraw.new(decoy_idx, Color(decoy["color"]))
		prop_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		prop_draw.set_anchors_preset(Control.PRESET_FULL_RECT)
		btn.add_child(prop_draw)
		var msg: String = str(decoy["label"])
		btn.pressed.connect(func() -> void:
			SfxSynth.play("ui_click", 0.75, -10.0)
			_popup_label.text = "Just a %s — keep scanning the silhouettes!" % msg
		)
		scene_canvas.add_child(btn)

	# Actual 9 outfit pieces + sweets box hidden in scene
	var all_items: Array[Dictionary] = GameState.OUTFIT_CATALOG.duplicate()
	all_items.append({
		"id": "sweets_box",
		"name": "Box of Basbousa Sweets",
		"price_egp": GameState.SWEETS_BOX_PRICE,
		"color": Color("f59e0b"),
	})

	for item: Dictionary in all_items:
		var item_id: String = str(item["id"])
		var btn := Button.new()
		btn.position = ITEM_PLACEMENTS.get(item_id, Vector2(300, 300))
		btn.custom_minimum_size = Vector2(56, 56)
		btn.flat = true
		btn.tooltip_text = "%s (%d EGP)" % [str(item["name"]), int(item["price_egp"])]

		var icon := SilhouetteIcon.new()
		icon.item_id = item_id
		icon.silhouette_mode = false
		icon.fill_color = Color(item["color"])
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		btn.add_child(icon)

		var item_name_hover: String = str(item["name"])
		var item_price_hover: int = int(item["price_egp"])
		btn.mouse_entered.connect(func() -> void:
			btn.scale = Vector2(1.12, 1.12)
			_popup_label.text = "%s — %d EGP (Click to buy)" % [item_name_hover, item_price_hover]
		)
		btn.mouse_exited.connect(func() -> void:
			btn.scale = Vector2.ONE
		)
		btn.pressed.connect(func() -> void: _on_scene_item_clicked(item_id))
		scene_canvas.add_child(btn)
		_scene_buttons[item_id] = btn


func _build_silhouette_panel() -> void:
	var all_items: Array[Dictionary] = GameState.OUTFIT_CATALOG.duplicate()
	all_items.append({
		"id": "sweets_box",
		"name": "Box of Basbousa Sweets",
		"price_egp": GameState.SWEETS_BOX_PRICE,
		"style": -1,
	})

	for item: Dictionary in all_items:
		var item_id: String = str(item["id"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)

		var sil := SilhouetteIcon.new()
		sil.item_id = item_id
		sil.silhouette_mode = true
		sil.custom_minimum_size = Vector2(28, 28)
		row.add_child(sil)

		var name_lbl := Label.new()
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.add_theme_font_size_override("font_size", 13)
		name_lbl.text = "%s" % str(item["name"])
		row.add_child(name_lbl)

		var price_lbl := Label.new()
		price_lbl.add_theme_font_size_override("font_size", 13)
		price_lbl.text = "%d EGP" % int(item["price_egp"])
		row.add_child(price_lbl)

		item_list.add_child(row)
		_panel_rows[item_id] = {
			"row": row,
			"sil": sil,
			"name": name_lbl,
			"price": price_lbl,
			"price_egp": int(item["price_egp"]),
			"item_name": str(item["name"]),
		}


func _on_scene_item_clicked(item_id: String) -> void:
	var row_info: Dictionary = _panel_rows.get(item_id, {})
	var price: int = int(row_info.get("price_egp", 0))
	var item_name: String = str(row_info.get("item_name", item_id))

	if item_id == "sweets_box":
		if GameState.has_sweets_box:
			return
		if GameState.buy_sweets_box():
			SfxSynth.play("shard_pickup", 1.15)
			_popup_label.text = "Bought %s! Her family will love this." % item_name
			_hint_ring_timer = 0.0
			_refresh_ui()
		else:
			SfxSynth.play("pod_alarm", 0.85, -9.0)
			_popup_label.text = "Not enough EGP for %s (need %d EGP)!" % [item_name, price]
		return

	if GameState.has_outfit_piece(item_id):
		return
	if GameState.buy_outfit_piece(item_id):
		SfxSynth.play("shard_pickup")
		_popup_label.text = "Picked up %s! Preview updated." % item_name
		_hint_ring_timer = 0.0
		_refresh_ui()
	else:
		SfxSynth.play("pod_alarm", 0.85, -9.0)
		_popup_label.text = "Can't afford %s yet (need %d EGP)!" % [item_name, price]


func _trigger_hint() -> void:
	if _hint_cooldown > 0.0:
		return
	var candidate: String = ""
	for item_id: String in _panel_rows.keys():
		var owned: bool = GameState.has_sweets_box if item_id == "sweets_box" else GameState.has_outfit_piece(item_id)
		var price: int = int(_panel_rows[item_id]["price_egp"])
		if not owned and GameState.egp_balance >= price:
			candidate = item_id
			break
	if candidate.is_empty():
		_popup_label.text = "No affordable hidden items left — ready for checkout!"
		SfxSynth.play("ui_click")
		return

	_hint_target_id = candidate
	_hint_ring_timer = 3.2
	_hint_cooldown = GameState.get_hint_cooldown()
	SfxSynth.play("ui_confirm", 1.2, -7.0)
	_popup_label.text = "Sherlock Spotlight: Find & Click!"


func _refresh_ui() -> void:
	shared_hud.refresh_all()
	hero_preview.queue_redraw()

	var style_name: String = "Smart Casual (Neutral)"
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
		var price: int = int(info["price_egp"])
		var row: HBoxContainer = info["row"]
		var price_lbl: Label = info["price"]
		var sil: SilhouetteIcon = info["sil"]

		if _scene_buttons.has(item_id):
			_scene_buttons[item_id].visible = not owned

		if owned:
			row.modulate = Color("6ee7b7")
			price_lbl.text = "OWNED"
			sil.silhouette_mode = false
		elif GameState.egp_balance < price:
			row.modulate = Color(0.55, 0.58, 0.65, 0.55)
			price_lbl.text = "%d EGP" % price
			sil.silhouette_mode = true
		else:
			row.modulate = Color.WHITE
			price_lbl.text = "%d EGP" % price
			sil.silhouette_mode = true


func _on_checkout_pressed() -> void:
	confirm_dialog.open(
		"Confirm Outfit & Head to Farah's House?",
		"Style: %s · Sweets Box: %s\nOnce you leave El-Anaqa Boutique, the family sees what you're wearing!" % [
			style_badge.text, "Included" if GameState.has_sweets_box else "None"
		],
		"Go Propose!"
	)


func _on_checkout_confirmed() -> void:
	SceneRouter.go_to("family_ending")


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
			"text": "Recognition over recall! I see the silhouettes and prices right there. Let's grab the sharpest outfit my EGP can afford.",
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
		match _kind % 5:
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
			_: # Sunglasses / round prop
				draw_circle(c - Vector2(7, 0), 6.5, _col)
				draw_circle(c + Vector2(7, 0), 6.5, _col)
				draw_line(c - Vector2(2, 0), c + Vector2(2, 0), Color("e2e8f0"), 2.0)
