extends SceneTree
## Automated headless playtest suite for Cyber Proposal (Godot 4.7.2).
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

	var sfx := root.get_node_or_null("SfxSynth")
	if sfx != null:
		sfx.muted = true

	await _test_ant_grid_reversibility()
	await _test_mg01_autopilot_solvability()
	await _test_mg06_rewind_run_solvability()
	await _test_mg02_ripple_fire()
	await _test_mg03_color_code()
	await _test_mg04_frequency_overload()
	await _test_mg05_deadmans_lane()
	_test_economy_and_all_9_endings()

	if _failures.is_empty() and _suites_passed == 8:
		print("ALL PLAYTEST CHECKS PASSED (8/8 suites)")
		quit(0)
	else:
		print("PLAYTEST FAILURES: ", _failures.size(), " | SUITES PASSED: ", _suites_passed, "/8")
		for f: String in _failures:
			print("  - ", f)
		quit(1)


func _test_ant_grid_reversibility() -> void:
	var grid := AntGrid.new()
	grid.grid_size = Vector2i(14, 9)
	grid.set_charged(Vector2i(6, 4), true)
	grid.set_charged(Vector2i(7, 4), true)
	grid.set_charged(Vector2i(7, 5), true)

	var init_pos := Vector2i(6, 4)
	var init_dir := Vector2i.RIGHT

	var predicted: Array[Vector2i] = grid.predict_path(init_pos, init_dir, 6)
	_assert_true(predicted.size() >= 2, "AntGrid.predict_path returned empty")
	# Ensure predict_path did NOT mutate grid state
	_assert_true(grid.is_charged(Vector2i(6, 4)) == true, "predict_path mutated cell state")

	var pos := init_pos
	var dir := init_dir
	for i: int in range(25):
		var res: Dictionary = grid.step_ant(pos, dir)
		pos = Vector2i(res["pos"])
		dir = Vector2i(res["dir"])
		if i < predicted.size() - 1:
			_assert_true(pos == predicted[i + 1], "step_ant diverged from predict_path at step %d" % i)

	for i: int in range(25):
		var rev: Dictionary = grid.step_ant_reverse(pos, dir)
		pos = Vector2i(rev["pos"])
		dir = Vector2i(rev["dir"])

	_assert_true(pos == init_pos, "AntGrid reverse pos mismatch: got %s expected %s" % [pos, init_pos])
	_assert_true(dir == init_dir, "AntGrid reverse dir mismatch: got %s expected %s" % [dir, init_dir])
	_assert_true(grid.is_charged(Vector2i(6, 4)) == true, "AntGrid reverse cell (6,4) mismatch")
	_assert_true(grid.is_charged(Vector2i(7, 5)) == true, "AntGrid reverse cell (7,5) mismatch")
	grid.free()
	_suites_passed += 1
	print("[PASS] AntGrid reversibility & predict_path")


func _test_mg01_autopilot_solvability() -> void:
	var gs := root.get_node("GameState")
	gs.reset_run(gs.Difficulty.NORMAL)
	var packed := load("res://scenes/minigames/01_autopilot_route/autopilot_route.tscn") as PackedScene
	var mg := packed.instantiate()
	root.add_child(mg)
	await process_frame

	# Test collision-aware predict_route_info & anti-farm persistence
	var thaz: Array[Vector2i] = [Vector2i(3, 6)]
	var tcoins: Array[Vector2i] = []
	var init_route: Dictionary = mg.ant_grid.predict_route_info(mg._ship_cell, mg._ship_dir, 20, thaz, Vector2i(10, 4), tcoins)
	_assert_true(Vector2i(init_route["crash_cell"]) == Vector2i(3, 6), "MG01 radar failed to detect Warden crash at (3,6)")

	var solutions: Array[Array] = [
		[Vector2i(3, 5), Vector2i(7, 5)],
		[Vector2i(3, 6), Vector2i(6, 5), Vector2i(9, 4)],
		[Vector2i(2, 3), Vector2i(4, 5), Vector2i(8, 6)],
	]

	for st_idx: int in range(3):
		_assert_true(mg._stage_idx == st_idx, "MG01 unexpected stage %d vs %d" % [mg._stage_idx, st_idx])
		for click_cell: Vector2i in solutions[st_idx]:
			mg._try_toggle_cell(click_cell)
		mg._toggle_launch()
		var guard: int = 0
		while mg._stage_idx == st_idx and mg.is_running and guard < 40:
			mg._advance_ship()
			guard += 1
		if st_idx < 2:
			_assert_true(mg._stage_idx == st_idx + 1, "MG01 stage %d failed to reach exit (guard=%d)" % [st_idx, guard])
		else:
			_assert_true(not mg.is_running, "MG01 final stage failed to complete minigame")

	var final_egp: int = mg.earned_egp
	_assert_true(final_egp > 0 and final_egp < 300, "MG01 rebalanced EGP out of expected range: %d" % final_egp)
	mg.queue_free()
	await process_frame
	_suites_passed += 1
	print("[PASS] MG01 Autopilot Route (radar collision + 3/3 stages solved, %d EGP)" % final_egp)


func _test_mg06_rewind_run_solvability() -> void:
	var gs := root.get_node("GameState")
	gs.reset_run(gs.Difficulty.NORMAL)
	var packed := load("res://scenes/minigames/06_rewind_run/rewind_run.tscn") as PackedScene
	var mg := packed.instantiate()
	root.add_child(mg)
	await process_frame

	# Stage 1: Hit Chrono-Switch (3,4), trigger ambush at (3,5), prove crash lockout, rewind to (3,4) with gate still open!
	for _i: int in range(5):
		mg._step_forward()
	_assert_true(mg._gate_unlocked, "MG06 Stage 1 Chrono-Switch (3,4) did not unlock gate")
	_assert_true(mg._is_crashed, "MG06 Stage 1 did not lock crashed state on Warden (3,5)")
	var crashed_cell: Vector2i = mg._ship_cell
	mg._step_forward()
	_assert_true(mg._ship_cell == crashed_cell, "MG06 phase-through bug: crashed ship stepped forward!")
	mg._step_rewind()
	_assert_true(not mg._is_crashed and mg._ship_cell == Vector2i(3, 4), "MG06 rewind did not recover to (3,4)")
	_assert_true(mg._gate_unlocked, "MG06 gate did not stay unlocked across Rewind (Paradox failed)")
	mg.ant_grid.toggle_cell(Vector2i(3, 4))
	var g1: int = 0
	while mg._stage_idx == 0 and g1 < 25:
		mg._step_forward()
		g1 += 1
	_assert_true(mg._stage_idx == 1, "MG06 Stage 1 failed to advance to Stage 2")

	# Stage 2 (3 Rewinds): hit Switch (3,7), hit Warden (2,7), rewind twice to (3,6), flip (3,6) Teal -> Exit (9,4)
	for _i: int in range(5):
		mg._step_forward()
	_assert_true(mg._gate_unlocked and mg._is_crashed, "MG06 Stage 2 switch+ambush flow failed")
	mg._step_rewind()
	mg._step_rewind()
	_assert_true(mg._ship_cell == Vector2i(3, 6), "MG06 Stage 2 rewind twice did not reach (3,6)")
	mg.ant_grid.toggle_cell(Vector2i(3, 6))
	var g2: int = 0
	while mg._stage_idx == 1 and g2 < 25:
		mg._step_forward()
		g2 += 1
	_assert_true(mg._stage_idx == 2, "MG06 Stage 2 failed to advance to Stage 3")

	# Stage 3 (1 Rewind): hit Switch (3,3), hit Warden (3,4), rewind ONCE to (3,3), flip (3,3) Teal -> Exit (8,4)
	for _i: int in range(4):
		mg._step_forward()
	_assert_true(mg._gate_unlocked and mg._is_crashed, "MG06 Stage 3 switch+ambush flow failed")
	mg._step_rewind()
	_assert_true(mg._ship_cell == Vector2i(3, 3) and mg._rewinds_left == 0, "MG06 Stage 3 single rewind failed")
	# Simulate a REAL mouse click on the stationary ship cell (3,3) via _unhandled_input!
	var click_ev := InputEventMouseButton.new()
	click_ev.button_index = MOUSE_BUTTON_LEFT
	click_ev.pressed = true
	click_ev.position = mg.ant_grid.to_global(mg.ant_grid.grid_to_local(Vector2i(3, 3)))
	mg._unhandled_input(click_ev)
	_assert_true(mg.ant_grid.is_charged(Vector2i(3, 3)), "MG06 Stage 3 mouse click on current ship tile was blocked!")
	var g3: int = 0
	while mg._stage_idx == 2 and g3 < 25:
		mg._step_forward()
		g3 += 1
	_assert_true(mg._stage_idx == 3, "MG06 Stage 3 failed to advance to Stage 4")

	# Stage 4 (0 Rewinds): flip (4,5) Teal before launch -> Exit (8,4)
	mg.ant_grid.toggle_cell(Vector2i(4, 5))
	var g4: int = 0
	while mg.is_running and g4 < 25:
		mg._step_forward()
		g4 += 1
	_assert_true(not mg.is_running, "MG06 Stage 4 (0 Rewinds) failed to complete")

	var final_egp: int = mg.earned_egp
	_assert_true(final_egp > 0 and final_egp < 300, "MG06 rebalanced EGP out of expected range: %d" % final_egp)
	mg.queue_free()
	await process_frame
	_suites_passed += 1
	print("[PASS] MG06 Rewind Run (Chrono-Heist paradox + 4/4 stages solved, %d EGP)" % final_egp)


func _test_mg02_ripple_fire() -> void:
	var gs := root.get_node("GameState")
	gs.reset_run(gs.Difficulty.NORMAL)
	var packed := load("res://scenes/minigames/02_ripple_fire/ripple_fire.tscn") as PackedScene
	var mg := packed.instantiate()
	root.add_child(mg)
	await process_frame

	# Check feedback wave transitions
	mg.time_remaining = mg._total_duration * 0.90
	mg._update_feedback_wave()
	_assert_true(mg._feedback_mode == mg.FeedbackMode.INSTANT, "MG02 Wave 1 not INSTANT")
	mg.time_remaining = mg._total_duration * 0.60
	mg._update_feedback_wave()
	_assert_true(mg._feedback_mode == mg.FeedbackMode.DELAYED, "MG02 Wave 2 not DELAYED")
	mg.time_remaining = mg._total_duration * 0.30
	mg._update_feedback_wave()
	_assert_true(mg._feedback_mode == mg.FeedbackMode.MUTED, "MG02 Wave 3 not MUTED")
	mg.time_remaining = mg._total_duration * 0.10
	mg._update_feedback_wave()
	_assert_true(mg._feedback_mode == mg.FeedbackMode.RESTORED, "MG02 Wave 4 not RESTORED")

	# Test abort keeps ZERO leaked EGP in GameState + hitting drone increases local pending EGP
	var before_gs: int = gs.total_egp_earned
	var before_egp: int = mg.earned_egp
	if mg._drones.size() > 0:
		mg._handle_drone_hit(0, true)
	_assert_true(mg.earned_egp > before_egp, "MG02 drone hit did not award EGP")
	_assert_true(gs.total_egp_earned == before_gs, "MG02 leaked un-committed EGP to GameState before gig end!")

	mg.queue_free()
	await process_frame
	_suites_passed += 1
	print("[PASS] MG02 Ripple Fire (4 feedback waves + commit-on-complete isolation)")


func _test_mg03_color_code() -> void:
	var gs := root.get_node("GameState")
	gs.reset_run(gs.Difficulty.NORMAL)
	var packed := load("res://scenes/minigames/03_color_code/color_code.tscn") as PackedScene
	var mg := packed.instantiate()
	root.add_child(mg)
	await process_frame

	_assert_true(mg.ant_grid.get_zone(Vector2i(4, 0)) == AntGrid.ZoneType.WALL, "MG03 Sector 1 missing WALL blocking Row 0")
	mg._load_sector(2)
	_assert_true(mg._corrupted and not mg.ant_grid.corrupted_visual and not mg._betrayal_triggered, "MG03 Sector 3 spoiled corruption before tile contact")
	mg._trigger_silent_betrayal()
	_assert_true(mg._betrayal_triggered and mg.ant_grid.corrupted_visual, "MG03 Sector 3 silent betrayal did not activate")
	mg.queue_free()
	await process_frame
	_suites_passed += 1
	print("[PASS] MG03 Color Code (walled sectors + silent betrayal ambush)")


func _test_mg04_frequency_overload() -> void:
	var gs := root.get_node("GameState")
	gs.reset_run(gs.Difficulty.NORMAL)
	var packed := load("res://scenes/minigames/04_frequency_overload/frequency_overload.tscn") as PackedScene
	var mg := packed.instantiate()
	root.add_child(mg)
	await process_frame

	_assert_true(mg._active_keys == 2, "MG04 did not start with 2 keys")
	_assert_true(mg._wardens.size() > 0 and (mg._wardens[0]["node"] as WardenDrone).shield_key_label == "", "MG04 leaked key digits onto Warden")
	mg.time_remaining = mg._total_duration * 0.65
	mg._update_wave_tier()
	_assert_true(mg._active_keys == 4, "MG04 did not escalate to 4 keys")
	mg.time_remaining = mg._total_duration * 0.35
	mg._update_wave_tier()
	_assert_true(mg._active_keys == 8, "MG04 did not escalate to 8 keys")
	mg.time_remaining = mg._total_duration * 0.10
	mg._update_wave_tier()
	_assert_true(mg._simplified and mg._active_keys == 2, "MG04 Simplify did not fold back to 2 keys")
	if mg._wardens.size() > 0:
		var gid: int = (mg._wardens[0]["node"] as WardenDrone).shield_glyph_id
		_assert_true(gid == 10 or gid == 11, "MG04 Simplify did not morph existing active Warden glyph")

	mg.queue_free()
	await process_frame
	_suites_passed += 1
	print("[PASS] MG04 Frequency Overload (glyph lookup -> 4 -> 8 -> Simplify live morph)")


func _test_mg05_deadmans_lane() -> void:
	var gs := root.get_node("GameState")
	gs.reset_run(gs.Difficulty.NORMAL)
	var packed := load("res://scenes/minigames/05_deadmans_lane/deadmans_lane.tscn") as PackedScene
	var mg := packed.instantiate()
	root.add_child(mg)
	await process_frame

	# Initial spawn puts pods in lanes 1 and 4, Vanguard in lane 2 (lanes 0 & 3 open!)
	_assert_true(mg._blocked_lanes.get(1, false), "MG05 Safe Lane did not block lane 1 with CivilianPod")
	mg._try_jump_to_lane(1)
	_assert_true(mg._lane_idx == 2, "MG05 Vanguard entered blocked CivilianPod lane!")
	mg._try_shift_lane(-1)
	_assert_true(mg._lane_idx == 0, "MG05 Vault-Skip did not vault over blocked lane 1 to lane 0")

	mg.time_remaining = mg._total_duration * 0.10
	mg._update_guard_mode()
	mg._recompute_blocked_lanes()
	_assert_true(mg._guard_mode == mg.GuardMode.NO_LANES, "MG05 did not enter NO_LANES mode")
	_assert_true(mg._blocked_lanes.is_empty(), "MG05 blocked lanes remained active in NO_LANES mode")

	mg.queue_free()
	await process_frame
	_suites_passed += 1
	print("[PASS] MG05 Deadman's Lane (Poka-Yoke Vault-Skip -> vanish)")


func _test_economy_and_all_9_endings() -> void:
	var gs := root.get_node("GameState")
	var ending_script := load("res://scenes/endings/family_ending.gd")
	var ending_inst := Control.new()
	ending_inst.set_script(ending_script)

	# Difficulty fairness check: survival spawn intervals scale linearly with gig duration
	gs.reset_run(gs.Difficulty.RELAXED)
	var r_spawn: float = gs.get_normalized_spawn_interval(2.0)
	gs.reset_run(gs.Difficulty.RUSH)
	var rush_spawn: float = gs.get_normalized_spawn_interval(2.0)
	_assert_true(is_equal_approx(90.0 / r_spawn, 40.0 / rush_spawn), "Spawn budget differs between Relaxed and Rush!")

	var combos: Array[Dictionary] = [
		{"egp": 750, "gigs": 6, "pieces": ["formal_suit", "formal_tie", "formal_shoes"], "expected": "lawful_good"},
		{"egp": 460, "gigs": 4, "pieces": ["formal_suit", "formal_tie"], "expected": "lawful_neutral"},
		{"egp": 190, "gigs": 1, "pieces": ["formal_suit"], "expected": "lawful_evil"},
		{"egp": 750, "gigs": 6, "pieces": ["casual_blazer", "casual_jeans"], "expected": "neutral_good"},
		{"egp": 460, "gigs": 3, "pieces": ["casual_blazer"], "expected": "neutral_neutral"},
		{"egp": 120, "gigs": 1, "pieces": ["casual_jeans"], "expected": "neutral_evil"},
		{"egp": 750, "gigs": 5, "pieces": ["wild_jersey", "wild_shorts", "wild_shibshib"], "expected": "chaotic_good"},
		{"egp": 460, "gigs": 3, "pieces": ["wild_jersey", "wild_shorts"], "expected": "chaotic_neutral"},
		{"egp": 90, "gigs": 0, "pieces": ["wild_shibshib"], "expected": "chaotic_evil"},
	]

	for c: Dictionary in combos:
		gs.reset_run(gs.Difficulty.NORMAL)
		gs.add_egp(int(c["egp"]))
		for gi: int in range(int(c["gigs"])):
			gs.mark_minigame_completed("mg_0%d" % (gi + 1))
		for pid: String in c["pieces"]:
			var bought: bool = gs.buy_outfit_piece(pid)
			_assert_true(bought, "Failed buying %s for combo %s" % [pid, str(c["expected"])])
		var got_key: String = gs.get_ending_key()
		_assert_true(got_key == str(c["expected"]), "Ending mismatch: got %s expected %s" % [got_key, str(c["expected"])])
		_assert_true(ending_inst.ENDINGS.has(got_key), "FamilyEnding missing reaction for %s" % got_key)
		_assert_true(not str(ending_inst.ENDINGS[got_key].get("farah", "")).is_empty(), "FamilyEnding missing Farah voice line for %s" % got_key)

	# Verify commit_minigame_result credits ONLY net improvement
	gs.reset_run(gs.Difficulty.NORMAL)
	var d1: int = gs.commit_minigame_result("mg_01_autopilot_route", 120)
	var d2: int = gs.commit_minigame_result("mg_01_autopilot_route", 100)
	var d3: int = gs.commit_minigame_result("mg_01_autopilot_route", 150)
	_assert_true(d1 == 120 and d2 == 0 and d3 == 30 and gs.total_egp_earned == 150, "commit_minigame_result delta check failed")

	ending_inst.free()
	_suites_passed += 1
	print("[PASS] Economy (anti-exploit + difficulty scaling + 9 Farah-voiced Endings) verified")
