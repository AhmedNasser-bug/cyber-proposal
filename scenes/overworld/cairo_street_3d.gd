extends Node3D
## Walkable 3D Cairo Dusk Street -> Cyber El-Sa3ada Café Interior.
## Uses downloaded CC0 Kenney 3D .glb kits scaled accurately from inspected bounds.
## Takes ~10s to sprint/dash from street spawn straight inside to the glowing Arcade Cabinet!

@onready var props_root: Node3D = $PropsRoot
@onready var sun_light: DirectionalLight3D = $SunLight
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var prompt_banner: PanelContainer = %PromptBanner
@onready var prompt_label: Label = %PromptLabel
@onready var controls_hint: PanelContainer = %ControlsHint
@onready var controls_label: Label = %ControlsLabel
@onready var shared_hud: SharedHUD = %SharedHUD
@onready var cutscene_box: CutsceneBox = %CutsceneBox

var player: Player3D = null
var _zones: Array[Dictionary] = []
var _active_zone: Dictionary = {}
var _cabinet_screen_mat: StandardMaterial3D = null
var _time: float = 0.0


func _ready() -> void:
	GameState.current_zone_label = "Cozy · Cyber El-Sa3ada" if GameState.is_cozy_mode() else "Cairo Dusk -> Cyber Café"
	CyberTheme.attach_vignette_layer(self, 0.44, 0.04, 4)
	shared_hud.refresh_all()
	shared_hud.set_minigame_timer_visible(false)
	prompt_banner.theme = CyberTheme.get_theme()
	prompt_banner.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("f59e0b"), 0.94, -0.05))
	controls_hint.theme = CyberTheme.get_theme()
	controls_hint.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("22d3ee"), 0.88, 0.0))

	_build_cairo_street_and_cafe()
	_spawn_player()
	_register_interactables()
	_apply_graphics_settings()
	_refresh_controls_hint()

	var sm: Node = _settings()
	if sm != null:
		if sm.has_signal("graphics_changed"):
			sm.graphics_changed.connect(_apply_graphics_settings)
		if sm.has_signal("controls_changed"):
			sm.controls_changed.connect(_refresh_controls_hint)

	if not GameState.street_intro_seen:
		GameState.street_intro_seen = true
		if GameState.is_cozy_mode():
			shared_hud.show_farah_chat("Cozy Raincheck active! Walk straight into Cyber El-Sa3ada & grind endless waves.", "cozy_intro")
		else:
			shared_hud.show_farah_chat("Head inside Cyber El-Sa3ada Café ahead -> win EGP on the CRT rig -> buy your outfit next door!", "street_intro")


func _exit_tree() -> void:
	var sm: Node = _settings()
	if sm != null:
		if sm.has_signal("graphics_changed") and sm.graphics_changed.is_connected(_apply_graphics_settings):
			sm.graphics_changed.disconnect(_apply_graphics_settings)
		if sm.has_signal("controls_changed") and sm.controls_changed.is_connected(_refresh_controls_hint):
			sm.controls_changed.disconnect(_refresh_controls_hint)


func _apply_graphics_settings() -> void:
	var sm: Node = _settings()
	if sm == null:
		return
	if sun_light != null:
		sun_light.shadow_enabled = bool(sm.get("shadows_enabled"))
	if world_env != null and world_env.environment != null:
		world_env.environment.glow_enabled = bool(sm.get("bloom_enabled"))


func _refresh_controls_hint() -> void:
	if controls_label == null:
		return
	var k_up: String = _key("move_up", "W")
	var k_lt: String = _key("move_left", "A")
	var k_dn: String = _key("move_down", "S")
	var k_rt: String = _key("move_right", "D")
	var k_jmp: String = _key("jump", "Space")
	var k_dsh: String = _key("dash", "Shift")
	var k_int: String = _key("interact", "E")
	var k_pse: String = _key("pause", "Esc")
	controls_label.text = "[%s/%s/%s/%s] Move  |  [%s] Jump  |  [%s] Dash  |  [RMB] Camera  |  [%s] Interact  |  [%s] Pause" % [
		k_up, k_lt, k_dn, k_rt, k_jmp, k_dsh, k_int, k_pse
	]


func _key(action_name: String, fallback: String) -> String:
	var sm: Node = _settings()
	if sm != null and sm.has_method("get_action_key_label"):
		return str(sm.get_action_key_label(action_name))
	return fallback


func _settings() -> Node:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		return (ml as SceneTree).root.get_node_or_null("SettingsManager")
	return null


func _spawn_player() -> void:
	player = Player3D.new()
	player.name = "Youssef3D"
	if GameState.return_to_cabinet_spawn:
		GameState.return_to_cabinet_spawn = false
		player.position = Vector3(0.0, 0.25, -4.1)
		player.set_camera_yaw(0.0)
	else:
		player.position = Vector3(0.0, 0.25, 10.5)
		player.set_camera_yaw(0.0)
	add_child(player)
	player.model_root.rotation.y = PI


func _build_cairo_street_and_cafe() -> void:
	# 1. Ground plane collider + warm Cairo dusk limestone street promenade
	_add_static_box(Vector3(0.0, -0.25, 3.0), Vector3(36.0, 0.5, 32.0), Color("292320"))
	_add_static_box(Vector3(0.0, 0.01, 7.6), Vector3(11.6, 0.08, 13.0), Color("47403a"))

	# Exterior asphalt road lane & Cairo sidewalks using Kenney Urban & Road GLBs
	for zi: int in range(1, 7):
		var z_world: float = float(zi) * 2.5 + 1.0
		_spawn_glb("res://assets/models/urban/road-asphalt-straight.glb", Vector3(-4.8, 0.02, z_world), Vector3(0, 0, 0), Vector3(3.4, 2.2, 1.35))
		_spawn_glb("res://assets/models/urban/road-asphalt-pavement.glb", Vector3(0.0, 0.03, z_world), Vector3(0, 0, 0), Vector3(3.6, 2.2, 1.35))

	# Streetlights, Cairo foliage, street benches & awning framing Cyber El-Sa3ada entrance
	_spawn_glb("res://assets/models/roads/light-curved.glb", Vector3(-3.8, 0.0, 7.4), Vector3(0, 90, 0), Vector3(5.6, 5.6, 5.6))
	_spawn_glb("res://assets/models/roads/light-curved.glb", Vector3(3.8, 0.0, 7.4), Vector3(0, -90, 0), Vector3(5.6, 5.6, 5.6))
	_spawn_glb("res://assets/models/urban/tree-small.glb", Vector3(-4.6, 0.0, 3.4), Vector3(0, 20, 0), Vector3(3.2, 3.8, 3.2))
	_spawn_glb("res://assets/models/urban/tree-small.glb", Vector3(4.8, 0.0, 11.4), Vector3(0, -35, 0), Vector3(3.2, 3.8, 3.2))
	_spawn_glb("res://assets/models/urban/detail-bench.glb", Vector3(-4.2, 0.0, 9.6), Vector3(0, 90, 0), Vector3(2.4, 2.4, 2.4))
	_spawn_glb("res://assets/models/commercial/detail-awning-wide.glb", Vector3(0.0, 2.85, 2.35), Vector3(0, 180, 0), Vector3(4.8, 3.4, 3.4))

	# Flanking commercial Cairo buildings along left & right street horizon + El-Anaqa Boutique storefront
	_spawn_glb("res://assets/models/commercial/building-a.glb", Vector3(-11.2, 0.0, 6.2), Vector3(0, 90, 0), Vector3(6.2, 6.2, 6.2))
	_spawn_glb("res://assets/models/commercial/building-c.glb", Vector3(-11.2, 0.0, 12.8), Vector3(0, 90, 0), Vector3(6.2, 6.2, 6.2))
	_spawn_glb("res://assets/models/commercial/building-d.glb", Vector3(9.4, 0.0, 6.8), Vector3(0, -90, 0), Vector3(6.0, 6.0, 6.0))
	_spawn_glb("res://assets/models/commercial/building-b.glb", Vector3(11.2, 0.0, 14.0), Vector3(0, -90, 0), Vector3(6.2, 6.2, 6.2))
	_spawn_glb("res://assets/models/commercial/detail-awning.glb", Vector3(6.0, 2.5, 6.8), Vector3(0, -90, 0), Vector3(3.4, 3.0, 3.0))

	# Invisible street boundaries keeping player on the Cairo avenue block
	_add_static_box(Vector3(0.0, 1.5, 16.5), Vector3(24.0, 3.2, 1.0), Color("161b26"), true)
	_add_static_box(Vector3(-8.5, 1.5, 9.0), Vector3(1.0, 3.2, 16.0), Color("161b26"), true)
	_add_static_box(Vector3(8.5, 1.5, 9.0), Vector3(1.0, 3.2, 16.0), Color("161b26"), true)

	# 2. Cyber El-Sa3ada Café Interior (width 11m x depth 10m, z from +1.8 down to -8.2)
	for xi: int in range(-2, 3):
		for zi: int in range(-3, 2):
			_spawn_glb("res://assets/models/furniture/floorFull.glb", Vector3(float(xi) * 2.4, 0.02, float(zi) * 2.4 - 0.6), Vector3(0, 0, 0), Vector3(2.4, 2.4, 2.4))

	# Modular Kenney doorway/window facade across café entrance + side/back structural enclosure
	_spawn_glb("res://assets/models/furniture/wallWindow.glb", Vector3(-5.2, 0.0, 1.8), Vector3(0, 0, 0), Vector3(2.8, 2.8, 2.8))
	_spawn_glb("res://assets/models/furniture/wallDoorwayWide.glb", Vector3(-1.4, 0.0, 1.8), Vector3(0, 0, 0), Vector3(2.8, 2.8, 2.8))
	_spawn_glb("res://assets/models/furniture/wallWindow.glb", Vector3(2.4, 0.0, 1.8), Vector3(0, 0, 0), Vector3(2.8, 2.8, 2.8))
	# Physics colliders matching entrance walls (leaving crisp 4.2m wide center doorway)
	_add_static_box(Vector3(-4.0, 1.8, 1.8), Vector3(3.8, 3.6, 0.45), Color("283149"), true)
	_add_static_box(Vector3(4.0, 1.8, 1.8), Vector3(3.8, 3.6, 0.45), Color("283149"), true)
	_add_static_box(Vector3(-5.8, 1.8, -3.2), Vector3(0.45, 3.6, 10.4), Color("1a2234"))
	_add_static_box(Vector3(5.8, 1.8, -3.2), Vector3(0.45, 3.6, 10.4), Color("1a2234"))
	_add_static_box(Vector3(0.0, 1.8, -8.3), Vector3(12.0, 3.6, 0.45), Color("151b2b"))
	_add_static_box(Vector3(0.0, 3.75, -3.2), Vector3(12.0, 0.35, 10.4), Color("0f172a"))

	# Neon Cafe Marquee over entrance
	var sign_lbl := Label3D.new()
	sign_lbl.text = "CYBER EL-SA3ADA · CAFE ARCADE"
	sign_lbl.font_size = 56
	sign_lbl.modulate = Color("22d3ee")
	sign_lbl.outline_modulate = Color("082f49")
	sign_lbl.outline_size = 10
	sign_lbl.position = Vector3(0.0, 3.55, 2.45)
	add_child(sign_lbl)

	# Cyber Café gaming PC rows (left & right walls) using Kenney Furniture Kit
	for row_z: float in [-1.6, -4.4]:
		for side: float in [-3.9, 3.9]:
			var face_deg: float = 90.0 if side < 0.0 else -90.0
			_spawn_glb("res://assets/models/furniture/desk.glb", Vector3(side, 0.0, row_z), Vector3(0, face_deg, 0), Vector3(2.3, 2.3, 2.3))
			_spawn_glb("res://assets/models/furniture/computerScreen.glb", Vector3(side + (0.15 if side < 0 else -0.15), 0.90, row_z), Vector3(0, face_deg, 0), Vector3(2.2, 2.2, 2.2))
			_spawn_glb("res://assets/models/furniture/chairDesk.glb", Vector3(side + (1.15 if side < 0 else -1.15), 0.0, row_z), Vector3(0, face_deg + 180.0, 0), Vector3(2.3, 2.3, 2.3))

	# Cozy lounge corner & plants & red runner rug toward the Arcade Cabinet
	_spawn_glb("res://assets/models/furniture/rugRectangle.glb", Vector3(0.0, 0.06, -3.5), Vector3(0, 0, 0), Vector3(2.6, 2.0, 3.6))
	_spawn_glb("res://assets/models/furniture/pottedPlant.glb", Vector3(-2.6, 0.0, 2.7), Vector3(0, 0, 0), Vector3(2.6, 2.6, 2.6))
	_spawn_glb("res://assets/models/furniture/pottedPlant.glb", Vector3(2.6, 0.0, 2.7), Vector3(0, 0, 0), Vector3(2.6, 2.6, 2.6))
	_spawn_glb("res://assets/models/furniture/loungeSofa.glb", Vector3(-3.6, 0.0, -6.9), Vector3(0, 25, 0), Vector3(2.3, 2.3, 2.3))
	_spawn_glb("res://assets/models/furniture/bookcaseOpen.glb", Vector3(4.2, 0.0, -7.2), Vector3(0, 0, 0), Vector3(2.4, 2.4, 2.4))

	# NPC Ammo Sayed standing clearly inside front-left desk counter
	_spawn_glb("res://assets/models/characters/character-male-d.glb", Vector3(-2.1, 0.0, -1.9), Vector3(0, 40, 0), Vector3(2.4, 2.4, 2.4))
	var sayed_lbl := Label3D.new()
	sayed_lbl.text = "AMMO SAYED"
	sayed_lbl.font_size = 36
	sayed_lbl.modulate = Color("fde68a")
	sayed_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sayed_lbl.position = Vector3(-2.1, 2.05, -1.9)
	add_child(sayed_lbl)

	# 3. CENTERPIECE THE CAFÉ ARCADE CABINET (back-center z = -6.6)
	_build_arcade_cabinet_shrine(Vector3(0.0, 0.0, -6.6))

	# Interior Warm & Neon Lighting
	_add_point_light(Vector3(0.0, 3.2, 3.5), Color("ffaa55"), 2.4, 12.0)
	_add_point_light(Vector3(6.2, 2.5, 6.8), Color("4ade80"), 2.1, 9.0)
	_add_point_light(Vector3(0.0, 2.9, -2.5), Color("38bdf8"), 2.2, 12.0)
	_add_point_light(Vector3(0.0, 2.2, -5.8), Color("ff551a"), 3.4, 10.0)


func _build_arcade_cabinet_shrine(pos: Vector3) -> void:
	_spawn_glb("res://assets/models/furniture/cabinetTelevision.glb", pos + Vector3(-0.9, 0.0, 0.3), Vector3(0, 0, 0), Vector3(2.2, 2.4, 2.2))

	var cab := MeshInstance3D.new()
	var cab_box := BoxMesh.new()
	cab_box.size = Vector3(1.52, 2.25, 0.96)
	cab.mesh = cab_box
	var cab_mat := StandardMaterial3D.new()
	cab_mat.albedo_color = Color("0c0e17")
	cab_mat.roughness = 0.40
	cab.material_override = cab_mat
	cab.position = pos + Vector3(0.0, 1.12, 0.0)
	add_child(cab)

	# Top cyan marquee lightbox strip
	var marquee := MeshInstance3D.new()
	var mq_box := BoxMesh.new()
	mq_box.size = Vector3(1.36, 0.24, 0.14)
	marquee.mesh = mq_box
	var mq_mat := StandardMaterial3D.new()
	mq_mat.albedo_color = Color("22d3ee")
	mq_mat.emission_enabled = true
	mq_mat.emission = Color("22d3ee")
	mq_mat.emission_energy_multiplier = 2.0
	marquee.material_override = mq_mat
	marquee.position = pos + Vector3(0.0, 2.04, 0.45)
	add_child(marquee)

	# Control deck shelf + joystick sphere
	var deck := MeshInstance3D.new()
	var dk_box := BoxMesh.new()
	dk_box.size = Vector3(1.42, 0.14, 0.46)
	deck.mesh = dk_box
	deck.material_override = cab_mat
	deck.position = pos + Vector3(0.0, 0.98, 0.56)
	add_child(deck)

	var knob := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.07
	knob.mesh = sp
	knob.material_override = mq_mat
	knob.position = pos + Vector3(-0.36, 1.12, 0.62)
	add_child(knob)

	# Glowing phosphor-ember CRT monitor glass
	var screen := MeshInstance3D.new()
	var scr_box := BoxMesh.new()
	scr_box.size = Vector3(1.16, 0.82, 0.08)
	screen.mesh = scr_box
	_cabinet_screen_mat = StandardMaterial3D.new()
	_cabinet_screen_mat.albedo_color = Color("ff551a")
	_cabinet_screen_mat.emission_enabled = true
	_cabinet_screen_mat.emission = Color("ff551a")
	_cabinet_screen_mat.emission_energy_multiplier = 2.6
	screen.material_override = _cabinet_screen_mat
	screen.position = pos + Vector3(0.0, 1.48, 0.47)
	add_child(screen)

	# Glowing floor beacon ring in front of cabinet
	var ring := MeshInstance3D.new()
	var ring_mesh := CylinderMesh.new()
	ring_mesh.top_radius = 1.25
	ring_mesh.bottom_radius = 1.25
	ring_mesh.height = 0.03
	ring.mesh = ring_mesh
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color("22d3ee")
	ring_mat.emission_enabled = true
	ring_mat.emission = Color("22d3ee")
	ring_mat.emission_energy_multiplier = 1.6
	ring.material_override = ring_mat
	ring.position = pos + Vector3(0.0, 0.04, 1.2)
	add_child(ring)

	var arc_lbl := Label3D.new()
	arc_lbl.text = "CRT ARCADE RIG\n[E] JACK IN & GAMBLE"
	arc_lbl.font_size = 44
	arc_lbl.modulate = Color("ffedd5")
	arc_lbl.outline_modulate = Color("7c2d12")
	arc_lbl.outline_size = 8
	arc_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	arc_lbl.position = pos + Vector3(0.0, 2.75, 0.0)
	add_child(arc_lbl)


func _register_interactables() -> void:
	_zones.append({
		"id": "arcade_rig",
		"pos": Vector3(0.0, 0.0, -5.2),
		"radius": 2.35,
		"prompt": "[E] JACK INTO CAFÉ ARCADE  (Gamble for EGP!)",
	})
	_zones.append({
		"id": "ammo_sayed",
		"pos": Vector3(-2.1, 0.0, -1.9),
		"radius": 2.2,
		"prompt": "[E] Talk to Ammo Sayed",
	})
	if not GameState.is_cozy_mode():
		_zones.append({
			"id": "boutique_door",
			"pos": Vector3(5.4, 0.0, 6.8),
			"radius": 2.5,
			"prompt": "[E] Head to El-Anaqa Boutique (%d EGP in Wallet)" % GameState.egp_balance,
		})
		var shop_lbl := Label3D.new()
		shop_lbl.text = "EL-ANAQA BOUTIQUE ->\n[E] BUY PROPOSAL OUTFIT"
		shop_lbl.font_size = 40
		shop_lbl.modulate = Color("4ade80")
		shop_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		shop_lbl.position = Vector3(5.4, 2.3, 6.8)
		add_child(shop_lbl)


func _spawn_glb(path: String, pos: Vector3, rot_deg: Vector3, scale_vec: Vector3) -> void:
	if not ResourceLoader.exists(path):
		return
	var packed := ResourceLoader.load(path) as PackedScene
	if packed == null:
		return
	var inst: Node = packed.instantiate()
	if inst is Node3D:
		var n3 := inst as Node3D
		n3.position = pos
		n3.rotation_degrees = rot_deg
		n3.scale = scale_vec
		props_root.add_child(n3)


func _add_static_box(center: Vector3, size_vec: Vector3, col: Color, invisible: bool = false) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = center

	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size_vec
	cs.shape = box
	body.add_child(cs)

	if not invisible:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size_vec
		mi.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = col
		mat.roughness = 0.85
		mi.material_override = mat
		body.add_child(mi)

	add_child(body)


func _add_point_light(pos: Vector3, col: Color, energy: float, range_val: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = range_val
	add_child(l)


func _process(delta: float) -> void:
	_time += delta
	if not cutscene_box.visible and not GameState.is_cozy_mode():
		GameState.tick_global_clock(delta)

	if _cabinet_screen_mat != null:
		var flicker: float = 2.2 + 0.65 * sin(_time * 14.0)
		_cabinet_screen_mat.emission_energy_multiplier = flicker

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
		var pid: String = str(_active_zone.get("id", ""))
		if pid == "boutique_door":
			prompt_label.text = "[E] Head to El-Anaqa Boutique (%d EGP in Clothes Wallet)" % GameState.egp_balance
		else:
			prompt_label.text = str(_active_zone.get("prompt", "[E] Interact"))

	if Input.is_action_just_pressed("interact") and not _active_zone.is_empty():
		_trigger_zone(str(_active_zone.get("id", "")))


func _trigger_zone(zone_id: String) -> void:
	match zone_id:
		"arcade_rig":
			SfxSynth.play("door_open", 1.1, -6.0)
			GameState.return_to_cabinet_spawn = true
			SceneRouter.go_to("arcade")
		"ammo_sayed":
			SfxSynth.play("ui_confirm")
			player.input_enabled = false
			var line: String = ""
			if GameState.is_cozy_mode():
				line = "Cozy raincheck day, Youssef! Zero rush, zero suits — play that roguelike CRT rig till the stars burn out!"
			elif GameState.late_tier != GameState.LateTier.ON_TIME:
				line = "Ya ibni you are ALREADY LATE! That glowing screen swallowed you whole! Grab your %d EGP and RUN to El-Anaqa Boutique!" % GameState.egp_balance
			else:
				line = "Ahlan Youssef! Step up to the CRT rig at the back: shatter Crystal Towers to bank EGP, or burn wallet cash merging cards if you dare!"
			var beats: Array[Dictionary] = [
				{
					"speaker": "Ammo Sayed",
					"side": "right",
					"char": PortraitRig.Character.AMMO_SAYED,
					"emotion": PortraitRig.Emotion.PROUD,
					"left_char": PortraitRig.Character.YOUSSEF,
					"left_emotion": PortraitRig.Emotion.HAPPY,
					"text": line,
				}
			]
			cutscene_box.play_beats(beats)
			await cutscene_box.cutscene_finished
			if is_instance_valid(player):
				player.input_enabled = true
		"boutique_door":
			SfxSynth.play("doorbell", 1.0, -7.0)
			SceneRouter.go_to("outfit_hunt")
