extends Node3D
## Walkable 3D Interior of Farah's Family Salon — The Proposal Finale.
## Features Gang Beasts Baba, Mama & Farah on sofas facing Youssef in his live 3D outfit.
## Clean 3/4 continuous cinematic dolly camera + live reactive family head-tracking & emotes.

@onready var props_root: Node3D = $PropsRoot
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var cinematic_cam: Camera3D = %CinematicCamera
@onready var prompt_banner: PanelContainer = %PromptBanner
@onready var prompt_label: Label = %PromptLabel
@onready var controls_hint: PanelContainer = %ControlsHint
@onready var shared_hud: SharedHUD = %SharedHUD
@onready var cutscene_box: CutsceneBox = %CutsceneBox
@onready var summary_card: PanelContainer = %SummaryCard
@onready var ending_label: Label = %EndingLabel
@onready var stats_label: Label = %StatsLabel
@onready var album_grid_label: Label = %AlbumGridLabel
@onready var play_again_button: Button = %PlayAgainButton
@onready var album_button: Button = %AlbumButton
@onready var main_menu_button: Button = %MainMenuButton
@onready var quit_button: Button = %QuitButton
@onready var endings_gallery: EndingsGallery = %EndingsGallery
@onready var confirm_dialog: ConfirmDialog = %ConfirmDialog

var player: Player3D = null
var baba_rig: GangBeastsAvatar3D = null
var mama_rig: GangBeastsAvatar3D = null
var farah_rig: GangBeastsAvatar3D = null

var _proposal_label: Label3D = null
var _proposal_beacon: MeshInstance3D = null
var _exit_label: Label3D = null
var _exit_beacon: MeshInstance3D = null
var _family_labels: Array[Label3D] = []

var _zones: Array[Dictionary] = []
var _active_zone: Dictionary = {}
var _proposal_started: bool = false
var _verdict_shown: bool = false
var _interact_lock: float = 0.35
var _default_baba_emo: String = "idle"
var _default_mama_emo: String = "idle"
var _default_farah_emo: String = "happy"


func _ready() -> void:
	GameState.current_zone_label = "Farah's Family Salon · Proposal"
	CyberTheme.attach_vignette_layer(self, 0.36, 0.06, 4)
	shared_hud.refresh_all()
	shared_hud.set_minigame_timer_visible(false)

	prompt_banner.theme = CyberTheme.get_theme()
	prompt_banner.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("fb7185"), 0.94, -0.05))
	controls_hint.visible = false

	summary_card.theme = CyberTheme.get_theme()
	summary_card.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("f59e0b"), 0.95, 0.0))
	CyberTheme.style_racing_button(play_again_button, Color("22d3ee"), true, 15)
	CyberTheme.style_racing_button(album_button, Color("a78bfa"), false, 15)
	CyberTheme.style_racing_button(main_menu_button, Color("f59e0b"), false, 15)
	CyberTheme.style_racing_button(quit_button, Color("fb7185"), false, 14)

	_build_salon_interior()
	_spawn_player()
	_register_interactables()
	_apply_graphics_settings()

	play_again_button.pressed.connect(func() -> void:
		SfxSynth.play("ui_confirm")
		SceneRouter.go_to("phone_call")
	)
	main_menu_button.pressed.connect(func() -> void:
		SfxSynth.play("ui_click")
		SceneRouter.go_to("main_menu")
	)
	album_button.pressed.connect(func() -> void: endings_gallery.open())
	quit_button.pressed.connect(func() -> void:
		confirm_dialog.open("Exit Game?", "Are you sure you want to close Cyber Proposal?", "Exit")
	)
	endings_gallery.closed.connect(func() -> void: album_button.grab_focus())
	endings_gallery.album_reset.connect(_refresh_album_label)
	confirm_dialog.confirmed.connect(func() -> void: get_tree().quit())
	confirm_dialog.cancelled.connect(func() -> void: quit_button.grab_focus())
	cutscene_box.beat_shown.connect(_on_beat_shown)
	cutscene_box.cutscene_finished.connect(_on_ending_cutscene_finished)

	var sm: Node = _settings()
	if sm != null and sm.has_signal("graphics_changed"):
		sm.graphics_changed.connect(_apply_graphics_settings)


func _exit_tree() -> void:
	var sm: Node = _settings()
	if sm != null and sm.has_signal("graphics_changed") and sm.graphics_changed.is_connected(_apply_graphics_settings):
		sm.graphics_changed.disconnect(_apply_graphics_settings)


func _apply_graphics_settings() -> void:
	var sm: Node = _settings()
	if sm == null:
		return
	if world_env != null and world_env.environment != null:
		world_env.environment.glow_enabled = bool(sm.get("bloom_enabled"))


func _settings() -> Node:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		return (ml as SceneTree).root.get_node_or_null("SettingsManager")
	return null


func _spawn_player() -> void:
	player = Player3D.new()
	player.name = "Youssef3D"
	player.position = Vector3(0.0, 0.25, 3.1)
	player.set_camera_yaw(0.0)
	add_child(player)
	player.model_root.rotation.y = PI
	player.set_indoor_camera(3.35, -0.24)
	if player.cam != null:
		player.cam.current = true


func _build_salon_interior() -> void:
	# 14m x 12m warm Cairo family salon parquet floor
	Overworld3DHelper.add_static_box(self, Vector3(0.0, -0.25, 0.0), Vector3(15.0, 0.5, 13.0), Color("29201b"))
	for xi: int in range(-3, 3):
		for zi: int in range(-2, 3):
			var tile: Node3D = Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/floorFull.glb", Vector3(float(xi) * 2.4, -0.10, float(zi) * 2.4), Vector3(0, 0, 0), Vector3(2.4, 2.4, 2.4))
			Overworld3DHelper.set_subtree_material(tile, Color("463125"), 0.70)

	Overworld3DHelper.add_static_box(self, Vector3(-7.0, 2.1, 0.0), Vector3(0.5, 4.2, 12.4), Color("46372e"))
	Overworld3DHelper.add_static_box(self, Vector3(7.0, 2.1, 0.0), Vector3(0.5, 4.2, 12.4), Color("46372e"))
	Overworld3DHelper.add_static_box(self, Vector3(0.0, 2.1, -5.8), Vector3(14.4, 4.2, 0.5), Color("3c2f27"))
	# Sealed entrance wall + lintel + warm wood door collider so indoor SpringArm never clips outside
	Overworld3DHelper.add_static_box(self, Vector3(-4.4, 2.1, 6.0), Vector3(5.6, 4.2, 0.5), Color("46372e"))
	Overworld3DHelper.add_static_box(self, Vector3(4.4, 2.1, 6.0), Vector3(5.6, 4.2, 0.5), Color("46372e"))
	Overworld3DHelper.add_static_box(self, Vector3(0.0, 3.45, 6.0), Vector3(3.6, 1.5, 0.5), Color("46372e"))
	Overworld3DHelper.add_static_box(self, Vector3(0.0, 1.35, 6.08), Vector3(3.5, 2.7, 0.16), Color.BLACK, true)
	Overworld3DHelper.add_glass_storefront(self, Vector3(0.0, 0.02, 5.82), 180.0, Color("f59e0b"), 2.4, 2.6)
	Overworld3DHelper.add_static_box(self, Vector3(0.0, 4.3, 0.0), Vector3(14.8, 0.35, 12.8), Color("291f1a"))

	# Ornate center Persian carpet (raised to y = 0.035) + salon seating semicircle
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/rugRectangle.glb", Vector3(-1.4, 0.035, 1.2), Vector3(0, 0, 0), Vector3(3.2, 2.0, 4.2))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/loungeSofaLong.glb", Vector3(-1.2, 0.02, -3.7), Vector3(0, 0, 0), Vector3(2.4, 2.4, 2.4))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/loungeSofa.glb", Vector3(-4.1, 0.02, -2.0), Vector3(0, 65, 0), Vector3(2.3, 2.3, 2.3))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/loungeChair.glb", Vector3(4.1, 0.02, -2.0), Vector3(0, -65, 0), Vector3(2.3, 2.3, 2.3))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/tableCoffeeGlass.glb", Vector3(-0.7, 0.02, -1.7), Vector3(0, 0, 0), Vector3(2.3, 2.3, 2.3))
	Overworld3DHelper.add_static_box(self, Vector3(0.0, 0.45, -2.2), Vector3(1.5, 0.9, 1.2), Color.BLACK, true)
	# Ahwa tray + basbousa plate on coffee table
	Overworld3DHelper.add_decor_box(self, Vector3(0.0, 0.62, -2.2), Vector3(0.72, 0.06, 0.48), Color("fde68a"), 0.4)
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/bookcaseOpen.glb", Vector3(-5.8, 0.02, -4.8), Vector3(0, 0, 0), Vector3(2.4, 2.4, 2.4))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/bookcaseClosed.glb", Vector3(5.6, 0.02, -4.8), Vector3(0, 0, 0), Vector3(2.4, 2.4, 2.4))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/lampRoundFloor.glb", Vector3(-5.8, 0.02, 1.5), Vector3(0, 0, 0), Vector3(2.5, 2.5, 2.5))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/lampRoundFloor.glb", Vector3(5.8, 0.02, 1.5), Vector3(0, 0, 0), Vector3(2.5, 2.5, 2.5))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/pottedPlant.glb", Vector3(-5.6, 0.02, 4.4), Vector3(0, 0, 0), Vector3(2.6, 2.6, 2.6))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/pottedPlant.glb", Vector3(5.6, 0.02, 4.4), Vector3(0, 0, 0), Vector3(2.6, 2.6, 2.6))

	# Framed Cairo gold wall art
	Overworld3DHelper.add_decor_box(self, Vector3(0.0, 2.4, -5.5), Vector3(2.8, 1.6, 0.10), Color("fbbf24"), 0.55)
	Overworld3DHelper.add_decor_box(self, Vector3(-4.0, 2.4, -5.5), Vector3(1.6, 1.2, 0.10), Color("fb7185"), 0.40)
	Overworld3DHelper.add_decor_box(self, Vector3(4.0, 2.4, -5.5), Vector3(1.6, 1.2, 0.10), Color("22d3ee"), 0.40)

	# 3D Gang Beasts Family Cast waiting for Youssef!
	baba_rig = Overworld3DHelper.spawn_gang_beasts_npc(self, GangBeastsAvatar3D.Preset.BABA, Vector3(0.0, 0.02, -3.35), 0.0, false, "idle")
	mama_rig = Overworld3DHelper.spawn_gang_beasts_npc(self, GangBeastsAvatar3D.Preset.MAMA, Vector3(-2.35, 0.02, -2.5), 28.0, false, "idle")
	farah_rig = Overworld3DHelper.spawn_gang_beasts_npc(self, GangBeastsAvatar3D.Preset.FARAH, Vector3(2.15, 0.02, -2.1), -28.0, false, "wave")
	_family_labels.append(Overworld3DHelper.add_label_3d(self, "BABA", Vector3(0.0, 2.1, -3.35), Color("fde68a"), 34))
	_family_labels.append(Overworld3DHelper.add_label_3d(self, "MAMA", Vector3(-2.35, 2.1, -2.5), Color("e9d5ff"), 34))
	_family_labels.append(Overworld3DHelper.add_label_3d(self, "FARAH", Vector3(2.15, 2.1, -2.1), Color("fda4af"), 34))

	# Glowing Persian Rug Proposal Beacon (hidden cleanly once proposal starts!)
	_proposal_beacon = Overworld3DHelper.add_floor_beacon(self, Vector3(0.0, 0.04, -0.35), Color("f59e0b"), 1.35)
	_proposal_label = Overworld3DHelper.add_label_3d(self, "PROPOSAL RUG\n[E] PRESENT OUTFIT & PROPOSE!", Vector3(0.0, 2.45, -0.35), Color("fef08a"), 38)

	# Exit Back to Cairo Boulevard
	_exit_label = Overworld3DHelper.add_label_3d(self, "EXIT -> CAIRO STREET\n[E] RETURN OUTSIDE", Vector3(0.0, 2.25, 5.6), Color("94a3b8"), 32, false, Color("090d16"), 180.0)
	_exit_beacon = Overworld3DHelper.add_floor_beacon(self, Vector3(0.0, 0.035, 5.0), Color("64748b"), 0.95)

	# Warm Salon Lighting (4 lights)
	Overworld3DHelper.add_point_light(self, Vector3(0.0, 3.6, -1.6), Color("fde68a"), 2.2, 13.0)
	Overworld3DHelper.add_point_light(self, Vector3(-4.6, 3.2, -1.0), Color("fb923c"), 1.6, 10.0)
	Overworld3DHelper.add_point_light(self, Vector3(4.6, 3.2, -1.0), Color("fda4af"), 1.6, 10.0)
	Overworld3DHelper.add_point_light(self, Vector3(0.0, 3.4, 3.8), Color("fef08a"), 1.5, 10.0)


func _register_interactables() -> void:
	_zones.append({
		"id": "propose_now",
		"pos": Vector3(0.0, 0.0, -0.35),
		"radius": 2.4,
		"prompt": "[E] Present Yourself & Ask for Farah's Hand!",
	})
	_zones.append({
		"id": "exit_to_street",
		"pos": Vector3(0.0, 0.0, 5.0),
		"radius": 2.0,
		"prompt": "[E] Step Out to Cairo Street",
	})


func _process(delta: float) -> void:
	_interact_lock = maxf(0.0, _interact_lock - delta)
	if not _proposal_started and not cutscene_box.visible and not GameState.is_cozy_mode():
		GameState.tick_global_clock(delta)

	var look_pt: Vector3 = (player.global_position + Vector3(0.0, 1.15, 0.0)) if player != null else Vector3.INF
	if baba_rig != null:
		baba_rig.update_npc_idle(delta, _default_baba_emo, look_pt)
	if mama_rig != null:
		mama_rig.update_npc_idle(delta, _default_mama_emo, look_pt)
	if farah_rig != null:
		farah_rig.update_npc_idle(delta, _default_farah_emo, look_pt)

	if _proposal_started or player == null or cutscene_box.visible or _verdict_shown:
		prompt_banner.visible = false
		return

	_active_zone = {}
	var best_d: float = INF
	for z: Dictionary in _zones:
		var zp: Vector3 = z["pos"] as Vector3
		var d: float = Vector2(player.position.x - zp.x, player.position.z - zp.z).length()
		if d <= float(z["radius"]) and d < best_d:
			best_d = d
			_active_zone = z

	if _active_zone.is_empty():
		prompt_banner.visible = false
	else:
		prompt_banner.visible = true
		prompt_label.text = str(_active_zone.get("prompt", "[E] Interact"))

	if Input.is_action_just_pressed("interact") and _interact_lock <= 0.0 and not _active_zone.is_empty():
		_trigger_zone(str(_active_zone.get("id", "")))


func _trigger_zone(zone_id: String) -> void:
	match zone_id:
		"propose_now":
			start_proposal_sequence()
		"exit_to_street":
			SfxSynth.play("doorbell", 0.95, -7.0)
			GameState.overworld_spawn_id = "from_salon"
			SceneRouter.go_to("overworld_3d")


func _update_cinematic_cam_pos(pos: Vector3) -> void:
	if cinematic_cam != null and is_instance_valid(cinematic_cam):
		cinematic_cam.position = pos
		cinematic_cam.look_at(Vector3(0.0, 0.95, -1.8), Vector3.UP)


## Starts the live 3D proposal ceremony & plays the 3x3 alignment ending.
func start_proposal_sequence() -> void:
	if _proposal_started:
		return
	_proposal_started = true
	shared_hud.visible = false
	prompt_banner.visible = false
	controls_hint.visible = false
	for lbl: Label3D in [_proposal_label, _exit_label]:
		if lbl != null:
			lbl.visible = false
	for b_ring: MeshInstance3D in [_proposal_beacon, _exit_beacon]:
		if b_ring != null:
			b_ring.visible = false
	for flbl: Label3D in _family_labels:
		if flbl != null:
			flbl.visible = false

	player.input_enabled = false
	player.position = Vector3(-0.3, 0.25, -0.25)
	player.model_root.rotation.y = PI * 0.90

	# Smooth 3/4 continuous cinematic camera dolly showing Youssef's front outfit + Sweets + Baba/Mama/Farah!
	if cinematic_cam != null:
		cinematic_cam.current = true
		_update_cinematic_cam_pos(Vector3(1.15, 2.15, 2.85))
		var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_method(_update_cinematic_cam_pos, Vector3(1.15, 2.15, 2.85), Vector3(2.25, 1.85, 1.25), 1.5)

	var pkg: Dictionary = FamilyEnding.build_ending_package()
	var moral: int = GameState.get_moral_axis()
	if GameState.late_tier == GameState.LateTier.STOOD_UP or GameState.late_tier == GameState.LateTier.BABA_FUMING:
		_default_baba_emo = "angry"
		_default_mama_emo = "shock"
		_default_farah_emo = "shock"
	elif moral == GameState.MoralAxis.GOOD:
		_default_baba_emo = "cheer"
		_default_mama_emo = "happy"
		_default_farah_emo = "cheer"
	elif moral == GameState.MoralAxis.EVIL:
		_default_baba_emo = "angry"
		_default_mama_emo = "idle"
		_default_farah_emo = "shock"
	else:
		_default_baba_emo = "happy"
		_default_mama_emo = "happy"
		_default_farah_emo = "happy"

	baba_rig.trigger_emote(_default_baba_emo, 30.0)
	mama_rig.trigger_emote(_default_mama_emo, 30.0)
	farah_rig.trigger_emote(_default_farah_emo, 30.0)

	cutscene_box.play_beats(pkg["beats"] as Array[Dictionary])


func _on_beat_shown(beat: Dictionary) -> void:
	var ch: int = int(beat.get("char", PortraitRig.Character.YOUSSEF))
	if ch == PortraitRig.Character.BABA and baba_rig != null:
		baba_rig.trigger_emote(_default_baba_emo, 2.5)
	elif ch == PortraitRig.Character.MAMA and mama_rig != null:
		mama_rig.trigger_emote("cheer" if GameState.has_sweets_box else _default_mama_emo, 2.5)
	elif ch == PortraitRig.Character.FARAH and farah_rig != null:
		farah_rig.trigger_emote("cheer" if GameState.get_moral_axis() == GameState.MoralAxis.GOOD else _default_farah_emo, 2.5)
	elif ch == PortraitRig.Character.YOUSSEF and player != null and player.avatar != null:
		player.avatar.trigger_emote("wave", 2.0)


func _on_ending_cutscene_finished() -> void:
	_verdict_shown = true
	var pkg: Dictionary = FamilyEnding.build_ending_package(false)
	ending_label.text = str(pkg["title"])
	stats_label.text = str(pkg["stats"])
	album_grid_label.text = str(pkg["album"])
	FamilyEnding._inject_ending_cg_in_card(summary_card, str(pkg.get("art_path", "")))
	summary_card.visible = true
	play_again_button.grab_focus()


func _refresh_album_label() -> void:
	if album_grid_label != null:
		var pkg: Dictionary = FamilyEnding.build_ending_package(false)
		album_grid_label.text = str(pkg["album"])
