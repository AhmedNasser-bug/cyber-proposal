class_name ArcadePlayer
extends CharacterBody2D
## Nimble Super Meat Boy platforming + Brawlhalla 3-hit combos / spikes / uppercuts / dash blows
## + Auto-Aimed evolving Gun Tiers 1..5 + Dead Cells limited orb carrying slots.

signal melee_struck(center: Vector2, radius: float, dir: Vector2, damage: float, knockback: float, move_kind: String)
signal fired_shot(origin: Vector2, aim_dir: Vector2, damage: float, pierce: int, ricochet: int, gun_tier: int, hyper_splash: bool)
signal threw_bomb(origin: Vector2, throw_vel: Vector2, damage: float, radius: float, fuse: float)
signal passive_pulse(kind: String, origin: Vector2, radius: float, damage: float)
signal orb_slots_changed(staged_count: int, max_slots: int, staged_egp: int)
signal hp_changed(hp: float, max_hp: float, shield: float, max_shield: float)
signal player_wiped(lost_staged_egp: int)
signal weapon_changed(kind: String, timer: float, ammo: int, max_ammo: int)

const BASE_SPEED: float = 245.0
const GROUND_ACCEL: float = 2900.0
const AIR_ACCEL: float = 2250.0
const JUMP_IMPULSE: float = -405.0
const GRAVITY: float = 920.0
const FALL_GRAVITY_MULT: float = 1.28
const WALL_SLIDE_MAX: float = 68.0
const COYOTE_MAX: float = 0.16
const JUMP_BUFFER_MAX: float = 0.16
const STEP_FPS: float = 10.0
const MAX_AIR_JUMPS: int = 1

var hp: float = 100.0
var max_hp: float = 100.0
var shield: float = 40.0
var max_shield: float = 40.0
var facing: float = 1.0
var invuln_timer: float = 0.0
var dash_timer: float = 0.0
var dash_cooldown: float = 0.0
var melee_cooldown: float = 0.0
var fire_cooldown: float = 0.0
var throw_cooldown: float = 0.0
var _shield_regen_delay: float = 0.0
var _hp_bar_timer: float = 0.0

var auto_aim_enabled: bool = true
var auto_aim_target: Vector2 = Vector2.ZERO
var has_auto_aim_target: bool = false
var adjacent_tower_ahead: bool = false

var staged_orbs: Array[int] = []
var max_orb_slots: int = 6
var equipped_weapon: String = ""
var weapon_timer: float = 0.0
var weapon_max_timer: float = 10.0
var weapon_ammo: int = 0
var weapon_max_ammo: int = 12
var _pad_launch_active: bool = false
var air_jumps_left: int = MAX_AIR_JUMPS
var combo_step: int = 0
var build_stats: Dictionary = {}

var _coyote_timer: float = 0.0
var _wall_coyote: float = 0.0
var _wall_normal: float = 0.0
var _wall_jump_lock: float = 0.0
var _jump_buffer: float = 0.0
var _melee_buffer: float = 0.0
var _dash_buffer: float = 0.0
var _melee_flash_timer: float = 0.0
var _melee_dir: Vector2 = Vector2.RIGHT
var _melee_move_kind: String = "jab"
var _combo_reset_timer: float = 0.0
var _step_accum: float = 0.0
var _stepped_frame: int = 0
var _afterimages: Array[Dictionary] = []
var _burn_drop_timer: float = 0.0
var _aura_timer: float = 0.0
var _blade_tick_timer: float = 0.0
var _warn_hum_timer: float = 0.0
var _aim_world_pos: Vector2 = Vector2.ZERO
var _has_mouse_aim: bool = false
var fever_active: bool = false
var _orb_chime_combo: int = 0
var _orb_chime_timer: float = 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var col := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(12.0, 18.0)
	col.shape = box
	add_child(col)


func _play_sfx(cue: String, pitch: float = 1.0, db: float = -8.0) -> void:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var sfx: Node = (ml as SceneTree).root.get_node_or_null("SfxSynth")
		if sfx != null:
			sfx.play(cue, pitch, db)


func apply_build(new_build: Dictionary, heal_override: float = 0.0, wave_num: int = 1) -> void:
	var prev_max: float = max_hp
	var prev_shd_max: float = max_shield
	build_stats = new_build.duplicate(true)
	var wave_hp_bonus: float = 0.0
	var wave_shd_bonus: float = 0.0
	max_hp = maxf(60.0, float(build_stats.get("max_hp", 100.0)) + wave_hp_bonus)
	max_shield = maxf(20.0, float(build_stats.get("max_shield", 40.0)) + wave_shd_bonus)
	if max_hp > prev_max:
		hp = minf(max_hp, hp + (max_hp - prev_max))
	if max_shield > prev_shd_max:
		shield = minf(max_shield, shield + (max_shield - prev_shd_max))
	if heal_override > 0.0:
		hp = minf(max_hp, hp + heal_override)
	max_orb_slots = maxi(3, int(build_stats.get("orb_slots", 6)))
	hp_changed.emit(hp, max_hp, shield, max_shield)
	orb_slots_changed.emit(staged_orbs.size(), max_orb_slots, get_staged_egp_total())


func apply_siphon_on_kill(count: int = 1, is_tower: bool = false) -> void:
	var sip: float = float(build_stats.get("siphon_bonus", 0.0))
	if is_tower:
		hp = minf(max_hp, hp + 6.0 + sip)
		shield = minf(max_shield, shield + 8.0)
	else:
		hp = minf(max_hp, hp + (0.7 + sip * 0.45) * float(count))
		shield = minf(max_shield, shield + 1.2 * float(count))
	hp_changed.emit(hp, max_hp, shield, max_shield)


func set_aim_world_pos(world_pos: Vector2, active: bool = true) -> void:
	_aim_world_pos = world_pos
	_has_mouse_aim = active


func set_auto_aim_target(world_pos: Vector2, valid: bool, tower_ahead: bool = false) -> void:
	auto_aim_target = world_pos
	has_auto_aim_target = valid
	adjacent_tower_ahead = tower_ahead


func get_staged_egp_total() -> int:
	var sum: int = 0
	for v: int in staged_orbs:
		sum += v
	return sum


func can_accept_orb() -> bool:
	return staged_orbs.size() < max_orb_slots


func collect_staged_orb(egp_val: int) -> bool:
	if staged_orbs.size() >= max_orb_slots:
		return false
	staged_orbs.append(maxi(1, egp_val))
	_orb_chime_combo = mini(14, _orb_chime_combo + 1)
	_orb_chime_timer = 1.15
	_play_sfx("orb_pickup", 0.88 + float(_orb_chime_combo) * 0.055, -8.0)
	if staged_orbs.size() >= max_orb_slots:
		_play_sfx("slot_warn", 1.15, -6.0)
	orb_slots_changed.emit(staged_orbs.size(), max_orb_slots, get_staged_egp_total())
	return true


func drain_staged_orbs() -> int:
	var total: int = get_staged_egp_total()
	staged_orbs.clear()
	orb_slots_changed.emit(0, max_orb_slots, 0)
	return total


func take_hit(damage_val: float = 14.0, knock_dir: Vector2 = Vector2.ZERO) -> bool:
	if invuln_timer > 0.0 or dash_timer > 0.0:
		return false
	var dr: float = float(build_stats.get("damage_reduction", 0.0))
	var eff_dmg: float = maxf(1.0, damage_val * (1.0 - dr))
	var absorbed: float = minf(shield, eff_dmg)
	shield -= absorbed
	var spill: float = eff_dmg - absorbed
	hp = maxf(0.0, hp - spill)
	_shield_regen_delay = float(build_stats.get("shield_regen_delay", 3.2))
	_hp_bar_timer = 2.6
	invuln_timer = 0.72
	velocity = Vector2(knock_dir.x * 165.0, minf(velocity.y, -150.0))
	_play_sfx("hit", 0.85, -5.0)
	hp_changed.emit(hp, max_hp, shield, max_shield)
	if hp <= 0.0:
		var lost: int = drain_staged_orbs()
		player_wiped.emit(lost)
	return true


func force_void_fall_penalty(safe_respawn_pos: Vector2) -> void:
	var lost: int = drain_staged_orbs()
	var dmg: float = 18.0
	var absorbed: float = minf(shield, dmg)
	shield -= absorbed
	hp = maxf(0.0, hp - (dmg - absorbed))
	_shield_regen_delay = float(build_stats.get("shield_regen_delay", 3.2))
	_hp_bar_timer = 2.6
	_play_sfx("slot_warn", 0.72, -5.0)
	hp_changed.emit(hp, max_hp, shield, max_shield)
	if hp <= 0.0:
		player_wiped.emit(lost)
		return
	global_position = safe_respawn_pos
	velocity = Vector2(0.0, -90.0)
	invuln_timer = 1.0


func get_max_air_jumps() -> int:
	return MAX_AIR_JUMPS + int(build_stats.get("extra_air_jumps", 0))


func wrap_to_top_of_screen(top_y: float) -> void:
	global_position.y = top_y
	velocity.y = clampf(velocity.y * 0.35, 35.0, 125.0)
	air_jumps_left = get_max_air_jumps()
	_coyote_timer = 0.0
	_jump_buffer = 0.0
	invuln_timer = maxf(invuln_timer, 0.85)
	_play_sfx("jump", 0.92, -10.0)


## Called even during hitstop so single-frame jump/dash/melee taps are never dropped.
func equip_temp_weapon(kind: String, duration: float = 10.0, ammo: int = 12) -> void:
	equipped_weapon = kind
	weapon_max_timer = maxf(2.0, duration)
	weapon_timer = weapon_max_timer
	weapon_max_ammo = maxi(1, ammo)
	weapon_ammo = weapon_max_ammo
	_play_sfx("weapon_pickup", 1.08, -6.0)
	weapon_changed.emit(equipped_weapon, weapon_timer, weapon_ammo, weapon_max_ammo)


func clear_temp_weapon() -> void:
	if not equipped_weapon.is_empty():
		equipped_weapon = ""
		weapon_timer = 0.0
		weapon_ammo = 0
		weapon_changed.emit("", 0.0, 0, 0)


func sample_action_buffers(delta: float) -> void:
	_jump_buffer = maxf(0.0, _jump_buffer - delta)
	_melee_buffer = maxf(0.0, _melee_buffer - delta)
	_dash_buffer = maxf(0.0, _dash_buffer - delta)
	if Input.is_action_just_pressed("melee"):
		_melee_buffer = 0.14
	if Input.is_action_just_pressed("dash"):
		_dash_buffer = 0.14
	var up_just: bool = Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("ui_up")
	if Input.is_action_just_pressed("jump") or (up_just and not Input.is_action_pressed("melee") and _melee_buffer <= 0.0):
		_jump_buffer = JUMP_BUFFER_MAX


func step_player(delta: float, arena: ArenaGenerator) -> void:
	sample_action_buffers(delta)
	invuln_timer = maxf(0.0, invuln_timer - delta)
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	melee_cooldown = maxf(0.0, melee_cooldown - delta)
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	throw_cooldown = maxf(0.0, throw_cooldown - delta)
	_wall_coyote = maxf(0.0, _wall_coyote - delta)
	_wall_jump_lock = maxf(0.0, _wall_jump_lock - delta)
	_melee_flash_timer = maxf(0.0, _melee_flash_timer - delta)
	_hp_bar_timer = maxf(0.0, _hp_bar_timer - delta)
	if _orb_chime_timer > 0.0:
		_orb_chime_timer = maxf(0.0, _orb_chime_timer - delta)
		if _orb_chime_timer <= 0.0:
			_orb_chime_combo = 0
	if _combo_reset_timer > 0.0:
		_combo_reset_timer = maxf(0.0, _combo_reset_timer - delta)
		if _combo_reset_timer <= 0.0:
			combo_step = 0

	if not equipped_weapon.is_empty():
		weapon_timer = maxf(0.0, weapon_timer - delta)
		if weapon_timer <= 0.0 or weapon_ammo <= 0:
			clear_temp_weapon()
		else:
			weapon_changed.emit(equipped_weapon, weapon_timer, weapon_ammo, weapon_max_ammo)

	if _shield_regen_delay > 0.0:
		_shield_regen_delay = maxf(0.0, _shield_regen_delay - delta)
	elif shield < max_shield:
		var prev_i: int = int(shield)
		shield = minf(max_shield, shield + 12.0 * delta)
		if int(shield) != prev_i or shield >= max_shield:
			hp_changed.emit(hp, max_hp, shield, max_shield)

	if staged_orbs.size() >= max_orb_slots:
		_warn_hum_timer -= delta
		if _warn_hum_timer <= 0.0:
			_warn_hum_timer = 1.4
			_play_sfx("slot_warn", 1.25, -13.0)

	# Drop cleanly through sky-teal one-way ledges when pressing or holding Down (S or Arrow Down)
	var down_held: bool = Input.is_action_just_pressed("move_down") or Input.is_action_pressed("move_down") or Input.is_action_pressed("ui_down")
	if is_on_floor() and down_held:
		var has_one_way: bool = false
		var has_solid: bool = false
		for ci: int in range(get_slide_collision_count()):
			var col_info: KinematicCollision2D = get_slide_collision(ci)
			var collider_shape: Object = col_info.get_collider_shape()
			if collider_shape is CollisionShape2D and (collider_shape as CollisionShape2D).one_way_collision:
				has_one_way = true
			else:
				has_solid = true
		if has_one_way and not has_solid:
			global_position.y += 9.5

	var move_x: float = Input.get_axis("move_left", "move_right")
	var arrow_x: float = Input.get_axis("ui_left", "ui_right")
	if absf(arrow_x) > absf(move_x):
		move_x = arrow_x
	if absf(move_x) > 0.1 and _wall_jump_lock <= 0.0:
		facing = signf(move_x)

	var fever_mult: float = 1.12 if fever_active else 1.0
	var spd_mult: float = float(build_stats.get("move_speed_mult", 1.0)) * fever_mult
	var jump_mult: float = float(build_stats.get("jump_mult", 1.0))
	var grav_mult: float = float(build_stats.get("gravity_mult", 1.0))
	var air_bonus: float = float(build_stats.get("air_control_bonus", 0.0))
	var target_speed: float = BASE_SPEED * spd_mult

	if is_on_floor():
		_coyote_timer = COYOTE_MAX
		air_jumps_left = get_max_air_jumps()
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	# Emerald jump pad boost
	if arena != null:
		var pad_vy: float = arena.check_jump_pad(global_position + Vector2(0.0, 9.0))
		if pad_vy < -1.0 and velocity.y > pad_vy * 0.4:
			velocity.y = pad_vy
			_pad_launch_active = true
			_coyote_timer = 0.0
			air_jumps_left = get_max_air_jumps()
			_play_sfx("jump", 1.35, -8.0)

	# Shift Dash (with crisp cancel trimming melee cooldown for dash-blow combos!)
	if _dash_buffer > 0.0 and dash_cooldown <= 0.0:
		_dash_buffer = 0.0
		var d_mult: float = float(build_stats.get("dash_cooldown_mult", 1.0))
		dash_timer = 0.15
		dash_cooldown = maxf(0.20, 0.50 * d_mult)
		melee_cooldown = minf(melee_cooldown, 0.04)
		invuln_timer = maxf(invuln_timer, 0.16)
		var dash_x: float = facing if absf(move_x) < 0.1 else signf(move_x)
		velocity = Vector2(dash_x * 410.0 * minf(1.4, spd_mult), 0.0)
		_play_sfx("dash", 1.1, -8.0)

	if dash_timer > 0.0:
		dash_timer -= delta
		_afterimages.append({"pos": global_position, "facing": facing, "life": 0.18})
		if int(build_stats.get("burn_trail_level", 0)) > 0:
			_burn_drop_timer -= delta
			if _burn_drop_timer <= 0.0:
				_burn_drop_timer = 0.05
				var b_rad: float = 26.0 * float(build_stats.get("burn_radius_mult", 1.0))
				passive_pulse.emit("burn", global_position, b_rad, 14.0 * float(build_stats.get("burn_trail_level", 1)))
	else:
		var accel: float = GROUND_ACCEL if is_on_floor() else AIR_ACCEL * (1.0 + air_bonus) * (0.20 if _wall_jump_lock > 0.0 else 1.0)
		velocity.x = move_toward(velocity.x, move_x * target_speed, accel * delta)

		var on_wall_left: bool = test_move(transform, Vector2(-2.0, 0.0)) and not is_on_floor()
		var on_wall_right: bool = test_move(transform, Vector2(2.0, 0.0)) and not is_on_floor()
		if on_wall_left:
			_wall_coyote = 0.12
			_wall_normal = 1.0
		elif on_wall_right:
			_wall_coyote = 0.12
			_wall_normal = -1.0
		var pressing_wall_left: bool = on_wall_left and move_x < -0.1
		var pressing_wall_right: bool = on_wall_right and move_x > 0.1
		var on_wall: bool = (pressing_wall_left or pressing_wall_right) and velocity.y > 0.0

		var g_scale: float = FALL_GRAVITY_MULT if velocity.y > 0.0 else 1.0
		velocity.y += GRAVITY * grav_mult * g_scale * delta
		if on_wall:
			velocity.y = minf(velocity.y, WALL_SLIDE_MAX)

		if velocity.y >= 0.0 or is_on_floor():
			_pad_launch_active = false
		if not _pad_launch_active and (Input.is_action_just_released("jump") or (Input.is_action_just_released("move_up") and not Input.is_action_pressed("jump"))) and velocity.y < -110.0:
			velocity.y *= 0.56

		if _jump_buffer > 0.0:
			if _coyote_timer > 0.0:
				velocity.y = JUMP_IMPULSE * jump_mult
				_coyote_timer = 0.0
				_jump_buffer = 0.0
				_play_sfx("jump", 1.05, -9.0)
			elif _wall_coyote > 0.0:
				var wn: float = _wall_normal
				velocity = Vector2(wn * maxf(255.0, target_speed * 1.08), JUMP_IMPULSE * jump_mult * 0.96)
				facing = wn
				_wall_coyote = 0.0
				_wall_jump_lock = 0.14
				air_jumps_left = get_max_air_jumps()
				_jump_buffer = 0.0
				_play_sfx("wall_jump", 1.08, -8.0)
				var wl_lvl: int = int(build_stats.get("wall_lightning_level", 0))
				if wl_lvl > 0:
					passive_pulse.emit("chain_lightning", global_position, 108.0, 20.0 * float(wl_lvl))
			elif air_jumps_left > 0:
				air_jumps_left -= 1
				velocity.y = JUMP_IMPULSE * jump_mult * 0.94
				_jump_buffer = 0.0
				_play_sfx("jump", 1.24, -9.0)

	move_and_slide()

	if (_melee_buffer > 0.0 or Input.is_action_pressed("melee")) and melee_cooldown <= 0.0:
		_melee_buffer = 0.0
		_perform_melee()
	if Input.is_action_pressed("shoot") and fire_cooldown <= 0.0:
		if not equipped_weapon.is_empty() and weapon_ammo > 0:
			_perform_shoot()
		else:
			_perform_heavy_sig()
	if Input.is_action_just_pressed("throwable") and throw_cooldown <= 0.0:
		if not equipped_weapon.is_empty():
			var w_dir := Vector2(facing, -0.15).normalized()
			fired_shot.emit(global_position + w_dir * 10.0, w_dir, 46.0 * float(build_stats.get("melee_damage_mult", 1.0)), 3, 1, 4, true)
			_play_sfx("melee_swing", 0.78, -10.5)
			throw_cooldown = 0.65
			clear_temp_weapon()
		else:
			_perform_throw()

	var aura_lvl: int = int(build_stats.get("aura_pulse_level", 0))
	if aura_lvl > 0:
		_aura_timer -= delta
		if _aura_timer <= 0.0:
			_aura_timer = 1.35 * float(build_stats.get("aura_cd_mult", 1.0))
			passive_pulse.emit("aura", global_position, 74.0, 16.0 * float(aura_lvl))

	var orbit_count: int = int(build_stats.get("orbit_blades", 0))
	if orbit_count > 0:
		_blade_tick_timer -= delta
		if _blade_tick_timer <= 0.0:
			_blade_tick_timer = 0.22
			var blade_dmg: float = float(build_stats.get("orbit_blade_damage", 14.0))
			for b_idx: int in range(orbit_count):
				var ang: float = _stepped_frame * 0.65 + TAU * float(b_idx) / float(orbit_count)
				var b_pos: Vector2 = global_position + Vector2.from_angle(ang) * 28.0
				passive_pulse.emit("blade_tick", b_pos, 16.0, blade_dmg)

	var next_imgs: Array[Dictionary] = []
	for a: Dictionary in _afterimages:
		a["life"] = float(a["life"]) - delta
		if float(a["life"]) > 0.0:
			next_imgs.append(a)
	_afterimages = next_imgs

	_step_accum += delta
	if _step_accum >= (1.0 / STEP_FPS):
		_step_accum = fmod(_step_accum, 1.0 / STEP_FPS)
		_stepped_frame += 1
	queue_redraw()


func _vitality_power_mult() -> float:
	if shield > 0.0:
		return 1.0 + float(build_stats.get("vitality_power_bonus", 0.0))
	return 1.0


func _perform_melee() -> void:
	var atk_spd: float = float(build_stats.get("attack_speed_mult", 1.0)) * (1.12 if fever_active else 1.0)
	var reach_mult: float = float(build_stats.get("melee_reach_mult", 1.0))
	melee_cooldown = maxf(0.14, 0.25 / maxf(0.5, atk_spd))
	var aim := Vector2(facing, 0.0)
	var move_kind: String = "jab"
	var dmg_mult: float = 1.0
	var kb_mult: float = 1.0
	var radius: float = 30.0 * reach_mult

	if not is_on_floor() and Input.is_action_pressed("move_down"):
		move_kind = "spike"
		aim = Vector2(facing * 0.28, 1.0).normalized()
		dmg_mult = 1.40
		kb_mult = 1.85
		radius *= 1.15
	elif dash_timer > 0.0:
		move_kind = "dash_blow"
		dmg_mult = 1.28
		kb_mult = 1.45
		radius *= 1.10
		_combo_reset_timer = 0.70
	elif Input.is_action_pressed("move_up"):
		move_kind = "uppercut"
		aim = Vector2(facing * 0.32, -1.0).normalized()
		dmg_mult = 1.30
		kb_mult = 1.55
		if not is_on_floor():
			velocity.y = minf(velocity.y, -110.0)
		_combo_reset_timer = 0.70
	else:
		match combo_step:
			0:
				move_kind = "jab"
				dmg_mult = 0.96
				kb_mult = 0.85
			1:
				move_kind = "hook"
				dmg_mult = 1.18
				kb_mult = 1.12
			_:
				move_kind = "haymaker"
				dmg_mult = 1.72
				kb_mult = 1.98
				radius *= 1.24
		combo_step = (combo_step + 1) % 3
		_combo_reset_timer = 0.72

	if move_kind != "spike" and move_kind != "uppercut" and not adjacent_tower_ahead and auto_aim_enabled and has_auto_aim_target and global_position.distance_to(auto_aim_target) <= 88.0:
		var snap_d: Vector2 = auto_aim_target - global_position
		if snap_d.length_squared() > 4.0:
			aim = snap_d.normalized()
			if absf(aim.x) > 0.15:
				facing = signf(aim.x)

	_melee_dir = aim
	_melee_move_kind = move_kind
	_melee_flash_timer = 0.17 if move_kind == "haymaker" or move_kind == "spike" else 0.13
	if is_on_floor() and move_kind in ["jab", "hook", "haymaker"]:
		velocity.x = facing * (135.0 if move_kind == "haymaker" else 92.0)
	var dmg: float = 32.0 * float(build_stats.get("melee_damage_mult", 1.0)) * _vitality_power_mult() * dmg_mult
	var kb: float = 225.0 * float(build_stats.get("knockback_mult", 1.0)) * kb_mult
	var pitch: float = 1.15 if move_kind == "jab" else (1.0 if move_kind == "hook" else 0.84)
	_play_sfx("melee_swing", pitch, -12.0)
	melee_struck.emit(global_position + aim * (22.0 * reach_mult), radius, aim, dmg, kb, move_kind)


func _perform_heavy_sig() -> void:
	fire_cooldown = 0.72 / maxf(0.6, float(build_stats.get("attack_speed_mult", 1.0)))
	var reach_mult: float = float(build_stats.get("melee_reach_mult", 1.0))
	var aim := Vector2(facing, 0.0)
	_melee_dir = aim
	_melee_move_kind = "haymaker"
	_melee_flash_timer = 0.20
	if is_on_floor():
		velocity.x = facing * 175.0
	var dmg: float = 48.0 * float(build_stats.get("melee_damage_mult", 1.0)) * _vitality_power_mult()
	var kb: float = 340.0 * float(build_stats.get("knockback_mult", 1.0))
	_play_sfx("melee_swing", 0.76, -10.0)
	melee_struck.emit(global_position + aim * (28.0 * reach_mult), 42.0 * reach_mult, aim, dmg, kb, "haymaker")


func _perform_shoot() -> void:
	fire_cooldown = float(build_stats.get("fire_cooldown", 0.28)) / (1.12 if fever_active else 1.0)
	var aim_dir: Vector2 = Vector2(facing, 0.0)

	if auto_aim_enabled and has_auto_aim_target:
		var auto_diff: Vector2 = auto_aim_target - global_position
		if auto_diff.length_squared() > 9.0:
			aim_dir = auto_diff.normalized()
			if absf(aim_dir.x) > 0.12:
				facing = signf(aim_dir.x)
	elif _has_mouse_aim:
		var diff: Vector2 = _aim_world_pos - global_position
		if diff.length_squared() > 9.0:
			aim_dir = diff.normalized()
			if absf(aim_dir.x) > 0.15:
				facing = signf(aim_dir.x)

	var dmg_base: float = 18.0 * float(build_stats.get("firearm_damage_mult", 1.0)) * _vitality_power_mult()
	var shot_count: int = 1
	var pierce: int = 1
	var rico: int = 0
	var tier_fx: int = 2
	var splash: bool = false
	match equipped_weapon:
		"sky_bow":
			shot_count = 3
			pierce = 2
			tier_fx = 3
			dmg_base *= 1.15
			_play_sfx("arrow_shot", 1.08, -7.0)
		"rocket_lance":
			shot_count = 1
			pierce = 4
			splash = true
			tier_fx = 5
			dmg_base *= 1.55
			velocity.x = facing * 195.0
			_play_sfx("explosion", 1.35, -10.0)
		_:
			shot_count = 2
			rico = 1
			tier_fx = 2
			_play_sfx("shoot", 1.04, -8.0)

	var spread: float = 0.09 if shot_count >= 3 else 0.05
	for i: int in range(shot_count):
		var offset_a: float = (float(i) - float(shot_count - 1) * 0.5) * spread
		fired_shot.emit(global_position + aim_dir * 9.0, aim_dir.rotated(offset_a), dmg_base, pierce, rico, tier_fx, splash)
	if not equipped_weapon.is_empty():
		weapon_ammo = maxi(0, weapon_ammo - 1)
		weapon_changed.emit(equipped_weapon, weapon_timer, weapon_ammo, weapon_max_ammo)
		if weapon_ammo <= 0:
			clear_temp_weapon()


func _perform_throw() -> void:
	throw_cooldown = 1.55
	var dmg: float = 58.0 * float(build_stats.get("throwable_damage_mult", 1.0)) * _vitality_power_mult()
	var rad: float = 48.0 * float(build_stats.get("throwable_radius_mult", 1.0))
	var vel := Vector2(facing * 200.0, -185.0)
	var fuse: float = 0.55
	var target_pt: Vector2 = Vector2.INF
	if auto_aim_enabled and has_auto_aim_target:
		target_pt = auto_aim_target
	elif _has_mouse_aim:
		target_pt = _aim_world_pos
	if target_pt != Vector2.INF:
		var delta_p: Vector2 = target_pt - global_position
		if absf(delta_p.x) > 8.0:
			facing = signf(delta_p.x)
		var flight_t: float = clampf(delta_p.length() / 240.0, 0.22, 0.72)
		fuse = flight_t
		vel = Vector2(
			clampf(delta_p.x / flight_t, -320.0, 320.0),
			clampf((delta_p.y / flight_t) - 0.5 * 520.0 * flight_t, -340.0, -60.0)
		)
	_play_sfx("throwable", 1.05, -8.0)
	threw_bomb.emit(global_position, vel, dmg, rad, fuse)


func _draw() -> void:
	for a: Dictionary in _afterimages:
		var rel: Vector2 = (a["pos"] as Vector2) - global_position
		var alpha: float = clampf(float(a["life"]) / 0.18, 0.0, 1.0)
		var ghost_col: Color = Color(0.99, 0.85, 0.28, alpha * 0.55) if fever_active else Color(0.15, 0.88, 1.0, alpha * 0.55)
		draw_rect(Rect2(rel.x - 5.0, rel.y - 8.0, 10.0, 16.0), ghost_col)

	var hide_body: bool = invuln_timer > 0.0 and int(floor(invuln_timer * 20.0)) % 2 == 1

	var punch_lv: int = int(build_stats.get("punch_lvl", 0))
	var agi_lv: int = int(build_stats.get("agility_lvl", 0))
	var vit_lv: int = int(build_stats.get("vitality_lvl", 0))
	if not hide_body:
		var cape_sway: float = sin(float(_stepped_frame) * 1.1) * 3.0
		var cape_reach: float = 12.0 + float(mini(agi_lv, 4)) * 1.8 + absf(cape_sway)
		var cape_pts := PackedVector2Array([
			Vector2(-facing * 2.0, -6.0),
			Vector2(-facing * cape_reach, 6.0 + cape_sway * 0.45),
			Vector2(-facing * 1.0, 8.0),
		])
		var cape_col: Color = Color("f59e0b") if fever_active else (Color("22d3ee") if agi_lv >= 2 else Color("06b6d4"))
		draw_colored_polygon(cape_pts, cape_col)
		if agi_lv >= 2:
			draw_polyline(PackedVector2Array([Vector2(-facing * 3.0, -3.0), Vector2(-facing * (cape_reach + 3.0), 3.0 - cape_sway * 0.5)]), Color("ffffff"), 1.2)

		draw_rect(Rect2(-5.0, -5.0, 10.0, 14.0), Color("0e7490"))
		draw_rect(Rect2(-5.0, -5.0, 10.0, 14.0), Color("fde047") if punch_lv >= 2 else Color("ffffff"), false, 1.5)
		if punch_lv >= 2:
			draw_circle(Vector2(facing * 5.2, 2.0), 2.8, Color("ff551a"))
		if vit_lv >= 2 and shield > 0.0:
			draw_arc(Vector2.ZERO, 13.5, 0.0, TAU, 6, Color(0.22, 0.74, 0.97, 0.55), 1.3)
		if bool(build_stats.get("has_corrupted", false)):
			var sp_ang: float = float(_stepped_frame) * 0.85
			draw_circle(Vector2.from_angle(sp_ang) * 14.0, 2.0, Color("f472b6"))
			draw_circle(Vector2.from_angle(sp_ang + PI) * 14.0, 2.0, Color("fde047"))
		draw_rect(Rect2(-4.5, -11.0, 9.0, 7.0), Color("22d3ee"))
		draw_line(Vector2(-3.5, -11.0), Vector2(-6.0, -16.0), Color("ffffff"), 2.0)
		draw_line(Vector2(3.5, -11.0), Vector2(6.0, -16.0), Color("ffffff"), 2.0)
		draw_rect(Rect2(0.5 if facing > 0.0 else -4.5, -9.0, 4.0, 2.5), Color("ffffff"))

	if not equipped_weapon.is_empty():
		var w_ratio: float = clampf(weapon_timer / maxf(0.1, weapon_max_timer), 0.0, 1.0)
		var w_col: Color = Color("fde047") if equipped_weapon == "rocket_lance" else (Color("34d399") if equipped_weapon == "sky_bow" else Color("38bdf8"))
		draw_arc(Vector2.ZERO, 23.0, -PI * 0.5, -PI * 0.5 + TAU * w_ratio, 18, w_col, 2.0)

	# Orbiting Golden Carried Orbs + Full-Capacity Ring (no floating text to avoid popup overlap)
	var ratio: float = float(staged_orbs.size()) / float(maxi(1, max_orb_slots))
	var full_warn: bool = staged_orbs.size() >= max_orb_slots
	if full_warn:
		var pulse_r: float = 20.0 + (2.0 if _stepped_frame % 2 == 0 else 0.0)
		draw_arc(Vector2.ZERO, pulse_r, 0.0, TAU, 18, Color("fde047") if _stepped_frame % 2 == 0 else Color("ffffff"), 1.6)
	for i: int in range(staged_orbs.size()):
		var ang: float = float(_stepped_frame) * 0.35 + TAU * float(i) / float(maxi(1, staged_orbs.size()))
		var p := Vector2.from_angle(ang) * (16.0 + (2.5 if full_warn and _stepped_frame % 2 == 0 else 0.0))
		var orb_col: Color = Color("ffffff") if full_warn and _stepped_frame % 2 == 0 else (Color("fde047") if ratio < 0.8 else Color("fb923c"))
		draw_circle(p, 2.6, orb_col)

	var orbit_count: int = int(build_stats.get("orbit_blades", 0))
	for b_idx: int in range(orbit_count):
		var bang: float = float(_stepped_frame) * 0.65 + TAU * float(b_idx) / float(orbit_count)
		var bp := Vector2.from_angle(bang) * 28.0
		draw_circle(bp, 4.0, Color("ffffff"))
		draw_circle(bp, 1.8, Color("22d3ee"))

	# Distinct separated Playfield Shield + Vitality bars (hidden cleanly when completely full!)
	if hp < max_hp or shield < max_shield:
		var hp_r: float = clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
		var shd_r: float = clampf(shield / maxf(1.0, max_shield), 0.0, 1.0)
		draw_rect(Rect2(-14.0, -28.0, 28.0, 5.5), Color("050507"))
		draw_rect(Rect2(-14.0, -28.0, 28.0, 5.5), Color("94a3b8"), false, 1.0)
		draw_rect(Rect2(-13.0, -27.0, 26.0 * shd_r, 3.5), Color("38bdf8"))
		draw_rect(Rect2(-14.0, -21.5, 28.0, 5.5), Color("050507"))
		draw_rect(Rect2(-14.0, -21.5, 28.0, 5.5), Color("ffffff") if (hp_r <= 0.35 and _stepped_frame % 2 == 0) else Color("94a3b8"), false, 1.0)
		draw_rect(Rect2(-13.0, -20.5, 26.0 * hp_r, 3.5), Color("34d399") if hp_r > 0.35 else Color("ff3b5c"))

	# Gun-Tier 1..5 evolved cannon visual (electric violet for T5!)
	var gt: int = clampi(int(build_stats.get("gun_tier", 1)), 1, CardSystem.MAX_GUN_TIER)
	var gcols: Array[Color] = [Color("38bdf8"), Color("34d399"), Color("fde047"), Color("fb923c"), Color("c084fc")]
	var b_len: float = 5.5 + float(gt) * 1.6
	draw_line(Vector2(facing * 3.0, -1.0), Vector2(facing * (3.0 + b_len), -1.0), gcols[gt - 1], 2.2 + float(gt - 1) * 0.35)
	if gt >= 2:
		draw_line(Vector2(facing * 3.0, -3.5), Vector2(facing * (3.0 + b_len * 0.7), -3.5), Color("ffffff"), 1.2)

	# Bright Brawlhalla melee punch-fist / haymaker / spike slash crescent
	if _melee_flash_timer > 0.0:
		var reach: float = float(build_stats.get("melee_reach_mult", 1.0))
		var arc_c: Vector2 = _melee_dir * (16.0 * reach)
		var base_a: float = _melee_dir.angle()
		var heavy: bool = (_melee_move_kind == "haymaker" or _melee_move_kind == "spike" or _melee_move_kind == "uppercut")
		var outer_col: Color = Color("fde047") if heavy else Color("ffffff")
		var inner_col: Color = Color("ff551a") if _melee_move_kind == "haymaker" else (Color("c084fc") if _melee_move_kind == "spike" else Color("22d3ee"))
		draw_arc(arc_c, (24.0 if heavy else 19.0) * reach, base_a - 1.25, base_a + 1.25, 12, outer_col, 4.2 if heavy else 3.2)
		draw_arc(arc_c, (17.0 if heavy else 14.0) * reach, base_a - 1.05, base_a + 1.05, 9, inner_col, 2.5)
		draw_circle(arc_c + _melee_dir * (8.0 * reach), 5.5 if heavy else 3.8, outer_col)
