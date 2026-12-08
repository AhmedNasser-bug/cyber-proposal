extends MinigameBase
## Minigame 5: Deadman's Lane
## SCAMPER Lens: Eliminate | HCI Principle: Error prevention
## No fire button! Vanguard auto-fires continuously down its lane.
## Grey-striped safe lanes block you from entering lanes with Civilian Pods — until lanes vanish!

enum GuardMode {
	FULL_LANES,
	PARTIAL_LANES,
	NO_LANES,
}

const LANES_X: Array[float] = [280.0, 460.0, 640.0, 820.0, 1000.0]

@onready var vanguard: Vanguard = %Vanguard
@onready var status_label: Label = %StatusLabel
@onready var arena_layer: Node2D = %ArenaLayer

var _lane_idx: int = 2
var _guard_mode: GuardMode = GuardMode.FULL_LANES
var _total_duration: float = 60.0
var _auto_fire_timer: float = 0.0
var _spawn_timer: float = 0.75
var _overclock_kills: int = 0
var _friction_tap_lane: int = -1
var _friction_tap_timer: float = 0.0
var _bolts: Array[Vector2] = []
var _entities: Array[Dictionary] = []
var _blocked_lanes: Dictionary[int, bool] = {}
var _warn_lanes: Dictionary[int, bool] = {}
var _shutter_lanes: Dictionary[int, float] = {}
var _drawer: _LaneDrawer = null
var _blink_t: float = 0.0


func _init() -> void:
	minigame_id = "mg_05_deadmans_lane"
	minigame_title = "Deadman's Lane"
	scamper_lens = "Eliminate"
	hci_principle = "Error prevention"
	hci_takeaway = "With an unstoppable auto-gun, physical Safe Lane shutters & auto-shunts stopped mistakes before they happened. Sticky friction and raw red warnings alone couldn't save you."
	patron_name = "Hossam"
	pc_station_label = "PC 05"
	patron_win_line = "Zero civilians scratched — hardware guardrails beat human panic every time!"
	patron_fail_line = "Wallahi when the lane gates dropped, that hair-trigger turret hit a civilian pod!"


func _ready() -> void:
	super._ready()
	_total_duration = maxf(1.0, time_remaining)
	var strip := get_node_or_null("StripLayer/TopStrip") as PanelContainer
	if strip != null:
		strip.theme = CyberTheme.get_theme()

	_drawer = _LaneDrawer.new(self)
	_drawer.z_index = 4
	arena_layer.add_child(_drawer)

	vanguard.position = Vector2(LANES_X[_lane_idx], 595.0)
	_spawn_entity_in_lane(2, false, 190.0)
	_spawn_entity_in_lane(1, true, 165.0)
	_spawn_entity_in_lane(4, true, 225.0)
	_recompute_blocked_lanes()
	_update_status()
	show_patron_quip("Hossam · PC 05", "No fire key — turret auto-fires forever! [A/D or Click] Guardrails auto-shunt you clear of Civilians!")


func _process(delta: float) -> void:
	super._process(delta)
	_blink_t += delta
	if not is_running or is_hitstopped():
		return

	if _friction_tap_timer > 0.0:
		_friction_tap_timer = maxf(0.0, _friction_tap_timer - delta)
		if _friction_tap_timer <= 0.0:
			_friction_tap_lane = -1
	for sk: int in _shutter_lanes.keys().duplicate():
		var st: float = float(_shutter_lanes[sk]) - delta
		if st <= 0.0:
			_shutter_lanes.erase(sk)
		else:
			_shutter_lanes[sk] = st

	_update_guard_mode()
	_recompute_blocked_lanes()

	# Act 1 Poka-Yoke: if a Pod occupies/telegraphs our lane, auto-shunt safely to nearest open lane!
	if _guard_mode == GuardMode.FULL_LANES and _blocked_lanes.get(_lane_idx, false):
		_auto_shunt_from_pod_lane(_lane_idx)

	var target_x: float = LANES_X[_lane_idx]
	vanguard.position.x = lerpf(vanguard.position.x, target_x, clampf(delta * 18.0, 0.0, 1.0))

	# Overclock Auto-Fire cadence + Muzzle Transit Clamp (never fire across protected lanes while sliding!)
	var oc_tier: int = mini(2, _overclock_kills / 3)
	var cadence: float = 0.27 if oc_tier == 0 else (0.20 if oc_tier == 1 else 0.145)
	_auto_fire_timer += delta
	if _auto_fire_timer >= cadence:
		if absf(vanguard.position.x - target_x) <= 14.0:
			_auto_fire_timer = 0.0
			_bolts.append(vanguard.position + Vector2(0.0, -24.0))
			SfxSynth.play("shoot", 1.15 + float(oc_tier) * 0.08, -14.0)

	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		var base_sp: float = 0.92 if _guard_mode == GuardMode.FULL_LANES else (0.76 if _guard_mode == GuardMode.PARTIAL_LANES else 0.65)
		_spawn_timer = GameState.get_normalized_spawn_interval(base_sp)
		_spawn_traffic()

	for i: int in range(_entities.size() - 1, -1, -1):
		var ent: Dictionary = _entities[i]
		var node: Node2D = ent["node"]
		if float(ent["telegraph"]) > 0.0:
			ent["telegraph"] = float(ent["telegraph"]) - delta
		else:
			node.position.y += float(ent["speed"]) * delta

		if bool(ent["is_pod"]):
			var pod := node as CivilianPod
			pod.danger_alert = (int(ent["lane"]) == _lane_idx and _guard_mode == GuardMode.NO_LANES)

		if node.position.y > 648.0:
			if not bool(ent["is_pod"]):
				# Escaped Warden deals Breach penalty and resets Overclock streak!
				_overclock_kills = 0
				award_egp(-4)
				trigger_shake(5.5)
				SfxSynth.play("pod_alarm", 0.85, -9.0)
				spawn_popup(Vector2(node.position.x, 600.0), "WARDEN BREACH! -4 EGP", Palette.WARDEN_CRIMSON)
			node.queue_free()
			_entities.remove_at(i)

	for bi: int in range(_bolts.size() - 1, -1, -1):
		var bp: Vector2 = _bolts[bi] + Vector2(0.0, -680.0 * delta)
		_bolts[bi] = bp
		if bp.y < 120.0:
			_bolts.remove_at(bi)
			continue

		# Blast Shutter intercept in FULL_LANES prevents friendly fire from already-in-flight bolts!
		var bolt_lane: int = _x_to_lane(bp.x)
		if _guard_mode == GuardMode.FULL_LANES and _shutter_lanes.has(bolt_lane) and bp.y <= 192.0:
			SfxSynth.play("shutter_clank", 1.15, -12.0)
			_bolts.remove_at(bi)
			continue

		var hit_idx: int = -1
		for ei: int in range(_entities.size()):
			var ent2: Dictionary = _entities[ei]
			if float(ent2["telegraph"]) > 0.0:
				continue
			var enode: Node2D = ent2["node"]
			if bp.distance_to(enode.position) <= 24.0:
				hit_idx = ei
				break

		if hit_idx >= 0:
			var hit_ent: Dictionary = _entities[hit_idx]
			var enode: Node2D = hit_ent["node"]
			if bool(hit_ent["is_pod"]):
				_overclock_kills = 0
				trigger_hitstop(0.05)
				trigger_shake(9.0)
				SfxSynth.play("pod_alarm", 0.95, -5.0)
				award_egp(-10)
				spawn_popup(enode.position, "CIVILIAN HIT! -10 EGP", Color("fb7185"))
			else:
				_overclock_kills += 1
				var oc_bonus: int = mini(2, _overclock_kills / 3)
				var gained: int = award_egp(4 + oc_bonus)
				SfxSynth.play("hit", 1.05 + float(oc_bonus) * 0.08, -8.0)
				spawn_popup(enode.position, "+%d EGP" % gained, Palette.EGP_GOLD)
			enode.queue_free()
			_entities.remove_at(hit_idx)
			_bolts.remove_at(bi)

	_drawer.queue_redraw()


func _x_to_lane(px: float) -> int:
	var best: int = 0
	var bd: float = 9999.0
	for i: int in range(LANES_X.size()):
		var d: float = absf(px - LANES_X[i])
		if d < bd:
			bd = d
			best = i
	return best


func _auto_shunt_from_pod_lane(bad_lane: int) -> void:
	_shutter_lanes[bad_lane] = 0.85
	var best_lane: int = bad_lane
	var best_dist: int = 99
	for cand: int in range(LANES_X.size()):
		if not _blocked_lanes.get(cand, false):
			var dist: int = abs(cand - bad_lane)
			if dist < best_dist:
				best_dist = dist
				best_lane = cand
	if best_lane != bad_lane:
		_lane_idx = best_lane
		SfxSynth.play("shutter_clank", 1.0, -7.0)
		spawn_popup(Vector2(LANES_X[bad_lane], 520.0), "SHUTTER SHUNT!", Color("34d399"))


func _unhandled_input(event: InputEvent) -> void:
	if not is_running:
		return
	if event.is_action_pressed("move_left"):
		_try_shift_lane(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("move_right"):
		_try_shift_lane(1)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			for idx: int in range(LANES_X.size()):
				if absf(mb.position.x - LANES_X[idx]) <= 46.0:
					_try_jump_to_lane(idx)
					break


func _try_shift_lane(delta_lane: int) -> void:
	var target: int = _lane_idx + delta_lane
	# Vault-Skip in FULL_LANES jumps over contiguous locked Pod lanes instead of trapping keyboard!
	while target >= 0 and target < LANES_X.size() and _guard_mode == GuardMode.FULL_LANES and _blocked_lanes.get(target, false):
		target += delta_lane
	if target < 0 or target >= LANES_X.size():
		SfxSynth.play("shutter_clank", 0.7, -11.0)
		spawn_popup(Vector2(LANES_X[_lane_idx], 545.0), "GUARDRAIL PROTECTED", Palette.ZONE_LANE_GREY)
		return
	_try_jump_to_lane(target)


func _try_jump_to_lane(target: int) -> void:
	if target == _lane_idx:
		return
	if _blocked_lanes.get(target, false):
		if _guard_mode == GuardMode.PARTIAL_LANES:
			# Soft Friction Act 2: double-tap overrides amber caution rail!
			if _friction_tap_lane == target and _friction_tap_timer > 0.0:
				_friction_tap_lane = -1
				_friction_tap_timer = 0.0
				_lane_idx = target
				SfxSynth.play("ui_click", 0.9, -10.0)
				return
			_friction_tap_lane = target
			_friction_tap_timer = 0.48
			SfxSynth.play("ui_click", 0.65, -10.0)
			spawn_popup(Vector2(LANES_X[target], 545.0), "CONFIRM DOUBLE-TAP?", Color("fcd34d"))
			return
		SfxSynth.play("ui_click", 0.6, -10.0)
		spawn_popup(Vector2(LANES_X[target], 545.0), "GUARDRAIL PROTECTED", Palette.ZONE_LANE_GREY)
		return
	_lane_idx = target
	SfxSynth.play("ui_click", 1.15, -13.0)


func _update_guard_mode() -> void:
	var frac: float = 1.0 - (time_remaining / _total_duration)
	var next_mode: GuardMode = GuardMode.FULL_LANES
	if frac >= 0.68:
		next_mode = GuardMode.NO_LANES
	elif frac >= 0.36:
		next_mode = GuardMode.PARTIAL_LANES

	if next_mode != _guard_mode:
		_guard_mode = next_mode
		if _guard_mode == GuardMode.PARTIAL_LANES:
			show_patron_quip("Hossam · PC 05", "Blast shutters offline! Guardrails softened to friction rails!", Color("fcd34d"))
		elif _guard_mode == GuardMode.NO_LANES:
			SfxSynth.play("glitch_buzz", 0.9, -7.0)
			show_patron_quip("Hossam · PC 05", "GUARDRAILS DOWN! Overclocked cannon can hit Civilians!", Color("fb7185"))
		_update_status()


func _recompute_blocked_lanes() -> void:
	_blocked_lanes.clear()
	_warn_lanes.clear()
	for ent: Dictionary in _entities:
		if bool(ent["is_pod"]):
			var lane: int = int(ent["lane"])
			_warn_lanes[lane] = true
			if _guard_mode == GuardMode.FULL_LANES or _guard_mode == GuardMode.PARTIAL_LANES:
				_blocked_lanes[lane] = true
			if _guard_mode == GuardMode.FULL_LANES:
				_shutter_lanes[lane] = maxf(_shutter_lanes.get(lane, 0.0), 0.15)


func _spawn_traffic() -> void:
	var lane: int = randi_range(0, LANES_X.size() - 1)
	if _guard_mode == GuardMode.FULL_LANES and lane == _lane_idx and randf() < 0.55:
		lane = (lane + randi_range(1, 3)) % LANES_X.size()
	var pod_chance: float = 0.34 if _guard_mode == GuardMode.FULL_LANES else 0.44
	var is_pod: bool = randf() < pod_chance
	_spawn_entity_in_lane(lane, is_pod, 118.0 if is_pod else 134.0, 0.95 if is_pod else 0.0)
	# Escort convoy in Act 3
	if _guard_mode == GuardMode.NO_LANES and is_pod and randf() < 0.55:
		var flank: int = clampi(lane + (1 if randf() < 0.5 else -1), 0, LANES_X.size() - 1)
		if flank != lane:
			_spawn_entity_in_lane(flank, false, 134.0, 0.0)


func _spawn_entity_in_lane(lane: int, is_pod: bool, start_y: float, telegraph_sec: float = 0.0) -> void:
	var node: Node2D = CivilianPod.new() if is_pod else WardenDrone.new()
	node.position = Vector2(LANES_X[lane], start_y)
	arena_layer.add_child(node)
	_entities.append({
		"node": node,
		"lane": lane,
		"is_pod": is_pod,
		"speed": randf_range(108.0, 142.0),
		"telegraph": telegraph_sec,
	})


func _update_status() -> void:
	match _guard_mode:
		GuardMode.FULL_LANES:
			status_label.text = "Act 1/3 · Poka-Yoke Shutters LOCKED [A/D Vault-Skip or Click]"
			status_label.add_theme_color_override("font_color", Color("34d399"))
		GuardMode.PARTIAL_LANES:
			status_label.text = "Act 2/3 · Sticky Friction Rails ONLY (Double-Tap Overrides!)"
			status_label.add_theme_color_override("font_color", Color("fcd34d"))
		GuardMode.NO_LANES:
			status_label.text = "Act 3/3 · ZERO BARRIERS! Auto-Fire Overclocked — Dodge Red Lanes!"
			status_label.add_theme_color_override("font_color", Color("fb7185"))


class _LaneDrawer extends Node2D:
	var _mg: Node2D

	func _init(mg: Node2D) -> void:
		_mg = mg

	func _draw() -> void:
		for idx: int in range(LANES_X.size()):
			var lx: float = LANES_X[idx]
			var rect := Rect2(lx - 44.0, 128.0, 88.0, 495.0)
			if _mg._blocked_lanes.get(idx, false):
				var rail_col: Color = Palette.ZONE_LANE_GREY if _mg._guard_mode == GuardMode.FULL_LANES else Color("f59e0b")
				draw_rect(rect, Color(rail_col, 0.22))
				draw_rect(rect, rail_col, false, 2.5)
				for s: int in range(10):
					var sy: float = 140.0 + float(s) * 48.0
					draw_line(Vector2(lx - 38.0, sy), Vector2(lx + 38.0, sy + 20.0), Color(rail_col, 0.5), 2.0)
				if _mg._guard_mode == GuardMode.FULL_LANES and _mg._shutter_lanes.has(idx):
					# Physical horizontal Blast Shutter blocking friendly-fire bolts!
					draw_rect(Rect2(lx - 40.0, 174.0, 80.0, 12.0), Color("34d399"))
					draw_rect(Rect2(lx - 40.0, 174.0, 80.0, 12.0), Color("a7f3d0"), false, 2.0)
			else:
				var is_danger: bool = _mg._guard_mode == GuardMode.NO_LANES and _mg._warn_lanes.get(idx, false)
				var border_col: Color = Color("fb7185") if is_danger else Color(0.18, 0.35, 0.65, 0.24)
				draw_rect(rect, Color(0.25, 0.04, 0.08, 0.22) if is_danger else Color(0.08, 0.12, 0.22, 0.32))
				draw_rect(rect, border_col, false, 2.2 if is_danger else 1.5)
				if is_danger and int(_mg._blink_t * 8.0) % 2 == 0:
					var tri := PackedVector2Array([
						Vector2(lx, 136.0),
						Vector2(lx + 15.0, 162.0),
						Vector2(lx - 15.0, 162.0),
					])
					draw_colored_polygon(tri, Color("fb7185"))
					draw_line(Vector2(lx, 144.0), Vector2(lx, 154.0), Color("0f172a"), 2.5)
					draw_circle(Vector2(lx, 158.0), 1.6, Color("0f172a"))

		# Top-gate cyan telegraph halos on spawning Pods
		for ent: Dictionary in _mg._entities:
			if float(ent["telegraph"]) > 0.0:
				var p: Vector2 = (ent["node"] as Node2D).position
				draw_arc(p, 22.0, 0.0, TAU, 24, Color("38bdf8"), 2.8)

		for bp: Vector2 in _mg._bolts:
			draw_line(bp + Vector2(0, 10), bp - Vector2(0, 8), Color("60a5fa"), 4.0)
			draw_circle(bp - Vector2(0, 8), 3.0, Color("e0f2fe"))
