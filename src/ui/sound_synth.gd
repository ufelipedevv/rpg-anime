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
	return out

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
	var peak: float = 0.000001
	for s in samples:
		peak = maxf(peak, absf(s))
	var gain: float = 0.85 / peak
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
