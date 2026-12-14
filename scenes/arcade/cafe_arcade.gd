extends Control
## The Café Arcade: 2D Procedural Platform-Fighter Roguelike framed in a physical CRT Arcade Cabinet.
## - Internal 640x360 pixel buffer stretched crisp 2x into curved CRT viewport (1184x644)
## - Unified Retro Lo-Fi Dark Fantasy UI across HUD, Pager Overtime, Fast-Draft, Card Forge & Modals
## - Smart Auto-Aim with neon lock reticle (optional manual RMB override)

const FAST_DRAFT_DURATION: float = 8.0
const VIEW_W: float = 600.0
const VIEW_H: float = 322.0

enum PendingModal {
	NONE,
	CASH_OUT,
	FORGE_CONFIRM,
}

@onready var crt_frame: PanelContainer = %CRTFrame
@onready var viewport_container: SubViewportContainer = %ArcadeViewportContainer
@onready var arcade_viewport: SubViewport = %ArcadeViewport

@onready var retro_hud: Control = %RetroHUD
@onready var top_left_panel: PanelContainer = %TopLeftPanel
@onready var hp_wave_label: Label = %HpWaveLabel
@onready var orbs_hud_label: Label = %OrbsHudLabel
@onready var boss_hud_panel: PanelContainer = %BossHudPanel
@onready var boss_name_label: Label = %BossNameLabel
@onready var boss_hp_bar: ProgressBar = %BossHpBar
@onready var top_right_panel: PanelContainer = %TopRightPanel
@onready var egp_hud_label: Label = %EgpHudLabel
@onready var clock_hud_label: Label = %ClockHudLabel
@onready var pager_alert_panel: PanelContainer = %PagerAlertPanel
@onready var pager_label: Label = %PagerLabel
@onready var bottom_strip_panel: PanelContainer = %BottomStripPanel
@onready var aim_mode_label: Label = %AimModeLabel
@onready var controls_strip_label: Label = %ControlsStripLabel
@onready var help_bezel_btn: Button = %HelpBezelBtn
@onready var pause_bezel_btn: Button = %PauseBezelBtn
@onready var exit_bezel_btn: Button = %ExitBezelBtn

@onready var draft_overlay: PanelContainer = %DraftOverlay
@onready var draft_title_label: Label = %DraftTitleLabel
@onready var draft_timer_label: Label = %DraftTimerLabel
@onready var draft_sub_label: Label = %DraftSubLabel
@onready var draft_cards_row: HBoxContainer = %DraftCardsRow
@onready var forge_picker_panel: PanelContainer = %ForgePickerPanel
@onready var forge_prompt_label: Label = %ForgePromptLabel
@onready var close_forge_btn: Button = %CloseForgeBtn
@onready var forge_cards_flow: HFlowContainer = %ForgeCardsFlow
@onready var cash_out_button: Button = %CashOutButton
@onready var forge_button: Button = %ForgeButton
@onready var confirm_dialog: ConfirmDialog = %ConfirmDialog
@onready var pause_menu: PauseMenu = %PauseMenu

var card_system: CardSystem = CardSystem.new()
var arena: ArenaGenerator = null
var player: ArcadePlayer = null
var entities: ArcadeEntities = null
var boss: MathArtBosses = null
var camera_2d: Camera2D = null
var _backdrop: _VoidBackdrop = null
var _bezel_decor: _ArcadeCabinetDecor = null

var current_wave: int = 1
var run_pot_egp: int = 0
var run_streak_mult: float = 1.0
var bosses_cleared_this_run: int = 0
var draft_active: bool = false
var draft_timer: float = 0.0
var _draft_options: Array[Dictionary] = []
var _forge_selected_indices: Array[int] = []
var _pending_modal: PendingModal = PendingModal.NONE
var _pending_forge_pair: Array[int] = []
var _hitstop: float = 0.0
var _shake_amp: float = 0.0
var _glitch_pulse: float = 0.0
var _crt_mat: ShaderMaterial = null
var _pager_timer: float = 0.0
var _retro_theme: Theme = null

var _wipe_overlay_visible: bool = false
var _wipe_layer: CanvasLayer = null
var _wipe_root: Control = null
var _wipe_stats_label: Label = null
var _wipe_retry_btn: Button = null
var _wipe_exit_btn: Button = null


func _ready() -> void:
	_crt_mat = viewport_container.material as ShaderMaterial
	_retro_theme = _build_retro_arcade_theme()

	_bezel_decor = _ArcadeCabinetDecor.new()
	_bezel_decor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bezel_decor.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_bezel_decor)
	move_child(_bezel_decor, 1)

	var tube_sb := StyleBoxFlat.new()
	tube_sb.bg_color = Color("040406")
	tube_sb.border_color = Color("1f2433")
	tube_sb.set_border_width_all(6)
	tube_sb.set_corner_radius_all(18)
	tube_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.85)
	tube_sb.shadow_size = 16
	crt_frame.add_theme_stylebox_override("panel", tube_sb)

	_apply_retro_ui_styling()
	_build_wipe_summary_overlay()

	GameState.current_zone_label = "The Café Arcade · Wave 1"
	GameState.egp_changed.connect(_on_wallet_changed)
	GameState.clock_updated.connect(_on_clock_updated)
	GameState.global_deadline_reached.connect(_on_deadline_pager)
	GameState.overtime_tier_changed.connect(_on_overtime_tier_pager)

	var sm: Node = _settings()
	if sm != null and sm.has_signal("settings_changed"):
		sm.settings_changed.connect(_apply_settings_live)

	_build_arcade_world()
	_connect_signals()
	_apply_settings_live()
	_start_wave(1)
	_refresh_retro_hud()


func _exit_tree() -> void:
	var sm: Node = _settings()
	if sm != null and sm.has_signal("settings_changed") and sm.settings_changed.is_connected(_apply_settings_live):
		sm.settings_changed.disconnect(_apply_settings_live)


func _build_retro_arcade_theme() -> Theme:
	var t: Theme = CyberTheme.get_theme().duplicate(true) as Theme
	var mono: Font = CyberTheme.get_mono_font()
	var display: Font = CyberTheme.get_display_font()
	if mono != null:
		t.default_font = mono
	elif display != null:
		t.default_font = display
	t.default_font_size = 15

	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.02, 0.02, 0.032, 0.94)
	panel_sb.border_color = Color("ff551a")
	panel_sb.set_border_width_all(2)
	panel_sb.set_corner_radius_all(0)
	t.set_stylebox("panel", "PanelContainer", panel_sb)

	var btn_norm := StyleBoxFlat.new()
	btn_norm.bg_color = Color("08090f")
	btn_norm.border_color = Color("d97706")
	btn_norm.set_border_width_all(2)
	btn_norm.set_corner_radius_all(0)
	btn_norm.set_content_margin_all(8)

	var btn_hov := btn_norm.duplicate() as StyleBoxFlat
	btn_hov.bg_color = Color("2a1106")
	btn_hov.border_color = Color("fff5e6")

	var btn_press := btn_norm.duplicate() as StyleBoxFlat
	btn_press.bg_color = Color("ff551a")
	btn_press.border_color = Color("ffffff")

	var btn_dis := btn_norm.duplicate() as StyleBoxFlat
	btn_dis.bg_color = Color("06070a")
	btn_dis.border_color = Color("334155")

	t.set_stylebox("normal", "Button", btn_norm)
	t.set_stylebox("hover", "Button", btn_hov)
	t.set_stylebox("focus", "Button", btn_hov)
	t.set_stylebox("pressed", "Button", btn_press)
	t.set_stylebox("disabled", "Button", btn_dis)

	t.set_color("font_color", "Button", Color("fef3c7"))
	t.set_color("font_hover_color", "Button", Color("ffffff"))
	t.set_color("font_focus_color", "Button", Color("ffffff"))
	t.set_color("font_pressed_color", "Button", Color("050507"))
	t.set_color("font_disabled_color", "Button", Color("475569"))
	t.set_color("font_color", "Label", Color("f8fafc"))

	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = Color("050507")
	pb_bg.border_color = Color("f59e0b")
	pb_bg.set_border_width_all(1)
	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = Color("ff3b30")
	t.set_stylebox("background", "ProgressBar", pb_bg)
	t.set_stylebox("fill", "ProgressBar", pb_fill)
	return t


func _apply_retro_ui_styling() -> void:
	retro_hud.theme = _retro_theme
	draft_overlay.theme = _retro_theme
	forge_picker_panel.theme = _retro_theme
	confirm_dialog.set_theme_override(_retro_theme)
	if pause_menu != null:
		pause_menu.apply_theme_override(_retro_theme)

	var hud_box := StyleBoxFlat.new()
	hud_box.bg_color = Color(0.02, 0.02, 0.03, 0.86)
	hud_box.border_color = Color("334155")
	hud_box.set_border_width_all(2)
	hud_box.set_corner_radius_all(0)
	for p: PanelContainer in [top_left_panel, top_right_panel, bottom_strip_panel, boss_hud_panel]:
		p.add_theme_stylebox_override("panel", hud_box)

	var pager_sb := StyleBoxFlat.new()
	pager_sb.bg_color = Color(0.14, 0.02, 0.04, 0.94)
	pager_sb.border_color = Color("ff2e63")
	pager_sb.set_border_width_all(2)
	pager_sb.set_corner_radius_all(0)
	pager_alert_panel.add_theme_stylebox_override("panel", pager_sb)

	var forge_sb := StyleBoxFlat.new()
	forge_sb.bg_color = Color(0.09, 0.02, 0.04, 0.96)
	forge_sb.border_color = Color("ff2e63")
	forge_sb.set_border_width_all(2)
	forge_sb.set_corner_radius_all(0)
	forge_picker_panel.add_theme_stylebox_override("panel", forge_sb)


func _build_arcade_world() -> void:
	# Lock pure obsidian void behind everything inside the SubViewport so zero grey clear color leaks
	var bg_layer := CanvasLayer.new()
	bg_layer.layer = -5
	var bg_fill := ColorRect.new()
	bg_fill.color = Color("050507")
	bg_fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_layer.add_child(bg_fill)
	arcade_viewport.add_child(bg_layer)

	_backdrop = _VoidBackdrop.new()
	arcade_viewport.add_child(_backdrop)

	boss = MathArtBosses.new()
	arcade_viewport.add_child(boss)

	arena = ArenaGenerator.new()
	arcade_viewport.add_child(arena)
	arena.reset_arena(0.28, 1.0)

	entities = ArcadeEntities.new()
	arcade_viewport.add_child(entities)

	player = ArcadePlayer.new()
	arcade_viewport.add_child(player)
	player.global_position = arena.get_nearest_safe_spawn(260.0)

	camera_2d = Camera2D.new()
	camera_2d.enabled = true
	camera_2d.position = Vector2(player.global_position.x + 36.0, 200.0)
	arcade_viewport.add_child(camera_2d)

	player.apply_build(card_system.compute_build(), 0.0, 1)


func _connect_signals() -> void:
	player.melee_struck.connect(_on_player_melee)
	player.fired_shot.connect(_on_player_shot)
	player.threw_bomb.connect(_on_player_bomb)
	player.passive_pulse.connect(_on_player_passive)
	player.orb_slots_changed.connect(_on_orb_slots_changed)
	player.hp_changed.connect(_on_hp_changed)
	player.player_wiped.connect(_on_player_wiped)

	entities.tower_shattered.connect(_on_tower_shattered)
	entities.wave_cleared.connect(_on_wave_cleared)
	entities.boss_hit_landed.connect(_on_boss_hit)
	entities.player_hit_landed.connect(_on_player_hurt)
	entities.enemy_killed_siphon.connect(_on_enemy_killed_siphon)

	boss.boss_defeated.connect(_on_boss_defeated)

	cash_out_button.pressed.connect(_request_leave_arcade)
	forge_button.pressed.connect(_on_forge_button_pressed)
	close_forge_btn.pressed.connect(_on_close_forge_pressed)
	exit_bezel_btn.pressed.connect(_request_leave_arcade)
	pause_bezel_btn.pressed.connect(func() -> void: pause_menu.toggle_pause())
	help_bezel_btn.pressed.connect(func() -> void: pause_menu.open_how_to_play(2))

	confirm_dialog.confirmed.connect(_on_confirm_dialog_accepted)
	confirm_dialog.cancelled.connect(_on_confirm_dialog_cancelled)

	var sm: Node = _settings()
	if sm != null and player != null:
		player.auto_aim_enabled = bool(sm.get("auto_aim_default"))
		aim_mode_label.text = "[AUTO-AIM: ON]" if player.auto_aim_enabled else "[AIM: MANUAL]"


func _build_wipe_summary_overlay() -> void:
	_wipe_layer = CanvasLayer.new()
	_wipe_layer.name = "WipeSummaryLayer"
	_wipe_layer.layer = 9
	_wipe_layer.visible = false
	add_child(_wipe_layer)

	_wipe_root = Control.new()
	_wipe_root.theme = _retro_theme
	_wipe_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wipe_layer.add_child(_wipe_root)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.01, 0.02, 0.84)
	_wipe_root.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wipe_root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.02, 0.03, 0.96)
	sb.border_color = Color("ff2e63")
	sb.border_width_left = 6
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	var hdr := Label.new()
	hdr.text = "// SIGNAL LOST — ARCADE WIPEOUT"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_color_override("font_color", Color("ff2e63"))
	hdr.add_theme_font_size_override("font_size", 24)
	vbox.add_child(hdr)

	_wipe_stats_label = Label.new()
	_wipe_stats_label.text = "..."
	_wipe_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wipe_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_wipe_stats_label.add_theme_color_override("font_color", Color("f8fafc"))
	_wipe_stats_label.add_theme_font_size_override("font_size", 15)
	vbox.add_child(_wipe_stats_label)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	vbox.add_child(btn_row)

	_wipe_retry_btn = Button.new()
	_wipe_retry_btn.text = "[R] RETRY ARCADE"
	_wipe_retry_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wipe_retry_btn.custom_minimum_size = Vector2(0, 44)
	_wipe_retry_btn.pressed.connect(func() -> void:
		SfxSynth.play("ui_confirm")
		SceneRouter.reload_current()
	)
	btn_row.add_child(_wipe_retry_btn)

	_wipe_exit_btn = Button.new()
	_wipe_exit_btn.text = "[E] RETURN TO CAFÉ"
	_wipe_exit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wipe_exit_btn.custom_minimum_size = Vector2(0, 44)
	_wipe_exit_btn.pressed.connect(func() -> void:
		SfxSynth.play("ui_click")
		SceneRouter.go_to("overworld_3d")
	)
	btn_row.add_child(_wipe_exit_btn)


func _start_wave(wave_num: int) -> void:
	current_wave = wave_num
	draft_active = false
	draft_overlay.visible = false
	forge_picker_panel.visible = false
	_forge_selected_indices.clear()

	var build: Dictionary = card_system.compute_build()
	arena.crystal_zone_chance = float(build.get("crystal_zone_chance", 0.28))
	arena.jump_pad_boost = float(build.get("jump_pad_boost", 1.0))
	var wave_heal: float = player.max_hp * 0.28 if wave_num > 1 else 0.0
	player.apply_build(build, wave_heal, wave_num)
	entities.start_wave(current_wave, arena, build, player.global_position.x)

	if current_wave >= 2 and current_wave % 2 == 0:
		var boss_idx: int = ((current_wave / 2) - 1) % 5
		boss.spawn_boss(boss_idx, current_wave, camera_2d.position)
		boss_hud_panel.visible = true
		boss_name_label.text = "[!] BOSS: %s" % MathArtBosses.BOSS_NAMES[boss_idx]
		boss_hp_bar.value = 100.0
		SfxSynth.play("boss_warn", 1.0, -6.0)
		_trigger_glitch(0.22)
	else:
		if boss.active:
			boss.dismiss_boss()
		boss_hud_panel.visible = false

	GameState.current_zone_label = "Café Arcade · Wave %d" % current_wave
	_refresh_retro_hud()


func _process(delta: float) -> void:
	if get_tree().paused or confirm_dialog.visible or _wipe_overlay_visible:
		return

	if not GameState.is_cozy_mode():
		GameState.tick_global_clock(delta)

	if _pager_timer > 0.0:
		_pager_timer -= delta
		if _pager_timer <= 0.0:
			pager_alert_panel.visible = false

	if _crt_mat != null:
		_glitch_pulse = maxf(0.0, _glitch_pulse - delta)
		var base_glitch: float = 0.0 if _is_reduce_flashes() or not _is_crt_enabled() else 0.02
		var pulse_amp: float = 0.0 if _is_reduce_flashes() else _glitch_pulse * 0.95
		_crt_mat.set_shader_parameter("glitch_intensity", base_glitch + pulse_amp)

	if _bezel_decor != null:
		_bezel_decor.advance(delta, run_pot_egp, current_wave)

	if draft_active:
		var relaxed: bool = GameState.is_cozy_mode() or _is_relaxed_draft()
		if relaxed:
			draft_timer_label.text = "RELAXED · PICK ANYTIME"
		elif forge_picker_panel.visible:
			draft_timer_label.text = "FORGE OPEN (PAUSED)"
		else:
			draft_timer -= delta
			draft_timer_label.text = "PICK IN %.1fs" % maxf(0.0, draft_timer)
			if draft_timer <= 0.0 and not _draft_options.is_empty():
				_pick_draft_card(_draft_options[0])
		return

	if _hitstop > 0.0:
		_hitstop -= delta
		return

	var vc_rect: Rect2 = viewport_container.get_global_rect()
	if vc_rect.size.x > 1.0 and vc_rect.size.y > 1.0:
		var local_mouse: Vector2 = get_viewport().get_mouse_position() - vc_rect.position
		var vp_uv := Vector2(local_mouse.x / vc_rect.size.x, local_mouse.y / vc_rect.size.y)
		var vp_px := Vector2(vp_uv.x * VIEW_W, vp_uv.y * VIEW_H)
		var world_mouse: Vector2 = camera_2d.position - Vector2(VIEW_W * 0.5, VIEW_H * 0.5) + vp_px
		player.set_aim_world_pos(world_mouse, vp_uv.x >= 0.0 and vp_uv.x <= 1.0 and vp_uv.y >= 0.0 and vp_uv.y <= 1.0)

	var lock_info: Dictionary = entities.get_auto_aim_target(player.global_position, boss)
	player.set_auto_aim_target(lock_info["pos"] as Vector2, bool(lock_info["valid"]))

	if player.global_position.y > ArenaGenerator.FALL_DEATH_Y:
		var safe_p: Vector2 = arena.get_nearest_safe_spawn(player.global_position.x)
		player.force_void_fall_penalty(safe_p)
		_trigger_glitch(0.22)
		_add_shake(4.5)

	var build: Dictionary = card_system.compute_build()
	arena.update_streaming(player.global_position.x, delta)
	player.step_player(delta, arena)

	var target_cam_x: float = player.global_position.x + player.facing * 42.0
	var target_cam_y: float = clampf(player.global_position.y - 16.0, 145.0, 204.0)
	camera_2d.position = camera_2d.position.lerp(Vector2(target_cam_x, target_cam_y), delta * 7.5)
	if _shake_amp > 0.1 and _shake_scale() > 0.01:
		_shake_amp = lerpf(_shake_amp, 0.0, delta * 14.0)
		camera_2d.offset = Vector2(randf_range(-_shake_amp, _shake_amp), randf_range(-_shake_amp, _shake_amp))
	else:
		_shake_amp = 0.0
		camera_2d.offset = Vector2.ZERO

	var cam_rect := Rect2(camera_2d.position - Vector2(VIEW_W * 0.5, VIEW_H * 0.5), Vector2(VIEW_W, VIEW_H))
	if boss.active:
		boss.step_boss(delta, camera_2d.position)
		boss_hp_bar.value = (boss.hp / maxf(1.0, boss.max_hp)) * 100.0
	entities.step_entities(delta, arena, player, boss, build, cam_rect)
	_backdrop.advance(delta, camera_2d.position)


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or confirm_dialog.visible:
		return
	if _wipe_overlay_visible:
		if event is InputEventKey and event.pressed and not event.echo:
			var wke := event as InputEventKey
			if wke.keycode == KEY_R:
				get_viewport().set_input_as_handled()
				SceneRouter.reload_current()
			elif wke.keycode == KEY_E:
				get_viewport().set_input_as_handled()
				SceneRouter.go_to("overworld_3d")
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if ke.keycode == KEY_TAB and not draft_active:
			player.auto_aim_enabled = not player.auto_aim_enabled
			aim_mode_label.text = "[AUTO-AIM: ON]" if player.auto_aim_enabled else "[AIM: MANUAL]"
			SfxSynth.play("ui_click", 1.1, -9.0)
			get_viewport().set_input_as_handled()
			return
		if draft_active:
			for k_i: int in range(mini(5, _draft_options.size())):
				if ke.keycode == KEY_1 + k_i:
					_pick_draft_card(_draft_options[k_i])
					get_viewport().set_input_as_handled()
					return
			if event.is_action_pressed("cash_out") or ke.keycode == KEY_C:
				_request_leave_arcade()
				get_viewport().set_input_as_handled()
				return
			if ke.keycode == KEY_F:
				_on_forge_button_pressed()
				get_viewport().set_input_as_handled()
				return
		elif event.is_action_pressed("cash_out") or ke.keycode == KEY_C:
			_request_leave_arcade()
			get_viewport().set_input_as_handled()


func _on_player_melee(center: Vector2, radius: float, dir: Vector2, damage: float, knockback: float) -> void:
	var build: Dictionary = card_system.compute_build()
	var before_hits: int = entities.enemies.size()
	entities.apply_melee_hit(center, radius, dir, damage, knockback, arena, player, boss, build)
	_hitstop = 0.026
	_add_shake(2.2)
	if entities.enemies.size() < before_hits:
		_trigger_glitch(0.07)


func _on_player_shot(origin: Vector2, aim_dir: Vector2, damage: float, pierce: int) -> void:
	entities.spawn_player_shot(origin, aim_dir, damage, pierce)


func _on_player_bomb(origin: Vector2, vel: Vector2, damage: float, radius: float) -> void:
	entities.spawn_bomb(origin, vel, damage, radius)


func _on_player_passive(kind: String, origin: Vector2, radius: float, damage: float) -> void:
	entities.apply_passive_pulse(kind, origin, radius, damage, arena, player, card_system.compute_build())


func _on_tower_shattered(egp_banked: int, _was_high: bool, pos: Vector2) -> void:
	var scaled_bank: int = int(round(float(egp_banked) * run_streak_mult))
	run_pot_egp += maxi(15, scaled_bank)
	player.apply_siphon_on_kill(1, true)
	if boss != null and boss.active:
		var shock_dmg: float = boss.max_hp * 0.30
		boss.damage_boss(shock_dmg)
		entities._spawn_popup(pos + Vector2(0.0, -38.0), "RESONANCE SHOCKWAVE!", Color("22d3ee"))
		_add_shake(6.2)
	else:
		_add_shake(4.0)
	_trigger_glitch(0.24)
	_refresh_retro_hud()


func _on_enemy_killed_siphon(count: int) -> void:
	player.apply_siphon_on_kill(count, false)


func _on_boss_hit(dmg: float) -> void:
	boss.damage_boss(dmg)
	_hitstop = 0.022


func _on_boss_defeated(_idx: int, b_name: String, reward_egp: int) -> void:
	bosses_cleared_this_run += 1
	run_pot_egp += int(round(float(reward_egp) * run_streak_mult))
	boss_hud_panel.visible = false
	entities._spawn_popup(player.global_position + Vector2(0, -28), "%s VANQUISHED +%d EGP!" % [b_name, reward_egp], Color("fde047"))
	SfxSynth.play("orb_bank", 1.15, -4.0)
	_trigger_glitch(0.30)
	_refresh_retro_hud()


func _on_player_hurt(dmg: float, knock_dir: Vector2) -> void:
	player.take_hit(dmg, knock_dir)
	_trigger_glitch(0.22)
	_add_shake(3.8)


func _on_player_wiped(lost_staged: int) -> void:
	if _wipe_overlay_visible:
		return
	_wipe_overlay_visible = true
	draft_active = false
	draft_overlay.visible = false
	forge_picker_panel.visible = false
	confirm_dialog.visible = false

	var pre_wipe_pot: int = run_pot_egp
	var salvaged: int = int(floor(float(pre_wipe_pot) * 0.45))
	var lost_pot: int = pre_wipe_pot - salvaged
	GameState.deposit_arcade_pot(salvaged)
	GameState.record_arcade_progress(current_wave, bosses_cleared_this_run)
	run_pot_egp = 0
	_refresh_retro_hud()

	if _wipe_stats_label != null:
		_wipe_stats_label.text = (
			"WAVE REACHED: %d   ·   BOSSES VANQUISHED: %d\n"
			+ "SALVAGED (45%% POT): +%d EGP BANKED TO WALLET\n"
			+ "LOST ON WIPE: -%d POT EGP  &  -%d STAGED ORB EGP\n\n"
			+ "CLOTHES WALLET BALANCE: %d EGP"
		) % [current_wave, bosses_cleared_this_run, salvaged, lost_pot, lost_staged, GameState.egp_balance]
	if _wipe_layer != null:
		_wipe_layer.visible = true
	if _wipe_retry_btn != null:
		_wipe_retry_btn.grab_focus()


func _on_orb_slots_changed(_staged_count: int, _max_slots: int, _staged_egp: int) -> void:
	_refresh_retro_hud()


func _on_hp_changed(_hp_val: float, _max_hp_val: float, _shd_val: float, _max_shd_val: float) -> void:
	_refresh_retro_hud()


func _on_wallet_changed(_bal: int) -> void:
	_refresh_retro_hud()


func _on_clock_updated(_sec: float) -> void:
	_refresh_clock_label()


func _on_deadline_pager() -> void:
	_show_pager("!! FARAH PAGER: IT'S PAST TIME! STEP AWAY FROM THE RIG NOW !!")


func _on_overtime_tier_pager(new_tier: GameState.LateTier) -> void:
	match new_tier:
		GameState.LateTier.BABA_FUMING:
			_show_pager("!! FARAH PAGER: BABA STOOD UP BY THE DOOR!! GET OVER HERE !!")
		GameState.LateTier.STOOD_UP:
			_show_pager("!! FARAH PAGER: MAMA PACKED THE BASBOUSA! YOU STOOD US UP !!")


func _show_pager(msg: String) -> void:
	pager_label.text = msg
	pager_alert_panel.visible = true
	_pager_timer = 5.0
	SfxSynth.play("phone_ping", 1.0, -7.0)


func _on_wave_cleared(wave_num: int, _kills: int) -> void:
	var build: Dictionary = card_system.compute_build()
	var residual: int = player.drain_staged_orbs()
	var wave_bonus: int = int(round((28.0 + float(wave_num) * 14.0 + float(residual)) * run_streak_mult * (1.0 + float(build.get("egp_mult_bonus", 0.0))) * GameState.get_egp_multiplier()))
	run_pot_egp += maxi(25, wave_bonus)
	SfxSynth.play("orb_bank", 1.0, -5.0)
	open_wave_draft()


func open_wave_draft() -> void:
	draft_active = true
	draft_timer = FAST_DRAFT_DURATION
	forge_picker_panel.visible = false
	_forge_selected_indices.clear()

	var build: Dictionary = card_system.compute_build()
	_draft_options = card_system.roll_wave_draft(current_wave, build)

	var cash_key: String = _key("cash_out", "C").to_upper()
	draft_title_label.text = "WAVE %d CLEARED  //  POT: %d EGP" % [current_wave, run_pot_egp]
	var next_mult: float = run_streak_mult + 0.25 + float(build.get("streak_bonus_add", 0.0))
	draft_sub_label.text = "[1..%d] PICK UPGRADE (x%.2f NEXT)   |   [%s] CASH OUT   |   [F] FORGE MERGE" % [_draft_options.size(), next_mult, cash_key]
	cash_out_button.text = "[%s] CASH OUT (+%d EGP)" % [cash_key, run_pot_egp]
	draft_timer_label.text = "RELAXED · PICK ANYTIME" if (GameState.is_cozy_mode() or _is_relaxed_draft()) else ("PICK IN %.1fs" % draft_timer)

	var merge_cost: int = card_system.get_next_merge_cost()
	forge_button.text = "[F] FORGE (-%d EGP | %d CARDS)" % [merge_cost, card_system.owned_cards.size()]
	forge_button.disabled = not card_system.can_forge_merge()

	for child: Node in draft_cards_row.get_children():
		child.queue_free()

	var cat_colors: Dictionary = {
		"PLAYER_STATS": Color("22d3ee"),
		"ARSENAL": Color("ff551a"),
		"STAGING": Color("fde047"),
		"TOWER_MOD": Color("a855f7"),
		"ENV_MUTATOR": Color("34d399"),
		"CURRENCY": Color("f59e0b"),
	}
	var cat_short: Dictionary = {
		"PLAYER_STATS": "VITAL",
		"ARSENAL": "WEAPON",
		"STAGING": "ORB",
		"TOWER_MOD": "TOWER",
		"ENV_MUTATOR": "SECTOR",
		"CURRENCY": "EGP",
	}

	var first_btn: Button = null
	for i: int in range(_draft_options.size()):
		var card: Dictionary = _draft_options[i]
		var cat: String = str(card.get("category", "STAT"))
		var border_col: Color = cat_colors.get(cat, Color("ff551a")) as Color
		var short_tag: String = str(cat_short.get(cat, "STAT"))

		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 168)
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color("07080e")
		csb.border_color = border_col
		csb.border_width_left = 4
		csb.border_width_top = 2
		csb.border_width_right = 2
		csb.border_width_bottom = 2
		csb.set_corner_radius_all(0)
		var csb_h := csb.duplicate() as StyleBoxFlat
		csb_h.bg_color = Color(border_col.r * 0.22, border_col.g * 0.22, border_col.b * 0.22, 0.96)
		csb_h.border_color = Color("ffffff")
		btn.add_theme_stylebox_override("normal", csb)
		btn.add_theme_stylebox_override("hover", csb_h)
		btn.add_theme_stylebox_override("focus", csb_h)

		var margin := MarginContainer.new()
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.set_anchors_preset(Control.PRESET_FULL_RECT)
		margin.add_theme_constant_override("margin_left", 10)
		margin.add_theme_constant_override("margin_right", 10)
		margin.add_theme_constant_override("margin_top", 8)
		margin.add_theme_constant_override("margin_bottom", 8)
		btn.add_child(margin)

		var vbox := VBoxContainer.new()
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_theme_constant_override("separation", 6)
		margin.add_child(vbox)

		var top_row := HBoxContainer.new()
		top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(top_row)

		var key_lbl := Label.new()
		key_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		key_lbl.text = "[%d]" % (i + 1)
		key_lbl.add_theme_color_override("font_color", Color("ffffff"))
		key_lbl.add_theme_font_size_override("font_size", 13)
		key_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_row.add_child(key_lbl)

		var tag_lbl := Label.new()
		tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag_lbl.text = short_tag
		tag_lbl.add_theme_color_override("font_color", border_col)
		tag_lbl.add_theme_font_size_override("font_size", 11)
		top_row.add_child(tag_lbl)

		var icon_center := CenterContainer.new()
		icon_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_center.custom_minimum_size = Vector2(0, 52)
		vbox.add_child(icon_center)

		var badge := _CardIconBadge.new(cat, str(card.get("id", "")), border_col)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.custom_minimum_size = Vector2(48, 48)
		icon_center.add_child(badge)

		var name_lbl := Label.new()
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_lbl.text = str(card.get("name", "Card"))
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_lbl.add_theme_color_override("font_color", Color("f8fafc"))
		name_lbl.add_theme_font_size_override("font_size", 15)
		name_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vbox.add_child(name_lbl)

		var chip_lbl := Label.new()
		chip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip_lbl.text = str(card.get("chip", "+BONUS"))
		chip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		chip_lbl.add_theme_color_override("font_color", border_col.lightened(0.28))
		chip_lbl.add_theme_font_size_override("font_size", 13)
		vbox.add_child(chip_lbl)

		var card_copy: Dictionary = card.duplicate(true)
		btn.pressed.connect(func() -> void: _pick_draft_card(card_copy))
		draft_cards_row.add_child(btn)
		if first_btn == null:
			first_btn = btn

	draft_overlay.visible = true
	_refresh_retro_hud()
	if first_btn != null:
		first_btn.grab_focus()


func _pick_draft_card(card: Dictionary) -> void:
	if not draft_active:
		return
	card_system.add_card(card)
	var build: Dictionary = card_system.compute_build()
	var heal_amt: float = float((card.get("stats", {}) as Dictionary).get("heal_add", 0.0))
	player.apply_build(build, heal_amt, current_wave + 1)
	run_streak_mult += 0.25 + float(build.get("streak_bonus_add", 0.0))
	SfxSynth.play("card_pick", 1.05, -6.0)
	_start_wave(current_wave + 1)


func _on_cash_out_pressed() -> void:
	var residual: int = player.drain_staged_orbs()
	var final_pot: int = run_pot_egp + residual
	GameState.deposit_arcade_pot(final_pot)
	GameState.record_arcade_progress(current_wave, bosses_cleared_this_run)
	run_pot_egp = 0
	SfxSynth.play("victory", 1.0, -6.0)
	SceneRouter.go_to("overworld_3d")


func _on_forge_button_pressed() -> void:
	if not card_system.can_forge_merge():
		return
	forge_picker_panel.visible = not forge_picker_panel.visible
	if forge_picker_panel.visible:
		_rebuild_forge_picker()


func _on_close_forge_pressed() -> void:
	forge_picker_panel.visible = false
	_forge_selected_indices.clear()
	if draft_cards_row.get_child_count() > 0:
		(draft_cards_row.get_child(0) as Control).grab_focus()


func _rebuild_forge_picker() -> void:
	for ch: Node in forge_cards_flow.get_children():
		ch.queue_free()
	_forge_selected_indices.clear()
	var cost: int = card_system.get_next_merge_cost()
	forge_prompt_label.text = "BLOOD FORGE: BURN %d CLOTHES EGP — SELECT 2 CARDS TO FUSE INTO CORRUPTED TIER-II" % cost

	for idx: int in range(card_system.owned_cards.size()):
		var c: Dictionary = card_system.owned_cards[idx]
		var btn := Button.new()
		btn.text = "%s (%s)" % [str(c.get("name", "Card")), str(c.get("chip", ""))]
		var captured_idx: int = idx
		btn.pressed.connect(func() -> void: _on_forge_card_clicked(captured_idx, btn))
		forge_cards_flow.add_child(btn)


func _on_forge_card_clicked(idx: int, btn: Button) -> void:
	if _forge_selected_indices.has(idx):
		_forge_selected_indices.erase(idx)
		btn.modulate = Color.WHITE
		return
	if _forge_selected_indices.size() >= 2:
		return
	_forge_selected_indices.append(idx)
	btn.modulate = Color("ff3b5c")
	if _forge_selected_indices.size() == 2:
		_pending_forge_pair = [_forge_selected_indices[0], _forge_selected_indices[1]]
		var cost: int = card_system.get_next_merge_cost()
		var name_a: String = str(card_system.owned_cards[_pending_forge_pair[0]].get("name", "Card A"))
		var name_b: String = str(card_system.owned_cards[_pending_forge_pair[1]].get("name", "Card B"))
		_pending_modal = PendingModal.FORGE_CONFIRM
		confirm_dialog.open(
			"BLOOD FORGE: BURN %d EGP?" % cost,
			"FUSE %s + %s INTO CORRUPTED TIER-II?\nCLOTHES WALLET: %d -> %d EGP" % [name_a, name_b, GameState.egp_balance, GameState.egp_balance - cost],
			"BURN & FUSE"
		)


func _request_leave_arcade() -> void:
	if _wipe_overlay_visible or confirm_dialog.visible:
		return
	var staged_preview: int = player.get_staged_egp_total()
	var cash: int = run_pot_egp + staged_preview
	_pending_modal = PendingModal.CASH_OUT
	confirm_dialog.open(
		"CASH OUT & EXIT RIG?",
		"BANK +%d EGP INTO CLOTHES WALLET (%d EGP CURRENT)?" % [cash, GameState.egp_balance],
		"CASH OUT"
	)


func _on_confirm_dialog_accepted() -> void:
	var mode: PendingModal = _pending_modal
	_pending_modal = PendingModal.NONE
	match mode:
		PendingModal.CASH_OUT:
			_on_cash_out_pressed()
		PendingModal.FORGE_CONFIRM:
			if _pending_forge_pair.size() == 2:
				var fused: Dictionary = card_system.forge_merge(_pending_forge_pair[0], _pending_forge_pair[1])
				_pending_forge_pair.clear()
				_forge_selected_indices.clear()
				if not fused.is_empty():
					SfxSynth.play("forge_merge", 1.0, -5.0)
					_trigger_glitch(0.35)
					forge_picker_panel.visible = false
					forge_button.text = "[F] FUSED: %s!" % str(fused.get("name", "CORRUPTED"))
					forge_button.disabled = not card_system.can_forge_merge()
					player.apply_build(card_system.compute_build(), 0.0, current_wave)
					_refresh_retro_hud()
			if draft_cards_row.get_child_count() > 0:
				(draft_cards_row.get_child(0) as Control).grab_focus()


func _on_confirm_dialog_cancelled() -> void:
	var mode: PendingModal = _pending_modal
	_pending_modal = PendingModal.NONE
	_pending_forge_pair.clear()
	if mode == PendingModal.FORGE_CONFIRM:
		_forge_selected_indices.clear()
		for ch: Node in forge_cards_flow.get_children():
			if ch is Control:
				(ch as Control).modulate = Color.WHITE
		if forge_picker_panel.visible and forge_cards_flow.get_child_count() > 0:
			(forge_cards_flow.get_child(0) as Control).grab_focus()
	elif draft_active and draft_cards_row.get_child_count() > 0:
		(draft_cards_row.get_child(0) as Control).grab_focus()


func _apply_settings_live() -> void:
	var crt_on: bool = _is_crt_enabled()
	if _crt_mat != null:
		_crt_mat.set_shader_parameter("crt_curvature", 0.085 if crt_on else 0.0)
		_crt_mat.set_shader_parameter("dither_strength", 0.16 if crt_on else 0.0)
		_crt_mat.set_shader_parameter("aberration_amount", 0.0014 if crt_on else 0.0)
		_crt_mat.set_shader_parameter("scanline_strength", 0.14 if crt_on else 0.0)
		if _is_reduce_flashes():
			_crt_mat.set_shader_parameter("glitch_intensity", 0.0)

	var k_move: String = "%s/%s/%s/%s" % [_key("move_up", "W"), _key("move_left", "A"), _key("move_down", "S"), _key("move_right", "D")]
	var k_jmp: String = _key("jump", "Space")
	var k_dsh: String = _key("dash", "Shift")
	var k_mel: String = _key("melee", "J")
	var k_sht: String = _key("shoot", "K")
	var k_bmb: String = _key("throwable", "Q")
	var k_csh: String = _key("cash_out", "C")
	var k_pse: String = _key("pause", "Esc")
	controls_strip_label.text = "%s | %s JMP | %s DSH | %s/LMB | %s/RMB | %s BMB | TAB AIM" % [
		k_move, k_jmp.to_upper(), k_dsh.to_upper(), k_mel.to_upper(), k_sht.to_upper(), k_bmb.to_upper()
	]
	pause_bezel_btn.text = "[%s] PAUSE" % k_pse
	exit_bezel_btn.text = "[%s] CASH OUT" % k_csh.to_upper()


func _trigger_glitch(val: float) -> void:
	if not _is_reduce_flashes():
		_glitch_pulse = maxf(_glitch_pulse, val)


func _add_shake(val: float) -> void:
	_shake_amp = maxf(_shake_amp, val * _shake_scale())


func _is_reduce_flashes() -> bool:
	var sm: Node = _settings()
	return bool(sm.get("reduce_flashes")) if sm != null else false


func _is_crt_enabled() -> bool:
	var sm: Node = _settings()
	return bool(sm.get("crt_effects_enabled")) if sm != null else true


func _is_relaxed_draft() -> bool:
	var sm: Node = _settings()
	return bool(sm.get("relaxed_draft_timer")) if sm != null else false


func _shake_scale() -> float:
	var sm: Node = _settings()
	if sm != null and sm.has_method("get_effective_shake_scale"):
		return float(sm.get_effective_shake_scale())
	return 1.0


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


func _refresh_retro_hud() -> void:
	hp_wave_label.text = "HP %d/%d  SHD %d/%d  |  W%02d x%.2f" % [
		int(round(player.hp)),
		int(round(player.max_hp)),
		int(round(player.shield)),
		int(round(player.max_shield)),
		current_wave,
		run_streak_mult,
	]
	var low_hp: bool = player.hp <= player.max_hp * 0.35
	hp_wave_label.add_theme_color_override("font_color", Color("ff3b5c") if low_hp else Color("22d3ee"))

	var staged_cnt: int = player.staged_orbs.size()
	var max_s: int = player.max_orb_slots
	var orb_bar: String = ""
	for i: int in range(mini(max_s, 10)):
		orb_bar += "*" if i < staged_cnt else "."
	var staged_egp: int = player.get_staged_egp_total()
	var bank_warn: String = " BANK @ TOWER!" if staged_cnt >= max_s else ""
	orbs_hud_label.text = "ORBS [%s] %d/%d (+%d)%s" % [orb_bar, staged_cnt, max_s, staged_egp, bank_warn]
	orbs_hud_label.add_theme_color_override("font_color", Color("ff2e63") if staged_cnt >= max_s else Color("fde047"))

	egp_hud_label.text = "POT: %d EGP  |  WALLET: %d EGP" % [run_pot_egp, GameState.egp_balance]
	_refresh_clock_label()


func _refresh_clock_label() -> void:
	if GameState.is_cozy_mode() or not GameState.has_clock():
		clock_hud_label.text = "COZY · ENDLESS GRIND"
		clock_hud_label.add_theme_color_override("font_color", Color("34d399"))
		return
	if GameState.global_time_remaining <= 0.0:
		clock_hud_label.text = "%s · %s" % [GameState.get_overtime_display(), GameState.get_late_tier_label()]
		clock_hud_label.add_theme_color_override("font_color", Color("ff2e63"))
		return
	var total_sec: int = int(ceil(maxf(0.0, GameState.global_time_remaining)))
	clock_hud_label.text = "PROPOSAL  %02d:%02d" % [total_sec / 60, total_sec % 60]
	clock_hud_label.add_theme_color_override("font_color", Color("fb923c") if total_sec <= 60 else Color("f8fafc"))


func debug_spawn_boss(boss_idx: int) -> void:
	boss.spawn_boss(boss_idx, maxi(2, current_wave), camera_2d.position)
	boss_hud_panel.visible = true
	boss_name_label.text = "[!] BOSS: %s" % MathArtBosses.BOSS_NAMES[posmod(boss_idx, 5)]
	boss_hp_bar.value = 100.0


class _ArcadeCabinetDecor extends Control:
	var _t: float = 0.0
	var _pot: int = 0
	var _wave: int = 1

	func advance(delta: float, pot: int, wave: int) -> void:
		_t += delta
		if int(floor(_t * 4.0)) != int(floor((_t - delta) * 4.0)) or pot != _pot or wave != _wave:
			_pot = pot
			_wave = wave
			queue_redraw()

	func _draw() -> void:
		if size.x < 100.0:
			return
		var fnt: Font = ThemeDB.fallback_font
		# Outer cabinet side trim accents
		draw_rect(Rect2(0, 0, size.x, 40), Color("06070c"))
		draw_rect(Rect2(0, size.y - 32, size.x, 32), Color("06070c"))
		draw_rect(Rect2(0, 0, 38, size.y), Color("07080e"))
		draw_rect(Rect2(size.x - 38, 0, 38, size.y), Color("07080e"))

		# Illuminated Arcade Marquee header bar across top bezel
		var mq := Rect2(size.x * 0.5 - 260, 6, 520, 28)
		draw_rect(mq, Color("11080c"))
		draw_rect(mq, Color("ff551a"), false, 2.0)
		draw_string(fnt, Vector2(mq.position.x + 18, 25), "EL-SA3ADA ARCADE // CABINET CRT-04 // INSERT EGP", HORIZONTAL_ALIGNMENT_CENTER, int(mq.size.x - 36), 14, Color("fde047"))

		# Power LED & Coin-Return / Controls Bezel Plate across bottom edge
		var led_on: bool = fposmod(_t * 1.6, 1.0) > 0.2
		draw_circle(Vector2(62, size.y - 16), 4.5, Color("34d399") if led_on else Color("064e3b"))
		draw_string(fnt, Vector2(74, size.y - 11), "CRT-PWR", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("94a3b8"))

		var coin_rect := Rect2(size.x * 0.5 - 110, size.y - 26, 220, 20)
		draw_rect(coin_rect, Color("18080a"))
		draw_rect(coin_rect, Color("fbbf24"), false, 1.5)
		draw_string(fnt, Vector2(coin_rect.position.x + 10, size.y - 11), "1 CREDIT  ·  GAMBLE MODE ACTIVE", HORIZONTAL_ALIGNMENT_CENTER, int(coin_rect.size.x - 20), 11, Color("fbbf24"))

		draw_string(fnt, Vector2(size.x - 160, size.y - 11), "SER-NO: CAIRO-86", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("64748b"))

		# Metallic bezel rivets in 4 corners
		for p: Vector2 in [Vector2(18, 20), Vector2(size.x - 18, 20), Vector2(18, size.y - 16), Vector2(size.x - 18, size.y - 16)]:
			draw_circle(p, 4.0, Color("334155"))
			draw_circle(p, 2.0, Color("64748b"))


class _VoidBackdrop extends Node2D:
	var _t: float = 0.0
	var _cam_pos: Vector2 = Vector2.ZERO
	var _stars: Array[Vector3] = []

	func _init() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 2026
		for i: int in range(85):
			_stars.append(Vector3(rng.randf_range(0.0, VIEW_W), rng.randf_range(0.0, VIEW_H), rng.randf_range(0.5, 4.0)))

	func advance(delta: float, cam: Vector2) -> void:
		_t += delta
		_cam_pos = cam
		queue_redraw()

	func _draw() -> void:
		var vp_size: Vector2 = get_viewport_rect().size
		if vp_size.x < 10.0:
			vp_size = Vector2(VIEW_W, VIEW_H)
		var half: Vector2 = vp_size * 0.5
		var tl: Vector2 = _cam_pos - half
		# Extra margin ensures zero gap during camera shake or fast velocity
		draw_rect(Rect2(tl - Vector2(180.0, 180.0), vp_size + Vector2(360.0, 360.0)), Color("050507"))
		for s: Vector3 in _stars:
			var sx: float = tl.x + fposmod(s.x - _cam_pos.x * 0.14, vp_size.x)
			var sy: float = tl.y + fposmod(s.y - _cam_pos.y * 0.06, vp_size.y)
			var tw: float = absf(sin(floor(_t * 8.0) * 0.4 + s.z))
			if tw > 0.34:
				var col := Color(0.85, 0.9, 1.0, tw * 0.6)
				draw_rect(Rect2(sx - 0.5, sy - 0.5, 1.5, 1.5), col)
				if s.z > 2.9:
					draw_line(Vector2(sx - 2.5, sy), Vector2(sx + 2.5, sy), col, 1.0)
					draw_line(Vector2(sx, sy - 2.5), Vector2(sx, sy + 2.5), col, 1.0)


class _CardIconBadge extends Control:
	var _cat: String
	var _id: String
	var _col: Color

	func _init(cat: String, id: String, col: Color) -> void:
		_cat = cat
		_id = id
		_col = col

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var hi := Color("ffffff")
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.04, 0.07, 0.9))
		draw_rect(Rect2(Vector2.ZERO, size), _col, false, 1.5)
		match _cat:
			"PLAYER_STATS":
				if "shield" in _id or "aegis" in _id:
					var pts := PackedVector2Array([c + Vector2(0, -14), c + Vector2(12, -8), c + Vector2(9, 7), c + Vector2(0, 15), c + Vector2(-9, 7), c + Vector2(-12, -8)])
					draw_colored_polygon(pts, Color(_col.r, _col.g, _col.b, 0.35))
					draw_polyline(pts, hi, 2.0, true)
					draw_line(c + Vector2(-5, 0), c + Vector2(5, 0), _col, 2.5)
					draw_line(c + Vector2(0, -5), c + Vector2(0, 5), _col, 2.5)
				elif "heart" in _id:
					draw_circle(c + Vector2(-5, -3), 6.0, _col)
					draw_circle(c + Vector2(5, -3), 6.0, _col)
					draw_colored_polygon(PackedVector2Array([c + Vector2(-11, -1), c + Vector2(11, -1), c + Vector2(0, 12)]), _col)
					draw_line(c + Vector2(-3, 2), c + Vector2(3, 2), hi, 2.0)
				else:
					var bolt := PackedVector2Array([c + Vector2(3, -15), c + Vector2(-8, 1), c + Vector2(-1, 1), c + Vector2(-4, 15), c + Vector2(9, -2), c + Vector2(1, -2)])
					draw_colored_polygon(bolt, _col)
					draw_polyline(bolt, hi, 1.4, true)
			"ARSENAL":
				draw_circle(c, 12.0, Color(_col.r, _col.g, _col.b, 0.25))
				draw_arc(c, 12.0, 0.0, TAU, 16, _col, 2.0)
				draw_line(c + Vector2(-15, 0), c + Vector2(15, 0), hi, 1.8)
				draw_line(c + Vector2(0, -15), c + Vector2(0, 15), hi, 1.8)
				draw_circle(c, 3.5, Color("fde047"))
			"STAGING":
				var dm := PackedVector2Array([c + Vector2(0, -14), c + Vector2(11, 0), c + Vector2(0, 14), c + Vector2(-11, 0)])
				draw_colored_polygon(dm, _col)
				draw_polyline(dm, hi, 1.8, true)
				draw_circle(c, 3.2, hi)
			"TOWER_MOD":
				var ob := PackedVector2Array([c + Vector2(0, -16), c + Vector2(9, -3), c + Vector2(7, 14), c + Vector2(-7, 14), c + Vector2(-9, -3)])
				draw_colored_polygon(ob, Color(_col.r, _col.g, _col.b, 0.4))
				draw_polyline(ob, _col, 2.0, true)
				draw_line(c + Vector2(0, -11), c + Vector2(0, 10), hi, 2.0)
			"ENV_MUTATOR":
				draw_arc(c, 13.0, 0.0, TAU, 18, _col, 1.8)
				draw_arc(c, 6.0, 0.0, TAU, 14, hi, 1.8)
				draw_line(c + Vector2(-15, 6), c + Vector2(15, -6), Color(_col.r, _col.g, _col.b, 0.8), 1.6)
			"CURRENCY":
				draw_circle(c + Vector2(0, 4), 10.0, _col)
				draw_circle(c + Vector2(0, -3), 10.0, Color("fef08a"))
				draw_arc(c + Vector2(0, -3), 10.0, 0.0, TAU, 18, Color("050507"), 1.6)
				draw_line(c + Vector2(-4, -3), c + Vector2(4, -3), Color("050507"), 2.0)
			_:
				draw_circle(c, 10.0, hi)
