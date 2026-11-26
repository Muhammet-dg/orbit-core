extends Node

const SAMPLE_RATE: int = 22050
const POOL_SIZE: int = 18

var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _last_play_ms: Dictionary = {}
var _crystal_combo_count: int = 0
var _last_crystal_ms: int = 0
var _next_player_idx: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_player_pool()
	_synthesize_all_sounds()


func _build_player_pool() -> void:
	for i: int in range(POOL_SIZE):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = &"Master"
		add_child(player)
		_players.append(player)


func _synthesize_all_sounds() -> void:
	_streams["shoot"] = _synth_shoot()
	_streams["hit"] = _synth_hit()
	_streams["crit"] = _synth_crit()
	_streams["explosion"] = _synth_explosion(0.28, 150.0, 34.0, 0.72)
	_streams["boss_explosion"] = _synth_explosion(0.68, 125.0, 24.0, 0.92)
	_streams["crystal"] = _synth_crystal()
	_streams["card_select"] = _synth_card_select()
	_streams["wave_clear"] = _synth_wave_clear()
	_streams["boss_warning"] = _synth_boss_warning()
	_streams["core_hit"] = _synth_core_hit()
	_streams["frost_nova"] = _synth_frost_nova()
	_streams["revive"] = _synth_revive()
	_streams["ui_click"] = _synth_ui_click()
	_streams["upgrade_buy"] = _synth_upgrade_buy()
	_streams["overdrive"] = _synth_overdrive()
	_streams["beam_tick"] = _synth_beam_tick()
	_streams["comet_spawn"] = _synth_comet_spawn()
	_streams["evolution"] = _synth_evolution()


func play_sfx(sound_name: String, volume_db: float = -4.0, pitch_min: float = 0.94, pitch_max: float = 1.06, min_interval_ms: int = 30) -> void:
	if not SaveManager.sound_enabled:
		return
	if not _streams.has(sound_name):
		return

	var now_ms: int = Time.get_ticks_msec()
	var prev_ms: int = int(_last_play_ms.get(sound_name, 0))
	if min_interval_ms > 0 and (now_ms - prev_ms) < min_interval_ms:
		return
	_last_play_ms[sound_name] = now_ms

	var player: AudioStreamPlayer = _acquire_player()
	player.stream = _streams[sound_name] as AudioStreamWAV
	player.volume_db = volume_db
	player.pitch_scale = randf_range(pitch_min, pitch_max)
	player.play()


func play_shoot() -> void:
	play_sfx("shoot", -11.5, 0.93, 1.09, 45)


func play_hit() -> void:
	play_sfx("hit", -10.0, 0.88, 1.15, 35)


func play_crit() -> void:
	play_sfx("crit", -5.5, 0.97, 1.07, 45)


func play_explosion(is_boss: bool = false) -> void:
	if is_boss:
		play_sfx("boss_explosion", -1.5, 0.95, 1.02, 0)
	else:
		play_sfx("explosion", -6.5, 0.84, 1.16, 45)


func play_crystal() -> void:
	if not SaveManager.sound_enabled:
		return
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _last_crystal_ms < 45:
		return
	if now_ms - _last_crystal_ms < 420:
		_crystal_combo_count = mini(_crystal_combo_count + 1, 10)
	else:
		_crystal_combo_count = 0
	_last_crystal_ms = now_ms

	var pitch: float = 1.0 + float(_crystal_combo_count) * 0.045 + randf_range(-0.02, 0.02)
	var player: AudioStreamPlayer = _acquire_player()
	player.stream = _streams["crystal"] as AudioStreamWAV
	player.volume_db = -8.5
	player.pitch_scale = pitch
	player.play()


func play_card_select() -> void:
	play_sfx("card_select", -4.0, 0.99, 1.02, 0)


func play_wave_clear() -> void:
	play_sfx("wave_clear", -3.5, 0.99, 1.01, 0)


func play_boss_warning() -> void:
	play_sfx("boss_warning", -3.0, 1.0, 1.0, 0)


func play_core_hit() -> void:
	play_sfx("core_hit", -2.5, 0.92, 1.04, 90)


func play_frost_nova() -> void:
	play_sfx("frost_nova", -5.0, 0.96, 1.05, 100)


func play_revive() -> void:
	play_sfx("revive", -2.5, 1.0, 1.0, 0)


func play_ui_click() -> void:
	play_sfx("ui_click", -7.5, 0.96, 1.05, 30)


func play_upgrade_buy() -> void:
	play_sfx("upgrade_buy", -4.5, 0.98, 1.04, 40)


func play_overdrive() -> void:
	play_sfx("overdrive", -2.0, 0.98, 1.02, 0)


func play_beam_tick() -> void:
	play_sfx("beam_tick", -11.0, 0.92, 1.12, 55)


func play_comet_spawn() -> void:
	play_sfx("comet_spawn", -4.0, 0.98, 1.04, 0)


func play_evolution() -> void:
	play_sfx("evolution", -2.0, 1.0, 1.0, 0)


func _acquire_player() -> AudioStreamPlayer:
	for player: AudioStreamPlayer in _players:
		if not player.playing:
			return player
	var chosen: AudioStreamPlayer = _players[_next_player_idx]
	_next_player_idx = (_next_player_idx + 1) % POOL_SIZE
	return chosen


func _samples_to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var count: int = samples.size()
	var pcm: PackedByteArray = PackedByteArray()
	pcm.resize(count * 2)
	for i: int in range(count):
		var clamped: float = clampf(samples[i], -1.0, 1.0)
		var val: int = int(clamped * 32767.0)
		pcm.encode_s16(i * 2, val)

	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm
	return wav


func _synth_shoot() -> AudioStreamWAV:
	var duration: float = 0.085
	var count: int = int(duration * float(SAMPLE_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var progress: float = float(i) / float(count)
		var freq: float = lerpf(1280.0, 240.0, pow(progress, 0.55))
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = minf(1.0, t / 0.004) * pow(1.0 - progress, 1.9)
		var wave: float = sin(phase) * 0.65 + sin(phase * 2.0) * 0.25 + (1.0 if sin(phase) >= 0.0 else -1.0) * 0.10
		samples[i] = wave * env * 0.62
	return _samples_to_wav(samples)


func _synth_hit() -> AudioStreamWAV:
	var duration: float = 0.055
	var count: int = int(duration * float(SAMPLE_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4201
	for i: int in range(count):
		var progress: float = float(i) / float(count)
		var freq: float = lerpf(460.0, 130.0, progress)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = pow(1.0 - progress, 2.2)
		var noise: float = rng.randf_range(-1.0, 1.0) * 0.28 * pow(1.0 - progress, 3.0)
		var body: float = (1.0 if sin(phase) >= 0.0 else -1.0) * 0.35 + sin(phase) * 0.45
		samples[i] = (body + noise) * env * 0.68
	return _samples_to_wav(samples)


func _synth_crit() -> AudioStreamWAV:
	var duration: float = 0.145
	var count: int = int(duration * float(SAMPLE_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase1: float = 0.0
	var phase2: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var progress: float = float(i) / float(count)
		var f1: float = lerpf(980.0, 1480.0, minf(1.0, progress * 3.0))
		var f2: float = f1 * 1.5
		phase1 += TAU * f1 / float(SAMPLE_RATE)
		phase2 += TAU * f2 / float(SAMPLE_RATE)
		var punch: float = sin(TAU * lerpf(320.0, 90.0, progress) * t) * pow(1.0 - progress, 3.5) * 0.45
		var chime: float = (sin(phase1) * 0.55 + sin(phase2) * 0.35) * pow(1.0 - progress, 1.5)
		samples[i] = (chime + punch) * 0.72
	return _samples_to_wav(samples)


func _synth_explosion(duration: float, start_freq: float, end_freq: float, gain: float) -> AudioStreamWAV:
	var count: int = int(duration * float(SAMPLE_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	var lowpass_noise: float = 0.0
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(duration * 10000.0)
	for i: int in range(count):
		var progress: float = float(i) / float(count)
		var freq: float = lerpf(start_freq, end_freq, pow(progress, 0.5))
		phase += TAU * freq / float(SAMPLE_RATE)
		var sub: float = sin(phase) * pow(1.0 - progress, 1.45) * 0.72
		var white: float = rng.randf_range(-1.0, 1.0)
		var cutoff: float = lerpf(0.32, 0.04, progress)
		lowpass_noise = lerpf(lowpass_noise, white, cutoff)
		var crackle: float = lowpass_noise * pow(1.0 - progress, 1.8) * 1.35
		samples[i] = tanh((sub + crackle) * 1.25) * gain
	return _samples_to_wav(samples)


func _synth_crystal() -> AudioStreamWAV:
	var duration: float = 0.115
	var count: int = int(duration * float(SAMPLE_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase1: float = 0.0
	var phase2: float = 0.0
	for i: int in range(count):
		var progress: float = float(i) / float(count)
		var freq: float = 880.0 if progress < 0.35 else 1318.5
		phase1 += TAU * freq / float(SAMPLE_RATE)
		phase2 += TAU * (freq * 2.0) / float(SAMPLE_RATE)
		var env: float = minf(1.0, progress * 25.0) * pow(1.0 - progress, 1.65)
		samples[i] = (sin(phase1) * 0.72 + sin(phase2) * 0.28) * env * 0.58
	return _samples_to_wav(samples)


func _synth_card_select() -> AudioStreamWAV:
	var duration: float = 0.28
	var count: int = int(duration * float(SAMPLE_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var notes: Array[float] = [523.25, 659.25, 783.99, 1046.5]
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var progress: float = float(i) / float(count)
		var sum: float = 0.0
		for n_idx: int in range(notes.size()):
			var start_t: float = float(n_idx) * 0.032
			if t >= start_t:
				var local_t: float = t - start_t
				var env: float = minf(1.0, local_t / 0.008) * exp(-local_t * 9.0)
				sum += sin(TAU * notes[n_idx] * local_t) * env * 0.32
		samples[i] = sum * (1.0 - progress * 0.2)
	return _samples_to_wav(samples)


func _synth_wave_clear() -> AudioStreamWAV:
	var duration: float = 0.44
	var count: int = int(duration * float(SAMPLE_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var notes: Array[float] = [440.0, 554.37, 659.25, 880.0]
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var sum: float = 0.0
		for n_idx: int in range(notes.size()):
			var start_t: float = float(n_idx) * 0.068
			if t >= start_t:
				var local_t: float = t - start_t
				var env: float = minf(1.0, local_t / 0.01) * exp(-local_t * 6.5)
				var f: float = notes[n_idx]
				sum += (sin(TAU * f * local_t) * 0.7 + sin(TAU * f * 2.0 * local_t) * 0.2) * env * 0.32
		samples[i] = clampf(sum, -1.0, 1.0)
	return _samples_to_wav(samples)


func _synth_boss_warning() -> AudioStreamWAV:
	var duration: float = 0.56
	var count: int = int(duration * float(SAMPLE_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var cycle: float = fmod(t, 0.28) / 0.28
		var freq: float = lerpf(210.0, 460.0, sin(cycle * PI))
		phase += TAU * freq / float(SAMPLE_RATE)
		var pulse_env: float = sin(cycle * PI)
		var saw: float = 2.0 * fmod(phase / TAU, 1.0) - 1.0
		samples[i] = (saw * 0.45 + sin(phase) * 0.55) * pulse_env * 0.55
	return _samples_to_wav(samples)


func _synth_core_hit() -> AudioStreamWAV:
	var duration: float = 0.26
	var count: int = int(duration * float(SAMPLE_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 9091
	for i: int in range(count):
		var progress: float = float(i) / float(count)
		var freq: float = lerpf(195.0, 42.0, pow(progress, 0.6))
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = pow(1.0 - progress, 1.4)
		var buzz: float = tanh(sin(phase) * 2.6) * 0.68
		var grit: float = rng.randf_range(-1.0, 1.0) * 0.26 * pow(1.0 - progress, 2.5)
		samples[i] = (buzz + grit) * env * 0.82
	return _samples_to_wav(samples)


func _synth_frost_nova() -> AudioStreamWAV:
	var duration: float = 0.34
	var count: int = int(duration * float(SAMPLE_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3007
	var lp: float = 0.0
	for i: int in range(count):
		var progress: float = float(i) / float(count)
		var freq: float = lerpf(1680.0, 520.0, progress)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = minf(1.0, progress * 12.0) * pow(1.0 - progress, 1.5)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.18)
		var shimmer: float = (sin(phase) * 0.45 + sin(phase * 1.498) * 0.35 + lp * 0.45)
		samples[i] = shimmer * env * 0.56
	return _samples_to_wav(samples)


func _synth_revive() -> AudioStreamWAV:
	var duration: float = 0.52
	var count: int = int(duration * float(SAMPLE_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	for i: int in range(count):
		var progress: float = float(i) / float(count)
		var freq: float = lerpf(240.0, 1120.0, pow(progress, 1.25))
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = sin(progress * PI)
		var chord: float = sin(phase) * 0.5 + sin(phase * 1.25) * 0.3 + sin(phase * 1.5) * 0.2
		samples[i] = chord * env * 0.72
	return _samples_to_wav(samples)


func _synth_ui_click() -> AudioStreamWAV:
	var duration: float = 0.042
	var count: int = int(duration * float(SAMPLE_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	for i: int in range(count):
		var progress: float = float(i) / float(count)
		var freq: float = lerpf(820.0, 1180.0, progress)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = pow(1.0 - progress, 2.2)
		samples[i] = sin(phase) * env * 0.52
	return _samples_to_wav(samples)


func _synth_upgrade_buy() -> AudioStreamWAV:
	var duration: float = 0.22
	var count: int = int(duration * float(SAMPLE_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var notes: Array[float] = [659.25, 987.77]
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var sum: float = 0.0
		for n_idx: int in range(notes.size()):
			var start_t: float = float(n_idx) * 0.065
			if t >= start_t:
				var local_t: float = t - start_t
				var env: float = minf(1.0, local_t / 0.005) * exp(-local_t * 12.0)
				sum += (sin(TAU * notes[n_idx] * local_t) * 0.7 + sin(TAU * notes[n_idx] * 2.0 * local_t) * 0.25) * env * 0.48
		samples[i] = clampf(sum, -1.0, 1.0)
	return _samples_to_wav(samples)


func _synth_overdrive() -> AudioStreamWAV:
	var duration: float = 0.48
	var count: int = int(duration * float(SAMPLE_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	for i: int in range(count):
		var progress: float = float(i) / float(count)
		var freq: float = lerpf(160.0, 920.0, pow(progress, 0.75))
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = minf(1.0, progress * 14.0) * pow(1.0 - progress, 0.85)
		var saw: float = 2.0 * fmod(phase / TAU, 1.0) - 1.0
		var sig: float = tanh((sin(phase) * 0.65 + saw * 0.35 + sin(phase * 1.5) * 0.35) * 1.3)
		samples[i] = sig * env * 0.78
	return _samples_to_wav(samples)


func _synth_beam_tick() -> AudioStreamWAV:
	var duration: float = 0.048
	var count: int = int(duration * float(SAMPLE_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var phase: float = 0.0
	for i: int in range(count):
		var progress: float = float(i) / float(count)
		var freq: float = lerpf(740.0, 420.0, progress)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = sin(progress * PI)
		samples[i] = (sin(phase) * 0.6 + sin(phase * 2.5) * 0.4) * env * 0.52
	return _samples_to_wav(samples)


func _synth_comet_spawn() -> AudioStreamWAV:
	var duration: float = 0.38
	var count: int = int(duration * float(SAMPLE_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var notes: Array[float] = [880.0, 1174.66, 1567.98, 2093.0]
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var sum: float = 0.0
		for n_idx: int in range(notes.size()):
			var start_t: float = float(n_idx) * 0.055
			if t >= start_t:
				var local_t: float = t - start_t
				var env: float = minf(1.0, local_t / 0.006) * exp(-local_t * 9.5)
				sum += sin(TAU * notes[n_idx] * local_t) * env * 0.30
		samples[i] = clampf(sum, -1.0, 1.0)
	return _samples_to_wav(samples)


func _synth_evolution() -> AudioStreamWAV:
	var duration: float = 0.54
	var count: int = int(duration * float(SAMPLE_RATE))
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	var notes: Array[float] = [523.25, 659.25, 783.99, 1046.5, 1318.51]
	for i: int in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var sum: float = 0.0
		for n_idx: int in range(notes.size()):
			var start_t: float = float(n_idx) * 0.055
			if t >= start_t:
				var local_t: float = t - start_t
				var env: float = minf(1.0, local_t / 0.008) * exp(-local_t * 5.2)
				var f: float = notes[n_idx]
				sum += (sin(TAU * f * local_t) * 0.65 + sin(TAU * f * 2.0 * local_t) * 0.25) * env * 0.28
		samples[i] = clampf(sum, -1.0, 1.0)
	return _samples_to_wav(samples)
