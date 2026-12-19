class_name ArcadeEntities
extends Node2D
## Manages The Café Arcade's Brawlhalla + Dead Cells combat ecosystem:
##   - 6 Distinct Dead Cells Enemy Archetypes with strict monotonic escalation
##   - Brawlhalla Stagger-%, Crit Damage Numbers, Wall-Splat (into-wall guarded), Ground-Bounce & Blast Beams
##   - Multi-Kill Banners, Locked Sniper Sightlines, Shield Warden Guard-Break, Primed Bomber Splits, Brute Slam
##   - Evolving Gun Tier 1..5 Bolts (Multi-hit Pierce + Island/Wall Ricochet + T5 Splash)

signal tower_shattered(egp_banked: int, was_high_yield: bool, tower_pos: Vector2)
signal wave_cleared(wave_num: int, kills: int)
signal score_earned(points: int)
signal boss_hit_landed(damage_val: float)
signal player_hit_landed(damage_val: float, knock_dir: Vector2)
signal enemy_killed_siphon(count: int)
signal combat_impact(intensity: float, hitstop_sec: float)
signal bonus_egp_earned(amount: int)

enum EnemyKind {
	SWARMER,
	LEAPER,
	SHIELD_WARDEN,
	SNIPER_DRONE,
	BOMBER_SPLIT,
	BRUTE_ELITE,
	SKY_ARCHER,
}
enum TowerColor { CYAN_BANK, CRIMSON_SPAWN, GOLD_JACKPOT }

const STEP_FPS: float = 10.0
const GROUND_CLAMP_Y: float = 402.0
const RING_OUT_TOP_Y: float = -180.0
const MAX_PARTICLES: int = 96
const MAX_ORBS: int = 40
const MAX_WEAPON_PICKUPS: int = 2
const WEAPON_KINDS: Array[String] = ["blasters", "sky_bow", "rocket_lance"]
const MELEE_HIT_KINDS: Array[String] = ["jab", "hook", "haymaker", "uppercut", "spike", "dash_blow", "bowling"]

var enemies: Array[Dictionary] = []
var towers: Array[Dictionary] = []
var orbs: Array[Dictionary] = []
var weapon_pickups: Array[Dictionary] = []
var _weapon_pod_timer: float = 5.5
var _weapon_pod_cycle: int = 0
var _sky_spawn_timer: float = 3.2
var player_projectiles: Array[Dictionary] = []
var enemy_projectiles: Array[Dictionary] = []
var bombs: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var popups: Array[Dictionary] = []
var ko_beams: Array[Dictionary] = []

var locked_target_valid: bool = false
var locked_target_pos: Vector2 = Vector2.ZERO
var locked_target_kind: String = ""
var adjacent_tower_ahead: bool = false
var manual_aim_pos: Vector2 = Vector2.ZERO
var manual_aim_valid: bool = false
var _locked_uid: int = -1
var _learned_guard_break: bool = false
var _learned_bomber_fuse: bool = false

var current_wave: int = 1
var wave_kills: int = 0
var wave_quota: int = 13
var enemies_spawned_in_wave: int = 0
var tutorial_lock_spawns: bool = false
var _next_uid: int = 1
var _step_accum: float = 0.0
var _step_frame: int = 0
var _wave_spawn_timer: float = 0.35
var _wave_clear_emitted: bool = false
var _streak_kills: int = 0
var _streak_timer: float = 0.0
var _multi_kill_count: int = 0
var _multi_kill_timer: float = 0.0
var _tower_respawn_timer: float = 9.0
var _camera_rect: Rect2 = Rect2(0, 0, 834, 460)


static func get_score_for_wave(wave_num: int) -> int:
	var w: int = maxi(1, wave_num)
	var total: int = 0
	for k: int in range(1, w + 1):
		total += 220 + 60 * k + 60 * k * k
	return total


static func get_wave_for_score(score: int) -> int:
	var s: int = maxi(0, score)
	var w: int = 1
	while s >= get_score_for_wave(w):
		w += 1
	return w


static func get_wave_hp_scale(wave_num: int) -> float:
	var w: int = maxi(1, wave_num)
	return pow(1.38, float(w - 1))


static func _gs() -> Node:
	var ml: MainLoop = Engine.get_main_loop()
	return (ml as SceneTree).root.get_node_or_null("GameState") if ml is SceneTree else null


func _play_sfx(cue: String, pitch: float = 1.0, db: float = -8.0, delay_sec: float = 0.0) -> void:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var sfx: Node = (ml as SceneTree).root.get_node_or_null("SfxSynth")
		if sfx != null:
			sfx.play(cue, pitch, db, delay_sec)


func get_streak_info() -> Dictionary:
	return {
		"kills": _streak_kills,
		"mult": 1.0 + minf(1.6, float(_streak_kills) * 0.05),
		"fever_active": _streak_kills >= 10,
	}


func vacuum_all_orbs(player: ArcadePlayer, delta: float) -> void:
	if player == null:
		return
	var ppos: Vector2 = player.global_position
	var remaining: Array[Dictionary] = []
	for o: Dictionary in orbs:
		var op: Vector2 = (o["pos"] as Vector2).move_toward(ppos, 740.0 * delta)
		if op.distance_to(ppos) <= 18.0:
			var val: int = int(o["val"])
			if player.can_accept_orb():
				player.collect_staged_orb(val)
			else:
				bonus_egp_earned.emit(val)
				_play_sfx("orb_pickup", 1.25, -8.0)
		else:
			o["pos"] = op
			remaining.append(o)
	orbs = remaining


func _alloc_uid() -> int:
	var u: int = _next_uid
	_next_uid += 1
	return u


func start_wave(wave_num: int, arena: ArenaGenerator, build: Dictionary, focus_x: float = 260.0) -> void:
	current_wave = maxi(1, wave_num)
	tutorial_lock_spawns = false
	_wave_clear_emitted = false
	_tower_respawn_timer = 9.0
	_wave_spawn_timer = 1.55 if current_wave == 1 else 0.42
	enemy_projectiles.clear()

	# Sort all active anchors by distance to player so towers sit on nearby spacious decks
	towers.clear()
	var anchor_pool: Array[Dictionary] = arena.get_all_tower_anchors()
	anchor_pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return absf((a["pos"] as Vector2).x - focus_x) < absf((b["pos"] as Vector2).x - focus_x)
	)
	var desired_towers: int = clampi(1 + ((current_wave - 1) / 2), 1, 3)
	for i: int in range(mini(desired_towers, anchor_pool.size())):
		_append_tower_from_anchor(anchor_pool[i], i)

	var spawns: Array[Vector2] = arena.get_all_enemy_spawns()
	var near_spawns: Array[Vector2] = []
	for sp: Vector2 in spawns:
		if absf(sp.x - focus_x) <= 640.0 and absf(sp.x - focus_x) >= 120.0:
			near_spawns.append(sp)
	if near_spawns.is_empty():
		for sp: Vector2 in spawns:
			if absf(sp.x - focus_x) <= 640.0:
				near_spawns.append(sp)
	var pool: Array[Vector2] = near_spawns if not near_spawns.is_empty() else spawns
	if not pool.is_empty():
		var target_seed: int = 5 + current_wave
		if enemies.size() < target_seed:
			var need: int = target_seed - enemies.size()
			for i: int in range(need):
				var dup_ring: int = i / pool.size()
				var stagger_x: float = float(dup_ring) * (26.0 if i % 2 == 0 else -26.0)
				_spawn_enemy_at(pool[i % pool.size()] + Vector2(stagger_x, 0.0), build, current_wave >= 4 and i == 0)


static func _enemy_half_size(kind: int) -> Vector2:
	if kind == EnemyKind.BRUTE_ELITE:
		return Vector2(10.0, 10.0)
	if kind == EnemyKind.SHIELD_WARDEN:
		return Vector2(7.0, 8.0)
	return Vector2(7.0, 7.0)


func push_enemies_away_from(origin: Vector2, min_dist: float = 90.0, arena: ArenaGenerator = null) -> void:
	for e: Dictionary in enemies:
		var ep: Vector2 = e["pos"] as Vector2
		if ep.distance_to(origin) < min_dist:
			var dir_x: float = signf(ep.x - origin.x)
			if dir_x == 0.0:
				dir_x = 1.0
			ep.x = origin.x + dir_x * min_dist
			if arena != null:
				var res: Dictionary = arena.resolve_solid_island_collision(ep, _enemy_half_size(int(e["kind"])), ep)
				ep = res["pos"] as Vector2
			e["pos"] = ep


func _append_tower_from_anchor(a: Dictionary, idx_hint: int = 0) -> void:
	var high_y: bool = bool(a.get("high_yield", false))
	var t_col: TowerColor = TowerColor.GOLD_JACKPOT if high_y else (TowerColor.CRIMSON_SPAWN if idx_hint % 2 == 1 else TowerColor.CYAN_BANK)
	var max_hp: float = (62.0 + float(current_wave) * 18.0) * (1.25 if high_y else 1.0)
	towers.append({
		"uid": _alloc_uid(),
		"pos": (a["pos"] as Vector2) + Vector2(0.0, -22.0),
		"hp": max_hp,
		"max_hp": max_hp,
		"color_kind": t_col,
		"high_yield": high_y,
		"vault_timer": 18.0 if t_col == TowerColor.GOLD_JACKPOT else 0.0,
		"vault_max": 18.0,
		"chunk": int(a.get("chunk", 0)),
		"spawn_cd": 8.0 if current_wave == 1 else maxf(2.6, 4.4 - float(current_wave) * 0.25),
		"flash": 0.0,
	})


func _append_orb(orb_dict: Dictionary) -> void:
	if orbs.size() < MAX_ORBS:
		orbs.append(orb_dict)
		return
	var op: Vector2 = orb_dict["pos"] as Vector2
	var best_idx: int = 0
	var best_d2: float = INF
	for i: int in range(orbs.size()):
		var d2: float = (orbs[i]["pos"] as Vector2).distance_squared_to(op)
		if d2 < best_d2:
			best_d2 = d2
			best_idx = i
	orbs[best_idx]["val"] = int(orbs[best_idx]["val"]) + int(orb_dict["val"])
	orbs[best_idx]["tier"] = maxi(2, int(orbs[best_idx].get("tier", 1)))
	orbs[best_idx]["life"] = maxf(float(orbs[best_idx].get("life", 22.0)), 18.0)


func _append_particle(pt: Dictionary) -> void:
	if particles.size() >= MAX_PARTICLES:
		if str(pt.get("kind", "spark")) == "spark":
			return
		particles.pop_front()
	particles.append(pt)


func start_tutorial_step(step_idx: int, arena: ArenaGenerator, focus_x: float) -> void:
	enemies.clear()
	towers.clear()
	orbs.clear()
	player_projectiles.clear()
	enemy_projectiles.clear()
	bombs.clear()
	wave_kills = 0
	enemies_spawned_in_wave = 0
	tutorial_lock_spawns = true
	_wave_clear_emitted = true
	if step_idx == 1:
		for dx: float in [-95.0, 110.0]:
			var is_warden: bool = dx > 0.0
			enemies.append({
				"uid": _alloc_uid(),
				"pos": Vector2(focus_x + dx, 374.0),
				"vel": Vector2.ZERO,
				"kind": EnemyKind.SHIELD_WARDEN if is_warden else EnemyKind.SWARMER,
				"hp": 24.0 if is_warden else 22.0,
				"max_hp": 24.0 if is_warden else 22.0,
				"speed": 36.0 if is_warden else 42.0,
				"stagger_pct": 0.0,
				"kb_resist": 0.25 if is_warden else 0.0,
				"stun_timer": 0.0,
				"splat_cd": 0.0,
				"facing": -signf(dx),
				"turn_cd": 0.0,
				"windup_timer": 0.0,
				"aim_dir": Vector2(-signf(dx), 0.0),
				"attack_cd": 2.0,
				"primed": false,
				"fuse_timer": 0.0,
				"is_elite": false,
				"flash": 0.0,
				"hop_cd": 2.0,
			})
	elif step_idx == 2:
		for ox: float in [-70.0, 0.0, 70.0]:
			_append_orb({
				"pos": Vector2(focus_x + ox, 368.0),
				"val": 15,
				"tier": 1,
				"life": 60.0,
				"seed": ox,
			})
		var anchors: Array[Dictionary] = arena.get_all_tower_anchors()
		var chosen_pos: Vector2 = Vector2(focus_x + 150.0, 392.0)
		var chosen_chunk: int = 0
		var best_d: float = INF
		for a: Dictionary in anchors:
			var ap: Vector2 = a["pos"] as Vector2
			var d: float = absf(ap.x - focus_x)
			if d < best_d:
				best_d = d
				chosen_pos = ap
				chosen_chunk = int(a.get("chunk", 0))
		towers.append({
			"uid": _alloc_uid(),
			"pos": chosen_pos + Vector2(0.0, -22.0),
			"hp": 48.0,
			"max_hp": 48.0,
			"color_kind": TowerColor.GOLD_JACKPOT,
			"high_yield": true,
			"chunk": chosen_chunk,
			"spawn_cd": 9999.0,
			"flash": 0.0,
		})


## Smart Auto-Aim with target-switch hysteresis, Boss prioritization & tower awareness.
func get_auto_aim_target(player_pos: Vector2, boss: MathArtBosses, player_facing: float = 1.0, max_range: float = 320.0) -> Dictionary:
	var best_enemy_score: float = INF
	var best_enemy_dist: float = INF
	var best_enemy_pos := Vector2.ZERO
	var best_enemy_uid: int = -1
	for e: Dictionary in enemies:
		var ep: Vector2 = e["pos"] as Vector2
		var e_uid: int = int(e.get("uid", -1))
		var d: float = ep.distance_to(player_pos)
		var score_d: float = d - (28.0 if e_uid == _locked_uid else 0.0)
		if score_d < best_enemy_score:
			best_enemy_score = score_d
			best_enemy_dist = d
			best_enemy_pos = ep
			best_enemy_uid = e_uid

	var best_tower_score: float = INF
	var best_tower_dist: float = INF
	var best_tower_pos := Vector2.ZERO
	var best_tower_uid: int = -1
	adjacent_tower_ahead = false
	for t: Dictionary in towers:
		var tp: Vector2 = t["pos"] as Vector2
		var t_uid: int = int(t.get("uid", -1))
		var d: float = tp.distance_to(player_pos)
		if d <= 46.0 and signf(tp.x - player_pos.x) == signf(player_facing):
			adjacent_tower_ahead = true
		var score_d: float = d - (28.0 if t_uid == _locked_uid else 0.0)
		if score_d < best_tower_score:
			best_tower_score = score_d
			best_tower_dist = d
			best_tower_pos = tp
			best_tower_uid = t_uid

	var result := {"valid": false, "pos": Vector2.ZERO, "kind": "", "tower_ahead": adjacent_tower_ahead}
	var boss_core: Vector2 = boss.get_core_world_pos() if (boss != null and boss.active) else Vector2.ZERO
	var boss_in_range: bool = (boss != null and boss.active and boss_core.distance_to(player_pos) <= max_range + 80.0)
	if best_enemy_dist <= 145.0:
		_locked_uid = best_enemy_uid
		result = {"valid": true, "pos": best_enemy_pos, "kind": "enemy", "tower_ahead": adjacent_tower_ahead}
	elif boss_in_range and (player_pos.y < 210.0 or best_enemy_dist > 145.0) and best_tower_dist > 120.0:
		_locked_uid = -1
		result = {"valid": true, "pos": boss_core, "kind": "boss", "tower_ahead": adjacent_tower_ahead}
	elif best_enemy_dist <= 215.0:
		_locked_uid = best_enemy_uid
		result = {"valid": true, "pos": best_enemy_pos, "kind": "enemy", "tower_ahead": adjacent_tower_ahead}
	elif best_tower_dist <= max_range and (best_tower_dist <= best_enemy_dist or best_enemy_dist > 265.0):
		_locked_uid = best_tower_uid
		result = {"valid": true, "pos": best_tower_pos, "kind": "tower", "tower_ahead": adjacent_tower_ahead}
	elif best_enemy_dist <= max_range:
		_locked_uid = best_enemy_uid
		result = {"valid": true, "pos": best_enemy_pos, "kind": "enemy", "tower_ahead": adjacent_tower_ahead}
	elif boss_in_range:
		_locked_uid = -1
		result = {"valid": true, "pos": boss_core, "kind": "boss", "tower_ahead": adjacent_tower_ahead}

	locked_target_valid = bool(result["valid"])
	locked_target_pos = result["pos"] as Vector2
	locked_target_kind = str(result["kind"])
	return result


func get_streak_multiplier(build: Dictionary) -> float:
	var base: float = 1.0 + minf(1.6, float(_streak_kills) * 0.05)
	return base + float(build.get("streak_bonus_add", 0.0))


func _pick_enemy_kind_for_wave() -> EnemyKind:
	var roll: float = randf()
	if current_wave == 1:
		# Calm onboarding: single readable melee threat type in Wave 1
		return EnemyKind.SWARMER
	elif current_wave == 2:
		if roll > 0.80:
			return EnemyKind.SNIPER_DRONE
		elif roll > 0.60:
			return EnemyKind.SHIELD_WARDEN
		elif roll > 0.35:
			return EnemyKind.LEAPER
		return EnemyKind.SWARMER
	elif current_wave == 3:
		if roll > 0.86:
			return EnemyKind.BOMBER_SPLIT
		elif roll > 0.68:
			return EnemyKind.SNIPER_DRONE
		elif roll > 0.46:
			return EnemyKind.SHIELD_WARDEN
		elif roll > 0.24:
			return EnemyKind.LEAPER
		return EnemyKind.SWARMER
	else:
		# Strictly monotonically shifts out basic swarmers into Elites, Bombers, Snipers & Wardens!
		var swarmer_cut: float = minf(0.12, float(maxi(0, current_wave - 3)) * 0.03)
		if roll > 0.86 - swarmer_cut * 0.5:
			return EnemyKind.BRUTE_ELITE
		elif roll > 0.70 - swarmer_cut * 0.6:
			return EnemyKind.BOMBER_SPLIT
		elif roll > 0.52 - swarmer_cut * 0.8:
			return EnemyKind.SNIPER_DRONE
		elif roll > 0.34 - swarmer_cut:
			return EnemyKind.SHIELD_WARDEN
		elif roll > 0.16 - swarmer_cut:
			return EnemyKind.LEAPER
		return EnemyKind.SWARMER


func _spawn_enemy_at(pos: Vector2, _build: Dictionary, force_elite: bool = false, force_kind: int = -1) -> void:
	var east_tier: int = maxi(0, int(floor(maxf(0.0, pos.x) / ArenaGenerator.DEFAULT_CHUNK_WIDTH)))
	var alt_tier: int = 2 if pos.y < 95.0 else (1 if pos.y < 220.0 else 0)
	var cap: int = mini(40, 12 + current_wave * 3 + east_tier * 2)
	if enemies.size() >= cap:
		return
	var kind: EnemyKind = (force_kind as EnemyKind) if force_kind >= 0 else (EnemyKind.BRUTE_ELITE if force_elite else _pick_enemy_kind_for_wave())
	var elite_chance: float = minf(0.48, 0.08 + float(maxi(0, current_wave - 4)) * 0.05 + float(east_tier) * 0.05)
	var is_elite: bool = force_elite or (kind != EnemyKind.BRUTE_ELITE and (current_wave >= 4 or east_tier >= 2) and randf() < elite_chance)

	var wave_hp_mult: float = get_wave_hp_scale(current_wave)
	var spatial_hp: float = pow(1.16, float(east_tier)) * (pow(1.22, float(alt_tier)) if (kind == EnemyKind.SKY_ARCHER or kind == EnemyKind.SNIPER_DRONE) else 1.0)
	var base_hp: float = 38.0 * wave_hp_mult * spatial_hp
	var gs: Node = _gs()
	var aggro_mult: float = float(gs.get_enemy_aggro_mult()) if gs != null else 1.0
	var wave_pace: float = minf(1.55, 0.84 + float(current_wave - 1) * 0.10) * minf(1.38, 1.0 + float(east_tier) * 0.05)
	var spd: float = 86.0 * aggro_mult * wave_pace
	var kb_resist: float = 0.0

	match kind:
		EnemyKind.LEAPER:
			base_hp *= 0.92
			spd *= 1.22
		EnemyKind.SHIELD_WARDEN:
			base_hp *= 1.55
			spd *= 0.78
			kb_resist = 0.25
		EnemyKind.SNIPER_DRONE:
			base_hp *= 0.95
			spd *= 0.85
		EnemyKind.SKY_ARCHER:
			base_hp *= 1.15
			spd *= 0.75
		EnemyKind.BOMBER_SPLIT:
			base_hp *= 1.15
			spd *= 1.18
		EnemyKind.BRUTE_ELITE:
			base_hp *= 2.35
			spd *= 0.70
			kb_resist = 0.42

	if is_elite:
		base_hp *= 1.55
		spd *= 1.08
		kb_resist = minf(0.55, kb_resist + 0.15)

	var reward_mult: float = (1.0 + float(east_tier) * 0.28) * (1.0 + float(alt_tier) * 0.35)
	enemies.append({
		"uid": _alloc_uid(),
		"pos": pos + Vector2(randf_range(-14.0, 14.0), -14.0),
		"vel": Vector2(randf_range(-32.0, 32.0), 0.0),
		"kind": kind,
		"hp": base_hp,
		"max_hp": base_hp,
		"speed": spd,
		"stagger_pct": 0.0,
		"kb_resist": kb_resist,
		"stun_timer": 0.0,
		"splat_cd": 0.0,
		"facing": 1.0,
		"turn_cd": 0.0,
		"windup_timer": 0.0,
		"aim_dir": Vector2.RIGHT,
		"attack_cd": randf_range(1.4, 2.5),
		"primed": false,
		"fuse_timer": 0.0,
		"is_elite": is_elite,
		"east_tier": east_tier,
		"alt_tier": alt_tier,
		"reward_mult": reward_mult,
		"flash": 0.0,
		"hop_cd": randf_range(0.8, 1.8),
		"grounded": false,
		"jump_cd": 0.0,
		"stuck_timer": 0.0,
	})
	enemies_spawned_in_wave += 1


func spawn_player_shot(origin: Vector2, dir: Vector2, damage: float, pierce: int, ricochet: int = 0, gun_tier: int = 1, hyper_splash: bool = false) -> void:
	if player_projectiles.size() >= CardSystem.MAX_ACTIVE_PROJECTILES:
		return
	var tier_clamped: int = clampi(gun_tier, 1, CardSystem.MAX_GUN_TIER)
	var tier_speeds: Array[float] = [410.0, 465.0, 600.0, 640.0, 720.0]
	var empty_hits: Array[int] = []
	player_projectiles.append({
		"pos": origin,
		"vel": dir.normalized() * tier_speeds[tier_clamped - 1],
		"dmg": damage,
		"pierce": pierce,
		"armor_pierce": pierce >= 2,
		"ricochet": ricochet,
		"bounce_cd": 0.0,
		"tier": tier_clamped,
		"hyper_splash": hyper_splash,
		"hit_ids": empty_hits,
		"life": 1.25,
	})


func spawn_bomb(origin: Vector2, vel: Vector2, damage: float, radius: float, fuse: float = 0.55) -> void:
	bombs.append({
		"pos": origin,
		"vel": vel,
		"dmg": damage,
		"radius": radius,
		"fuse": fuse,
	})


func apply_melee_hit(center: Vector2, radius: float, dir: Vector2, damage: float, knockback: float, arena: ArenaGenerator, player: ArcadePlayer, boss: MathArtBosses, build: Dictionary, move_kind: String = "jab") -> void:
	var tower_mult: float = 2.0 * float(build.get("tower_damage_mult", 1.0))
	var hit_any: bool = false
	for e: Dictionary in enemies:
		if (e["pos"] as Vector2).distance_to(center) <= radius + 14.0:
			hit_any = true
			_damage_enemy(e, damage, dir * knockback, build, true, move_kind)

	for t: Dictionary in towers:
		if (t["pos"] as Vector2).distance_to(center) <= radius + 22.0:
			hit_any = true
			_damage_tower(t, damage * tower_mult, arena, player, build)

	if boss != null and boss.active:
		if boss.get_core_world_pos().distance_to(center) <= radius + 38.0:
			hit_any = true
			boss_hit_landed.emit(damage * 0.95)
			_spawn_sparks(boss.get_core_world_pos(), Color("ffffff"), 5)

	if hit_any:
		var heavy: bool = (move_kind == "haymaker" or move_kind == "spike" or move_kind == "uppercut")
		combat_impact.emit(4.2 if heavy else 2.2, 0.042 if heavy else 0.024)


func apply_passive_pulse(kind: String, origin: Vector2, radius: float, damage: float, arena: ArenaGenerator, player: ArcadePlayer, build: Dictionary) -> void:
	var col: Color = Color("fb923c") if kind == "burn" else Color("22d3ee")
	for e: Dictionary in enemies:
		var ep: Vector2 = e["pos"] as Vector2
		if ep.distance_to(origin) <= radius + 10.0:
			var imp := Vector2(0.0, -75.0)
			if kind == "aura":
				var push_dir: Vector2 = (ep - origin).normalized()
				if push_dir.length_squared() < 0.01:
					push_dir = Vector2.RIGHT
				imp = push_dir * 135.0 + Vector2(0.0, -55.0)
			_damage_enemy(e, damage, imp, build, true, "passive")
			if kind == "chain_lightning":
				_spawn_sparks(ep, Color("22d3ee"), 4)
				_append_particle({"kind": "bolt", "from": origin, "pos": ep, "col": Color("22d3ee"), "life": 0.16, "max_life": 0.16})
	for t: Dictionary in towers:
		if (t["pos"] as Vector2).distance_to(origin) <= radius + 16.0:
			_damage_tower(t, damage * 1.25 * float(build.get("tower_damage_mult", 1.0)), arena, player, build)
	if kind != "blade_tick":
		_append_particle({"kind": "ring", "pos": origin, "radius": radius, "col": col, "life": 0.22, "max_life": 0.22})


func trigger_magnet_burst(origin: Vector2, radius: float = 460.0) -> void:
	for o: Dictionary in orbs:
		if (o["pos"] as Vector2).distance_to(origin) <= radius:
			o["magnet_burst"] = true


func _damage_enemy(e: Dictionary, base_dmg: float, impulse: Vector2, build: Dictionary, bypass_shield: bool = false, hit_kind: String = "shot", suppress_fx: bool = false) -> void:
	var kind: int = int(e.get("kind", EnemyKind.SWARMER))
	var prev_stun: float = float(e.get("stun_timer", 0.0))

	if kind == EnemyKind.SHIELD_WARDEN and not bypass_shield and prev_stun <= 0.0:
		var front_dir: float = float(e.get("facing", 1.0))
		if signf(impulse.x) != front_dir and absf(impulse.x) > 1.0:
			e["hp"] = float(e["hp"]) - base_dmg * 0.35
			e["flash"] = 0.08
			_play_sfx("ui_click", 1.45, -10.0)
			_spawn_sparks(e["pos"] as Vector2, Color("38bdf8"), 4)
			var cue_txt: String = "GUARD!" if _learned_guard_break else "PUNCH!"
			_spawn_popup((e["pos"] as Vector2) + Vector2(0.0, -16.0), cue_txt, Color("38bdf8"))
			return

	var crit_chance: float = float(build.get("crit_chance", 0.06))
	var ranged_hit: bool = (hit_kind == "shot" or hit_kind == "splash")
	var eff_crit_chance: float = crit_chance * 0.5 if ranged_hit else crit_chance
	var is_crit: bool = (hit_kind == "haymaker" or hit_kind == "spike") or (randf() < eff_crit_chance)
	var crit_mult: float = 1.30 if ranged_hit else 1.55
	var final_dmg: float = base_dmg * (crit_mult if is_crit else 1.0)
	e["hp"] = float(e["hp"]) - final_dmg
	var stagger: float = minf(250.0, float(e.get("stagger_pct", 0.0)) + final_dmg * 1.45)
	e["stagger_pct"] = stagger

	# Guard Break feedback & bounty ONLY on genuine Brawlhalla melee punches (no passive/gun farming)!
	if kind == EnemyKind.SHIELD_WARDEN and bypass_shield and prev_stun <= 0.0 and MELEE_HIT_KINDS.has(hit_kind):
		_learned_guard_break = true
		_spawn_popup((e["pos"] as Vector2) + Vector2(0.0, -24.0), "GUARD BREAK +6!", Color("38bdf8"))
		_append_particle({"kind": "ring", "pos": e["pos"] as Vector2, "radius": 24.0, "col": Color("38bdf8"), "life": 0.22, "max_life": 0.22})
		_play_sfx("shield_break", 1.1, -6.0)
		bonus_egp_earned.emit(6)
		score_earned.emit(15)
		e["stun_timer"] = 0.48
	elif hit_kind == "spike" or hit_kind == "haymaker" or hit_kind == "uppercut":
		e["stun_timer"] = 0.48
	else:
		e["stun_timer"] = maxf(prev_stun, 0.16)

	var resist: float = float(e.get("kb_resist", 0.0))
	if stagger >= 60.0:
		resist *= 0.4
	var kb_scale: float = (1.0 + stagger / 75.0) * (1.0 - resist)
	e["vel"] = (e["vel"] as Vector2) + impulse * kb_scale

	# Interrupt Sniper Drone always, or interrupt Brute slam only on heavy Brawlhalla punches!
	if kind == EnemyKind.SNIPER_DRONE or (kind == EnemyKind.BRUTE_ELITE and (hit_kind == "haymaker" or hit_kind == "spike" or hit_kind == "uppercut")):
		e["windup_timer"] = 0.0

	# Lethal hit on Bomber Split primes a brief 0.35s fuse warning instead of blind instant blast!
	if kind == EnemyKind.BOMBER_SPLIT and float(e["hp"]) <= 0.0 and not bool(e.get("primed", false)):
		e["hp"] = 1.0
		e["primed"] = true
		e["fuse_timer"] = 0.40
		var b_cue: String = "PRIMED!!" if _learned_bomber_fuse else "BLAST! DASH"
		_learned_bomber_fuse = true
		_spawn_popup((e["pos"] as Vector2) + Vector2(0.0, -20.0), b_cue, Color("fb923c"))

	e["flash"] = 0.14
	if not suppress_fx:
		var dmg_col: Color = Color("fde047") if is_crit else Color("f8fafc")
		var dmg_txt: String = "CRIT %d!" % int(round(final_dmg)) if is_crit else "%d" % int(round(final_dmg))
		_spawn_popup((e["pos"] as Vector2) + Vector2(randf_range(-8.0, 8.0), -14.0), dmg_txt, dmg_col)
		_play_sfx("melee_hit_heavy" if is_crit else "melee_hit", 0.92 if is_crit else 1.0, -5.5 if is_crit else -8.0)
		_spawn_sparks(e["pos"] as Vector2, Color("fde047") if is_crit else Color("ffffff"), 4 if is_crit else 2)


func _damage_tower(t: Dictionary, dmg: float, _arena: ArenaGenerator, player: ArcadePlayer, build: Dictionary) -> void:
	if float(t["hp"]) <= 0.0:
		return
	t["hp"] = float(t["hp"]) - dmg
	t["flash"] = 0.12
	_spawn_sparks(t["pos"] as Vector2, Color("fde047"), 5)
	_spawn_popup((t["pos"] as Vector2) + Vector2(randf_range(-6.0, 6.0), -28.0), "%d" % int(round(dmg)), Color("fde047"))
	if float(t["hp"]) > 0.0:
		_play_sfx("melee_hit", 1.24, -8.5)
		return

	_play_sfx("tower_break", randf_range(0.92, 1.08), -5.0)
	combat_impact.emit(4.8, 0.04)
	var pos: Vector2 = t["pos"] as Vector2
	var high_y: bool = bool(t.get("high_yield", false))
	var staged: int = player.drain_staged_orbs()
	var vault_bonus: bool = float(t.get("vault_timer", 0.0)) > 0.0
	var jackpot_bonus: int = (18 + int(build.get("tower_jackpot_orbs", 0)) * 15) * (2 if high_y else 1) + (18 if vault_bonus else 0)
	var gs_ref: Node = _gs()
	var gs_mult: float = float(gs_ref.get_egp_multiplier()) if gs_ref != null else 1.0
	var bank_mult: float = float(build.get("bank_bonus_mult", 1.0)) * (1.0 + float(build.get("egp_mult_bonus", 0.0))) * get_streak_multiplier(build) * gs_mult
	var banked_egp: int = int(round(float(staged + jackpot_bonus) * bank_mult))
	_append_particle({"kind": "ring", "pos": pos, "radius": 60.0, "col": Color("fde047"), "life": 0.34, "max_life": 0.34})
	if vault_bonus:
		for fi: int in range(4):
			_append_orb({"pos": pos + Vector2((float(fi) - 1.5) * 14.0, -14.0), "val": 16, "tier": 2, "life": 22.0, "seed": float(fi)})
			_play_sfx("coin_pickup", 0.96 + float(fi) * 0.1, -8.0, float(fi) * 0.05)
	_spawn_popup(pos + Vector2(0.0, -48.0), "+%d BANKED!" % banked_egp, Color("fde047"))
	trigger_magnet_burst(pos, 460.0)
	score_earned.emit(120 if (high_y or vault_bonus) else 80)
	tower_shattered.emit(banked_egp, high_y, pos)


func _relocate_tower_uniquely(t: Dictionary, t_idx: int, player_pos: Vector2, arena: ArenaGenerator) -> void:
	var fallback_anchors: Array[Dictionary] = arena.get_all_tower_anchors()
	if fallback_anchors.is_empty():
		return
	fallback_anchors.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return absf((a["pos"] as Vector2).x - player_pos.x) < absf((b["pos"] as Vector2).x - player_pos.x)
	)
	var chosen: Dictionary = {}
	for cand: Dictionary in fallback_anchors:
		var cand_pos: Vector2 = (cand["pos"] as Vector2) + Vector2(0.0, -22.0)
		var occupied: bool = false
		for oi: int in range(towers.size()):
			if oi != t_idx and (towers[oi]["pos"] as Vector2).distance_to(cand_pos) <= 28.0:
				occupied = true
				break
		if not occupied:
			chosen = cand
			break
	if chosen.is_empty():
		chosen = fallback_anchors[0]
	var new_pos: Vector2 = (chosen["pos"] as Vector2) + Vector2(0.0, -22.0)
	if (t["pos"] as Vector2).distance_to(new_pos) > 20.0:
		t["pos"] = new_pos
		t["chunk"] = int(chosen.get("chunk", 0))
		_spawn_popup(new_pos + Vector2(0.0, -28.0), "TOWER SHIFTED!", Color("22d3ee"))


func step_entities(delta: float, arena: ArenaGenerator, player: ArcadePlayer, boss: MathArtBosses, build: Dictionary, cam_rect: Rect2) -> void:
	_camera_rect = cam_rect
	_streak_timer = maxf(0.0, _streak_timer - delta)
	if _streak_timer <= 0.0:
		_streak_kills = 0
	_multi_kill_timer = maxf(0.0, _multi_kill_timer - delta)
	if _multi_kill_timer <= 0.0:
		_multi_kill_count = 0

	var player_pos: Vector2 = player.global_position
	_wave_spawn_timer -= delta
	if not tutorial_lock_spawns and _wave_spawn_timer <= 0.0:
		_wave_spawn_timer = maxf(0.42, (1.65 if current_wave == 1 else 0.80) - float(current_wave) * 0.05)
		var spawns: Array[Vector2] = arena.get_all_enemy_spawns()
		var far_spawns: Array[Vector2] = []
		var near_spawns: Array[Vector2] = []
		for sp: Vector2 in spawns:
			var dx_p: float = absf(sp.x - player_pos.x)
			if dx_p <= 640.0:
				near_spawns.append(sp)
				if dx_p >= 135.0:
					far_spawns.append(sp)
		var chosen_pool: Array[Vector2] = far_spawns if not far_spawns.is_empty() else (near_spawns if not near_spawns.is_empty() else spawns)
		if not chosen_pool.is_empty():
			_spawn_enemy_at(chosen_pool[randi() % chosen_pool.size()], build)

	# Vertical Sky Archery spawning on upper perches (stronger bows, higher rewards!)
	if not tutorial_lock_spawns:
		_sky_spawn_timer -= delta
		if _sky_spawn_timer <= 0.0:
			_sky_spawn_timer = maxf(2.4, 5.2 - float(arena.get_altitude_tier(player_pos.y)) * 1.1)
			var sky_pool: Array[Vector2] = arena.get_all_sky_spawns()
			var near_sky: Array[Vector2] = []
			for ssp: Vector2 in sky_pool:
				if absf(ssp.x - player_pos.x) <= 580.0:
					near_sky.append(ssp)
			if not near_sky.is_empty():
				_spawn_enemy_at(near_sky[randi() % near_sky.size()], build, false, EnemyKind.SKY_ARCHER)

	# Floating Brawlhalla Temporary Weapon-Drop Pods!
	if not tutorial_lock_spawns:
		_weapon_pod_timer -= delta
		if _weapon_pod_timer <= 0.0 and weapon_pickups.size() < MAX_WEAPON_PICKUPS:
			_weapon_pod_timer = 9.5
			var anchors: Array[Vector2] = arena.get_weapon_pod_anchors()
			var near_anchors: Array[Vector2] = []
			for wp_a: Vector2 in anchors:
				if absf(wp_a.x - player_pos.x) <= 480.0 and absf(wp_a.y - player_pos.y) <= 220.0:
					near_anchors.append(wp_a)
			if not near_anchors.is_empty():
				var w_kind: String = WEAPON_KINDS[_weapon_pod_cycle % WEAPON_KINDS.size()]
				_weapon_pod_cycle += 1
				var dur: float = 10.0 * float(build.get("weapon_drop_dur_mult", 1.0))
				var ammo: int = 12 + int(build.get("weapon_drop_ammo_add", 0))
				weapon_pickups.append({"pos": near_anchors[randi() % near_anchors.size()], "kind": w_kind, "life": 18.0, "dur": dur, "ammo": ammo})
		var next_wp: Array[Dictionary] = []
		for wp: Dictionary in weapon_pickups:
			wp["life"] = float(wp["life"]) - delta
			if float(wp["life"]) <= 0.0:
				continue
			var wpp: Vector2 = wp["pos"] as Vector2
			if wpp.distance_squared_to(player_pos) <= 784.0:
				player.equip_temp_weapon(str(wp["kind"]), float(wp["dur"]), int(wp["ammo"]))
				_spawn_popup(wpp + Vector2(0.0, -24.0), "%s!" % str(wp["kind"]).to_upper().replace("_", " "), Color("fde047"))
				_spawn_sparks(wpp, Color("38bdf8"), 8)
				continue
			next_wp.append(wp)
		weapon_pickups = next_wp

	if not tutorial_lock_spawns and towers.is_empty():
		_tower_respawn_timer -= delta
		if _tower_respawn_timer <= 0.0:
			_tower_respawn_timer = 9.0
			var fresh_anchors: Array[Dictionary] = arena.get_all_tower_anchors()
			if not fresh_anchors.is_empty():
				fresh_anchors.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
					return absf((a["pos"] as Vector2).x - player_pos.x) < absf((b["pos"] as Vector2).x - player_pos.x)
				)
				_append_tower_from_anchor(fresh_anchors[randi() % mini(2, fresh_anchors.size())], current_wave)
				var tp_new: Vector2 = towers[0]["pos"] as Vector2
				_spawn_popup(tp_new + Vector2(0.0, -32.0), "NEW TOWER!", Color("fde047"))
	elif not towers.is_empty():
		_tower_respawn_timer = 9.0

	var tower_slow: float = float(build.get("tower_spawn_slow", 0.0))
	var alive_towers: Array[Dictionary] = []
	for ti: int in range(towers.size()):
		var t: Dictionary = towers[ti]
		if float(t["hp"]) <= 0.0:
			continue
		var tc_idx: int = int(t.get("chunk", 0))
		var chunk_missing: bool = not arena.chunks.has(tc_idx) or bool((arena.chunks[tc_idx] as Dictionary).get("crumbling", false))
		var too_far: bool = absf((t["pos"] as Vector2).x - player_pos.x) > 1020.0
		if chunk_missing or too_far:
			_relocate_tower_uniquely(t, ti, player_pos, arena)
		t["flash"] = maxf(0.0, float(t["flash"]) - delta)
		if float(t.get("vault_timer", 0.0)) > 0.0:
			t["vault_timer"] = maxf(0.0, float(t["vault_timer"]) - delta)
		var gs_t: Node = _gs()
		var tower_rate: float = float(gs_t.get_tower_rate_mult()) if gs_t != null else 1.0
		t["spawn_cd"] = float(t["spawn_cd"]) - delta * tower_rate * (1.0 - tower_slow)
		if float(t["spawn_cd"]) <= 0.0:
			t["spawn_cd"] = maxf(3.6, 8.8 - float(current_wave) * 0.65)
			_spawn_enemy_at((t["pos"] as Vector2) + Vector2(0.0, -8.0), build)
		alive_towers.append(t)
	towers = alive_towers

	var splat_mult: float = float(build.get("wall_splat_mult", 1.0))
	var alive_enemies: Array[Dictionary] = []
	for e: Dictionary in enemies:
		var ep: Vector2 = e["pos"] as Vector2
		var stun_t: float = float(e.get("stun_timer", 0.0))
		var vel: Vector2 = e["vel"] as Vector2
		var kind: int = int(e["kind"])

		# Primed Bomber countdown!
		if bool(e.get("primed", false)):
			e["fuse_timer"] = float(e.get("fuse_timer", 0.0)) - delta
			if float(e["fuse_timer"]) <= 0.0:
				_on_enemy_killed(e, false, "", arena, player, build)
				continue

		var out_bottom: bool = ep.y > ArenaGenerator.FALL_DEATH_Y
		var out_top: bool = ep.y < RING_OUT_TOP_Y and stun_t > 0.0
		var out_side: bool = stun_t > 0.0 and (ep.x < _camera_rect.position.x - 48.0 or ep.x > _camera_rect.end.x + 48.0)
		if (float(e["hp"]) <= 0.0 and not bool(e.get("primed", false))) or out_bottom or out_top or out_side:
			var ring_ko: bool = out_bottom or out_top or out_side
			_on_enemy_killed(e, ring_ko, "TOP K.O.!" if out_top else ("EDGE K.O.!" if out_side else "RING-OUT!"), arena, player, build)
			continue

		e["flash"] = maxf(0.0, float(e["flash"]) - delta)
		e["stun_timer"] = maxf(0.0, stun_t - delta)
		e["splat_cd"] = maxf(0.0, float(e.get("splat_cd", 0.0)) - delta)
		e["bowl_cd"] = maxf(0.0, float(e.get("bowl_cd", 0.0)) - delta)
		e["turn_cd"] = maxf(0.0, float(e.get("turn_cd", 0.0)) - delta)
		e["jump_cd"] = maxf(0.0, float(e.get("jump_cd", 0.0)) - delta)

		var dir_x: float = signf(player_pos.x - ep.x)
		if absf(player_pos.x - ep.x) > 8.0 and stun_t <= 0.0:
			if kind == EnemyKind.SHIELD_WARDEN:
				if dir_x != float(e.get("facing", 1.0)) and float(e.get("turn_cd", 0.0)) <= 0.0:
					e["facing"] = dir_x
					e["turn_cd"] = 0.65
			else:
				e["facing"] = dir_x

		var spd: float = float(e["speed"])
		var prev_pos: Vector2 = ep
		var prev_y: float = ep.y
		var half_sz: Vector2 = _enemy_half_size(kind)
		var wall_blocked: bool = false

		if stun_t > 0.0:
			vel.y = minf(380.0, vel.y + 480.0 * delta)
			ep += vel * delta
			# Brawlhalla Domino Bowling Knockback: fast launched enemies slam through nearby packs!
			if vel.length() >= 195.0 and float(e.get("bowl_cd", 0.0)) <= 0.0:
				var hit_bowls: int = 0
				for other_b: Dictionary in enemies:
					if other_b == e or float(other_b.get("hp", 0.0)) <= 0.0 or float(other_b.get("bowl_cd", 0.0)) > 0.0:
						continue
					var ob_pos: Vector2 = other_b["pos"] as Vector2
					if ob_pos.distance_squared_to(ep) <= 324.0:
						other_b["bowl_cd"] = 0.25
						e["bowl_cd"] = 0.18
						_damage_enemy(other_b, 18.0 + vel.length() * 0.045, vel * 0.62 + Vector2(0.0, -75.0), build, true, "bowling")
						other_b["stun_timer"] = maxf(float(other_b.get("stun_timer", 0.0)), 0.34)
						_spawn_sparks(ob_pos, Color("fde047"), 4)
						_spawn_popup(ob_pos + Vector2(0.0, -20.0), "STRIKE!", Color("fde047"))
						score_earned.emit(15)
						combat_impact.emit(3.0, 0.022)
						hit_bowls += 1
						if hit_bowls >= 2:
							break
			# Brawlhalla Ground-Bounce when slammed downward onto solid island tops!
			var floor_y: float = arena.get_floor_surface_at(ep, prev_y, false, half_sz.y)
			if not is_nan(floor_y) and vel.y > 195.0:
				ep.y = floor_y - half_sz.y
				vel.y = -vel.y * 0.56
				_spawn_sparks(ep, Color("fde047"), 5)
				_play_sfx("melee_thud", 0.95, -9.5)
			# Strictly into-wall guarded Brawlhalla Wall-Splat!
			var wall_hit: int = arena.check_wall_hit(ep, 9.0)
			var into_wall: bool = (wall_hit == -1 and vel.x > 165.0) or (wall_hit == 1 and vel.x < -165.0)
			if into_wall and float(e.get("splat_cd", 0.0)) <= 0.0:
				ep.x += float(wall_hit) * 8.0
				vel.x = -vel.x * 0.62
				vel.y = minf(vel.y, -95.0)
				e["splat_cd"] = 0.22
				var splat_dmg: float = 20.0 * splat_mult
				e["hp"] = float(e["hp"]) - splat_dmg
				if kind == EnemyKind.BOMBER_SPLIT and float(e["hp"]) <= 0.0 and not bool(e.get("primed", false)):
					e["hp"] = 1.0
					e["primed"] = true
					e["fuse_timer"] = 0.40
					_spawn_popup(ep + Vector2(0.0, -28.0), "PRIMED!!", Color("fb923c"))
				e["flash"] = 0.14
				_spawn_sparks(ep, Color("fb923c"), 6)
				_spawn_popup(ep + Vector2(0.0, -18.0), "WALL SPLAT +8!", Color("fb923c"))
				_play_sfx("chain_boom", 1.15, -7.0)
				bonus_egp_earned.emit(8)
				score_earned.emit(20)
				combat_impact.emit(3.6, 0.032)
			var res_s: Dictionary = arena.resolve_solid_island_collision(ep, half_sz, prev_pos)
			ep = res_s["pos"] as Vector2
			if bool(res_s["hit_floor"]) and vel.y > 0.0:
				if vel.y <= 195.0:
					vel.y = 0.0
					vel.x *= 0.85
			if int(res_s["hit_wall"]) != 0:
				vel.x = -vel.x * 0.35
			if bool(res_s["hit_ceil"]) and vel.y < 0.0:
				vel.y = 0.0
			e["grounded"] = bool(res_s["hit_floor"])
		elif kind == EnemyKind.SNIPER_DRONE or kind == EnemyKind.SKY_ARCHER:
			var is_arch: bool = (kind == EnemyKind.SKY_ARCHER)
			var hover_y: float = minf(player_pos.y - (88.0 if is_arch else 74.0), 210.0 if is_arch else 305.0)
			var hover_target := Vector2(player_pos.x - dir_x * (185.0 if is_arch else 165.0), hover_y)
			vel = vel.lerp((hover_target - ep).normalized() * spd * 0.78, delta * 3.0)
			var wu: float = float(e.get("windup_timer", 0.0))
			if wu > 0.0:
				wu -= delta
				e["windup_timer"] = wu
				vel *= 0.65
				if wu > 0.22:
					e["aim_dir"] = (player_pos - ep).normalized()
				if wu <= 0.0:
					var shot_dir: Vector2 = e.get("aim_dir", (player_pos - ep).normalized()) as Vector2
					if is_arch:
						var volley: int = 3 if int(e.get("alt_tier", 0)) >= 2 else (2 if int(e.get("alt_tier", 0)) >= 1 else 1)
						for ai: int in range(volley):
							var ang_off: float = (float(ai) - float(volley - 1) * 0.5) * 0.14
							enemy_projectiles.append({"pos": ep, "vel": shot_dir.rotated(ang_off) * 285.0, "dmg": 16.0 + float(current_wave) * 1.4 + float(e.get("alt_tier", 0)) * 4.0, "life": 2.2, "arrow": true})
						e["attack_cd"] = maxf(1.55, 2.8 - float(e.get("alt_tier", 0)) * 0.35)
						_play_sfx("arrow_shot", 1.0, -9.0)
					else:
						enemy_projectiles.append({"pos": ep, "vel": shot_dir * 245.0, "dmg": 15.0 + float(current_wave) * 1.2, "life": 2.1})
						e["attack_cd"] = maxf(1.45, 3.1 - float(current_wave) * 0.22)
						_play_sfx("shoot", 0.72, -11.0)
			else:
				e["attack_cd"] = float(e.get("attack_cd", 2.2)) - delta
				if float(e["attack_cd"]) <= 0.0 and ep.distance_to(player_pos) <= (380.0 if is_arch else 320.0):
					e["windup_timer"] = 0.80 if is_arch else 0.85
					e["aim_dir"] = (player_pos - ep).normalized()
			ep += vel * delta
			var res_d: Dictionary = arena.resolve_solid_island_collision(ep, half_sz, prev_pos)
			ep = res_d["pos"] as Vector2
			if int(res_d["hit_wall"]) != 0 or bool(res_d["hit_ceil"]) or bool(res_d["hit_floor"]) or arena.is_under_solid_island(ep):
				vel.y = minf(vel.y, -140.0)
		elif kind == EnemyKind.BRUTE_ELITE:
			var b_wu: float = float(e.get("windup_timer", 0.0))
			if b_wu > 0.0:
				b_wu -= delta
				e["windup_timer"] = b_wu
				vel.x *= 0.75
				vel.y = minf(280.0, vel.y + 420.0 * delta)
				if b_wu <= 0.0:
					particles.append({"kind": "ring", "pos": ep, "radius": 58.0, "col": Color("ff2e63"), "life": 0.28, "max_life": 0.28})
					combat_impact.emit(3.4, 0.024)
					_play_sfx("explosion", 0.78, -8.0)
					if ep.distance_to(player_pos) <= 58.0:
						player_hit_landed.emit(minf(34.0, 22.0 + float(current_wave) * 1.5), (player_pos - ep).normalized())
					e["attack_cd"] = 2.2
			else:
				vel.x = move_toward(vel.x, dir_x * spd, 320.0 * delta)
				vel.y = minf(280.0, vel.y + 420.0 * delta)
				if bool(e.get("grounded", false)) and float(e.get("jump_cd", 0.0)) <= 0.0:
					if dir_x != 0.0 and arena.has_wall_ahead(ep, dir_x, 18.0, half_sz):
						vel.y = -315.0
						vel.x = dir_x * maxf(spd, 115.0)
						e["jump_cd"] = 0.72
						e["grounded"] = false
					elif dir_x != 0.0 and absf(player_pos.x - ep.x) > 34.0 and not arena.has_ground_ahead(ep, dir_x, 16.0, half_sz.y):
						vel.y = -275.0
						vel.x = dir_x * maxf(spd * 1.25, 135.0)
						e["jump_cd"] = 0.85
						e["grounded"] = false
					elif player_pos.y < ep.y - 54.0 and absf(player_pos.x - ep.x) < 150.0:
						vel.y = -305.0
						e["jump_cd"] = 1.05
						e["grounded"] = false
				e["attack_cd"] = float(e.get("attack_cd", 2.0)) - delta
				if float(e["attack_cd"]) <= 0.0 and absf(player_pos.x - ep.x) <= 68.0 and absf(player_pos.y - ep.y) <= 44.0:
					e["windup_timer"] = 0.65
					_spawn_popup(ep + Vector2(0.0, -24.0), "SLAM!", Color("ff3b5c"))
			ep += vel * delta
			var use_ledges_b: bool = player_pos.y <= ep.y + 28.0
			var b_floor: float = arena.get_floor_surface_at(ep, prev_y, use_ledges_b, half_sz.y)
			var b_landed: bool = false
			if not is_nan(b_floor) and vel.y >= 0.0:
				ep.y = b_floor - half_sz.y
				vel.y = 0.0
				b_landed = true
			var res_b: Dictionary = arena.resolve_solid_island_collision(ep, half_sz, prev_pos)
			ep = res_b["pos"] as Vector2
			if bool(res_b["hit_floor"]) and vel.y >= 0.0:
				vel.y = 0.0
				b_landed = true
			if bool(res_b["hit_ceil"]) and vel.y < 0.0:
				vel.y = 0.0
				vel.x = dir_x * maxf(spd * 1.15, 95.0)
			if int(res_b["hit_wall"]) != 0:
				wall_blocked = true
				if b_landed and float(e.get("jump_cd", 0.0)) <= 0.0 and float(e.get("windup_timer", 0.0)) <= 0.0:
					vel.y = -315.0
					vel.x = dir_x * maxf(spd, 115.0)
					e["jump_cd"] = 0.72
					b_landed = false
				else:
					vel.x = 0.0
			e["grounded"] = b_landed
		else:
			vel.x = move_toward(vel.x, dir_x * spd, 380.0 * delta)
			vel.y = minf(280.0, vel.y + 420.0 * delta)
			if bool(e.get("grounded", false)) and float(e.get("jump_cd", 0.0)) <= 0.0:
				if dir_x != 0.0 and arena.has_wall_ahead(ep, dir_x, 18.0, half_sz):
					vel.y = -315.0
					vel.x = dir_x * maxf(spd, 115.0)
					e["jump_cd"] = 0.72
					e["grounded"] = false
				elif dir_x != 0.0 and absf(player_pos.x - ep.x) > 34.0 and not arena.has_ground_ahead(ep, dir_x, 16.0, half_sz.y):
					vel.y = -275.0
					vel.x = dir_x * maxf(spd * 1.25, 135.0)
					e["jump_cd"] = 0.85
					e["grounded"] = false
				elif player_pos.y < ep.y - 54.0 and absf(player_pos.x - ep.x) < 150.0:
					vel.y = -305.0
					e["jump_cd"] = 1.05
					e["grounded"] = false
			if kind == EnemyKind.LEAPER:
				e["hop_cd"] = float(e["hop_cd"]) - delta
				if float(e["hop_cd"]) <= 0.0:
					e["hop_cd"] = randf_range(1.1, 1.8)
					vel.y = -235.0
					vel.x = dir_x * spd * 1.35
					e["grounded"] = false
			elif kind == EnemyKind.BOMBER_SPLIT and not bool(e.get("primed", false)) and ep.distance_squared_to(player_pos) <= 1600.0:
				e["primed"] = true
				e["fuse_timer"] = 0.45
				var b_cue2: String = "BOMB!" if _learned_bomber_fuse else "BLAST! DASH"
				_learned_bomber_fuse = true
				_spawn_popup(ep + Vector2(0.0, -20.0), b_cue2, Color("fb923c"))
			ep += vel * delta
			var use_ledges_g: bool = player_pos.y <= ep.y + 28.0
			var isl_floor: float = arena.get_floor_surface_at(ep, prev_y, use_ledges_g, half_sz.y)
			var g_landed: bool = false
			if not is_nan(isl_floor) and vel.y >= 0.0:
				ep.y = isl_floor - half_sz.y
				vel.y = -68.0 if kind == EnemyKind.SWARMER else 0.0
				g_landed = true
			var res_g: Dictionary = arena.resolve_solid_island_collision(ep, half_sz, prev_pos)
			ep = res_g["pos"] as Vector2
			if bool(res_g["hit_floor"]) and vel.y >= 0.0:
				vel.y = -68.0 if kind == EnemyKind.SWARMER else 0.0
				g_landed = true
			if bool(res_g["hit_ceil"]) and vel.y < 0.0:
				vel.y = 0.0
				vel.x = dir_x * maxf(spd * 1.15, 95.0)
			if int(res_g["hit_wall"]) != 0:
				wall_blocked = true
				if g_landed and float(e.get("jump_cd", 0.0)) <= 0.0:
					vel.y = -315.0
					vel.x = dir_x * maxf(spd, 115.0)
					e["jump_cd"] = 0.72
					g_landed = false
				else:
					vel.x = 0.0
			e["grounded"] = g_landed

		if stun_t <= 0.0 and kind != EnemyKind.SNIPER_DRONE:
			var sep_x: float = 0.0
			for o_e: Dictionary in enemies:
				if o_e == e or float(o_e.get("hp", 0.0)) <= 0.0 or float(o_e.get("stun_timer", 0.0)) > 0.0:
					continue
				var o_p: Vector2 = o_e["pos"] as Vector2
				if absf(ep.y - o_p.y) <= 14.0 and absf(ep.x - o_p.x) < 18.0:
					var dx: float = ep.x - o_p.x
					sep_x += (1.0 if dx >= 0.0 else -1.0) * (18.0 - absf(dx)) * 3.0
			ep.x += clampf(sep_x, -48.0, 48.0) * delta
			var res_sep: Dictionary = arena.resolve_solid_island_collision(ep, half_sz, prev_pos)
			ep = res_sep["pos"] as Vector2
			if int(res_sep["hit_wall"]) != 0:
				wall_blocked = true

			# Stuck failsafe: vault at 0.40s, recover to nearest safe island top at 1.50s
			if float(e.get("windup_timer", 0.0)) <= 0.0 and absf(player_pos.x - ep.x) > 30.0:
				var st_t: float = float(e.get("stuck_timer", 0.0))
				if absf(ep.x - prev_pos.x) < 6.0 * delta and (wall_blocked or arena.is_under_solid_island(ep)):
					st_t += delta
				else:
					st_t = maxf(0.0, st_t - delta * 2.0)
				if st_t >= 1.50:
					ep = arena.get_nearest_safe_spawn(ep.x)
					vel = Vector2.ZERO
					st_t = 0.0
					_spawn_sparks(ep, Color("22d3ee"), 4)
				elif st_t >= 0.40 and float(e.get("jump_cd", 0.0)) <= 0.0:
					vel.y = -325.0
					vel.x = dir_x * 135.0
					e["jump_cd"] = 0.65
					e["grounded"] = false
				e["stuck_timer"] = st_t

		e["pos"] = ep
		e["vel"] = vel

		if stun_t <= 0.0 and not bool(e.get("primed", false)) and ep.distance_to(player_pos) <= (17.0 if kind == EnemyKind.BRUTE_ELITE else 14.0):
			var base_touch: float = 18.0 if kind == EnemyKind.BRUTE_ELITE else 13.0
			var contact_dmg: float = minf(32.0, base_touch + float(current_wave) * 1.4)
			player_hit_landed.emit(contact_dmg, (player_pos - ep).normalized())
		alive_enemies.append(e)
	enemies = alive_enemies

	# Enemy Sniper Darts
	var next_ep: Array[Dictionary] = []
	for ep_item: Dictionary in enemy_projectiles:
		ep_item["life"] = float(ep_item["life"]) - delta
		var p_pos: Vector2 = (ep_item["pos"] as Vector2) + (ep_item["vel"] as Vector2) * delta
		ep_item["pos"] = p_pos
		if float(ep_item["life"]) <= 0.0:
			continue
		if p_pos.distance_to(player_pos) <= 10.5:
			player_hit_landed.emit(float(ep_item["dmg"]), (ep_item["vel"] as Vector2).normalized())
			_spawn_sparks(p_pos, Color("ff2e63"), 5)
			continue
		next_ep.append(ep_item)
	enemy_projectiles = next_ep

	# Player Evolving Bolts (hit_ids tracking + solid island & cliff bounce!)
	var next_proj: Array[Dictionary] = []
	for p: Dictionary in player_projectiles:
		p["life"] = float(p["life"]) - delta
		p["bounce_cd"] = maxf(0.0, float(p.get("bounce_cd", 0.0)) - delta)
		var prev_p: Vector2 = p["pos"] as Vector2
		var vel_p: Vector2 = p["vel"] as Vector2
		var pos: Vector2 = prev_p + vel_p * delta
		p["pos"] = pos
		if float(p["life"]) <= 0.0:
			continue

		if int(p.get("ricochet", 0)) > 0 and float(p.get("bounce_cd", 0.0)) <= 0.0:
			var isl_top: float = arena.get_floor_surface_at(pos, prev_p.y)
			var wh: int = arena.check_wall_hit(pos, 4.0)
			if not is_nan(isl_top) and vel_p.y > 0.0:
				pos.y = isl_top - 2.0
				vel_p.y = -vel_p.y
				p["pos"] = pos
				p["vel"] = vel_p
				p["dmg"] = float(p["dmg"]) * float(build.get("ricochet_dmg_mult", 1.0))
				p["ricochet"] = int(p["ricochet"]) - 1
				p["bounce_cd"] = 0.06
				_spawn_sparks(pos, Color("22d3ee"), 2)
			elif (wh == -1 and vel_p.x > 0.0) or (wh == 1 and vel_p.x < 0.0):
				vel_p.x = -vel_p.x
				p["vel"] = vel_p
				p["dmg"] = float(p["dmg"]) * float(build.get("ricochet_dmg_mult", 1.0))
				p["ricochet"] = int(p["ricochet"]) - 1
				p["bounce_cd"] = 0.06
				_spawn_sparks(pos, Color("22d3ee"), 2)

		var hit_ids: Array = p.get("hit_ids", []) as Array
		var consumed: bool = false
		for e: Dictionary in enemies:
			var e_uid: int = int(e.get("uid", -1))
			if e_uid >= 0 and hit_ids.has(e_uid):
				continue
			if (e["pos"] as Vector2).distance_squared_to(pos) <= 210.25:
				hit_ids.append(e_uid)
				_damage_enemy(e, float(p["dmg"]), vel_p.normalized() * 88.0, build, bool(p.get("armor_pierce", false)), "shot")
				if bool(p.get("hyper_splash", false)):
					_append_particle({"kind": "ring", "pos": pos, "radius": 28.0, "col": Color("c084fc"), "life": 0.16, "max_life": 0.16})
					var splash_hits: int = 0
					for eo: Dictionary in enemies:
						if eo != e and (eo["pos"] as Vector2).distance_squared_to(pos) <= 900.0:
							_damage_enemy(eo, float(p["dmg"]) * 0.35, vel_p.normalized() * 40.0, build, true, "splash", true)
							splash_hits += 1
							if splash_hits >= 3:
								break
				p["pierce"] = int(p["pierce"]) - 1
				if int(p["pierce"]) <= 0:
					consumed = true
					break
		if not consumed:
			for t: Dictionary in towers:
				var t_uid: int = int(t.get("uid", -1))
				if t_uid >= 0 and hit_ids.has(t_uid):
					continue
				if (t["pos"] as Vector2).distance_to(pos) <= 19.0:
					hit_ids.append(t_uid)
					_damage_tower(t, float(p["dmg"]) * float(build.get("tower_damage_mult", 1.0)), arena, player, build)
					p["pierce"] = int(p["pierce"]) - 1
					if int(p["pierce"]) <= 0:
						consumed = true
						break
		if not consumed and boss != null and boss.active:
			if boss.get_core_world_pos().distance_to(pos) <= 28.0:
				boss_hit_landed.emit(float(p["dmg"]))
				_spawn_sparks(pos, Color("ffffff"), 3)
				consumed = true
		if not consumed:
			next_proj.append(p)
	player_projectiles = next_proj

	var next_bombs: Array[Dictionary] = []
	for b: Dictionary in bombs:
		b["fuse"] = float(b["fuse"]) - delta
		var vel_b: Vector2 = b["vel"] as Vector2
		vel_b.y += 520.0 * delta
		b["vel"] = vel_b
		var prev_b: Vector2 = b["pos"] as Vector2
		var pos_b: Vector2 = prev_b + vel_b * delta
		b["pos"] = pos_b
		var hit_floor: bool = not is_nan(arena.get_floor_surface_at(pos_b, prev_b.y)) and vel_b.y > 0.0
		var hit_target: bool = false
		if not hit_floor:
			for be: Dictionary in enemies:
				if (be["pos"] as Vector2).distance_to(pos_b) <= 16.0:
					hit_target = true
					break
			if not hit_target:
				for bt: Dictionary in towers:
					if (bt["pos"] as Vector2).distance_to(pos_b) <= 22.0:
						hit_target = true
						break
		if float(b["fuse"]) <= 0.0 or hit_floor or hit_target:
			_play_sfx("explosion", randf_range(0.92, 1.08), -5.0)
			apply_melee_hit(pos_b, float(b["radius"]), Vector2.UP, float(b["dmg"]), 240.0, arena, player, boss, build, "bomb")
			_append_particle({"kind": "ring", "pos": pos_b, "radius": float(b["radius"]), "col": Color("fde047"), "life": 0.28, "max_life": 0.28})
		else:
			next_bombs.append(b)
	bombs = next_bombs

	var mag_rad: float = float(build.get("magnet_radius", 110.0))
	var mag_rad2: float = mag_rad * mag_rad
	var next_orbs: Array[Dictionary] = []
	for o: Dictionary in orbs:
		o["life"] = float(o["life"]) - delta
		if float(o["life"]) <= 0.0:
			continue
		var op: Vector2 = o["pos"] as Vector2
		var d2: float = op.distance_squared_to(player_pos)
		if d2 <= 256.0 and player.can_accept_orb():
			player.collect_staged_orb(int(o["val"]))
			continue
		var is_burst: bool = bool(o.get("magnet_burst", false))
		if (d2 <= mag_rad2 or is_burst) and player.can_accept_orb():
			op = op.move_toward(player_pos, (460.0 if is_burst else 310.0) * delta)
		else:
			op.y += sin(float(_step_frame) * 0.5 + float(o["seed"])) * 6.0 * delta
		o["pos"] = op
		next_orbs.append(o)
	orbs = next_orbs

	if boss != null and boss.active:
		var boss_dmg: float = minf(32.0, 18.0 + float(current_wave) * 1.1)
		for h: Dictionary in boss.active_hazards:
			var hp_pos: Vector2 = h["pos"] as Vector2
			if str(h.get("kind", "orb")) == "orb":
				if hp_pos.distance_to(player_pos) <= float(h.get("radius", 6.0)) + 6.0:
					player_hit_landed.emit(boss_dmg, (player_pos - hp_pos).normalized())
			else:
				var hw: float = float(h.get("half_w", 10.0))
				var hh: float = float(h.get("half_h", 140.0))
				if float(h.get("age", 0.0)) >= 0.08 and absf(player_pos.x - hp_pos.x) <= hw + 5.0 and absf(player_pos.y - hp_pos.y) <= hh:
					player_hit_landed.emit(boss_dmg, Vector2(signf(player_pos.x - hp_pos.x), -0.4))

	var next_part: Array[Dictionary] = []
	for pt: Dictionary in particles:
		pt["life"] = float(pt["life"]) - delta
		if pt.has("vel"):
			pt["pos"] = (pt["pos"] as Vector2) + (pt["vel"] as Vector2) * delta
		if float(pt["life"]) > 0.0:
			next_part.append(pt)
	particles = next_part

	var next_beams: Array[Dictionary] = []
	for kb_item: Dictionary in ko_beams:
		kb_item["life"] = float(kb_item["life"]) - delta
		if float(kb_item["life"]) > 0.0:
			next_beams.append(kb_item)
	ko_beams = next_beams

	var next_pop: Array[Dictionary] = []
	for pp: Dictionary in popups:
		pp["life"] = float(pp["life"]) - delta
		pp["pos"] = (pp["pos"] as Vector2) + Vector2(0.0, -24.0) * delta
		if float(pp["life"]) > 0.0:
			next_pop.append(pp)
	popups = next_pop

	_step_accum += delta
	if _step_accum >= (1.0 / STEP_FPS):
		_step_accum = fmod(_step_accum, 1.0 / STEP_FPS)
		_step_frame += 1
	queue_redraw()


func _on_enemy_killed(e: Dictionary, ring_out: bool, ko_label: String, _arena: ArenaGenerator, player: ArcadePlayer, build: Dictionary) -> void:
	var pos: Vector2 = e["pos"] as Vector2
	var kind: int = int(e.get("kind", EnemyKind.SWARMER))
	var is_elite: bool = bool(e.get("is_elite", false))

	wave_kills += 1
	_streak_kills += 1
	_streak_timer = 4.5
	_multi_kill_count += 1
	_multi_kill_timer = 0.85
	enemy_killed_siphon.emit(2 if (is_elite or int(build.get("corrupted_vamp", 0)) > 0) else 1)

	if int(build.get("corrupted_explode_ko", 0)) > 0 and not bool(e.get("corr_blasted", false)):
		e["corr_blasted"] = true
		_append_particle({"kind": "ring", "pos": pos, "radius": 58.0, "col": Color("f472b6"), "life": 0.24, "max_life": 0.24})
		for other_c: Dictionary in enemies:
			if other_c != e and (other_c["pos"] as Vector2).distance_squared_to(pos) <= 3364.0:
				other_c["corr_blasted"] = true
				_damage_enemy(other_c, 22.0 + float(current_wave) * 3.0, ((other_c["pos"] as Vector2) - pos).normalized() * 140.0, build, true, "explosion", true)

	# Bomber Split explosion hits BOTH enemies & evadable player cleanly!
	if kind == EnemyKind.BOMBER_SPLIT and not bool(e.get("bomb_triggered", false)):
		e["bomb_triggered"] = true
		_append_particle({"kind": "ring", "pos": pos, "radius": 62.0, "col": Color("f97316"), "life": 0.28, "max_life": 0.28})
		_play_sfx("explosion", 1.15, -7.0)
		for other: Dictionary in enemies:
			if other != e and (other["pos"] as Vector2).distance_squared_to(pos) <= 4624.0:
				_damage_enemy(other, 26.0 + float(current_wave) * 4.0, ((other["pos"] as Vector2) - pos).normalized() * 190.0, build, true, "explosion", true)
		if player != null and pos.distance_to(player.global_position) <= 54.0:
			player_hit_landed.emit(minf(34.0, 20.0 + float(current_wave) * 1.6), (player.global_position - pos).normalized())

	var mult: float = float(build.get("orb_value_mult", 1.0)) * (1.45 if ring_out else 1.0)
	var orb_val: int = int(round(13.0 * mult))
	var fever_on: bool = _streak_kills >= 10
	var drop_count: int = 3 if (is_elite or kind == EnemyKind.BRUTE_ELITE) else 1
	for oi: int in range(drop_count):
		_append_orb({
			"pos": Vector2(clampf(pos.x + float(oi - 1) * 14.0, _camera_rect.position.x + 24.0, _camera_rect.end.x - 24.0), clampf(pos.y, 110.0, GROUND_CLAMP_Y - 12.0)),
			"val": orb_val + (3 if fever_on else 0),
			"tier": 2 if (ring_out or is_elite or fever_on) else 1,
			"life": 22.0,
			"seed": randf() * 10.0,
		})
	if is_elite or kind == EnemyKind.BRUTE_ELITE:
		trigger_magnet_burst(pos, 460.0)
	score_earned.emit(55 if (is_elite or kind == EnemyKind.BRUTE_ELITE) else (35 if ring_out else 20))

	if ring_out:
		var clamped_pos := Vector2(clampf(pos.x, _camera_rect.position.x + 28.0, _camera_rect.end.x - 28.0), clampf(pos.y, _camera_rect.position.y + 24.0, _camera_rect.end.y - 24.0))
		ko_beams.append({"pos": clamped_pos, "dir": (Vector2(pos.x, 240.0) - clamped_pos).normalized(), "col": Color("fde047"), "life": 0.40, "max_life": 0.40})
		_spawn_popup(clamped_pos + Vector2(0.0, -14.0), ko_label, Color("fde047"), false)
		_play_sfx("chain_boom", 0.92 + minf(0.4, float(_multi_kill_count) * 0.08), -6.0)
		combat_impact.emit(5.2, 0.046)
	else:
		_spawn_sparks(pos, Color("ff3b5c"), 5)
		_play_sfx("melee_hit_heavy", 0.88 + minf(0.32, float(_multi_kill_count) * 0.06), -5.0)

	var multi_bonus: int = 0
	var multi_score: int = 0
	var multi_txt: String = ""
	var multi_col: Color = Color("22d3ee")
	if _multi_kill_count == 2:
		multi_bonus = 8
		multi_score = 15
		multi_txt = "DOUBLE K.O. +8!"
	elif _multi_kill_count == 3:
		multi_bonus = 16
		multi_score = 30
		multi_txt = "TRIPLE K.O. +16!"
		multi_col = Color("fbbf24")
	elif _multi_kill_count == 4:
		multi_bonus = 28
		multi_score = 50
		multi_txt = "QUAD K.O. +28!"
		multi_col = Color("ff2e63")
	elif _multi_kill_count >= 8 and _multi_kill_count % 4 == 0:
		multi_bonus = 30
		multi_score = 50
		multi_txt = "MEGA K.O. x%d +30!" % _multi_kill_count
		multi_col = Color("ff2e63")
	if multi_bonus > 0:
		bonus_egp_earned.emit(multi_bonus)
		score_earned.emit(multi_score)
		_spawn_popup(pos + Vector2(0.0, -28.0), multi_txt, multi_col, true)
		var notes: int = mini(3, _multi_kill_count - 1)
		for ni: int in range(notes):
			_play_sfx("coin_pickup", 0.95 + float(ni) * 0.12, -8.0, float(ni) * 0.055)


func _spawn_sparks(pos: Vector2, col: Color, count: int) -> void:
	var room: int = MAX_PARTICLES - particles.size()
	if room <= 0:
		return
	for i: int in range(mini(count, room)):
		particles.append({
			"kind": "spark",
			"pos": pos,
			"vel": Vector2.from_angle(randf() * TAU) * randf_range(50.0, 145.0),
			"col": col,
			"life": randf_range(0.14, 0.30),
		})


func _spawn_popup(pos: Vector2, text_val: String, col: Color, is_ko: bool = false) -> void:
	if is_ko:
		var filtered: Array[Dictionary] = []
		for pp: Dictionary in popups:
			if not bool(pp.get("is_ko", false)):
				filtered.append(pp)
		popups = filtered
	elif text_val.is_valid_int():
		var add_val: int = int(text_val)
		for pp: Dictionary in popups:
			if bool(pp.get("is_num", false)) and float(pp["life"]) > 0.22 and (pp["pos"] as Vector2).distance_to(pos) <= 26.0:
				var next_v: int = int(pp.get("num_val", 0)) + add_val
				pp["num_val"] = next_v
				pp["text"] = str(next_v)
				pp["life"] = 0.45
				pp["pos"] = (pp["pos"] as Vector2) + Vector2(0.0, -3.0)
				return

	while popups.size() >= 6:
		var evicted: bool = false
		for i: int in range(popups.size()):
			if not bool(popups[i].get("is_ko", false)):
				popups.remove_at(i)
				evicted = true
				break
		if not evicted:
			popups.remove_at(0)

	var is_important: bool = is_ko or "CRIT" in text_val or "BANK" in text_val or "SPLAT" in text_val or "GUARD" in text_val or "PUNCH" in text_val or "BLAST" in text_val
	var adj_pos: Vector2 = pos
	for _tries: int in range(4):
		var collided: bool = false
		for ex: Dictionary in popups:
			var ep: Vector2 = ex["pos"] as Vector2
			if absf(ep.x - adj_pos.x) <= 52.0 and absf(ep.y - adj_pos.y) <= 13.0:
				adj_pos.y -= 15.0
				collided = true
				break
		if not collided:
			break
	popups.append({
		"pos": adj_pos,
		"text": text_val,
		"col": col,
		"life": 0.78 if is_important else 0.45,
		"is_ko": is_ko,
		"is_num": text_val.is_valid_int(),
		"num_val": int(text_val) if text_val.is_valid_int() else 0,
	})


func _draw() -> void:
	var draw_bounds: Rect2 = _camera_rect.grow(96.0)
	for kb_item: Dictionary in ko_beams:
		var kpos: Vector2 = kb_item["pos"] as Vector2
		var kdir: Vector2 = kb_item["dir"] as Vector2
		var alpha: float = clampf(float(kb_item["life"]) / maxf(0.01, float(kb_item["max_life"])), 0.0, 1.0)
		draw_line(kpos, kpos + kdir * 165.0, Color(0.99, 0.88, 0.28, alpha * 0.85), 24.0 * alpha)
		draw_line(kpos, kpos + kdir * 185.0, Color(1.0, 1.0, 1.0, alpha), 8.0 * alpha)
		draw_circle(kpos, 18.0 * alpha, Color(1.0, 1.0, 1.0, alpha))

	for t: Dictionary in towers:
		var p: Vector2 = t["pos"] as Vector2
		if not draw_bounds.has_point(p):
			continue
		var kind: int = int(t["color_kind"])
		var fw: bool = float(t["flash"]) > 0.0
		var main_col: Color = Color("ffffff") if fw else (Color("fde047") if kind == TowerColor.GOLD_JACKPOT else (Color("fb7185") if kind == TowerColor.CRIMSON_SPAWN else Color("38bdf8")))
		draw_line(p + Vector2(0.0, -32.0), p + Vector2(0.0, -90.0), Color(main_col.r, main_col.g, main_col.b, 0.26), 1.5)
		var pts := PackedVector2Array([
			p + Vector2(-11.0, 22.0),
			p + Vector2(-13.0, -6.0),
			p + Vector2(0.0, -24.0),
			p + Vector2(13.0, -6.0),
			p + Vector2(11.0, 22.0),
		])
		draw_colored_polygon(pts, Color("111827"))
		draw_polyline(pts, main_col, 2.2, true)
		draw_line(p + Vector2(0.0, -18.0), p + Vector2(0.0, 14.0), Color("ffffff"), 2.0)
		var diamond := PackedVector2Array([p + Vector2(0, -35), p + Vector2(5, -30), p + Vector2(0, -25), p + Vector2(-5, -30)])
		draw_colored_polygon(diamond, main_col)

		var ratio: float = clampf(float(t["hp"]) / maxf(1.0, float(t["max_hp"])), 0.0, 1.0)
		draw_rect(Rect2(p.x - 15.0, p.y - 42.0, 30.0, 4.0), Color("050507"))
		draw_rect(Rect2(p.x - 15.0, p.y - 42.0, 30.0 * ratio, 4.0), main_col)
		var v_rem: float = float(t.get("vault_timer", 0.0))
		if v_rem > 0.0:
			var v_ratio: float = clampf(v_rem / maxf(1.0, float(t.get("vault_max", 18.0))), 0.0, 1.0)
			draw_arc(p + Vector2(0.0, -30.0), 11.0, -PI * 0.5, -PI * 0.5 + TAU * v_ratio, 14, Color("fde047"), 1.6)

	for o: Dictionary in orbs:
		var op: Vector2 = o["pos"] as Vector2
		if not draw_bounds.has_point(op):
			continue
		var t2: bool = int(o["tier"]) >= 2
		var r: float = 5.5 if t2 else 4.2
		var pts := PackedVector2Array([op + Vector2(0, -r), op + Vector2(r, 0), op + Vector2(0, r), op + Vector2(-r, 0)])
		draw_colored_polygon(pts, Color("fde047"))
		draw_circle(op, 1.8, Color("ffffff"))

	for e: Dictionary in enemies:
		var ep: Vector2 = e["pos"] as Vector2
		if not draw_bounds.has_point(ep):
			continue
		var fw: bool = float(e["flash"]) > 0.0
		var kind: int = int(e["kind"])
		var is_elite: bool = bool(e.get("is_elite", false))
		var e_face: float = float(e.get("facing", 1.0))
		var stun_t: float = float(e.get("stun_timer", 0.0))
		var wu: float = float(e.get("windup_timer", 0.0))
		var fill_c: Color = Color("ffffff") if fw else Color("991b1b")
		var rim_c: Color = Color("fde047") if is_elite and not fw else (Color("ffffff") if fw else Color("ff3b5c"))

		match kind:
			EnemyKind.SWARMER:
				var s_poly := PackedVector2Array([ep + Vector2(0, -7), ep + Vector2(8, 1), ep + Vector2(5, 7), ep + Vector2(-5, 7), ep + Vector2(-8, 1)])
				draw_colored_polygon(s_poly, fill_c)
				draw_polyline(s_poly, rim_c, 1.8, true)
				draw_rect(Rect2(ep.x - 3.0, ep.y - 2.0, 2.0, 2.0), Color("ffffff"))
				draw_rect(Rect2(ep.x + 1.0, ep.y - 2.0, 2.0, 2.0), Color("ffffff"))
			EnemyKind.LEAPER:
				var flap: float = -4.0 if (_step_frame % 2 == 0) else 2.0
				draw_line(ep + Vector2(-4, -2), ep + Vector2(-12, -6 + flap), Color("fb7185") if not fw else fill_c, 2.0)
				draw_line(ep + Vector2(4, -2), ep + Vector2(12, -6 + flap), Color("fb7185") if not fw else fill_c, 2.0)
				draw_circle(ep, 6.5, Color("be185d") if not fw else fill_c)
				draw_arc(ep, 6.5, 0.0, TAU, 10, rim_c, 1.8)
				draw_rect(Rect2(ep.x - 2.5, ep.y - 2.0, 5.0, 2.0), Color("ffffff"))
			EnemyKind.SHIELD_WARDEN:
				draw_rect(Rect2(ep.x - 7.0, ep.y - 8.0, 14.0, 16.0), Color("6366f1") if not fw else fill_c)
				draw_rect(Rect2(ep.x - 7.0, ep.y - 8.0, 14.0, 16.0), rim_c, false, 1.8)
				if stun_t <= 0.0:
					var base_ang: float = 0.0 if e_face >= 0.0 else PI
					draw_arc(ep + Vector2(e_face * 4.5, 0.0), 11.0, base_ang - 1.1, base_ang + 1.1, 10, Color("38bdf8"), 3.2)
					draw_arc(ep + Vector2(e_face * 5.0, 0.0), 11.5, base_ang - 0.9, base_ang + 0.9, 8, Color("ffffff"), 1.3)
				draw_rect(Rect2(ep.x + e_face * 1.5 - 1.5, ep.y - 4.0, 3.0, 2.5), Color("ffffff"))
			EnemyKind.SKY_ARCHER:
				if wu > 0.0:
					var a_dir: Vector2 = e.get("aim_dir", Vector2(e_face, 0.0)) as Vector2
					draw_dashed_line(ep, ep + a_dir * 310.0, Color("34d399") if wu > 0.22 else Color("ffffff"), 2.0, 6.0)
				draw_arc(ep + Vector2(e_face * 5.0, 0.0), 10.0, (-1.1 if e_face >= 0.0 else PI - 1.1), (1.1 if e_face >= 0.0 else PI + 1.1), 10, Color("34d399"), 2.4)
				draw_circle(ep, 6.5, Color("065f46") if not fw else fill_c)
				draw_circle(ep, 6.5, Color("6ee7b7") if not fw else rim_c, false, 1.8)
				draw_rect(Rect2(ep.x + (1.0 if e_face >= 0.0 else -4.0), ep.y - 2.0, 3.0, 2.0), Color("fde047"))
			EnemyKind.SNIPER_DRONE:
				if wu > 0.0:
					var aim_d: Vector2 = e.get("aim_dir", Vector2(e_face, 0.0)) as Vector2
					var sight_col := Color("ffffff") if wu <= 0.22 else Color(0.99, 0.88, 0.28, 0.72)
					draw_dashed_line(ep, ep + aim_d * 280.0, sight_col, 2.0, 6.0)
					draw_circle(ep + aim_d * 280.0, 4.0, Color("ff2e63"))
				var t_poly := PackedVector2Array([ep + Vector2(0, -8), ep + Vector2(8, 0), ep + Vector2(0, 8), ep + Vector2(-8, 0)])
				draw_colored_polygon(t_poly, Color("581c87") if not fw else fill_c)
				draw_polyline(t_poly, Color("e879f9") if not fw else rim_c, 2.0, true)
				draw_circle(ep, 3.0, Color("ffffff"))
			EnemyKind.BOMBER_SPLIT:
				var pulse_r: float = 7.5 + (2.0 if _step_frame % 2 == 0 else 0.0)
				if bool(e.get("primed", false)):
					draw_arc(ep, 54.0, 0.0, TAU, 24, Color("fb923c") if _step_frame % 2 == 0 else Color("fde047"), 1.6)
				# Distinct 8-point spiked octagon shape (zero confusion with orbs!)
				var spikes := PackedVector2Array()
				for si: int in range(8):
					var ang: float = float(si) * TAU / 8.0
					var sr: float = pulse_r + (2.5 if si % 2 == 0 else -1.5)
					spikes.append(ep + Vector2.from_angle(ang) * sr)
				draw_colored_polygon(spikes, Color("ea580c") if not fw else fill_c)
				draw_polyline(spikes, Color("050507"), 1.4, true)
				draw_line(ep + Vector2(-3, -3), ep + Vector2(3, 3), Color("ffffff"), 1.8)
				draw_line(ep + Vector2(3, -3), ep + Vector2(-3, 3), Color("ffffff"), 1.8)
			EnemyKind.BRUTE_ELITE:
				if wu > 0.0:
					draw_arc(ep, 58.0 * clampf(1.0 - wu / 0.65, 0.25, 1.0), 0.0, TAU, 22, Color("ff2e63"), 2.0)
				draw_rect(Rect2(ep.x - 10.5, ep.y - 10.5, 21.0, 21.0), Color("7f1d1d") if not fw else fill_c)
				draw_rect(Rect2(ep.x - 10.5, ep.y - 10.5, 21.0, 21.0), rim_c, false, 2.4)
				draw_line(ep + Vector2(-8, -10), ep + Vector2(-13, -17), Color("fde047"), 2.2)
				draw_line(ep + Vector2(8, -10), ep + Vector2(13, -17), Color("fde047"), 2.2)
				draw_rect(Rect2(ep.x - 5.0, ep.y - 4.0, 10.0, 3.0), Color("ffffff"))

		if is_elite:
			draw_line(ep + Vector2(-5, -14), ep + Vector2(0, -19), Color("fde047"), 1.6)
			draw_line(ep + Vector2(0, -19), ep + Vector2(5, -14), Color("fde047"), 1.6)

		var e_hp: float = float(e["hp"])
		var e_max: float = maxf(1.0, float(e["max_hp"]))
		var stag: float = float(e.get("stagger_pct", 0.0))
		if e_hp < e_max or is_elite or stag > 0.0:
			var hr: float = clampf(e_hp / e_max, 0.0, 1.0)
			var bar_col: Color = Color("f8fafc") if stag < 50.0 else (Color("fbbf24") if stag < 110.0 else Color("ff2e63"))
			draw_rect(Rect2(ep.x - 10.0, ep.y - 15.0, 20.0, 2.8), Color("050507"))
			draw_rect(Rect2(ep.x - 10.0, ep.y - 15.0, 20.0 * hr, 2.8), bar_col)

	# Floating Brawlhalla Temporary Weapon-Drop Pods
	for wp_d: Dictionary in weapon_pickups:
		var wpos: Vector2 = (wp_d["pos"] as Vector2) + Vector2(0.0, sin(float(_step_frame) * 0.45) * 4.0)
		var wcol: Color = Color("fde047") if str(wp_d["kind"]) == "rocket_lance" else (Color("34d399") if str(wp_d["kind"]) == "sky_bow" else Color("38bdf8"))
		draw_circle(wpos, 11.0, Color(wcol.r, wcol.g, wcol.b, 0.24))
		draw_rect(Rect2(wpos.x - 7.0, wpos.y - 7.0, 14.0, 14.0), Color("0b1324"))
		draw_rect(Rect2(wpos.x - 7.0, wpos.y - 7.0, 14.0, 14.0), wcol, false, 2.0)
		draw_line(wpos + Vector2(-4, 0), wpos + Vector2(4, 0), Color("ffffff"), 2.2)
		draw_line(wpos + Vector2(0, -4), wpos + Vector2(0, 4), wcol, 1.8)

	# Sniper Darts: Distinct elongated directional arrow-diamonds with dark casing!
	for ep_item: Dictionary in enemy_projectiles:
		var ep_pos: Vector2 = ep_item["pos"] as Vector2
		if not draw_bounds.has_point(ep_pos):
			continue
		var dir_e: Vector2 = (ep_item["vel"] as Vector2).normalized()
		var side_e: Vector2 = dir_e.orthogonal()
		var dart := PackedVector2Array([
			ep_pos + dir_e * 8.0,
			ep_pos + side_e * 3.8,
			ep_pos - dir_e * 5.0,
			ep_pos - side_e * 3.8,
		])
		draw_colored_polygon(dart, Color("ff2e63"))
		draw_polyline(dart, Color("050507"), 1.4, true)
		draw_line(ep_pos - dir_e * 2.5, ep_pos + dir_e * 4.5, Color("ffffff"), 1.4)

	# Player Tier 1..5 Evolving Projectiles (distinct silhouette & electric violet for T5!)
	var bolt_cols: Array[Color] = [Color("22d3ee"), Color("34d399"), Color("fde047"), Color("fb923c"), Color("c084fc")]
	for p: Dictionary in player_projectiles:
		var pos: Vector2 = p["pos"] as Vector2
		if not draw_bounds.has_point(pos):
			continue
		var vel_v: Vector2 = p["vel"] as Vector2
		var dir_p: Vector2 = vel_v.normalized() if vel_v.length_squared() > 1.0 else Vector2.RIGHT
		var p_tier: int = clampi(int(p.get("tier", 1)), 1, 5)
		var bc: Color = bolt_cols[p_tier - 1]
		match p_tier:
			1:
				draw_circle(pos, 3.8, bc)
				draw_circle(pos, 1.8, Color("ffffff"))
			2:
				draw_line(pos - dir_p * 5.0, pos + dir_p * 5.0, bc, 3.6)
				draw_line(pos - dir_p * 3.5, pos + dir_p * 4.0, Color("ffffff"), 1.6)
			3:
				draw_line(pos - dir_p * 9.0, pos + dir_p * 9.0, bc, 4.2)
				draw_line(pos - dir_p * 7.0, pos + dir_p * 7.0, Color("ffffff"), 2.0)
			4:
				var sd: Vector2 = dir_p.orthogonal()
				var dm := PackedVector2Array([pos + dir_p * 6.5, pos + sd * 4.2, pos - dir_p * 6.5, pos - sd * 4.2])
				draw_colored_polygon(dm, bc)
				draw_circle(pos, 2.0, Color("ffffff"))
			_:
				draw_circle(pos, 6.0, bc)
				draw_arc(pos, 7.8, 0.0, TAU, 12, Color("ffffff"), 1.3)
				draw_circle(pos, 2.8, Color("ffffff"))

	for b: Dictionary in bombs:
		var bp: Vector2 = b["pos"] as Vector2
		if not draw_bounds.has_point(bp):
			continue
		draw_circle(bp, 5.2, Color("f97316"))
		draw_circle(bp, 2.6, Color("ffffff"))

	for pt: Dictionary in particles:
		var pp: Vector2 = pt["pos"] as Vector2
		var col: Color = pt["col"] as Color
		var pt_kind: String = str(pt.get("kind", "spark"))
		if pt_kind != "bolt" and not draw_bounds.has_point(pp):
			continue
		if pt_kind == "ring":
			var t_norm: float = clampf(float(pt["life"]) / maxf(0.01, float(pt["max_life"])), 0.0, 1.0)
			draw_arc(pp, float(pt["radius"]) * (1.1 - t_norm * 0.6), 0.0, TAU, 16, col, 1.8)
		elif pt_kind == "bolt":
			var from_p: Vector2 = pt.get("from", pp) as Vector2
			if not draw_bounds.has_point(pp) and not draw_bounds.has_point(from_p):
				continue
			var diff: Vector2 = pp - from_p
			var mid: Vector2 = (from_p + pp) * 0.5 + (diff.normalized().orthogonal() if diff.length_squared() > 1.0 else Vector2.UP) * 5.5
			draw_line(from_p, mid, col, 2.2)
			draw_line(mid, pp, col, 2.2)
			draw_line(from_p, mid, Color("ffffff"), 1.0)
			draw_line(mid, pp, Color("ffffff"), 1.0)
		else:
			draw_rect(Rect2(pp.x - 1.5, pp.y - 1.5, 3.0, 3.0), col)

	if locked_target_valid:
		var lc: Color = Color("fde047") if locked_target_kind == "tower" else Color("ffffff")
		var b_rad: float = 13.0 + (2.0 if _step_frame % 2 == 0 else 0.0)
		var arm: float = 4.5
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				var corner := locked_target_pos + Vector2(sx * b_rad, sy * b_rad)
				draw_line(corner, corner + Vector2(-sx * arm, 0.0), lc, 1.6)
				draw_line(corner, corner + Vector2(0.0, -sy * arm), lc, 1.6)
	elif manual_aim_valid:
		draw_arc(manual_aim_pos, 6.0, 0.0, TAU, 12, Color("22d3ee"), 1.3)
		draw_line(manual_aim_pos + Vector2(-9, 0), manual_aim_pos + Vector2(-3, 0), Color("ffffff"), 1.3)
		draw_line(manual_aim_pos + Vector2(3, 0), manual_aim_pos + Vector2(9, 0), Color("ffffff"), 1.3)
		draw_line(manual_aim_pos + Vector2(0, -9), manual_aim_pos + Vector2(0, -3), Color("ffffff"), 1.3)
		draw_line(manual_aim_pos + Vector2(0, 3), manual_aim_pos + Vector2(0, 9), Color("ffffff"), 1.3)

	# Crisp viewport-clamped Damage / KO popups with dark #05070d outline
	var fnt: Font = ThemeDB.fallback_font
	for pp: Dictionary in popups:
		var p_txt: String = str(pp["text"])
		var p_col: Color = pp["col"] as Color
		var raw_p: Vector2 = pp["pos"] as Vector2
		var fsize: int = 12 if (bool(pp.get("is_ko", false)) or "CRIT" in p_txt or "BANK" in p_txt or "SPLAT" in p_txt or "VANQUISHED" in p_txt) else 10
		var tw: float = clampf(fnt.get_string_size(p_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x + 12.0, 64.0, maxf(64.0, _camera_rect.size.x - 16.0))
		var max_x: float = maxf(_camera_rect.position.x + 8.0, _camera_rect.end.x - tw - 8.0)
		var p_pos := Vector2(
			clampf(raw_p.x - tw * 0.5, _camera_rect.position.x + 8.0, max_x),
			clampf(raw_p.y, _camera_rect.position.y + 22.0, _camera_rect.end.y - 14.0)
		)
		for off: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
			draw_string(fnt, p_pos + off, p_txt, HORIZONTAL_ALIGNMENT_CENTER, tw, fsize, Color("05070d"))
		draw_string(fnt, p_pos, p_txt, HORIZONTAL_ALIGNMENT_CENTER, tw, fsize, p_col)

	for t: Dictionary in towers:
		var tp: Vector2 = t["pos"] as Vector2
		if not _camera_rect.has_point(tp):
			var cl := Vector2(
				clampf(tp.x, _camera_rect.position.x + 16.0, _camera_rect.end.x - 16.0),
				clampf(tp.y, _camera_rect.position.y + 16.0, _camera_rect.end.y - 16.0)
			)
			var dir: Vector2 = (tp - cl).normalized()
			var tip: Vector2 = cl + dir * 8.0
			var w1: Vector2 = cl - dir * 4.0 + dir.orthogonal() * 5.0
			var w2: Vector2 = cl - dir * 4.0 - dir.orthogonal() * 5.0
			draw_colored_polygon(PackedVector2Array([tip, w1, w2]), Color("fde047"))
