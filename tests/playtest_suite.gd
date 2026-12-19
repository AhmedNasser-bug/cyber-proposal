extends SceneTree
## Automated headless playtest suite for Cyber Proposal (3D Cairo Overworld + Café Arcade Roguelike).
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/playtest_suite.gd

var _failures: Array[String] = []
var _suites_passed: int = 0


func _initialize() -> void:
	call_deferred("_run_all")


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("PLAYTEST FAIL: " + msg)


func _run_all() -> void:
	await process_frame
	await process_frame

	var sfx: Node = root.get_node_or_null("SfxSynth")
	if sfx != null:
		sfx.muted = true

	_test_modes_and_voluntary_overtime()
	await _test_dual_menu_and_phone_call()
	await _test_3d_cairo_overworld()
	_test_card_system_caps_and_forge()
	await _test_arcade_streaming_combat_and_bosses()
	await _test_outfit_hunt_and_overtime_ending()
	await _test_menu_usability_and_settings()

	if _failures.is_empty() and _suites_passed == 7:
		print("ALL PLAYTEST CHECKS PASSED (7/7 suites)")
		quit(0)
	else:
		print("PLAYTEST FAILURES: ", _failures.size(), " | SUITES PASSED: ", _suites_passed, "/7")
		for f: String in _failures:
			print("  - ", f)
		quit(1)


func _test_modes_and_voluntary_overtime() -> void:
	var gs: Node = root.get_node("GameState")
	gs.reset_run(gs.Difficulty.COZY)
	_assert_true(gs.is_cozy_mode() and not gs.has_clock(), "Cozy mode should disable proposal clock")
	gs.tick_global_clock(200.0)
	_assert_true(not gs.arrived_late and gs.overtime_seconds == 0.0, "Cozy mode must never enter Overtime")

	gs.reset_run(gs.Difficulty.HARD)
	_assert_true(gs.has_clock() and gs.global_time_remaining == 165.0, "Hard mode should start with 165s clock")
	_assert_true(absf(gs.get_egp_multiplier() - 2.2) < 0.01, "Hard mode should pay x2.2 EGP")

	# Tick through 165s -> 0 -> +10s (Fashionably Late) -> +40s (Baba Fuming) -> +80s (Stood Up)
	gs.tick_global_clock(175.0)
	_assert_true(gs.arrived_late and gs.late_tier == gs.LateTier.FASHIONABLY_LATE, "10s overtime should set FASHIONABLY_LATE")
	gs.tick_global_clock(30.0)
	_assert_true(gs.late_tier == gs.LateTier.BABA_FUMING, "40s overtime should escalate to BABA_FUMING")
	gs.tick_global_clock(40.0)
	_assert_true(gs.late_tier == gs.LateTier.STOOD_UP, "80s overtime should escalate to STOOD_UP")

	print("Suite 1 OK: 4 Difficulty Modes + Voluntary Overtime Rage Tiers")
	_suites_passed += 1


func _test_dual_menu_and_phone_call() -> void:
	var menu_packed: PackedScene = load("res://scenes/menus/main_menu.tscn") as PackedScene
	_assert_true(menu_packed != null, "Failed to load main_menu.tscn")

	# Verify interactive Bento Grid Pre-Run Introduction (3 slides x 4 click-to-reveal tiles)
	var intro_packed: PackedScene = load("res://scenes/menus/intro_bento.tscn") as PackedScene
	_assert_true(intro_packed != null, "Failed to load intro_bento.tscn")
	var intro_sc: Node = intro_packed.instantiate()
	root.add_child(intro_sc)
	await process_frame
	_assert_true(int(intro_sc.get("_slide_idx")) == 0 and int(intro_sc.get("_revealed_count")) == 1, "IntroBento must start on Slide 0 with Tile 1 revealed")
	intro_sc.call("reveal_next")
	intro_sc.call("reveal_next")
	intro_sc.call("reveal_next")
	_assert_true(int(intro_sc.get("_slide_idx")) == 0 and int(intro_sc.get("_revealed_count")) == 4, "3 clicks must fill Slide 0 bento grid (4/4)")
	intro_sc.call("reveal_next")
	_assert_true(int(intro_sc.get("_slide_idx")) == 1 and int(intro_sc.get("_revealed_count")) == 1, "Clicking full Slide 0 must advance to Slide 1 with Tile 1 revealed")
	for _c: int in range(4):
		intro_sc.call("reveal_next")
	_assert_true(int(intro_sc.get("_slide_idx")) == 2, "Filling Slide 1 and clicking must advance to Slide 2 (Family)")
	intro_sc.queue_free()
	await process_frame
	var menu: Node = menu_packed.instantiate()
	root.add_child(menu)
	await process_frame
	_assert_true(menu.sunlit_art.texture != null, "Sunlit menu art texture missing")
	var logo_node: TextureRect = menu.get_node_or_null("%LogoEmblem") as TextureRect
	_assert_true(logo_node != null and logo_node.texture != null, "Main menu emblem logo texture missing")
	_assert_true(menu.horror_flash_layer != null and not menu.horror_flash_layer.visible, "Horror flash must start hidden")
	menu.set_horror_flash_state(true)
	_assert_true(menu.horror_flash_layer.visible, "Horror flash toggle did not activate")
	menu.set_horror_flash_state(false)
	menu.queue_free()

	var call_packed: PackedScene = load("res://scenes/menus/phone_call.tscn") as PackedScene
	_assert_true(call_packed != null, "Failed to load phone_call.tscn")
	var call_ui: Node = call_packed.instantiate()
	root.add_child(call_ui)
	await process_frame
	_assert_true(call_ui.easy_button != null and call_ui.medium_button != null and call_ui.hard_button != null and call_ui.cozy_button != null, "PhoneCall missing one of 4 difficulty buttons")
	call_ui.queue_free()
	await process_frame

	print("Suite 2 OK: Dual-Style Creepy Main Menu & 4-Mode Phone Call")
	_suites_passed += 1


func _test_3d_cairo_overworld() -> void:
	var gs: Node = root.get_node("GameState")
	gs.reset_run(gs.Difficulty.MEDIUM)
	var formal_ids: Array[String] = ["formal_suit", "formal_tie"]
	var casual_ids: Array[String] = ["casual_jeans"]
	var wild_ids: Array[String] = ["wild_shorts", "wild_shibshib"]

	var street_packed: PackedScene = load("res://scenes/overworld/cairo_street_3d.tscn") as PackedScene
	_assert_true(street_packed != null, "Failed to load cairo_street_3d.tscn")
	var street: Node = street_packed.instantiate()
	root.add_child(street)
	await process_frame
	await process_frame

	_assert_true(street.player != null and street.player is Player3D, "3D Youssef player did not spawn")
	_assert_true(street.player.avatar is GangBeastsAvatar3D, "Player3D must use GangBeastsAvatar3D")
	_assert_true(street.player.spring_arm.shape is SphereShape3D and street.player.spring_arm.collision_mask == 1, "SpringArm3D must use SphereShape3D on collision_mask 1")
	_assert_true(street.player.collision_mask == (1 | 4), "Player3D collision_mask must collide with architecture (1) and street bounds (4)")
	_assert_true(street._zones.size() >= 3, "CairoStreet3D missing interactive building zones")
	street.player.avatar.apply_equipped_outfit_ids(formal_ids, true)
	street.player.avatar.apply_equipped_outfit_ids(casual_ids, false)
	street.player.avatar.apply_equipped_outfit_ids(wild_ids, false)
	street.player._physics_process(0.016)
	street._process(0.016)
	street.queue_free()
	await process_frame

	for indoor_path: String in [
		"res://scenes/overworld/net_cafe_3d.tscn",
		"res://scenes/overworld/boutique_3d.tscn",
		"res://scenes/overworld/family_salon_3d.tscn",
	]:
		var ipacked: PackedScene = load(indoor_path) as PackedScene
		_assert_true(ipacked != null, "Failed to load %s" % indoor_path)
		var iscene: Node = ipacked.instantiate()
		root.add_child(iscene)
		await process_frame
		await process_frame
		_assert_true(iscene.player != null and iscene.player is Player3D, "%s missing Player3D" % indoor_path)
		_assert_true(iscene.player.avatar is GangBeastsAvatar3D, "%s player missing GangBeastsAvatar3D" % indoor_path)
		_assert_true(iscene.player.spring_arm.shape is SphereShape3D, "%s SpringArm3D missing SphereShape3D" % indoor_path)
		_assert_true(iscene.player.spring_arm.spring_length <= 4.2, "%s must apply compact indoor camera length" % indoor_path)
		_assert_true(iscene._zones.size() >= 2, "%s must expose >= 2 interactive zones" % indoor_path)
		if iscene.get("controls_hint") != null:
			_assert_true(not iscene.controls_hint.visible, "%s interior must hide redundant ControlsHint chrome" % indoor_path)
		if indoor_path.ends_with("boutique_3d.tscn"):
			var has_sweets_zone: bool = false
			for bz: Dictionary in iscene._zones:
				if str(bz.get("id", "")) == "sweets_table":
					has_sweets_zone = true
			_assert_true(has_sweets_zone, "Boutique3D must expose sweets_table interactable zone")
		if indoor_path.ends_with("family_salon_3d.tscn"):
			iscene.start_proposal_sequence()
			_assert_true(iscene._proposal_started, "FamilySalon3D start_proposal_sequence did not engage")
			_assert_true(not iscene.shared_hud.visible, "FamilySalon3D proposal cutscene must hide SharedHUD to prevent letterbox bleed")
		iscene.queue_free()
		await process_frame

	var ms_pre: Dictionary = gs.get_next_outfit_milestone(200)
	_assert_true(int(ms_pre.get("target", 0)) > 0, "GameState.get_next_outfit_milestone must return upcoming outfit target")

	print("Suite 3 OK: Interconnected 4-Scene 3D Overworld, GangBeastsAvatar3D & Indoor Camera")
	_suites_passed += 1


func _test_card_system_caps_and_forge() -> void:
	var gs: Node = root.get_node("GameState")
	gs.reset_run(gs.Difficulty.MEDIUM)
	var cs := CardSystem.new()
	_assert_true(cs.catalog.size() >= 34, "Expected at least 34 cards in data/arcade_cards.json")
	for c_item: Dictionary in cs.catalog:
		_assert_true(not str(c_item.get("icon", "")).is_empty() and not str(c_item.get("name", "")).is_empty(), "Card %s must define upgrade-relative name and icon" % str(c_item.get("id", "?")))

	# Verify incremental stat purchases and Gun Tiers 1..5 on VS curve
	var buy_res: Dictionary = cs.buy_stat_upgrade("gun", 200)
	_assert_true(bool(buy_res.get("ok", false)) and int(cs.stat_upgrades.get("gun", 0)) == 1, "buy_stat_upgrade failed to increment gun level")
	cs.set_stat_upgrades_from_dict({"punch": 3, "gun": 8, "agility": 3, "vitality": 2})
	var inc_b: Dictionary = cs.compute_build()
	_assert_true(int(inc_b.get("gun_tier", 0)) == 5 and bool(inc_b.get("hyper_splash", false)), "Gun Lv.8 must unlock Gun Tier 5 + hyper_splash")
	_assert_true(int(inc_b.get("extra_air_jumps", 0)) >= 1 and int(inc_b.get("orb_slots", 0)) >= 7, "Agility Lv.3 must grant extra air jump and orb slot")
	_assert_true(float(inc_b.get("damage_reduction", 0.0)) > 0.0 and float(inc_b.get("melee_damage_mult", 1.0)) > 1.35, "Vitality DR & multiplicative Punch scaling failed")

	# Verify Hick's Law draft count progression (2 -> 3 -> 4 -> 5)
	_assert_true(CardSystem.get_draft_choice_count(1) == 2, "Wave 1 must show 2 cards")
	_assert_true(CardSystem.get_draft_choice_count(2) == 3, "Wave 2 must show 3 cards")
	_assert_true(CardSystem.get_draft_choice_count(3) == 4, "Wave 3 must show 4 cards")
	_assert_true(CardSystem.get_draft_choice_count(4) == 5, "Wave 4+ must cap at 5 cards")

	# Stack 10 projectile/rate/blade cards and verify bullet-hell performance guardrail
	for i: int in range(10):
		cs.add_card({"id": "scatter_%d" % i, "name": "Multi-Shot Spread", "stats": {"multishot_add": 1, "attack_speed_mult": 0.4, "orbit_blades_add": 1}})
	var b: Dictionary = cs.compute_build()
	_assert_true(CardSystem.MAX_MULTISHOT == 4 and int(b["multishot"]) == CardSystem.MAX_MULTISHOT, "Multishot failed hard cap clamp at %d" % CardSystem.MAX_MULTISHOT)
	_assert_true(int(b["orbit_blades"]) <= CardSystem.MAX_ORBIT_BLADES, "Orbit blades exceeded hard performance cap")
	_assert_true(is_equal_approx(CardSystem.MIN_FIRE_COOLDOWN, 0.18) and float(b["fire_cooldown"]) >= CardSystem.MIN_FIRE_COOLDOWN, "Fire cooldown violated minimum cap")

	# Card Forge: sacrifice Clothes Wallet EGP to merge 2 cards into CORRUPTED Tier-II
	gs.deposit_arcade_pot(120)
	var before_wallet: int = gs.egp_balance
	var cost: int = cs.get_next_merge_cost()
	var fused: Dictionary = cs.forge_merge(0, 1)
	_assert_true(not fused.is_empty() and str(fused.get("category", "")) == "CORRUPTED", "Forge merge failed to create CORRUPTED card")
	var f_stats: Dictionary = fused.get("stats", {}) as Dictionary
	_assert_true(int(f_stats.get("corrupted_explode_ko", 0)) == 1 or int(f_stats.get("corrupted_vamp", 0)) == 1, "Corrupted Forge card must grant mechanical twist (KO BLAST or CRIT VAMP)")
	_assert_true(gs.egp_balance == before_wallet - cost, "Forge merge must deduct permanent Clothes Wallet EGP")
	_assert_true(gs.egp_burned_on_merges == cost, "Forge merge must record egp_burned_on_merges")

	# Synergy detection preview check
	var cs_syn := CardSystem.new()
	cs_syn.add_card({"id": "ms_t", "stats": {"multishot_add": 1}})
	var syn_prev: String = cs_syn.get_card_synergy_preview({"id": "rc_t", "stats": {"firearm_ricochet_add": 1}})
	_assert_true("PINBALL STORM" in syn_prev, "CardSystem failed to preview PINBALL STORM synergy")

	print("Suite 4 OK: Incremental Stats, Gun T1-T5, Synergies, Hick's Law Draft & Card Forge")
	_suites_passed += 1


func _test_arcade_streaming_combat_and_bosses() -> void:
	var gs: Node = root.get_node("GameState")
	gs.reset_run(gs.Difficulty.MEDIUM)
	gs.deposit_arcade_pot(150)

	var arc_packed: PackedScene = load("res://scenes/arcade/cafe_arcade.tscn") as PackedScene
	_assert_true(arc_packed != null, "Failed to load cafe_arcade.tscn")
	gs.arcade_tutorial_done = false
	var arc: Node = arc_packed.instantiate()
	root.add_child(arc)
	await process_frame
	await process_frame

	_assert_true(arc.arena.chunks.size() >= 4, "Streaming Archipelago must initialize >= 4 floating island chunks")
	# Verify Interactive Beginning Tutorial starts cleanly, advances steps, and skips into gentle Wave 1
	_assert_true(arc.tutorial_active and arc.tutorial_step == 0, "CafeArcade must launch Interactive Tutorial on first run")
	arc._set_tutorial_step(1)
	_assert_true(arc.entities.enemies.size() == 2, "Tutorial Step 2 must spawn 2 gentle training drones")
	arc._set_tutorial_step(2)
	_assert_true(arc.entities.towers.size() == 1 and arc.entities.orbs.size() == 3, "Tutorial Step 3 must spawn reachable Crystal Tower and 3 orbs")
	arc.skip_tutorial()
	_assert_true(not arc.tutorial_active and arc.current_wave == 1 and arc.run_score == 0, "Wave 1 after tutorial must start at W1 with 0 score")
	_assert_true(not arc._cached_build.is_empty(), "CafeArcade must populate _cached_build on wave start")
	_assert_true(ArcadeEntities.get_score_for_wave(1) == 340, "Wave 1 score threshold must be 340 (got %d)" % ArcadeEntities.get_score_for_wave(1))
	_assert_true(ArcadeEntities.get_wave_for_score(0) == 1 and ArcadeEntities.get_wave_for_score(340) == 2 and ArcadeEntities.get_wave_for_score(920) == 3, "Score-to-wave mapping mismatch")
	_assert_true(ArcadeEntities.get_wave_hp_scale(3) >= 1.85, "Wave 3 HP scale must be >= 1.85 (got %.2f)" % ArcadeEntities.get_wave_hp_scale(3))
	_assert_true(arc._wave_hud_panel != null and arc._wave_title_label.text.contains("WAVE 01"), "Wave crest must display WAVE 01 after tutorial")
	for w: int in range(1, 5):
		_assert_true(ArcadeEntities.get_score_for_wave(w + 1) > ArcadeEntities.get_score_for_wave(w), "Score threshold must increase strictly monotonically W%d->W%d" % [w, w + 1])
		_assert_true(ArcadeEntities.get_wave_hp_scale(w + 1) > ArcadeEntities.get_wave_hp_scale(w), "Enemy HP scale must increase strictly monotonically W%d->W%d" % [w, w + 1])

	# Verify Multi-KO payout exploit fix: 5 consecutive kills pay bonus on #2/#3/#4, NOT #5
	var mk_bonuses: Array[int] = []
	var mk_cb := func(amt: int) -> void: mk_bonuses.append(amt)
	arc.entities.bonus_egp_earned.connect(mk_cb)
	arc.entities._multi_kill_count = 0
	arc.entities._multi_kill_timer = 0.0
	for mk_i: int in range(5):
		var dummy_e: Dictionary = {"pos": Vector2(400.0 + float(mk_i) * 10.0, 320.0), "kind": ArcadeEntities.EnemyKind.SWARMER, "is_elite": false}
		arc.entities._on_enemy_killed(dummy_e, false, "", arc.arena, arc.player, arc._cached_build)
	arc.entities.bonus_egp_earned.disconnect(mk_cb)
	_assert_true(mk_bonuses.size() == 3 and mk_bonuses[0] == 8 and mk_bonuses[1] == 16 and mk_bonuses[2] == 28, "Multi-KO must pay strictly on #2(8), #3(16), #4(28) and NOT #5 (got %s)" % str(mk_bonuses))
	arc.entities.orbs.clear()
	arc.entities._multi_kill_count = 0
	arc.entities._multi_kill_timer = 0.0
	arc.entities._streak_kills = 0
	arc.entities.wave_kills = 0
	arc.run_score = 0
	arc._wave_clear_beat = 0.0

	# Verify spacious horizontal & vertical arena metrics and modular sector schema
	_assert_true(arc.arena.CHUNK_WIDTH >= 800.0 and arc.VIEW_W >= 800.0 and arc.VIEW_H >= 440.0, "Arcade arena & viewport must be spacious horizontally and vertically")
	_assert_true(arc.arena.get_template_count() >= 6, "Expected >= 6 modular templates loaded from data/arena_sectors.json")
	var reg_ok: bool = arc.arena.register_sector_template({
		"id": "playtest_custom_deck",
		"islands": [{"x": 40.0, "y": 388.0, "w": 720.0, "h": 44.0, "crystal": false}],
		"ledges": [{"x": 160.0, "y": 304.0, "w": 240.0}],
		"tower_anchors": [{"x": 400.0, "y": 388.0, "high_yield": false}],
	})
	_assert_true(reg_ok, "register_sector_template failed on valid modular sector schema")
	_assert_true(arc._crt_mat != null and float(arc._crt_mat.get_shader_parameter("bloom_strength")) <= 0.15 and float(arc._crt_mat.get_shader_parameter("crt_enabled")) >= 0.5, "CRT shader defaults must stay eye-safe with crt_enabled")

	# Guarantee every generated tower anchor across chunks is comfortably reachable (y >= 280)
	for anch: Dictionary in arc.arena.get_all_tower_anchors():
		_assert_true((anch["pos"] as Vector2).y >= 280.0, "All Crystal Tower anchors must sit on reachable decks (y >= 280)")

	# Verify Opposite-Screen Fall Wrap preserves HP, Shield, and Staged Orbs (physics loop)
	var hp_pre_wrap: float = arc.player.hp
	arc.player.collect_staged_orb(20)
	arc.player.global_position.y = arc.camera_2d.position.y + 280.0
	arc._physics_process(0.016)
	_assert_true(arc.player.global_position.y < arc.camera_2d.position.y, "Falling off bottom must wrap player back through top of screen")
	_assert_true(is_equal_approx(arc.player.hp, hp_pre_wrap) and arc.player.staged_orbs.size() == 1, "Screen wrap must not deduct HP or staged orbs")
	_assert_true(arc.player.air_jumps_left == ArcadePlayer.MAX_AIR_JUMPS, "Screen wrap must restore double-jump charge")
	arc.player.drain_staged_orbs()

	# Verify take_hit returns false during dash i-frames and popup cap stays <= 6
	arc.player.dash_timer = 0.12
	_assert_true(not arc.player.take_hit(20.0, Vector2.RIGHT), "take_hit must return false during active dash i-frames")
	arc.player.dash_timer = 0.0
	for p_i: int in range(10):
		arc.entities._spawn_popup(Vector2(float(p_i) * 40.0, 180.0), "TST%d" % p_i, Color.WHITE)
	_assert_true(arc.entities.popups.size() <= 6, "Combat popup cap failed (expected <= 6 active popups)")
	arc.entities.popups.clear()

	# Simulate backtracking left then advancing far right for bidirectional streaming & tower relocation
	arc.arena.update_streaming(-1200.0, 0.25)
	_assert_true(arc.arena.min_chunk_index < 0, "Bidirectional streaming must generate left chunks when backtracking")
	for step_i: int in range(42):
		arc.arena.update_streaming(float(step_i) * 90.0, 0.25)
	_assert_true(arc.arena.next_chunk_index > 6, "Streaming Archipelago did not extend ahead")
	arc.player.global_position.x = 2400.0
	arc.entities.step_entities(0.016, arc.arena, arc.player, arc.boss, arc._cached_build, Rect2(2000, 0, 834, 460))
	if not arc.entities.towers.is_empty():
		var t_chunk: int = int(arc.entities.towers[0].get("chunk", -999))
		_assert_true(arc.arena.chunks.has(t_chunk), "Orphaned Crystal Tower failed to relocate to an active island chunk")
	arc.player.global_position = arc.arena.get_nearest_safe_spawn(260.0)
	arc._start_wave(1)

	# Verify Continuous Spawning past old quotas, Orb Coalescing, Particle Caps, and Score-Only Waves
	arc.entities.enemies.clear()
	arc.entities.enemies_spawned_in_wave = 25
	for sp_tick: int in range(5):
		arc.entities._wave_spawn_timer = 0.0
		arc.entities.step_entities(0.016, arc.arena, arc.player, arc.boss, arc._cached_build, Rect2(arc.player.global_position - Vector2(417, 230), Vector2(834, 460)))
	_assert_true(arc.entities.enemies.size() >= 5, "Continuous spawning must spawn enemies endlessly without stopping at a wave quota")

	arc.entities.orbs.clear()
	for o_idx: int in range(ArcadeEntities.MAX_ORBS + 12):
		arc.entities._append_orb({"pos": Vector2(100.0 + float(o_idx % 8) * 10.0, 350.0), "val": 10, "tier": 1, "life": 20.0, "seed": float(o_idx)})
	var total_orb_val: int = 0
	for o_it: Dictionary in arc.entities.orbs:
		total_orb_val += int(o_it["val"])
	_assert_true(arc.entities.orbs.size() <= ArcadeEntities.MAX_ORBS and total_orb_val == (ArcadeEntities.MAX_ORBS + 12) * 10, "Orb cap must coalesce excess EGP into existing orbs without losing value")
	arc.entities.orbs.clear()

	arc.entities.particles.clear()
	arc.entities._spawn_sparks(arc.player.global_position, Color.WHITE, 180)
	_assert_true(arc.entities.particles.size() <= ArcadeEntities.MAX_PARTICLES, "Particles must enforce hard MAX_PARTICLES FPS cap")
	arc.entities.particles.clear()

	arc.run_score = 0
	arc.entities.wave_kills = 40
	arc._check_score_wave_clear()
	_assert_true(arc._wave_clear_beat <= 0.0 and not arc.draft_active, "Kills alone must NOT advance wave when run_score < threshold")
	arc.add_run_score(ArcadeEntities.get_score_for_wave(1))
	_assert_true(arc._wave_clear_beat > 0.0, "Reaching score threshold must trigger wave clear immediately even with active enemies/towers")
	arc._wave_clear_beat = 0.0
	arc.run_score = 0
	arc._start_wave(3)
	_assert_true(arc._wave_title_label.text.contains("WAVE 03"), "Wave crest must display WAVE 03 on wave 3")
	arc._start_wave(1)

	# Verify Brawlhalla haymaker stagger/stun & Pierce hit_ids multi-hit preservation
	if not arc.entities.enemies.is_empty():
		var te: Dictionary = arc.entities.enemies[0]
		var te_pos: Vector2 = te["pos"] as Vector2
		te["hp"] = 500.0
		te["max_hp"] = 500.0
		var isolated_enemies: Array[Dictionary] = [te]
		for other_te: Dictionary in arc.entities.enemies:
			if other_te != te and (other_te["pos"] as Vector2).distance_to(te_pos) > 50.0:
				isolated_enemies.append(other_te)
		arc.entities.enemies = isolated_enemies
		arc.entities.apply_melee_hit(te_pos, 40.0, Vector2.RIGHT, 20.0, 120.0, arc.arena, arc.player, arc.boss, arc._cached_build, "haymaker")
		_assert_true(float(te.get("stagger_pct", 0.0)) > 0.0 and float(te.get("stun_timer", 0.0)) >= 0.45, "Brawlhalla haymaker must inflict stagger_pct and >= 0.45s stun")
		arc.entities.player_projectiles.clear()
		arc.entities.spawn_player_shot(te_pos, Vector2.RIGHT, 10.0, 3, 0, 3, false)
		arc.entities.step_entities(0.016, arc.arena, arc.player, arc.boss, arc._cached_build, Rect2(te_pos - Vector2(300, 160), Vector2(600, 322)))
		arc.entities.step_entities(0.004, arc.arena, arc.player, arc.boss, arc._cached_build, Rect2(te_pos - Vector2(300, 160), Vector2(600, 322)))
		_assert_true(arc.entities.player_projectiles.size() == 1 and int(arc.entities.player_projectiles[0].get("pierce", 0)) == 2, "Pierce=3 projectile must consume only 1 pierce per unique enemy uid")

	# Regression tests: enemies cannot get stuck on walls, inside islands, or on phantom floor beneath decks
	var saved_enemies: Array[Dictionary] = arc.entities.enemies.duplicate(true)
	var saved_player_pos: Vector2 = arc.player.global_position
	var saved_lock: bool = arc.entities.tutorial_lock_spawns
	arc.entities.tutorial_lock_spawns = true

	# 1. No phantom floor at y=402.0 in open gap beneath decks
	arc.entities.enemies.clear()
	arc.entities._spawn_enemy_at(Vector2(0.0, 402.0), arc._cached_build, false)
	var gap_e: Dictionary = arc.entities.enemies[0]
	gap_e["kind"] = ArcadeEntities.EnemyKind.SWARMER
	gap_e["pos"] = Vector2(-5000.0, 402.0)
	gap_e["vel"] = Vector2.ZERO
	arc.player.global_position = Vector2(-5000.0, 300.0)
	for _ft: int in range(30):
		arc.entities.step_entities(0.05, arc.arena, arc.player, arc.boss, arc._cached_build, Rect2(-5400, 0, 834, 460))
		if arc.entities.enemies.is_empty():
			break
	_assert_true(arc.entities.enemies.is_empty(), "Enemy dropped in gap at y=402 must fall past FALL_DEATH_Y, not get caught on phantom floor")

	# 2. Solid island push-out
	var target_isl_rect := Rect2()
	for c_key: int in arc.arena.chunks.keys():
		var c_dict: Dictionary = arc.arena.chunks[c_key]
		var isls: Array = c_dict.get("islands", [])
		if not isls.is_empty():
			target_isl_rect = (isls[0] as Dictionary)["rect"] as Rect2
			break
	_assert_true(target_isl_rect.size.x > 40.0, "Expected at least one solid island rect for collision regression test")
	arc.entities.enemies.clear()
	arc.entities._spawn_enemy_at(target_isl_rect.get_center(), arc._cached_build, false)
	var in_e: Dictionary = arc.entities.enemies[0]
	in_e["kind"] = ArcadeEntities.EnemyKind.SHIELD_WARDEN
	in_e["pos"] = target_isl_rect.position + Vector2(18.0, 22.0)
	in_e["vel"] = Vector2.ZERO
	arc.player.global_position = target_isl_rect.position + Vector2(-80.0, -14.0)
	arc.entities.step_entities(0.016, arc.arena, arc.player, arc.boss, arc._cached_build, Rect2(target_isl_rect.position - Vector2(300, 200), Vector2(834, 460)))
	var pushed_pos: Vector2 = arc.entities.enemies[0]["pos"] as Vector2
	_assert_true(not target_isl_rect.grow(-0.5).has_point(pushed_pos), "Enemy placed inside solid island must be pushed completely outside (got %s in %s)" % [str(pushed_pos), str(target_isl_rect)])

	# 3. Wall-ahead vault onto adjacent elevated island
	var found_step_pair: bool = false
	var step_low_rect := Rect2()
	var step_high_rect := Rect2()
	for c_key2: int in arc.arena.chunks.keys():
		var isls2: Array = (arc.arena.chunks[c_key2] as Dictionary).get("islands", [])
		for i_a: int in range(isls2.size()):
			var ra: Rect2 = (isls2[i_a] as Dictionary)["rect"] as Rect2
			for i_b: int in range(isls2.size()):
				if i_a == i_b:
					continue
				var rb: Rect2 = (isls2[i_b] as Dictionary)["rect"] as Rect2
				if rb.position.y < ra.position.y - 24.0 and rb.position.x > ra.end.x - 10.0 and rb.position.x - ra.end.x < 40.0:
					step_low_rect = ra
					step_high_rect = rb
					found_step_pair = true
					break
			if found_step_pair:
				break
		if found_step_pair:
			break
	if found_step_pair:
		arc.entities.enemies.clear()
		arc.entities._spawn_enemy_at(Vector2(step_low_rect.end.x - 12.0, step_low_rect.position.y - 7.0), arc._cached_build, false)
		var v_e: Dictionary = arc.entities.enemies[0]
		v_e["kind"] = ArcadeEntities.EnemyKind.SHIELD_WARDEN
		v_e["pos"] = Vector2(step_high_rect.position.x - 10.0, step_low_rect.position.y - 8.0)
		v_e["vel"] = Vector2(60.0, 0.0)
		v_e["grounded"] = true
		v_e["jump_cd"] = 0.0
		arc.player.global_position = Vector2(step_high_rect.position.x + 80.0, step_high_rect.position.y - 14.0)
		arc.entities.step_entities(0.016, arc.arena, arc.player, arc.boss, arc._cached_build, Rect2(step_low_rect.position - Vector2(100, 220), Vector2(834, 460)))
		_assert_true(float(arc.entities.enemies[0]["vel"].y) < -150.0, "Grounded enemy facing elevated island wall must vault upward (got vel.y=%.1f)" % float(arc.entities.enemies[0]["vel"].y))

	# 4. Sniper Drone pushed out & steers upward when inside/beneath an island
	arc.entities.enemies.clear()
	arc.entities._spawn_enemy_at(target_isl_rect.get_center(), arc._cached_build, false)
	var sd_e: Dictionary = arc.entities.enemies[0]
	sd_e["kind"] = ArcadeEntities.EnemyKind.SNIPER_DRONE
	sd_e["pos"] = target_isl_rect.position + Vector2(20.0, target_isl_rect.size.y - 4.0)
	sd_e["vel"] = Vector2(0.0, 20.0)
	arc.player.global_position = target_isl_rect.position + Vector2(120.0, -80.0)
	arc.entities.step_entities(0.016, arc.arena, arc.player, arc.boss, arc._cached_build, Rect2(target_isl_rect.position - Vector2(200, 220), Vector2(834, 460)))
	var sd_pos: Vector2 = arc.entities.enemies[0]["pos"] as Vector2
	var sd_vel: Vector2 = arc.entities.enemies[0]["vel"] as Vector2
	_assert_true(not target_isl_rect.grow(-0.5).has_point(sd_pos) and sd_vel.y < 0.0, "Sniper Drone inside/under island must be pushed out and steer upward (pos=%s vel=%s)" % [str(sd_pos), str(sd_vel)])

	arc.entities.enemies = saved_enemies
	arc.player.global_position = saved_player_pos
	arc.entities.tutorial_lock_spawns = saved_lock

	# Verify Adaptive Endless Vitality + Regenerating Shield + Kill Siphon
	arc.player.invuln_timer = 0.0
	arc.player.dash_timer = 0.0
	_assert_true(is_equal_approx(arc.player.hp, 100.0) and is_equal_approx(arc.player.shield, 40.0), "Player must initialize with 100 HP + 40 Shield")
	arc.player.take_hit(25.0, Vector2.RIGHT)
	_assert_true(is_equal_approx(arc.player.shield, 15.0) and is_equal_approx(arc.player.hp, 100.0), "Shield must absorb incoming damage before Vitality HP")
	arc.player.invuln_timer = 0.0
	arc.player.dash_timer = 0.0
	arc.player.take_hit(30.0, Vector2.RIGHT)
	_assert_true(is_equal_approx(arc.player.shield, 0.0) and is_equal_approx(arc.player.hp, 85.0), "Overflow damage after Shield breaks must spill into Vitality HP")
	arc.player.apply_siphon_on_kill(2, false)
	_assert_true(arc.player.hp > 85.0 and arc.player.shield > 0.0, "Enemy kill siphon must replenish both HP and Shield")

	# Test Limited Orb Carrying Slots & Crystal Tower Bank
	for o_i: int in range(6):
		arc.player.collect_staged_orb(15)
	_assert_true(not arc.player.can_accept_orb(), "Player carrying slots must cap cleanly at max_orb_slots")
	if not arc.entities.towers.is_empty():
		arc.entities._damage_tower(arc.entities.towers[0], 9999.0, arc.arena, arc.player, arc.card_system.compute_build())
		_assert_true(arc.player.staged_orbs.is_empty() and arc.run_pot_egp > 0, "Shattering Crystal Tower must bank staged orbs into Run Pot")

	# Test Auto-Aim target acquisition & Projectile Cap guardrail
	var aim_info: Dictionary = arc.entities.get_auto_aim_target(arc.player.global_position, arc.boss)
	_assert_true(arc.player.auto_aim_enabled and bool(aim_info.get("valid", false)), "Smart Auto-Aim failed to lock onto active threat")

	# Verify pure Brawlhalla mode: NO permanent auto-fire when unarmed, weapon pickups grant limited time/ammo
	arc.entities.player_projectiles.clear()
	arc.player.clear_temp_weapon()
	arc.player.auto_aim_enabled = true
	arc.player.set_auto_aim_target(arc.player.global_position + Vector2(60.0, 0.0), true, false)
	arc.player.fire_cooldown = 0.0
	arc.player.step_player(0.016, arc.arena)
	_assert_true(arc.entities.player_projectiles.is_empty(), "Pure Brawlhalla mode must NOT auto-fire permanent guns while unarmed")
	arc.player.equip_temp_weapon("sky_bow", 10.0, 12)
	_assert_true(arc.player.equipped_weapon == "sky_bow" and arc.player.weapon_ammo == 12, "Weapon pickup must equip sky_bow with 12 ammo")
	arc.player._perform_shoot()
	_assert_true(arc.player.weapon_ammo == 11 and arc.entities.player_projectiles.size() > 0, "Firing temp weapon must consume ammo and spawn projectiles")
	arc.player.clear_temp_weapon()

	# Verify Eastward & Vertical Sky escalation tiers and SKY_ARCHER spawning
	_assert_true(arc.arena.get_east_tier(0.0) == 0 and arc.arena.get_east_tier(2000.0) >= 2, "East tier must scale up moving eastward")
	_assert_true(arc.arena.get_altitude_tier(350.0) == 0 and arc.arena.get_altitude_tier(150.0) == 1 and arc.arena.get_altitude_tier(40.0) == 2, "Sky altitude tier must scale upward")
	arc.entities.enemies.clear()
	arc.entities._spawn_enemy_at(Vector2(1800.0, 40.0), arc._cached_build, false, ArcadeEntities.EnemyKind.SKY_ARCHER)
	_assert_true(arc.entities.enemies.size() == 1 and int(arc.entities.enemies[0]["kind"]) == ArcadeEntities.EnemyKind.SKY_ARCHER and float(arc.entities.enemies[0]["reward_mult"]) > 1.8, "East+Sky SKY_ARCHER must grant stacked reward multiplier")

	# Verify non-static choreographed Boss movement
	arc.debug_spawn_boss(0)
	var b_start: Vector2 = arc.boss.get_boss_anchor()
	for _bt: int in range(18):
		arc.boss.step_boss(0.05, arc.camera_2d.position)
	_assert_true(arc.boss.get_boss_anchor().distance_to(b_start) > 10.0, "Boss must patrol/choreograph instead of staying statically locked to camera center")
	arc.boss.dismiss_boss()

	# Verify Brawlhalla Domino Bowling Knockback transfers damage and stun on fast collisions
	var bowl_base: Vector2 = arc.player.global_position + Vector2(120.0, 0.0)
	bowl_base.y = arc.player.global_position.y - 40.0
	var bowl_a := {
		"uid": 9901, "pos": bowl_base, "vel": Vector2(260.0, 0.0), "kind": 0, "hp": 100.0, "max_hp": 100.0,
		"speed": 42.0, "stagger_pct": 0.0, "kb_resist": 0.0, "stun_timer": 0.4, "splat_cd": 0.0, "bowl_cd": 0.0,
		"facing": 1.0, "turn_cd": 0.0, "windup_timer": 0.0, "aim_dir": Vector2.RIGHT, "attack_cd": 2.0,
		"primed": false, "fuse_timer": 0.0, "is_elite": false, "flash": 0.0, "hop_cd": 2.0,
	}
	var bowl_b := {
		"uid": 9902, "pos": bowl_base + Vector2(8.0, 0.0), "vel": Vector2.ZERO, "kind": 0, "hp": 100.0, "max_hp": 100.0,
		"speed": 42.0, "stagger_pct": 0.0, "kb_resist": 0.0, "stun_timer": 0.0, "splat_cd": 0.0, "bowl_cd": 0.0,
		"facing": -1.0, "turn_cd": 0.0, "windup_timer": 0.0, "aim_dir": Vector2.LEFT, "attack_cd": 2.0,
		"primed": false, "fuse_timer": 0.0, "is_elite": false, "flash": 0.0, "hop_cd": 2.0,
	}
	arc.entities.enemies.append(bowl_a)
	arc.entities.enemies.append(bowl_b)
	arc.entities.step_entities(0.02, arc.arena, arc.player, arc.boss, arc._cached_build, Rect2(arc.player.global_position - Vector2(417.0, 230.0), Vector2(834.0, 460.0)))
	_assert_true(float(bowl_b.get("hp", 100.0)) < 100.0 and float(bowl_b.get("stun_timer", 0.0)) > 0.0, "Domino Bowling must damage and stun bystander enemies hit by a launched foe")
	arc.entities.enemies.erase(bowl_a)
	arc.entities.enemies.erase(bowl_b)

	for s_i: int in range(70):
		arc.entities.spawn_player_shot(Vector2.ZERO, Vector2.RIGHT, 10.0, 1)
	_assert_true(arc.entities.player_projectiles.size() <= CardSystem.MAX_ACTIVE_PROJECTILES, "Player projectile count exceeded hard FPS cap!")

	# Test all 5 Math-Art Background Bosses sit high in upper sky, emit fair hazards & suffer Tower Shockwave
	for boss_idx: int in range(5):
		arc.debug_spawn_boss(boss_idx)
		_assert_true(arc.boss.active and int(arc.boss.current_type) == boss_idx, "Math-Art Boss %d failed to activate" % boss_idx)
		_assert_true(arc.boss.get_boss_anchor().y < arc.boss.camera_center.y - 50.0, "Boss %d must frame high in upper sky without blocking playfield" % boss_idx)
		var saw_hazard: bool = false
		for f_i: int in range(22):
			arc.boss.step_boss(0.22, Vector2(240.0, 135.0))
			if not arc.boss.active_hazards.is_empty():
				saw_hazard = true
		_assert_true(saw_hazard, "Math-Art Boss %d failed to emit procedural attack hazards" % boss_idx)
		var pot_before: int = arc.run_pot_egp
		arc.boss.damage_boss(9999.0)
		_assert_true(not arc.boss.active and arc.run_pot_egp > pot_before, "Defeating Boss %d failed to reward Run Pot EGP" % boss_idx)

	# Verify Wave 2 breathes without a Boss, and Boss #1 debuts on Wave 3
	arc._start_wave(2)
	_assert_true(not arc.boss.active, "Wave 2 must NOT spawn a Boss (Boss #1 belongs on Wave 3)")
	arc._start_wave(3)
	_assert_true(arc.boss.active, "Wave 3 must spawn Boss #1")
	arc.boss.dismiss_boss()

	# Test Wave 1 Fast-Draft progressive disclosure & clean HUD isolation
	arc._start_wave(1)
	arc.run_score = 0
	arc.open_wave_draft()
	_assert_true(arc.draft_active and arc.draft_cards_row.get_child_count() == 2, "Wave 1 draft overlay failed to show 2 choices")
	_assert_true(not arc.retro_hud.visible and arc.draft_scrim.visible, "DraftOverlay must hide RetroHUD and show DraftScrim")
	_assert_true(arc._stat_upgrade_panel != null and not arc._stat_upgrade_panel.visible, "Wave 1 Draft must hide Pot Stat strip for clean beginner onboarding")
	_assert_true(not arc.forge_button.visible, "Draft with <2 cards must hide Blood Forge button")

	arc.queue_free()
	await process_frame

	print("Suite 5 OK: Streaming Archipelago, Tower Banking, Projectile Cap & All 5 Math-Art Bosses")
	_suites_passed += 1


func _test_outfit_hunt_and_overtime_ending() -> void:
	var gs: Node = root.get_node("GameState")
	gs.reset_run(gs.Difficulty.HARD)
	gs.deposit_arcade_pot(260)
	_assert_true(gs.burn_clothes_egp(40), "Burn clothes EGP failed")
	_assert_true(gs.buy_outfit_piece("formal_suit"), "Should afford Tailored Navy Suit with remaining 220 EGP")
	gs.record_arcade_progress(4, 2)
	gs.tick_global_clock(250.0) # Forces STOOD_UP overtime tier

	var shop_packed: PackedScene = load("res://scenes/shop/outfit_hunt.tscn") as PackedScene
	var shop: Node = shop_packed.instantiate()
	root.add_child(shop)
	await process_frame
	_assert_true(shop._scene_buttons.size() == 10, "OutfitHunt should place 9 clothes + sweets box")
	shop.queue_free()
	await process_frame

	var end_packed: PackedScene = load("res://scenes/endings/family_ending.tscn") as PackedScene
	var ending: Node = end_packed.instantiate()
	root.add_child(ending)
	await process_frame
	_assert_true(ending.backdrop != null and ending.backdrop.visible, "FamilyEnding must restore stylized 2D Backdrop25D salon")
	_assert_true(ending.youssef_rig is PortraitRig and ending.baba_rig is PortraitRig and ending.mama_rig is PortraitRig and ending.farah_rig is PortraitRig, "FamilyEnding must render animated 2D PortraitRig family members")
	ending._on_ending_cutscene_finished()
	await process_frame
	_assert_true("STOOD THEM UP" in ending.ending_label.text, "Overtime STOOD_UP banner missing from ending title")
	_assert_true("Merged EGP Burned: 40" in ending.stats_label.text, "Forge burn stat missing from ending stats")
	_assert_true(ending._bento_root != null and ending._bento_root.visible and ending._bento_cards.size() == 4, "FamilyEnding must render 4-tile Bento Verdict screen")
	ending._trigger_insert_and_menu()
	await process_frame
	_assert_true(ending._insert_overlay != null and ending._insert_overlay.visible and ending._insert_overlay._cells.size() >= 9, "EndingInsertOverlay must render all 9 alignment cells")
	ending._insert_overlay.snap_to_complete()
	var tk_chk: String = ending._current_ending_key
	var shroud_chk: ColorRect = ending._insert_overlay._cell_dim_overlays.get(tk_chk)
	_assert_true(shroud_chk != null and not shroud_chk.visible, "Earned ending cell must be lit (not darkened) after 3x3 insertion")
	ending.queue_free()
	await process_frame

	# Secret ending cooldown gate: entering while ANY drug effect cools down -> "secret_high"!
	var gs_d: Node = root.get_node("GameState")
	var prev_sec: bool = bool(gs_d.get("secret_high_unlocked"))
	gs_d.activate_drug_effect("espresso", 90.0)
	gs_d.activate_drug_effect("herbal_smoke", 120.0)
	_assert_true(gs_d.is_on_drugs() and gs_d.get_ending_key() == "secret_high", "Active drug cooldown must override ending to secret_high")
	gs_d._process(95.0)
	_assert_true(gs_d.get_drug_cooldown("espresso") <= 0.0 and gs_d.get_drug_cooldown("herbal_smoke") > 0.0 and gs_d.is_on_drugs(), "Espresso must expire at 90s while Mint-Shisha remains active at 95s")
	var fe_s: GDScript = load("res://scenes/endings/family_ending.gd") as GDScript
	var pkg_s: Dictionary = fe_s.call("build_ending_package", true)
	_assert_true(str(pkg_s.get("key", "")) == "secret_high" and bool(gs_d.get("secret_high_unlocked")) and not gs_d.unlocked_endings.has("secret_high"), "secret_high must unlock separately from the 9-grid count")
	_assert_true(ResourceLoader.exists(str(pkg_s.get("art_path", ""))), "ending_secret_high.png must exist and be loadable")
	gs_d._process(30.0)
	_assert_true(not gs_d.is_on_drugs() and gs_d.get_ending_key() != "secret_high", "Once all drug cooldowns expire, normal alignment ending must restore")
	gs_d.set("secret_high_unlocked", prev_sec)
	gs_d._save_persistent_profile()

	print("Suite 6 OK: OutfitHunt & FamilyEnding Overtime / Merge-Burn Integration")
	_suites_passed += 1


func _test_menu_usability_and_settings() -> void:
	# 1. SettingsManager persistence, defaults, and jump key conflict fix
	var sm: Node = root.get_node_or_null("SettingsManager")
	_assert_true(sm != null, "SettingsManager autoload missing")
	if sm != null:
		sm.reset_to_defaults(false)
		sm.reduce_flashes = true
		sm.relaxed_draft_timer = true
		sm.master_volume = 0.42
		sm.save_settings()
		sm.master_volume = 0.99
		sm.load_settings()
		_assert_true(sm.reduce_flashes and sm.relaxed_draft_timer, "SettingsManager failed to persist accessibility flags")
		_assert_true(absf(sm.master_volume - 0.42) < 0.01, "SettingsManager failed to persist master_volume")
		sm.reset_to_defaults(true)

	var jump_has_w: bool = false
	for ev: InputEvent in InputMap.action_get_events("jump"):
		if ev is InputEventKey and int((ev as InputEventKey).physical_keycode) == KEY_W:
			jump_has_w = true
	_assert_true(not jump_has_w, "jump action must not bind KEY_W (conflicts with 3D forward movement)")
	for act_and_arrow: Array in [["move_up", KEY_UP], ["move_left", KEY_LEFT]]:
		var act_n: String = str(act_and_arrow[0])
		var arrow_k: int = int(act_and_arrow[1])
		for ev: InputEvent in InputMap.action_get_events(act_n):
			if ev is InputEventKey:
				var kc: int = int((ev as InputEventKey).keycode)
				var pkc: int = int((ev as InputEventKey).physical_keycode)
				_assert_true(kc != arrow_k and pkc != arrow_k, "%s must not bind Arrow keys (reserved for 3D camera orbit)" % act_n)

	# 2. SettingsMenu, HowToPlayMenu, EndingsGallery instantiate & open/close cleanly
	for overlay_path: String in ["res://ui/settings_menu.tscn", "res://ui/how_to_play_menu.tscn", "res://ui/endings_gallery.tscn"]:
		var packed: PackedScene = load(overlay_path) as PackedScene
		_assert_true(packed != null, "Failed to load %s" % overlay_path)
		var inst: Node = packed.instantiate()
		root.add_child(inst)
		await process_frame
		inst.open()
		_assert_true(inst.is_open(), "%s failed to open" % overlay_path)
		inst.close()
		_assert_true(not inst.is_open(), "%s failed to close" % overlay_path)
		inst.queue_free()
		await process_frame

	# 2.5 Verify CutsceneBox shows only the active speaker portrait & SharedHUD avoids "Zone:" prefix
	var hud_packed: PackedScene = load("res://ui/shared_hud.tscn") as PackedScene
	var hud: Node = hud_packed.instantiate()
	root.add_child(hud)
	await process_frame
	hud.set_zone_text("El-Anaqa Boutique")
	_assert_true(hud.zone_label.text == "El-Anaqa Boutique", "SharedHUD must display clean zone text without Zone: prefix")
	hud.queue_free()
	await process_frame

	var cb_packed: PackedScene = load("res://ui/cutscene_box.tscn") as PackedScene
	var cb: Node = cb_packed.instantiate()
	root.add_child(cb)
	await process_frame
	var test_beats: Array[Dictionary] = [
		{"speaker": "Youssef", "side": "left", "char": PortraitRig.Character.YOUSSEF, "emotion": PortraitRig.Emotion.HAPPY, "text": "Test 1"},
		{"speaker": "Ammo Sayed", "side": "right", "char": PortraitRig.Character.AMMO_SAYED, "emotion": PortraitRig.Emotion.PROUD, "text": "Test 2"},
	]
	cb.play_beats(test_beats)
	_assert_true(cb.left_frame.visible and not cb.right_frame.visible, "CutsceneBox must hide inactive right portrait on left speaker line")
	cb._index = 1
	cb._show_current_beat()
	_assert_true(cb.right_frame.visible and not cb.left_frame.visible, "CutsceneBox must hide inactive left portrait on right speaker line")
	cb.queue_free()
	await process_frame

	# Verify bilingual Loc EN/AR toggle, Cairo-Bold fallback, Alley Dealer state & Reset Album fix
	var loc_node: Node = root.get_node_or_null("Loc")
	_assert_true(loc_node != null, "Loc autoload must be registered")
	loc_node.call("set_lang", "ar")
	_assert_true(bool(loc_node.call("is_ar")) and str(loc_node.call("t", "callout_objection")) == "إعتراض!", "Arabic localization must resolve Ace Attorney callouts")
	loc_node.call("set_lang", "en")
	var disp_f: Font = CyberTheme.get_display_font()
	_assert_true(disp_f is FontFile and not (disp_f as FontFile).fallbacks.is_empty(), "ChakraPetch display font must attach Cairo-Bold Arabic fallback")
	var gs_chk: Node = root.get_node("GameState")
	gs_chk.reset_unlocked_endings()
	var fe_scr: GDScript = load("res://scenes/endings/family_ending.gd") as GDScript
	var _pkg_no_rec: Dictionary = fe_scr.call("build_ending_package", false)
	_assert_true(gs_chk.get_unlocked_ending_count() == 0, "build_ending_package(false) must NOT re-unlock ending after album reset")
	_assert_true(not str(_pkg_no_rec.get("art_path", "")).is_empty() and ResourceLoader.exists(str(_pkg_no_rec.get("art_path", ""))), "Ending package must point to an existing unique ending PNG asset")
	gs_chk.reset_run(gs_chk.Difficulty.MEDIUM)
	_assert_true(not gs_chk.discovered_alley_dealer and not gs_chk.dealer_espresso_buff, "reset_run must clear Hidden Alley Dealer state")

	# 3. PauseMenu coverage across all gameplay/call/ending scenes & no stale Z Undo hint
	for scene_path: String in [
		"res://scenes/menus/intro_bento.tscn",
		"res://scenes/menus/phone_call.tscn",
		"res://scenes/overworld/cairo_street_3d.tscn",
		"res://scenes/overworld/net_cafe_3d.tscn",
		"res://scenes/overworld/boutique_3d.tscn",
		"res://scenes/overworld/family_salon_3d.tscn",
		"res://scenes/arcade/cafe_arcade.tscn",
		"res://scenes/shop/outfit_hunt.tscn",
		"res://scenes/endings/family_ending.tscn",
	]:
		var sc_packed: PackedScene = load(scene_path) as PackedScene
		var sc: Node = sc_packed.instantiate()
		root.add_child(sc)
		await process_frame
		var pm: Node = sc.get_node_or_null("PauseMenu")
		_assert_true(pm != null, "%s must include PauseMenu" % scene_path)
		if pm != null:
			_assert_true(not ("Z Undo" in pm.controls_hint.text), "%s PauseMenu still has stale Z Undo hint" % scene_path)
			if scene_path.ends_with("cafe_arcade.tscn"):
				_assert_true(pm.menu_root.theme == sc._retro_theme, "CafeArcade must apply _retro_theme to PauseMenu menu_root")
		sc.queue_free()
		await process_frame

	# 4. CafeArcade Cash-Out modal preserves staged orbs on Cancel and displays Wipe Summary on defeat
	var gs: Node = root.get_node("GameState")
	gs.reset_run(gs.Difficulty.MEDIUM)
	var arc_packed: PackedScene = load("res://scenes/arcade/cafe_arcade.tscn") as PackedScene
	var arc: Node = arc_packed.instantiate()
	root.add_child(arc)
	await process_frame
	arc.player.collect_staged_orb(25)
	arc.pot_spent_on_stats = 100
	arc._request_leave_arcade()
	_assert_true(arc.confirm_dialog.visible and arc.player.staged_orbs.size() == 1, "Opening Cash-Out modal must NOT drain staged orbs before confirm")
	_assert_true("+40 STAT REBATE" in arc.confirm_dialog.body_label.text, "Cash-Out preview must show 40% Stat Investment Rebate (+40 STAT REBATE)")
	arc.confirm_dialog._on_cancel_pressed()
	_assert_true(not arc.confirm_dialog.visible and arc.player.staged_orbs.size() == 1, "Canceling Cash-Out modal must preserve staged orbs")
	arc.run_pot_egp = 100
	arc._on_player_wiped(25)
	_assert_true(arc._wipe_overlay_visible and arc._wipe_layer.visible, "Player wipe must show Wipe Summary overlay instead of silently changing scenes")
	_assert_true(gs.egp_balance == 45, "Player wipe must salvage 45% of Run Pot EGP")
	arc.queue_free()
	await process_frame

	# 5. GameState outfit refund restores wallet balance without inflating total_egp_earned
	gs.reset_run(gs.Difficulty.MEDIUM)
	gs.deposit_arcade_pot(200)
	_assert_true(gs.buy_outfit_piece("formal_suit"), "Should buy formal_suit")
	_assert_true(gs.egp_balance == 10 and gs.refund_outfit_piece("formal_suit"), "Should refund formal_suit cleanly")
	_assert_true(gs.egp_balance == 200 and not gs.has_outfit_piece("formal_suit"), "Refund must restore 190 EGP and remove ownership")

	print("Suite 7 OK: Settings Persistence, Menu Overlays, Pause Coverage, Orb Safety & Wipe Summary")
	_suites_passed += 1
