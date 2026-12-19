extends Node
## Audio pool singleton mixing downloaded CC0 Kenney OGG packs (Impact, Sci-Fi, Interface)
## with lightweight synthesized WAV cues. Supports optional delay for timing feedback.

const SAMPLE_RATE: int = 22050
const POOL_SIZE: int = 16

const OGG_MAP: Dictionary[String, String] = {
	"ui_click": "res://assets/audio/sfx/ui/click_001.ogg",
	"ui_confirm": "res://assets/audio/sfx/ui/confirmation_001.ogg",
	"glitch_buzz": "res://assets/audio/sfx/ui/glitch_001.ogg",
	"phone_ping": "res://assets/audio/sfx/ui/bong_001.ogg",
	"card_pick": "res://assets/audio/sfx/ui/maximize_004.ogg",
	"forge_merge": "res://assets/audio/sfx/ui/maximize_007.ogg",
	"slot_warn": "res://assets/audio/sfx/ui/error_004.ogg",
	"orb_pickup": "res://assets/audio/sfx/ui/select_002.ogg",
	"shoot": "res://assets/audio/sfx/scifi/laserSmall_001.ogg",
	"melee_hit": "res://assets/audio/sfx/impact/impactPunch_medium_000.ogg",
	"melee_hit_heavy": "res://assets/audio/sfx/impact/impactPunch_heavy_000.ogg",
	"melee_thud": "res://assets/audio/sfx/impact/impactSoft_heavy_000.ogg",
	"throwable": "res://assets/audio/sfx/scifi/thrusterFire_000.ogg",
	"explosion": "res://assets/audio/sfx/scifi/explosionCrunch_001.ogg",
	"tower_break": "res://assets/audio/sfx/impact/impactGlass_heavy_001.ogg",
	"orb_bank": "res://assets/audio/sfx/impact/impactBell_heavy_000.ogg",
	"hit": "res://assets/audio/sfx/impact/impactGeneric_light_001.ogg",
	"footstep": "res://assets/audio/sfx/impact/footstep_concrete_000.ogg",
	"dash": "res://assets/audio/sfx/scifi/forceField_001.ogg",
	"door_open": "res://assets/audio/sfx/scifi/doorOpen_000.ogg",
	"boss_warn": "res://assets/audio/sfx/scifi/lowFrequency_explosion_000.ogg",
}

const UI_CUES: Array[String] = [
	"ui_click",
	"ui_confirm",
	"glitch_buzz",
	"phone_ping",
	"phone_ring",
	"chat_pop",
	"doorbell",
	"card_pick",
	"slot_warn",
	"voice_blip",
	"voice_youssef",
	"voice_farah",
	"voice_ammo",
	"voice_tailor",
	"voice_baba",
	"voice_mama",
	"voice_dealer",
	"objection_slam",
	"dealer_dice",
]

var _streams: Dictionary[String, AudioStream] = {}
var _variant_pools: Dictionary[String, Array] = {}
var _last_variant_idx: Dictionary[String, int] = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_cursor: int = 0
var _pulse_player: AudioStreamPlayer = null
var _pulse_stream: AudioStreamWAV = null
var _pulse_mode: String = "off"
var muted: bool = false
var _last_cue_msec: Dictionary = {}
var _last_voice_msec: int = 0
const THROTTLED_CUES: Array[String] = ["melee_swing", "melee_hit", "melee_hit_heavy", "melee_thud", "shoot", "orb_pickup", "chain_boom", "explosion", "ui_click"]
const VOICE_CUE_MAP: Array[String] = [
	"voice_youssef",
	"voice_farah",
	"voice_ammo",
	"voice_tailor",
	"voice_baba",
	"voice_mama",
	"voice_dealer",
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i: int in range(POOL_SIZE):
		var player := AudioStreamPlayer.new()
		player.bus = &"Master"
		add_child(player)
		_pool.append(player)
	_pulse_player = AudioStreamPlayer.new()
	_pulse_player.bus = &"Master"
	_pulse_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_pulse_player)
	_build_all_streams()
	var sm: Node = _settings_manager()
	if sm != null:
		muted = bool(sm.get("muted"))


func _settings_manager() -> Node:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		return (ml as SceneTree).root.get_node_or_null("SettingsManager")
	return null


func set_muted(is_muted: bool) -> void:
	muted = is_muted
	var sm: Node = _settings_manager()
	if sm != null:
		sm.muted = is_muted
		sm.apply_audio()
		sm.save_settings()
	_refresh_pulse_playback()


func start_arcade_pulse() -> void:
	set_arcade_pulse_state("normal")


func stop_arcade_pulse() -> void:
	set_arcade_pulse_state("off")


func set_arcade_pulse_state(mode: String) -> void:
	if mode == _pulse_mode and (_pulse_player != null and (_pulse_player.playing or mode == "off")):
		return
	_pulse_mode = mode
	_refresh_pulse_playback()


func refresh_audio_settings() -> void:
	_refresh_pulse_playback()


func play_npc_voice(char_id: int, emotion_id: int = 0, char_code: int = 0) -> void:
	if muted:
		return
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _last_voice_msec < 55:
		return
	_last_voice_msec = now_ms
	var idx: int = clampi(char_id, 0, VOICE_CUE_MAP.size() - 1)
	var cue: String = VOICE_CUE_MAP[idx]
	var emo_pitch: float = 1.0
	match emotion_id:
		1:
			emo_pitch = 1.14
		2:
			emo_pitch = 0.88
		3:
			emo_pitch = 1.24
		4:
			emo_pitch = 0.92
		_:
			emo_pitch = 1.0
	var jitter: float = float((char_code * 17 + now_ms) % 19 - 9) * 0.015
	_play_now(cue, clampf(emo_pitch + jitter, 0.72, 1.48), -10.5)


func _refresh_pulse_playback() -> void:
	if _pulse_player == null or _pulse_stream == null:
		return
	var sm: Node = _settings_manager()
	var sfx_vol: float = 1.0
	if sm != null:
		if bool(sm.get("muted")):
			_pulse_player.stop()
			return
		sfx_vol = float(sm.get("sfx_volume"))
	if muted or _pulse_mode == "off" or sfx_vol <= 0.01:
		_pulse_player.stop()
		return
	if _pulse_player.stream != _pulse_stream:
		_pulse_player.stream = _pulse_stream
	match _pulse_mode:
		"draft":
			_pulse_player.volume_db = -25.0 + linear_to_db(sfx_vol)
			_pulse_player.pitch_scale = 0.96
		"boss":
			_pulse_player.volume_db = -17.0 + linear_to_db(sfx_vol)
			_pulse_player.pitch_scale = 1.06
		"fever":
			_pulse_player.volume_db = -16.5 + linear_to_db(sfx_vol)
			_pulse_player.pitch_scale = 1.12
		_:
			_pulse_player.volume_db = -19.5 + linear_to_db(sfx_vol)
			_pulse_player.pitch_scale = 1.0
	if not _pulse_player.playing:
		_pulse_player.play()


## Plays a named SFX clip immediately or after `delay_sec` seconds.
func play(sfx_name: String, pitch_scale: float = 1.0, volume_db: float = -7.0, delay_sec: float = 0.0) -> void:
	if muted or not _streams.has(sfx_name):
		return
	if delay_sec > 0.001:
		_play_delayed(sfx_name, pitch_scale, volume_db, delay_sec)
		return
	_play_now(sfx_name, pitch_scale, volume_db)


func _play_delayed(sfx_name: String, pitch_scale: float, volume_db: float, delay_sec: float) -> void:
	await get_tree().create_timer(delay_sec, false).timeout
	if not is_inside_tree() or muted:
		return
	_play_now(sfx_name, pitch_scale, volume_db)


func _play_now(sfx_name: String, pitch_scale: float, volume_db: float) -> void:
	if _pool.is_empty():
		return
	if THROTTLED_CUES.has(sfx_name):
		var now_ms: int = Time.get_ticks_msec()
		var min_gap: int = 62 if (sfx_name == "melee_hit" or sfx_name == "melee_hit_heavy") else (55 if sfx_name == "melee_swing" else 40)
		if now_ms - int(_last_cue_msec.get(sfx_name, 0)) < min_gap:
			return
		_last_cue_msec[sfx_name] = now_ms
	var category_vol: float = 1.0
	var sm: Node = _settings_manager()
	if sm != null:
		if bool(sm.get("muted")):
			return
		category_vol = float(sm.get("ui_volume")) if UI_CUES.has(sfx_name) else float(sm.get("sfx_volume"))
	if category_vol <= 0.001:
		return
	var chosen_stream: AudioStream = _streams[sfx_name]
	var chosen_pitch: float = pitch_scale
	if _variant_pools.has(sfx_name):
		var pool_arr: Array = _variant_pools[sfx_name]
		if pool_arr.size() > 1:
			var prev_idx: int = int(_last_variant_idx.get(sfx_name, -1))
			var pick_idx: int = randi() % pool_arr.size()
			if pick_idx == prev_idx:
				pick_idx = (pick_idx + 1 + randi() % (pool_arr.size() - 1)) % pool_arr.size()
			_last_variant_idx[sfx_name] = pick_idx
			chosen_stream = pool_arr[pick_idx] as AudioStream
		chosen_pitch *= randf_range(0.93, 1.07)
	elif sfx_name == "melee_swing":
		chosen_pitch *= randf_range(0.92, 1.09)
	var player: AudioStreamPlayer = _pool[_pool_cursor]
	_pool_cursor = (_pool_cursor + 1) % _pool.size()
	player.stream = chosen_stream
	player.pitch_scale = clampf(chosen_pitch, 0.55, 1.65)
	player.volume_db = volume_db + linear_to_db(category_vol)
	player.play()


func _build_all_streams() -> void:
	for key: String in OGG_MAP.keys():
		var path: String = OGG_MAP[key]
		if ResourceLoader.exists(path):
			var loaded: Resource = ResourceLoader.load(path)
			if loaded is AudioStream:
				_streams[key] = loaded as AudioStream

	# Multi-variant real Kenney punch & soft thud pools so combos never sound repetitive or metallic
	_load_variant_pool("melee_hit", "res://assets/audio/sfx/impact/impactPunch_medium_%03d.ogg", 5)
	_load_variant_pool("melee_hit_heavy", "res://assets/audio/sfx/impact/impactPunch_heavy_%03d.ogg", 5)
	_load_variant_pool("melee_thud", "res://assets/audio/sfx/impact/impactSoft_heavy_%03d.ogg", 5)

	# Lightweight synthesized cues & fallbacks for every semantic alias
	_streams["melee_swing"] = _make_whoosh(0.11, 0.25)
	_streams["coin_pickup"] = _make_arpeggio([880.0, 1174.66, 1567.98], 0.048, "sine", 0.34)
	_streams["jump"] = _make_sweep(260.0, 580.0, 0.075, "square", 0.25)
	_streams["wall_jump"] = _make_sweep(340.0, 760.0, 0.085, "triangle", 0.30)
	_streams["phone_ring"] = _make_phone_ring()
	_streams["doorbell"] = _make_arpeggio([659.25, 523.25], 0.16, "sine", 0.35)
	_streams["victory"] = _make_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.08, "triangle", 0.36)
	_streams["voice_blip"] = _make_sweep(420.0, 460.0, 0.030, "sine", 0.16)
	_streams["voice_youssef"] = _make_sweep(310.0, 385.0, 0.044, "triangle", 0.24)
	_streams["voice_farah"] = _make_sweep(540.0, 665.0, 0.040, "sine", 0.22)
	_streams["voice_ammo"] = _make_sweep(195.0, 238.0, 0.052, "saw", 0.20)
	_streams["voice_tailor"] = _make_sweep(355.0, 460.0, 0.044, "square", 0.18)
	_streams["voice_baba"] = _make_sweep(132.0, 168.0, 0.058, "saw", 0.24)
	_streams["voice_mama"] = _make_sweep(405.0, 485.0, 0.046, "triangle", 0.22)
	_streams["voice_dealer"] = _make_arpeggio([210.0, 315.0, 185.0], 0.022, "square", 0.19)
	_streams["objection_slam"] = _make_hit_punch(190.0, 42.0, 0.26)
	_streams["weapon_pickup"] = _make_arpeggio([440.0, 659.25, 880.0, 1318.5], 0.042, "triangle", 0.34)
	_streams["arrow_shot"] = _make_sweep(980.0, 420.0, 0.068, "triangle", 0.24)
	_streams["dealer_dice"] = _make_arpeggio([330.0, 495.0, 392.0, 587.33], 0.048, "square", 0.26)
	_streams["sonar_ping"] = _make_sweep(1320.0, 980.0, 0.22, "sine", 0.30)
	_streams["chat_pop"] = _make_arpeggio([740.0, 987.77], 0.04, "sine", 0.28)
	_streams["pod_alarm"] = _make_alarm(440.0, 310.0, 0.24)
	_streams["chain_boom"] = _make_hit_punch(240.0, 55.0, 0.20)
	_streams["shield_break"] = _make_arpeggio([523.25, 659.25, 987.77], 0.045, "triangle", 0.36)
	_pulse_stream = _make_arcade_pulse()

	for fallback_key: String in OGG_MAP.keys():
		if not _streams.has(fallback_key):
			_streams[fallback_key] = _make_sweep(480.0, 260.0, 0.07, "square", 0.25)


func _osc_sample(wave_type: String, phase: float) -> float:
	match wave_type:
		"square":
			return 1.0 if sin(phase) >= 0.0 else -1.0
		"saw":
			var frac: float = fposmod(phase / TAU, 1.0)
			return frac * 2.0 - 1.0
		"triangle":
			var frac_t: float = fposmod(phase / TAU, 1.0)
			return 1.0 - absf(frac_t * 4.0 - 2.0)
		_:
			return sin(phase)


func _pack_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i: int in range(samples.size()):
		var clamped: float = clampf(samples[i], -1.0, 1.0)
		var pcm: int = int(round(clamped * 32767.0))
		bytes.encode_s16(i * 2, pcm)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	return wav


func _make_sweep(f_start: float, f_end: float, duration: float, wave_type: String, gain: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(duration * SAMPLE_RATE))
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var freq: float = lerpf(f_start, f_end, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = (1.0 - t) * minf(1.0, t * 18.0)
		samples[i] = _osc_sample(wave_type, phase) * env * gain
	return _pack_wav(samples)


func _load_variant_pool(cue_name: String, fmt_path: String, count: int) -> void:
	var arr: Array = []
	for i: int in range(count):
		var p: String = fmt_path % i
		if ResourceLoader.exists(p):
			var r: Resource = ResourceLoader.load(p)
			if r is AudioStream:
				arr.append(r)
	if not arr.is_empty():
		_variant_pools[cue_name] = arr
		_streams[cue_name] = arr[0] as AudioStream


## Soft filtered air-whoosh for melee swings (replaces harsh retro laser zap).
func _make_whoosh(duration: float, gain: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(duration * SAMPLE_RATE))
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1337
	var lp: float = 0.0
	var hp_prev: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		# Smooth breathy bell envelope: fast rise, silky tail
		var env: float = sin(t * PI) * pow(1.0 - t, 0.65)
		var raw: float = rng.randf_range(-1.0, 1.0)
		# Sweeping low-pass cutoff (bright mid-whoosh -> warm low air tail)
		var cutoff: float = lerpf(0.32, 0.08, pow(t, 0.7))
		lp = lp + cutoff * (raw - lp)
		# Subtle high-pass to remove muddy DC rumble
		var hp: float = lp - hp_prev
		hp_prev = hp_prev * 0.96 + lp * 0.04
		samples[i] = clampf(hp * 1.4, -1.0, 1.0) * env * gain
	return _pack_wav(samples)


func _make_hit_punch(f_start: float, f_end: float, duration: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(duration * SAMPLE_RATE))
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var freq: float = lerpf(f_start, f_end, pow(t, 0.5))
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = pow(1.0 - t, 1.6)
		var tone: float = sin(phase) * 0.65
		var noise: float = rng.randf_range(-1.0, 1.0) * 0.35 * (1.0 - t)
		samples[i] = (tone + noise) * env * 0.55
	return _pack_wav(samples)


func _make_arpeggio(notes: Array, note_dur: float, wave_type: String, gain: float) -> AudioStreamWAV:
	var per_note: int = maxi(1, int(note_dur * SAMPLE_RATE))
	var total: int = per_note * notes.size()
	var samples := PackedFloat32Array()
	samples.resize(total)
	var phase: float = 0.0
	for n: int in range(notes.size()):
		var freq: float = float(notes[n])
		for j: int in range(per_note):
			var idx: int = n * per_note + j
			var local_t: float = float(j) / float(per_note)
			phase += TAU * freq / float(SAMPLE_RATE)
			var env: float = (1.0 - local_t * 0.65) * minf(1.0, local_t * 20.0)
			samples[idx] = _osc_sample(wave_type, phase) * env * gain
	return _pack_wav(samples)


func _make_alarm(f_a: float, f_b: float, duration: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(duration * SAMPLE_RATE))
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var freq: float = f_a if int(t * 8.0) % 2 == 0 else f_b
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = (1.0 - t * 0.5) * minf(1.0, t * 20.0)
		samples[i] = _osc_sample("square", phase) * env * 0.3
	return _pack_wav(samples)


func _make_phone_ring() -> AudioStreamWAV:
	var duration: float = 0.42
	var count: int = int(duration * SAMPLE_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var p1: float = 0.0
	var p2: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		p1 += TAU * 880.0 / float(SAMPLE_RATE)
		p2 += TAU * 1108.73 / float(SAMPLE_RATE)
		var pulse: float = 1.0 if fposmod(t * 6.0, 1.0) < 0.55 else 0.15
		var env: float = (1.0 - t * 0.3) * minf(1.0, t * 16.0)
		samples[i] = ((sin(p1) + sin(p2)) * 0.5) * pulse * env * 0.28
	return _pack_wav(samples)


func _make_arcade_pulse() -> AudioStreamWAV:
	var step_sec: float = 0.15
	var bass_notes: Array[float] = [110.0, 110.0, 130.81, 146.83, 110.0, 110.0, 164.81, 146.83, 98.0, 98.0, 110.0, 130.81, 146.83, 130.81, 110.0, 123.47]
	var total_sec: float = step_sec * float(bass_notes.size())
	var count: int = int(total_sec * SAMPLE_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var p_bass: float = 0.0
	var p_arp: float = 0.0
	for i: int in range(count):
		var t_sec: float = float(i) / float(SAMPLE_RATE)
		var step_i: int = mini(bass_notes.size() - 1, int(floor(t_sec / step_sec)))
		var local_t: float = fmod(t_sec, step_sec) / step_sec
		var f_b: float = bass_notes[step_i]
		p_bass += TAU * f_b / float(SAMPLE_RATE)
		p_arp += TAU * (f_b * 2.0) / float(SAMPLE_RATE)
		var env: float = minf(1.0, local_t * 10.0) * (1.0 - local_t * 0.65)
		samples[i] = (_osc_sample("triangle", p_bass) * 0.14 + sin(p_arp) * 0.06) * env
	var wav := _pack_wav(samples)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = count
	return wav
