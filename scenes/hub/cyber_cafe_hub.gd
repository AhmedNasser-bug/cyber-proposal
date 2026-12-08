extends Node2D
## 2.5D Egyptian Cyber Café Hub ("Cyber El-Sa3ada").
## Features Ammo Sayed's intro cutscene, 6 spatially placed PC patron stations,
## live EGP readiness status, and navigation to Outfit Hunt Shop.

const STATIONS: Array[Dictionary] = [
	{
		"key": "mg_01",
		"id": "mg_01_autopilot_route",
		"num": "PC 01",
		"title": "Autopilot Route",
		"client": "Kareem · Delivery Drone",
		"patron": "Kareem (Delivery App Dev): \"My koshary drone lost manual steering — bend its ant-grid route to the gate!\"",
		"pos": Vector2(44, 178),
	},
	{
		"key": "mg_02",
		"id": "mg_02_ripple_fire",
		"num": "PC 02",
		"title": "Ripple Fire",
		"client": "Nour · QA Firewall",
		"patron": "Nour (QA Tester): \"Protect the bottom Firewall! Every shot interacts with the enemy ant grid.\"",
		"pos": Vector2(44, 326),
	},
	{
		"key": "mg_03",
		"id": "mg_03_color_code",
		"num": "PC 03",
		"title": "Color Code",
		"client": "Tarek · Racer Build",
		"patron": "Tarek (Speedrunner): \"Hit the color zones cleanly across 3 tracks — green boosts, purple shoves, clock's ticking!\"",
		"pos": Vector2(44, 474),
	},
	{
		"key": "mg_04",
		"id": "mg_04_frequency_overload",
		"num": "PC 04",
		"title": "Frequency Overload",
		"client": "Salma · IT Channels",
		"patron": "Salma (IT Desk): \"Match incoming shield frequencies fast! Watch the weapon console as the traffic scales up.\"",
		"pos": Vector2(906, 178),
	},
	{
		"key": "mg_05",
		"id": "mg_05_deadmans_lane",
		"num": "PC 05",
		"title": "Deadman's Lane",
		"client": "Hossam · Auto-Turret",
		"patron": "Hossam (Traffic Sim): \"The fire button's jammed ON forever — trust the lane guardrails around Civilians!\"",
		"pos": Vector2(906, 326),
	},
	{
		"key": "mg_06",
		"id": "mg_06_rewind_run",
		"num": "PC 06",
		"title": "Rewind Run",
		"client": "Mona · Chrono Vault",
		"patron": "Mona (Archivist): \"Blind fog heist — use Chrono-Switches and [Z] Rewind to outsmart cloaked Wardens!\"",
		"pos": Vector2(906, 474),
	},
]

@onready var hub_ui: Control = %HubUI
@onready var patron_bubble: Label = %PatronBubble
@onready var ammo_portrait: PortraitRig = %AmmoPortrait
@onready var stations_layer: Control = %StationsLayer
@onready var shop_button: Button = %ShopButton
@onready var intro_button: Button = %IntroButton
@onready var progress_label: Label = %ProgressLabel
@onready var confirm_dialog: ConfirmDialog = %ConfirmDialog
@onready var cutscene_box: CutsceneBox = %CutsceneBox
@onready var shared_hud: SharedHUD = $SharedHUD


func _ready() -> void:
	hub_ui.theme = CyberTheme.get_theme()
	GameState.current_zone_label = "Cyber El-Sa3ada Café"
	shared_hud.refresh_all()
	shared_hud.set_minigame_timer_visible(false)

	_build_pc_stations()
	_refresh_status()

	shop_button.pressed.connect(_on_shop_pressed)
	intro_button.pressed.connect(_play_ammo_sayed_intro)
	confirm_dialog.confirmed.connect(func() -> void: SceneRouter.go_to("outfit_hunt"))
	cutscene_box.cutscene_finished.connect(_on_cutscene_finished)

	if not GameState.hub_intro_seen:
		GameState.hub_intro_seen = true
		_play_ammo_sayed_intro()
	else:
		_trigger_farah_hub_pings()


func _trigger_farah_hub_pings() -> void:
	var done_n: int = GameState.completed_minigames.size()
	if GameState.global_time_remaining <= 120.0:
		shared_hud.show_farah_chat("Youssef!! MAMA JUST BROUGHT OUT THE GOOD CHINA!! WHERE ARE YOU?!", "hub_urgent")
	elif done_n == 1:
		shared_hud.show_farah_chat("Baba just asked if fixing computers pays rent (help!!) pls hustle!!", "hub_gig1")
	elif done_n == 3:
		shared_hud.show_farah_chat("Halfway there?! Hurry, Ammo Adel closes his rack soon!", "hub_gig3")
	elif done_n >= 6:
		shared_hud.show_farah_chat("YA BATAL 6/6!! Go grab an El-Anaqa suit & El-Abd sweets right now!!", "hub_gig6")


func _process(delta: float) -> void:
	if not cutscene_box.visible and not confirm_dialog.visible:
		GameState.tick_global_clock(delta * 0.25)


func _build_pc_stations() -> void:
	for st: Dictionary in STATIONS:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(330, 108)
		btn.position = Vector2(st["pos"])
		var mg_id: String = str(st["id"])
		var done: bool = GameState.completed_minigames.has(mg_id)
		var best: int = GameState.minigame_scores.get(mg_id, 0)
		var status_line: String = "PAID ✓ · Best %d EGP" % best if done else "URGENT · Click to Play"
		btn.text = "%s · %s\n%s\n[%s]" % [
			str(st["num"]),
			str(st["client"]),
			str(st["title"]),
			status_line,
		]
		if done:
			btn.modulate = Color("a7f3d0")

		var scene_key: String = str(st["key"])
		var patron_line: String = str(st["patron"])
		btn.mouse_entered.connect(func() -> void:
			patron_bubble.text = patron_line
		)
		btn.focus_entered.connect(func() -> void:
			patron_bubble.text = patron_line
		)
		btn.pressed.connect(func() -> void:
			SfxSynth.play("ui_confirm")
			SceneRouter.go_to(scene_key)
		)
		stations_layer.add_child(btn)


func _refresh_status() -> void:
	var done_count: int = GameState.completed_minigames.size()
	var pct: float = GameState.get_egp_percentage()
	progress_label.text = "Gigs Cleared: %d / 6  ·  Pace: %.0f%%  ·  Wallet: %d EGP" % [
		done_count, pct, GameState.egp_balance
	]
	shop_button.text = "Leave Café → El-Anaqa Outfit Shop (%d EGP)" % GameState.egp_balance


func _on_shop_pressed() -> void:
	if GameState.completed_minigames.size() < 2:
		confirm_dialog.open(
			"Head to the Outfit Shop Now?",
			"You've only completed %d/6 gigs (%d EGP). Better gigs unlock nicer proposal clothes — still want to shop now?" % [
				GameState.completed_minigames.size(), GameState.egp_balance
			],
			"Go to Shop"
		)
	else:
		SfxSynth.play("ui_confirm")
		SceneRouter.go_to("outfit_hunt")


func _set_hub_elements_visible(vis: bool) -> void:
	stations_layer.visible = vis
	ammo_portrait.visible = vis
	var bubble_panel := get_node_or_null("HubUI/BubblePanel") as Control
	var footer_panel := get_node_or_null("HubUI/FooterPanel") as Control
	if bubble_panel != null:
		bubble_panel.visible = vis
	if footer_panel != null:
		footer_panel.visible = vis


func _on_cutscene_finished() -> void:
	_set_hub_elements_visible(true)


func _play_ammo_sayed_intro() -> void:
	_set_hub_elements_visible(false)
	var beats: Array[Dictionary] = [
		{
			"speaker": "Ammo Sayed",
			"side": "right",
			"char": PortraitRig.Character.AMMO_SAYED,
			"emotion": PortraitRig.Emotion.HAPPY,
			"left_char": PortraitRig.Character.YOUSSEF,
			"left_emotion": PortraitRig.Emotion.NERVOUS,
			"text": "Ahlan ya Youssef! Drink your shai fast — the six regulars are already yelling at the CRT monitors.",
		},
		{
			"speaker": "Youssef",
			"side": "left",
			"char": PortraitRig.Character.YOUSSEF,
			"emotion": PortraitRig.Emotion.EXCITED,
			"text": "Put me on every station, Ammo Sayed! Today's the proposal, and every Egyptian Pound I earn goes straight toward my outfit.",
		},
		{
			"speaker": "Ammo Sayed",
			"side": "right",
			"char": PortraitRig.Character.AMMO_SAYED,
			"emotion": PortraitRig.Emotion.PROUD,
			"text": "Mabrouk in advance, ya batal! Clear the gigs honestly, swing by El-Anaqa Boutique next door — and wallahi, don't walk into her dad's house empty-handed without sweets!",
		},
	]
	cutscene_box.play_beats(beats)
