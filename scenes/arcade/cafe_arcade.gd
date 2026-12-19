extends Control
## The Café Arcade: 2D Procedural Platform-Fighter Roguelike framed in a physical CRT Arcade Cabinet.
## - Internal 640x360 pixel buffer stretched crisp 2x into curved CRT viewport (1184x644)
## - Unified Retro Lo-Fi Dark Fantasy UI across HUD, Pager Overtime, Fast-Draft, Card Forge & Modals
## - Smart Auto-Aim with neon lock reticle (optional manual RMB override)

const FAST_DRAFT_DURATION: float = 12.0
const VIEW_W: float = 834.0
const VIEW_H: float = 460.0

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
@onready var draft_scrim: ColorRect = %DraftScrim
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
var run_score: int = 0
var run_pot_egp: int = 0
var pot_spent_on_stats: int = 0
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
var _cached_build: Dictionary = {}

var tutorial_active: bool = false
var tutorial_step: int = 0
var _tut_panel: PanelContainer = null
var _tut_label: Label = null
var _tut_skip_btn: Button = null
var _tut_start_x: float = 0.0
var _tut_moved: bool = false
var _tut_jumped: bool = false
var _tut_clear_delay: float = 0.0

var _wipe_overlay_visible: bool = false
var _wipe_layer: CanvasLayer = null
var _wipe_root: Control = null
var _wipe_stats_label: Label = null
var _wipe_retry_btn: Button = null
var _wipe_exit_btn: Button = null
var _radar_strip: _SectorRadarStrip = null
var _obj_beacon_panel: PanelContainer = null
var _obj_beacon_lbl: Label = null
var _obj_beacon_accum: float = 0.0
var _stat_upgrade_row: HBoxContainer = null
var _stat_upgrade_panel: PanelContainer = null
var _stat_hint_lbl: Label = null
var _stat_buttons: Dictionary[String, Button] = {}
var _modal_guard_timer: float = 0.0
var _deferred_focus_btn: Button = null
var _wrap_cd_timer: float = 0.0
var _wrap_popup_cd: float = 0.0
var _wave_clear_beat: float = 0.0
var _learned_boss_shockwave: bool = false
var _tut_did_melee: bool = false
var _tut_did_shot: bool = false
var _combat_verbs_learned: bool = false
var _announced_milestones: Array[String] = []
var _prev_staged_count: int = 0
var _radar_accum: float = 0.0
var _hud_cache_key: String = ""
var _last_pulse_mode: String = ""
var _wave_hud_panel: PanelContainer = null
var _wave_hud_style: StyleBoxFlat = null
var _wave_title_label: Label = null
var _wave_score_label: Label = null
var _wave_progress_bar: ProgressBar = null
var _wave_bar_fill: StyleBoxFlat = null
var _wave_banner_panel: PanelContainer = null
var _wave_banner_style: StyleBoxFlat = null
var _wave_banner_title: Label = null
var _wave_banner_sub: Label = null
var _wave_banner_timer: float = 0.0
var _hp_bar: ProgressBar = null
var _hp_bar_fill: StyleBoxFlat = null
var _shd_bar: ProgressBar = null
var _wallet_pill_label: Label = null
var _pot_flash_timer: float = 0.0
var _last_pot_seen: int = -1


static func get_wave_theme(wave_num: int) -> Dictionary:
	var idx: int = clampi(wave_num - 1, 0, 6)
	match idx:
		0:
			return {"tag": "NIGHT SHIFT", "sub": "CLEAR SWARMERS · BREAK TOWERS TO BANK", "color": Color("22d3ee"), "sky_top": Color("0b1324"), "sky_bot": Color("111c33")}
		1:
			return {"tag": "SHIELD PATROL", "sub": "HEAVY PUNCHES BREAK WARDEN SHIELDS", "color": Color("38bdf8"), "sky_top": Color("0b152a"), "sky_bot": Color("10213d")}
		2:
			return {"tag": "BLOOM PROTOCOL", "sub": "MATH-ART BOSS INBOUND · EVADE SWEEPS", "color": Color("fb923c"), "sky_top": Color("181121"), "sky_bot": Color("291829")}
		3:
			return {"tag": "BOMBER SURGE", "sub": "VOLATILE BOMBERS & ELITE PACKS", "color": Color("f97316"), "sky_top": Color("1b1019"), "sky_bot": Color("2d171c")}
		4:
			return {"tag": "STRANGE DRIFT", "sub": "CHAOS ATTRACTOR BOSS DETECTED", "color": Color("a855f7"), "sky_top": Color("130f26"), "sky_bot": Color("22163b")}
		5:
			return {"tag": "HIVE BREACH", "sub": "ARMORED ELITES & SNIPER CROSSFIRE", "color": Color("f43f5e"), "sky_top": Color("1d0d1a"), "sky_bot": Color("311322")}
		_:
			return {"tag": "MAX OVERDRIVE", "sub": "ENDLESS ESCALATION · CASH OUT ANYTIME", "color": Color("fde047"), "sky_top": Color("1a140b"), "sky_bot": Color("2c2010")}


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
	tube_sb.set_border_width_all(3)
	tube_sb.set_corner_radius_all(8)
	tube_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.72)
	tube_sb.shadow_size = 8
	crt_frame.add_theme_stylebox_override("panel", tube_sb)

	_apply_retro_ui_styling()
	_build_v33_hud_elements()
	_build_tutorial_banner()
	_build_objective_beacon()
	_build_sector_radar_strip()
	_build_stat_upgrade_strip()
	_build_wipe_summary_overlay()

	GameState.current_zone_label = "The Café Arcade · Tutorial" if not GameState.arcade_tutorial_done else "The Café Arcade · Wave 1"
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
	SfxSynth.start_arcade_pulse()
	if GameState.arcade_tutorial_done:
		_start_wave(1)
	else:
		_start_tutorial()
	_refresh_retro_hud()


func _exit_tree() -> void:
	SfxSynth.stop_arcade_pulse()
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
	t.set_color("font_disabled_color", "Button", Color("94a3b8"))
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
	var draft_sb := StyleBoxFlat.new()
	draft_sb.bg_color = Color(0.02, 0.025, 0.04, 0.99)
	draft_sb.border_color = Color("ff551a")
	draft_sb.set_border_width_all(2)
	draft_sb.set_corner_radius_all(0)
	draft_overlay.add_theme_stylebox_override("panel", draft_sb)

	forge_picker_panel.add_theme_stylebox_override("panel", forge_sb)

	var bezel_sb := StyleBoxFlat.new()
	bezel_sb.bg_color = Color(0.05, 0.08, 0.14, 0.94)
	bezel_sb.border_color = Color("475569")
	bezel_sb.set_border_width_all(1)
	bezel_sb.content_margin_left = 8
	bezel_sb.content_margin_right = 8
	bezel_sb.content_margin_top = 3
	bezel_sb.content_margin_bottom = 3
	var bezel_hover := bezel_sb.duplicate() as StyleBoxFlat
	bezel_hover.bg_color = Color("0891b2")
	bezel_hover.border_color = Color("22d3ee")
	for b_btn: Button in [help_bezel_btn, pause_bezel_btn, exit_bezel_btn]:
		if b_btn != null:
			b_btn.add_theme_stylebox_override("normal", bezel_sb)
			b_btn.add_theme_stylebox_override("hover", bezel_hover)
			b_btn.add_theme_stylebox_override("focus", bezel_hover)


func _build_v33_hud_elements() -> void:
	var disp_font: Font = CyberTheme.get_display_font()
	var mono_font: Font = CyberTheme.get_mono_font()

	# --- Top-Left: Slim HP & Shield Bars ---
	var tl_vbox: VBoxContainer = top_left_panel.get_node_or_null("Margin/VBox") as VBoxContainer
	if tl_vbox != null:
		tl_vbox.add_theme_constant_override("separation", 3)
		var bars_row := HBoxContainer.new()
		bars_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bars_row.add_theme_constant_override("separation", 6)

		_hp_bar = ProgressBar.new()
		_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hp_bar.show_percentage = false
		_hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_hp_bar.custom_minimum_size = Vector2(0, 6)
		_hp_bar.value = 100.0
		var hp_bg := StyleBoxFlat.new()
		hp_bg.bg_color = Color("0f172a")
		hp_bg.set_corner_radius_all(2)
		_hp_bar_fill = StyleBoxFlat.new()
		_hp_bar_fill.bg_color = Color("22c55e")
		_hp_bar_fill.set_corner_radius_all(2)
		_hp_bar.add_theme_stylebox_override("background", hp_bg)
		_hp_bar.add_theme_stylebox_override("fill", _hp_bar_fill)
		bars_row.add_child(_hp_bar)

		_shd_bar = ProgressBar.new()
		_shd_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_shd_bar.show_percentage = false
		_shd_bar.custom_minimum_size = Vector2(96, 5)
		_shd_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_shd_bar.value = 100.0
		var shd_bg := StyleBoxFlat.new()
		shd_bg.bg_color = Color("0f172a")
		shd_bg.set_corner_radius_all(2)
		var shd_fill := StyleBoxFlat.new()
		shd_fill.bg_color = Color("22d3ee")
		shd_fill.set_corner_radius_all(2)
		_shd_bar.add_theme_stylebox_override("background", shd_bg)
		_shd_bar.add_theme_stylebox_override("fill", shd_fill)
		bars_row.add_child(_shd_bar)

		tl_vbox.add_child(bars_row)
		tl_vbox.move_child(bars_row, 1)
		hp_wave_label.add_theme_font_size_override("font_size", 13)
		if mono_font != null:
			hp_wave_label.add_theme_font_override("font", mono_font)
		orbs_hud_label.add_theme_font_size_override("font_size", 12)

	# --- Top-Right: Gold-Accented Currency Vault ---
	var vault_sb := StyleBoxFlat.new()
	vault_sb.bg_color = Color(0.03, 0.03, 0.05, 0.92)
	vault_sb.border_color = Color("facc15")
	vault_sb.border_width_left = 4
	vault_sb.border_width_top = 1
	vault_sb.border_width_right = 1
	vault_sb.border_width_bottom = 1
	vault_sb.set_corner_radius_all(2)
	top_right_panel.add_theme_stylebox_override("panel", vault_sb)

	var tr_vbox: VBoxContainer = top_right_panel.get_node_or_null("Margin/VBox") as VBoxContainer
	if tr_vbox != null:
		tr_vbox.add_theme_constant_override("separation", 2)
		var pot_row := HBoxContainer.new()
		pot_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pot_row.alignment = BoxContainer.ALIGNMENT_END
		pot_row.add_theme_constant_override("separation", 6)

		var pot_tag := Label.new()
		pot_tag.text = "POT"
		pot_tag.add_theme_color_override("font_color", Color("0b0f19"))
		pot_tag.add_theme_font_size_override("font_size", 10)
		var pot_tag_sb := StyleBoxFlat.new()
		pot_tag_sb.bg_color = Color("f59e0b")
		pot_tag_sb.set_corner_radius_all(2)
		pot_tag_sb.content_margin_left = 4
		pot_tag_sb.content_margin_right = 4
		pot_tag_sb.content_margin_top = 1
		pot_tag_sb.content_margin_bottom = 1
		pot_tag.add_theme_stylebox_override("normal", pot_tag_sb)
		pot_tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pot_row.add_child(pot_tag)

		var coin_badge := _EgpCoinBadge.new()
		coin_badge.custom_minimum_size = Vector2(22, 22)
		coin_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		coin_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pot_row.add_child(coin_badge)

		tr_vbox.remove_child(egp_hud_label)
		egp_hud_label.text = "0 EGP"
		egp_hud_label.add_theme_color_override("font_color", Color("fde047"))
		egp_hud_label.add_theme_font_size_override("font_size", 22)
		if disp_font != null:
			egp_hud_label.add_theme_font_override("font", disp_font)
		pot_row.add_child(egp_hud_label)
		tr_vbox.add_child(pot_row)
		tr_vbox.move_child(pot_row, 0)

		var wallet_pill := PanelContainer.new()
		wallet_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wallet_pill.size_flags_horizontal = Control.SIZE_SHRINK_END
		var wp_sb := StyleBoxFlat.new()
		wp_sb.bg_color = Color(0.05, 0.16, 0.11, 0.88)
		wp_sb.border_color = Color("22c55e")
		wp_sb.set_border_width_all(1)
		wp_sb.set_corner_radius_all(3)
		wp_sb.content_margin_left = 6
		wp_sb.content_margin_right = 6
		wp_sb.content_margin_top = 1
		wp_sb.content_margin_bottom = 1
		wallet_pill.add_theme_stylebox_override("panel", wp_sb)
		_wallet_pill_label = Label.new()
		_wallet_pill_label.text = "SAFE WALLET · 0 EGP"
		_wallet_pill_label.add_theme_color_override("font_color", Color("4ade80"))
		_wallet_pill_label.add_theme_font_size_override("font_size", 11)
		if mono_font != null:
			_wallet_pill_label.add_theme_font_override("font", mono_font)
		wallet_pill.add_child(_wallet_pill_label)
		tr_vbox.add_child(wallet_pill)
		tr_vbox.move_child(wallet_pill, 1)

		clock_hud_label.add_theme_font_size_override("font_size", 11)
		clock_hud_label.add_theme_color_override("font_color", Color("cbd5e1"))
		if mono_font != null:
			clock_hud_label.add_theme_font_override("font", mono_font)

	# --- Top-Center: Unique Wave Crest (300x48) ---
	_wave_hud_panel = PanelContainer.new()
	_wave_hud_panel.name = "WaveCrestPanel"
	_wave_hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_hud_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_wave_hud_panel.offset_left = -150.0
	_wave_hud_panel.offset_top = 0.0
	_wave_hud_panel.offset_right = 150.0
	_wave_hud_panel.offset_bottom = 48.0
	_wave_hud_style = StyleBoxFlat.new()
	_wave_hud_style.bg_color = Color(0.03, 0.04, 0.08, 0.92)
	_wave_hud_style.border_color = Color("22d3ee")
	_wave_hud_style.border_width_left = 4
	_wave_hud_style.border_width_top = 1
	_wave_hud_style.border_width_right = 1
	_wave_hud_style.border_width_bottom = 1
	_wave_hud_style.set_corner_radius_all(2)
	_wave_hud_style.content_margin_left = 10
	_wave_hud_style.content_margin_right = 10
	_wave_hud_style.content_margin_top = 4
	_wave_hud_style.content_margin_bottom = 5
	_wave_hud_panel.add_theme_stylebox_override("panel", _wave_hud_style)

	var wvbox := VBoxContainer.new()
	wvbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wvbox.add_theme_constant_override("separation", 2)
	_wave_hud_panel.add_child(wvbox)

	var wrow := HBoxContainer.new()
	wrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrow.add_theme_constant_override("separation", 8)
	wvbox.add_child(wrow)

	_wave_title_label = Label.new()
	_wave_title_label.text = "WAVE 01 · NIGHT SHIFT"
	_wave_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wave_title_label.add_theme_color_override("font_color", Color("22d3ee"))
	_wave_title_label.add_theme_font_size_override("font_size", 14)
	if disp_font != null:
		_wave_title_label.add_theme_font_override("font", disp_font)
	wrow.add_child(_wave_title_label)

	_wave_score_label = Label.new()
	_wave_score_label.text = "0/340"
	_wave_score_label.add_theme_color_override("font_color", Color("e2e8f0"))
	_wave_score_label.add_theme_font_size_override("font_size", 11)
	if mono_font != null:
		_wave_score_label.add_theme_font_override("font", mono_font)
	wrow.add_child(_wave_score_label)

	_wave_progress_bar = ProgressBar.new()
	_wave_progress_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_progress_bar.show_percentage = false
	_wave_progress_bar.custom_minimum_size = Vector2(0, 6)
	_wave_progress_bar.value = 0.0
	var wb_bg := StyleBoxFlat.new()
	wb_bg.bg_color = Color("0f172a")
	wb_bg.set_corner_radius_all(2)
	_wave_bar_fill = StyleBoxFlat.new()
	_wave_bar_fill.bg_color = Color("22d3ee")
	_wave_bar_fill.set_corner_radius_all(2)
	_wave_progress_bar.add_theme_stylebox_override("background", wb_bg)
	_wave_progress_bar.add_theme_stylebox_override("fill", _wave_bar_fill)
	wvbox.add_child(_wave_progress_bar)
	retro_hud.add_child(_wave_hud_panel)

	# --- Non-blocking Wave Transition Banner (2.2s stinger) ---
	_wave_banner_panel = PanelContainer.new()
	_wave_banner_panel.name = "WaveTransitionBanner"
	_wave_banner_panel.visible = false
	_wave_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_banner_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_wave_banner_panel.offset_left = -260.0
	_wave_banner_panel.offset_top = 112.0
	_wave_banner_panel.offset_right = 260.0
	_wave_banner_panel.offset_bottom = 172.0
	_wave_banner_style = StyleBoxFlat.new()
	_wave_banner_style.bg_color = Color(0.03, 0.04, 0.08, 0.90)
	_wave_banner_style.border_color = Color("22d3ee")
	_wave_banner_style.border_width_left = 5
	_wave_banner_style.border_width_right = 5
	_wave_banner_style.border_width_top = 1
	_wave_banner_style.border_width_bottom = 1
	_wave_banner_style.content_margin_left = 14
	_wave_banner_style.content_margin_right = 14
	_wave_banner_style.content_margin_top = 6
	_wave_banner_style.content_margin_bottom = 6
	_wave_banner_panel.add_theme_stylebox_override("panel", _wave_banner_style)

	var bvbox := VBoxContainer.new()
	bvbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bvbox.add_theme_constant_override("separation", 1)
	_wave_banner_panel.add_child(bvbox)

	_wave_banner_title = Label.new()
	_wave_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave_banner_title.add_theme_font_size_override("font_size", 24)
	_wave_banner_title.add_theme_color_override("font_color", Color("22d3ee"))
	if disp_font != null:
		_wave_banner_title.add_theme_font_override("font", disp_font)
	bvbox.add_child(_wave_banner_title)

	_wave_banner_sub = Label.new()
	_wave_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave_banner_sub.add_theme_font_size_override("font_size", 11)
	_wave_banner_sub.add_theme_color_override("font_color", Color("e2e8f0"))
	if mono_font != null:
		_wave_banner_sub.add_theme_font_override("font", mono_font)
	bvbox.add_child(_wave_banner_sub)
	retro_hud.add_child(_wave_banner_panel)


func _show_wave_banner(wave_num: int) -> void:
	if _wave_banner_panel == null:
		return
	var th: Dictionary = get_wave_theme(wave_num)
	var accent: Color = th["color"] as Color
	_wave_banner_style.border_color = accent
	_wave_banner_title.text = "// WAVE %02d · %s" % [wave_num, str(th["tag"])]
	_wave_banner_title.add_theme_color_override("font_color", accent)
	_wave_banner_sub.text = str(th["sub"])
	_wave_banner_panel.visible = true
	_wave_banner_panel.modulate.a = 1.0
	_wave_banner_timer = 2.2


func _refresh_cached_build() -> void:
	_cached_build = card_system.compute_build()


func _build_objective_beacon() -> void:
	_obj_beacon_panel = PanelContainer.new()
	_obj_beacon_panel.name = "ObjectiveBeacon"
	_obj_beacon_panel.visible = false
	_obj_beacon_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_obj_beacon_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_obj_beacon_panel.offset_left = -155.0
	_obj_beacon_panel.offset_right = 155.0
	_obj_beacon_panel.offset_top = 60.0
	_obj_beacon_panel.offset_bottom = 88.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.05, 0.10, 0.88)
	sb.border_color = Color("22d3ee")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	_obj_beacon_panel.add_theme_stylebox_override("panel", sb)
	_obj_beacon_lbl = Label.new()
	_obj_beacon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_obj_beacon_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_obj_beacon_lbl.add_theme_font_size_override("font_size", 12)
	_obj_beacon_lbl.add_theme_color_override("font_color", Color("e0f2fe"))
	_obj_beacon_panel.add_child(_obj_beacon_lbl)
	if retro_hud != null:
		retro_hud.add_child(_obj_beacon_panel)
	else:
		add_child(_obj_beacon_panel)


func _update_objective_beacon() -> void:
	if _obj_beacon_panel == null or _obj_beacon_lbl == null:
		return
	if draft_active or tutorial_active or player == null or entities == null:
		_obj_beacon_panel.visible = false
		return
	var staged: int = player.staged_orbs.size()
	var cap: int = maxi(1, int(player.build_stats.get("orb_slots", 6)))
	var nearly_full: bool = staged >= maxi(3, int(ceil(float(cap) * 0.7)))
	var nearest_t: Vector2 = Vector2.ZERO
	var has_tower: bool = false
	var best_d2: float = INF
	for t: Dictionary in entities.towers:
		if float(t.get("hp", 0.0)) <= 0.0:
			continue
		var tp: Vector2 = t.get("pos", Vector2.ZERO) as Vector2
		var d2: float = player.global_position.distance_squared_to(tp)
		if d2 < best_d2:
			best_d2 = d2
			nearest_t = tp
			has_tower = true
	var dir_arrow: String = ""
	if has_tower:
		var delta_v: Vector2 = nearest_t - player.global_position
		if absf(delta_v.x) > absf(delta_v.y) * 1.15:
			dir_arrow = "-> " if delta_v.x >= 0.0 else "<- "
		else:
			dir_arrow = "UP " if delta_v.y < 0.0 else "DN "
	var accent: Color = Color("fde047") if nearly_full else (Color("22d3ee") if has_tower else Color("4ade80"))
	var sb: StyleBoxFlat = _obj_beacon_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if sb != null:
		sb.border_color = accent
	_obj_beacon_lbl.add_theme_color_override("font_color", accent)
	if nearly_full and has_tower:
		_obj_beacon_lbl.text = "%sBANK ORBS (%d/%d) -> TOWER!" % [dir_arrow, staged, cap]
	elif has_tower:
		_obj_beacon_lbl.text = "%sBREAK CRYSTAL TOWER" % dir_arrow
	elif run_pot_egp >= 120:
		_obj_beacon_lbl.text = "SAFE POT: %d EGP  ·  [C] CASH OUT" % run_pot_egp
	else:
		_obj_beacon_lbl.text = "KO ENEMIES TO CHARGE WAVE"
	_obj_beacon_panel.visible = true


func _build_sector_radar_strip() -> void:
	_radar_strip = _SectorRadarStrip.new()
	_radar_strip.name = "SectorRadarStrip"
	_radar_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radar_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_radar_strip.custom_minimum_size = Vector2(220, 26)
	_radar_strip.visible = false
	var row_parent: HBoxContainer = bottom_strip_panel.get_node_or_null("Margin/Row") as HBoxContainer
	if row_parent != null:
		row_parent.add_child(_radar_strip)
		if controls_strip_label != null:
			row_parent.move_child(_radar_strip, controls_strip_label.get_index() + 1)
	else:
		retro_hud.add_child(_radar_strip)


func _build_stat_upgrade_strip() -> void:
	var vbox: VBoxContainer = draft_overlay.get_node_or_null("Margin/VBox") as VBoxContainer
	if vbox == null:
		return
	var strip_panel := PanelContainer.new()
	strip_panel.name = "IncrementalStatsPanel"
	_stat_upgrade_panel = strip_panel
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.05, 0.09, 0.94)
	sb.border_color = Color("22d3ee")
	sb.set_border_width_all(1)
	sb.set_content_margin_all(6)
	strip_panel.add_theme_stylebox_override("panel", sb)

	var svbox := VBoxContainer.new()
	svbox.add_theme_constant_override("separation", 4)
	strip_panel.add_child(svbox)

	_stat_hint_lbl = Label.new()
	_stat_hint_lbl.text = "POT STATS (SPENDS RUN POT · 40% REBATE ON CASH OUT)"
	_stat_hint_lbl.add_theme_color_override("font_color", Color("38bdf8"))
	_stat_hint_lbl.add_theme_font_size_override("font_size", 10)
	_stat_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	svbox.add_child(_stat_hint_lbl)

	_stat_upgrade_row = HBoxContainer.new()
	_stat_upgrade_row.add_theme_constant_override("separation", 6)
	svbox.add_child(_stat_upgrade_row)

	var defs: Array[Dictionary] = [
		{"key": "punch", "col": Color("ff551a"), "tip": "[Z] Punch Mastery: +18% melee damage/lvl, +6% reach, +6% crit, +12% wall-splat & knockback, +5% attack speed."},
		{"key": "gun", "col": Color("38bdf8"), "tip": "[X] Weapon Drop Mastery (EXP): x1.20 weapon dmg/lvl, +2.0s duration & +3 ammo per picked-up drop!"},
		{"key": "agility", "col": Color("34d399"), "tip": "[V] Kinematic Thrusters: +10% speed & jump/dash boost, +18px magnet. Lv.2/4: +1 Orb Slot. Lv.3: Extra Air Jump."},
		{"key": "vitality", "col": Color("fde047"), "tip": "[B] Cyber Frame: +25 Max HP, +12 Shield, +5% Armor DR, +8% Vitality-to-Power, faster shield regen, +15 instant heal."},
	]
	for d: Dictionary in defs:
		var skey: String = str(d["key"])
		var bcol: Color = d["col"] as Color
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 32)
		btn.add_theme_font_size_override("font_size", 11)
		btn.tooltip_text = str(d["tip"])
		var ssb := StyleBoxFlat.new()
		ssb.bg_color = Color(0.04, 0.06, 0.11, 0.96)
		ssb.border_color = bcol
		ssb.border_width_left = 3
		ssb.border_width_top = 1
		ssb.border_width_right = 1
		ssb.border_width_bottom = 1
		ssb.set_content_margin_all(4)
		var ssb_h := ssb.duplicate() as StyleBoxFlat
		ssb_h.bg_color = Color(bcol.r * 0.25, bcol.g * 0.25, bcol.b * 0.25, 0.96)
		ssb_h.border_color = Color("ffffff")
		var ssb_d := ssb.duplicate() as StyleBoxFlat
		ssb_d.bg_color = Color(0.03, 0.04, 0.07, 0.72)
		ssb_d.border_color = Color("334155")
		btn.add_theme_stylebox_override("normal", ssb)
		btn.add_theme_stylebox_override("hover", ssb_h)
		btn.add_theme_stylebox_override("focus", ssb_h)
		btn.add_theme_stylebox_override("disabled", ssb_d)
		var captured_k: String = skey
		btn.pressed.connect(func() -> void: _on_buy_stat_upgrade(captured_k))
		_stat_upgrade_row.add_child(btn)
		_stat_buttons[skey] = btn

	vbox.add_child(strip_panel)
	var action_row: Node = vbox.get_node_or_null("ActionRow")
	if action_row != null:
		vbox.move_child(strip_panel, action_row.get_index())


func _refresh_stat_upgrade_strip() -> void:
	if _stat_buttons.is_empty():
		return
	for skey: String in _stat_buttons.keys():
		var btn: Button = _stat_buttons[skey]
		var lvl: int = int(card_system.stat_upgrades.get(skey, 0))
		var cost: int = CardSystem.get_stat_upgrade_cost(skey, lvl)
		match skey:
			"punch":
				btn.text = "[Z] PUNCH DMG Lv.%d · %d" % [lvl, cost]
			"gun":
				var cur_t: int = mini(5, 1 + int(lvl / 2))
				var nxt_t: int = mini(5, 1 + int((lvl + 1) / 2))
				var t_cue: String = "T%d->T%d!" % [cur_t, nxt_t] if nxt_t > cur_t else ("T5+" if cur_t >= 5 else "T%d" % cur_t)
				btn.text = "[X] DROP MAST. Lv.%d · %d" % [lvl, cost]
			"agility":
				var m_cue: String = " +AIR!" if lvl == 2 else (" +ORB!" if (lvl == 1 or lvl == 3) else "")
				btn.text = "[V] SPEED/MAG Lv.%d%s · %d" % [lvl, m_cue, cost]
			"vitality":
				btn.text = "[B] HP/SHD Lv.%d · %d" % [lvl, cost]
			_:
				btn.text = "+%s Lv.%d · %d" % [skey.to_upper(), lvl, cost]
		btn.disabled = run_pot_egp < cost


func _on_buy_stat_upgrade(stat_key: String) -> void:
	if _modal_guard_timer > 0.0:
		return
	var res: Dictionary = card_system.buy_stat_upgrade(stat_key, run_pot_egp)
	if not bool(res.get("ok", false)):
		SfxSynth.play("pod_alarm", 0.85, -10.0)
		return
	var cost: int = int(res.get("cost", 0))
	run_pot_egp -= cost
	pot_spent_on_stats += cost
	_refresh_cached_build()
	player.apply_build(_cached_build, 15.0 if stat_key == "vitality" else 0.0, current_wave)
	if current_wave >= 2 and not GameState.is_cozy_mode() and not _is_relaxed_draft():
		draft_timer = minf(18.0 if current_wave == 2 else FAST_DRAFT_DURATION, draft_timer + 2.5)
	var cash_key: String = _key("cash_out", "C").to_upper()
	var invest_rebate: int = int(floor(float(pot_spent_on_stats) * 0.40))
	var rebate_hdr: String = " (+%d REBATE)" % invest_rebate if invest_rebate > 0 else ""
	draft_title_label.text = "WAVE %d CLEARED  //  SCORE %d  ·  POT: %d EGP%s" % [current_wave, run_score, run_pot_egp, rebate_hdr]
	cash_out_button.text = "[%s] CASH OUT (+%d EGP)" % [cash_key, run_pot_egp + invest_rebate]
	SfxSynth.play("card_pick", 1.18, -7.0)
	_refresh_stat_upgrade_strip()
	_refresh_retro_hud()


func _build_tutorial_banner() -> void:
	_tut_panel = PanelContainer.new()
	_tut_panel.name = "TutorialBanner"
	_tut_panel.visible = false
	_tut_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_tut_panel.offset_left = -310.0
	_tut_panel.offset_top = 74.0
	_tut_panel.offset_right = 310.0
	_tut_panel.offset_bottom = 118.0
	_tut_panel.theme = _retro_theme
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.06, 0.11, 0.94)
	sb.border_color = Color("22d3ee")
	sb.border_width_left = 4
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(0)
	sb.set_content_margin_all(8)
	_tut_panel.add_theme_stylebox_override("panel", sb)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	_tut_panel.add_child(hbox)

	_tut_label = Label.new()
	_tut_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tut_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tut_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tut_label.add_theme_color_override("font_color", Color("fde047"))
	_tut_label.add_theme_font_size_override("font_size", 12)
	hbox.add_child(_tut_label)

	_tut_skip_btn = Button.new()
	_tut_skip_btn.text = "[T] SKIP >>"
	_tut_skip_btn.custom_minimum_size = Vector2(96, 28)
	_tut_skip_btn.add_theme_font_size_override("font_size", 11)
	_tut_skip_btn.pressed.connect(skip_tutorial)
	hbox.add_child(_tut_skip_btn)
	retro_hud.add_child(_tut_panel)


func _start_tutorial() -> void:
	tutorial_active = true
	tutorial_step = 0
	_tut_clear_delay = 0.0
	_refresh_cached_build()
	player.apply_build(_cached_build, 0.0, 1)
	player.global_position = arena.get_nearest_safe_spawn(260.0)
	player.velocity = Vector2.ZERO
	_set_tutorial_step(0)


func _set_tutorial_step(step_idx: int) -> void:
	tutorial_step = step_idx
	_tut_clear_delay = 0.0
	_tut_start_x = player.global_position.x
	_tut_moved = false
	_tut_jumped = false
	_tut_panel.visible = true
	entities.start_tutorial_step(step_idx, arena, player.global_position.x)
	match step_idx:
		0:
			_tut_label.text = "TRAINING 1/3: MOVE [A/D] · JUMP [SPACE] · DASH [SHIFT]"
		1:
			_tut_label.text = "TRAINING 2/3: PUNCH [LMB/J] GUARD-BREAK + SHOOT [RMB/K] — 2 FOES"
		2:
			_tut_label.text = "TRAINING 3/3: GRAB ORBS -> PUNCH TOWER [LMB/J] TO BANK EGP!"
	GameState.current_zone_label = "Café Arcade · Training (%d/3)" % (step_idx + 1)
	_refresh_clock_label()


func skip_tutorial() -> void:
	if not tutorial_active:
		return
	tutorial_active = false
	GameState.arcade_tutorial_done = true
	if _tut_panel != null:
		_tut_panel.visible = false
	run_score = 0
	run_pot_egp = 0
	if player != null:
		player.hp = player.max_hp
		player.shield = player.max_shield
		player.drain_staged_orbs()
		player.clear_temp_weapon()
	SfxSynth.play("orb_bank", 1.08, -6.0)
	_start_wave(1)


func _build_arcade_world() -> void:
	arcade_viewport.msaa_2d = Viewport.MSAA_DISABLED
	# Lock pure obsidian void behind everything inside the SubViewport so zero grey clear color leaks
	var bg_layer := CanvasLayer.new()
	bg_layer.layer = -5
	var bg_fill := ColorRect.new()
	bg_fill.color = Color("0b1324")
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
	camera_2d.zoom = Vector2(1.5, 1.5)
	camera_2d.position = Vector2(player.global_position.x + 48.0, 255.0)
	arcade_viewport.add_child(camera_2d)

	_refresh_cached_build()
	player.apply_build(_cached_build, 0.0, 1)


func _get_visible_world_size() -> Vector2:
	if arcade_viewport != null and camera_2d != null and arcade_viewport.size.x >= 900 and arcade_viewport.size.y > 0 and arcade_viewport.size.y < arcade_viewport.size.x and camera_2d.zoom.x > 0.01:
		return Vector2(arcade_viewport.size) / camera_2d.zoom
	return Vector2(VIEW_W, VIEW_H)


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
	entities.score_earned.connect(add_run_score)
	entities.boss_hit_landed.connect(_on_boss_hit)
	entities.player_hit_landed.connect(_on_player_hurt)
	entities.enemy_killed_siphon.connect(_on_enemy_killed_siphon)
	entities.combat_impact.connect(_on_combat_impact)
	entities.bonus_egp_earned.connect(_on_bonus_egp_earned)

	boss.boss_defeated.connect(_on_boss_defeated)
	boss.boss_attack_hazard.connect(func(_h: Dictionary) -> void:
		SfxSynth.play("boss_warn", 1.18, -11.0)
		_add_shake(2.2)
	)
	player.weapon_changed.connect(func(kind: String, t_left: float, ammo: int, max_a: int) -> void:
		if aim_mode_label == null:
			return
		if kind.is_empty():
			aim_mode_label.text = "[%s]" % Loc.t("arc_unarmed")
			aim_mode_label.add_theme_color_override("font_color", Color("22d3ee"))
		else:
			var w_name: String = Loc.t("arc_wpn_" + kind)
			aim_mode_label.text = "[%s %d/%d · %.1fs]" % [w_name, ammo, max_a, t_left]
			aim_mode_label.add_theme_color_override("font_color", Color("fde047"))
	)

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
	if player != null:
		aim_mode_label.text = "[%s]" % (Loc.t("arc_unarmed") if player.equipped_weapon.is_empty() else ("%s %d/%d" % [Loc.t("arc_wpn_" + player.equipped_weapon), player.weapon_ammo, player.weapon_max_ammo]))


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
		GameState.return_to_cabinet_spawn = true
		SceneRouter.go_to("net_cafe_3d")
	)
	btn_row.add_child(_wipe_exit_btn)


func _start_wave(wave_num: int) -> void:
	tutorial_active = false
	if _tut_panel != null:
		_tut_panel.visible = false
	current_wave = wave_num
	draft_active = false
	_wave_clear_beat = 0.0
	_modal_guard_timer = 0.0
	_deferred_focus_btn = null
	retro_hud.visible = true
	draft_scrim.visible = false
	draft_overlay.visible = false
	forge_picker_panel.visible = false
	_forge_selected_indices.clear()

	_refresh_cached_build()
	arena.crystal_zone_chance = float(_cached_build.get("crystal_zone_chance", 0.28))
	arena.jump_pad_boost = float(_cached_build.get("jump_pad_boost", 1.0))
	var wave_heal: float = player.max_hp * 0.12 if wave_num > 1 else 0.0
	player.apply_build(_cached_build, wave_heal, wave_num)
	entities.start_wave(current_wave, arena, _cached_build, player.global_position.x)

	if current_wave >= 3 and current_wave % 2 == 1:
		var boss_idx: int = ((current_wave - 3) / 2) % 5
		boss.spawn_boss(boss_idx, current_wave, camera_2d.position)
		boss_hud_panel.visible = true
		var shock_cue: String = "" if _learned_boss_shockwave else " · BREAK TOWERS!"
		boss_name_label.text = "[!] BOSS: %s%s" % [MathArtBosses.BOSS_NAMES[boss_idx], shock_cue]
		boss_hp_bar.value = 100.0
		SfxSynth.play("boss_warn", 1.0, -6.0)
		SfxSynth.set_arcade_pulse_state("boss")
		_trigger_glitch(0.22)
	else:
		if boss.active:
			boss.dismiss_boss()
		boss_hud_panel.visible = false
		SfxSynth.set_arcade_pulse_state("normal")

	GameState.current_zone_label = "Café Arcade · Wave %d" % current_wave
	_show_wave_banner(current_wave)
	_refresh_retro_hud()


func _process(delta: float) -> void:
	if _modal_guard_timer > 0.0:
		_modal_guard_timer = maxf(0.0, _modal_guard_timer - delta)
		if _modal_guard_timer <= 0.0 and _deferred_focus_btn != null and is_instance_valid(_deferred_focus_btn) and _deferred_focus_btn.is_visible_in_tree():
			_deferred_focus_btn.grab_focus()
			_deferred_focus_btn = null

	if get_tree().paused or confirm_dialog.visible or _wipe_overlay_visible:
		return

	_wrap_cd_timer = maxf(0.0, _wrap_cd_timer - delta)
	_wrap_popup_cd = maxf(0.0, _wrap_popup_cd - delta)

	if not GameState.is_cozy_mode() and not tutorial_active:
		GameState.tick_global_clock(delta)

	if _pager_timer > 0.0:
		_pager_timer -= delta
		if _pager_timer <= 0.0:
			pager_alert_panel.visible = false

	if _crt_mat != null:
		_glitch_pulse = maxf(0.0, _glitch_pulse - delta)
		var pulse_amp: float = 0.0 if _is_reduce_flashes() or not _is_crt_enabled() else _glitch_pulse * 0.65
		_crt_mat.set_shader_parameter("glitch_intensity", pulse_amp)

	var s_info: Dictionary = entities.get_streak_info()
	if _bezel_decor != null:
		_bezel_decor.advance(delta, run_pot_egp, current_wave, bool(s_info.get("fever_active", false)))

	var show_radar: bool = not tutorial_active and not draft_active and (_combat_verbs_learned or current_wave >= 2)
	if controls_strip_label != null:
		controls_strip_label.visible = not show_radar
	if _radar_strip != null:
		_radar_strip.visible = show_radar
	_obj_beacon_accum += delta
	if _obj_beacon_accum >= 0.12:
		_obj_beacon_accum = 0.0
		_update_objective_beacon()

	if draft_active:
		if _last_pulse_mode != "draft":
			_last_pulse_mode = "draft"
			SfxSynth.set_arcade_pulse_state("draft")
		var relaxed: bool = GameState.is_cozy_mode() or _is_relaxed_draft()
		if current_wave == 1:
			draft_timer_label.text = "FIRST DRAFT · TAKE YOUR TIME"
		elif relaxed:
			draft_timer_label.text = "RELAXED · PICK ANYTIME"
		elif forge_picker_panel.visible:
			draft_timer_label.text = "FORGE OPEN (PAUSED)"
		else:
			draft_timer -= delta
			draft_timer_label.text = "PICK IN %.1fs" % maxf(0.0, draft_timer)
			if draft_timer <= 0.0 and not _draft_options.is_empty():
				_pick_draft_card(_draft_options[0])


func _physics_process(delta: float) -> void:
	if get_tree().paused or confirm_dialog.visible or _wipe_overlay_visible or draft_active:
		return

	if _wave_clear_beat > 0.0:
		_wave_clear_beat -= delta
		player.invuln_timer = maxf(player.invuln_timer, 0.25)
		var beat_vis: Vector2 = _get_visible_world_size()
		var cam_rect_beat := Rect2(camera_2d.position - beat_vis * 0.5, beat_vis)
		var beat_d: float = delta * 0.30 if _wave_clear_beat > 0.57 else delta * 0.72
		if _wave_clear_beat <= 0.57:
			entities.vacuum_all_orbs(player, delta)
		entities.step_entities(beat_d, arena, player, boss, _cached_build, cam_rect_beat)
		var th_b: Dictionary = get_wave_theme(current_wave)
		_backdrop.advance(beat_d, camera_2d.position, th_b["sky_top"] as Color, th_b["sky_bot"] as Color)
		_refresh_retro_hud()
		if _wave_clear_beat <= 0.0:
			_finalize_wave_clear_to_draft()
		return

	if _hitstop > 0.0:
		_hitstop -= delta
		player.sample_action_buffers(delta)
		if _shake_amp > 0.1 and _shake_scale() > 0.01:
			_shake_amp = lerpf(_shake_amp, 0.0, delta * 14.0)
			camera_2d.offset = Vector2(randf_range(-_shake_amp, _shake_amp), randf_range(-_shake_amp, _shake_amp))
		else:
			_shake_amp = 0.0
			camera_2d.offset = Vector2.ZERO
		return

	var vis_size: Vector2 = _get_visible_world_size()
	var vc_rect: Rect2 = viewport_container.get_global_rect()
	var mouse_in: bool = false
	var world_mouse := Vector2.ZERO
	if vc_rect.size.x > 1.0 and vc_rect.size.y > 1.0:
		var local_mouse: Vector2 = get_viewport().get_mouse_position() - vc_rect.position
		var vp_uv := Vector2(local_mouse.x / vc_rect.size.x, local_mouse.y / vc_rect.size.y)
		world_mouse = camera_2d.position - vis_size * 0.5 + Vector2(vp_uv.x * vis_size.x, vp_uv.y * vis_size.y)
		mouse_in = vp_uv.x >= 0.0 and vp_uv.x <= 1.0 and vp_uv.y >= 0.0 and vp_uv.y <= 1.0
		player.set_aim_world_pos(world_mouse, mouse_in)

	if player.auto_aim_enabled:
		var lock_info: Dictionary = entities.get_auto_aim_target(player.global_position, boss, player.facing)
		player.set_auto_aim_target(lock_info["pos"] as Vector2, bool(lock_info["valid"]), bool(lock_info.get("tower_ahead", false)))
		entities.manual_aim_valid = false
	else:
		player.set_auto_aim_target(Vector2.ZERO, false, false)
		entities.locked_target_valid = false
		entities.manual_aim_pos = world_mouse
		entities.manual_aim_valid = mouse_in

	# Opposite-screen fall wrap: rescues toward nearest safe island without infinite invulnerability loop
	var bottom_wrap_y: float = maxf(468.0, camera_2d.position.y + vis_size.y * 0.5 + 18.0)
	if player.global_position.y > bottom_wrap_y:
		var top_entry_y: float = camera_2d.position.y - vis_size.y * 0.5 - 6.0
		var safe_sp: Vector2 = arena.get_nearest_safe_spawn(player.global_position.x)
		player.global_position.x += clampf(safe_sp.x - player.global_position.x, -140.0, 140.0)
		player.wrap_to_top_of_screen(top_entry_y)
		if _wrap_cd_timer > 0.0:
			player.invuln_timer = minf(player.invuln_timer, 0.20)
		else:
			player.invuln_timer = minf(player.invuln_timer, 0.45)
			_wrap_cd_timer = 1.5
		if _wrap_popup_cd <= 0.0:
			_wrap_popup_cd = 1.2
			entities._append_particle({"kind": "ring", "pos": player.global_position + Vector2(0.0, 14.0), "radius": 22.0, "col": Color("22d3ee"), "life": 0.28, "max_life": 0.28})
			entities._spawn_popup(player.global_position + Vector2(0.0, 18.0), "WRAP!", Color("22d3ee"))

	if tutorial_active:
		_step_tutorial_progress(delta)

	arena.update_streaming(player.global_position.x, delta)
	player.step_player(delta, arena)

	var target_cam_x: float = player.global_position.x + player.facing * 48.0
	var target_cam_y: float = clampf(player.global_position.y - 36.0, -140.0, 265.0)
	camera_2d.position = camera_2d.position.lerp(Vector2(target_cam_x, target_cam_y), delta * 7.5)
	if _shake_amp > 0.1 and _shake_scale() > 0.01:
		_shake_amp = lerpf(_shake_amp, 0.0, delta * 14.0)
		camera_2d.offset = Vector2(randf_range(-_shake_amp, _shake_amp), randf_range(-_shake_amp, _shake_amp))
	else:
		_shake_amp = 0.0
		camera_2d.offset = Vector2.ZERO

	var cam_rect := Rect2(camera_2d.position - vis_size * 0.5, vis_size)
	if boss.active:
		boss.step_boss(delta, camera_2d.position)
		boss_hp_bar.value = (boss.hp / maxf(1.0, boss.max_hp)) * 100.0
	entities.step_entities(delta, arena, player, boss, _cached_build, cam_rect)
	_check_score_wave_clear()
	var s_info: Dictionary = entities.get_streak_info()
	var f_on: bool = bool(s_info.get("fever_active", false))
	player.fever_active = f_on
	var next_pulse: String = "fever" if f_on else ("boss" if boss.active else "normal")
	if next_pulse != _last_pulse_mode:
		_last_pulse_mode = next_pulse
		SfxSynth.set_arcade_pulse_state(next_pulse)
	var th_now: Dictionary = get_wave_theme(current_wave)
	_backdrop.advance(delta, camera_2d.position, th_now["sky_top"] as Color, th_now["sky_bot"] as Color)
	if _wave_banner_timer > 0.0 and _wave_banner_panel != null:
		_wave_banner_timer = maxf(0.0, _wave_banner_timer - delta)
		_wave_banner_panel.modulate.a = clampf(_wave_banner_timer / 0.45, 0.0, 1.0) if _wave_banner_timer < 0.45 else 1.0
		if _wave_banner_timer <= 0.0:
			_wave_banner_panel.visible = false
	if _pot_flash_timer > 0.0:
		_pot_flash_timer = maxf(0.0, _pot_flash_timer - delta)
		if _pot_flash_timer <= 0.0:
			egp_hud_label.add_theme_color_override("font_color", Color("fde047"))
	if _radar_strip != null and _radar_strip.visible:
		_radar_accum += delta
		if _radar_accum >= 0.083:
			_radar_accum = 0.0
			_radar_strip.update_radar(
				player.global_position,
				player.facing,
				cam_rect,
				arena.get_radar_snapshot(player.global_position.x, 1100.0),
				entities.towers,
				entities.enemies
			)
	_refresh_retro_hud()


func _step_tutorial_progress(delta: float) -> void:
	if _tut_clear_delay > 0.0:
		_tut_clear_delay -= delta
		if _tut_clear_delay <= 0.0:
			if tutorial_step < 2:
				_set_tutorial_step(tutorial_step + 1)
			else:
				skip_tutorial()
		return
	match tutorial_step:
		0:
			if absf(player.global_position.x - _tut_start_x) >= 36.0:
				_tut_moved = true
			if not player.is_on_floor():
				_tut_jumped = true
			if _tut_moved and _tut_jumped:
				_tut_clear_delay = 0.50
				_tut_label.text = "GREAT MOVEMENT! SPAWNING TARGET DRONES..."
		1:
			if entities.enemies.is_empty():
				_tut_clear_delay = 0.55
				_tut_label.text = "NICE SHOTS! NOW LEARN CRYSTAL TOWER BANKING..."
		2:
			if entities.towers.is_empty():
				_tut_clear_delay = 0.65
				_tut_label.text = "TOWER BANKED! STARTING WAVE 1 — GOOD LUCK!"


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or confirm_dialog.visible:
		return
	if _wipe_overlay_visible:
		if _modal_guard_timer <= 0.0 and event is InputEventKey and event.pressed and not event.echo:
			var wke := event as InputEventKey
			if wke.keycode == KEY_R:
				get_viewport().set_input_as_handled()
				SceneRouter.reload_current()
			elif wke.keycode == KEY_E:
				get_viewport().set_input_as_handled()
				GameState.return_to_cabinet_spawn = true
				SceneRouter.go_to("net_cafe_3d")
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if ke.keycode == KEY_T and tutorial_active and not draft_active:
			skip_tutorial()
			get_viewport().set_input_as_handled()
			return
		if ke.keycode == KEY_TAB and not draft_active:
			player.auto_aim_enabled = not player.auto_aim_enabled
			aim_mode_label.text = "[%s]" % (Loc.t("arc_unarmed") if player.equipped_weapon.is_empty() else ("%s %d/%d" % [Loc.t("arc_wpn_" + player.equipped_weapon), player.weapon_ammo, player.weapon_max_ammo]))
			SfxSynth.play("ui_click", 1.1, -9.0)
			get_viewport().set_input_as_handled()
			return
		if draft_active:
			if _modal_guard_timer > 0.0:
				return
			if not forge_picker_panel.visible:
				for k_i: int in range(mini(5, _draft_options.size())):
					if ke.keycode == KEY_1 + k_i:
						_pick_draft_card(_draft_options[k_i])
						get_viewport().set_input_as_handled()
						return
			if current_wave >= 2 and not forge_picker_panel.visible:
				var stat_key_map: Dictionary = {
					KEY_Z: "punch",
					KEY_X: "gun",
					KEY_V: "agility",
					KEY_B: "vitality",
				}
				if stat_key_map.has(ke.keycode):
					_on_buy_stat_upgrade(str(stat_key_map[ke.keycode]))
					get_viewport().set_input_as_handled()
					return
			if event.is_action_pressed("cash_out"):
				_request_leave_arcade()
				get_viewport().set_input_as_handled()
				return
			if ke.keycode == KEY_F and card_system.owned_cards.size() >= 2:
				_on_forge_button_pressed()
				get_viewport().set_input_as_handled()
				return
		elif event.is_action_pressed("cash_out"):
			_request_leave_arcade()
			get_viewport().set_input_as_handled()


func _on_player_melee(center: Vector2, radius: float, dir: Vector2, damage: float, knockback: float, move_kind: String = "jab") -> void:
	_tut_did_melee = true
	if _tut_did_shot:
		_combat_verbs_learned = true
	var before_hits: int = entities.enemies.size()
	entities.apply_melee_hit(center, radius, dir, damage, knockback, arena, player, boss, _cached_build, move_kind)
	if entities.enemies.size() < before_hits:
		_trigger_glitch(0.06)


func _on_player_shot(origin: Vector2, aim_dir: Vector2, damage: float, pierce: int, ricochet: int = 0, gun_tier: int = 1, hyper_splash: bool = false) -> void:
	_tut_did_shot = true
	if _tut_did_melee:
		_combat_verbs_learned = true
	entities.spawn_player_shot(origin, aim_dir, damage, pierce, ricochet, gun_tier, hyper_splash)


func _on_combat_impact(intensity: float, hitstop_sec: float) -> void:
	_hitstop = maxf(_hitstop, hitstop_sec)
	_add_shake(intensity)


func _on_player_bomb(origin: Vector2, vel: Vector2, damage: float, radius: float, fuse: float = 0.55) -> void:
	entities.spawn_bomb(origin, vel, damage, radius, fuse)


func _on_player_passive(kind: String, origin: Vector2, radius: float, damage: float) -> void:
	entities.apply_passive_pulse(kind, origin, radius, damage, arena, player, _cached_build)


func _on_bonus_egp_earned(amount: int) -> void:
	run_pot_egp += amount
	_check_milestone_toast()
	_refresh_retro_hud()


func _check_milestone_toast() -> void:
	var invest_rebate: int = int(floor(float(pot_spent_on_stats) * 0.40))
	var projected: int = GameState.egp_balance + run_pot_egp + player.get_staged_egp_total() + invest_rebate
	var cash_k: String = _key("cash_out", "C").to_upper()
	for lm: Dictionary in [
		{"name": "EL-ABD SWEETS", "cost": 60, "owned": GameState.has_sweets_box},
		{"name": "TAILORED SUIT", "cost": 190, "owned": GameState.has_outfit_piece("formal_suit")},
		{"name": "SMART CASUAL", "cost": 250, "owned": GameState.has_outfit_piece("casual_blazer") and GameState.has_outfit_piece("casual_jeans")},
		{"name": "FULL FORMAL SET", "cost": 440, "owned": GameState.has_outfit_piece("formal_suit") and GameState.has_outfit_piece("formal_tie") and GameState.has_outfit_piece("formal_shoes")},
	]:
		var ln: String = str(lm["name"])
		if not bool(lm["owned"]) and projected >= int(lm["cost"]) and not _announced_milestones.has(ln):
			_announced_milestones.append(ln)
			if _bezel_decor != null:
				_bezel_decor.show_toast("%s AFFORDABLE · [%s] CASH OUT" % [ln, cash_k])
			SfxSynth.play("coin_pickup", 1.15, -7.0)
			break


func _on_tower_shattered(egp_banked: int, _was_high: bool, pos: Vector2) -> void:
	run_pot_egp += maxi(15, egp_banked)
	_check_milestone_toast()
	player.apply_siphon_on_kill(1, true)
	if boss != null and boss.active:
		_learned_boss_shockwave = true
		var shock_dmg: float = boss.max_hp * 0.30
		boss.damage_boss(shock_dmg)
		boss_name_label.text = "[!] BOSS: %s" % MathArtBosses.BOSS_NAMES[int(boss.current_type)]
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


func add_run_score(points: int) -> void:
	if points <= 0:
		return
	run_score += points
	_check_score_wave_clear()
	_refresh_retro_hud()


func _check_score_wave_clear() -> void:
	if tutorial_active or draft_active or _wave_clear_beat > 0.0 or _wipe_overlay_visible:
		return
	if run_score >= ArcadeEntities.get_score_for_wave(current_wave):
		_on_wave_cleared(current_wave, run_score)


func _on_boss_defeated(_idx: int, b_name: String, reward_egp: int) -> void:
	bosses_cleared_this_run += 1
	var final_reward: int = int(round(float(reward_egp) * run_streak_mult * (1.0 + float(_cached_build.get("egp_mult_bonus", 0.0))) * GameState.get_egp_multiplier()))
	run_pot_egp += final_reward
	boss_hud_panel.visible = false
	entities._spawn_popup(player.global_position + Vector2(0, -28), "%s VANQUISHED +%d EGP!" % [b_name, final_reward], Color("fde047"))
	SfxSynth.play("orb_bank", 1.15, -4.0)
	_trigger_glitch(0.30)
	add_run_score(180)


func _on_player_hurt(dmg: float, knock_dir: Vector2) -> void:
	if player.take_hit(dmg, knock_dir):
		_trigger_glitch(0.22)
		_add_shake(3.8)


func _on_player_wiped(lost_staged: int) -> void:
	if _wipe_overlay_visible:
		return
	_wipe_overlay_visible = true
	_modal_guard_timer = 0.30
	draft_active = false
	retro_hud.visible = false
	draft_scrim.visible = false
	draft_overlay.visible = false
	forge_picker_panel.visible = false
	confirm_dialog.visible = false
	SfxSynth.stop_arcade_pulse()
	SfxSynth.play("pod_alarm", 0.72, -5.0)
	SfxSynth.play("glitch_buzz", 0.85, -8.0, 0.12)

	var pre_wipe_pot: int = run_pot_egp
	var salvaged: int = int(floor(float(pre_wipe_pot) * 0.45))
	var lost_pot: int = pre_wipe_pot - salvaged
	GameState.deposit_arcade_pot(salvaged)
	GameState.record_arcade_progress(current_wave, bosses_cleared_this_run)
	GameState.record_arcade_records(current_wave, pre_wipe_pot, int(entities.get_streak_info().get("kills", 0)))
	run_pot_egp = 0
	pot_spent_on_stats = 0
	_refresh_retro_hud()

	var pts_left: int = maxi(0, ArcadeEntities.get_score_for_wave(current_wave) - run_score)
	var near_miss: String = "\nSO CLOSE: ONLY %d SCORE TO WAVE %d!" % [pts_left, current_wave + 1] if pts_left > 0 else ""
	if _wipe_stats_label != null:
		_wipe_stats_label.text = (
			"WAVE REACHED: %d   ·   SCORE: %d   ·   BOSSES: %d%s\n"
			+ "SALVAGED (45%% POT): +%d EGP BANKED TO WALLET\n"
			+ "LOST ON WIPE: -%d POT EGP  &  -%d STAGED ORB EGP\n\n"
			+ "CLOTHES WALLET BALANCE: %d EGP"
		) % [current_wave, run_score, bosses_cleared_this_run, near_miss, salvaged, lost_pot, lost_staged, GameState.egp_balance]
	if _wipe_layer != null:
		_wipe_layer.visible = true
	if _wipe_retry_btn != null:
		_deferred_focus_btn = _wipe_retry_btn


func _on_orb_slots_changed(staged_count: int, _max_slots: int, _staged_egp: int) -> void:
	if staged_count > _prev_staged_count and not tutorial_active:
		add_run_score((staged_count - _prev_staged_count) * 10)
	_prev_staged_count = staged_count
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
	if _wave_clear_beat > 0.0 or draft_active:
		return
	_wave_clear_beat = 0.85
	entities._spawn_popup(player.global_position + Vector2(0.0, -34.0), "WAVE %d CLEARED!" % wave_num, Color("fde047"), true)
	SfxSynth.play("victory", 1.0, -5.0)


func _finalize_wave_clear_to_draft() -> void:
	var residual: int = player.drain_staged_orbs()
	var wave_bonus: int = int(round((28.0 + float(current_wave) * 14.0 + float(residual)) * run_streak_mult * (1.0 + float(_cached_build.get("egp_mult_bonus", 0.0))) * GameState.get_egp_multiplier()))
	run_pot_egp += maxi(25, wave_bonus)
	SfxSynth.play("orb_bank", 1.0, -5.0)
	open_wave_draft()


func open_wave_draft() -> void:
	draft_active = true
	_wave_clear_beat = 0.0
	_modal_guard_timer = 0.30
	draft_timer = 18.0 if current_wave == 2 else FAST_DRAFT_DURATION
	retro_hud.visible = false
	if _wave_banner_panel != null:
		_wave_banner_panel.visible = false
		_wave_banner_timer = 0.0
	draft_scrim.visible = true
	forge_picker_panel.visible = false
	_forge_selected_indices.clear()
	entities.popups.clear()
	entities.queue_redraw()
	if _stat_upgrade_panel != null:
		_stat_upgrade_panel.visible = current_wave >= 2

	_refresh_cached_build()
	_draft_options = card_system.roll_wave_draft(current_wave, _cached_build)

	var cash_key: String = _key("cash_out", "C").to_upper()
	var invest_rebate: int = int(floor(float(pot_spent_on_stats) * 0.40))
	var rebate_hdr: String = " (+%d REBATE)" % invest_rebate if invest_rebate > 0 else ""
	draft_title_label.text = "WAVE %d CLEARED  //  SCORE %d  ·  POT: %d EGP%s" % [current_wave, run_score, run_pot_egp, rebate_hdr]
	var next_mult: float = run_streak_mult + 0.25 + float(_cached_build.get("streak_bonus_add", 0.0))
	var projected_egp: int = GameState.egp_balance + run_pot_egp + invest_rebate
	var ms: Dictionary = GameState.get_next_outfit_milestone(projected_egp)
	var ms_cue: String = ""
	if int(ms.get("target", 0)) > 0:
		if bool(ms.get("reached", false)):
			ms_cue = "  ·  %s READY!" % str(ms["name"]).to_upper()
		else:
			ms_cue = "  ·  %d EGP TO %s" % [int(ms["remaining"]), str(ms["name"]).to_upper()]
	draft_sub_label.text = "PICK 1 UPGRADE (x%.2f NEXT)%s" % [next_mult, ms_cue]
	cash_out_button.text = "[%s] CASH OUT (+%d EGP)" % [cash_key, run_pot_egp + invest_rebate]
	if current_wave == 1:
		draft_timer_label.text = "FIRST DRAFT · TAKE YOUR TIME"
	else:
		draft_timer_label.text = "RELAXED · PICK ANYTIME" if (GameState.is_cozy_mode() or _is_relaxed_draft()) else ("PICK IN %.1fs" % draft_timer)

	var merge_cost: int = card_system.get_next_merge_cost()
	forge_button.visible = card_system.owned_cards.size() >= 2
	forge_button.text = "[F] FORGE (-%d WALLET)" % merge_cost
	forge_button.disabled = not card_system.can_forge_merge()

	for child: Node in draft_cards_row.get_children():
		child.queue_free()

	var cat_colors: Dictionary = {
		"PLAYER_STATS": Color("22d3ee"),
		"ARSENAL": Color("ff551a"),
		"STAGING": Color("fde047"),
		"TOWER_MOD": Color("c084fc"),
		"ENV_MUTATOR": Color("34d399"),
		"CURRENCY": Color("f59e0b"),
		"CORRUPTED": Color("f472b6"),
	}
	var cat_short: Dictionary = {
		"PLAYER_STATS": "VITAL",
		"ARSENAL": "WEAPON",
		"STAGING": "ORB",
		"TOWER_MOD": "TOWER",
		"ENV_MUTATOR": "SECTOR",
		"CURRENCY": "EGP",
		"CORRUPTED": "FUSED",
	}

	var first_btn: Button = null
	for i: int in range(_draft_options.size()):
		var card: Dictionary = _draft_options[i]
		var cat: String = str(card.get("category", "STAT"))
		var rarity: String = str(card.get("rarity", "COMMON")).to_upper()
		var border_col: Color = cat_colors.get(cat, Color("ff551a")) as Color
		var short_tag: String = str(cat_short.get(cat, "STAT"))
		var syn_tag: String = card_system.get_card_synergy_preview(card)

		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 174)
		btn.tooltip_text = "%s [%s · %s]\n%s" % [str(card.get("name", "Card")), short_tag, rarity, str(card.get("chip", "+BONUS"))]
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
		icon_center.custom_minimum_size = Vector2(0, 56)
		vbox.add_child(icon_center)

		var badge := _CardIconBadge.new(cat, str(card.get("id", "")), str(card.get("icon", "")), border_col)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.custom_minimum_size = Vector2(52, 52)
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
		var chip_s: String = str(card.get("chip", "+BONUS"))
		if not syn_tag.is_empty():
			chip_s += "\n%s" % syn_tag
		chip_lbl.text = chip_s
		chip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		chip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		chip_lbl.custom_minimum_size = Vector2(0, 34)
		chip_lbl.add_theme_color_override("font_color", Color("fde047") if not syn_tag.is_empty() else border_col.lightened(0.28))
		chip_lbl.add_theme_font_size_override("font_size", 12)
		vbox.add_child(chip_lbl)

		var card_copy: Dictionary = card.duplicate(true)
		btn.pressed.connect(func() -> void: _pick_draft_card(card_copy))
		draft_cards_row.add_child(btn)
		if first_btn == null:
			first_btn = btn

	draft_overlay.visible = true
	_refresh_stat_upgrade_strip()
	_refresh_retro_hud()
	_deferred_focus_btn = first_btn


func _pick_draft_card(card: Dictionary) -> void:
	if not draft_active or _modal_guard_timer > 0.0:
		return
	card_system.add_card(card)
	_refresh_cached_build()
	var next_w: int = current_wave + 1
	var heal_amt: float = float((card.get("stats", {}) as Dictionary).get("heal_add", 0.0))
	player.apply_build(_cached_build, heal_amt, next_w)
	run_streak_mult += 0.25 + float(_cached_build.get("streak_bonus_add", 0.0))
	SfxSynth.play("card_pick", 1.05, -6.0)
	_start_wave(next_w)
	entities.push_enemies_away_from(player.global_position, 90.0, arena)


func _on_cash_out_pressed() -> void:
	var residual: int = player.drain_staged_orbs()
	var invest_rebate: int = int(floor(float(pot_spent_on_stats) * 0.40))
	var final_pot: int = run_pot_egp + residual + invest_rebate
	GameState.deposit_arcade_pot(final_pot)
	GameState.record_arcade_progress(current_wave, bosses_cleared_this_run)
	GameState.record_arcade_records(current_wave, final_pot, int(entities.get_streak_info().get("kills", 0)))
	run_pot_egp = 0
	pot_spent_on_stats = 0
	SfxSynth.stop_arcade_pulse()
	SfxSynth.play("victory", 1.0, -6.0)
	GameState.return_to_cabinet_spawn = true
	SceneRouter.go_to("net_cafe_3d")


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
	var invest_rebate: int = int(floor(float(pot_spent_on_stats) * 0.40))
	var cash: int = run_pot_egp + staged_preview + invest_rebate
	var rebate_note: String = " (+%d STAT REBATE)" % invest_rebate if invest_rebate > 0 else ""
	_pending_modal = PendingModal.CASH_OUT
	confirm_dialog.open(
		"CASH OUT & EXIT RIG?",
		"BANK +%d EGP%s INTO CLOTHES WALLET (%d EGP CURRENT)?" % [cash, rebate_note, GameState.egp_balance],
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
					var next_fc: int = card_system.get_next_merge_cost()
					forge_button.disabled = not card_system.can_forge_merge()
					forge_button.text = "[F] FUSED! (-%d WALLET)" % next_fc if not forge_button.disabled else "[F] FUSED: %s!" % str(fused.get("name", "CORRUPTED"))
					_refresh_cached_build()
					player.apply_build(_cached_build, 0.0, current_wave)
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
		_crt_mat.set_shader_parameter("crt_enabled", 1.0 if crt_on else 0.0)
		_crt_mat.set_shader_parameter("crt_curvature", 0.012 if crt_on else 0.0)
		_crt_mat.set_shader_parameter("dither_strength", 0.045 if crt_on else 0.0)
		_crt_mat.set_shader_parameter("aberration_amount", 0.0004 if crt_on else 0.0)
		_crt_mat.set_shader_parameter("bloom_strength", 0.12 if crt_on else 0.0)
		_crt_mat.set_shader_parameter("scanline_strength", 0.05 if crt_on else 0.0)
		_crt_mat.set_shader_parameter("vignette_strength", 0.08 if crt_on else 0.0)
		if _is_reduce_flashes():
			_crt_mat.set_shader_parameter("glitch_intensity", 0.0)

	var k_jmp: String = _key("jump", "Space")
	var k_dsh: String = _key("dash", "Shift")
	var k_mel: String = _key("melee", "J")
	var k_sht: String = _key("shoot", "K")
	var k_bmb: String = _key("throwable", "Q")
	var k_csh: String = _key("cash_out", "C")
	var k_pse: String = _key("pause", "Esc")
	controls_strip_label.clip_text = false
	controls_strip_label.text = "%s/%s · %s JMP · %s DSH · LMB PUNCH · %s BMB · TAB AUTO" % [
		_key("move_left", "A"), _key("move_right", "D"), k_jmp.to_upper(), k_dsh.to_upper(), k_bmb.to_upper()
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
	var s_info: Dictionary = entities.get_streak_info()
	var f_on: bool = bool(s_info.get("fever_active", false))
	var prev_threshold: int = 0 if current_wave <= 1 else ArcadeEntities.get_score_for_wave(current_wave - 1)
	var target_score: int = ArcadeEntities.get_score_for_wave(current_wave)
	var fever_tag: String = "  FEVER!" if f_on else ""
	var hp_wave_str: String = "HP %d/%d · SHD %d/%d  x%.2f%s" % [
		int(round(player.hp)),
		int(round(player.max_hp)),
		int(round(player.shield)),
		int(round(player.max_shield)),
		run_streak_mult,
		fever_tag,
	]
	var low_hp: bool = player.hp <= player.max_hp * 0.35
	var staged_cnt: int = player.staged_orbs.size()
	var max_s: int = player.max_orb_slots
	var staged_egp: int = player.get_staged_egp_total()
	var orbs_str: String = "ORBS FULL %d/%d (+%d EGP) — BREAK TOWER!" % [staged_cnt, max_s, staged_egp] if staged_cnt >= max_s else ("ORBS %d/%d · +%d EGP" % [staged_cnt, max_s, staged_egp])
	var egp_str: String = "%d EGP" % run_pot_egp
	var wallet_str: String = "SAFE WALLET · %d EGP" % GameState.egp_balance
	var th: Dictionary = get_wave_theme(current_wave)
	var w_accent: Color = th["color"] as Color
	if _last_pot_seen >= 0 and run_pot_egp > _last_pot_seen:
		_pot_flash_timer = 0.25
		egp_hud_label.add_theme_color_override("font_color", Color("ffffff"))
	_last_pot_seen = run_pot_egp

	if _hp_bar != null:
		_hp_bar.value = (player.hp / maxf(1.0, player.max_hp)) * 100.0
		_hp_bar_fill.bg_color = Color("ff3b5c") if low_hp else Color("22c55e")
	if _shd_bar != null:
		_shd_bar.value = (player.shield / maxf(1.0, player.max_shield)) * 100.0
	if _wave_hud_panel != null:
		_wave_hud_panel.visible = not tutorial_active
		if not tutorial_active:
			_wave_hud_style.border_color = w_accent
			_wave_bar_fill.bg_color = w_accent
			var east_t: int = arena.get_east_tier(player.global_position.x)
			var alt_t: int = arena.get_altitude_tier(player.global_position.y)
			var spatial_mult: float = (1.0 + float(east_t) * 0.28) * (1.0 + float(alt_t) * 0.35)
			var zone_tag: String = " · E+%d S%d x%.2f" % [east_t, alt_t, spatial_mult] if (east_t > 0 or alt_t > 0) else ""
			_wave_title_label.text = "WAVE %02d · %s" % [current_wave, str(th["tag"])]
			_wave_title_label.add_theme_color_override("font_color", w_accent)
			_wave_score_label.text = "%d/%d%s" % [run_score, target_score, zone_tag]
			var span: float = maxf(1.0, float(target_score - prev_threshold))
			_wave_progress_bar.value = clampf(float(run_score - prev_threshold) / span, 0.0, 1.0) * 100.0

	var cache_key: String = "%s|%s|%s|%s|%d|%d|%d|%d" % [hp_wave_str, orbs_str, egp_str, wallet_str, int(low_hp), int(f_on), int(staged_cnt >= max_s), current_wave]
	if cache_key != _hud_cache_key:
		_hud_cache_key = cache_key
		hp_wave_label.text = hp_wave_str
		hp_wave_label.add_theme_color_override("font_color", Color("ff3b5c") if low_hp else (Color("fde047") if f_on else Color("f1f5f9")))
		orbs_hud_label.text = orbs_str
		orbs_hud_label.add_theme_color_override("font_color", Color("ff2e63") if staged_cnt >= max_s else Color("fde047"))
		egp_hud_label.text = egp_str
		if _pot_flash_timer <= 0.0:
			egp_hud_label.add_theme_color_override("font_color", Color("fde047"))
		if _wallet_pill_label != null:
			_wallet_pill_label.text = wallet_str
	_refresh_clock_label()


func _refresh_clock_label() -> void:
	if tutorial_active:
		clock_hud_label.text = "TRAINING · CLOCK PAUSED"
		clock_hud_label.add_theme_color_override("font_color", Color("22d3ee"))
		return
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
	var _fever: bool = false
	var _toast_txt: String = ""
	var _toast_timer: float = 0.0

	func show_toast(msg: String) -> void:
		_toast_txt = msg
		_toast_timer = 3.5
		queue_redraw()

	func advance(delta: float, pot: int, wave: int, fever_on: bool = false) -> void:
		_t += delta
		var changed: bool = pot != _pot or wave != _wave or fever_on != _fever
		if _toast_timer > 0.0:
			_toast_timer = maxf(0.0, _toast_timer - delta)
			if _toast_timer <= 0.0:
				_toast_txt = ""
			changed = true
		if changed:
			_pot = pot
			_wave = wave
			_fever = fever_on
			queue_redraw()

	func _draw() -> void:
		if size.x < 100.0:
			return
		# Calm spacious matte frame — only glows gently on Fever or shows brief 3.5s milestone toast
		draw_rect(Rect2(0, 0, size.x, 14), Color("05060a"))
		draw_rect(Rect2(0, size.y - 14, size.x, 14), Color("05060a"))
		draw_rect(Rect2(0, 0, 14, size.y), Color("06070c"))
		draw_rect(Rect2(size.x - 14, 0, 14, size.y), Color("06070c"))
		if _fever:
			draw_rect(Rect2(13, 13, size.x - 26, size.y - 26), Color(0.99, 0.85, 0.28, 0.45), false, 2.0)
		if _toast_timer > 0.0 and not _toast_txt.is_empty():
			var fnt: Font = ThemeDB.fallback_font
			draw_string(fnt, Vector2(20, size.y - 3), _toast_txt, HORIZONTAL_ALIGNMENT_CENTER, int(size.x - 40), 10, Color("fde047"))


class _EgpCoinBadge extends Control:
	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.44
		draw_circle(c, r, Color("f59e0b"))
		draw_circle(c, r - 1.8, Color("fde047"))
		draw_arc(c + Vector2(-r * 0.16, -r * 0.16), r * 0.52, PI * 1.05, PI * 1.68, 8, Color("ffffff"), 1.6)
		var fnt: Font = ThemeDB.fallback_font
		draw_string(fnt, Vector2(0.0, c.y + 4.5), "E", HORIZONTAL_ALIGNMENT_CENTER, int(size.x), int(maxf(9.0, r * 1.15)), Color("78350f"))


class _VoidBackdrop extends Node2D:
	var _t: float = 0.0
	var _cam_pos: Vector2 = Vector2.ZERO
	var _stars: Array[Vector3] = []
	var _sky_top: Color = Color("0b1324")
	var _sky_bot: Color = Color("111c33")

	func _init() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 2026
		for i: int in range(85):
			_stars.append(Vector3(rng.randf_range(0.0, VIEW_W), rng.randf_range(0.0, VIEW_H), rng.randf_range(0.5, 4.0)))

	func advance(delta: float, cam: Vector2, target_top: Color = Color("0b1324"), target_bot: Color = Color("111c33")) -> void:
		_t += delta
		_cam_pos = cam
		_sky_top = _sky_top.lerp(target_top, clampf(delta * 2.5, 0.0, 1.0))
		_sky_bot = _sky_bot.lerp(target_bot, clampf(delta * 2.5, 0.0, 1.0))
		queue_redraw()

	func _draw() -> void:
		var vp_size := Vector2(VIEW_W, VIEW_H)
		var half: Vector2 = vp_size * 0.5
		var tl: Vector2 = _cam_pos - half
		# Calm deep layered skyline lerped smoothly per wave for unmistakable progression mood
		draw_rect(Rect2(tl - Vector2(180.0, 180.0), vp_size + Vector2(360.0, 360.0)), _sky_top)
		draw_rect(Rect2(tl.x - 180.0, tl.y + vp_size.y * 0.45, vp_size.x + 360.0, vp_size.y * 0.65 + 180.0), _sky_bot)

		# Subtle distant parallax Cairo rooftops & minarets
		var bx_start: float = floor((tl.x - 120.0) / 88.0) * 88.0
		var parallax_x: float = _cam_pos.x * 0.22
		for bi: int in range(-2, 12):
			var wx: float = bx_start + float(bi) * 88.0 - fposmod(parallax_x, 88.0)
			var h: float = 48.0 + float((abs(bi * 37 + 19)) % 68)
			draw_rect(Rect2(wx, tl.y + vp_size.y - h, 72.0, h + 140.0), Color(0.08, 0.13, 0.23, 0.85))
			if bi % 4 == 0:
				draw_rect(Rect2(wx + 28.0, tl.y + vp_size.y - h - 22.0, 14.0, 22.0), Color(0.10, 0.16, 0.28, 0.85))

		for s: Vector3 in _stars:
			var sx: float = tl.x + fposmod(s.x - _cam_pos.x * 0.12, vp_size.x)
			var sy: float = tl.y + fposmod(s.y - _cam_pos.y * 0.05, vp_size.y)
			var tw: float = absf(sin(floor(_t * 6.0) * 0.35 + s.z))
			if tw > 0.38:
				var col := Color(0.75, 0.86, 0.98, tw * 0.38)
				draw_rect(Rect2(sx - 0.5, sy - 0.5, 1.5, 1.5), col)
				if s.z > 3.1:
					draw_line(Vector2(sx - 2.0, sy), Vector2(sx + 2.0, sy), col, 1.0)
					draw_line(Vector2(sx, sy - 2.0), Vector2(sx, sy + 2.0), col, 1.0)


class _SectorRadarStrip extends Control:
	var _player_pos: Vector2 = Vector2.ZERO
	var _player_facing: float = 1.0
	var _cam_rect: Rect2 = Rect2(0.0, 0.0, 834.0, 460.0)
	var _islands: Array = []
	var _ledges: Array = []
	var _jump_pads: Array = []
	var _towers: Array[Dictionary] = []
	var _enemies: Array[Dictionary] = []
	var _span_x: float = 2200.0

	func update_radar(p_pos: Vector2, p_facing: float, cam_rect: Rect2, snapshot: Dictionary, towers_arr: Array[Dictionary], enemies_arr: Array[Dictionary]) -> void:
		_player_pos = p_pos
		_player_facing = p_facing
		_cam_rect = cam_rect
		_islands = snapshot.get("islands", [])
		_ledges = snapshot.get("ledges", [])
		_jump_pads = snapshot.get("jump_pads", [])
		_towers = towers_arr
		_enemies = enemies_arr
		queue_redraw()

	func _map_x(wx: float) -> float:
		var rel: float = (wx - _player_pos.x) / _span_x
		return clampf((0.5 + rel) * size.x, 4.0, size.x - 4.0)

	func _map_y(wy: float) -> float:
		var rel_y: float = clampf(wy / 460.0, 0.10, 0.90)
		return rel_y * size.y

	func _draw() -> void:
		if size.x < 40.0:
			return
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.05, 0.09, 0.88))
		draw_rect(Rect2(Vector2.ZERO, size), Color("334155"), false, 1.5)

		var vx0: float = _map_x(_cam_rect.position.x)
		var vx1: float = _map_x(_cam_rect.end.x)
		if vx1 > vx0 + 4.0:
			draw_rect(Rect2(vx0, 2.0, vx1 - vx0, size.y - 4.0), Color(0.13, 0.83, 0.93, 0.07))
			draw_polyline(PackedVector2Array([Vector2(vx0 + 4.0, 2.0), Vector2(vx0, 2.0), Vector2(vx0, size.y - 2.0), Vector2(vx0 + 4.0, size.y - 2.0)]), Color(0.13, 0.83, 0.93, 0.55), 1.2)
			draw_polyline(PackedVector2Array([Vector2(vx1 - 4.0, 2.0), Vector2(vx1, 2.0), Vector2(vx1, size.y - 2.0), Vector2(vx1 - 4.0, size.y - 2.0)]), Color(0.13, 0.83, 0.93, 0.55), 1.2)

		for isl: Dictionary in _islands:
			var ir: Rect2 = isl["rect"] as Rect2
			var x0: float = _map_x(ir.position.x)
			var x1: float = _map_x(ir.end.x)
			if x1 > x0 + 2.0:
				var iy: float = _map_y(ir.position.y)
				var is_crumb: bool = bool(isl.get("crumbling", false))
				var is_crys: bool = bool(isl.get("crystal", false))
				var col: Color = Color("ff2e63") if is_crumb else (Color("fde047") if is_crys else Color("94a3b8"))
				draw_rect(Rect2(x0, iy, x1 - x0, 3.0), col)
				if is_crumb:
					draw_rect(Rect2(x0 - 1.0, iy - 1.0, (x1 - x0) + 2.0, 5.0), Color("ff2e63"), false, 1.0)

		for ldg: Rect2 in _ledges:
			var lx0: float = _map_x(ldg.position.x)
			var lx1: float = _map_x(ldg.end.x)
			if lx1 > lx0 + 2.0:
				draw_rect(Rect2(lx0, _map_y(ldg.position.y), lx1 - lx0, 1.6), Color("38bdf8"))

		for jp: Vector2 in _jump_pads:
			var px: float = _map_x(jp.x)
			var py: float = _map_y(jp.y)
			draw_colored_polygon(PackedVector2Array([Vector2(px, py - 4.0), Vector2(px + 2.8, py + 1.0), Vector2(px - 2.8, py + 1.0)]), Color("34d399"))

		for e: Dictionary in _enemies:
			var ep: Vector2 = e["pos"] as Vector2
			var mx: float = _map_x(ep.x)
			var my: float = _map_y(ep.y)
			if bool(e.get("is_elite", false)):
				draw_rect(Rect2(mx - 2.2, my - 2.2, 4.4, 4.4), Color("fde047"))
				draw_rect(Rect2(mx - 2.2, my - 2.2, 4.4, 4.4), Color("ff551a"), false, 1.0)
			else:
				draw_circle(Vector2(mx, my), 1.8, Color("fb7185"))

		var half_vis: float = _span_x * 0.48
		for t: Dictionary in _towers:
			var tp: Vector2 = t["pos"] as Vector2
			var t_kind: int = int(t.get("color_kind", 0))
			var t_col: Color = Color("38bdf8") if t_kind == 0 else (Color("fb7185") if t_kind == 1 else Color("fde047"))
			var tx: float = _map_x(tp.x)
			var ty: float = _map_y(tp.y)
			var dm := PackedVector2Array([Vector2(tx, ty - 4.2), Vector2(tx + 3.8, ty), Vector2(tx, ty + 4.2), Vector2(tx - 3.8, ty)])
			draw_colored_polygon(dm, t_col)
			draw_polyline(dm, Color("050507"), 1.0, true)
			if tp.x < _player_pos.x - half_vis:
				draw_polyline(PackedVector2Array([Vector2(10.0, ty - 3.5), Vector2(5.0, ty), Vector2(10.0, ty + 3.5)]), t_col, 1.6)
			elif tp.x > _player_pos.x + half_vis:
				draw_polyline(PackedVector2Array([Vector2(size.x - 10.0, ty - 3.5), Vector2(size.x - 5.0, ty), Vector2(size.x - 10.0, ty + 3.5)]), t_col, 1.6)

		var pcx: float = size.x * 0.5
		var pcy: float = _map_y(_player_pos.y)
		var f_dir: float = signf(_player_facing)
		if f_dir == 0.0:
			f_dir = 1.0
		var chev := PackedVector2Array([
			Vector2(pcx + f_dir * 4.5, pcy),
			Vector2(pcx - f_dir * 3.0, pcy - 3.2),
			Vector2(pcx - f_dir * 1.4, pcy),
			Vector2(pcx - f_dir * 3.0, pcy + 3.2),
		])
		draw_colored_polygon(chev, Color("22d3ee"))
		if _player_pos.y > 406.0 and ThemeDB.fallback_font != null:
			draw_string(ThemeDB.fallback_font, Vector2(pcx - 18.0, size.y - 3.0), "vWRAP", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("22d3ee"))


class _CardIconBadge extends Control:
	var _cat: String
	var _id: String
	var _icon: String
	var _col: Color

	func _init(cat: String, id: String, icon: String, col: Color) -> void:
		_cat = cat
		_id = id
		_icon = icon
		_col = col

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var hi := Color("ffffff")
		var gold := Color("fde047")
		var soft := Color(_col.r, _col.g, _col.b, 0.22)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.04, 0.08, 0.94))
		draw_rect(Rect2(Vector2(3, 3), size - Vector2(6, 6)), Color(_col.r, _col.g, _col.b, 0.09))
		draw_rect(Rect2(Vector2.ZERO, size), _col, false, 1.5)
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				var pt := c + Vector2(sx * (c.x - 4.0), sy * (c.y - 4.0))
				draw_line(pt, pt + Vector2(-sx * 4.0, 0.0), hi, 1.2)
				draw_line(pt, pt + Vector2(0.0, -sy * 4.0), hi, 1.2)

		var k: String = _icon if not _icon.is_empty() else _id
		match k:
			"boots_speed":
				var boot := PackedVector2Array([c + Vector2(-8, -12), c + Vector2(1, -12), c + Vector2(2, 2), c + Vector2(12, 3), c + Vector2(12, 12), c + Vector2(-9, 12)])
				draw_colored_polygon(boot, _col)
				draw_polyline(boot, hi, 1.6, true)
				draw_line(c + Vector2(-15, -3), c + Vector2(-10, -3), gold, 2.0)
				draw_line(c + Vector2(-16, 4), c + Vector2(-11, 4), hi, 1.8)
			"heart_plus":
				draw_circle(c + Vector2(-5.5, -3.5), 6.2, _col)
				draw_circle(c + Vector2(5.5, -3.5), 6.2, _col)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-11.5, -1), c + Vector2(11.5, -1), c + Vector2(0, 13)]), _col)
				draw_line(c + Vector2(-4, 2), c + Vector2(4, 2), hi, 2.4)
				draw_line(c + Vector2(0, -2), c + Vector2(0, 6), hi, 2.4)
			"shield_siphon":
				var spts := PackedVector2Array([c + Vector2(0, -15), c + Vector2(13, -9), c + Vector2(10, 7), c + Vector2(0, 15), c + Vector2(-10, 7), c + Vector2(-13, -9)])
				draw_colored_polygon(spts, soft)
				draw_polyline(spts, _col, 2.0, true)
				draw_line(c + Vector2(-5, 0), c + Vector2(5, 0), hi, 2.2)
				draw_line(c + Vector2(0, -5), c + Vector2(0, 5), hi, 2.2)
			"boxing_fist":
				draw_rect(Rect2(c + Vector2(-10, -8), Vector2(20, 14)), _col)
				draw_rect(Rect2(c + Vector2(-10, -8), Vector2(20, 14)), hi, false, 1.6)
				draw_rect(Rect2(c + Vector2(-6, 6), Vector2(12, 7)), Color(_col.r * 0.7, _col.g * 0.7, _col.b * 0.7))
				draw_line(c + Vector2(-5, -8), c + Vector2(-5, -2), hi, 1.5)
				draw_line(c + Vector2(0, -8), c + Vector2(0, -2), hi, 1.5)
				draw_line(c + Vector2(5, -8), c + Vector2(5, -2), hi, 1.5)
			"titan_fist":
				draw_circle(c + Vector2(3, 0), 10.0, _col)
				draw_circle(c + Vector2(3, 0), 10.0, hi, 1.8)
				draw_line(c + Vector2(-15, -6), c + Vector2(-7, -6), gold, 2.2)
				draw_line(c + Vector2(-17, 0), c + Vector2(-9, 0), gold, 2.6)
				draw_line(c + Vector2(-15, 6), c + Vector2(-7, 6), gold, 2.2)
			"crit_star":
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -15), c + Vector2(4, -4), c + Vector2(15, 0), c + Vector2(4, 4), c + Vector2(0, 15), c + Vector2(-4, 4), c + Vector2(-15, 0), c + Vector2(-4, -4)]), gold)
				draw_circle(c, 3.6, hi)
			"wall_splat":
				draw_rect(Rect2(c + Vector2(7, -14), Vector2(6, 28)), hi)
				draw_line(c + Vector2(-15, 0), c + Vector2(5, 0), _col, 3.0)
				draw_line(c + Vector2(6, 0), c + Vector2(-3, -10), gold, 2.0)
				draw_line(c + Vector2(6, 0), c + Vector2(-3, 10), gold, 2.0)
			"speed_clock":
				draw_arc(c, 13.0, 0.0, TAU, 18, _col, 2.2)
				draw_line(c, c + Vector2(0, -9), hi, 2.2)
				draw_line(c, c + Vector2(7, 4), gold, 2.2)
				draw_circle(c, 2.4, hi)
			"combo_fists":
				for off: Vector2 in [Vector2(-7, -5), Vector2(6, 5)]:
					draw_rect(Rect2(c + off + Vector2(-6, -5), Vector2(12, 10)), _col)
					draw_rect(Rect2(c + off + Vector2(-6, -5), Vector2(12, 10)), hi, false, 1.4)
				draw_line(c + Vector2(-12, 6), c + Vector2(11, -9), gold, 2.0)
			"jump_spring":
				draw_polyline(PackedVector2Array([c + Vector2(-8, 12), c + Vector2(8, 7), c + Vector2(-8, 2), c + Vector2(8, -3), c + Vector2(0, -9)]), _col, 2.2)
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -16), c + Vector2(-6, -8), c + Vector2(6, -8)]), hi)
			"wing_jump":
				draw_line(c + Vector2(0, 12), c + Vector2(0, -12), gold, 2.4)
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -15), c + Vector2(-6, -7), c + Vector2(6, -7)]), hi)
				draw_polyline(PackedVector2Array([c + Vector2(-15, -2), c + Vector2(-7, 4), c + Vector2(0, 0), c + Vector2(7, 4), c + Vector2(15, -2)]), _col, 2.2)
			"dash_trail":
				for xi: int in range(3):
					var px: float = -8.0 + float(xi) * 8.0
					var col_d: Color = hi if xi == 2 else Color(_col.r, _col.g, _col.b, 0.35 + float(xi) * 0.3)
					draw_line(c + Vector2(px - 4, -8), c + Vector2(px + 4, 0), col_d, 2.4)
					draw_line(c + Vector2(px - 4, 8), c + Vector2(px + 4, 0), col_d, 2.4)
			"multishot":
				draw_circle(c + Vector2(-11, 0), 3.2, hi)
				for ang: float in [-0.42, 0.0, 0.42]:
					var dir := Vector2.from_angle(ang)
					draw_line(c + Vector2(-9, 0), c + Vector2(-9, 0) + dir * 22.0, _col, 2.4)
					draw_circle(c + Vector2(-9, 0) + dir * 22.0, 2.2, gold)
			"pierce_arrow":
				draw_rect(Rect2(c + Vector2(-1, -13), Vector2(3, 26)), Color("64748b"))
				draw_line(c + Vector2(-15, 0), c + Vector2(13, 0), _col, 3.0)
				draw_colored_polygon(PackedVector2Array([c + Vector2(16, 0), c + Vector2(8, -5), c + Vector2(8, 5)]), hi)
			"gun_upgrade", "heavy_cannon":
				var thick: float = 7.0 if k == "heavy_cannon" else 5.0
				draw_rect(Rect2(c + Vector2(-13, -5), Vector2(22, thick)), _col)
				draw_rect(Rect2(c + Vector2(-11, 0), Vector2(7, 11)), Color("64748b"))
				draw_line(c + Vector2(9, -3), c + Vector2(15, -3), gold, 3.0)
				draw_line(c + Vector2(-5, -13), c + Vector2(1, -13), hi, 2.0)
				draw_line(c + Vector2(-2, -16), c + Vector2(-2, -10), hi, 2.0)
			"ricochet":
				draw_line(c + Vector2(-14, 10), c + Vector2(8, -12), _col, 2.4)
				draw_line(c + Vector2(8, -12), c + Vector2(12, 10), gold, 2.4)
				draw_line(c + Vector2(-15, -13), c + Vector2(15, -13), hi, 2.0)
			"rapid_pierce":
				for yi: float in [-7.0, 0.0, 7.0]:
					draw_line(c + Vector2(-13, yi), c + Vector2(10, yi), _col, 2.2)
					draw_circle(c + Vector2(12, yi), 2.0, hi)
			"void_bomb":
				draw_circle(c + Vector2(0, 2), 11.0, _col)
				draw_circle(c + Vector2(0, 2), 11.0, Color("050507"), 1.5)
				draw_line(c + Vector2(3, -9), c + Vector2(8, -14), hi, 2.0)
				draw_circle(c + Vector2(9, -15), 3.0, gold)
			"orbit_blades":
				draw_arc(c, 12.0, 0.0, TAU, 16, soft, 1.8)
				draw_circle(c, 3.2, hi)
				for bi: int in range(3):
					var bp: Vector2 = c + Vector2.from_angle(TAU * float(bi) / 3.0 - 0.5) * 12.0
					draw_circle(bp, 4.0, _col)
					draw_circle(bp, 1.8, gold)
			"wall_zap":
				draw_rect(Rect2(c + Vector2(-14, -14), Vector2(5, 28)), Color("475569"))
				draw_polyline(PackedVector2Array([c + Vector2(-7, -10), c + Vector2(7, -2), c + Vector2(-1, 2), c + Vector2(13, 12)]), _col, 2.6)
				draw_polyline(PackedVector2Array([c + Vector2(-7, -10), c + Vector2(7, -2), c + Vector2(-1, 2), c + Vector2(13, 12)]), hi, 1.1)
			"flame_trail":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-11, 10), c + Vector2(-4, -12), c + Vector2(2, 2), c + Vector2(8, -8), c + Vector2(13, 10)]), _col)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-6, 10), c + Vector2(0, -4), c + Vector2(6, 10)]), gold)
			"shock_aura":
				draw_arc(c, 14.0, 0.0, TAU, 18, _col, 2.0)
				draw_arc(c, 8.5, 0.0, TAU, 14, hi, 1.6)
				draw_circle(c, 3.2, gold)
			"orb_bag":
				draw_rect(Rect2(c + Vector2(-11, -5), Vector2(22, 18)), _col)
				draw_rect(Rect2(c + Vector2(-11, -5), Vector2(22, 18)), hi, false, 1.5)
				draw_line(c + Vector2(-6, -9), c + Vector2(6, -9), gold, 2.6)
				draw_line(c + Vector2(-4, 4), c + Vector2(4, 4), Color("050507"), 2.2)
				draw_line(c + Vector2(0, 0), c + Vector2(0, 8), Color("050507"), 2.2)
			"magnet_u":
				draw_arc(c + Vector2(0, 2), 10.0, 0.0, PI, 14, _col, 4.2)
				draw_line(c + Vector2(-10, -10), c + Vector2(-10, 2), hi, 4.2)
				draw_line(c + Vector2(10, -10), c + Vector2(10, 2), hi, 4.2)
				draw_circle(c + Vector2(0, -12), 3.0, gold)
			"bank_vault":
				draw_rect(Rect2(c + Vector2(-12, -11), Vector2(24, 22)), soft)
				draw_rect(Rect2(c + Vector2(-12, -11), Vector2(24, 22)), _col, false, 2.0)
				draw_arc(c, 6.0, 0.0, TAU, 12, hi, 1.8)
				draw_line(c + Vector2(-4, 0), c + Vector2(4, 0), gold, 1.8)
				draw_line(c + Vector2(0, -4), c + Vector2(0, 4), gold, 1.8)
			"tower_hammer":
				var tp := PackedVector2Array([c + Vector2(3, -15), c + Vector2(11, -3), c + Vector2(9, 14), c + Vector2(-3, 14), c + Vector2(-5, -3)])
				draw_colored_polygon(tp, soft)
				draw_polyline(tp, _col, 1.8, true)
				draw_line(c + Vector2(-14, -8), c + Vector2(-3, 3), gold, 3.0)
				draw_rect(Rect2(c + Vector2(-15, -13), Vector2(9, 6)), hi)
			"spawn_jammer":
				var ob := PackedVector2Array([c + Vector2(0, -15), c + Vector2(9, -3), c + Vector2(7, 14), c + Vector2(-7, 14), c + Vector2(-9, -3)])
				draw_colored_polygon(ob, soft)
				draw_polyline(ob, _col, 1.8, true)
				draw_line(c + Vector2(-12, -12), c + Vector2(12, 12), Color("ff2e63"), 2.4)
			"crystal_gems", "crystal_island":
				var gm := PackedVector2Array([c + Vector2(0, -15), c + Vector2(12, -2), c + Vector2(7, 14), c + Vector2(-7, 14), c + Vector2(-12, -2)])
				draw_colored_polygon(gm, _col)
				draw_polyline(gm, hi, 1.8, true)
				if k == "crystal_island":
					draw_rect(Rect2(c + Vector2(-15, 11), Vector2(30, 5)), hi)
				else:
					draw_circle(c, 3.2, gold)
			"low_grav":
				draw_circle(c, 9.0, _col)
				draw_arc(c, 14.0, -0.4, PI + 0.4, 14, hi, 1.8)
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -16), c + Vector2(-4, -10), c + Vector2(4, -10)]), gold)
			"kb_wind":
				for yi: float in [-7.0, 0.0, 7.0]:
					draw_line(c + Vector2(-14, yi), c + Vector2(9, yi), _col, 2.2)
				draw_colored_polygon(PackedVector2Array([c + Vector2(15, 0), c + Vector2(7, -6), c + Vector2(7, 6)]), hi)
			"egp_coins", "streak_mult":
				draw_circle(c + Vector2(0, 5), 10.0, _col)
				draw_circle(c + Vector2(0, -3), 10.0, Color("fef08a"))
				draw_arc(c + Vector2(0, -3), 10.0, 0.0, TAU, 16, Color("050507"), 1.6)
				if k == "streak_mult":
					draw_line(c + Vector2(-4, -6), c + Vector2(4, 0), Color("050507"), 2.0)
					draw_line(c + Vector2(4, -6), c + Vector2(-4, 0), Color("050507"), 2.0)
				else:
					draw_line(c + Vector2(-4, -3), c + Vector2(4, -3), Color("050507"), 2.0)
			"gold_orb":
				var orb := PackedVector2Array([c + Vector2(0, -14), c + Vector2(12, 0), c + Vector2(0, 14), c + Vector2(-12, 0)])
				draw_colored_polygon(orb, gold)
				draw_polyline(orb, hi, 1.8, true)
				draw_circle(c, 3.5, hi)
			"fused_blast", "fused_vamp":
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -15), c + Vector2(6, -6), c + Vector2(15, 0), c + Vector2(6, 6), c + Vector2(0, 15), c + Vector2(-6, 6), c + Vector2(-15, 0), c + Vector2(-6, -6)]), _col)
				draw_circle(c, 4.5, gold if k == "fused_blast" else hi)
			_:
				_draw_category_fallback(c, hi, gold, soft)

	func _draw_category_fallback(c: Vector2, hi: Color, gold: Color, soft: Color) -> void:
		match _cat:
			"PLAYER_STATS":
				var bolt := PackedVector2Array([c + Vector2(3, -14), c + Vector2(-8, 1), c + Vector2(-1, 1), c + Vector2(-4, 14), c + Vector2(9, -2), c + Vector2(1, -2)])
				draw_colored_polygon(bolt, _col)
				draw_polyline(bolt, hi, 1.4, true)
			"ARSENAL":
				draw_circle(c, 12.0, soft)
				draw_arc(c, 12.0, 0.0, TAU, 16, _col, 2.0)
				draw_circle(c, 3.5, gold)
			"STAGING":
				var dm := PackedVector2Array([c + Vector2(0, -14), c + Vector2(11, 0), c + Vector2(0, 14), c + Vector2(-11, 0)])
				draw_colored_polygon(dm, _col)
				draw_polyline(dm, hi, 1.8, true)
			"TOWER_MOD":
				var ob := PackedVector2Array([c + Vector2(0, -15), c + Vector2(9, -3), c + Vector2(7, 14), c + Vector2(-7, 14), c + Vector2(-9, -3)])
				draw_colored_polygon(ob, soft)
				draw_polyline(ob, _col, 2.0, true)
			"ENV_MUTATOR":
				draw_arc(c, 13.0, 0.0, TAU, 18, _col, 1.8)
				draw_arc(c, 6.0, 0.0, TAU, 14, hi, 1.8)
			"CURRENCY":
				draw_circle(c + Vector2(0, 4), 10.0, _col)
				draw_circle(c + Vector2(0, -3), 10.0, Color("fef08a"))
			_:
				draw_circle(c, 10.0, hi)
