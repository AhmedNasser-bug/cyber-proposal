extends Node
## Procedural 16-bit mono AudioStreamWAV synthesizer for crisp arcade, UI, and Egyptian ambience SFX.
## Zero external audio dependencies; supports optional delayed playback for Ripple Fire feedback tests.

const SAMPLE_RATE: int = 22050
const POOL_SIZE: int = 14

var _streams: Dictionary[String, AudioStreamWAV] = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_cursor: int = 0
var muted: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i: int in range(POOL_SIZE):
		var player := AudioStreamPlayer.new()
		player.bus = &"Master"
		add_child(player)
		_pool.append(player)
	_build_all_streams()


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
	var player: AudioStreamPlayer = _pool[_pool_cursor]
	_pool_cursor = (_pool_cursor + 1) % _pool.size()
	player.stream = _streams[sfx_name]
	player.pitch_scale = pitch_scale
	player.volume_db = volume_db
	player.play()


func _build_all_streams() -> void:
	_streams["shoot"] = _make_sweep(780.0, 220.0, 0.09, "square", 0.35)
	_streams["hit"] = _make_hit_punch(190.0, 65.0, 0.14)
	_streams["shield_break"] = _make_arpeggio([523.25, 659.25, 987.77], 0.045, "triangle", 0.4)
	_streams["cell_flip"] = _make_sweep(340.0, 560.0, 0.055, "sine", 0.32)
	_streams["coin_pickup"] = _make_arpeggio([880.0, 1174.66, 1567.98], 0.048, "sine", 0.36)
	_streams["pod_alarm"] = _make_alarm(440.0, 310.0, 0.28)
	_streams["rewind_zip"] = _make_sweep(260.0, 960.0, 0.16, "saw", 0.3)
	_streams["glitch_buzz"] = _make_noise_burst(0.18, 0.35)
	_streams["ui_click"] = _make_sweep(620.0, 480.0, 0.035, "sine", 0.25)
	_streams["ui_confirm"] = _make_arpeggio([440.0, 587.33], 0.06, "triangle", 0.32)
	_streams["phone_ring"] = _make_phone_ring()
	_streams["doorbell"] = _make_arpeggio([659.25, 523.25], 0.18, "sine", 0.38)
	_streams["victory"] = _make_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.08, "triangle", 0.38)
	_streams["voice_blip"] = _make_sweep(420.0, 460.0, 0.032, "sine", 0.18)
	_streams["sonar_ping"] = _make_sweep(1320.0, 980.0, 0.24, "sine", 0.34)
	_streams["jam_buzz"] = _make_sweep(150.0, 110.0, 0.14, "square", 0.30)
	_streams["shutter_clank"] = _make_sweep(420.0, 140.0, 0.08, "triangle", 0.34)
	_streams["chain_boom"] = _make_hit_punch(260.0, 55.0, 0.22)
	_streams["chat_pop"] = _make_arpeggio([740.0, 987.77], 0.04, "sine", 0.30)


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


func _make_noise_burst(duration: float, gain: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(duration * SAMPLE_RATE))
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1337
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var env: float = (1.0 - t) * minf(1.0, t * 15.0)
		samples[i] = rng.randf_range(-1.0, 1.0) * env * gain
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
