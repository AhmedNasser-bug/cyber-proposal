class_name GangBeastsAvatar3D
extends Node3D
## Procedural chunky rubbery Gang Beasts-style 3D character rig.
## Features spring-damper jelly torso/head wobble, floppy arms, waddle stride,
## seated typing poses, expressive mouth/blush/blink faces, head tracking, and distinct 3D outfit geometry.

enum Preset {
	YOUSSEF,
	AMMO_SAYED,
	AMMO_ADEL,
	CAFE_PATRON_A,
	CAFE_PATRON_B,
	CAFE_PATRON_C,
	STREET_NEIGHBOR_A,
	STREET_NEIGHBOR_B,
	BABA,
	MAMA,
	FARAH,
}

@export var preset: Preset = Preset.YOUSSEF:
	set(val):
		preset = val
		if is_inside_tree() and _rig_built:
			_apply_preset_look()

var hips_pivot: Node3D = null
var torso_mesh: MeshInstance3D = null
var head_pivot: Node3D = null
var head_mesh: MeshInstance3D = null
var left_arm_pivot: Node3D = null
var right_arm_pivot: Node3D = null
var left_leg_pivot: Node3D = null
var right_leg_pivot: Node3D = null
var left_foot_mesh: MeshInstance3D = null
var right_foot_mesh: MeshInstance3D = null
var outfit_attachment_root: Node3D = null

var _eye_l: MeshInstance3D = null
var _eye_r: MeshInstance3D = null
var _mouth: MeshInstance3D = null
var _blush_l: MeshInstance3D = null
var _blush_r: MeshInstance3D = null
var _brow_l: MeshInstance3D = null
var _brow_r: MeshInstance3D = null
var _base_brow_rot_deg: float = 0.0
var _rig_built: bool = false
var _seated: bool = false

# Materials reused cleanly for outfit recoloring
var _torso_mat: StandardMaterial3D = null
var _leg_mat: StandardMaterial3D = null
var _foot_mat: StandardMaterial3D = null
var _skin_mat: StandardMaterial3D = null
var _sleeve_mat: StandardMaterial3D = null

# Outfit & Accessory containers (torso + legs + feet)
var _preset_extras: Array[Node3D] = []
var _outfit_nodes: Dictionary[String, Node3D] = {}
var _sweets_node: Node3D = null

# Spring-damper state for floppy Gang Beasts momentum + NPC ambient look-at & blink
var _prev_horiz_vel: Vector3 = Vector3.ZERO
var _torso_tilt_x: float = 0.0
var _torso_tilt_z: float = 0.0
var _torso_vel_x: float = 0.0
var _torso_vel_z: float = 0.0
var _head_bob_x: float = 0.0
var _head_bob_z: float = 0.0
var _head_vel_x: float = 0.0
var _head_vel_z: float = 0.0
var _stride_phase: float = 0.0
var _idle_time: float = 0.0
var _blink_timer: float = 2.6
var _look_yaw: float = 0.0
var _look_pitch: float = 0.0
var _squash_vec: Vector3 = Vector3.ONE
var _emote_kind: String = ""
var _emote_timer: float = 0.0


func _ready() -> void:
	if not _rig_built:
		_build_rig()
	_apply_preset_look()
	if preset == Preset.YOUSSEF:
		apply_equipped_outfit()


func _make_clay_mat(col: Color, rough: float = 0.62, metal: float = 0.04) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = rough
	mat.metallic = metal
	return mat


func _build_rig() -> void:
	_rig_built = true
	_idle_time = randf() * 10.0
	_blink_timer = randf_range(1.5, 4.0)

	_skin_mat = _make_clay_mat(Color("f4b98d"), 0.58, 0.02)
	_torso_mat = _make_clay_mat(Color("0284c7"), 0.62, 0.04)
	_sleeve_mat = _make_clay_mat(Color("0369a1"), 0.62, 0.04)
	_leg_mat = _make_clay_mat(Color("1e293b"), 0.66, 0.02)
	_foot_mat = _make_clay_mat(Color("f1f5f9"), 0.52, 0.05)

	hips_pivot = Node3D.new()
	hips_pivot.name = "HipsPivot"
	hips_pivot.position = Vector3(0.0, 0.56, 0.0)
	add_child(hips_pivot)

	# Plump jellybean torso
	torso_mesh = MeshInstance3D.new()
	torso_mesh.name = "TorsoMesh"
	var t_cap := CapsuleMesh.new()
	t_cap.radius = 0.30
	t_cap.height = 0.78
	torso_mesh.mesh = t_cap
	torso_mesh.material_override = _torso_mat
	torso_mesh.position = Vector3(0.0, 0.34, 0.0)
	torso_mesh.scale = Vector3(1.12, 1.0, 0.94)
	hips_pivot.add_child(torso_mesh)

	outfit_attachment_root = Node3D.new()
	outfit_attachment_root.name = "OutfitAttachmentRoot"
	torso_mesh.add_child(outfit_attachment_root)

	# Oversized Gang Beasts bobble head
	head_pivot = Node3D.new()
	head_pivot.name = "HeadPivot"
	head_pivot.position = Vector3(0.0, 0.76, 0.0)
	hips_pivot.add_child(head_pivot)

	head_mesh = MeshInstance3D.new()
	head_mesh.name = "HeadMesh"
	var h_sph := SphereMesh.new()
	h_sph.radius = 0.29
	h_sph.height = 0.58
	head_mesh.mesh = h_sph
	head_mesh.material_override = _skin_mat
	head_mesh.position = Vector3(0.0, 0.24, 0.0)
	head_mesh.scale = Vector3(1.02, 1.06, 0.96)
	head_pivot.add_child(head_mesh)

	# Glossy dark button eyes + cute stubby nose + mouth + cheek blush + expressive brows
	var eye_mat := _make_clay_mat(Color("090d16"), 0.12, 0.08)
	var es := SphereMesh.new()
	es.radius = 0.042
	es.height = 0.084
	_eye_l = MeshInstance3D.new()
	_eye_l.mesh = es
	_eye_l.material_override = eye_mat
	_eye_l.position = Vector3(-0.105, 0.26, 0.255)
	head_pivot.add_child(_eye_l)

	_eye_r = MeshInstance3D.new()
	_eye_r.mesh = es
	_eye_r.material_override = eye_mat
	_eye_r.position = Vector3(0.105, 0.26, 0.255)
	head_pivot.add_child(_eye_r)

	var nose := MeshInstance3D.new()
	var ns := SphereMesh.new()
	ns.radius = 0.045
	ns.height = 0.08
	nose.mesh = ns
	nose.material_override = _make_clay_mat(Color("e89e70"), 0.58, 0.02)
	nose.position = Vector3(0.0, 0.205, 0.285)
	head_pivot.add_child(nose)

	_mouth = MeshInstance3D.new()
	var mm := CapsuleMesh.new()
	mm.radius = 0.024
	mm.height = 0.085
	_mouth.mesh = mm
	_mouth.material_override = _make_clay_mat(Color("451a03"), 0.45, 0.02)
	_mouth.position = Vector3(0.0, 0.115, 0.262)
	_mouth.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	head_pivot.add_child(_mouth)

	var blush_mat := _make_clay_mat(Color("fb7185"), 0.75, 0.0)
	var blm := SphereMesh.new()
	blm.radius = 0.042
	blm.height = 0.05
	_blush_l = MeshInstance3D.new()
	_blush_l.mesh = blm
	_blush_l.material_override = blush_mat
	_blush_l.position = Vector3(-0.155, 0.185, 0.232)
	_blush_l.scale = Vector3(1.15, 0.7, 0.5)
	head_pivot.add_child(_blush_l)

	_blush_r = MeshInstance3D.new()
	_blush_r.mesh = blm
	_blush_r.material_override = blush_mat
	_blush_r.position = Vector3(0.155, 0.185, 0.232)
	_blush_r.scale = Vector3(1.15, 0.7, 0.5)
	head_pivot.add_child(_blush_r)

	var brow_mat := _make_clay_mat(Color("1e1b18"), 0.65, 0.02)
	_brow_l = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.095, 0.028, 0.03)
	_brow_l.mesh = bm
	_brow_l.material_override = brow_mat
	_brow_l.position = Vector3(-0.105, 0.34, 0.262)
	head_pivot.add_child(_brow_l)

	_brow_r = MeshInstance3D.new()
	_brow_r.mesh = bm
	_brow_r.material_override = brow_mat
	_brow_r.position = Vector3(0.105, 0.34, 0.262)
	head_pivot.add_child(_brow_r)

	# Floppy rubbery arms + rounded mitten hands
	left_arm_pivot = _build_arm(-0.37, "LeftArmPivot")
	right_arm_pivot = _build_arm(0.37, "RightArmPivot")

	# Stubby waddling legs + chunky shoes
	left_leg_pivot = _build_leg(-0.165, "LeftLegPivot", true)
	right_leg_pivot = _build_leg(0.165, "RightLegPivot", false)

	_build_youssef_outfit_meshes()


func _build_arm(x_offset: float, node_name: String) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = node_name
	pivot.position = Vector3(x_offset, 0.60, 0.0)
	hips_pivot.add_child(pivot)

	var arm := MeshInstance3D.new()
	var ac := CapsuleMesh.new()
	ac.radius = 0.10
	ac.height = 0.54
	arm.mesh = ac
	arm.material_override = _sleeve_mat
	arm.position = Vector3(0.0, -0.22, 0.0)
	pivot.add_child(arm)

	var hand := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radius = 0.11
	hs.height = 0.22
	hand.mesh = hs
	hand.material_override = _skin_mat
	hand.position = Vector3(0.0, -0.49, 0.02)
	pivot.add_child(hand)
	return pivot


func _build_leg(x_offset: float, node_name: String, is_left: bool) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = node_name
	pivot.position = Vector3(x_offset, 0.04, 0.0)
	hips_pivot.add_child(pivot)

	var leg := MeshInstance3D.new()
	var lc := CapsuleMesh.new()
	lc.radius = 0.11
	lc.height = 0.44
	leg.mesh = lc
	leg.material_override = _leg_mat
	leg.position = Vector3(0.0, -0.22, 0.0)
	pivot.add_child(leg)

	var foot := MeshInstance3D.new()
	var fb := BoxMesh.new()
	fb.size = Vector3(0.20, 0.13, 0.30)
	foot.mesh = fb
	foot.material_override = _foot_mat
	foot.position = Vector3(0.0, -0.47, 0.055)
	pivot.add_child(foot)
	if is_left:
		left_foot_mesh = foot
	else:
		right_foot_mesh = foot
	return pivot


func _build_youssef_outfit_meshes() -> void:
	# Formal Suit: collar, dark navy lapels, 3 metallic buttons, crimson pocket square
	var suit_group := Node3D.new()
	suit_group.name = "Outfit_formal_suit"
	var collar := MeshInstance3D.new()
	var col_box := BoxMesh.new()
	col_box.size = Vector3(0.26, 0.12, 0.18)
	collar.mesh = col_box
	collar.material_override = _make_clay_mat(Color("f8fafc"), 0.55)
	collar.position = Vector3(0.0, 0.28, 0.21)
	suit_group.add_child(collar)
	for lx: float in [-0.14, 0.14]:
		var lapel := MeshInstance3D.new()
		var lb := BoxMesh.new()
		lb.size = Vector3(0.11, 0.36, 0.10)
		lapel.mesh = lb
		lapel.material_override = _make_clay_mat(Color("0f172a"), 0.52)
		lapel.position = Vector3(lx, 0.10, 0.26)
		suit_group.add_child(lapel)
	for bi: int in range(3):
		var btn := MeshInstance3D.new()
		var bb := CylinderMesh.new()
		bb.top_radius = 0.025
		bb.bottom_radius = 0.025
		bb.height = 0.04
		btn.mesh = bb
		btn.material_override = _make_clay_mat(Color("fde047"), 0.25, 0.65)
		btn.position = Vector3(0.0, -0.04 - float(bi) * 0.09, 0.285)
		btn.rotation_degrees = Vector3(90, 0, 0)
		suit_group.add_child(btn)
	var p_sq := MeshInstance3D.new()
	var psb := BoxMesh.new()
	psb.size = Vector3(0.08, 0.055, 0.05)
	p_sq.mesh = psb
	p_sq.material_override = _make_clay_mat(Color("f43f5e"), 0.45)
	p_sq.position = Vector3(0.15, 0.16, 0.27)
	suit_group.add_child(p_sq)
	suit_group.visible = false
	outfit_attachment_root.add_child(suit_group)
	_outfit_nodes["formal_suit"] = suit_group

	# Silk burgundy tie
	var tie_group := Node3D.new()
	tie_group.name = "Outfit_formal_tie"
	var tie := MeshInstance3D.new()
	var tb := BoxMesh.new()
	tb.size = Vector3(0.085, 0.34, 0.06)
	tie.mesh = tb
	tie.material_override = _make_clay_mat(Color("be123c"), 0.38, 0.12)
	tie.position = Vector3(0.0, 0.11, 0.30)
	tie_group.add_child(tie)
	tie_group.visible = false
	outfit_attachment_root.add_child(tie_group)
	_outfit_nodes["formal_tie"] = tie_group

	# Linen open blazer panels + cream undershirt
	var blazer_group := Node3D.new()
	blazer_group.name = "Outfit_casual_blazer"
	for bx: float in [-0.16, 0.16]:
		var side := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(0.12, 0.42, 0.12)
		side.mesh = sb
		side.material_override = _make_clay_mat(Color("0d9488"), 0.60)
		side.position = Vector3(bx, 0.04, 0.24)
		blazer_group.add_child(side)
	blazer_group.visible = false
	outfit_attachment_root.add_child(blazer_group)
	_outfit_nodes["casual_blazer"] = blazer_group

	# Casual Jeans: brown belt & brass buckle on waist + denim ankle cuffs on both legs
	var jeans_group := Node3D.new()
	jeans_group.name = "Outfit_casual_jeans"
	var belt := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.62, 0.075, 0.56)
	belt.mesh = bm
	belt.material_override = _make_clay_mat(Color("451a03"), 0.50)
	belt.position = Vector3(0.0, -0.32, 0.0)
	jeans_group.add_child(belt)
	var buckle := MeshInstance3D.new()
	var bkm := BoxMesh.new()
	bkm.size = Vector3(0.11, 0.085, 0.06)
	buckle.mesh = bkm
	buckle.material_override = _make_clay_mat(Color("fbbf24"), 0.22, 0.70)
	buckle.position = Vector3(0.0, -0.32, 0.28)
	jeans_group.add_child(buckle)
	jeans_group.visible = false
	outfit_attachment_root.add_child(jeans_group)
	_outfit_nodes["casual_jeans"] = jeans_group

	# Wild Ahly football jersey stripes
	var jersey_group := Node3D.new()
	jersey_group.name = "Outfit_wild_jersey"
	for sx: float in [-0.12, 0.0, 0.12]:
		var stripe := MeshInstance3D.new()
		var st_box := BoxMesh.new()
		st_box.size = Vector3(0.055, 0.42, 0.07)
		stripe.mesh = st_box
		stripe.material_override = _make_clay_mat(Color("0f172a") if absf(sx) > 0.01 else Color("f8fafc"), 0.58)
		stripe.position = Vector3(sx, 0.04, 0.275)
		jersey_group.add_child(stripe)
	jersey_group.visible = false
	outfit_attachment_root.add_child(jersey_group)
	_outfit_nodes["wild_jersey"] = jersey_group

	# Wild Cargo Shorts mounted on BOTH leg pivots so knees/calves read clearly!
	var shorts_group := Node3D.new()
	shorts_group.name = "Outfit_wild_shorts_marker"
	var shorts_mat := _make_clay_mat(Color("ca8a04"), 0.65)
	for leg_piv: Node3D in [left_leg_pivot, right_leg_pivot]:
		var cuff := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.135
		cm.bottom_radius = 0.145
		cm.height = 0.24
		cuff.mesh = cm
		cuff.material_override = shorts_mat
		cuff.position = Vector3(0.0, -0.10, 0.0)
		leg_piv.add_child(cuff)
		# Add reference tracking via meta or holder inside shorts_group mirror
		shorts_group.set_meta("l_cuff" if leg_piv == left_leg_pivot else "r_cuff", cuff)
		cuff.visible = false
	outfit_attachment_root.add_child(shorts_group)
	_outfit_nodes["wild_shorts"] = shorts_group

	# Wild Shibshib orange slide straps on feet
	var shib_group := Node3D.new()
	shib_group.name = "Outfit_wild_shibshib"
	var strap_mat := _make_clay_mat(Color("fb923c"), 0.45)
	for foot_m: MeshInstance3D in [left_foot_mesh, right_foot_mesh]:
		var strap := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(0.22, 0.065, 0.11)
		strap.mesh = sb
		strap.material_override = strap_mat
		strap.position = Vector3(0.0, 0.055, 0.02)
		foot_m.add_child(strap)
		strap.visible = false
		shib_group.set_meta("l_strap" if foot_m == left_foot_mesh else "r_strap", strap)
	outfit_attachment_root.add_child(shib_group)
	_outfit_nodes["wild_shibshib"] = shib_group

	# El-Abd golden-ribboned Sweets Box tucked cleanly under left arm
	_sweets_node = Node3D.new()
	_sweets_node.name = "SweetsBoxProp"
	var box_mesh := MeshInstance3D.new()
	var bx_m := BoxMesh.new()
	bx_m.size = Vector3(0.28, 0.13, 0.28)
	box_mesh.mesh = bx_m
	box_mesh.material_override = _make_clay_mat(Color("fde68a"), 0.42, 0.08)
	_sweets_node.add_child(box_mesh)
	var rib := MeshInstance3D.new()
	var rb := BoxMesh.new()
	rb.size = Vector3(0.30, 0.145, 0.065)
	rib.mesh = rb
	rib.material_override = _make_clay_mat(Color("e11d48"), 0.35)
	_sweets_node.add_child(rib)
	_sweets_node.position = Vector3(-0.34, -0.04, 0.18)
	_sweets_node.visible = false
	outfit_attachment_root.add_child(_sweets_node)


func _clear_preset_extras() -> void:
	for n: Node3D in _preset_extras:
		if is_instance_valid(n):
			n.queue_free()
	_preset_extras.clear()


func _add_head_extra(mesh_res: Mesh, pos: Vector3, col: Color, rot_deg: Vector3 = Vector3.ZERO, rough: float = 0.62) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh_res
	mi.material_override = _make_clay_mat(col, rough, 0.05)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	head_pivot.add_child(mi)
	_preset_extras.append(mi)
	return mi


func _add_torso_extra(mesh_res: Mesh, pos: Vector3, col: Color, rot_deg: Vector3 = Vector3.ZERO, rough: float = 0.60) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh_res
	mi.material_override = _make_clay_mat(col, rough, 0.05)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	torso_mesh.add_child(mi)
	_preset_extras.append(mi)
	return mi


func _apply_preset_look() -> void:
	_clear_preset_extras()
	_base_brow_rot_deg = 0.0
	if _mouth != null:
		_mouth.position = Vector3(0.0, 0.115, 0.262)

	var hair_cap := SphereMesh.new()
	hair_cap.radius = 0.265
	hair_cap.height = 0.24

	match preset:
		Preset.YOUSSEF:
			_skin_mat.albedo_color = Color("f4b98d")
			_torso_mat.albedo_color = Color("0284c7")
			_sleeve_mat.albedo_color = Color("0369a1")
			_leg_mat.albedo_color = Color("1e293b")
			_foot_mat.albedo_color = Color("f1f5f9")
			_add_head_extra(hair_cap, Vector3(0.0, 0.41, -0.02), Color("1e1b18"), Vector3(-12, 0, 0))
		Preset.AMMO_SAYED:
			_skin_mat.albedo_color = Color("eab084")
			_torso_mat.albedo_color = Color("d97706")
			_sleeve_mat.albedo_color = Color("b45309")
			_leg_mat.albedo_color = Color("292524")
			_foot_mat.albedo_color = Color("451a03")
			var stache := BoxMesh.new()
			stache.size = Vector3(0.22, 0.055, 0.06)
			_add_head_extra(stache, Vector3(0.0, 0.145, 0.285), Color("4b5563"))
			var band := CylinderMesh.new()
			band.top_radius = 0.305
			band.bottom_radius = 0.305
			band.height = 0.07
			_add_head_extra(band, Vector3(0.0, 0.42, 0.0), Color("22d3ee"), Vector3.ZERO, 0.3)
			if _mouth != null:
				_mouth.position = Vector3(0.0, 0.09, 0.258)
		Preset.AMMO_ADEL:
			_skin_mat.albedo_color = Color("ebb588")
			_torso_mat.albedo_color = Color("065f46")
			_sleeve_mat.albedo_color = Color("047857")
			_leg_mat.albedo_color = Color("1e293b")
			_foot_mat.albedo_color = Color("78350f")
			var stache_a := BoxMesh.new()
			stache_a.size = Vector3(0.20, 0.048, 0.05)
			_add_head_extra(stache_a, Vector3(0.0, 0.145, 0.285), Color("1f2937"))
			var glasses := BoxMesh.new()
			glasses.size = Vector3(0.32, 0.075, 0.05)
			_add_head_extra(glasses, Vector3(0.0, 0.26, 0.28), Color("f59e0b"), Vector3.ZERO, 0.2)
			# Measuring tape draped around Adel's shoulders
			var tape := BoxMesh.new()
			tape.size = Vector3(0.46, 0.10, 0.40)
			_add_torso_extra(tape, Vector3(0.0, 0.28, 0.0), Color("fde047"))
			if _mouth != null:
				_mouth.position = Vector3(0.0, 0.09, 0.258)
		Preset.CAFE_PATRON_A, Preset.CAFE_PATRON_B, Preset.CAFE_PATRON_C:
			var hoodie_cols: Array[Color] = [Color("ef4444"), Color("8b5cf6"), Color("10b981")]
			var ci: int = int(preset) - int(Preset.CAFE_PATRON_A)
			_skin_mat.albedo_color = Color("f3ba90")
			_torso_mat.albedo_color = hoodie_cols[ci]
			_sleeve_mat.albedo_color = hoodie_cols[ci].darkened(0.15)
			_leg_mat.albedo_color = Color("0f172a")
			_foot_mat.albedo_color = Color("cbd5e1")
			var cup := CylinderMesh.new()
			cup.top_radius = 0.095
			cup.bottom_radius = 0.095
			cup.height = 0.08
			_add_head_extra(cup, Vector3(-0.30, 0.25, 0.0), Color("111827"), Vector3(0, 0, 90), 0.3)
			_add_head_extra(cup, Vector3(0.30, 0.25, 0.0), Color("111827"), Vector3(0, 0, 90), 0.3)
			_add_head_extra(hair_cap, Vector3(0.0, 0.42, -0.02), Color("1e1b18"), Vector3(-10, 0, 0))
		Preset.STREET_NEIGHBOR_A, Preset.STREET_NEIGHBOR_B:
			_skin_mat.albedo_color = Color("e8af82")
			_torso_mat.albedo_color = Color("f59e0b") if preset == Preset.STREET_NEIGHBOR_A else Color("6366f1")
			_sleeve_mat.albedo_color = _torso_mat.albedo_color.darkened(0.12)
			_leg_mat.albedo_color = Color("334155")
			_foot_mat.albedo_color = Color("475569")
			_add_head_extra(hair_cap, Vector3(0.0, 0.41, -0.02), Color("292524"))
		Preset.BABA:
			_skin_mat.albedo_color = Color("e7ae80")
			_torso_mat.albedo_color = Color("475569")
			_sleeve_mat.albedo_color = Color("334155")
			_leg_mat.albedo_color = Color("1e293b")
			_foot_mat.albedo_color = Color("451a03")
			var baba_stache := BoxMesh.new()
			baba_stache.size = Vector3(0.24, 0.06, 0.06)
			_add_head_extra(baba_stache, Vector3(0.0, 0.145, 0.285), Color("cbd5e1"))
			var specs := BoxMesh.new()
			specs.size = Vector3(0.33, 0.08, 0.045)
			_add_head_extra(specs, Vector3(0.0, 0.26, 0.275), Color("d97706"), Vector3.ZERO, 0.2)
			var taqiyah := CylinderMesh.new()
			taqiyah.top_radius = 0.24
			taqiyah.bottom_radius = 0.26
			taqiyah.height = 0.14
			_add_head_extra(taqiyah, Vector3(0.0, 0.47, -0.02), Color("f1f5f9"))
			var vest_panel := BoxMesh.new()
			vest_panel.size = Vector3(0.18, 0.42, 0.10)
			_add_torso_extra(vest_panel, Vector3(0.0, 0.06, 0.25), Color("334155"))
			_base_brow_rot_deg = -10.0
			if _mouth != null:
				_mouth.position = Vector3(0.0, 0.09, 0.258)
		Preset.MAMA:
			_skin_mat.albedo_color = Color("f4bd92")
			_torso_mat.albedo_color = Color("9333ea")
			_sleeve_mat.albedo_color = Color("7e22ce")
			_leg_mat.albedo_color = Color("581c87")
			_foot_mat.albedo_color = Color("fde68a")
			var scarf := SphereMesh.new()
			scarf.radius = 0.315
			scarf.height = 0.62
			_add_head_extra(scarf, Vector3(0.0, 0.27, -0.04), Color("fef3c7"))
			var shawl := BoxMesh.new()
			shawl.size = Vector3(0.56, 0.20, 0.42)
			_add_torso_extra(shawl, Vector3(0.0, 0.22, 0.02), Color("fde68a"))
		Preset.FARAH:
			_skin_mat.albedo_color = Color("f7c49b")
			_torso_mat.albedo_color = Color("fb7185")
			_sleeve_mat.albedo_color = Color("f43f5e")
			_leg_mat.albedo_color = Color("1e293b")
			_foot_mat.albedo_color = Color("fff1f2")
			var hijab := SphereMesh.new()
			hijab.radius = 0.32
			hijab.height = 0.62
			_add_head_extra(hijab, Vector3(0.0, 0.27, -0.045), Color("fda4af"))
			var pin := SphereMesh.new()
			pin.radius = 0.048
			pin.height = 0.08
			_add_head_extra(pin, Vector3(-0.22, 0.33, 0.16), Color("fde047"), Vector3.ZERO, 0.25)

	trigger_emote(_emote_kind, _emote_timer)


func apply_equipped_outfit() -> void:
	if preset != Preset.YOUSSEF:
		return
	var piece_ids: Array[String] = []
	var sweets: bool = false
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var gs: Node = (ml as SceneTree).root.get_node_or_null("GameState")
		if gs != null:
			sweets = bool(gs.get("has_sweets_box"))
			var equipped: Variant = gs.call("get_equipped_pieces")
			if equipped is Array:
				for p: Variant in equipped:
					if p is Dictionary:
						piece_ids.append(str((p as Dictionary).get("id", "")))
	apply_equipped_outfit_ids(piece_ids, sweets)


## Explicit helper allowing showcases & automated tests to preview any ID combo cleanly.
func apply_equipped_outfit_ids(piece_ids: Array[String], with_sweets: bool = false) -> void:
	for k: String in _outfit_nodes.keys():
		_outfit_nodes[k].visible = piece_ids.has(k)

	var wear_shorts: bool = piece_ids.has("wild_shorts")
	var shorts_node: Node3D = _outfit_nodes.get("wild_shorts", null)
	if shorts_node != null:
		for mk: String in ["l_cuff", "r_cuff"]:
			if shorts_node.has_meta(mk):
				var cuff := shorts_node.get_meta(mk) as Node3D
				if is_instance_valid(cuff):
					cuff.visible = wear_shorts

	var wear_shib: bool = piece_ids.has("wild_shibshib")
	var shib_node: Node3D = _outfit_nodes.get("wild_shibshib", null)
	if shib_node != null:
		for mk: String in ["l_strap", "r_strap"]:
			if shib_node.has_meta(mk):
				var strap := shib_node.get_meta(mk) as Node3D
				if is_instance_valid(strap):
					strap.visible = wear_shib

	if _sweets_node != null:
		_sweets_node.visible = with_sweets

	_torso_mat.albedo_color = Color("0284c7")
	_sleeve_mat.albedo_color = Color("0369a1")
	_leg_mat.albedo_color = Color("1e293b")
	_foot_mat.albedo_color = Color("f1f5f9")

	if piece_ids.has("formal_suit"):
		_torso_mat.albedo_color = Color("1e3a8a")
		_sleeve_mat.albedo_color = Color("1e3a8a")
	elif piece_ids.has("casual_blazer"):
		_torso_mat.albedo_color = Color("0f766e")
		_sleeve_mat.albedo_color = Color("0f766e")
	elif piece_ids.has("wild_jersey"):
		_torso_mat.albedo_color = Color("dc2626")
		_sleeve_mat.albedo_color = Color("b91c1c")

	if piece_ids.has("casual_jeans"):
		_leg_mat.albedo_color = Color("1d4ed8")
	elif wear_shorts:
		# Exposed Gang Beasts knees/calves under khaki shorts cuffs
		_leg_mat.albedo_color = _skin_mat.albedo_color

	if piece_ids.has("formal_shoes"):
		_foot_mat.albedo_color = Color("451a03")
	elif piece_ids.has("casual_sneakers"):
		_foot_mat.albedo_color = Color("f8fafc")
	elif wear_shib:
		_foot_mat.albedo_color = _skin_mat.albedo_color


func set_seated(seated: bool) -> void:
	_seated = seated
	if not _rig_built:
		return
	if seated:
		hips_pivot.position = Vector3(0.0, 0.34, 0.0)
		left_leg_pivot.rotation = Vector3(-1.35, 0.0, 0.06)
		right_leg_pivot.rotation = Vector3(-1.35, 0.0, -0.06)
		_emote_kind = "sit_type"
	else:
		hips_pivot.position = Vector3(0.0, 0.56, 0.0)


func trigger_jump_stretch() -> void:
	_squash_vec = Vector3(0.84, 1.24, 0.84)


func trigger_land_squash() -> void:
	_squash_vec = Vector3(1.20, 0.78, 1.20)


func trigger_emote(kind: String, duration: float = 4.0) -> void:
	_emote_kind = kind
	_emote_timer = duration
	if _brow_l == null or _brow_r == null:
		return

	# Always explicitly reset y, rotation, mouth, and blush so emotes never leak state
	_brow_l.position.y = 0.34
	_brow_r.position.y = 0.34
	_brow_l.rotation_degrees = Vector3(0.0, 0.0, _base_brow_rot_deg)
	_brow_r.rotation_degrees = Vector3(0.0, 0.0, -_base_brow_rot_deg)
	if _mouth != null:
		_mouth.scale = Vector3.ONE
		_mouth.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	if _blush_l != null and _blush_r != null:
		_blush_l.visible = false
		_blush_r.visible = false

	match kind:
		"angry":
			_brow_l.position.y = 0.31
			_brow_r.position.y = 0.31
			_brow_l.rotation_degrees = Vector3(0, 0, -22)
			_brow_r.rotation_degrees = Vector3(0, 0, 22)
			if _mouth != null:
				_mouth.scale = Vector3(0.75, 1.25, 1.0)
		"shock":
			_brow_l.position.y = 0.39
			_brow_r.position.y = 0.39
			_brow_l.rotation_degrees = Vector3.ZERO
			_brow_r.rotation_degrees = Vector3.ZERO
			if _mouth != null:
				_mouth.rotation_degrees = Vector3.ZERO
				_mouth.scale = Vector3(1.35, 1.15, 1.0)
		"cheer", "happy":
			_brow_l.position.y = 0.355
			_brow_r.position.y = 0.355
			_brow_l.rotation_degrees = Vector3(0, 0, 8)
			_brow_r.rotation_degrees = Vector3(0, 0, -8)
			if _mouth != null:
				_mouth.scale = Vector3(1.35, 1.4, 1.0)
			if _blush_l != null and _blush_r != null:
				_blush_l.visible = true
				_blush_r.visible = true


func update_locomotion(delta: float, horiz_vel: Vector3, vert_vel: float, on_floor: bool, is_dashing: bool) -> void:
	if not _rig_built:
		return
	var dt: float = minf(delta, 0.05)
	_step_blink(dt)
	var accel_world: Vector3 = (horiz_vel - _prev_horiz_vel) / maxf(0.004, dt)
	_prev_horiz_vel = horiz_vel

	var local_acc: Vector3 = global_transform.basis.inverse() * accel_world
	var speed: float = Vector2(horiz_vel.x, horiz_vel.z).length()

	var target_tilt_x: float = clampf(-local_acc.z * 0.009 + speed * 0.025, -0.34, 0.34)
	var target_tilt_z: float = clampf(local_acc.x * 0.011, -0.32, 0.32)

	var stiffness: float = 95.0
	var damping: float = 11.0
	_torso_vel_x += (target_tilt_x - _torso_tilt_x) * stiffness * dt - _torso_vel_x * damping * dt
	_torso_vel_z += (target_tilt_z - _torso_tilt_z) * stiffness * dt - _torso_vel_z * damping * dt
	_torso_tilt_x = clampf(_torso_tilt_x + _torso_vel_x * dt, -0.36, 0.36)
	_torso_tilt_z = clampf(_torso_tilt_z + _torso_vel_z * dt, -0.36, 0.36)

	_head_vel_x += (_torso_tilt_x * 1.35 - _head_bob_x) * 78.0 * dt - _head_vel_x * 8.5 * dt
	_head_vel_z += (_torso_tilt_z * 1.35 - _head_bob_z) * 78.0 * dt - _head_vel_z * 8.5 * dt
	_head_bob_x = clampf(_head_bob_x + _head_vel_x * dt, -0.40, 0.40)
	_head_bob_z = clampf(_head_bob_z + _head_vel_z * dt, -0.40, 0.40)

	var stride_rate: float = (15.5 if is_dashing else 11.5) if speed > 0.35 else 2.6
	_stride_phase += dt * stride_rate
	var move_blend: float = clampf(speed / 5.5, 0.0, 1.0)

	var waddle: float = sin(_stride_phase) * 0.14 * move_blend
	var bounce: float = absf(sin(_stride_phase)) * 0.095 * move_blend if on_floor else 0.0
	hips_pivot.position.y = 0.56 + bounce
	hips_pivot.rotation = Vector3(_torso_tilt_x, sin(_stride_phase) * 0.12 * move_blend, _torso_tilt_z + waddle)
	head_pivot.rotation = Vector3(_head_bob_x * 0.65, sin(_stride_phase * 0.5) * 0.08 * move_blend, -_head_bob_z * 0.75)

	if not on_floor or is_dashing:
		var air_flail: float = sin(_stride_phase * 1.8) * 0.55
		left_arm_pivot.rotation = Vector3(-1.35 + air_flail + clampf(vert_vel * 0.06, -0.4, 0.4), 0.0, -0.58)
		right_arm_pivot.rotation = Vector3(-1.35 - air_flail + clampf(vert_vel * 0.06, -0.4, 0.4), 0.0, 0.58)
	else:
		var arm_swing: float = sin(_stride_phase) * 0.92 * move_blend
		left_arm_pivot.rotation = Vector3(arm_swing, 0.0, -0.24 - move_blend * 0.16)
		right_arm_pivot.rotation = Vector3(-arm_swing, 0.0, 0.24 + move_blend * 0.16)

	var leg_swing: float = sin(_stride_phase) * 0.85 * move_blend if on_floor else 0.45
	left_leg_pivot.rotation = Vector3(-leg_swing, 0.0, 0.04)
	right_leg_pivot.rotation = Vector3(leg_swing, 0.0, -0.04)

	_squash_vec = _squash_vec.lerp(Vector3.ONE, dt * 11.0)
	scale = _squash_vec


func _step_blink(delta: float) -> void:
	if _eye_l == null or _eye_r == null:
		return
	_blink_timer -= delta
	if _blink_timer <= 0.12:
		var y_sc: float = 0.15 if _blink_timer > 0.0 else 1.0
		_eye_l.scale.y = y_sc
		_eye_r.scale.y = y_sc
		if _blink_timer <= 0.0:
			_blink_timer = randf_range(2.2, 4.4)
			_eye_l.scale.y = 1.0
			_eye_r.scale.y = 1.0


func update_npc_idle(delta: float, emotion_mode: String = "", look_target_world: Vector3 = Vector3.INF) -> void:
	if not _rig_built:
		return
	_step_blink(delta)
	var mode: String = _emote_kind if (_emote_timer > 0.0 and not _emote_kind.is_empty()) else (emotion_mode if not emotion_mode.is_empty() else _emote_kind)
	if _emote_timer > 0.0:
		_emote_timer = maxf(0.0, _emote_timer - delta)
		if _emote_timer <= 0.0 and not _seated:
			_emote_kind = ""
	_idle_time += delta

	var target_look_yaw: float = 0.0
	var target_look_pitch: float = 0.0
	if look_target_world.is_finite() and is_inside_tree():
		var local_tgt: Vector3 = hips_pivot.to_local(look_target_world)
		var planar: float = maxf(0.1, Vector2(local_tgt.x, local_tgt.z).length())
		target_look_yaw = clampf(atan2(local_tgt.x, local_tgt.z), -0.68, 0.68)
		target_look_pitch = clampf(-atan2(local_tgt.y - 0.85, planar), -0.22, 0.22)
	_look_yaw = lerpf(_look_yaw, target_look_yaw, minf(1.0, delta * 5.0))
	_look_pitch = lerpf(_look_pitch, target_look_pitch, minf(1.0, delta * 5.0))

	if _seated or mode == "sit_type":
		var tap_l: float = sin(_idle_time * 16.0) * 0.24
		var tap_r: float = sin(_idle_time * 16.0 + PI) * 0.24
		hips_pivot.position.y = 0.34 + absf(sin(_idle_time * 4.5)) * 0.025
		hips_pivot.rotation = Vector3(0.18, sin(_idle_time * 2.2) * 0.07, sin(_idle_time * 3.1) * 0.05)
		head_pivot.rotation = Vector3(0.12 + sin(_idle_time * 5.0) * 0.06, sin(_idle_time * 2.6) * 0.08 + _look_yaw * 0.35, 0.0)
		left_arm_pivot.rotation = Vector3(-1.15 + tap_l, 0.14, -0.18)
		right_arm_pivot.rotation = Vector3(-1.15 + tap_r, -0.14, 0.18)
		left_leg_pivot.rotation = Vector3(-1.35, 0.0, 0.06)
		right_leg_pivot.rotation = Vector3(-1.35, 0.0, -0.06)
		return

	var bob: float = absf(sin(_idle_time * 2.6)) * 0.03
	hips_pivot.position.y = 0.56 + bob
	match mode:
		"cheer", "happy":
			hips_pivot.position.y = 0.56 + absf(sin(_idle_time * 7.5)) * 0.11
			hips_pivot.rotation = Vector3(0.0, sin(_idle_time * 4.0) * 0.12, sin(_idle_time * 6.0) * 0.10)
			left_arm_pivot.rotation = Vector3(-2.3 + sin(_idle_time * 9.0) * 0.25, 0.0, -0.35)
			right_arm_pivot.rotation = Vector3(-2.3 - sin(_idle_time * 9.0) * 0.25, 0.0, 0.35)
			head_pivot.rotation = Vector3(sin(_idle_time * 7.0) * 0.10 + _look_pitch, _look_yaw, 0.0)
		"angry":
			hips_pivot.rotation = Vector3(0.12, sin(_idle_time * 12.0) * 0.09, sin(_idle_time * 10.0) * 0.07)
			left_arm_pivot.rotation = Vector3(-0.75 + sin(_idle_time * 11.0) * 0.3, 0.0, -0.45)
			right_arm_pivot.rotation = Vector3(-0.75 - sin(_idle_time * 11.0) * 0.3, 0.0, 0.45)
			head_pivot.rotation = Vector3(-0.08 + _look_pitch, sin(_idle_time * 9.0) * 0.12 + _look_yaw, 0.0)
		"shock":
			hips_pivot.rotation = Vector3(-0.14, 0.0, sin(_idle_time * 14.0) * 0.06)
			left_arm_pivot.rotation = Vector3(-1.45, 0.35, -0.55)
			right_arm_pivot.rotation = Vector3(-1.45, -0.35, 0.55)
			head_pivot.rotation = Vector3(-0.16 + _look_pitch, _look_yaw, sin(_idle_time * 8.0) * 0.10)
		"wave":
			hips_pivot.rotation = Vector3(0.0, 0.0, sin(_idle_time * 2.5) * 0.06)
			right_arm_pivot.rotation = Vector3(-2.15, 0.0, 0.32 + sin(_idle_time * 8.5) * 0.35)
			left_arm_pivot.rotation = Vector3(0.05, 0.0, -0.20)
			head_pivot.rotation = Vector3(_look_pitch, sin(_idle_time * 2.5) * 0.08 + _look_yaw, 0.08)
		_:
			hips_pivot.rotation = Vector3(sin(_idle_time * 1.8) * 0.04, 0.0, sin(_idle_time * 1.4) * 0.04)
			head_pivot.rotation = Vector3(sin(_idle_time * 2.1) * 0.05 + _look_pitch, sin(_idle_time * 1.3) * 0.06 + _look_yaw, 0.0)
			left_arm_pivot.rotation = Vector3(sin(_idle_time * 2.0) * 0.08, 0.0, -0.20)
			right_arm_pivot.rotation = Vector3(-sin(_idle_time * 2.0) * 0.08, 0.0, 0.20)
	left_leg_pivot.rotation = Vector3.ZERO
	right_leg_pivot.rotation = Vector3.ZERO
