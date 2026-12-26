extends RefCounted
## Sons 100% procedurais gerados em runtime (porte de v0.1/gerar-sons.py).
## Sem arquivos .wav: o workflow de publicacao so decodifica *.png.b64,
## entao os 7 sons nascem aqui como AudioStreamWAV (mono 22050 Hz 16-bit).

const SR: int = 22050

static func make_all() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var out: Dictionary = {}
	out["impact"] = _to_stream(_mix([_noise(rng, 0.18, 0.9, 0.35), _tone(160.0, 55.0, 0.22, 1.0)]))
	out["special"] = _to_stream(_mix([
		_tone(300.0, 1400.0, 0.35, 0.55, "saw"), _noise(rng, 0.4, 0.35, 0.15),
		_delay(_mix([_noise(rng, 0.25, 0.8, 0.3), _tone(200.0, 60.0, 0.3, 0.9)]), 0.32)]))
	out["ultimate"] = _to_stream(_mix([
		_tone(120.0, 900.0, 0.6, 0.6, "saw"), _noise(rng, 0.7, 0.3, 0.08),
		_delay(_mix([_noise(rng, 0.7, 1.0, 0.12), _tone(90.0, 35.0, 0.8, 1.1)]), 0.55)]))
	out["victory"] = _to_stream(_seq([[523.25, 0.16], [659.25, 0.16], [783.99, 0.16], [1046.5, 0.45]]))
	out["defeat"] = _to_stream(_seq([[392.0, 0.25], [329.63, 0.25], [261.63, 0.6]]))
	out["summon"] = _to_stream(_mix([
		_tone(600.0, 1800.0, 0.7, 0.4), _tone(900.0, 2400.0, 0.7, 0.25),
		_delay(_tone(1567.98, 1567.98, 0.5, 0.5), 0.65)]))
	out["defend"] = _to_stream(_mix([_tone(220.0, 180.0, 0.2, 0.7, "square"), _noise(rng, 0.12, 0.25, 0.5)]))
	# v0.4: status, cura, level-up e clique de interface.
	out["heal"] = _to_stream(_seq([[659.25, 0.12], [783.99, 0.12], [1046.5, 0.28]]))
	out["levelup"] = _to_stream(_seq([[523.25, 0.11], [659.25, 0.11],
		[783.99, 0.11], [1046.5, 0.16], [1318.5, 0.42]]))
	out["burn"] = _to_stream(_mix([_noise(rng, 0.45, 0.8, 0.08),
		_tone(180.0, 70.0, 0.4, 0.5)]))
	out["poison"] = _to_stream(_seq([[440.0, 0.09], [392.0, 0.09],
		[349.23, 0.09], [293.66, 0.22]]))
	out["stun"] = _to_stream(_mix([_tone(880.0, 660.0, 0.16, 0.45, "square"),
		_delay(_tone(880.0, 660.0, 0.16, 0.4, "square"), 0.18),
		_delay(_tone(880.0, 590.0, 0.24, 0.4, "square"), 0.36)]))
	out["shield"] = _to_stream(_mix([_tone(1174.66, 1174.66, 0.35, 0.5),
		_tone(1760.0, 1760.0, 0.28, 0.3), _noise(rng, 0.08, 0.2, 0.6)]))
	out["click"] = _to_stream(_tone(740.0, 980.0, 0.07, 0.5))
	out["crit"] = _to_stream(_mix([_noise(rng, 0.22, 1.0, 0.4),
		_tone(1567.98, 2093.0, 0.22, 0.55), _tone(140.0, 50.0, 0.28, 1.0)]))
	return out


# -------------------------------------------------------------------- música
## Trilhas originais geradas por codigo (sem fonte externa, sem direitos de
## terceiros): hub calmo, batalha ritmada e chefao tenso. Loop perfeito:
## as notas que passam do fim continuam no comeco do buffer.
static func make_music() -> Dictionary:
	return {"hub": make_track("hub"), "battle": make_track("battle"),
		"boss": make_track("boss")}


## Uma trilha por vez: a tela gera sob demanda para o carregamento inicial
## so pagar a trilha do hub.
static func make_track(track: String) -> AudioStreamWAV:
	match track:
		"battle":
			return _track_battle()
		"boss":
			return _track_boss()
		_:
			return _track_hub()


static func _midi(note: int) -> float:
	return 440.0 * pow(2.0, float(note - 69) / 12.0)


## Soma uma nota no buffer com wrap (loop sem clique).
static func _add_note(buf: PackedFloat32Array, start: float, dur: float,
		freq: float, vol: float, shape: String = "sine") -> void:
	var n: int = buf.size()
	var start_i: int = int(start * SR)
	var count: int = int(dur * SR)
	var phase: float = 0.0
	var step: float = TAU * freq / SR
	for i in count:
		phase += step
		var v: float = sin(phase)
		if shape == "tri":
			v = 2.0 * absf(2.0 * fposmod(phase / TAU, 1.0) - 1.0) - 1.0
		elif shape == "saw_soft":
			v = 0.55 * (2.0 * fposmod(phase / TAU, 1.0) - 1.0) + 0.45 * v
		var t: float = float(i) / float(count)
		var env: float = minf(1.0, float(i) / (SR * 0.012)) * pow(1.0 - t, 1.35)
		buf[(start_i + i) % n] += v * env * vol


static func _add_noise_hit(buf: PackedFloat32Array, start: float, dur: float,
		vol: float, smooth: float, rng: RandomNumberGenerator) -> void:
	var n: int = buf.size()
	var start_i: int = int(start * SR)
	var count: int = int(dur * SR)
	var last: float = 0.0
	for i in count:
		last = last * (1.0 - smooth) + rng.randf_range(-1.0, 1.0) * smooth
		var env: float = pow(1.0 - float(i) / float(count), 2.2)
		buf[(start_i + i) % n] += last * env * vol * 2.0


static func _to_loop_stream(buf: PackedFloat32Array, peak_target: float) -> AudioStreamWAV:
	var stream: AudioStreamWAV = _to_stream_peak(buf, peak_target)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = buf.size()
	return stream


static func _track_hub() -> AudioStreamWAV:
	# Am - F - C - G, 96 bpm, 4 compassos. Pad + arpejo pentatonico + baixo.
	var beat: float = 60.0 / 96.0
	var bar: float = beat * 4.0
	var buf := PackedFloat32Array()
	buf.resize(int(SR * bar * 4.0))
	var chords: Array = [[57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62]]
	var roots: Array = [45, 41, 48, 43]
	var arp_notes: Array = [69, 72, 76, 79, 76, 72, 69, 64,
		65, 69, 72, 77, 72, 69, 65, 60, 67, 72, 76, 79, 76, 72, 67, 64,
		67, 71, 74, 79, 74, 71, 67, 62]
	for b in 4:
		for note in chords[b]:
			_add_note(buf, bar * b, bar * 1.02, _midi(int(note)), 0.10, "tri")
		_add_note(buf, bar * b, beat * 1.9, _midi(int(roots[b])), 0.20)
		_add_note(buf, bar * b + beat * 2.0, beat * 1.9,
			_midi(int(roots[b]) + 7), 0.14)
		for step_i in 8:
			var idx: int = b * 8 + step_i
			_add_note(buf, bar * b + beat * 0.5 * step_i, beat * 0.55,
				_midi(int(arp_notes[idx])), 0.11)
	return _to_loop_stream(buf, 0.42)


static func _track_battle() -> AudioStreamWAV:
	# Dm - Dm - Bb - A, 132 bpm. Baixo em colcheias, arpejo, bumbo e chimbal.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var beat: float = 60.0 / 132.0
	var bar: float = beat * 4.0
	var buf := PackedFloat32Array()
	buf.resize(int(SR * bar * 4.0))
	var roots: Array = [38, 38, 46, 45]
	var arp_base: Array = [62, 62, 58, 61]
	for b in 4:
		for step_i in 8:
			var note: int = int(roots[b]) + (12 if step_i % 4 == 2 else 0)
			_add_note(buf, bar * b + beat * 0.5 * step_i, beat * 0.42,
				_midi(note), 0.24, "saw_soft")
		for step_i in 16:
			var pattern: Array = [0, 3, 7, 12, 7, 3, 0, 3, 0, 3, 7, 12, 15, 12, 7, 3]
			_add_note(buf, bar * b + beat * 0.25 * step_i, beat * 0.3,
				_midi(int(arp_base[b]) + int(pattern[step_i])), 0.075)
		for beat_i in 4:
			_add_note(buf, bar * b + beat * beat_i, 0.16, 62.0, 0.5)
			_add_noise_hit(buf, bar * b + beat * (beat_i + 0.5), 0.05, 0.10, 0.85, rng)
	return _to_loop_stream(buf, 0.46)


static func _track_boss() -> AudioStreamWAV:
	# Dm - Eb - Dm - A, 150 bpm, tritono no baixo: tensao de chefao.
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	var beat: float = 60.0 / 150.0
	var bar: float = beat * 4.0
	var buf := PackedFloat32Array()
	buf.resize(int(SR * bar * 4.0))
	var roots: Array = [38, 39, 38, 45]
	var arp_base: Array = [62, 63, 62, 61]
	for b in 4:
		for step_i in 16:
			var note: int = int(roots[b]) + (6 if step_i % 8 == 6 else 0)
			_add_note(buf, bar * b + beat * 0.25 * step_i, beat * 0.22,
				_midi(note), 0.20, "saw_soft")
		for step_i in 16:
			var pattern: Array = [12, 0, 6, 0, 12, 0, 6, 3, 12, 0, 6, 0, 15, 12, 6, 3]
			_add_note(buf, bar * b + beat * 0.25 * step_i, beat * 0.26,
				_midi(int(arp_base[b]) + int(pattern[step_i])), 0.07, "tri")
		for beat_i in 4:
			_add_note(buf, bar * b + beat * beat_i, 0.15, 55.0, 0.55)
			_add_noise_hit(buf, bar * b + beat * beat_i + beat * 0.5, 0.09, 0.16, 0.5, rng)
		_add_note(buf, bar * b, bar * 0.98, _midi(int(roots[b]) + 24), 0.05, "tri")
	return _to_loop_stream(buf, 0.48)

static func _tone(freq0: float, freq1: float, dur: float, vol: float = 1.0, shape: String = "sine") -> PackedFloat32Array:
	var n: int = int(SR * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i in n:
		var f: float = freq0 + (freq1 - freq0) * (float(i) / float(n))
		phase += TAU * f / SR
		var v: float = sin(phase)
		if shape == "square":
			v = 0.6 * (1.0 if v >= 0.0 else -1.0) + 0.4 * v
		elif shape == "saw":
			v = 2.0 * fposmod(phase / TAU, 1.0) - 1.0
		var env: float = minf(1.0, float(i) / (SR * 0.01)) * pow(1.0 - float(i) / float(n), 1.5)
		out[i] = v * env * vol
	return out

static func _noise(rng: RandomNumberGenerator, dur: float, vol: float = 1.0, smooth: float = 0.2) -> PackedFloat32Array:
	var n: int = int(SR * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var last: float = 0.0
	for i in n:
		last = last * (1.0 - smooth) + rng.randf_range(-1.0, 1.0) * smooth
		var env: float = minf(1.0, float(i) / (SR * 0.005)) * pow(1.0 - float(i) / float(n), 2.0)
		out[i] = last * env * vol * 2.2
	return out

static func _mix(tracks: Array) -> PackedFloat32Array:
	var n: int = 0
	for t in tracks:
		n = maxi(n, (t as PackedFloat32Array).size())
	var out := PackedFloat32Array()
	out.resize(n)
	for t in tracks:
		var track: PackedFloat32Array = t
		for i in track.size():
			out[i] += track[i]
	return out

static func _delay(track: PackedFloat32Array, sec: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(SR * sec))
	out.append_array(track)
	return out

static func _seq(notes: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for note in notes:
		out.append_array(_tone(float(note[0]), float(note[0]), float(note[1]), 0.8))
	return out

static func _to_stream(samples: PackedFloat32Array) -> AudioStreamWAV:
	return _to_stream_peak(samples, 0.85)


static func _to_stream_peak(samples: PackedFloat32Array, peak_target: float) -> AudioStreamWAV:
	var peak: float = 0.000001
	for s in samples:
		peak = maxf(peak, absf(s))
	var gain: float = peak_target / peak
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i] * gain, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SR
	stream.stereo = false
	stream.data = data
	return stream
