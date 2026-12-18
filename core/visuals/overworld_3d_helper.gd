class_name Overworld3DHelper
extends RefCounted
## Shared 3D geometry, GLB prop placement, material tinting, recessed storefronts,
## lighting, label, and NPC helpers across all 4 interconnected 3D scenes.


static func spawn_glb(parent: Node3D, path: String, pos: Vector3, rot_deg: Vector3, scale_vec: Vector3) -> Node3D:
	if parent == null or not ResourceLoader.exists(path):
		return null
	var packed := ResourceLoader.load(path) as PackedScene
	if packed == null:
		return null
	var inst: Node = packed.instantiate()
	if inst is Node3D:
		var n3 := inst as Node3D
		n3.position = pos
		n3.rotation_degrees = rot_deg
		n3.scale = scale_vec
		parent.add_child(n3)
		return n3
	return null


static func set_subtree_material(root: Node, col: Color, roughness: float = 0.72, metallic: float = 0.04) -> void:
	if root == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = roughness
	mat.metallic = metallic
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			(cur as MeshInstance3D).material_override = mat
		for ch: Node in cur.get_children():
			stack.append(ch)


static func add_static_box(parent: Node3D, center: Vector3, size_vec: Vector3, col: Color, invisible: bool = false, roughness: float = 0.85, layer_mask: int = 1) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer_mask
	body.collision_mask = 0
	body.position = center

	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size_vec
	cs.shape = box
	body.add_child(cs)

	if not invisible:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size_vec
		mi.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = col
		mat.roughness = roughness
		mi.material_override = mat
		body.add_child(mi)

	parent.add_child(body)
	return body


static func add_decor_box(parent: Node3D, center: Vector3, size_vec: Vector3, col: Color, emit_energy: float = 0.0, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size_vec
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.45 if emit_energy > 0.0 else 0.78
	if emit_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = emit_energy
	mi.material_override = mat
	mi.position = center
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


## Builds a realistic metallic-framed storefront doorway with recessed interior glow & translucent glass.
static func add_glass_storefront(parent: Node3D, center: Vector3, rot_y_deg: float, glass_col: Color, width: float = 2.4, height: float = 2.8) -> Node3D:
	var holder := Node3D.new()
	holder.position = center
	holder.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	parent.add_child(holder)

	var dark_metal := Color("182234")
	var half_w: float = width * 0.5
	# Dark interior recess behind glass
	add_decor_box(holder, Vector3(0.0, height * 0.5, -0.18), Vector3(width - 0.14, height - 0.14, 0.08), Color("0a111e"))
	add_decor_box(holder, Vector3(0.0, height * 0.55, -0.12), Vector3(width * 0.72, height * 0.65, 0.04), glass_col, 0.45)

	# Perimeter door frame, top transom, center mullion, bottom kickplate
	add_decor_box(holder, Vector3(-half_w + 0.08, height * 0.5, 0.02), Vector3(0.16, height, 0.18), dark_metal)
	add_decor_box(holder, Vector3(half_w - 0.08, height * 0.5, 0.02), Vector3(0.16, height, 0.18), dark_metal)
	add_decor_box(holder, Vector3(0.0, height - 0.09, 0.02), Vector3(width, 0.18, 0.20), dark_metal)
	add_decor_box(holder, Vector3(0.0, height * 0.5, 0.02), Vector3(0.10, height - 0.2, 0.16), dark_metal)
	add_decor_box(holder, Vector3(0.0, 0.18, 0.02), Vector3(width - 0.16, 0.36, 0.14), dark_metal)

	# Brushed chrome push-pull door handles
	for hx: float in [-0.14, 0.14]:
		var h := add_decor_box(holder, Vector3(hx, 1.08, 0.11), Vector3(0.04, 0.46, 0.06), Color("cbd5e1"))
		var h_mat := h.material_override as StandardMaterial3D
		if h_mat != null:
			h_mat.metallic = 0.75
			h_mat.roughness = 0.22

	# Translucent storefront glass pane
	var pane := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(width - 0.26, height - 0.52, 0.04)
	pane.mesh = pm
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(glass_col.r, glass_col.g, glass_col.b, 0.34)
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.roughness = 0.08
	pmat.metallic = 0.22
	pmat.emission_enabled = true
	pmat.emission = glass_col
	pmat.emission_energy_multiplier = 0.14
	pane.material_override = pmat
	pane.position = Vector3(0.0, height * 0.54, 0.02)
	holder.add_child(pane)
	return holder


static func add_point_light(parent: Node3D, pos: Vector3, col: Color, energy: float, range_val: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = range_val
	l.shadow_enabled = false
	parent.add_child(l)
	return l


static func add_floor_beacon(parent: Node3D, pos: Vector3, col: Color, radius: float = 1.15) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = 0.024
	ring.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.5
	ring.material_override = mat
	ring.position = pos
	parent.add_child(ring)
	return ring


static func add_label_3d(parent: Node3D, text_val: String, pos: Vector3, col: Color, font_px: int = 40, billboard: bool = true, outline_col: Color = Color("090d16"), rot_y_deg: float = 0.0) -> Label3D:
	var lbl := Label3D.new()
	lbl.text = text_val
	lbl.font_size = font_px
	lbl.modulate = col
	lbl.outline_modulate = outline_col
	lbl.outline_size = 8
	if billboard:
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	else:
		lbl.rotation_degrees.y = rot_y_deg
	lbl.visibility_range_end = 22.0
	lbl.visibility_range_end_margin = 4.0
	lbl.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	lbl.position = pos
	parent.add_child(lbl)
	return lbl


static func spawn_gang_beasts_npc(parent: Node3D, preset_val: GangBeastsAvatar3D.Preset, pos: Vector3, yaw_deg: float, seated: bool = false, emote: String = "") -> GangBeastsAvatar3D:
	var npc := GangBeastsAvatar3D.new()
	npc.preset = preset_val
	npc.position = pos
	npc.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	parent.add_child(npc)
	if seated:
		npc.set_seated(true)
	if not emote.is_empty():
		npc.trigger_emote(emote, 9999.0)
	return npc
