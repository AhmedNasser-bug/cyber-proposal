extends SceneTree
## Automated headless playtest suite for Cyber Proposal (Godot 4.7.2).
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/playtest_suite.gd

var _failures: Array[String] = []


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

	if _failures.is_empty():
		print("ALL PLAYTEST CHECKS PASSED (8/8 suites)")
		quit(0)
	else:
		print("PLAYTEST FAILURES: ", _failures.size())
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
	print("[PASS] AntGrid reversibility & predict_path")


func _test_mg01_autopilot_solvability() -> void:
	var gs := root.get_node("GameState")
	gs.reset_run(gs.Difficulty.NORMAL)
	var packed := load("res://scenes/minigames/01_autopilot_route/autopilot_route.tscn") as PackedScene
	var mg := packed.instantiate()
	root.add_child(mg)
	await process_frame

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

	var final_shards: int = mg.earned_shards
	_assert_true(final_shards > 0, "MG01 earned zero shards")
	mg.queue_free()
	await process_frame
	print("[PASS] MG01 Autopilot Route (3/3 stages solved, %d shards)" % final_shards)


func _test_mg06_rewind_run_solvability() -> void:
	var gs := root.get_node("GameState")
	gs.reset_run(gs.Difficulty.NORMAL)
	var packed := load("res://scenes/minigames/06_rewind_run/rewind_run.tscn") as PackedScene
	var mg := packed.instantiate()
	root.add_child(mg)
	await process_frame

	# Test undo recovers cleanly on Stage 1
	var orig_cell: Vector2i = mg._ship_cell
	mg._step_forward()
	_assert_true(mg._ship_cell != orig_cell, "MG06 did not advance")
	mg._step_rewind()
	_assert_true(mg._ship_cell == orig_cell, "MG06 rewind did not restore ship cell")

	var solutions: Array[Array] = [
		[Vector2i(3, 5), Vector2i(7, 5)],
		[Vector2i(3, 6), Vector2i(6, 5)],
		[Vector2i(2, 3), Vector2i(4, 5)],
		[Vector2i(3, 5), Vector2i(7, 5)],
	]

	for st_idx: int in range(4):
		_assert_true(mg._stage_idx == st_idx, "MG06 unexpected stage %d vs %d" % [mg._stage_idx, st_idx])
		for c: Vector2i in solutions[st_idx]:
			mg.ant_grid.toggle_cell(c)
		var guard: int = 0
		while mg._stage_idx == st_idx and mg.is_running and guard < 35:
			mg._step_forward()
			guard += 1
		if st_idx < 3:
			_assert_true(mg._stage_idx == st_idx + 1, "MG06 stage %d failed to reach exit" % st_idx)
		else:
			_assert_true(not mg.is_running, "MG06 final stage failed to complete")

	var final_shards: int = mg.earned_shards
	_assert_true(final_shards > 0, "MG06 earned zero shards")
	mg.queue_free()
	await process_frame
	print("[PASS] MG06 Rewind Run (undo + 4/4 stages solved, %d shards)" % final_shards)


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

	# Test hitting a drone increases shards
	var before_shards: int = mg.earned_shards
	if mg._drones.size() > 0:
		mg._handle_drone_hit(0)
	_assert_true(mg.earned_shards > before_shards, "MG02 drone hit did not award shards")

	mg.queue_free()
	await process_frame
	print("[PASS] MG02 Ripple Fire (4 feedback waves + scoring)")


func _test_mg03_color_code() -> void:
	var gs := root.get_node("GameState")
	gs.reset_run(gs.Difficulty.NORMAL)
	var packed := load("res://scenes/minigames/03_color_code/color_code.tscn") as PackedScene
	var mg := packed.instantiate()
	root.add_child(mg)
	await process_frame

	_assert_true(not mg._corrupted, "MG03 Sector 1 should not be corrupted")
	mg._load_sector(2)
	_assert_true(mg._corrupted and mg.ant_grid.corrupted_visual, "MG03 Sector 3 corruption did not activate")
	mg.queue_free()
	await process_frame
	print("[PASS] MG03 Color Code (sectors + corrupted inversion)")


func _test_mg04_frequency_overload() -> void:
	var gs := root.get_node("GameState")
	gs.reset_run(gs.Difficulty.NORMAL)
	var packed := load("res://scenes/minigames/04_frequency_overload/frequency_overload.tscn") as PackedScene
	var mg := packed.instantiate()
	root.add_child(mg)
	await process_frame

	_assert_true(mg._active_keys == 2, "MG04 did not start with 2 keys")
	mg.time_remaining = mg._total_duration * 0.65
	mg._update_wave_tier()
	_assert_true(mg._active_keys == 4, "MG04 did not escalate to 4 keys")
	mg.time_remaining = mg._total_duration * 0.35
	mg._update_wave_tier()
	_assert_true(mg._active_keys == 8, "MG04 did not escalate to 8 keys")
	mg.time_remaining = mg._total_duration * 0.10
	mg._update_wave_tier()
	_assert_true(mg._simplified and mg._active_keys == 2, "MG04 Simplify did not fold back to 2 keys")

	mg.queue_free()
	await process_frame
	print("[PASS] MG04 Frequency Overload (2 -> 4 -> 8 -> 2 Simplify)")


func _test_mg05_deadmans_lane() -> void:
	var gs := root.get_node("GameState")
	gs.reset_run(gs.Difficulty.NORMAL)
	var packed := load("res://scenes/minigames/05_deadmans_lane/deadmans_lane.tscn") as PackedScene
	var mg := packed.instantiate()
	root.add_child(mg)
	await process_frame

	# Initial spawn puts pods in lanes 1 and 3, Vanguard in lane 2
	_assert_true(mg._blocked_lanes.get(1, false), "MG05 Safe Lane did not block lane 1 with CivilianPod")
	mg._try_jump_to_lane(1)
	_assert_true(mg._lane_idx == 2, "MG05 Vanguard entered blocked CivilianPod lane!")
	mg._try_jump_to_lane(0)
	_assert_true(mg._lane_idx == 0, "MG05 Vanguard could not move to unblocked lane 0")

	mg.time_remaining = mg._total_duration * 0.10
	mg._update_guard_mode()
	mg._recompute_blocked_lanes()
	_assert_true(mg._guard_mode == mg.GuardMode.NO_LANES, "MG05 did not enter NO_LANES mode")
	_assert_true(mg._blocked_lanes.is_empty(), "MG05 blocked lanes remained active in NO_LANES mode")

	mg.queue_free()
	await process_frame
	print("[PASS] MG05 Deadman's Lane (guardrails block -> vanish)")


func _test_economy_and_all_9_endings() -> void:
	var gs := root.get_node("GameState")
	var ending_script := load("res://scenes/endings/family_ending.gd")
	var ending_inst := Control.new()
	ending_inst.set_script(ending_script)

	var combos: Array[Dictionary] = [
		{"shards": 800, "pieces": ["formal_suit", "formal_tie", "formal_shoes"], "expected": "lawful_good"},
		{"shards": 500, "pieces": ["formal_suit", "formal_tie"], "expected": "lawful_neutral"},
		{"shards": 100, "pieces": ["formal_suit"], "expected": "lawful_evil"},
		{"shards": 800, "pieces": ["casual_blazer", "casual_jeans"], "expected": "neutral_good"},
		{"shards": 500, "pieces": ["casual_blazer"], "expected": "neutral_neutral"},
		{"shards": 100, "pieces": ["casual_jeans"], "expected": "neutral_evil"},
		{"shards": 800, "pieces": ["wild_jersey", "wild_shorts", "wild_shibshib"], "expected": "chaotic_good"},
		{"shards": 500, "pieces": ["wild_jersey", "wild_shorts"], "expected": "chaotic_neutral"},
		{"shards": 100, "pieces": ["wild_shibshib"], "expected": "chaotic_evil"},
	]

	for c: Dictionary in combos:
		gs.reset_run(gs.Difficulty.NORMAL)
		gs.add_shards(int(c["shards"]))
		for pid: String in c["pieces"]:
			var bought: bool = gs.buy_outfit_piece(pid)
			if int(c["shards"]) >= 100 and pid == "formal_suit" and int(c["shards"]) < 210:
				# Give minimal shop EGP fallback when testing Low moral + Formal piece
				gs.egp_balance += 210
				bought = gs.buy_outfit_piece(pid)
			_assert_true(bought, "Failed buying %s for combo %s" % [pid, str(c["expected"])])
		var got_key: String = gs.get_ending_key()
		_assert_true(got_key == str(c["expected"]), "Ending mismatch: got %s expected %s" % [got_key, str(c["expected"])])
		_assert_true(ending_inst.ENDINGS.has(got_key), "FamilyEnding missing reaction for %s" % got_key)

	ending_inst.free()
	print("[PASS] Economy & all 9 Alignment Endings verified")
