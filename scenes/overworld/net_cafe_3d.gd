extends Node3D
## Detailed, Moody, Believable 3D Interior of Cyber El-Sa3ada Net Café (18m x 14m).
## Dark cyber-slate tiles make RGB LAN PC stations, glowing screens, ahwa counter,
## spinning ceiling fans, seated Gang Beasts patrons, and CRT-04 shrine pop cleanly.

@onready var props_root: Node3D = $PropsRoot
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var prompt_banner: PanelContainer = %PromptBanner
@onready var prompt_label: Label = %PromptLabel
@onready var controls_hint: PanelContainer = %ControlsHint
@onready var shared_hud: SharedHUD = %SharedHUD
@onready var cutscene_box: CutsceneBox = %CutsceneBox

var player: Player3D = null
var _zones: Array[Dictionary] = []
var _active_zone: Dictionary = {}
var _cabinet_screen_mat: StandardMaterial3D = null
var _switch_led_mats: Array[StandardMaterial3D] = []
var _ceiling_fans: Array[Node3D] = []
var _npcs: Array[Dictionary] = []
var _time: float = 0.0
var _interact_lock: float = 0.35


func _ready() -> void:
	GameState.current_zone_label = "Cozy · Cyber El-Sa3ada Net Café" if GameState.is_cozy_mode() else "Cyber El-Sa3ada Net Café"
	CyberTheme.attach_vignette_layer(self, 0.38, 0.04, 4)
	shared_hud.refresh_all()
	shared_hud.set_minigame_timer_visible(false)
	shared_hud.set_task_list_visible(true)
	prompt_banner.theme = CyberTheme.get_theme()
	prompt_banner.add_theme_stylebox_override("panel", CyberTheme.create_racing_panel_style(Color("22d3ee"), 0.94, -0.05))
	controls_hint.visible = false

	_build_net_cafe_interior()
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
	var from_cab: bool = GameState.return_to_cabinet_spawn
	if from_cab:
		GameState.return_to_cabinet_spawn = false
		player.position = Vector3(0.0, 0.25, -2.7)
		player.set_camera_yaw(PI)
		add_child(player)
		player.model_root.rotation.y = 0.0
	else:
		player.position = Vector3(0.0, 0.25, 3.0)
		player.set_camera_yaw(0.0)
		add_child(player)
		player.model_root.rotation.y = PI
	player.set_indoor_camera(3.95, -0.24)


func _build_net_cafe_interior() -> void:
	# 1. Moody dark cyber charcoal floor slab (single crisp tinted surface + subtle tile seams = fast CPU & rich contrast!)
	Overworld3DHelper.add_static_box(self, Vector3(0.0, -0.25, 0.0), Vector3(19.0, 0.5, 15.0), Color("111827"), false, 0.78)
	for xi: int in range(-4, 4):
		for zi: int in range(-3, 4):
			var tile: Node3D = Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/floorFull.glb", Vector3(float(xi) * 2.4, -0.10, float(zi) * 2.4), Vector3(0, 0, 0), Vector3(2.4, 2.4, 2.4))
			Overworld3DHelper.set_subtree_material(tile, Color("1a2233"), 0.76, 0.06)

	Overworld3DHelper.add_static_box(self, Vector3(-9.0, 2.1, 0.0), Vector3(0.5, 4.2, 14.4), Color("131b2e"))
	Overworld3DHelper.add_static_box(self, Vector3(9.0, 2.1, 0.0), Vector3(0.5, 4.2, 14.4), Color("131b2e"))
	Overworld3DHelper.add_static_box(self, Vector3(0.0, 2.1, -7.2), Vector3(18.4, 4.2, 0.5), Color("0e1526"))
	# Sealed front entrance wall + lintel + frosted glass exit door (camera SpringArm stays cleanly indoors!)
	Overworld3DHelper.add_static_box(self, Vector3(-5.5, 2.1, 7.2), Vector3(7.4, 4.2, 0.5), Color("131b2e"))
	Overworld3DHelper.add_static_box(self, Vector3(5.5, 2.1, 7.2), Vector3(7.4, 4.2, 0.5), Color("131b2e"))
	Overworld3DHelper.add_static_box(self, Vector3(0.0, 3.45, 7.2), Vector3(3.8, 1.5, 0.5), Color("131b2e"))
	Overworld3DHelper.add_static_box(self, Vector3(0.0, 1.35, 7.28), Vector3(3.6, 2.7, 0.16), Color.BLACK, true)
	Overworld3DHelper.add_glass_storefront(self, Vector3(0.0, 0.02, 7.05), 180.0, Color("f59e0b"), 2.5, 2.7)
	Overworld3DHelper.add_static_box(self, Vector3(0.0, 4.3, 0.0), Vector3(18.8, 0.35, 14.8), Color("090e1a"))

	# Wall paneling trims + split overhead neon strips clear of ceiling fans (at x = ±3.2)
	for px: float in [-8.65, 8.65]:
		for pz: float in [-5.0, -1.6, 1.8, 5.0]:
			var pnl: Node3D = Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/paneling.glb", Vector3(px, 0.02, pz), Vector3(0, 90 if px < 0 else -90, 0), Vector3(2.4, 2.8, 2.4))
			Overworld3DHelper.set_subtree_material(pnl, Color("1d283d"), 0.72)
	Overworld3DHelper.add_decor_box(self, Vector3(-3.2, 3.92, -1.5), Vector3(0.18, 0.10, 9.6), Color("22d3ee"), 1.6)
	Overworld3DHelper.add_decor_box(self, Vector3(3.2, 3.92, -1.5), Vector3(0.18, 0.10, 9.6), Color("f59e0b"), 1.5)

	# 2 spinning 3D ceiling fans along clean center axis
	for fz: float in [-2.4, 2.6]:
		var fan: Node3D = Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/ceilingFan.glb", Vector3(0.0, 4.05, fz), Vector3(0, 0, 0), Vector3(2.6, 2.6, 2.6))
		if fan != null:
			_ceiling_fans.append(fan)

	# Raised visible Persian runner rug (y = 0.035) leading straight toward CRT-04 shrine
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/rugRectangle.glb", Vector3(-1.3, 0.035, 3.2), Vector3(0, 0, 0), Vector3(2.6, 2.0, 5.2))

	# 2. Cashier & Ahwa Bar Counter (Front-left) + Ammo Sayed + Colliders + Ahwa cups
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/kitchenBar.glb", Vector3(-5.8, 0.02, 4.2), Vector3(0, 90, 0), Vector3(2.5, 2.4, 2.4))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/kitchenBarEnd.glb", Vector3(-5.8, 0.02, 2.0), Vector3(0, 90, 0), Vector3(2.5, 2.4, 2.4))
	Overworld3DHelper.add_static_box(self, Vector3(-6.2, 0.65, 3.6), Vector3(1.6, 1.3, 4.4), Color.BLACK, true)
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/kitchenCoffeeMachine.glb", Vector3(-7.6, 0.95, 4.8), Vector3(0, 90, 0), Vector3(2.4, 2.4, 2.4))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/kitchenFridge.glb", Vector3(-7.8, 0.02, 2.4), Vector3(0, 90, 0), Vector3(2.4, 2.4, 2.4))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/computerScreen.glb", Vector3(-5.9, 0.95, 3.8), Vector3(0, 90, 0), Vector3(2.2, 2.2, 2.2))
	Overworld3DHelper.add_decor_box(self, Vector3(-5.9, 1.32, 3.8), Vector3(0.06, 0.40, 0.58), Color("38bdf8"), 1.3)
	Overworld3DHelper.add_decor_box(self, Vector3(-8.5, 2.5, 4.0), Vector3(0.14, 0.95, 2.5), Color("f59e0b"), 0.85)
	Overworld3DHelper.add_label_3d(self, "1 HR: 15 EGP  |  SHAI: 10 EGP\nCRT-04: GAMBLE & WIN!", Vector3(-8.35, 2.5, 4.0), Color("090d16"), 28, false, Color("fef08a"), 90.0)

	var sayed: GangBeastsAvatar3D = Overworld3DHelper.spawn_gang_beasts_npc(self, GangBeastsAvatar3D.Preset.AMMO_SAYED, Vector3(-7.1, 0.02, 3.8), 85.0, false, "wave")
	_npcs.append({"rig": sayed, "mode": "idle"})
	Overworld3DHelper.add_label_3d(self, "AMMO SAYED\n[E] Talk", Vector3(-7.1, 2.15, 3.8), Color("fde68a"), 36)

	# Wall LAN Network Switch Rack + blinking LEDs along West cable conduit
	Overworld3DHelper.add_decor_box(self, Vector3(-8.62, 2.15, -2.5), Vector3(0.24, 0.75, 1.15), Color("0f172a"))
	Overworld3DHelper.add_decor_box(self, Vector3(-8.66, 1.80, -2.5), Vector3(0.08, 0.08, 8.8), Color("334155"))
	for li: int in range(4):
		var led_mat := StandardMaterial3D.new()
		led_mat.albedo_color = Color("34d399")
		led_mat.emission_enabled = true
		led_mat.emission = Color("34d399") if li % 2 == 0 else Color("22d3ee")
		led_mat.emission_energy_multiplier = 2.0
		var led := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.05, 0.06, 0.06)
		led.mesh = bm
		led.material_override = led_mat
		led.position = Vector3(-8.48, 2.22, -2.85 + float(li) * 0.22)
		add_child(led)
		_switch_led_mats.append(led_mat)

	# 3. 8 Aligned LAN Gaming PC Stations + 4 Seated Typing Gang Beasts Patrons + Row Colliders
	Overworld3DHelper.add_static_box(self, Vector3(-6.8, 0.6, -2.7), Vector3(2.2, 1.2, 8.4), Color.BLACK, true)
	Overworld3DHelper.add_static_box(self, Vector3(6.8, 0.6, -2.7), Vector3(2.2, 1.2, 8.4), Color.BLACK, true)
	var screen_cols: Array[Color] = [Color("22d3ee"), Color("34d399"), Color("f59e0b"), Color("a855f7")]
	var patron_presets: Array[GangBeastsAvatar3D.Preset] = [
		GangBeastsAvatar3D.Preset.CAFE_PATRON_A,
		GangBeastsAvatar3D.Preset.CAFE_PATRON_B,
		GangBeastsAvatar3D.Preset.CAFE_PATRON_C,
		GangBeastsAvatar3D.Preset.CAFE_PATRON_A,
	]
	var station_z_list: Array[float] = [0.2, -1.7, -3.6, -5.5]
	var patron_slot: int = 0
	for si: int in range(station_z_list.size()):
		var sz: float = station_z_list[si]
		for side_sign: float in [-1.0, 1.0]:
			var sx: float = side_sign * 7.2
			var face_deg: float = 90.0 if side_sign < 0.0 else -90.0
			var inward: float = -side_sign
			var z_desk_shift: float = 0.80 if side_sign < 0.0 else -0.80
			Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/desk.glb", Vector3(sx, 0.02, sz + z_desk_shift), Vector3(0, face_deg, 0), Vector3(2.3, 2.3, 2.3))
			Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/computerScreen.glb", Vector3(sx + inward * 0.25, 0.90, sz), Vector3(0, face_deg, 0), Vector3(2.3, 2.3, 2.3))
			Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/computerKeyboard.glb", Vector3(sx + inward * 0.62, 0.89, sz), Vector3(0, face_deg, 0), Vector3(2.2, 2.2, 2.2))
			Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/computerMouse.glb", Vector3(sx + inward * 0.62, 0.89, sz + 0.32), Vector3(0, face_deg, 0), Vector3(2.2, 2.2, 2.2))
			Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/speakerSmall.glb", Vector3(sx + inward * 0.30, 0.90, sz - 0.45), Vector3(0, face_deg, 0), Vector3(2.0, 2.0, 2.0))
			Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/chairDesk.glb", Vector3(sx + inward * 1.25, 0.02, sz), Vector3(0, face_deg + 180.0, 0), Vector3(2.3, 2.3, 2.3))
			var sc_col: Color = screen_cols[(si + (0 if side_sign < 0.0 else 2)) % screen_cols.size()]
			Overworld3DHelper.add_decor_box(self, Vector3(sx + inward * 0.30, 1.32, sz), Vector3(0.05, 0.38, 0.62), sc_col, 1.35)
			Overworld3DHelper.add_decor_box(self, Vector3(sx + inward * 0.32, 0.32, sz + 0.52), Vector3(0.30, 0.54, 0.44), Color("0f172a"))
			Overworld3DHelper.add_decor_box(self, Vector3(sx + inward * 0.48, 0.32, sz + 0.52), Vector3(0.04, 0.42, 0.34), sc_col, 1.2)

			if (si + (0 if side_sign < 0.0 else 1)) % 2 == 0 and patron_slot < patron_presets.size():
				var patron := Overworld3DHelper.spawn_gang_beasts_npc(
					self,
					patron_presets[patron_slot],
					Vector3(sx + inward * 1.20, 0.14, sz),
					-face_deg,
					true,
					"sit_type"
				)
				_npcs.append({"rig": patron, "mode": "sit_type"})
				patron_slot += 1

	# 4. Cozy Lounge & Wall-Mounted Football TV Corner + Steaming Ahwa Cups + Bookshelf
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/loungeSofa.glb", Vector3(6.2, 0.02, 4.4), Vector3(0, -135, 0), Vector3(2.3, 2.3, 2.3))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/tableCoffee.glb", Vector3(5.0, 0.02, 3.6), Vector3(0, 0, 0), Vector3(2.2, 2.2, 2.2))
	Overworld3DHelper.add_static_box(self, Vector3(5.6, 0.55, 4.0), Vector3(2.8, 1.1, 2.6), Color.BLACK, true)
	# Tea glasses tray on coffee table
	Overworld3DHelper.add_decor_box(self, Vector3(5.5, 0.58, 3.2), Vector3(0.45, 0.04, 0.32), Color("d97706"))
	Overworld3DHelper.add_decor_box(self, Vector3(5.42, 0.68, 3.16), Vector3(0.10, 0.16, 0.10), Color("fbbf24"), 0.5)
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/televisionModern.glb", Vector3(8.5, 1.85, 4.4), Vector3(0, -90, 0), Vector3(2.6, 2.6, 2.6))
	Overworld3DHelper.add_decor_box(self, Vector3(8.4, 2.2, 4.4), Vector3(0.06, 0.78, 1.32), Color("16a34a"), 1.0)

	var bc: Node3D = Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/bookcaseOpen.glb", Vector3(4.5, 0.02, -6.5), Vector3(0, 0, 0), Vector3(2.3, 2.3, 2.3))
	Overworld3DHelper.set_subtree_material(bc, Color("334155"), 0.72)
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/books.glb", Vector3(4.7, 0.92, -6.3), Vector3(0, 0, 0), Vector3(2.2, 2.2, 2.2))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/trashcan.glb", Vector3(-4.2, 0.02, -6.4), Vector3(0, 0, 0), Vector3(2.4, 2.4, 2.4))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/pottedPlant.glb", Vector3(-2.4, 0.02, 5.8), Vector3(0, 0, 0), Vector3(2.6, 2.6, 2.6))
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/pottedPlant.glb", Vector3(2.4, 0.02, 5.8), Vector3(0, 0, 0), Vector3(2.6, 2.6, 2.6))

	# Framed Back-Wall Cairo LAN Tournament Posters
	Overworld3DHelper.add_decor_box(self, Vector3(-2.6, 2.3, -6.9), Vector3(1.6, 1.05, 0.06), Color("090d16"))
	Overworld3DHelper.add_decor_box(self, Vector3(-2.6, 2.3, -6.85), Vector3(1.4, 0.85, 0.06), Color("ff551a"), 0.7)
	Overworld3DHelper.add_label_3d(self, "CAIRO LAN\nCHAMPIONS", Vector3(-2.6, 2.3, -6.78), Color("fef08a"), 24, false)
	Overworld3DHelper.add_decor_box(self, Vector3(2.6, 2.3, -6.9), Vector3(1.6, 1.05, 0.06), Color("090d16"))
	Overworld3DHelper.add_decor_box(self, Vector3(2.6, 2.3, -6.85), Vector3(1.4, 0.85, 0.06), Color("22d3ee"), 0.7)
	Overworld3DHelper.add_label_3d(self, "EL-SA3ADA\nARCADE VIP", Vector3(2.6, 2.3, -6.78), Color("090d16"), 24, false, Color("22d3ee"))

	# 5. Centerpiece CRT-04 Arcade Cabinet Shrine (Back-center x = 0.0, z = -5.6) + Collider
	_build_arcade_cabinet_shrine(Vector3(0.0, 0.0, -5.6))

	# Flush Exit Marquee on lintel facing into café
	Overworld3DHelper.add_decor_box(self, Vector3(0.0, 2.86, 6.94), Vector3(2.3, 0.36, 0.06), Color("f59e0b"), 1.0)
	Overworld3DHelper.add_label_3d(self, "EXIT -> CAIRO STREET\n[E] STEP OUTSIDE", Vector3(0.0, 2.28, 6.88), Color("fde68a"), 32, false, Color("090d16"), 180.0)
	Overworld3DHelper.add_floor_beacon(self, Vector3(0.0, 0.035, 6.0), Color("f59e0b"), 1.05)

	# Interior Moody Cyber Lighting (5 tuned lights)
	Overworld3DHelper.add_point_light(self, Vector3(-5.8, 3.2, 3.6), Color("f59e0b"), 1.6, 10.0)
	Overworld3DHelper.add_point_light(self, Vector3(-6.2, 2.8, -2.5), Color("22d3ee"), 1.5, 9.0)
	Overworld3DHelper.add_point_light(self, Vector3(6.2, 2.8, -2.5), Color("a855f7"), 1.5, 9.0)
	Overworld3DHelper.add_point_light(self, Vector3(0.0, 2.6, -4.8), Color("ff551a"), 2.1, 9.0)
	Overworld3DHelper.add_point_light(self, Vector3(5.6, 2.8, 4.4), Color("34d399"), 1.3, 8.0)


func _build_arcade_cabinet_shrine(pos: Vector3) -> void:
	Overworld3DHelper.add_static_box(self, pos + Vector3(0.0, 1.12, 0.0), Vector3(1.6, 2.28, 1.1), Color.BLACK, true)
	Overworld3DHelper.spawn_glb(props_root, "res://assets/models/furniture/stoolBar.glb", pos + Vector3(0.0, 0.02, 1.4), Vector3(0, 0, 0), Vector3(2.2, 2.2, 2.2))

	Overworld3DHelper.add_decor_box(self, pos + Vector3(0.0, 1.12, 0.0), Vector3(1.56, 2.28, 0.96), Color("0c0e17"))
	Overworld3DHelper.add_decor_box(self, pos + Vector3(0.0, 2.04, 0.45), Vector3(1.38, 0.26, 0.14), Color("22d3ee"), 1.6)
	Overworld3DHelper.add_decor_box(self, pos + Vector3(0.0, 0.98, 0.56), Vector3(1.44, 0.14, 0.48), Color("161b2a"))
	Overworld3DHelper.add_decor_box(self, pos + Vector3(-0.36, 1.10, 0.62), Vector3(0.10, 0.18, 0.10), Color("fde047"), 1.3)
	Overworld3DHelper.add_decor_box(self, pos + Vector3(0.28, 1.07, 0.62), Vector3(0.09, 0.05, 0.09), Color("ff2e63"), 1.3)
	Overworld3DHelper.add_decor_box(self, pos + Vector3(0.42, 1.07, 0.60), Vector3(0.09, 0.05, 0.09), Color("22d3ee"), 1.3)

	var screen := MeshInstance3D.new()
	var scr_box := BoxMesh.new()
	scr_box.size = Vector3(1.18, 0.84, 0.08)
	screen.mesh = scr_box
	_cabinet_screen_mat = StandardMaterial3D.new()
	_cabinet_screen_mat.albedo_color = Color("ff551a")
	_cabinet_screen_mat.emission_enabled = true
	_cabinet_screen_mat.emission = Color("ff551a")
	_cabinet_screen_mat.emission_energy_multiplier = 2.0
	screen.material_override = _cabinet_screen_mat
	screen.position = pos + Vector3(0.0, 1.48, 0.47)
	add_child(screen)

	Overworld3DHelper.add_floor_beacon(self, pos + Vector3(0.0, 0.035, 1.25), Color("22d3ee"), 1.25)
	var shrine_txt: String = "CRT-04 ARCADE RIG"
	if GameState.best_wave_record > 0:
		shrine_txt += "\nHI: W%02d · %d EGP" % [GameState.best_wave_record, GameState.best_pot_record]
	Overworld3DHelper.add_label_3d(self, shrine_txt, pos + Vector3(0.0, 2.75, 0.0), Color("ffedd5"), 42, true, Color("7c2d12"))


func _register_interactables() -> void:
	_zones.append({
		"id": "arcade_rig",
		"pos": Vector3(0.0, 0.0, -4.2),
		"radius": 2.4,
		"prompt": "[E] JACK INTO CAFÉ ARCADE (Gamble for EGP!)",
	})
	_zones.append({
		"id": "ammo_sayed",
		"pos": Vector3(-5.0, 0.0, 3.8),
		"radius": 2.4,
		"prompt": "[E] Talk to Ammo Sayed",
	})
	_zones.append({
		"id": "exit_to_street",
		"pos": Vector3(0.0, 0.0, 5.8),
		"radius": 1.7,
		"prompt": "[E] Step Outside to Cairo Street",
	})


func _process(delta: float) -> void:
	_time += delta
	_interact_lock = maxf(0.0, _interact_lock - delta)
	if not cutscene_box.visible and not GameState.is_cozy_mode():
		GameState.tick_global_clock(delta)

	for fan: Node3D in _ceiling_fans:
		if is_instance_valid(fan):
			fan.rotation.y += delta * 6.5

	if _cabinet_screen_mat != null:
		_cabinet_screen_mat.emission_energy_multiplier = 1.65 + 0.45 * sin(_time * 12.0)

	for li: int in range(_switch_led_mats.size()):
		_switch_led_mats[li].emission_energy_multiplier = 2.0 if int(floor(_time * 5.0 + float(li))) % 2 == 0 else 0.4

	var look_pt: Vector3 = (player.global_position + Vector3(0.0, 1.15, 0.0)) if player != null else Vector3.INF
	for entry: Dictionary in _npcs:
		var rig: GangBeastsAvatar3D = entry["rig"] as GangBeastsAvatar3D
		if is_instance_valid(rig):
			var mode_s: String = str(entry.get("mode", "idle"))
			rig.update_npc_idle(delta, mode_s, Vector3.INF if mode_s == "sit_type" else look_pt)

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
		"arcade_rig":
			SfxSynth.play("door_open", 1.1, -6.0)
			GameState.return_to_cabinet_spawn = true
			SceneRouter.go_to("arcade")
		"ammo_sayed":
			SfxSynth.play("ui_confirm")
			player.input_enabled = false
			var line: String = ""
			if GameState.is_cozy_mode():
				line = "Cozy raincheck day, Youssef! Free shai on the house — shatter CRT waves till sunrise!"
			elif GameState.late_tier != GameState.LateTier.ON_TIME:
				line = "Ya ibni you are ALREADY LATE! Step outside right now, grab an outfit at El-Anaqa Boutique, and RUN north to Farah's!"
			else:
				line = "Ahlan Youssef! Step up to CRT-04 at the back — smash enemies, shatter Crystal Towers to bank EGP, and pump your Brawlhalla stats!"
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
		"exit_to_street":
			SfxSynth.play("doorbell", 1.0, -7.0)
			GameState.overworld_spawn_id = "from_cafe"
			SceneRouter.go_to("overworld_3d")
