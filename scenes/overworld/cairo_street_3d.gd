extends Node3D
## Believable Multi-Block 3D Cairo Dusk Neighborhood connecting:
##   1) Starting Ahwa Corner & Street Buddies (z = +22)
##   2) Cyber El-Sa3ada Net Café Door (West, z = +1.5) -> net_cafe_3d
##   3) El-Anaqa Boutique Door (East, z = -3.0) -> boutique_3d
##   4) Farah's Family Apartment Building (North, z = -38.8) -> family_salon_3d

@onready var props_root: Node3D = $PropsRoot
@onready var sun_light: DirectionalLight3D = $SunLight
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var prompt_banner: PanelContainer = %PromptBanner
@onready var prompt_label: Label = %PromptLabel
@onready var controls_hint: PanelContainer = %ControlsHint
@onready var controls_label: Label = %ControlsLabel
@onready var wayfinder_banner: PanelContainer = %WayfinderBanner
@onready var wayfinder_label: Label = %WayfinderLabel
@onready var shared_hud: SharedHUD = %SharedHUD
@onready var cutscene_box: CutsceneBox = %CutsceneBox
@onready var confirm_dialog: ConfirmDialog = %ConfirmDialog

var player: Player3D = null
var _zones: Array[Dictionary] = []
var _active_zone: Dictionary = {}
var _npcs: Array[Dictionary] = []
var _beacon_rings: Dictionary[String, MeshInstance3D] = {}
var _objective_marker: MeshInstance3D = null
var _cafe_beacon_pos := Vector3(-6.4, 0.0, 1.5)
var _boutique_beacon_pos := Vector3(6.4, 0.0, -3.0)
var _villa_beacon_pos := Vector3(0.0, 0.0, -38.8)
var _time: float = 0.0
var _interact_lock: float = 0.35
var _clock_grace: float = 4.5
var _walk_learn_time: float = 0.0
var _dealer_beacon_pos := Vector3(-7.6, 0.0, -7.8)
var _dealer_panel: PanelContainer = null
var _dealer_status_lbl: Label = null
var _dealer_btn_espresso: Button = null
var _dealer_btn_shisha: Button = null
var _dealer_btn_dice: Button = null
var _dealer_btn_sticker: Button = null
var _last_wf_accent: Color = Color.TRANSPARENT


func _ready() -> void:
	GameState.current_zone_label = "Cozy · Cairo Street" if GameState.is_cozy_mode() else "Cairo Dusk Boulevard"
	CyberTheme.attach_vignette_layer(self, 0.42, 0.04, 4)
	shared_hud.refresh_all()
	shared_hud.set_minigame_timer_visible(false)
	shared_hud.set_task_list_visible(true)
	prompt_banner.theme = CyberTheme.get_theme()
	prompt_banner.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("f59e0b"), 0.94, -0.05))
	controls_hint.theme = CyberTheme.get_theme()
	controls_hint.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("22d3ee"), 0.88, 0.0))
	wayfinder_banner.theme = CyberTheme.get_theme()
	wayfinder_banner.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("fbbf24"), 0.90, -0.03))

	_build_cairo_neighborhood()
	_build_hidden_alley_dealer()
	_build_dealer_shop_ui()
	_spawn_player()
	_register_interactables()
	_apply_graphics_settings()
	_refresh_controls_hint()
	if GameState.controls_hint_learned:
		controls_hint.visible = false
		wayfinder_banner.offset_top = 64.0
		wayfinder_banner.offset_bottom = 98.0

	confirm_dialog.confirmed.connect(_on_villa_confirm_accepted)
	confirm_dialog.cancelled.connect(func() -> void:
		if is_instance_valid(player):
			player.input_enabled = true
	)

	var sm: Node = _settings()
	if sm != null:
		if sm.has_signal("graphics_changed"):
			sm.graphics_changed.connect(_apply_graphics_settings)
		if sm.has_signal("controls_changed"):
			sm.controls_changed.connect(_refresh_controls_hint)

	if not GameState.street_intro_seen:
		GameState.street_intro_seen = true
		if GameState.is_cozy_mode():
			shared_hud.show_farah_chat("Cozy Raincheck! Head into Cyber El-Sa3ada Net Café on the left & grind endless waves.", "cozy_intro")
		else:
			shared_hud.show_farah_chat("Earn EGP at Cyber El-Sa3ada Net Café -> Suit up at El-Anaqa Boutique -> Walk north to my family's building!", "street_intro")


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
	controls_label.text = "[%s/%s/%s/%s] Move  |  [%s] Jump  |  [%s] Sprint/Dash  |  [RMB/Arrows] Cam  |  [%s] Interact" % [
		k_up, k_lt, k_dn, k_rt, k_jmp, k_dsh, k_int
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
	var spawn_id: String = GameState.overworld_spawn_id
	GameState.overworld_spawn_id = "start"
	match spawn_id:
		"from_cafe":
			player.position = Vector3(-3.2, 0.25, 1.5)
			player.set_camera_yaw(-PI * 0.35)
			add_child(player)
			player.model_root.rotation.y = PI * 0.5
		"from_boutique":
			player.position = Vector3(3.2, 0.25, -3.0)
			player.set_camera_yaw(0.25)
			add_child(player)
			player.model_root.rotation.y = PI * 0.85
		"from_salon":
			player.position = Vector3(0.0, 0.25, -34.4)
			player.set_camera_yaw(PI)
			add_child(player)
			player.model_root.rotation.y = 0.0
		_:
			player.position = Vector3(0.0, 0.25, 22.0)
			player.set_camera_yaw(0.0)
			add_child(player)
			player.model_root.rotation.y = PI


func _build_cairo_neighborhood() -> void:
	# Continuous Cairo neighborhood ground slab + stone sidewalks & curbs
	Overworld3DHelper.add_static_box(self, Vector3(0.0, -0.25, -9.0), Vector3(38.0, 0.5, 80.0), Color("24201f"))
	Overworld3DHelper.add_decor_box(self, Vector3(-6.2, 0.04, -6.0), Vector3(5.6, 0.08, 68.0), Color("47403a"))
	Overworld3DHelper.add_decor_box(self, Vector3(6.2, 0.04, -6.0), Vector3(5.6, 0.08, 68.0), Color("47403a"))
	Overworld3DHelper.add_decor_box(self, Vector3(-3.45, 0.07, -6.0), Vector3(0.18, 0.14, 68.0), Color("6b6257"))
	Overworld3DHelper.add_decor_box(self, Vector3(3.45, 0.07, -6.0), Vector3(0.18, 0.14, 68.0), Color("6b6257"))

	# Continuous asphalt avenue (z = +26 all the way north to Farah's lobby z = -37.5)
	for zi: int in range(-15, 11):
		if zi == 0:
			continue
		var z_w: float = float(zi) * 2.5
		Overworld3DHelper.spawn_glb(props_root, "res://assets/models/urban/road-asphalt-straight.glb", Vector3(0.0, 0.02, z_w), Vector3(0, 0, 0), Vector3(3.6, 2.2, 1.35))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/roads/road-crossing.glb", Vector3(0.0, 0.035, -0.8), Vector3(0, 90, 0), Vector3(2.2, 2.2, 2.2))

	# Crisp painted crosswalks & dashed amber Cairo center stripes
	for z_cw: float in [-0.8, -31.5]:
		for cx: float in [-2.2, -1.1, 0.0, 1.1, 2.2]:
			Overworld3DHelper.add_decor_box(self, Vector3(cx, 0.055, z_cw), Vector3(0.45, 0.015, 2.1), Color("e2e8f0"))
	for dash_i: int in range(-10, 9):
		var dz: float = float(dash_i) * 3.0
		if absf(dz + 0.8) > 1.8:
			Overworld3DHelper.add_decor_box(self, Vector3(0.0, 0.052, dz), Vector3(0.16, 0.015, 1.3), Color("eab308"))

	# Streetlights, catenary festival cables & multi-color dusk lanterns
	var lantern_cols: Array[Color] = [Color("fbbf24"), Color("fb7185"), Color("34d399")]
	for pi: int in range(4):
		var pole_z: float = [18.0, 4.0, -10.0, -24.0][pi]
		Overworld3DHelper.spawn_glb(props_root, "res://assets/models/roads/light-curved.glb", Vector3(-4.2, 0.0, pole_z), Vector3(0, 90, 0), Vector3(5.4, 5.4, 5.4))
		Overworld3DHelper.spawn_glb(props_root, "res://assets/models/roads/light-curved.glb", Vector3(4.2, 0.0, pole_z - 5.0), Vector3(0, -90, 0), Vector3(5.4, 5.4, 5.4))
		# Thin catenary support wire + 3 warm lanterns
		Overworld3DHelper.add_decor_box(self, Vector3(0.0, 4.85, pole_z - 2.0), Vector3(8.4, 0.04, 0.04), Color("1e293b"))
		for li: int in range(-1, 2):
			var lx: float = float(li) * 2.4
			var ly: float = 4.68 if li == 0 else 4.76
			Overworld3DHelper.add_decor_box(self, Vector3(lx, ly + 0.16, pole_z - 2.0), Vector3(0.18, 0.06, 0.18), Color("0f172a"))
			Overworld3DHelper.add_decor_box(self, Vector3(lx, ly, pole_z - 2.0), Vector3(0.20, 0.28, 0.20), lantern_cols[posmod(pi + li + 1, 3)], 1.9)

	# Block 1: Starting Block Outdoor Cairo Ahwa + Parked Cargo Truck + Roadwork Barrier Cluster
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/urban/truck-green-cargo.glb", Vector3(-2.6, 0.0, 15.0), Vector3(0, 180, 0), Vector3(2.5, 2.5, 2.5))
	Overworld3DHelper.add_static_box(self, Vector3(-2.6, 1.1, 15.0), Vector3(2.2, 2.2, 5.2), Color.BLACK, true)
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/roads/construction-barrier.glb", Vector3(-2.4, 0.0, 10.6), Vector3(0, 18, 0), Vector3(2.3, 2.3, 2.3))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/roads/construction-cone.glb", Vector3(-1.5, 0.0, 11.4), Vector3(0, 0, 0), Vector3(2.2, 2.2, 2.2))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/roads/construction-cone.glb", Vector3(-3.1, 0.0, 11.2), Vector3(0, 0, 0), Vector3(2.2, 2.2, 2.2))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/roads/construction-light.glb", Vector3(-2.4, 0.0, 10.9), Vector3(0, 0, 0), Vector3(2.2, 2.2, 2.2))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/urban/detail-dumpster-closed.glb", Vector3(-8.1, 0.0, 9.2), Vector3(0, 90, 0), Vector3(2.2, 2.2, 2.2))

	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/commercial/detail-awning.glb", Vector3(7.8, 2.8, 19.2), Vector3(0, -90, 0), Vector3(3.4, 3.0, 3.0))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/tableRound.glb", Vector3(5.2, 0.05, 19.0), Vector3(0, 0, 0), Vector3(2.2, 2.2, 2.2))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/chair.glb", Vector3(6.2, 0.05, 19.0), Vector3(0, -90, 0), Vector3(2.2, 2.2, 2.2))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/chair.glb", Vector3(4.2, 0.05, 19.0), Vector3(0, 90, 0), Vector3(2.2, 2.2, 2.2))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/sideTable.glb", Vector3(4.8, 0.05, 20.4), Vector3(0, 0, 0), Vector3(2.1, 2.1, 2.1))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/radio.glb", Vector3(5.2, 0.85, 19.0), Vector3(0, -35, 0), Vector3(1.8, 1.8, 1.8))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/urban/detail-bench.glb", Vector3(-5.0, 0.05, 21.0), Vector3(0, 90, 0), Vector3(2.3, 2.3, 2.3))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/urban/tree-small.glb", Vector3(-5.6, 0.05, 13.0), Vector3(0, 25, 0), Vector3(3.4, 3.8, 3.4))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/urban/tree-park-large.glb", Vector3(6.0, 0.05, 13.5), Vector3(0, -20, 0), Vector3(3.2, 3.6, 3.2))

	# Block 2 West: CYBER EL-SA3ADA NET CAFÉ Realistic Framed Glass Storefront (x = -8.4, z = +1.5)
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/commercial/building-c.glb", Vector3(-11.8, 0.0, 1.5), Vector3(0, 90, 0), Vector3(6.2, 6.2, 6.2))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/commercial/detail-awning-wide.glb", Vector3(-7.6, 2.95, 1.5), Vector3(0, 90, 0), Vector3(4.6, 3.2, 3.2))
	Overworld3DHelper.add_glass_storefront(self, Vector3(-8.4, 0.04, 1.5), 90.0, Color("22d3ee"), 2.5, 2.8)
	Overworld3DHelper.add_decor_box(self, Vector3(-8.26, 3.35, 1.5), Vector3(0.28, 0.62, 4.55), Color("0f172a"))
	Overworld3DHelper.add_decor_box(self, Vector3(-8.18, 3.35, 1.5), Vector3(0.20, 0.48, 4.35), Color("22d3ee"), 1.6)
	Overworld3DHelper.add_label_3d(self, "CYBER EL-SA3ADA · NET CAFÉ", Vector3(-7.6, 4.75, 1.5), Color("22d3ee"), 44)
	_beacon_rings["net_cafe"] = Overworld3DHelper.add_floor_beacon(self, _cafe_beacon_pos + Vector3(0.0, 0.08, 0.0), Color("22d3ee"), 1.2)

	# Block 2 East: EL-ANAQA BOUTIQUE Realistic Framed Glass Storefront (x = +8.4, z = -3.0)
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/commercial/building-d.glb", Vector3(11.8, 0.0, -3.0), Vector3(0, -90, 0), Vector3(6.2, 6.2, 6.2))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/commercial/detail-awning-wide.glb", Vector3(7.6, 2.95, -3.0), Vector3(0, -90, 0), Vector3(4.6, 3.2, 3.2))
	Overworld3DHelper.add_glass_storefront(self, Vector3(8.4, 0.04, -3.0), -90.0, Color("10b981"), 2.5, 2.8)
	Overworld3DHelper.add_decor_box(self, Vector3(8.26, 3.35, -3.0), Vector3(0.28, 0.62, 4.55), Color("0f172a"))
	Overworld3DHelper.add_decor_box(self, Vector3(8.18, 3.35, -3.0), Vector3(0.20, 0.48, 4.35), Color("f59e0b"), 1.5)
	Overworld3DHelper.add_label_3d(self, "EL-ANAQA BOUTIQUE", Vector3(7.6, 4.75, -3.0), Color("4ade80"), 44)
	_beacon_rings["boutique"] = Overworld3DHelper.add_floor_beacon(self, _boutique_beacon_pos + Vector3(0.0, 0.08, 0.0), Color("4ade80"), 1.2)

	# Flanking commercial buildings + lit apartment windows & balconies for evening believability
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/commercial/building-a.glb", Vector3(-12.2, 0.0, 15.0), Vector3(0, 90, 0), Vector3(6.0, 6.0, 6.0))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/commercial/building-b.glb", Vector3(12.2, 0.0, 15.0), Vector3(0, -90, 0), Vector3(6.0, 6.0, 6.0))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/commercial/building-g.glb", Vector3(-12.2, 0.0, -16.5), Vector3(0, 90, 0), Vector3(6.0, 6.0, 6.0))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/commercial/building-h.glb", Vector3(12.2, 0.0, -16.5), Vector3(0, -90, 0), Vector3(6.0, 6.0, 6.0))
	for bz: float in [15.0, 1.5, -16.5]:
		for bx_sign: float in [-1.0, 1.0]:
			var wx: float = bx_sign * 8.95
			var z_shift: float = -4.5 if (bz == 1.5 and bx_sign > 0.0) else 0.0
			Overworld3DHelper.add_decor_box(self, Vector3(wx, 5.8, bz + z_shift), Vector3(0.10, 1.15, 1.35), Color("fde68a"), 0.85)
			Overworld3DHelper.add_decor_box(self, Vector3(wx, 8.6, bz + z_shift + 1.8), Vector3(0.10, 1.05, 1.2), Color("38bdf8") if bx_sign < 0 else Color("fb923c"), 0.65)
			Overworld3DHelper.spawn_glb(props_root, "res://assets/models/urban/balcony-type-a.glb", Vector3(bx_sign * 8.75, 5.1, bz + z_shift), Vector3(0, -90 if bx_sign < 0 else 90, 0), Vector3(2.4, 2.4, 2.4))

	# Block 3: Cairo Proposal Promenade -> North toward Farah's Villa
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/roads/traffic-light.glb", Vector3(-4.5, 0.0, -11.5), Vector3(0, 0, 0), Vector3(4.5, 4.5, 4.5))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/roads/construction-barrier.glb", Vector3(2.8, 0.0, -22.8), Vector3(0, -18, 0), Vector3(2.3, 2.3, 2.3))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/roads/construction-cone.glb", Vector3(2.2, 0.0, -21.8), Vector3(0, 0, 0), Vector3(2.2, 2.2, 2.2))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/commercial/detail-parasol-a.glb", Vector3(5.6, 0.0, -18.0), Vector3(0, 0, 0), Vector3(3.4, 3.4, 3.4))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/commercial/detail-parasol-b.glb", Vector3(-5.6, 0.0, -23.0), Vector3(0, 0, 0), Vector3(3.4, 3.4, 3.4))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/urban/tree-small.glb", Vector3(-5.8, 0.0, -29.0), Vector3(0, 0, 0), Vector3(3.5, 4.0, 3.5))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/urban/tree-small.glb", Vector3(5.8, 0.0, -29.0), Vector3(0, 0, 0), Vector3(3.5, 4.0, 3.5))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/roads/road-sign-street.glb", Vector3(-3.8, 0.0, -21.0), Vector3(0, 90, 0), Vector3(3.2, 3.2, 3.2))

	# Block 4: Farah's Family Apartment Building (z = -38.8)
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/commercial/building-skyscraper-b.glb", Vector3(0.0, 0.0, -44.2), Vector3(0, 0, 0), Vector3(6.8, 6.8, 6.8))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/rugRectangle.glb", Vector3(0.0, 0.06, -37.2), Vector3(0, 0, 0), Vector3(2.8, 1.8, 4.4))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/pottedPlant.glb", Vector3(-2.6, 0.0, -37.4), Vector3(0, 0, 0), Vector3(2.8, 2.8, 2.8))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/pottedPlant.glb", Vector3(2.6, 0.0, -37.4), Vector3(0, 0, 0), Vector3(2.8, 2.8, 2.8))
	Overworld3DHelper.add_glass_storefront(self, Vector3(0.0, 0.05, -40.2), 0.0, Color("f59e0b"), 2.5, 3.0)
	for lx: float in [-2.8, 2.8]:
		Overworld3DHelper.add_decor_box(self, Vector3(lx, 5.8, -40.7), Vector3(1.4, 1.15, 0.12), Color("fde68a"), 0.90)
	Overworld3DHelper.add_label_3d(self, "FARAH'S FAMILY BUILDING\n[E] RING SALON DOORBELL", Vector3(0.0, 4.6, -39.2), Color("fda4af"), 46)
	_beacon_rings["villa"] = Overworld3DHelper.add_floor_beacon(self, _villa_beacon_pos + Vector3(0.0, 0.07, 0.0), Color("fb7185"), 1.45)

	# Floating 3D Objective Diamond Marker guiding player dynamically
	_objective_marker = MeshInstance3D.new()
	var om := SphereMesh.new()
	om.radius = 0.34
	om.height = 0.68
	_objective_marker.mesh = om
	_objective_marker.scale = Vector3(1.0, 1.4, 1.0)
	var omat := StandardMaterial3D.new()
	omat.albedo_color = Color("fde047")
	omat.emission_enabled = true
	omat.emission = Color("fde047")
	omat.emission_energy_multiplier = 2.0
	_objective_marker.material_override = omat
	add_child(_objective_marker)

	# Invisible street containment walls on physics layer 4 (so Player3D camera SpringArm never clips on them!)
	Overworld3DHelper.add_static_box(self, Vector3(0.0, 2.0, 28.5), Vector3(22.0, 4.0, 1.0), Color.BLACK, true, 0.85, 4)
	Overworld3DHelper.add_static_box(self, Vector3(0.0, 2.0, -41.5), Vector3(22.0, 4.0, 1.0), Color.BLACK, true, 0.85, 4)
	Overworld3DHelper.add_static_box(self, Vector3(-9.2, 2.0, -6.5), Vector3(1.0, 4.0, 72.0), Color.BLACK, true, 0.85, 4)
	Overworld3DHelper.add_static_box(self, Vector3(9.2, 2.0, -6.5), Vector3(1.0, 4.0, 72.0), Color.BLACK, true, 0.85, 4)

	# Animated Gang Beasts Neighbors along the Cairo street
	var nb1: GangBeastsAvatar3D = Overworld3DHelper.spawn_gang_beasts_npc(self, GangBeastsAvatar3D.Preset.STREET_NEIGHBOR_A, Vector3(4.5, 0.0, 18.2), -55.0, false, "wave")
	var nb2: GangBeastsAvatar3D = Overworld3DHelper.spawn_gang_beasts_npc(self, GangBeastsAvatar3D.Preset.STREET_NEIGHBOR_B, Vector3(-4.8, 0.0, -18.5), 40.0, false, "idle")
	_npcs.append({"rig": nb1, "mode": "wave", "patrol": false})
	_npcs.append({"rig": nb2, "mode": "idle", "patrol": true, "base_z": -18.5})

	# Warm Cairo Dusk Lighting (6 shadowless OmniLights for crisp GPU FPS)
	Overworld3DHelper.add_point_light(self, Vector3(0.0, 4.5, 20.0), Color("fbbf24"), 2.0, 16.0)
	Overworld3DHelper.add_point_light(self, Vector3(5.4, 2.6, 19.5), Color("fb923c"), 1.8, 9.0)
	Overworld3DHelper.add_point_light(self, Vector3(-5.8, 3.2, 1.5), Color("22d3ee"), 2.6, 12.0)
	Overworld3DHelper.add_point_light(self, Vector3(5.8, 3.2, -3.0), Color("4ade80"), 2.4, 12.0)
	Overworld3DHelper.add_point_light(self, Vector3(0.0, 4.6, -18.0), Color("f59e0b"), 2.0, 15.0)
	Overworld3DHelper.add_point_light(self, Vector3(0.0, 3.6, -37.5), Color("fb7185"), 3.0, 14.0)


func _register_interactables() -> void:
	_zones.append({
		"id": "enter_net_cafe",
		"pos": _cafe_beacon_pos,
		"radius": 2.1,
		"prompt": "[E] Enter Cyber El-Sa3ada Net Café",
	})
	_zones.append({
		"id": "enter_boutique",
		"pos": _boutique_beacon_pos,
		"radius": 2.1,
		"prompt": "[E] Enter El-Anaqa Boutique (%d EGP in Wallet)" % GameState.egp_balance,
	})
	_zones.append({
		"id": "enter_family_salon",
		"pos": _villa_beacon_pos,
		"radius": 2.8,
		"prompt": "[E] Ring Bell at Farah's Family Building" if not GameState.is_cozy_mode() else "Cozy Raincheck Active — No Proposal Tonight!",
	})
	_zones.append({
		"id": "neighbor_1",
		"pos": Vector3(4.5, 0.0, 18.2),
		"radius": 2.4,
		"prompt": "[E] Chat with Kareem at the Ahwa",
	})
	_zones.append({
		"id": "neighbor_2",
		"pos": Vector3(-4.8, 0.0, -18.5),
		"radius": 2.4,
		"prompt": "[E] Ask Hany for Directions",
	})
	_zones.append({
		"id": "alley_dealer",
		"pos": _dealer_beacon_pos,
		"radius": 2.2,
		"prompt": Loc.bi("[E] Psst... Back-Alley Plug", "[E] بسسس... تاجر الزقاق السري"),
	})


func _build_hidden_alley_dealer() -> void:
	# Shadowy recessed purple-lit nook tucked behind Cyber El-Sa3ada Net Café!
	Overworld3DHelper.add_decor_box(self, Vector3(-8.2, 1.5, -7.8), Vector3(1.6, 3.0, 4.6), Color("161024"))
	Overworld3DHelper.add_decor_box(self, Vector3(-7.4, 2.75, -7.8), Vector3(0.18, 0.25, 1.6), Color("a855f7"), 1.6)
	Overworld3DHelper.add_point_light(self, Vector3(-7.2, 2.2, -7.8), Color("a855f7"), 2.2, 7.5)
	Overworld3DHelper.add_floor_beacon(self, _dealer_beacon_pos + Vector3(0.0, 0.05, 0.0), Color("a855f7"), 0.85)
	var dealer_rig: GangBeastsAvatar3D = Overworld3DHelper.spawn_gang_beasts_npc(self, GangBeastsAvatar3D.Preset.STREET_NEIGHBOR_B, _dealer_beacon_pos, 90.0, false, "idle")
	dealer_rig.name = "ShadyDealerRig"
	_npcs.append({"rig": dealer_rig, "mode": "idle", "patrol": false})
	Overworld3DHelper.add_label_3d(self, "???\n[E]", _dealer_beacon_pos + Vector3(0.0, 2.1, 0.0), Color("c084fc"), 30)
	# Layer-4 colliders on street trees & barrier so player can't walk through them
	Overworld3DHelper.add_static_box(self, Vector3(-5.8, 1.0, -29.0), Vector3(0.9, 2.0, 0.9), Color.BLACK, true, 0.85, 4)
	Overworld3DHelper.add_static_box(self, Vector3(5.8, 1.0, -29.0), Vector3(0.9, 2.0, 0.9), Color.BLACK, true, 0.85, 4)
	Overworld3DHelper.add_static_box(self, Vector3(2.8, 0.6, -22.8), Vector3(1.8, 1.2, 0.6), Color.BLACK, true, 0.85, 4)


func _build_dealer_shop_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "AlleyDealerLayer"
	layer.layer = 9
	add_child(layer)

	_dealer_panel = PanelContainer.new()
	_dealer_panel.visible = false
	_dealer_panel.theme = CyberTheme.get_theme()
	_dealer_panel.set_anchors_preset(Control.PRESET_CENTER)
	_dealer_panel.offset_left = -280.0
	_dealer_panel.offset_top = -205.0
	_dealer_panel.offset_right = 280.0
	_dealer_panel.offset_bottom = 205.0
	var sb: StyleBoxFlat = CyberTheme.create_racing_panel_style(Color("a855f7"), 0.96, 0.0)
	sb.border_width_left = 6
	sb.set_content_margin_all(18)
	_dealer_panel.add_theme_stylebox_override("panel", sb)
	layer.add_child(_dealer_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_dealer_panel.add_child(vbox)

	var hdr := Label.new()
	hdr.text = Loc.t("dealer_title")
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_color_override("font_color", Color("c084fc"))
	hdr.add_theme_font_size_override("font_size", 20)
	vbox.add_child(hdr)

	_dealer_status_lbl = Label.new()
	_dealer_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dealer_status_lbl.add_theme_color_override("font_color", Color("fde047"))
	_dealer_status_lbl.add_theme_font_size_override("font_size", 13)
	vbox.add_child(_dealer_status_lbl)

	_dealer_btn_espresso = Button.new()
	_dealer_btn_espresso.custom_minimum_size = Vector2(0, 44)
	_dealer_btn_espresso.pressed.connect(_buy_dealer_espresso)
	vbox.add_child(_dealer_btn_espresso)

	_dealer_btn_shisha = Button.new()
	_dealer_btn_shisha.custom_minimum_size = Vector2(0, 44)
	_dealer_btn_shisha.pressed.connect(_buy_dealer_shisha)
	vbox.add_child(_dealer_btn_shisha)

	_dealer_btn_dice = Button.new()
	_dealer_btn_dice.custom_minimum_size = Vector2(0, 44)
	_dealer_btn_dice.pressed.connect(_play_dealer_dice)
	vbox.add_child(_dealer_btn_dice)

	_dealer_btn_sticker = Button.new()
	_dealer_btn_sticker.custom_minimum_size = Vector2(0, 44)
	_dealer_btn_sticker.pressed.connect(_buy_dealer_sticker)
	vbox.add_child(_dealer_btn_sticker)

	var close_b := Button.new()
	close_b.text = Loc.t("close")
	close_b.custom_minimum_size = Vector2(0, 36)
	close_b.pressed.connect(func() -> void:
		_dealer_panel.visible = false
		if is_instance_valid(player):
			player.input_enabled = true
		SfxSynth.play("ui_click", 0.9, -8.0)
	)
	vbox.add_child(close_b)


func _refresh_dealer_shop_ui(note: String = "") -> void:
	if _dealer_panel == null:
		return
	_dealer_status_lbl.text = note if not note.is_empty() else (Loc.bi("Wallet: %d EGP  ·  Wait out cooldowns before visiting Farah!", "المحفظة: %d ج  ·  استنى المفعول يروح قبل ما تروح لفرح!") % GameState.egp_balance)
	var esp_cd: float = GameState.get_drug_cooldown("espresso")
	_dealer_btn_espresso.text = (Loc.bi("Sketchy Espresso (50 EGP) — +25% Brawl, 90s cooldown", "قهوة تركي مشبوهة (50 ج) — +25% خناق، مفعول 90ث")) if esp_cd <= 0.0 else (Loc.bi("Espresso BUZZ [COOLING: %ds]", "القهوة شغالة [باقي: %dث]") % int(ceil(esp_cd)))
	_dealer_btn_espresso.disabled = esp_cd > 0.0 or GameState.egp_balance < 50
	if _dealer_btn_shisha != null:
		var sh_cd: float = GameState.get_drug_cooldown("herbal_smoke")
		_dealer_btn_shisha.text = (Loc.bi("Mint-Shisha Mix (70 EGP) — +45% Magnet & Crit, 120s cooldown", "خلطة نعناع (70 ج) — +45% مغناطيس وكريت، مفعول 120ث")) if sh_cd <= 0.0 else (Loc.bi("Mint-Shisha HAZE [COOLING: %ds]", "دماغ النعناع شغال [باقي: %dث]") % int(ceil(sh_cd)))
		_dealer_btn_shisha.disabled = sh_cd > 0.0 or GameState.egp_balance < 70
	_dealer_btn_dice.text = ("%s — %s" % [Loc.t("dealer_dice"), Loc.t("dealer_dice_desc")]) if not GameState.dealer_dice_played else Loc.bi("Mystery Dice [ROLLED]", "زهر الزقاق [اتلعب]")
	_dealer_btn_dice.disabled = GameState.dealer_dice_played or GameState.egp_balance < 60
	_dealer_btn_sticker.text = ("%s — %s" % [Loc.t("dealer_sticker"), Loc.t("dealer_sticker_desc")]) if not GameState.dealer_fake_label_owned else Loc.bi("Fake Brand Sticker [OWNED]", "ستيكر البراند [معاك]")
	_dealer_btn_sticker.disabled = GameState.dealer_fake_label_owned or GameState.egp_balance < 80


func _open_dealer_shop() -> void:
	if _dealer_panel == null:
		return
	_refresh_dealer_shop_ui()
	_dealer_panel.visible = true
	if is_instance_valid(player):
		player.input_enabled = false


func _buy_dealer_espresso() -> void:
	if GameState.get_drug_cooldown("espresso") > 0.0 or GameState.egp_balance < 50:
		return
	GameState.spend_egp(50)
	GameState.activate_drug_effect("espresso", 90.0)
	SfxSynth.play("ui_confirm", 1.2, -6.0)
	_refresh_dealer_shop_ui(Loc.bi("BUZZED (90s)! Don't walk into Farah's home until it fades... unless?", "شغال 90ث! اوعى تدخل بيت فرح والمفعول لسه شغال... ولا تدخل؟"))


func _buy_dealer_shisha() -> void:
	if GameState.get_drug_cooldown("herbal_smoke") > 0.0 or GameState.egp_balance < 70:
		return
	GameState.spend_egp(70)
	GameState.activate_drug_effect("herbal_smoke", 120.0)
	SfxSynth.play("ui_confirm", 0.9, -6.0)
	_refresh_dealer_shop_ui(Loc.bi("FLOATING (120s)! +45% Magnet & +10% Crit. Wait it out or get COOKED!", "طاير 120ث! +45% مغناطيس وكريت. استنى يروح وإلا هتتفضح!"))


func _play_dealer_dice() -> void:
	if GameState.dealer_dice_played or GameState.egp_balance < 60:
		return
	GameState.dealer_dice_played = true
	SfxSynth.play("dealer_dice", 1.0, -6.0)
	if randf() < 0.5:
		GameState.deposit_arcade_pot(140)
		_refresh_dealer_shop_ui(Loc.bi("LUCKY ROLL! Won +140 EGP!", "حظك نار! كسبت +140 ج!"))
	else:
		GameState.spend_egp(60)
		_refresh_dealer_shop_ui(Loc.bi("Snake eyes... lost 60 EGP. Classic Cairo alley.", "خسرت 60 ج يا معلم... حظ أوفر!"))


func _buy_dealer_sticker() -> void:
	if GameState.dealer_fake_label_owned or GameState.egp_balance < 80:
		return
	GameState.spend_egp(80)
	GameState.dealer_fake_label_owned = true
	SfxSynth.play("ui_confirm", 0.95, -6.0)
	_refresh_dealer_shop_ui(Loc.bi("Sticker secured! Baba might squint at it in the salon...", "الستيكر معاك! بس خد بالك بابا بيدقق قوي..."))


func _process(delta: float) -> void:
	_time += delta
	_interact_lock = maxf(0.0, _interact_lock - delta)
	var is_moving: bool = player != null and Vector2(player.velocity.x, player.velocity.z).length() > 0.45
	if is_moving:
		_clock_grace = 0.0
		if controls_hint.visible:
			_walk_learn_time += delta
			if _walk_learn_time >= 3.0:
				GameState.controls_hint_learned = true
				controls_hint.visible = false
				wayfinder_banner.offset_top = 64.0
				wayfinder_banner.offset_bottom = 98.0
	else:
		_clock_grace = maxf(0.0, _clock_grace - delta)

	if _dealer_panel != null and _dealer_panel.visible:
		var esp_cd_live: float = GameState.get_drug_cooldown("espresso")
		var sh_cd_live: float = GameState.get_drug_cooldown("herbal_smoke")
		if _dealer_btn_espresso != null and esp_cd_live > 0.0:
			_dealer_btn_espresso.text = Loc.bi("Espresso BUZZ [COOLING: %ds]", "القهوة شغالة [باقي: %dث]") % int(ceil(esp_cd_live))
		if _dealer_btn_shisha != null and sh_cd_live > 0.0:
			_dealer_btn_shisha.text = Loc.bi("Mint-Shisha HAZE [COOLING: %ds]", "دماغ النعناع شغال [باقي: %dث]") % int(ceil(sh_cd_live))

	if _clock_grace <= 0.0 and not cutscene_box.visible and not confirm_dialog.visible and not GameState.is_cozy_mode():
		GameState.tick_global_clock(delta)

	var look_pt: Vector3 = (player.global_position + Vector3(0.0, 1.15, 0.0)) if player != null else Vector3.INF
	for entry: Dictionary in _npcs:
		var rig: GangBeastsAvatar3D = entry["rig"] as GangBeastsAvatar3D
		if not is_instance_valid(rig):
			continue
		if bool(entry.get("patrol", false)):
			var bz: float = float(entry["base_z"])
			var nz: float = bz + sin(_time * 0.7) * 3.2
			var dz: float = cos(_time * 0.7) * 3.2 * 0.7
			rig.position.z = nz
			rig.rotation.y = 0.0 if dz >= 0.0 else PI
			rig.update_locomotion(delta, Vector3(0.0, 0.0, dz), 0.0, true, false)
			for z: Dictionary in _zones:
				if str(z.get("id", "")) == "neighbor_2":
					z["pos"] = rig.position
		else:
			rig.update_npc_idle(delta, str(entry.get("mode", "idle")), look_pt)

	if player == null or cutscene_box.visible or confirm_dialog.visible:
		prompt_banner.visible = false
		return

	_update_wayfinder()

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
		if pid == "enter_boutique":
			prompt_label.text = "[E] Enter El-Anaqa Boutique (%d EGP in Clothes Wallet)" % GameState.egp_balance
		elif pid == "enter_villa" and GameState.is_on_drugs():
			prompt_label.text = Loc.bi("[E] Farah's Building  ⚠ STILL BUZZED (%ds — ENTER = COOKED!)", "[E] بيت فرح  ⚠ لسه شغال (%dث — هتتفضح!)") % int(ceil(GameState.get_max_drug_cooldown()))
		else:
			prompt_label.text = str(_active_zone.get("prompt", "[E] Interact"))

	if Input.is_action_just_pressed("interact") and _interact_lock <= 0.0 and not _active_zone.is_empty():
		GameState.controls_hint_learned = true
		controls_hint.visible = false
		_trigger_zone(str(_active_zone.get("id", "")))


func _update_wayfinder() -> void:
	var target_pos: Vector3 = _villa_beacon_pos
	var active_key: String = "villa"
	var goal_text: String = "Walk North to Farah's Family Building"
	var accent: Color = Color("fb7185")

	if GameState.is_cozy_mode():
		target_pos = _cafe_beacon_pos
		active_key = "net_cafe"
		goal_text = "Cozy Mode · Enter Cyber El-Sa3ada Net Café"
		accent = Color("22d3ee")
	elif GameState.total_egp_earned <= 0 or (GameState.owned_outfit_pieces.is_empty() and GameState.egp_balance < 25):
		target_pos = _cafe_beacon_pos
		active_key = "net_cafe"
		goal_text = "Cyber El-Sa3ada Net Café (West Door)"
		accent = Color("22d3ee")
	elif GameState.owned_outfit_pieces.is_empty() and GameState.egp_balance >= 25:
		target_pos = _boutique_beacon_pos
		active_key = "boutique"
		goal_text = "El-Anaqa Boutique · Outfits (East Door)"
		accent = Color("4ade80")
	else:
		target_pos = _villa_beacon_pos
		active_key = "villa"
		goal_text = "Farah's Family Building"
		if not GameState.has_sweets_box and GameState.egp_balance >= 60:
			goal_text += " (+Sweets?)"
		accent = Color("fbbf24")

	for bk: String in _beacon_rings.keys():
		var ring: MeshInstance3D = _beacon_rings[bk]
		if is_instance_valid(ring):
			var is_active_b: bool = (bk == active_key)
			var sc: float = (1.06 + 0.10 * sin(_time * 4.5)) if is_active_b else 0.90
			ring.scale = Vector3(sc, 1.0, sc)
			var rmat := ring.material_override as StandardMaterial3D
			if rmat != null:
				rmat.emission_energy_multiplier = 2.4 if is_active_b else 0.65

	if _objective_marker != null and is_instance_valid(_objective_marker):
		_objective_marker.position = target_pos + Vector3(0.0, 2.35 + 0.24 * sin(_time * 3.4), 0.0)
		_objective_marker.rotation.y = _time * 1.8
		var omat := _objective_marker.material_override as StandardMaterial3D
		if omat != null:
			omat.albedo_color = accent
			omat.emission = accent

	var delta_xz := Vector2(target_pos.x - player.position.x, target_pos.z - player.position.z)
	var dist_m: int = int(round(delta_xz.length()))
	var arrow: String = "GOAL"
	if delta_xz.length_squared() >= 0.05:
		var yaw: float = player.get_camera_yaw()
		var fwd := Vector2(-sin(yaw), -cos(yaw)).normalized()
		var right := Vector2(cos(yaw), -sin(yaw)).normalized()
		var local_dir := Vector2(delta_xz.normalized().dot(right), delta_xz.normalized().dot(fwd))
		var ang: float = atan2(local_dir.x, local_dir.y)
		var arrows: Array[String] = ["FWD", "FWD-R", "RIGHT", "BACK-R", "BACK", "BACK-L", "LEFT", "FWD-L"]
		arrow = arrows[posmod(int(round(ang / (TAU / 8.0))), 8)]

	wayfinder_banner.visible = _active_zone.is_empty()
	wayfinder_label.text = "%s %dm · %s" % [arrow, dist_m, goal_text]
	if accent != _last_wf_accent:
		_last_wf_accent = accent
		wayfinder_label.add_theme_color_override("font_color", accent)
		wayfinder_banner.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(accent, 0.90, -0.03))


func _trigger_zone(zone_id: String) -> void:
	match zone_id:
		"enter_net_cafe":
			SfxSynth.play("doorbell", 1.1, -6.0)
			GameState.net_cafe_visited = true
			GameState.return_to_cabinet_spawn = false
			SceneRouter.go_to("net_cafe_3d")
		"enter_boutique":
			SfxSynth.play("doorbell", 1.0, -6.0)
			GameState.boutique_visited = true
			SceneRouter.go_to("boutique_3d")
		"enter_family_salon":
			if GameState.is_cozy_mode():
				shared_hud.show_farah_chat("Cozy Raincheck today — no proposal deadline! Head back inside Cyber El-Sa3ada.", "cozy_no_visit")
				return
			SfxSynth.play("ui_click")
			player.input_enabled = false
			var style_label: String = "Smart Casual"
			match GameState.get_order_axis():
				GameState.OrderAxis.LAWFUL:
					style_label = "Formal"
				GameState.OrderAxis.CHAOTIC:
					style_label = "Wild"
			var earn_pct: int = int(round(clampf(float(GameState.total_egp_earned) / maxf(1.0, float(GameState.max_possible_egp)), 0.0, 2.0) * 100.0))
			confirm_dialog.open(
				"Enter Farah's Family Salon?",
				"Outfit: %s | Sweets: %s | Earned: %d EGP (%d%% — 70%%+ = Good Verdict)\nReady to meet Baba & Mama?" % [
					style_label, "Yes" if GameState.has_sweets_box else "No", GameState.total_egp_earned, earn_pct
				],
				"Ring Bell!"
			)
		"neighbor_1":
			SfxSynth.play("ui_confirm", 1.05, -8.0)
			var msg1: String = Loc.bi("Kareem: \"Ya Youssef! Cyber El-Sa3ada is just north on your left — Ammo Sayed upgraded CRT-04 with Brawlhalla punches!\"", "كريم: \"يا يوسف! سايبر السعادة قدامك على الشمال — عم سيد ظبط جهاز الأركيد بخناق برولهالا!\"")
			if not GameState.owned_outfit_pieces.is_empty():
				msg1 = Loc.bi("Kareem: \"Looking sharp, ya 'arees! Don't forget El-Abd sweets from Ammo Adel before walking up to Farah's!\"", "كريم: \"ألف مبروك يا عريس! متنساش حلويات العبد قبل ما تطلع لفرح!\"")
			shared_hud.show_farah_chat(msg1, "", Loc.bi("● KAREEM", "● كريم"), PortraitRig.Character.AMMO_SAYED)
		"neighbor_2":
			SfxSynth.play("ui_confirm", 1.0, -8.0)
			shared_hud.show_farah_chat(Loc.bi("Hany: \"Farah's building is the tall lit lobby straight ahead at the end of the avenue — good luck, ya hero!\"", "هاني: \"عمارة فرح قدامك في آخر الشارع — بالتوفيق يا بطل!\""), "", Loc.bi("● HANY", "● هاني"), PortraitRig.Character.SHOPKEEPER)
		"alley_dealer":
			GameState.discovered_alley_dealer = true
			if is_instance_valid(player):
				player.input_enabled = false
			var d_beats: Array[Dictionary] = [
				{
					"speaker": Loc.bi("Back-Alley Plug", "تاجر الزقاق السري"),
					"side": "right",
					"char": PortraitRig.Character.SHADY_DEALER,
					"emotion": PortraitRig.Emotion.HAPPY,
					"drama": "hold_it",
					"callout": Loc.t("callout_hold_it"),
					"text": Loc.bi("Psst... ya prince. Arcade kicking your teeth in? Or need a 'totally authentic' Milan tag for Baba?", "بسسس... يا برنس. الأركيد مبهدلك؟ ولا عايز تيكيت ميلانو مضروب لعمك؟"),
				},
			]
			cutscene_box.cutscene_finished.connect(_on_dealer_cutscene_done, CONNECT_ONE_SHOT)
			cutscene_box.play_beats(d_beats)


func _on_dealer_cutscene_done() -> void:
	_open_dealer_shop()


func _on_villa_confirm_accepted() -> void:
	SfxSynth.play("doorbell", 1.0, -5.0)
	SceneRouter.go_to("family_salon_3d")
