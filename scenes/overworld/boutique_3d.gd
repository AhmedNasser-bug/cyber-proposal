extends Node3D
## Walkable 3D Interior of El-Anaqa Boutique (Ammo Adel's Cairo Tailor & Gift Shop).
## Showcases 3 Gang Beasts outfit alignment mannequins (Formal / Smart Casual / Wild),
## El-Abd sweets table, sealed glass doorway, warm walnut floor, and Ammo Adel counter.

@onready var props_root: Node3D = $PropsRoot
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var prompt_banner: PanelContainer = %PromptBanner
@onready var prompt_label: Label = %PromptLabel
@onready var controls_hint: PanelContainer = %ControlsHint
@onready var shared_hud: SharedHUD = %SharedHUD
@onready var cutscene_box: CutsceneBox = %CutsceneBox

var player: Player3D = null
var _adel_lbl: Label3D = null
var _zones: Array[Dictionary] = []
var _active_zone: Dictionary = {}
var _npcs: Array[Dictionary] = []
var _interact_lock: float = 0.35


func _ready() -> void:
	GameState.current_zone_label = "El-Anaqa Boutique"
	CyberTheme.attach_vignette_layer(self, 0.36, 0.04, 4)
	shared_hud.refresh_all()
	shared_hud.set_minigame_timer_visible(false)
	shared_hud.set_task_list_visible(true)
	prompt_banner.theme = CyberTheme.get_theme()
	prompt_banner.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("4ade80"), 0.94, -0.05))
	controls_hint.visible = false

	_build_boutique_interior()
	_spawn_player()
	_register_interactables()
	_apply_graphics_settings()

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
	player.position = Vector3(0.0, 0.25, 2.0)
	player.set_camera_yaw(0.0)
	add_child(player)
	player.model_root.rotation.y = PI
	player.set_indoor_camera(3.75, -0.24)


func _build_boutique_interior() -> void:
	# 14m wide x 11m deep warm walnut boutique floor (lowered flush so rugs/beacons pop!)
	Overworld3DHelper.add_static_box(self, Vector3(0.0, -0.25, 0.0), Vector3(15.0, 0.5, 12.0), Color("281e19"))
	for xi: int in range(-3, 3):
		for zi: int in range(-2, 3):
			var tile: Node3D = Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/floorFull.glb", Vector3(float(xi) * 2.4, -0.10, float(zi) * 2.4), Vector3(0, 0, 0), Vector3(2.4, 2.4, 2.4))
			Overworld3DHelper.set_subtree_material(tile, Color("3b2d26"), 0.68)

	Overworld3DHelper.add_static_box(self, Vector3(-7.2, 2.0, 0.0), Vector3(0.5, 4.0, 11.4), Color("16302b"))
	Overworld3DHelper.add_static_box(self, Vector3(7.2, 2.0, 0.0), Vector3(0.5, 4.0, 11.4), Color("16302b"))
	Overworld3DHelper.add_static_box(self, Vector3(0.0, 2.0, -5.6), Vector3(14.8, 4.0, 0.5), Color("112722"))
	# Sealed entrance wall + lintel + glass door (prevents SpringArm clipping!)
	Overworld3DHelper.add_static_box(self, Vector3(-4.5, 2.0, 5.6), Vector3(5.6, 4.0, 0.5), Color("16302b"))
	Overworld3DHelper.add_static_box(self, Vector3(4.5, 2.0, 5.6), Vector3(5.6, 4.0, 0.5), Color("16302b"))
	Overworld3DHelper.add_static_box(self, Vector3(0.0, 3.35, 5.6), Vector3(3.6, 1.3, 0.5), Color("16302b"))
	Overworld3DHelper.add_static_box(self, Vector3(0.0, 1.35, 5.68), Vector3(3.5, 2.7, 0.16), Color.BLACK, true)
	Overworld3DHelper.add_glass_storefront(self, Vector3(0.0, 0.02, 5.42), 180.0, Color("10b981"), 2.4, 2.6)
	Overworld3DHelper.add_static_box(self, Vector3(0.0, 4.1, 0.0), Vector3(15.0, 0.35, 12.0), Color("0e1726"))

	# Center velvet rug (corner-pivot compensated) & plush ottoman
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/rugRound.glb", Vector3(-1.1, 0.03, 1.35), Vector3(0, 0, 0), Vector3(2.4, 2.0, 2.4))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/loungeSofaOttoman.glb", Vector3(3.4, 0.04, -0.6), Vector3(0, 0, 0), Vector3(2.2, 2.2, 2.2))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/coatRackStanding.glb", Vector3(-5.8, 0.02, -3.5), Vector3(0, 0, 0), Vector3(2.4, 2.4, 2.4))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/coatRackStanding.glb", Vector3(5.8, 0.02, -3.5), Vector3(0, 0, 0), Vector3(2.4, 2.4, 2.4))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/bookcaseOpen.glb", Vector3(5.9, 0.02, 0.2), Vector3(0, -90, 0), Vector3(2.4, 2.4, 2.4))
	Overworld3DHelper.add_static_box(self, Vector3(5.9, 0.9, 0.2), Vector3(1.2, 1.8, 2.2), Color.BLACK, true)
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/lampRoundFloor.glb", Vector3(-6.0, 0.02, -4.6), Vector3(0, 0, 0), Vector3(2.4, 2.4, 2.4))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/lampRoundFloor.glb", Vector3(6.0, 0.02, -4.6), Vector3(0, 0, 0), Vector3(2.4, 2.4, 2.4))

	# Back-wall boutique marquee & full-length fitting mirror
	Overworld3DHelper.add_decor_box(self, Vector3(0.0, 3.55, -5.32), Vector3(5.4, 0.65, 0.10), Color("091512"))
	Overworld3DHelper.add_label_3d(self, "EL-ANAQA BOUTIQUE · TAILOR & SUITS", Vector3(0.0, 3.55, -5.24), Color("fbbf24"), 34, false)
	Overworld3DHelper.add_decor_box(self, Vector3(5.4, 1.75, -5.32), Vector3(1.3, 2.2, 0.08), Color("94a3b8"), 0.2)

	# 3 Gang Beasts Display Mannequins showing the 3 outfit alignments
	var display_specs: Array[Dictionary] = [
		{"x": -3.2, "title": "FORMAL (LAWFUL)", "col": Color("3b82f6"), "ids": ["formal_suit", "formal_tie", "formal_shoes"] as Array[String], "sweets": false},
		{"x": 0.0, "title": "SMART CASUAL", "col": Color("10b981"), "ids": ["casual_blazer", "casual_jeans", "casual_sneakers"] as Array[String], "sweets": false},
		{"x": 3.2, "title": "WILD (CHAOTIC!)", "col": Color("f97316"), "ids": ["wild_jersey", "wild_shorts", "wild_shibshib"] as Array[String], "sweets": true},
	]
	for ds: Dictionary in display_specs:
		var mx: float = float(ds["x"])
		var mz: float = -3.4
		Overworld3DHelper.add_static_box(self, Vector3(mx, 0.20, mz), Vector3(1.3, 0.40, 1.3), Color("1e293b"))
		var rig := GangBeastsAvatar3D.new()
		rig.preset = GangBeastsAvatar3D.Preset.YOUSSEF
		rig.position = Vector3(mx, 0.40, mz)
		add_child(rig)
		rig.apply_equipped_outfit_ids(ds["ids"] as Array[String], bool(ds["sweets"]))
		rig.trigger_emote("happy" if bool(ds["sweets"]) else "idle", 9999.0)
		_npcs.append({"rig": rig, "mode": "happy" if bool(ds["sweets"]) else "idle"})
		Overworld3DHelper.add_label_3d(self, str(ds["title"]), Vector3(mx, 2.42, mz), ds["col"] as Color, 32)

	Overworld3DHelper.add_floor_beacon(self, Vector3(0.0, 0.035, -1.6), Color("4ade80"), 1.25)

	# Tailor Counter + Collider + Cash Laptop + Ammo Adel + El-Abd Gateau Box resting flush at y = 0.72
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/kitchenBar.glb", Vector3(-4.6, 0.02, 1.5), Vector3(0, 90, 0), Vector3(2.4, 2.4, 2.4))
	Overworld3DHelper.add_static_box(self, Vector3(-4.8, 0.65, 1.0), Vector3(1.4, 1.3, 2.6), Color.BLACK, true)
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/laptop.glb", Vector3(-4.6, 0.94, 0.8), Vector3(0, 90, 0), Vector3(2.2, 2.2, 2.2))
	var adel := Overworld3DHelper.spawn_gang_beasts_npc(self, GangBeastsAvatar3D.Preset.AMMO_ADEL, Vector3(-5.8, 0.02, 1.5), 90.0, false, "wave")
	_npcs.append({"rig": adel, "mode": "wave"})
	_adel_lbl = Overworld3DHelper.add_label_3d(self, "AMMO ADEL\n[E] HUNT OUTFITS (%d EGP)" % GameState.egp_balance, Vector3(-5.6, 2.15, 1.5), Color("4ade80"), 34)

	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/tableCloth.glb", Vector3(4.2, 0.02, 1.8), Vector3(0, 0, 0), Vector3(2.2, 2.2, 2.2))
	Overworld3DHelper.add_static_box(self, Vector3(5.1, 0.45, 1.3), Vector3(1.9, 0.9, 1.2), Color.BLACK, true)
	Overworld3DHelper.add_decor_box(self, Vector3(5.12, 0.72, 1.31), Vector3(0.45, 0.22, 0.45), Color("fde68a"), 0.55)
	Overworld3DHelper.add_decor_box(self, Vector3(5.12, 0.74, 1.31), Vector3(0.48, 0.23, 0.12), Color("e11d48"), 0.25)
	Overworld3DHelper.add_label_3d(self, "EL-ABD SWEETS BOX\n(60 EGP GIFT)", Vector3(5.12, 1.55, 1.31), Color("fbbf24"), 30)

	# Flush Exit Header mounted onto doorway lintel facing into boutique
	Overworld3DHelper.add_decor_box(self, Vector3(0.0, 2.86, 5.34), Vector3(2.2, 0.36, 0.06), Color("f59e0b"), 1.0)
	Overworld3DHelper.add_label_3d(self, "EXIT -> CAIRO STREET\n[E] WALK TO FARAH'S", Vector3(0.0, 2.26, 5.28), Color("fde68a"), 32, false, Color("090d16"), 180.0)
	Overworld3DHelper.add_floor_beacon(self, Vector3(0.0, 0.035, 4.6), Color("f59e0b"), 1.0)

	# Warm Gallery Boutique Lighting (4 tuned lights)
	Overworld3DHelper.add_point_light(self, Vector3(0.0, 3.4, -2.5), Color("fde68a"), 1.8, 12.0)
	Overworld3DHelper.add_point_light(self, Vector3(-4.5, 3.2, 1.5), Color("4ade80"), 1.6, 10.0)
	Overworld3DHelper.add_point_light(self, Vector3(4.5, 3.2, 1.5), Color("f59e0b"), 1.6, 10.0)
	Overworld3DHelper.add_point_light(self, Vector3(0.0, 3.2, 3.8), Color("38bdf8"), 1.3, 10.0)


func _register_interactables() -> void:
	_zones.append({
		"id": "launch_outfit_hunt",
		"pos": Vector3(0.0, 0.0, -1.6),
		"radius": 2.6,
		"prompt": "[E] Hunt Clothes & Sweets with Ammo Adel (%d EGP)" % GameState.egp_balance,
	})
	_zones.append({
		"id": "adel_counter",
		"pos": Vector3(-3.8, 0.0, 1.5),
		"radius": 2.5,
		"prompt": "[E] Hunt Outfits at Ammo Adel's Counter (%d EGP)" % GameState.egp_balance,
	})
	_zones.append({
		"id": "sweets_table",
		"pos": Vector3(5.12, 0.0, 1.31),
		"radius": 2.0,
		"prompt": "[E] Browse El-Abd Sweets & Outfits",
	})
	_zones.append({
		"id": "exit_to_street",
		"pos": Vector3(0.0, 0.0, 4.6),
		"radius": 1.65,
		"prompt": "[E] Step Outside to Cairo Street (Head to Farah's Building)",
	})


func _process(delta: float) -> void:
	_interact_lock = maxf(0.0, _interact_lock - delta)
	if not cutscene_box.visible and not GameState.is_cozy_mode():
		GameState.tick_global_clock(delta)

	var look_pt: Vector3 = (player.global_position + Vector3(0.0, 1.15, 0.0)) if player != null else Vector3.INF
	for entry: Dictionary in _npcs:
		var rig: GangBeastsAvatar3D = entry["rig"] as GangBeastsAvatar3D
		if is_instance_valid(rig):
			var tgt: Vector3 = look_pt if rig.preset == GangBeastsAvatar3D.Preset.AMMO_ADEL else Vector3.INF
			rig.update_npc_idle(delta, str(entry.get("mode", "idle")), tgt)

	if _adel_lbl != null:
		_adel_lbl.text = "AMMO ADEL\n[E] HUNT OUTFITS (%d EGP)" % GameState.egp_balance

	if player == null or cutscene_box.visible:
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
		"launch_outfit_hunt", "adel_counter", "sweets_table":
			SfxSynth.play("ui_confirm")
			SceneRouter.go_to("outfit_hunt")
		"exit_to_street":
			SfxSynth.play("doorbell", 1.0, -7.0)
			GameState.overworld_spawn_id = "from_boutique"
			SceneRouter.go_to("overworld_3d")
