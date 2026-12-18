class_name Player3D
extends CharacterBody3D
## Believable, nimble third-person 3D controller for Cyber Proposal.
## Features a wobbly Gang Beasts Youssef rig with live 3D outfit sync,
## smooth acceleration + Shift sprint/burst dash, coyote jump, and ergonomic camera follow.

const WALK_SPEED: float = 7.4
const SPRINT_SPEED: float = 10.4
const DASH_BURST_SPEED: float = 15.2
const ACCEL: float = 34.0
const FRICTION: float = 28.0
const AIR_ACCEL: float = 18.0
const JUMP_VEL: float = 7.6
const GRAVITY: float = 21.5

var model_root: Node3D = null
var avatar: GangBeastsAvatar3D = null
var spring_arm: SpringArm3D = null
var cam: Camera3D = null
var cam_pivot: Node3D = null
var input_enabled: bool = true

var _yaw: float = 0.0
var _pitch: float = -0.30
var _coyote: float = 0.0
var _jump_buf: float = 0.0
var _dash_timer: float = 0.0
var _dash_cd: float = 0.0
var _step_cd: float = 0.0
var _dragging_cam: bool = false
var _drag_start_mouse_pos: Vector2 = Vector2.ZERO
var _is_indoor: bool = false
var _cam_assist_cd: float = 0.0
var _dust_particles: Array[Dictionary] = []


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4
	floor_max_angle = deg_to_rad(48.0)
	floor_snap_length = 0.35

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.66
	col.shape = cap
	col.position = Vector3(0.0, 0.83, 0.0)
	add_child(col)

	model_root = Node3D.new()
	model_root.name = "YoussefModel"
	model_root.rotation.y = PI
	add_child(model_root)
	_attach_gang_beasts_character()

	cam_pivot = Node3D.new()
	cam_pivot.name = "CameraPivot"
	cam_pivot.position = Vector3(0.0, 1.52, 0.0)
	add_child(cam_pivot)

	spring_arm = SpringArm3D.new()
	spring_arm.spring_length = 5.6
	spring_arm.margin = 0.25
	var arm_sph := SphereShape3D.new()
	arm_sph.radius = 0.24
	spring_arm.shape = arm_sph
	spring_arm.collision_mask = 1
	cam_pivot.add_child(spring_arm)

	cam = Camera3D.new()
	cam.current = true
	cam.fov = 62.0
	spring_arm.add_child(cam)
	_apply_camera_angles()

	var gs: Node = _gs()
	if gs != null and gs.has_signal("outfit_changed"):
		gs.outfit_changed.connect(_sync_avatar_outfit)


func _exit_tree() -> void:
	_release_cam_drag()
	var gs: Node = _gs()
	if gs != null and gs.has_signal("outfit_changed") and gs.outfit_changed.is_connected(_sync_avatar_outfit):
		gs.outfit_changed.disconnect(_sync_avatar_outfit)


func _attach_gang_beasts_character() -> void:
	avatar = GangBeastsAvatar3D.new()
	avatar.name = "GangBeastsAvatar"
	avatar.preset = GangBeastsAvatar3D.Preset.YOUSSEF
	model_root.add_child(avatar)
	avatar.apply_equipped_outfit()


func _sync_avatar_outfit() -> void:
	if avatar != null and is_instance_valid(avatar):
		avatar.apply_equipped_outfit()


func _gs() -> Node:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		return (ml as SceneTree).root.get_node_or_null("GameState")
	return null


func _release_cam_drag() -> void:
	if not _dragging_cam:
		return
	_dragging_cam = false
	if DisplayServer.get_name() != "headless":
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			var vp: Viewport = get_viewport()
			if vp != null:
				vp.warp_mouse(_drag_start_mouse_pos)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release_cam_drag()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_MOUSE_EXIT:
		if DisplayServer.get_name() != "headless" and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			_dragging_cam = false
		elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
			_release_cam_drag()


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		_release_cam_drag()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				_dragging_cam = true
				var vp: Viewport = get_viewport()
				if vp != null:
					_drag_start_mouse_pos = vp.get_mouse_position()
				if DisplayServer.get_name() != "headless":
					Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			else:
				_release_cam_drag()
	elif event is InputEventMouseMotion and _dragging_cam:
		var mm := event as InputEventMouseMotion
		var sens: float = 1.0
		var y_sign: float = -1.0
		var ml: MainLoop = Engine.get_main_loop()
		if ml is SceneTree:
			var sm: Node = (ml as SceneTree).root.get_node_or_null("SettingsManager")
			if sm != null:
				sens = float(sm.get("mouse_sensitivity"))
				if bool(sm.get("invert_y")):
					y_sign = 1.0
		_yaw -= mm.relative.x * 0.0045 * sens
		_pitch = clampf(_pitch + mm.relative.y * 0.0035 * sens * y_sign, -0.78, -0.06)
		_cam_assist_cd = 0.75
		_apply_camera_angles()


func _apply_camera_angles() -> void:
	if cam_pivot != null:
		cam_pivot.rotation = Vector3(_pitch, _yaw, 0.0)


func set_camera_yaw(yaw_rad: float) -> void:
	_yaw = yaw_rad
	_apply_camera_angles()


func set_indoor_camera(length: float = 3.5, pitch_rad: float = -0.25) -> void:
	_is_indoor = true
	if spring_arm != null:
		spring_arm.spring_length = length
	_pitch = clampf(pitch_rad, -0.75, -0.06)
	_apply_camera_angles()


func get_camera_yaw() -> float:
	return _yaw


func _play_sfx(cue: String, pitch: float = 1.0, db: float = -8.0) -> void:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var sfx: Node = (ml as SceneTree).root.get_node_or_null("SfxSynth")
		if sfx != null:
			sfx.play(cue, pitch, db)


func _spawn_dust_puff(pos: Vector3) -> void:
	var parent_n: Node = get_parent()
	if parent_n == null:
		return
	var dust := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.32
	dust.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.92, 0.88, 0.80, 0.65)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.95
	dust.material_override = mat
	dust.position = pos + Vector3(randf_range(-0.14, 0.14), 0.12, randf_range(-0.14, 0.14))
	parent_n.add_child(dust)
	_dust_particles.append({"node": dust, "life": 0.35})


func _step_dust_particles(delta: float) -> void:
	var alive: Array[Dictionary] = []
	for d: Dictionary in _dust_particles:
		var n: MeshInstance3D = d["node"] as MeshInstance3D
		if not is_instance_valid(n):
			continue
		var life: float = float(d["life"]) - delta
		if life <= 0.0:
			n.queue_free()
			continue
		d["life"] = life
		n.position.y += delta * 0.9
		n.scale = Vector3.ONE * (0.45 + (1.0 - life / 0.35) * 1.1)
		var mat := n.material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color.a = clampf(life / 0.35, 0.0, 1.0) * 0.55
		alive.append(d)
	_dust_particles = alive


func _physics_process(delta: float) -> void:
	_step_dust_particles(delta)
	_dash_cd = maxf(0.0, _dash_cd - delta)
	_cam_assist_cd = maxf(0.0, _cam_assist_cd - delta)
	var was_on_floor: bool = is_on_floor()

	if not input_enabled:
		_release_cam_drag()
		velocity = velocity.move_toward(Vector3(0.0, velocity.y, 0.0), FRICTION * delta)
		if not was_on_floor:
			velocity.y -= GRAVITY * delta
		move_and_slide()
		if avatar != null:
			avatar.update_locomotion(delta, Vector3(velocity.x, 0.0, velocity.z), velocity.y, is_on_floor(), false)
		return

	# Optional camera orbit via Arrow Left/Right (skipped if player bound Arrows to move)
	var cam_turn: float = 0.0
	var sm_cam: Node = get_tree().root.get_node_or_null("SettingsManager") if is_inside_tree() else null
	var left_bound_move: bool = sm_cam != null and (int(sm_cam.get("keybinds").get("move_left", 0)) == KEY_LEFT or int(sm_cam.get("keybinds").get("move_right", 0)) == KEY_LEFT)
	var right_bound_move: bool = sm_cam != null and (int(sm_cam.get("keybinds").get("move_left", 0)) == KEY_RIGHT or int(sm_cam.get("keybinds").get("move_right", 0)) == KEY_RIGHT)
	if not left_bound_move and Input.is_key_pressed(KEY_LEFT):
		cam_turn += 1.0
	if not right_bound_move and Input.is_key_pressed(KEY_RIGHT):
		cam_turn -= 1.0
	if absf(cam_turn) > 0.01:
		_yaw += cam_turn * delta * 1.75
		_cam_assist_cd = 0.75
		_apply_camera_angles()

	if was_on_floor:
		_coyote = 0.14
	else:
		_coyote = maxf(0.0, _coyote - delta)

	if Input.is_action_just_pressed("jump"):
		_jump_buf = 0.14
	else:
		_jump_buf = maxf(0.0, _jump_buf - delta)

	var in_x: float = Input.get_axis("move_left", "move_right")
	var in_y: float = Input.get_axis("move_up", "move_down")
	var basis_yaw := Basis(Vector3.UP, _yaw)
	var cam_fwd: Vector3 = (basis_yaw * Vector3.FORWARD)
	var cam_right: Vector3 = (basis_yaw * Vector3.RIGHT)
	var move_dir: Vector3 = (cam_right * in_x - cam_fwd * in_y)
	move_dir.y = 0.0
	if move_dir.length_squared() > 0.01:
		move_dir = move_dir.normalized()

	# Subtle side-movement camera assist outdoors only while unobstructed & idle from RMB drag
	var actual_speed: float = Vector2(velocity.x, velocity.z).length()
	if not _is_indoor and not _dragging_cam and _cam_assist_cd <= 0.0 and actual_speed > 1.2 and absf(in_x) > 0.25 and absf(in_y) < 0.25:
		_yaw -= in_x * delta * 0.72
		_apply_camera_angles()

	var sprint_held: bool = Input.is_action_pressed("dash")
	if Input.is_action_just_pressed("dash") and _dash_cd <= 0.0:
		_dash_timer = 0.18
		_dash_cd = 0.48
		var model_fwd := Vector3(sin(model_root.rotation.y), 0.0, cos(model_root.rotation.y))
		var d_dir: Vector3 = move_dir if move_dir.length_squared() > 0.01 else model_fwd
		velocity.x = d_dir.x * DASH_BURST_SPEED
		velocity.z = d_dir.z * DASH_BURST_SPEED
		_play_sfx("dash", 1.15, -9.0)
		_spawn_dust_puff(global_position)

	if _dash_timer > 0.0:
		_dash_timer -= delta
		cam.fov = lerpf(cam.fov, 70.0, delta * 15.0)
	else:
		var top_spd: float = SPRINT_SPEED if sprint_held else WALK_SPEED
		cam.fov = lerpf(cam.fov, 66.0 if (sprint_held and move_dir.length_squared() > 0.01) else 62.0, delta * 10.0)
		var target_xz := Vector2(move_dir.x, move_dir.z) * top_spd
		var cur_xz := Vector2(velocity.x, velocity.z)
		var rate: float = (ACCEL if move_dir.length_squared() > 0.01 else FRICTION) if is_on_floor() else AIR_ACCEL
		var next_xz: Vector2 = cur_xz.move_toward(target_xz, rate * delta)
		velocity.x = next_xz.x
		velocity.z = next_xz.y

	if not was_on_floor:
		velocity.y -= GRAVITY * delta

	if _jump_buf > 0.0 and _coyote > 0.0:
		velocity.y = JUMP_VEL
		_jump_buf = 0.0
		_coyote = 0.0
		_play_sfx("jump", 1.15, -10.0)
		if avatar != null:
			avatar.trigger_jump_stretch()
		_spawn_dust_puff(global_position)

	move_and_slide()

	if not was_on_floor and is_on_floor():
		if avatar != null:
			avatar.trigger_land_squash()
		_spawn_dust_puff(global_position)
		_play_sfx("footstep", 0.9, -11.0)

	# Smooth vertical camera pivot damping so steps/jumps feel grounded & fluid
	if cam_pivot != null:
		var target_piv_y: float = 1.52 + clampf(velocity.y * 0.018, -0.18, 0.20)
		cam_pivot.position.y = lerpf(cam_pivot.position.y, target_piv_y, delta * 10.0)

	var horiz_vel := Vector3(velocity.x, 0.0, velocity.z)
	var h_speed: float = horiz_vel.length()
	if h_speed > 0.35:
		var target_angle: float = atan2(velocity.x, velocity.z)
		model_root.rotation.y = lerp_angle(model_root.rotation.y, target_angle, delta * 16.0)
		_step_cd -= delta
		if _step_cd <= 0.0 and is_on_floor():
			_step_cd = 0.22 if sprint_held else 0.32
			_play_sfx("footstep", randf_range(0.92, 1.12), -14.0)

	if avatar != null:
		avatar.update_locomotion(delta, horiz_vel, velocity.y, is_on_floor(), _dash_timer > 0.0)
