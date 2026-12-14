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
	var street_packed: PackedScene = load("res://scenes/overworld/cairo_street_3d.tscn") as PackedScene
	_assert_true(street_packed != null, "Failed to load cairo_street_3d.tscn")
	var street: Node = street_packed.instantiate()
	root.add_child(street)
	await process_frame
	await process_frame

	_assert_true(street.player != null and street.player is Player3D, "3D Youssef player did not spawn")
	_assert_true(street.player.model_root.get_child_count() > 0, "3D Youssef CC0 .glb character rig did not attach")
	_assert_true(street._zones.size() >= 3, "CairoStreet3D missing interactive zones (cabinet, Ammo Sayed, boutique)")
	street.player._physics_process(0.016)
	street._process(0.016)
	street.queue_free()
	await process_frame

	print("Suite 3 OK: 3D Cairo Street & Cyber Café Overworld")
	_suites_passed += 1


func _test_card_system_caps_and_forge() -> void:
	var gs: Node = root.get_node("GameState")
	gs.reset_run(gs.Difficulty.MEDIUM)
	var cs := CardSystem.new()
	_assert_true(cs.catalog.size() >= 24, "Expected at least 24 cards in data/arcade_cards.json")

	# Verify Hick's Law draft count progression (2 -> 3 -> 4 -> 5)
	_assert_true(CardSystem.get_draft_choice_count(1) == 2, "Wave 1 must show 2 cards")
	_assert_true(CardSystem.get_draft_choice_count(2) == 3, "Wave 2 must show 3 cards")
	_assert_true(CardSystem.get_draft_choice_count(3) == 4, "Wave 3 must show 4 cards")
	_assert_true(CardSystem.get_draft_choice_count(4) == 5, "Wave 4+ must cap at 5 cards")

	# Stack 10 projectile/rate cards and verify bullet-hell performance guardrail
	for i: int in range(10):
		cs.add_card({"id": "scatter_%d" % i, "name": "Scatter", "stats": {"multishot_add": 1, "attack_speed_mult": 0.4}})
	var b: Dictionary = cs.compute_build()
	_assert_true(int(b["multishot"]) == CardSystem.MAX_MULTISHOT, "Multishot failed hard cap clamp at %d" % CardSystem.MAX_MULTISHOT)
	_assert_true(float(b["fire_cooldown"]) >= CardSystem.MIN_FIRE_COOLDOWN, "Fire cooldown violated minimum cap")

	# Card Forge: sacrifice Clothes Wallet EGP to merge 2 cards into CORRUPTED Tier-II
	gs.deposit_arcade_pot(120)
	var before_wallet: int = gs.egp_balance
	var cost: int = cs.get_next_merge_cost()
	var fused: Dictionary = cs.forge_merge(0, 1)
	_assert_true(not fused.is_empty() and str(fused.get("category", "")) == "CORRUPTED", "Forge merge failed to create CORRUPTED card")
	_assert_true(gs.egp_balance == before_wallet - cost, "Forge merge must deduct permanent Clothes Wallet EGP")
	_assert_true(gs.egp_burned_on_merges == cost, "Forge merge must record egp_burned_on_merges")

	print("Suite 4 OK: Hick's Law Draft, Projectile Guardrail & Card Forge Sacrifice")
	_suites_passed += 1


func _test_arcade_streaming_combat_and_bosses() -> void:
	var gs: Node = root.get_node("GameState")
	gs.reset_run(gs.Difficulty.MEDIUM)
	gs.deposit_arcade_pot(150)

	var arc_packed: PackedScene = load("res://scenes/arcade/cafe_arcade.tscn") as PackedScene
	_assert_true(arc_packed != null, "Failed to load cafe_arcade.tscn")
	var arc: Node = arc_packed.instantiate()
	root.add_child(arc)
	await process_frame
	await process_frame

	_assert_true(arc.arena.chunks.size() >= 4, "Streaming Archipelago must initialize >= 4 floating island chunks")
	# Simulate player advancing right and verify new chunks stream ahead while old chunks eventually cull
	for step_i: int in range(25):
		arc.arena.update_streaming(float(step_i) * 90.0, 0.25)
	_assert_true(arc.arena.next_chunk_index > 6, "Streaming Archipelago did not extend ahead")

	# Verify Adaptive Endless Vitality + Regenerating Shield + Kill Siphon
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

	# Test Fast-Draft opens cleanly with Hick's Law card buttons
	arc.open_wave_draft()
	_assert_true(arc.draft_active and arc.draft_cards_row.get_child_count() == 2, "Wave 1 draft overlay failed to show 2 choices")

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
	var salon_tex: TextureRect = ending.get_node_or_null("%SalonBackdropTex") as TextureRect
	_assert_true(salon_tex != null and salon_tex.texture != null, "FamilyEnding must mount painted salon_backdrop texture")
	ending._on_ending_cutscene_finished()
	_assert_true("STOOD THEM UP" in ending.ending_label.text, "Overtime STOOD_UP banner missing from ending title")
	_assert_true("Merged EGP Burned: 40" in ending.stats_label.text, "Forge burn stat missing from ending stats")
	ending.queue_free()
	await process_frame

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

	# 3. PauseMenu coverage across all gameplay/call/ending scenes & no stale Z Undo hint
	for scene_path: String in [
		"res://scenes/menus/phone_call.tscn",
		"res://scenes/overworld/cairo_street_3d.tscn",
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
	arc._request_leave_arcade()
	_assert_true(arc.confirm_dialog.visible and arc.player.staged_orbs.size() == 1, "Opening Cash-Out modal must NOT drain staged orbs before confirm")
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
