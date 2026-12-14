class_name Player3D
extends CharacterBody3D
## Nimble third-person 3D controller for the Cairo Street -> Cyber El-Sa3ada Café overworld.
## Instant acceleration, Shift dash with FOV kick, coyote jump, and CC0 .glb character rig.

const WALK_SPEED: float = 7.6
const DASH_SPEED: float = 15.2
const ACCEL: float = 52.0
const FRICTION: float = 46.0
const JUMP_VEL: float = 7.8
const GRAVITY: float = 22.0

var model_root: Node3D = null
var spring_arm: SpringArm3D = null
var cam: Camera3D = null
var input_enabled: bool = true

var _yaw: float = 0.0
var _pitch: float = -0.32
var _coyote: float = 0.0
var _jump_buf: float = 0.0
var _dash_timer: float = 0.0
var _dash_cd: float = 0.0
var _step_cd: float = 0.0
var _walk_phase: float = 0.0
var _anim_player: AnimationPlayer = null
var _dragging_cam: bool = false


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.40
	cap.height = 1.62
	col.shape = cap
	col.position = Vector3(0.0, 0.81, 0.0)
	add_child(col)

	model_root = Node3D.new()
	model_root.name = "YoussefModel"
	model_root.rotation.y = PI
	add_child(model_root)
	_attach_cc0_character()

	var cam_pivot := Node3D.new()
	cam_pivot.name = "CameraPivot"
	cam_pivot.position = Vector3(0.0, 1.48, 0.0)
	add_child(cam_pivot)

	spring_arm = SpringArm3D.new()
	spring_arm.spring_length = 5.4
	spring_arm.margin = 0.25
	spring_arm.collision_mask = 1
	cam_pivot.add_child(spring_arm)

	cam = Camera3D.new()
	cam.current = true
	cam.fov = 62.0
	spring_arm.add_child(cam)
	_apply_camera_angles()


func _attach_cc0_character() -> void:
	var path: String = "res://assets/models/characters/character-male-a.glb"
	if ResourceLoader.exists(path):
		var packed := ResourceLoader.load(path) as PackedScene
		if packed != null:
			var inst: Node = packed.instantiate()
			if inst is Node3D:
				var n3 := inst as Node3D
				# AABB height is 0.67m -> 2.4x gives realistic 1.61m human proportion
				n3.scale = Vector3(2.4, 2.4, 2.4)
				model_root.add_child(n3)
				_anim_player = _find_animation_player(n3)
				return

	# Lightweight safety capsule fallback only if resource is absent
	var fallback := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.34
	mesh.height = 1.45
	fallback.mesh = mesh
	fallback.position = Vector3(0.0, 0.8, 0.0)
	model_root.add_child(fallback)


func _find_animation_player(root: Node) -> AnimationPlayer:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is AnimationPlayer:
			return cur as AnimationPlayer
		for ch: Node in cur.get_children():
			stack.append(ch)
	return null


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_dragging_cam = mb.pressed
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
		_pitch = clampf(_pitch + mm.relative.y * 0.0035 * sens * y_sign, -0.78, -0.08)
		_apply_camera_angles()


func _apply_camera_angles() -> void:
	if spring_arm != null and spring_arm.get_parent() is Node3D:
		var pivot := spring_arm.get_parent() as Node3D
		pivot.rotation = Vector3(_pitch, _yaw, 0.0)


func set_camera_yaw(yaw_rad: float) -> void:
	_yaw = yaw_rad
	_apply_camera_angles()


func _play_sfx(cue: String, pitch: float = 1.0, db: float = -8.0) -> void:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var sfx: Node = (ml as SceneTree).root.get_node_or_null("SfxSynth")
		if sfx != null:
			sfx.play(cue, pitch, db)


func _physics_process(delta: float) -> void:
	_dash_cd = maxf(0.0, _dash_cd - delta)
	var was_on_floor: bool = is_on_floor()

	if not input_enabled:
		velocity = velocity.move_toward(Vector3(0.0, velocity.y, 0.0), FRICTION * delta)
		if not was_on_floor:
			velocity.y -= GRAVITY * delta
		move_and_slide()
		return

	# Optional Q / Left-Right smooth cam nudge if not dragging
	if Input.is_action_pressed("throwable") and not Input.is_key_pressed(KEY_L):
		_yaw += delta * 1.4
		_apply_camera_angles()

	if was_on_floor:
		_coyote = 0.12
	else:
		_coyote = maxf(0.0, _coyote - delta)

	if Input.is_action_just_pressed("jump"):
		_jump_buf = 0.12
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

	if Input.is_action_just_pressed("dash") and _dash_cd <= 0.0:
		_dash_timer = 0.18
		_dash_cd = 0.45
		var d_dir: Vector3 = move_dir if move_dir.length_squared() > 0.01 else (cam_fwd)
		velocity.x = d_dir.x * DASH_SPEED
		velocity.z = d_dir.z * DASH_SPEED
		_play_sfx("dash", 1.15, -9.0)

	if _dash_timer > 0.0:
		_dash_timer -= delta
		cam.fov = lerpf(cam.fov, 69.0, delta * 16.0)
	else:
		cam.fov = lerpf(cam.fov, 62.0, delta * 10.0)
		var target_xz := Vector2(move_dir.x, move_dir.z) * WALK_SPEED
		var cur_xz := Vector2(velocity.x, velocity.z)
		var rate: float = ACCEL if move_dir.length_squared() > 0.01 else FRICTION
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
		model_root.scale = Vector3(0.86, 1.20, 0.86)

	move_and_slide()

	if not was_on_floor and is_on_floor():
		model_root.scale = Vector3(1.18, 0.82, 1.18)
		_play_sfx("footstep", 0.9, -11.0)

	# Smoothly orient Youssef toward velocity & animate bounce/stride
	var h_speed: float = Vector2(velocity.x, velocity.z).length()
	if h_speed > 0.35:
		var target_angle: float = atan2(velocity.x, velocity.z)
		model_root.rotation.y = lerp_angle(model_root.rotation.y, target_angle, delta * 16.0)
		_walk_phase += delta * (14.0 if _dash_timer > 0.0 else 10.0)
		model_root.position.y = absf(sin(_walk_phase)) * 0.09
		model_root.rotation.x = lerpf(model_root.rotation.x, 0.14 if _dash_timer > 0.0 else 0.06, delta * 12.0)
		_step_cd -= delta
		if _step_cd <= 0.0 and is_on_floor():
			_step_cd = 0.24 if _dash_timer > 0.0 else 0.34
			_play_sfx("footstep", randf_range(0.92, 1.12), -14.0)
		if _anim_player != null and _anim_player.has_animation("walk") and _anim_player.current_animation != "walk":
			_anim_player.play("walk", 0.1, 1.35)
	else:
		model_root.position.y = lerpf(model_root.position.y, 0.0, delta * 12.0)
		model_root.rotation.x = lerpf(model_root.rotation.x, 0.0, delta * 12.0)
		if _anim_player != null and _anim_player.has_animation("idle") and _anim_player.current_animation != "idle":
			_anim_player.play("idle", 0.15)

	model_root.scale = model_root.scale.lerp(Vector3.ONE, delta * 12.0)
