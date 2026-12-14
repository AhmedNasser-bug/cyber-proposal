class_name ArcadeEntities
extends Node2D
## Manages the Café Arcade active ecosystem (640x360 scale):
## - Distinct Crimson silhouettes across 4 enemy archetypes
## - Tall Gold/Cyan Crystal Towers (bank staged orbs on shatter!)
## - Golden diamond Magnetic Orbs + Cyan-White Plasma Bolts + Auto-Aim Target Lock Reticle
## - Bullet-hell FPS guardrail (<= 48 player shots) & Directional Tower Pings

signal tower_shattered(egp_banked: int, was_high_yield: bool, tower_pos: Vector2)
signal wave_cleared(wave_num: int, kills: int)
signal boss_hit_landed(damage_val: float)
signal player_hit_landed(damage_val: float, knock_dir: Vector2)
signal enemy_killed_siphon(count: int)

enum EnemyKind { SKITTER, HOPPER, TURRET, JUGGERNAUT }
enum TowerColor { CYAN_BANK, CRIMSON_SPAWN, GOLD_JACKPOT }

const STEP_FPS: float = 10.0
const GROUND_CLAMP_Y: float = 296.0

var enemies: Array[Dictionary] = []
var towers: Array[Dictionary] = []
var orbs: Array[Dictionary] = []
var player_projectiles: Array[Dictionary] = []
var bombs: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var popups: Array[Dictionary] = []

var locked_target_valid: bool = false
var locked_target_pos: Vector2 = Vector2.ZERO
var locked_target_kind: String = ""

var current_wave: int = 1
var wave_kills: int = 0
var wave_quota: int = 14
var enemies_spawned_in_wave: int = 0
var _step_accum: float = 0.0
var _step_frame: int = 0
var _wave_spawn_timer: float = 0.35
var _wave_clear_emitted: bool = false
var _streak_kills: int = 0
var _streak_timer: float = 0.0
var _camera_rect: Rect2 = Rect2(0, 0, 640, 360)


static func _gs() -> Node:
	var ml: MainLoop = Engine.get_main_loop()
	return (ml as SceneTree).root.get_node_or_null("GameState") if ml is SceneTree else null


func _play_sfx(cue: String, pitch: float = 1.0, db: float = -8.0) -> void:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var sfx: Node = (ml as SceneTree).root.get_node_or_null("SfxSynth")
		if sfx != null:
			sfx.play(cue, pitch, db)


func start_wave(wave_num: int, arena: ArenaGenerator, build: Dictionary, focus_x: float = 260.0) -> void:
	current_wave = maxi(1, wave_num)
	wave_kills = 0
	wave_quota = 10 + current_wave * 4
	enemies_spawned_in_wave = 0
	_wave_clear_emitted = false
	_wave_spawn_timer = 0.3

	# Keep 1-3 Crystal Towers near the active combat horizon (~20:1 enemy:tower pacing)
	towers.clear()
	var anchors: Array[Dictionary] = arena.get_all_tower_anchors()
	anchors.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return absf((a["pos"] as Vector2).x - focus_x) < absf((b["pos"] as Vector2).x - focus_x)
	)
	var desired_towers: int = clampi(1 + (current_wave / 3), 1, 3)
	for i: int in range(mini(desired_towers, anchors.size())):
		var a: Dictionary = anchors[i]
		var high_y: bool = bool(a.get("high_yield", false))
		var t_col: TowerColor = TowerColor.GOLD_JACKPOT if high_y else (TowerColor.CRIMSON_SPAWN if i % 2 == 1 else TowerColor.CYAN_BANK)
		var max_hp: float = (68.0 + float(current_wave) * 14.0) * (1.25 if high_y else 1.0)
		towers.append({
			"pos": (a["pos"] as Vector2) + Vector2(0.0, -22.0),
			"hp": max_hp,
			"max_hp": max_hp,
			"color_kind": t_col,
			"high_yield": high_y,
			"spawn_cd": 2.6,
			"flash": 0.0,
		})

	# Initial spread-out vanguard on nearby islands
	var spawns: Array[Vector2] = arena.get_all_enemy_spawns()
	var near_spawns: Array[Vector2] = []
	for sp: Vector2 in spawns:
		if absf(sp.x - focus_x) <= 460.0:
			near_spawns.append(sp)
	var pool: Array[Vector2] = near_spawns if not near_spawns.is_empty() else spawns
	if not pool.is_empty():
		var init_count: int = mini(8 + current_wave, wave_quota)
		for i: int in range(init_count):
			_spawn_enemy_at(pool[i % pool.size()], build)


## Computes Smart Auto-Aim target:
##   1) Closest threatening enemy within 210px
##   2) Nearest active Crystal Tower or enemy within 380px
##   3) Active Math-Art Boss core
func get_auto_aim_target(player_pos: Vector2, boss: MathArtBosses, max_range: float = 380.0) -> Dictionary:
	var best_enemy_dist: float = INF
	var best_enemy_pos := Vector2.ZERO
	for e: Dictionary in enemies:
		var ep: Vector2 = e["pos"] as Vector2
		var d: float = ep.distance_to(player_pos)
		if d < best_enemy_dist:
			best_enemy_dist = d
			best_enemy_pos = ep

	var best_tower_dist: float = INF
	var best_tower_pos := Vector2.ZERO
	for t: Dictionary in towers:
		var tp: Vector2 = t["pos"] as Vector2
		var d: float = tp.distance_to(player_pos)
		if d < best_tower_dist:
			best_tower_dist = d
			best_tower_pos = tp

	var result := {"valid": false, "pos": Vector2.ZERO, "kind": ""}
	if best_enemy_dist <= 210.0:
		result = {"valid": true, "pos": best_enemy_pos, "kind": "enemy"}
	elif best_tower_dist <= max_range and (best_tower_dist <= best_enemy_dist or best_enemy_dist > 260.0):
		result = {"valid": true, "pos": best_tower_pos, "kind": "tower"}
	elif best_enemy_dist <= max_range:
		result = {"valid": true, "pos": best_enemy_pos, "kind": "enemy"}
	elif boss != null and boss.active:
		var bc: Vector2 = boss.get_core_world_pos()
		if bc.distance_to(player_pos) <= max_range + 80.0:
			result = {"valid": true, "pos": bc, "kind": "boss"}

	locked_target_valid = bool(result["valid"])
	locked_target_pos = result["pos"] as Vector2
	locked_target_kind = str(result["kind"])
	return result


func get_streak_multiplier(build: Dictionary) -> float:
	var base: float = 1.0 + minf(1.5, float(_streak_kills) * 0.05)
	return base + float(build.get("streak_bonus_add", 0.0))


func _spawn_enemy_at(pos: Vector2, _build: Dictionary) -> void:
	if enemies.size() >= 30:
		return
	var roll: float = randf()
	var kind: EnemyKind = EnemyKind.SKITTER
	if roll > 0.62:
		kind = EnemyKind.HOPPER
	if current_wave >= 2 and roll > 0.80:
		kind = EnemyKind.TURRET
	if current_wave >= 3 and roll > 0.91:
		kind = EnemyKind.JUGGERNAUT

	var hp: float = 22.0 + float(current_wave) * 5.0
	var gs: Node = _gs()
	var aggro_mult: float = float(gs.get_enemy_aggro_mult()) if gs != null else 1.0
	var spd: float = 88.0 * aggro_mult
	if kind == EnemyKind.JUGGERNAUT:
		hp *= 2.1
		spd *= 0.68
	elif kind == EnemyKind.HOPPER:
		spd *= 1.15

	# Wide horizontal separation so enemies remain spaced out cleanly on larger islands
	enemies.append({
		"pos": pos + Vector2(randf_range(-38.0, 38.0), -14.0),
		"vel": Vector2(randf_range(-32.0, 32.0), 0.0),
		"kind": kind,
		"hp": hp,
		"max_hp": hp,
		"speed": spd,
		"flash": 0.0,
		"hop_cd": randf_range(0.8, 1.8),
	})
	enemies_spawned_in_wave += 1


func spawn_player_shot(origin: Vector2, dir: Vector2, damage: float, pierce: int) -> void:
	if player_projectiles.size() >= CardSystem.MAX_ACTIVE_PROJECTILES:
		return
	player_projectiles.append({
		"pos": origin,
		"vel": dir.normalized() * 390.0,
		"dmg": damage,
		"pierce": pierce,
		"life": 1.15,
	})


func spawn_bomb(origin: Vector2, vel: Vector2, damage: float, radius: float) -> void:
	bombs.append({
		"pos": origin,
		"vel": vel,
		"dmg": damage,
		"radius": radius,
		"fuse": 0.65,
	})


func apply_melee_hit(center: Vector2, radius: float, dir: Vector2, damage: float, knockback: float, arena: ArenaGenerator, player: ArcadePlayer, boss: MathArtBosses, build: Dictionary) -> void:
	var tower_mult: float = 2.0 * float(build.get("tower_damage_mult", 1.0))
	for e: Dictionary in enemies:
		if (e["pos"] as Vector2).distance_to(center) <= radius + 11.0:
			_damage_enemy(e, damage, dir * knockback, build)

	for t: Dictionary in towers:
		if (t["pos"] as Vector2).distance_to(center) <= radius + 20.0:
			_damage_tower(t, damage * tower_mult, arena, player, build)

	if boss != null and boss.active:
		if boss.get_core_world_pos().distance_to(center) <= radius + 38.0:
			boss_hit_landed.emit(damage * 0.95)
			_spawn_sparks(boss.get_core_world_pos(), Color("ffffff"), 5)


func apply_passive_pulse(kind: String, origin: Vector2, radius: float, damage: float, arena: ArenaGenerator, player: ArcadePlayer, build: Dictionary) -> void:
	var col: Color = Color("fb923c") if kind == "burn" else Color("22d3ee")
	for e: Dictionary in enemies:
		if (e["pos"] as Vector2).distance_to(origin) <= radius + 10.0:
			_damage_enemy(e, damage, Vector2(0.0, -75.0), build)
			if kind == "chain_lightning":
				_spawn_sparks(e["pos"] as Vector2, Color("22d3ee"), 4)
	for t: Dictionary in towers:
		if (t["pos"] as Vector2).distance_to(origin) <= radius + 16.0:
			_damage_tower(t, damage * 1.25 * float(build.get("tower_damage_mult", 1.0)), arena, player, build)
	if kind != "blade_tick":
		particles.append({"kind": "ring", "pos": origin, "radius": radius, "col": col, "life": 0.22, "max_life": 0.22})


func _damage_enemy(e: Dictionary, dmg: float, impulse: Vector2, _build: Dictionary) -> void:
	e["hp"] = float(e["hp"]) - dmg
	e["vel"] = (e["vel"] as Vector2) + impulse
	e["flash"] = 0.12
	_play_sfx("melee_hit", randf_range(0.9, 1.2), -11.0)
	_spawn_sparks(e["pos"] as Vector2, Color("ffffff"), 4)


func _damage_tower(t: Dictionary, dmg: float, _arena: ArenaGenerator, player: ArcadePlayer, build: Dictionary) -> void:
	if float(t["hp"]) <= 0.0:
		return
	t["hp"] = float(t["hp"]) - dmg
	t["flash"] = 0.12
	_spawn_sparks(t["pos"] as Vector2, Color("fde047"), 5)
	if float(t["hp"]) <= 0.0:
		_play_sfx("tower_break", randf_range(0.92, 1.08), -5.0)
		var pos: Vector2 = t["pos"] as Vector2
		var high_y: bool = bool(t.get("high_yield", false))
		var staged: int = player.drain_staged_orbs()
		var jackpot_bonus: int = (18 + int(build.get("tower_jackpot_orbs", 0)) * 15) * (2 if high_y else 1)
		var gs_ref: Node = _gs()
		var gs_mult: float = float(gs_ref.get_egp_multiplier()) if gs_ref != null else 1.0
		var bank_mult: float = float(build.get("bank_bonus_mult", 1.0)) * get_streak_multiplier(build) * gs_mult
		var banked_egp: int = int(round(float(staged + jackpot_bonus) * bank_mult))
		particles.append({"kind": "ring", "pos": pos, "radius": 58.0, "col": Color("fde047"), "life": 0.34, "max_life": 0.34})
		_spawn_popup(pos + Vector2(0.0, -22.0), "+%d BANKED!" % banked_egp, Color("fde047"))
		tower_shattered.emit(banked_egp, high_y, pos)


func step_entities(delta: float, arena: ArenaGenerator, player: ArcadePlayer, boss: MathArtBosses, build: Dictionary, cam_rect: Rect2) -> void:
	_camera_rect = cam_rect
	_streak_timer = maxf(0.0, _streak_timer - delta)
	if _streak_timer <= 0.0:
		_streak_kills = 0

	var player_pos: Vector2 = player.global_position
	_wave_spawn_timer -= delta
	if _wave_spawn_timer <= 0.0 and enemies_spawned_in_wave < wave_quota + 6:
		_wave_spawn_timer = maxf(0.45, 0.85 - float(current_wave) * 0.06)
		var spawns: Array[Vector2] = arena.get_all_enemy_spawns()
		var near_spawns: Array[Vector2] = []
		for sp: Vector2 in spawns:
			if absf(sp.x - player_pos.x) <= 460.0:
				near_spawns.append(sp)
		var chosen_pool: Array[Vector2] = near_spawns if not near_spawns.is_empty() else spawns
		if not chosen_pool.is_empty():
			_spawn_enemy_at(chosen_pool[randi() % chosen_pool.size()], build)

	var tower_slow: float = float(build.get("tower_spawn_slow", 0.0))
	var alive_towers: Array[Dictionary] = []
	for t: Dictionary in towers:
		if float(t["hp"]) <= 0.0:
			continue
		t["flash"] = maxf(0.0, float(t["flash"]) - delta)
		var gs_t: Node = _gs()
		var tower_rate: float = float(gs_t.get_tower_rate_mult()) if gs_t != null else 1.0
		t["spawn_cd"] = float(t["spawn_cd"]) - delta * tower_rate * (1.0 - tower_slow)
		if float(t["spawn_cd"]) <= 0.0:
			t["spawn_cd"] = maxf(3.8, 6.2 - float(current_wave) * 0.2)
			_spawn_enemy_at((t["pos"] as Vector2) + Vector2(0.0, -8.0), build)
		alive_towers.append(t)
	towers = alive_towers

	var alive_enemies: Array[Dictionary] = []
	for e: Dictionary in enemies:
		var ep: Vector2 = e["pos"] as Vector2
		if float(e["hp"]) <= 0.0 or ep.y > ArenaGenerator.FALL_DEATH_Y:
			_on_enemy_killed(ep, ep.y > ArenaGenerator.FALL_DEATH_Y, build)
			continue
		e["flash"] = maxf(0.0, float(e["flash"]) - delta)
		var vel: Vector2 = e["vel"] as Vector2
		var dir_x: float = signf(player_pos.x - ep.x)
		var kind: int = int(e["kind"])
		var spd: float = float(e["speed"])

		if kind == EnemyKind.TURRET:
			var target_p: Vector2 = player_pos + Vector2(0.0, -64.0)
			vel = vel.lerp((target_p - ep).normalized() * spd * 0.72, delta * 3.0)
		else:
			vel.x = move_toward(vel.x, dir_x * spd, 380.0 * delta)
			vel.y = minf(270.0, vel.y + 420.0 * delta)
			if kind == EnemyKind.HOPPER:
				e["hop_cd"] = float(e["hop_cd"]) - delta
				if float(e["hop_cd"]) <= 0.0:
					e["hop_cd"] = randf_range(1.1, 1.9)
					vel.y = -225.0
			if ep.y > GROUND_CLAMP_Y and absf(ep.x - player_pos.x) < 520.0 and vel.y > 0.0:
				ep.y = GROUND_CLAMP_Y
				vel.y = -68.0 if kind == EnemyKind.SKITTER else 0.0

		ep += vel * delta
		e["pos"] = ep
		e["vel"] = vel

		if ep.distance_to(player_pos) <= 14.0:
			var contact_dmg: float = minf(26.0, 14.0 + float(current_wave) * 1.2)
			player_hit_landed.emit(contact_dmg, (player_pos - ep).normalized())
		alive_enemies.append(e)
	enemies = alive_enemies

	var next_proj: Array[Dictionary] = []
	for p: Dictionary in player_projectiles:
		p["life"] = float(p["life"]) - delta
		var pos: Vector2 = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta
		p["pos"] = pos
		if float(p["life"]) <= 0.0:
			continue
		var consumed: bool = false
		for e: Dictionary in enemies:
			if (e["pos"] as Vector2).distance_to(pos) <= 14.0:
				_damage_enemy(e, float(p["dmg"]), (p["vel"] as Vector2).normalized() * 80.0, build)
				p["pierce"] = int(p["pierce"]) - 1
				if int(p["pierce"]) <= 0:
					consumed = true
					break
		if not consumed:
			for t: Dictionary in towers:
				if (t["pos"] as Vector2).distance_to(pos) <= 18.0:
					_damage_tower(t, float(p["dmg"]) * float(build.get("tower_damage_mult", 1.0)), arena, player, build)
					consumed = true
					break
		if not consumed and boss != null and boss.active:
			if boss.get_core_world_pos().distance_to(pos) <= 26.0:
				boss_hit_landed.emit(float(p["dmg"]))
				_spawn_sparks(pos, Color("ffffff"), 3)
				consumed = true
		if not consumed:
			next_proj.append(p)
	player_projectiles = next_proj

	var next_bombs: Array[Dictionary] = []
	for b: Dictionary in bombs:
		b["fuse"] = float(b["fuse"]) - delta
		var vel: Vector2 = b["vel"] as Vector2
		vel.y += 520.0 * delta
		b["vel"] = vel
		var pos: Vector2 = (b["pos"] as Vector2) + vel * delta
		b["pos"] = pos
		if float(b["fuse"]) <= 0.0:
			_play_sfx("explosion", randf_range(0.92, 1.08), -5.0)
			apply_melee_hit(pos, float(b["radius"]), Vector2.UP, float(b["dmg"]), 220.0, arena, player, boss, build)
			particles.append({"kind": "ring", "pos": pos, "radius": float(b["radius"]), "col": Color("fde047"), "life": 0.28, "max_life": 0.28})
		else:
			next_bombs.append(b)
	bombs = next_bombs

	var mag_rad: float = float(build.get("magnet_radius", 105.0))
	var next_orbs: Array[Dictionary] = []
	for o: Dictionary in orbs:
		o["life"] = float(o["life"]) - delta
		if float(o["life"]) <= 0.0:
			continue
		var op: Vector2 = o["pos"] as Vector2
		var d: float = op.distance_to(player_pos)
		if d <= 16.0 and player.can_accept_orb():
			player.collect_staged_orb(int(o["val"]))
			continue
		if d <= mag_rad and player.can_accept_orb():
			op = op.move_toward(player_pos, 290.0 * delta)
		else:
			op.y += sin(float(_step_frame) * 0.5 + float(o["seed"])) * 6.0 * delta
		o["pos"] = op
		next_orbs.append(o)
	orbs = next_orbs

	if boss != null and boss.active:
		var boss_dmg: float = minf(30.0, 18.0 + float(current_wave) * 1.0)
		for h: Dictionary in boss.active_hazards:
			var hp_pos: Vector2 = h["pos"] as Vector2
			if str(h.get("kind", "orb")) == "orb":
				if hp_pos.distance_to(player_pos) <= float(h.get("radius", 6.0)) + 6.0:
					player_hit_landed.emit(boss_dmg, (player_pos - hp_pos).normalized())
			else:
				var hw: float = float(h.get("half_w", 10.0))
				var hh: float = float(h.get("half_h", 140.0))
				if absf(player_pos.x - hp_pos.x) <= hw + 5.0 and absf(player_pos.y - hp_pos.y) <= hh:
					player_hit_landed.emit(boss_dmg, Vector2(signf(player_pos.x - hp_pos.x), -0.4))

	var next_part: Array[Dictionary] = []
	for pt: Dictionary in particles:
		pt["life"] = float(pt["life"]) - delta
		if pt.has("vel"):
			pt["pos"] = (pt["pos"] as Vector2) + (pt["vel"] as Vector2) * delta
		if float(pt["life"]) > 0.0:
			next_part.append(pt)
	particles = next_part

	var next_pop: Array[Dictionary] = []
	for pp: Dictionary in popups:
		pp["life"] = float(pp["life"]) - delta
		pp["pos"] = (pp["pos"] as Vector2) + Vector2(0.0, -24.0) * delta
		if float(pp["life"]) > 0.0:
			next_pop.append(pp)
	popups = next_pop

	if not _wave_clear_emitted and wave_kills >= wave_quota and towers.is_empty():
		_wave_clear_emitted = true
		wave_cleared.emit(current_wave, wave_kills)

	_step_accum += delta
	if _step_accum >= (1.0 / STEP_FPS):
		_step_accum = fmod(_step_accum, 1.0 / STEP_FPS)
		_step_frame += 1
		queue_redraw()


func _on_enemy_killed(pos: Vector2, ring_out: bool, build: Dictionary) -> void:
	wave_kills += 1
	_streak_kills += 1
	_streak_timer = 4.5
	enemy_killed_siphon.emit(1)
	var mult: float = float(build.get("orb_value_mult", 1.0)) * (1.35 if ring_out else 1.0)
	var orb_val: int = int(round(12.0 * mult))
	orbs.append({
		"pos": Vector2(pos.x, minf(pos.y, GROUND_CLAMP_Y - 12.0)),
		"val": orb_val,
		"tier": 2 if ring_out else 1,
		"life": 20.0,
		"seed": randf() * 10.0,
	})
	if ring_out:
		_spawn_popup(Vector2(pos.x, GROUND_CLAMP_Y - 16.0), "RING-OUT!", Color("fde047"))
	else:
		_spawn_sparks(pos, Color("ff3b5c"), 6)


func _spawn_sparks(pos: Vector2, col: Color, count: int) -> void:
	for i: int in range(count):
		particles.append({
			"kind": "spark",
			"pos": pos,
			"vel": Vector2.from_angle(randf() * TAU) * randf_range(45.0, 130.0),
			"col": col,
			"life": randf_range(0.14, 0.28),
		})


func _spawn_popup(pos: Vector2, text_val: String, col: Color) -> void:
	popups.append({
		"pos": pos,
		"text": text_val,
		"col": col,
		"life": 0.95,
	})


func _draw() -> void:
	# 1. Crystal Towers: Tall faceted Gold/Cyan Obelisks with vertical beacon line
	for t: Dictionary in towers:
		var p: Vector2 = t["pos"] as Vector2
		var kind: int = int(t["color_kind"])
		var fw: bool = float(t["flash"]) > 0.0
		var main_col: Color = Color("ffffff") if fw else (Color("fde047") if kind == TowerColor.GOLD_JACKPOT else (Color("fb7185") if kind == TowerColor.CRIMSON_SPAWN else Color("38bdf8")))
		draw_line(p + Vector2(0.0, -32.0), p + Vector2(0.0, -90.0), Color(main_col.r, main_col.g, main_col.b, 0.22), 1.5)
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

	# 2. Magnetic Gold Star-Diamond Orbs
	for o: Dictionary in orbs:
		var op: Vector2 = o["pos"] as Vector2
		var t2: bool = int(o["tier"]) >= 2
		var r: float = 5.5 if t2 else 4.2
		var pts := PackedVector2Array([op + Vector2(0, -r), op + Vector2(r, 0), op + Vector2(0, r), op + Vector2(-r, 0)])
		draw_colored_polygon(pts, Color("fde047"))
		draw_circle(op, 1.8, Color("ffffff"))

	# 3. Enemies: Distinct Crimson Silhouettes across all 4 archetypes
	for e: Dictionary in enemies:
		var ep: Vector2 = e["pos"] as Vector2
		var fw: bool = float(e["flash"]) > 0.0
		var kind: int = int(e["kind"])
		var fill_c: Color = Color("ffffff") if fw else Color("991b1b")
		var rim_c: Color = Color("ffffff") if fw else Color("ff2a4b")
		match kind:
			EnemyKind.SKITTER:
				var s_poly := PackedVector2Array([ep + Vector2(0, -7), ep + Vector2(8, 1), ep + Vector2(5, 7), ep + Vector2(-5, 7), ep + Vector2(-8, 1)])
				draw_colored_polygon(s_poly, fill_c)
				draw_polyline(s_poly, rim_c, 1.8, true)
				draw_rect(Rect2(ep.x - 3.0, ep.y - 2.0, 2.0, 2.0), Color("ffffff"))
				draw_rect(Rect2(ep.x + 1.0, ep.y - 2.0, 2.0, 2.0), Color("ffffff"))
			EnemyKind.HOPPER:
				var flap: float = -4.0 if (_step_frame % 2 == 0) else 2.0
				draw_line(ep + Vector2(-4, -2), ep + Vector2(-12, -6 + flap), rim_c, 2.0)
				draw_line(ep + Vector2(4, -2), ep + Vector2(12, -6 + flap), rim_c, 2.0)
				draw_circle(ep, 6.5, fill_c)
				draw_arc(ep, 6.5, 0.0, TAU, 10, rim_c, 1.8)
				draw_rect(Rect2(ep.x - 2.5, ep.y - 2.0, 5.0, 2.0), Color("ffffff"))
			EnemyKind.TURRET:
				var t_poly := PackedVector2Array([ep + Vector2(0, -8), ep + Vector2(8, 0), ep + Vector2(0, 8), ep + Vector2(-8, 0)])
				draw_colored_polygon(t_poly, Color("581c87") if not fw else fill_c)
				draw_polyline(t_poly, Color("f43f5e"), 2.0, true)
				draw_circle(ep, 3.0, Color("ffffff"))
			EnemyKind.JUGGERNAUT:
				draw_rect(Rect2(ep.x - 10.0, ep.y - 10.0, 20.0, 20.0), fill_c)
				draw_rect(Rect2(ep.x - 10.0, ep.y - 10.0, 20.0, 20.0), Color("fb7185"), false, 2.2)
				draw_line(ep + Vector2(-8, -10), ep + Vector2(-12, -16), Color("ffffff"), 2.0)
				draw_line(ep + Vector2(8, -10), ep + Vector2(12, -16), Color("ffffff"), 2.0)
				draw_rect(Rect2(ep.x - 5.0, ep.y - 4.0, 10.0, 3.0), Color("ffffff"))

	# 4. Player Cyan-White Plasma Bolts & Void Bombs
	for p: Dictionary in player_projectiles:
		var pos: Vector2 = p["pos"] as Vector2
		draw_circle(pos, 4.2, Color("22d3ee"))
		draw_circle(pos, 2.2, Color("ffffff"))

	for b: Dictionary in bombs:
		var bp: Vector2 = b["pos"] as Vector2
		draw_circle(bp, 5.2, Color("f97316"))
		draw_circle(bp, 2.6, Color("ffffff"))

	# 5. Sparks, Shockwaves & Auto-Aim Corner-Bracket Reticle
	for pt: Dictionary in particles:
		var pp: Vector2 = pt["pos"] as Vector2
		var col: Color = pt["col"] as Color
		if str(pt.get("kind", "spark")) == "ring":
			var t_norm: float = clampf(float(pt["life"]) / maxf(0.01, float(pt["max_life"])), 0.0, 1.0)
			draw_arc(pp, float(pt["radius"]) * (1.1 - t_norm * 0.6), 0.0, TAU, 16, col, 1.8)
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

	var fnt: Font = ThemeDB.fallback_font
	for pp: Dictionary in popups:
		draw_string(fnt, pp["pos"] as Vector2, str(pp["text"]), HORIZONTAL_ALIGNMENT_CENTER, -1, 11, pp["col"] as Color)

	# Directional off-screen Gold chevrons pointing toward Crystal Towers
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
