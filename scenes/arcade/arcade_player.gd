class_name ArcadePlayer
extends CharacterBody2D
## Nimble Super Meat Boy platforming + Brawlhalla 4-directional melee + Auto-Aimed firearms & throwables
## + auto-proccing passives + Dead Cells limited orb carrying slots.
## Distinct electric-cyan & phosphor-white silhouette for maximum accessibility against crimson foes.

signal melee_struck(center: Vector2, radius: float, dir: Vector2, damage: float, knockback: float)
signal fired_shot(origin: Vector2, aim_dir: Vector2, damage: float, pierce: int)
signal threw_bomb(origin: Vector2, throw_vel: Vector2, damage: float, radius: float)
signal passive_pulse(kind: String, origin: Vector2, radius: float, damage: float)
signal orb_slots_changed(staged_count: int, max_slots: int, staged_egp: int)
signal hp_changed(hp: float, max_hp: float, shield: float, max_shield: float)
signal player_wiped(lost_staged_egp: int)

const BASE_SPEED: float = 235.0
const GROUND_ACCEL: float = 2650.0
const AIR_ACCEL: float = 1950.0
const JUMP_IMPULSE: float = -345.0
const GRAVITY: float = 960.0
const FALL_GRAVITY_MULT: float = 1.46
const WALL_SLIDE_MAX: float = 68.0
const COYOTE_MAX: float = 0.12
const JUMP_BUFFER_MAX: float = 0.13
const STEP_FPS: float = 9.0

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

var staged_orbs: Array[int] = []
var max_orb_slots: int = 6
var build_stats: Dictionary = {}

var _coyote_timer: float = 0.0
var _jump_buffer: float = 0.0
var _melee_flash_timer: float = 0.0
var _melee_dir: Vector2 = Vector2.RIGHT
var _step_accum: float = 0.0
var _stepped_frame: int = 0
var _afterimages: Array[Dictionary] = []
var _burn_drop_timer: float = 0.0
var _aura_timer: float = 0.0
var _warn_hum_timer: float = 0.0
var _aim_world_pos: Vector2 = Vector2.ZERO
var _has_mouse_aim: bool = false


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
	var wave_hp_bonus: float = float(maxi(0, wave_num - 1)) * 15.0
	var wave_shd_bonus: float = float(maxi(0, wave_num - 1)) * 5.0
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
		hp = minf(max_hp, hp + 14.0 + sip * 2.0)
		shield = minf(max_shield, shield + 18.0)
	else:
		hp = minf(max_hp, hp + (3.5 + sip) * float(count))
		shield = minf(max_shield, shield + 6.0 * float(count))
	hp_changed.emit(hp, max_hp, shield, max_shield)


func set_aim_world_pos(world_pos: Vector2, active: bool = true) -> void:
	_aim_world_pos = world_pos
	_has_mouse_aim = active


func set_auto_aim_target(world_pos: Vector2, valid: bool) -> void:
	auto_aim_target = world_pos
	has_auto_aim_target = valid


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
	_play_sfx("orb_pickup", 0.92 + float(staged_orbs.size()) * 0.04, -8.0)
	if staged_orbs.size() >= max_orb_slots:
		_play_sfx("slot_warn", 1.15, -6.0)
	orb_slots_changed.emit(staged_orbs.size(), max_orb_slots, get_staged_egp_total())
	return true


func drain_staged_orbs() -> int:
	var total: int = get_staged_egp_total()
	staged_orbs.clear()
	orb_slots_changed.emit(0, max_orb_slots, 0)
	return total


func take_hit(damage_val: float = 14.0, knock_dir: Vector2 = Vector2.ZERO) -> void:
	if invuln_timer > 0.0 or dash_timer > 0.0:
		return
	var absorbed: float = minf(shield, damage_val)
	shield -= absorbed
	var spill: float = damage_val - absorbed
	hp = maxf(0.0, hp - spill)
	_shield_regen_delay = 3.2
	_hp_bar_timer = 2.6
	invuln_timer = 0.72
	velocity = Vector2(knock_dir.x * 165.0, minf(velocity.y, -150.0))
	_play_sfx("hit", 0.85, -5.0)
	hp_changed.emit(hp, max_hp, shield, max_shield)
	if hp <= 0.0:
		var lost: int = drain_staged_orbs()
		player_wiped.emit(lost)


func force_void_fall_penalty(safe_respawn_pos: Vector2) -> void:
	var lost: int = drain_staged_orbs()
	var dmg: float = 18.0
	var absorbed: float = minf(shield, dmg)
	shield -= absorbed
	hp = maxf(0.0, hp - (dmg - absorbed))
	_shield_regen_delay = 3.2
	_hp_bar_timer = 2.6
	_play_sfx("slot_warn", 0.72, -5.0)
	hp_changed.emit(hp, max_hp, shield, max_shield)
	if hp <= 0.0:
		player_wiped.emit(lost)
		return
	global_position = safe_respawn_pos
	velocity = Vector2(0.0, -90.0)
	invuln_timer = 1.0


func step_player(delta: float, arena: ArenaGenerator) -> void:
	invuln_timer = maxf(0.0, invuln_timer - delta)
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	melee_cooldown = maxf(0.0, melee_cooldown - delta)
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	throw_cooldown = maxf(0.0, throw_cooldown - delta)
	_melee_flash_timer = maxf(0.0, _melee_flash_timer - delta)
	_hp_bar_timer = maxf(0.0, _hp_bar_timer - delta)
	if _shield_regen_delay > 0.0:
		_shield_regen_delay = maxf(0.0, _shield_regen_delay - delta)
	elif shield < max_shield:
		var prev_i: int = int(shield)
		shield = minf(max_shield, shield + 11.0 * delta)
		if int(shield) != prev_i or shield >= max_shield:
			hp_changed.emit(hp, max_hp, shield, max_shield)

	# Full-slot HCI warning hum
	if staged_orbs.size() >= max_orb_slots:
		_warn_hum_timer -= delta
		if _warn_hum_timer <= 0.0:
			_warn_hum_timer = 1.4
			_play_sfx("slot_warn", 1.25, -13.0)

	# Drop cleanly through sky-teal one-way ledges when pressing Down
	if is_on_floor() and Input.is_action_just_pressed("move_down"):
		var standing_on_one_way: bool = false
		for ci: int in range(get_slide_collision_count()):
			var col_info: KinematicCollision2D = get_slide_collision(ci)
			var collider_shape: Object = col_info.get_collider_shape()
			if collider_shape is CollisionShape2D and (collider_shape as CollisionShape2D).one_way_collision:
				standing_on_one_way = true
				break
		if standing_on_one_way:
			global_position.y += 9.5

	var move_x: float = Input.get_axis("move_left", "move_right")
	if absf(move_x) > 0.1:
		facing = signf(move_x)

	var spd_mult: float = float(build_stats.get("move_speed_mult", 1.0))
	var jump_mult: float = float(build_stats.get("jump_mult", 1.0))
	var grav_mult: float = float(build_stats.get("gravity_mult", 1.0))
	var air_bonus: float = float(build_stats.get("air_control_bonus", 0.0))
	var target_speed: float = BASE_SPEED * spd_mult

	if is_on_floor():
		_coyote_timer = COYOTE_MAX
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	if Input.is_action_just_pressed("jump"):
		_jump_buffer = JUMP_BUFFER_MAX
	else:
		_jump_buffer = maxf(0.0, _jump_buffer - delta)

	# Emerald jump pad boost
	if arena != null:
		var pad_vy: float = arena.check_jump_pad(global_position + Vector2(0.0, 9.0))
		if pad_vy < -1.0 and velocity.y > pad_vy * 0.4:
			velocity.y = pad_vy
			_coyote_timer = 0.0
			_play_sfx("jump", 1.35, -8.0)

	# Shift Dash
	if Input.is_action_just_pressed("dash") and dash_cooldown <= 0.0:
		var d_mult: float = float(build_stats.get("dash_cooldown_mult", 1.0))
		dash_timer = 0.14
		dash_cooldown = maxf(0.20, 0.52 * d_mult)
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
				passive_pulse.emit("burn", global_position, 26.0, 14.0 * float(build_stats.get("burn_trail_level", 1)))
	else:
		var accel: float = GROUND_ACCEL if is_on_floor() else AIR_ACCEL * (1.0 + air_bonus)
		velocity.x = move_toward(velocity.x, move_x * target_speed, accel * delta)

		var on_wall_left: bool = test_move(transform, Vector2(-2.0, 0.0)) and not is_on_floor()
		var on_wall_right: bool = test_move(transform, Vector2(2.0, 0.0)) and not is_on_floor()
		var on_wall: bool = (on_wall_left or on_wall_right) and velocity.y > 0.0

		var g_scale: float = FALL_GRAVITY_MULT if velocity.y > 0.0 else 1.0
		velocity.y += GRAVITY * grav_mult * g_scale * delta
		if on_wall:
			velocity.y = minf(velocity.y, WALL_SLIDE_MAX)

		if Input.is_action_just_released("jump") and velocity.y < -110.0:
			velocity.y *= 0.48

		if _jump_buffer > 0.0:
			if _coyote_timer > 0.0:
				velocity.y = JUMP_IMPULSE * jump_mult
				_coyote_timer = 0.0
				_jump_buffer = 0.0
				_play_sfx("jump", 1.05, -9.0)
			elif on_wall_left or on_wall_right:
				var wn: float = 1.0 if on_wall_left else -1.0
				velocity = Vector2(wn * maxf(235.0, target_speed * 1.05), JUMP_IMPULSE * jump_mult * 0.96)
				facing = wn
				_jump_buffer = 0.0
				_play_sfx("wall_jump", 1.08, -8.0)
				var wl_lvl: int = int(build_stats.get("wall_lightning_level", 0))
				if wl_lvl > 0:
					passive_pulse.emit("chain_lightning", global_position, 108.0, 20.0 * float(wl_lvl))

	move_and_slide()

	if Input.is_action_pressed("melee") and melee_cooldown <= 0.0:
		_perform_melee()
	if Input.is_action_pressed("shoot") and fire_cooldown <= 0.0:
		_perform_shoot()
	if Input.is_action_just_pressed("throwable") and throw_cooldown <= 0.0:
		_perform_throw()

	var aura_lvl: int = int(build_stats.get("aura_pulse_level", 0))
	if aura_lvl > 0:
		_aura_timer -= delta
		if _aura_timer <= 0.0:
			_aura_timer = 1.35
			passive_pulse.emit("aura", global_position, 74.0, 16.0 * float(aura_lvl))

	var orbit_count: int = int(build_stats.get("orbit_blades", 0))
	if orbit_count > 0:
		for b_idx: int in range(orbit_count):
			var ang: float = _stepped_frame * 0.65 + TAU * float(b_idx) / float(orbit_count)
			var b_pos: Vector2 = global_position + Vector2.from_angle(ang) * 28.0
			passive_pulse.emit("blade_tick", b_pos, 12.0, 12.0 * delta * 60.0)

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


func _perform_melee() -> void:
	var atk_spd: float = float(build_stats.get("attack_speed_mult", 1.0))
	melee_cooldown = maxf(0.16, 0.27 / maxf(0.5, atk_spd))
	var aim := Vector2(facing, 0.0)
	if Input.is_action_pressed("move_up"):
		aim = Vector2(facing * 0.25, -1.0).normalized()
	elif Input.is_action_pressed("move_down") and not is_on_floor():
		aim = Vector2(facing * 0.25, 1.0).normalized()
	elif auto_aim_enabled and has_auto_aim_target and global_position.distance_to(auto_aim_target) <= 64.0:
		var snap_d: Vector2 = auto_aim_target - global_position
		if snap_d.length_squared() > 4.0:
			aim = snap_d.normalized()
			if absf(aim.x) > 0.15:
				facing = signf(aim.x)
	_melee_dir = aim
	_melee_flash_timer = 0.14
	var dmg: float = 28.0 * float(build_stats.get("melee_damage_mult", 1.0))
	var kb: float = 210.0 * float(build_stats.get("knockback_mult", 1.0))
	_play_sfx("melee_swing", randf_range(0.95, 1.15), -9.0)
	melee_struck.emit(global_position + aim * 20.0, 29.0, aim, dmg, kb)


func _perform_shoot() -> void:
	fire_cooldown = float(build_stats.get("fire_cooldown", 0.28))
	var aim_dir: Vector2 = Vector2(facing, 0.0)

	# Auto-aim seamlessly tracks locked threat unless player explicitly aims with manual RMB hold
	var manual_override: bool = _has_mouse_aim and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if auto_aim_enabled and has_auto_aim_target and not manual_override:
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

	var multishot: int = clampi(int(build_stats.get("multishot", 1)), 1, CardSystem.MAX_MULTISHOT)
	var pierce: int = int(build_stats.get("firearm_pierce", 1))
	var dmg: float = 17.0 * float(build_stats.get("firearm_damage_mult", 1.0))
	var spread: float = 0.13
	for i: int in range(multishot):
		var offset_a: float = (float(i) - float(multishot - 1) * 0.5) * spread
		fired_shot.emit(global_position + aim_dir * 9.0, aim_dir.rotated(offset_a), dmg, pierce)
	_play_sfx("shoot", randf_range(0.95, 1.12), -10.0)


func _perform_throw() -> void:
	throw_cooldown = 1.55
	var dmg: float = 58.0 * float(build_stats.get("throwable_damage_mult", 1.0))
	var rad: float = 48.0 * float(build_stats.get("throwable_radius_mult", 1.0))
	var vel := Vector2(facing * 200.0, -185.0)
	if auto_aim_enabled and has_auto_aim_target:
		var delta_p: Vector2 = auto_aim_target - global_position
		var flight_t: float = clampf(delta_p.length() / 240.0, 0.25, 0.72)
		vel = Vector2(
			clampf(delta_p.x / flight_t, -300.0, 300.0),
			clampf((delta_p.y / flight_t) - 0.5 * 520.0 * flight_t, -340.0, -70.0)
		)
	_play_sfx("throwable", 1.05, -8.0)
	threw_bomb.emit(global_position, vel, dmg, rad)


func _draw() -> void:
	# Translucent cyan dash afterimages
	for a: Dictionary in _afterimages:
		var rel: Vector2 = (a["pos"] as Vector2) - global_position
		var alpha: float = clampf(float(a["life"]) / 0.18, 0.0, 1.0)
		draw_rect(Rect2(rel.x - 5.0, rel.y - 8.0, 10.0, 16.0), Color(0.15, 0.88, 1.0, alpha * 0.55))

	if invuln_timer > 0.0 and int(floor(invuln_timer * 20.0)) % 2 == 1:
		return

	# Electric-Cyan flowing cloak & high-contrast phosphor silhouette
	var cape_sway: float = sin(float(_stepped_frame) * 1.1) * 3.0
	var cape_pts := PackedVector2Array([
		Vector2(-facing * 2.0, -6.0),
		Vector2(-facing * (12.0 + absf(cape_sway)), 6.0 + cape_sway * 0.45),
		Vector2(-facing * 1.0, 8.0),
	])
	draw_colored_polygon(cape_pts, Color("06b6d4"))

	# Crisp cyan armored torso + bold pure-white outline
	draw_rect(Rect2(-5.0, -5.0, 10.0, 14.0), Color("0e7490"))
	draw_rect(Rect2(-5.0, -5.0, 10.0, 14.0), Color("ffffff"), false, 1.5)
	# Horned cyan helmet + luminous white visor
	draw_rect(Rect2(-4.5, -11.0, 9.0, 7.0), Color("22d3ee"))
	draw_line(Vector2(-3.5, -11.0), Vector2(-6.0, -16.0), Color("ffffff"), 2.0)
	draw_line(Vector2(3.5, -11.0), Vector2(6.0, -16.0), Color("ffffff"), 2.0)
	draw_rect(Rect2(facing * 0.5, -9.0, 4.0, 2.5), Color("ffffff"))

	# Orbiting Golden Carried Orbs (Dead Cells capacity readout)
	var ratio: float = float(staged_orbs.size()) / float(maxi(1, max_orb_slots))
	var full_warn: bool = staged_orbs.size() >= max_orb_slots
	for i: int in range(staged_orbs.size()):
		var ang: float = float(_stepped_frame) * 0.35 + TAU * float(i) / float(maxi(1, staged_orbs.size()))
		var p := Vector2.from_angle(ang) * (16.0 + (2.5 if full_warn and _stepped_frame % 2 == 0 else 0.0))
		var orb_col: Color = Color("ffffff") if full_warn and _stepped_frame % 2 == 0 else (Color("fde047") if ratio < 0.8 else Color("fb923c"))
		draw_circle(p, 2.6, orb_col)

	# Orbiting passive saw blades (pure white + cyan hub)
	var orbit_count: int = int(build_stats.get("orbit_blades", 0))
	for b_idx: int in range(orbit_count):
		var bang: float = float(_stepped_frame) * 0.65 + TAU * float(b_idx) / float(orbit_count)
		var bp := Vector2.from_angle(bang) * 28.0
		draw_circle(bp, 4.0, Color("ffffff"))
		draw_circle(bp, 1.8, Color("22d3ee"))

	# Overhead adaptive Shield + Vitality micro-bars (visible whenever damaged or recharging)
	if _hp_bar_timer > 0.0 or hp < max_hp or shield < max_shield:
		var hp_r: float = clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
		var shd_r: float = clampf(shield / maxf(1.0, max_shield), 0.0, 1.0)
		draw_rect(Rect2(-12.0, -24.0, 24.0, 3.0), Color("050507"))
		draw_rect(Rect2(-12.0, -24.0, 24.0 * shd_r, 3.0), Color("22d3ee"))
		draw_rect(Rect2(-12.0, -20.5, 24.0, 3.0), Color("050507"))
		draw_rect(Rect2(-12.0, -20.5, 24.0 * hp_r, 3.0), Color("34d399") if hp_r > 0.35 else Color("ff3b5c"))

	# Bright cyan-white melee slash crescent
	if _melee_flash_timer > 0.0:
		var arc_c: Vector2 = _melee_dir * 16.0
		var base_a: float = _melee_dir.angle()
		draw_arc(arc_c, 20.0, base_a - 1.15, base_a + 1.15, 10, Color("ffffff"), 3.5)
		draw_arc(arc_c, 15.0, base_a - 1.05, base_a + 1.05, 8, Color("22d3ee"), 2.2)
