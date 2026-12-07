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
var _bolts: Array[Vector2] = []
var _entities: Array[Dictionary] = []
var _blocked_lanes: Dictionary[int, bool] = {}
var _warn_lanes: Dictionary[int, bool] = {}
var _drawer: _LaneDrawer = null
var _blink_t: float = 0.0


func _init() -> void:
	minigame_id = "mg_05_deadmans_lane"
	minigame_title = "Deadman's Lane"
	scamper_lens = "Eliminate"
	hci_principle = "Error prevention"
	hci_takeaway = "With no fire button, Safe Lane barriers stopped friendly-fire mistakes before they happened. Once lanes vanished, warnings alone couldn't save you."


func _ready() -> void:
	super._ready()
	_total_duration = maxf(1.0, time_remaining)
	var strip := get_node_or_null("TopStrip") as PanelContainer
	if strip != null:
		strip.theme = CyberTheme.get_theme()

	_drawer = _LaneDrawer.new(self)
	_drawer.z_index = 4
	arena_layer.add_child(_drawer)

	vanguard.position = Vector2(LANES_X[_lane_idx], 595.0)
	_spawn_entity_in_lane(2, false, 190.0)
	_spawn_entity_in_lane(1, true, 165.0)
	_spawn_entity_in_lane(3, true, 225.0)
	_recompute_blocked_lanes()
	_update_status()


func _process(delta: float) -> void:
	super._process(delta)
	_blink_t += delta
	if not is_running:
		return

	_update_guard_mode()
	_recompute_blocked_lanes()

	# Auto-fire continuously! (No manual fire button)
	_auto_fire_timer += delta
	if _auto_fire_timer >= 0.27:
		_auto_fire_timer = 0.0
		_bolts.append(vanguard.position + Vector2(0.0, -24.0))
		SfxSynth.play("shoot", 1.18, -14.0)

	var target_x: float = LANES_X[_lane_idx]
	vanguard.position.x = lerpf(vanguard.position.x, target_x, clampf(delta * 16.0, 0.0, 1.0))

	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = 0.85 if _guard_mode == GuardMode.FULL_LANES else 0.65
		_spawn_traffic()

	for i: int in range(_entities.size() - 1, -1, -1):
		var ent: Dictionary = _entities[i]
		var node: Node2D = ent["node"]
		node.position.y += float(ent["speed"]) * delta
		if bool(ent["is_pod"]):
			var pod := node as CivilianPod
			pod.danger_alert = (int(ent["lane"]) == _lane_idx and _guard_mode == GuardMode.NO_LANES)
		if node.position.y > 650.0:
			node.queue_free()
			_entities.remove_at(i)

	for bi: int in range(_bolts.size() - 1, -1, -1):
		var bp: Vector2 = _bolts[bi] + Vector2(0.0, -640.0 * delta)
		_bolts[bi] = bp
		if bp.y < 120.0:
			_bolts.remove_at(bi)
			continue

		var hit_idx: int = -1
		for ei: int in range(_entities.size()):
			var enode: Node2D = _entities[ei]["node"]
			if bp.distance_to(enode.position) <= 24.0:
				hit_idx = ei
				break

		if hit_idx >= 0:
			var hit_ent: Dictionary = _entities[hit_idx]
			var enode: Node2D = hit_ent["node"]
			if bool(hit_ent["is_pod"]):
				trigger_shake(9.0)
				SfxSynth.play("pod_alarm", 0.95, -5.0)
				award_shards(-25)
				spawn_popup(enode.position, "CIVILIAN HIT! -25", Color("fb7185"))
			else:
				var gained: int = award_shards(20)
				SfxSynth.play("hit", 1.05, -8.0)
				spawn_popup(enode.position, "+%d" % gained, Palette.SHARD_AMBER)
			enode.queue_free()
			_entities.remove_at(hit_idx)
			_bolts.remove_at(bi)

	_drawer.queue_redraw()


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
	_try_jump_to_lane(clampi(_lane_idx + delta_lane, 0, LANES_X.size() - 1))


func _try_jump_to_lane(target: int) -> void:
	if target == _lane_idx:
		return
	if _blocked_lanes.get(target, false):
		SfxSynth.play("ui_click", 0.6, -10.0)
		spawn_popup(Vector2(LANES_X[target], 545.0), "GUARDRAIL PROTECTED", Palette.ZONE_LANE_GREY)
		return
	_lane_idx = target
	SfxSynth.play("ui_click", 1.15, -13.0)


func _update_guard_mode() -> void:
	var frac: float = 1.0 - (time_remaining / _total_duration)
	var next_mode: GuardMode = GuardMode.FULL_LANES
	if frac >= 0.70:
		next_mode = GuardMode.NO_LANES
	elif frac >= 0.38:
		next_mode = GuardMode.PARTIAL_LANES

	if next_mode != _guard_mode:
		_guard_mode = next_mode
		if _guard_mode == GuardMode.NO_LANES:
			SfxSynth.play("glitch_buzz", 0.9, -7.0)
		_update_status()


func _recompute_blocked_lanes() -> void:
	_blocked_lanes.clear()
	_warn_lanes.clear()
	for ent: Dictionary in _entities:
		if bool(ent["is_pod"]):
			var lane: int = int(ent["lane"])
			_warn_lanes[lane] = true
			if _guard_mode == GuardMode.FULL_LANES or (_guard_mode == GuardMode.PARTIAL_LANES and lane % 2 == 0):
				_blocked_lanes[lane] = true


func _spawn_traffic() -> void:
	var lane: int = randi_range(0, LANES_X.size() - 1)
	var pod_chance: float = 0.36 if _guard_mode == GuardMode.FULL_LANES else 0.48
	var is_pod: bool = randf() < pod_chance
	_spawn_entity_in_lane(lane, is_pod, 136.0)


func _spawn_entity_in_lane(lane: int, is_pod: bool, start_y: float) -> void:
	var node: Node2D = CivilianPod.new() if is_pod else WardenDrone.new()
	node.position = Vector2(LANES_X[lane], start_y)
	arena_layer.add_child(node)
	_entities.append({
		"node": node,
		"lane": lane,
		"is_pod": is_pod,
		"speed": randf_range(105.0, 145.0),
	})


func _update_status() -> void:
	match _guard_mode:
		GuardMode.FULL_LANES:
			status_label.text = "Auto-Fire ON · Safe Lanes LOCKED against Civilian Pods [A / D or Click Lane]"
			status_label.add_theme_color_override("font_color", Color("93c5fd"))
		GuardMode.PARTIAL_LANES:
			status_label.text = "Safe Lanes Thinning! Watch Civilian Pods! [A / D or Click Lane]"
			status_label.add_theme_color_override("font_color", Color("fcd34d"))
		GuardMode.NO_LANES:
			status_label.text = "ZERO SAFE LANES! Auto-fire unstoppable — dodge red warning lanes!"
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
				draw_rect(rect, Color(Palette.ZONE_LANE_GREY, 0.22))
				draw_rect(rect, Palette.ZONE_LANE_GREY, false, 2.5)
				for s: int in range(10):
					var sy: float = 140.0 + float(s) * 48.0
					draw_line(Vector2(lx - 38.0, sy), Vector2(lx + 38.0, sy + 20.0), Color(Palette.ZONE_LANE_GREY, 0.5), 2.0)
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

		for bp: Vector2 in _mg._bolts:
			draw_line(bp + Vector2(0, 10), bp - Vector2(0, 8), Color("60a5fa"), 4.0)
			draw_circle(bp - Vector2(0, 8), 3.0, Color("e0f2fe"))
