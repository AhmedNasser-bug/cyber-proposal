class_name PortraitRig
extends Control
## Expressive 2D vector-illustrated bust portrait rig with blinking, speaking bounce,
## emotional eyebrows/mouths, proportional scaling, and dynamic Youssef outfit rendering.

enum Character {
	YOUSSEF,
	FARAH,
	AMMO_SAYED,
	SHOPKEEPER,
	BABA,
	MAMA,
	SHADY_DEALER,
}

enum Emotion {
	NEUTRAL,
	HAPPY,
	NERVOUS,
	EXCITED,
	SKEPTICAL,
	SHOCKED,
	PROUD,
	PANICKED,
}

@export var character: Character = Character.YOUSSEF:
	set(value):
		character = value
		queue_redraw()

@export var emotion: Emotion = Emotion.NEUTRAL:
	set(value):
		emotion = value
		queue_redraw()

@export var is_active: bool = true:
	set(value):
		is_active = value
		queue_redraw()

@export var is_talking: bool = false
@export var mirror_x: bool = false
@export var use_owned_outfit: bool = true

var _time: float = 0.0
var _blink_timer: float = 2.6
var _redraw_accum: float = 0.0


func _ready() -> void:
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(200, 230)


func _process(delta: float) -> void:
	_time += delta
	_blink_timer -= delta
	if _blink_timer <= -0.14:
		_blink_timer = randf_range(2.2, 4.5)
	_redraw_accum += delta
	var interval: float = (1.0 / 24.0) if (is_talking or _blink_timer < 0.0 or emotion == Emotion.NERVOUS or emotion == Emotion.PANICKED) else 0.125
	if _redraw_accum >= interval:
		_redraw_accum = fmod(_redraw_accum, interval)
		queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 2.0 or h <= 2.0:
		return
	var sc: float = minf(w / 200.0, h / 230.0)
	var cx: float = w * 0.5
	var breath: float = sin(_time * 2.6) * 2.5 * sc
	var talk_bob: float = (absf(sin(_time * 16.0)) * 4.0 * sc) if is_talking else 0.0
	var base_y: float = h - 6.0 * sc + breath - talk_bob

	var dim_alpha: float = 1.0 if is_active else 0.46
	var skin: Color = _get_skin_color()
	var hair: Color = _get_hair_color()
	var dim := Color(1.0, 1.0, 1.0, dim_alpha) if is_active else Color(0.66, 0.70, 0.78, dim_alpha)

	# Warm Cairo amber aura behind active speaker
	if is_active:
		draw_circle(Vector2(cx, h * 0.54), minf(w, h) * 0.42, Color(0.98, 0.78, 0.35, 0.16))

	# Shoulders & Outfit
	_draw_torso(cx, base_y, sc, dim)

	# Neck + chin drop shadow + ears
	draw_rect(Rect2(cx - 14.0 * sc, base_y - 102.0 * sc, 28.0 * sc, 26.0 * sc), skin.darkened(0.14) * dim)
	var head_center := Vector2(cx, base_y - 134.0 * sc)
	draw_arc(Vector2(head_center.x, head_center.y + 34.0 * sc), 24.0 * sc, 0.2, PI - 0.2, 12, Color(0.15, 0.06, 0.04, 0.22) * dim, maxf(1.0, 4.0 * sc))
	if character != Character.FARAH and character != Character.MAMA:
		draw_circle(Vector2(head_center.x - 42.0 * sc, head_center.y + 2.0 * sc), 7.5 * sc, skin.darkened(0.08) * dim)
		draw_circle(Vector2(head_center.x + 42.0 * sc, head_center.y + 2.0 * sc), 7.5 * sc, skin.darkened(0.08) * dim)
	draw_circle(head_center, 44.0 * sc, skin * dim)

	# Hair / Hijab / Beard / Mustache / Glasses
	_draw_hair_and_accessories(head_center, sc, hair * dim, dim)

	# Subtle sculpted nose bridge & tip
	var nose_dir: float = -1.0 if mirror_x else 1.0
	draw_line(
		Vector2(head_center.x, head_center.y - 2.0 * sc),
		Vector2(head_center.x + 3.2 * nose_dir * sc, head_center.y + 8.0 * sc),
		skin.darkened(0.24) * dim,
		maxf(1.2, 2.0 * sc)
	)
	draw_line(
		Vector2(head_center.x + 3.2 * nose_dir * sc, head_center.y + 8.0 * sc),
		Vector2(head_center.x - 1.5 * nose_dir * sc, head_center.y + 9.5 * sc),
		skin.darkened(0.24) * dim,
		maxf(1.2, 1.8 * sc)
	)

	# Warm cheek blush on expressive happy/excited/nervous beats
	if emotion in [Emotion.HAPPY, Emotion.EXCITED, Emotion.PROUD, Emotion.NERVOUS]:
		var blush_col := Color(0.95, 0.42, 0.45, 0.28 if is_active else 0.12)
		draw_circle(Vector2(head_center.x - 24.0 * sc, head_center.y + 8.0 * sc), 7.0 * sc, blush_col)
		draw_circle(Vector2(head_center.x + 24.0 * sc, head_center.y + 8.0 * sc), 7.0 * sc, blush_col)

	# Eyes & Blink (+ feminine lash flick on Farah / Mama)
	var eye_y: float = head_center.y - 6.0 * sc
	var blinking: bool = _blink_timer < 0.0
	for side: int in [-1, 1]:
		var ex: float = head_center.x + float(side) * 16.0 * sc
		if blinking:
			draw_line(Vector2(ex - 6.0 * sc, eye_y), Vector2(ex + 6.0 * sc, eye_y), Color("0f172a") * dim, maxf(1.5, 2.5 * sc))
		else:
			draw_circle(Vector2(ex, eye_y), 5.5 * sc, Color.WHITE * dim)
			var pupil_shift: float = (-2.0 if mirror_x else 2.0) * sc
			var pupil_r: float = (2.2 if emotion == Emotion.SHOCKED or emotion == Emotion.PANICKED else 3.2) * sc
			draw_circle(Vector2(ex + pupil_shift * 0.5, eye_y), pupil_r, Color("0f172a") * dim)
			draw_circle(Vector2(ex + pupil_shift * 0.5 + 1.0 * sc, eye_y - 1.2 * sc), maxf(0.8, 1.1 * sc), Color.WHITE * dim)
			if character == Character.FARAH or character == Character.MAMA:
				draw_line(
					Vector2(ex - 5.5 * sc, eye_y - 4.0 * sc),
					Vector2(ex + float(side) * 8.5 * sc, eye_y - 6.2 * sc),
					Color("0f172a") * dim,
					maxf(1.2, 1.8 * sc)
				)

		# Eyebrows by Emotion
		var brow_y: float = eye_y - 12.0 * sc
		var tilt: float = 0.0
		match emotion:
			Emotion.NERVOUS, Emotion.PANICKED:
				tilt = -4.0 * float(side) * sc
			Emotion.SKEPTICAL:
				tilt = (4.0 if side == 1 else -3.0) * sc
			Emotion.HAPPY, Emotion.EXCITED, Emotion.PROUD:
				brow_y -= 2.0 * sc
		draw_line(
			Vector2(ex - 7.0 * sc, brow_y - tilt),
			Vector2(ex + 7.0 * sc, brow_y + tilt),
			hair.darkened(0.2) * dim,
			maxf(1.5, 2.8 * sc)
		)

	# Mouth by Emotion + Talking flap
	var mouth_y: float = head_center.y + 18.0 * sc
	var mouth_col := Color("451a03") * dim
	var mouth_lw: float = maxf(1.5, 2.5 * sc)
	if is_talking and int(_time * 12.0) % 2 == 0:
		draw_circle(Vector2(head_center.x, mouth_y), 6.0 * sc, mouth_col)
	else:
		match emotion:
			Emotion.HAPPY, Emotion.PROUD:
				draw_arc(Vector2(head_center.x, mouth_y - 4.0 * sc), 10.0 * sc, 0.25, PI - 0.25, 12, mouth_col, mouth_lw)
			Emotion.EXCITED:
				draw_arc(Vector2(head_center.x, mouth_y - 5.0 * sc), 11.0 * sc, 0.1, PI - 0.1, 12, mouth_col, mouth_lw * 1.15)
			Emotion.SHOCKED, Emotion.PANICKED:
				draw_circle(Vector2(head_center.x, mouth_y + 1.0 * sc), 6.5 * sc, mouth_col)
			Emotion.NERVOUS:
				draw_line(Vector2(head_center.x - 9.0 * sc, mouth_y + 2.0 * sc), Vector2(head_center.x + 9.0 * sc, mouth_y - 2.0 * sc), mouth_col, mouth_lw)
			Emotion.SKEPTICAL:
				draw_line(Vector2(head_center.x - 8.0 * sc, mouth_y), Vector2(head_center.x + 9.0 * sc, mouth_y - 3.0 * sc), mouth_col, mouth_lw)
			_:
				draw_line(Vector2(head_center.x - 7.0 * sc, mouth_y), Vector2(head_center.x + 7.0 * sc, mouth_y), mouth_col, mouth_lw)

	# Sweat drop on Nervous / Panicked
	if emotion == Emotion.NERVOUS or emotion == Emotion.PANICKED:
		var drop_pos := Vector2(head_center.x + 32.0 * sc, head_center.y - 20.0 * sc + fposmod(_time * 18.0, 10.0) * sc)
		draw_circle(drop_pos, 4.5 * sc, Color("38bdf8") * dim)


func _get_skin_color() -> Color:
	match character:
		Character.FARAH:
			return Color("d69e72")
		Character.BABA:
			return Color("b87b52")
		Character.MAMA:
			return Color("cf9568")
		Character.AMMO_SAYED, Character.SHOPKEEPER:
			return Color("bc7e54")
		_:
			return Color("c98b5e")


func _get_hair_color() -> Color:
	match character:
		Character.BABA, Character.AMMO_SAYED:
			return Color("cbd5e1")
		Character.MAMA:
			return Color("451a03")
		_:
			return Color("1e1b18")


func _draw_torso(cx: float, base_y: float, sc: float, dim: Color) -> void:
	var torso_col := Color("1d4ed8")
	var accent_col := Color("60a5fa")
	var has_suit: bool = false
	var has_blazer: bool = false
	var has_jersey: bool = false
	var has_tie: bool = false

	match character:
		Character.YOUSSEF:
			var ml: MainLoop = Engine.get_main_loop()
			var gs: Node = (ml as SceneTree).root.get_node_or_null("GameState") if ml is SceneTree else null
			var active_pieces: Array[Dictionary] = gs.get_equipped_pieces() if gs != null else []
			if use_owned_outfit and not active_pieces.is_empty():
				for ap: Dictionary in active_pieces:
					var aid: String = str(ap.get("id", ""))
					if aid == "formal_suit":
						has_suit = true
					elif aid == "casual_blazer":
						has_blazer = true
					elif aid == "wild_jersey":
						has_jersey = true
					elif aid == "formal_tie":
						has_tie = true
				if has_suit:
					torso_col = Color("1e3a8a")
					accent_col = Color("f8fafc")
				elif has_blazer:
					torso_col = Color("0f766e")
					accent_col = Color("e2e8f0")
				elif has_jersey:
					torso_col = Color("dc2626")
					accent_col = Color("facc15")
				else:
					torso_col = Color("2563eb")
					accent_col = Color("38bdf8")
			else:
				torso_col = Color("2563eb")
				accent_col = Color("38bdf8")
		Character.FARAH:
			torso_col = Color("be185d")
			accent_col = Color("fbcfe8")
		Character.AMMO_SAYED:
			torso_col = Color("78350f")
			accent_col = Color("fde68a")
		Character.SHOPKEEPER:
			torso_col = Color("0f766e")
			accent_col = Color("fcd34d")
		Character.BABA:
			torso_col = Color("334155")
			accent_col = Color("cbd5e1")
		Character.MAMA:
			torso_col = Color("6b21a8")
			accent_col = Color("f5d0fe")

	var shoulders := PackedVector2Array([
		Vector2(cx - 58.0 * sc, base_y),
		Vector2(cx - 46.0 * sc, base_y - 68.0 * sc),
		Vector2(cx + 46.0 * sc, base_y - 68.0 * sc),
		Vector2(cx + 58.0 * sc, base_y),
	])
	draw_colored_polygon(shoulders, torso_col * dim)

	if has_suit or has_blazer or character == Character.BABA:
		# Crisp V-collar shirt & lapels
		var shirt_v := PackedVector2Array([
			Vector2(cx - 16.0 * sc, base_y - 68.0 * sc),
			Vector2(cx + 16.0 * sc, base_y - 68.0 * sc),
			Vector2(cx, base_y - 26.0 * sc),
		])
		draw_colored_polygon(shirt_v, accent_col * dim)
		var lapel_col: Color = torso_col.darkened(0.25) * dim
		draw_line(Vector2(cx - 17.0 * sc, base_y - 67.0 * sc), Vector2(cx - 2.0 * sc, base_y - 26.0 * sc), lapel_col, maxf(1.5, 4.0 * sc))
		draw_line(Vector2(cx + 17.0 * sc, base_y - 67.0 * sc), Vector2(cx + 2.0 * sc, base_y - 26.0 * sc), lapel_col, maxf(1.5, 4.0 * sc))
		if has_suit:
			# Crisp white pocket square
			draw_rect(Rect2(cx + 18.0 * sc, base_y - 40.0 * sc, 13.0 * sc, 6.0 * sc), Color.WHITE * dim)
	elif has_jersey:
		# Sporty jersey stripes & yellow collar
		draw_rect(Rect2(cx - 18.0 * sc, base_y - 68.0 * sc, 36.0 * sc, 16.0 * sc), accent_col * dim)
		draw_line(Vector2(cx - 38.0 * sc, base_y - 66.0 * sc), Vector2(cx - 48.0 * sc, base_y), Color.WHITE * dim, maxf(1.5, 4.0 * sc))
		draw_line(Vector2(cx + 38.0 * sc, base_y - 66.0 * sc), Vector2(cx + 48.0 * sc, base_y), Color.WHITE * dim, maxf(1.5, 4.0 * sc))
	else:
		draw_rect(Rect2(cx - 18.0 * sc, base_y - 68.0 * sc, 36.0 * sc, 24.0 * sc), accent_col * dim)

	if has_tie:
		var tie := PackedVector2Array([
			Vector2(cx - 5.0 * sc, base_y - 66.0 * sc),
			Vector2(cx + 5.0 * sc, base_y - 66.0 * sc),
			Vector2(cx + 8.0 * sc, base_y - 18.0 * sc),
			Vector2(cx, base_y - 8.0 * sc),
			Vector2(cx - 8.0 * sc, base_y - 18.0 * sc),
		])
		draw_colored_polygon(tie, Color("9f1239") * dim)


func _draw_hair_and_accessories(head_center: Vector2, sc: float, hair_col: Color, dim: Color) -> void:
	match character:
		Character.FARAH:
			draw_arc(head_center, 47.0 * sc, PI * 0.85, TAU + 0.45, 24, Color("831843") * dim, 14.0 * sc)
			draw_rect(Rect2(head_center.x - 42.0 * sc, head_center.y + 8.0 * sc, 84.0 * sc, 44.0 * sc), Color("831843") * dim)
			draw_circle(head_center, 43.0 * sc, _get_skin_color() * dim)
			draw_arc(head_center + Vector2(0.0, 2.0 * sc), 43.5 * sc, PI * 0.95, TAU + 0.08, 16, Color("f472b6") * dim, maxf(1.2, 2.2 * sc))
		Character.MAMA:
			# Full draped hijab wrap matching Farah's wrap fullness + subtle gold brooch pin!
			draw_arc(head_center, 47.0 * sc, PI * 0.85, TAU + 0.45, 24, Color("581c87") * dim, 14.0 * sc)
			draw_rect(Rect2(head_center.x - 42.0 * sc, head_center.y + 8.0 * sc, 84.0 * sc, 46.0 * sc), Color("581c87") * dim)
			draw_circle(head_center, 42.0 * sc, _get_skin_color() * dim)
			draw_arc(head_center + Vector2(0.0, 2.0 * sc), 42.5 * sc, PI * 0.95, TAU + 0.08, 16, Color("d8b4fe") * dim, maxf(1.2, 2.2 * sc))
			draw_circle(Vector2(head_center.x + 22.0 * sc, head_center.y + 38.0 * sc), 4.0 * sc, Color("fbbf24") * dim)
		Character.BABA:
			draw_arc(head_center, 42.0 * sc, PI * 1.05, TAU - 0.1, 18, hair_col, 9.0 * sc)
			var stache := PackedVector2Array([
				Vector2(head_center.x - 18.0 * sc, head_center.y + 13.0 * sc),
				Vector2(head_center.x, head_center.y + 8.0 * sc),
				Vector2(head_center.x + 18.0 * sc, head_center.y + 13.0 * sc),
				Vector2(head_center.x, head_center.y + 17.0 * sc),
			])
			draw_colored_polygon(stache, Color("94a3b8") * dim)
			var gl_w: float = maxf(1.2, 2.2 * sc)
			draw_rect(Rect2(head_center.x - 24.0 * sc, head_center.y - 14.0 * sc, 18.0 * sc, 14.0 * sc), Color("eab308") * dim, false, gl_w)
			draw_rect(Rect2(head_center.x + 6.0 * sc, head_center.y - 14.0 * sc, 18.0 * sc, 14.0 * sc), Color("eab308") * dim, false, gl_w)
			draw_line(Vector2(head_center.x - 6.0 * sc, head_center.y - 7.0 * sc), Vector2(head_center.x + 6.0 * sc, head_center.y - 7.0 * sc), Color("eab308") * dim, gl_w)
			draw_line(Vector2(head_center.x - 21.0 * sc, head_center.y - 11.0 * sc), Vector2(head_center.x - 16.0 * sc, head_center.y - 4.0 * sc), Color(1.0, 1.0, 1.0, 0.45) * dim, maxf(1.0, 1.5 * sc))
		Character.AMMO_SAYED:
			draw_arc(head_center, 42.0 * sc, PI * 1.05, TAU - 0.1, 18, hair_col, 8.0 * sc)
			draw_rect(Rect2(head_center.x - 14.0 * sc, head_center.y + 9.0 * sc, 28.0 * sc, 7.0 * sc), hair_col)
		Character.SHOPKEEPER:
			draw_arc(head_center, 43.0 * sc, PI * 0.95, TAU + 0.05, 18, Color("1e293b") * dim, 10.0 * sc)
			var gw: float = maxf(1.2, 2.0 * sc)
			draw_circle(Vector2(head_center.x - 15.0 * sc, head_center.y - 6.0 * sc), 9.0 * sc, Color("f59e0b") * dim, false, gw)
			draw_circle(Vector2(head_center.x + 15.0 * sc, head_center.y - 6.0 * sc), 9.0 * sc, Color("f59e0b") * dim, false, gw)
		Character.SHADY_DEALER:
			# Mysterious purple fedora/hood + glowing neon shades + sly grin!
			draw_arc(head_center, 46.0 * sc, PI * 0.92, TAU + 0.08, 22, Color("4c1d95") * dim, 14.0 * sc)
			draw_rect(Rect2(head_center.x - 52.0 * sc, head_center.y - 34.0 * sc, 104.0 * sc, 10.0 * sc), Color("2e1065") * dim)
			draw_rect(Rect2(head_center.x - 36.0 * sc, head_center.y - 54.0 * sc, 72.0 * sc, 24.0 * sc), Color("3b0764") * dim)
			draw_rect(Rect2(head_center.x - 36.0 * sc, head_center.y - 38.0 * sc, 72.0 * sc, 5.0 * sc), Color("a855f7") * dim)
			draw_rect(Rect2(head_center.x - 28.0 * sc, head_center.y - 14.0 * sc, 24.0 * sc, 13.0 * sc), Color("09090b"))
			draw_rect(Rect2(head_center.x + 4.0 * sc, head_center.y - 14.0 * sc, 24.0 * sc, 13.0 * sc), Color("09090b"))
			draw_line(Vector2(head_center.x - 25.0 * sc, head_center.y - 10.0 * sc), Vector2(head_center.x - 8.0 * sc, head_center.y - 10.0 * sc), Color("22d3ee"), maxf(1.5, 2.4 * sc))
			draw_line(Vector2(head_center.x + 7.0 * sc, head_center.y - 10.0 * sc), Vector2(head_center.x + 24.0 * sc, head_center.y - 10.0 * sc), Color("c084fc"), maxf(1.5, 2.4 * sc))
			draw_line(Vector2(head_center.x - 10.0 * sc, head_center.y + 18.0 * sc), Vector2(head_center.x + 12.0 * sc, head_center.y + 14.0 * sc), Color("1e1b4b"), maxf(1.5, 2.4 * sc))
		_:
			draw_arc(head_center, 43.0 * sc, PI * 0.95, TAU + 0.05, 20, hair_col, 12.0 * sc)
			var tuft := PackedVector2Array([
				Vector2(head_center.x - 26.0 * sc, head_center.y - 36.0 * sc),
				Vector2(head_center.x - 4.0 * sc, head_center.y - 54.0 * sc),
				Vector2(head_center.x + 18.0 * sc, head_center.y - 42.0 * sc),
				Vector2(head_center.x + 34.0 * sc, head_center.y - 28.0 * sc),
			])
			draw_colored_polygon(tuft, hair_col)
