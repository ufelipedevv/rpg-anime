extends RefCounted
## Sistema de audio 16-bit/chiptune 100% procedural (v1.6).
## Sem arquivos .wav e sem baixar nada de terceiros: tudo nasce aqui como
## AudioStreamWAV mono 22050 Hz 16-bit (a publicacao so decodifica png.b64).
##
## API para a UI / AudioDirector:
##   SoundSynth.make_sfx(key) -> AudioStreamWAV   (sob demanda + cache)
##   SoundSynth.make_all() -> Dictionary          (catalogo inteiro; warmup)
##   SoundSynth.warmup(keys: Array)               (pre-gera um subconjunto)
##   SoundSynth.make_track(track) -> AudioStreamWAV (sob demanda + cache)
##   SoundSynth.make_hero_skill(hero_id, kind, element) -> AudioStreamWAV
##       kind: "basic" | "special" | "ultimate". Motivo/timbre proprios e
##       deterministicos por heroi+elemento: nenhum heroi soa igual ao outro.
##   SoundSynth.hero_motif_info(hero_id, element) -> Dictionary (debug/teste)
##   SoundSynth.clear_caches()
##
## Chaves de SFX: ver SFX_KEYS. Trilhas: ver TRACK_KEYS ("hub" = alias de
## "menu", compatibilidade com a v1.5). Vitoria/derrota sao stingers curtos
## sem loop; as demais trilhas sao loops chiptune originais.

const SR: int = 22050

const ELEMENTS: Array = ["fogo", "vento", "terra", "agua"]

const SFX_KEYS: Array = [
	# interface / navegacao
	"nav", "click", "select", "confirm", "cancel", "error", "card", "reward",
	"turn",
	# combate base
	"basic", "basic_fogo", "basic_vento", "basic_terra", "basic_agua",
	"impact", "crit", "explosion", "hurt", "dodge", "defend", "break",
	"charge",
	# especial / ultimate genericas e por elemento (fallback; o caminho
	# preferido e make_hero_skill, com identidade por personagem)
	"special", "special_fogo", "special_vento", "special_terra",
	"special_agua",
	"ultimate", "ultimate_fogo", "ultimate_vento", "ultimate_terra",
	"ultimate_agua",
	# suporte / status / resultado
	"heal", "buff", "debuff", "shield", "burn", "poison", "stun",
	"summon", "levelup", "victory", "defeat",
]

const TRACK_KEYS: Array = [
	"menu", "select", "explore", "battle", "boss", "victory", "defeat",
]

# Escala (semitons) e nota-raiz base por elemento: a "assinatura" harmonica.
const _ELEMENT_SCALE: Dictionary = {
	"fogo": [0, 3, 5, 7, 10, 12],    # pentatonica menor, agressiva
	"vento": [0, 2, 4, 7, 9, 12],    # pentatonica maior, leve/rapida
	"terra": [0, 2, 3, 7, 8, 12],    # menor com sexta menor, pesada
	"agua": [0, 2, 4, 6, 9, 12],     # lidia, fluida/brilhante
}
const _ELEMENT_ROOT: Dictionary = {
	"fogo": 62, "vento": 65, "terra": 57, "agua": 60,
}
const _WAVES: Array = ["square", "pulse", "tri", "saw"]

static var _sfx_cache: Dictionary = {}
static var _track_cache: Dictionary = {}
static var _hero_cache: Dictionary = {}


static func clear_caches() -> void:
	_sfx_cache.clear()
	_track_cache.clear()
	_hero_cache.clear()


## Pre-gera um subconjunto do catalogo (ex.: sons da tela atual num quadro
## livre) para o primeiro uso nao travar no moto g05.
static func warmup(keys: Array) -> void:
	for key in keys:
		make_sfx(String(key))


static func make_all() -> Dictionary:
	var out: Dictionary = {}
	for key in SFX_KEYS:
		out[key] = make_sfx(String(key))
	return out


## Um SFX por vez, com cache: a UI paga so o que usar.
static func make_sfx(key: String) -> AudioStreamWAV:
	if _sfx_cache.has(key):
		return _sfx_cache[key]
	if not SFX_KEYS.has(key):
		return null
	var stream: AudioStreamWAV = _build_sfx(key)
	_sfx_cache[key] = stream
	return stream


static func _build_sfx(key: String) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42 + _fnv1a(key) % 100000
	match key:
		# ---------------------------------------------------------- interface
		"nav":
			return _to_stream(_tone(660.0, 880.0, 0.05, 0.35, "square"))
		"click":
			return _to_stream(_tone(740.0, 980.0, 0.07, 0.5))
		"select":
			return _to_stream(_seq([[880.0, 0.06], [1318.5, 0.1]], "square", 0.4))
		"confirm":
			return _to_stream(_mix([
				_seq([[523.25, 0.08], [659.25, 0.08], [783.99, 0.08],
					[1046.5, 0.22]], "square", 0.42),
				_seq([[261.63, 0.08], [329.63, 0.08], [392.0, 0.08],
					[523.25, 0.22]], "tri", 0.35)]))
		"cancel":
			return _to_stream(_seq([[659.25, 0.09], [440.0, 0.16]], "square", 0.4))
		"error":
			return _to_stream(_mix([_tone(165.0, 147.0, 0.22, 0.55, "square"),
				_delay(_tone(165.0, 147.0, 0.22, 0.45, "square"), 0.13)]))
		"card":
			return _to_stream(_mix([_noise(rng, 0.16, 0.5, 0.35),
				_delay(_tone(1567.98, 2093.0, 0.18, 0.4, "tri"), 0.1)]))
		"reward":
			return _to_stream(_seq([[1318.5, 0.09], [1760.0, 0.2]], "tri", 0.55))
		"turn":
			return _to_stream(_seq([[783.99, 0.09], [1046.5, 0.16]], "tri", 0.45))
		# ------------------------------------------------------------- combate
		"basic":
			return _to_stream(_mix([_noise(rng, 0.14, 0.7, 0.3),
				_tone(320.0, 90.0, 0.16, 0.8, "tri")]))
		"basic_fogo":
			return _to_stream(_mix([_noise(rng, 0.28, 0.85, 0.12),
				_tone(520.0, 110.0, 0.26, 0.6, "saw")]))
		"basic_vento":
			return _to_stream(_mix([_noise(rng, 0.22, 0.55, 0.45),
				_tone(500.0, 1500.0, 0.2, 0.35, "tri")]))
		"basic_terra":
			return _to_stream(_mix([_tone(130.0, 48.0, 0.3, 1.0, "square"),
				_noise(rng, 0.2, 0.7, 0.08)]))
		"basic_agua":
			return _to_stream(_mix([_tone(900.0, 420.0, 0.22, 0.5),
				_delay(_tone(660.0, 990.0, 0.16, 0.35), 0.1),
				_noise(rng, 0.24, 0.35, 0.25)]))
		"impact":
			return _to_stream(_mix([_noise(rng, 0.18, 0.9, 0.35),
				_tone(160.0, 55.0, 0.22, 1.0)]))
		"crit":
			return _to_stream(_mix([_noise(rng, 0.22, 1.0, 0.4),
				_tone(1567.98, 2093.0, 0.22, 0.55), _tone(140.0, 50.0, 0.28, 1.0)]))
		"explosion":
			return _to_stream(_mix([_noise(rng, 0.8, 1.0, 0.06),
				_tone(110.0, 30.0, 0.85, 1.1),
				_delay(_noise(rng, 0.5, 0.6, 0.15), 0.08)]))
		"hurt":
			return _to_stream(_mix([_tone(330.0, 140.0, 0.18, 0.6, "square"),
				_noise(rng, 0.12, 0.5, 0.3)]))
		"dodge":
			return _to_stream(_mix([_noise(rng, 0.16, 0.45, 0.5),
				_tone(900.0, 1700.0, 0.14, 0.25, "tri")]))
		"defend":
			return _to_stream(_mix([_tone(220.0, 180.0, 0.2, 0.7, "square"),
				_noise(rng, 0.12, 0.25, 0.5)]))
		"break":
			return _to_stream(_mix([_noise(rng, 0.3, 0.8, 0.7),
				_tone(2093.0, 1567.98, 0.3, 0.45, "tri"),
				_delay(_tone(2637.0, 2093.0, 0.22, 0.3, "tri"), 0.07)]))
		"charge":
			return _to_stream(_mix([_tone(220.0, 1320.0, 0.55, 0.4, "saw"),
				_tone(440.0, 1760.0, 0.55, 0.22, "square")]))
		# ------------------------------------------- especial / ultimate base
		"special":
			return _to_stream(_mix([
				_tone(300.0, 1400.0, 0.35, 0.55, "saw"), _noise(rng, 0.4, 0.35, 0.15),
				_delay(_mix([_noise(rng, 0.25, 0.8, 0.3),
					_tone(200.0, 60.0, 0.3, 0.9)]), 0.32)]))
		"ultimate":
			return _to_stream(_mix([
				_tone(120.0, 900.0, 0.6, 0.6, "saw"), _noise(rng, 0.7, 0.3, 0.08),
				_delay(_mix([_noise(rng, 0.7, 1.0, 0.12),
					_tone(90.0, 35.0, 0.8, 1.1)]), 0.55)]))
		# ------------------------------------------------- suporte / resultado
		"heal":
			return _to_stream(_seq([[659.25, 0.12], [783.99, 0.12],
				[1046.5, 0.28]], "tri", 0.6))
		"buff":
			return _to_stream(_mix([
				_seq([[523.25, 0.09], [659.25, 0.09], [783.99, 0.09],
					[1046.5, 0.3]], "square", 0.38),
				_delay(_tone(2093.0, 2093.0, 0.3, 0.2, "tri"), 0.27)]))
		"debuff":
			return _to_stream(_mix([
				_seq([[783.99, 0.11], [622.25, 0.11], [466.16, 0.11],
					[349.23, 0.3]], "saw", 0.32),
				_tone(392.0, 174.61, 0.55, 0.3, "tri")]))
		"shield":
			return _to_stream(_mix([_tone(1174.66, 1174.66, 0.35, 0.5),
				_tone(1760.0, 1760.0, 0.28, 0.3), _noise(rng, 0.08, 0.2, 0.6)]))
		"burn":
			return _to_stream(_mix([_noise(rng, 0.45, 0.8, 0.08),
				_tone(180.0, 70.0, 0.4, 0.5)]))
		"poison":
			return _to_stream(_seq([[440.0, 0.09], [392.0, 0.09],
				[349.23, 0.09], [293.66, 0.22]], "tri", 0.55))
		"stun":
			return _to_stream(_mix([_tone(880.0, 660.0, 0.16, 0.45, "square"),
				_delay(_tone(880.0, 660.0, 0.16, 0.4, "square"), 0.18),
				_delay(_tone(880.0, 590.0, 0.24, 0.4, "square"), 0.36)]))
		"summon":
			return _to_stream(_mix([
				_tone(600.0, 1800.0, 0.7, 0.4), _tone(900.0, 2400.0, 0.7, 0.25),
				_delay(_tone(1567.98, 1567.98, 0.5, 0.5), 0.65)]))
		"levelup":
			return _to_stream(_seq([[523.25, 0.11], [659.25, 0.11],
				[783.99, 0.11], [1046.5, 0.16], [1318.5, 0.42]], "square", 0.5))
		"victory":
			return _to_stream(_seq([[523.25, 0.16], [659.25, 0.16],
				[783.99, 0.16], [1046.5, 0.45]], "square", 0.5))
		"defeat":
			return _to_stream(_seq([[392.0, 0.25], [329.63, 0.25],
				[261.63, 0.6]], "tri", 0.6))
		_:
			# special_<elemento> / ultimate_<elemento>: arpejo da escala do
			# elemento + camada de ruido propria (fallback sem heroi).
			for element in ELEMENTS:
				if key == "special_" + element:
					return _element_skill(element, false, rng)
				if key == "ultimate_" + element:
					return _element_skill(element, true, rng)
			return null


static func _element_skill(element: String, big: bool,
		rng: RandomNumberGenerator) -> AudioStreamWAV:
	var root: int = int(_ELEMENT_ROOT[element])
	var scale: Array = _ELEMENT_SCALE[element]
	var notes: Array = []
	var count: int = 6 if big else 4
	for i in count:
		notes.append(root + int(scale[i % scale.size()]) + (12 if big and i >= 4 else 0))
	var step: float = 0.11 if big else 0.09
	var layers: Array = [_note_seq(notes, step, "square", 0.42),
		_element_layer(element, step * count, rng)]
	if big:
		layers.append(_delay(_mix([_noise(rng, 0.7, 1.0, 0.1),
			_tone(90.0, 35.0, 0.8, 1.1)]), step * count))
	return _to_stream(_mix(layers))


## Camada de ruido/gliss que da o "material" de cada elemento.
static func _element_layer(element: String, dur: float,
		rng: RandomNumberGenerator) -> PackedFloat32Array:
	match element:
		"fogo":
			return _noise(rng, dur + 0.15, 0.55, 0.1)
		"vento":
			return _mix([_noise(rng, dur, 0.4, 0.45),
				_tone(600.0, 1800.0, dur, 0.2, "tri")])
		"terra":
			return _mix([_tone(110.0, 42.0, dur + 0.1, 0.9, "square"),
				_noise(rng, dur, 0.45, 0.07)])
		_:  # agua
			return _mix([_tone(1200.0, 500.0, dur, 0.32),
				_noise(rng, dur, 0.3, 0.25)])


# ------------------------------------------------- identidade por personagem
## Hash FNV-1a estavel (nao depende de versao do motor).
static func _fnv1a(text: String) -> int:
	var h: int = 2166136261
	for i in text.length():
		h = (h ^ text.unicode_at(i)) * 16777619 & 0xFFFFFFFF
	return h


static func _resolve_element(hero_id: String, element: String) -> String:
	if ELEMENTS.has(element):
		return element
	return String(ELEMENTS[_fnv1a(hero_id) % ELEMENTS.size()])


## Descricao deterministica do motivo do heroi (mesma entrada = mesmo som,
## em qualquer aparelho/versao). A UI pode logar/mostrar; o teste usa para
## provar que herois diferentes tem motivos diferentes.
static func hero_motif_info(hero_id: String, element: String = "") -> Dictionary:
	var elem: String = _resolve_element(hero_id, element)
	var rng := RandomNumberGenerator.new()
	rng.seed = _fnv1a(hero_id + "|" + elem)
	var root: int = int(_ELEMENT_ROOT[elem]) + [-2, 0, 2, 3, 5][rng.randi_range(0, 4)]
	var scale: Array = _ELEMENT_SCALE[elem]
	var wave: String = String(_WAVES[rng.randi_range(0, _WAVES.size() - 1)])
	# Motivo de 4 notas: sobe, responde, resolve — graus sorteados da escala.
	var degrees: Array = [rng.randi_range(1, 3), rng.randi_range(2, 5),
		rng.randi_range(0, 3), rng.randi_range(3, 5)]
	var notes: Array = []
	for d in degrees:
		notes.append(root + int(scale[int(d)]))
	var rhythm: int = rng.randi_range(0, 2)
	var step: float = [0.085, 0.11, 0.14][rhythm]
	return {"hero_id": hero_id, "element": elem, "root_midi": root,
		"wave": wave, "notes": notes, "step": step, "rhythm": rhythm}


## Som proprio do heroi para "basic" | "special" | "ultimate".
## Passe o elemento real (GameData.element_of); vazio = derivado do id.
## Cache por hero_id+kind+elemento: gerar uma vez, reusar sempre.
static func make_hero_skill(hero_id: String, kind: String = "special",
		element: String = "") -> AudioStreamWAV:
	var elem: String = _resolve_element(hero_id, element)
	var cache_key: String = hero_id + "|" + kind + "|" + elem
	if _hero_cache.has(cache_key):
		return _hero_cache[cache_key]
	var info: Dictionary = hero_motif_info(hero_id, elem)
	var rng := RandomNumberGenerator.new()
	rng.seed = _fnv1a(cache_key)
	var notes: Array = (info["notes"] as Array).duplicate()
	var wave: String = String(info["wave"])
	var step: float = float(info["step"])
	var stream: AudioStreamWAV
	match kind:
		"basic":
			# Golpe curto: 2 primeiras notas do motivo + material do elemento.
			stream = _to_stream(_mix([
				_note_seq([notes[0], notes[1]], step * 0.8, wave, 0.5),
				_element_layer(elem, step * 1.6, rng)]))
		"ultimate":
			# Cinematografica: riser, motivo inteiro uma oitava acima com
			# final sustentado, explosao do elemento por baixo.
			var ult_notes: Array = []
			for n in notes:
				ult_notes.append(int(n) + 12)
			ult_notes.append(int(notes[3]) + 24)
			var motif_at: float = 0.38
			stream = _to_stream(_mix([
				_tone(_midi(int(info["root_midi"])), _midi(int(info["root_midi"]) + 24),
					motif_at, 0.45, "saw"),
				_delay(_note_seq(ult_notes, step, wave, 0.5), motif_at),
				_delay(_note_seq(ult_notes, step, "tri", 0.3), motif_at),
				_delay(_element_layer(elem, step * 5.0 + 0.3, rng), motif_at),
				_delay(_mix([_noise(rng, 0.8, 1.0, 0.09),
					_tone(95.0, 32.0, 0.9, 1.1)]), motif_at + step * 4.0)]))
		_:  # special
			stream = _to_stream(_mix([
				_note_seq(notes, step, wave, 0.5),
				_delay(_element_layer(elem, step * 4.0, rng), step * 0.5),
				_delay(_tone(_midi(int(notes[3]) + 12), _midi(int(notes[3]) + 12),
					0.25, 0.25, "tri"), step * 4.0)]))
	_hero_cache[cache_key] = stream
	return stream


# -------------------------------------------------------------------- música
## Todas as trilhas (caro: ~0.5s cada em desktop). Prefira make_track()
## sob demanda; make_music existe para warmup/teste.
static func make_music() -> Dictionary:
	var out: Dictionary = {}
	for track in TRACK_KEYS:
		out[track] = make_track(String(track))
	return out


## Uma trilha por vez, com cache. "hub" e alias de "menu" (v1.5).
## Loops: menu/select/explore/battle/boss. Stingers sem loop: victory/defeat.
static func make_track(track: String) -> AudioStreamWAV:
	var key: String = "menu" if track == "hub" else track
	if _track_cache.has(key):
		return _track_cache[key]
	var stream: AudioStreamWAV
	match key:
		"select":
			stream = _track_select()
		"explore":
			stream = _track_explore()
		"battle":
			stream = _track_battle()
		"boss":
			stream = _track_boss()
		"victory":
			stream = _stinger_victory()
		"defeat":
			stream = _stinger_defeat()
		_:
			stream = _track_menu()
	_track_cache[key] = stream
	return stream


static func _midi(note: int) -> float:
	return 440.0 * pow(2.0, float(note - 69) / 12.0)


## Soma uma nota no buffer com wrap (loop sem clique).
static func _add_note(buf: PackedFloat32Array, start: float, dur: float,
		freq: float, vol: float, shape: String = "sine") -> void:
	# Loop dedicado por forma de onda (sem branch por amostra): gerar uma
	# trilha inteira em GDScript precisa ser o mais barato possivel.
	var n: int = buf.size()
	var start_i: int = int(start * SR)
	var count: int = int(dur * SR)
	var phase: float = 0.0
	var step: float = TAU * freq / SR
	var inv_count: float = 1.0 / float(count)
	var attack: float = 1.0 / (SR * 0.012)
	for i in count:
		phase += step
		var v: float = sin(phase)
		if shape == "tri":
			var frac: float = phase / TAU
			v = 2.0 * absf(2.0 * (frac - floorf(frac)) - 1.0) - 1.0
		elif shape == "square":
			v = 0.55 * (1.0 if v >= 0.0 else -1.0) + 0.45 * v
		elif shape == "pulse":
			var frac2: float = phase / TAU
			v = 0.7 * (1.0 if frac2 - floorf(frac2) < 0.25 else -0.35) + 0.3 * v
		elif shape == "saw_soft":
			var frac3: float = phase / TAU
			v = 0.55 * (2.0 * (frac3 - floorf(frac3)) - 1.0) + 0.45 * v
		var decay: float = 1.0 - float(i) * inv_count
		var env: float = minf(1.0, float(i) * attack) * decay * (0.55 + 0.45 * decay)
		buf[(start_i + i) % n] += v * env * vol


static func _add_noise_hit(buf: PackedFloat32Array, start: float, dur: float,
		vol: float, smooth: float, rng: RandomNumberGenerator) -> void:
	var n: int = buf.size()
	var start_i: int = int(start * SR)
	var count: int = int(dur * SR)
	var last: float = 0.0
	for i in count:
		last = last * (1.0 - smooth) + rng.randf_range(-1.0, 1.0) * smooth
		var decay: float = 1.0 - float(i) / float(count)
		var env: float = decay * decay
		buf[(start_i + i) % n] += last * env * vol * 2.0


static func _to_loop_stream(buf: PackedFloat32Array, peak_target: float) -> AudioStreamWAV:
	var stream: AudioStreamWAV = _to_stream_peak(buf, peak_target)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = buf.size()
	return stream


static func _track_menu() -> AudioStreamWAV:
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


static func _track_select() -> AudioStreamWAV:
	# C - G - Am - F, 112 bpm: tela de selecao/cartas, lead square animado
	# estilo 16-bit, baixo em colcheias e chimbal no contratempo.
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var beat: float = 60.0 / 112.0
	var bar: float = beat * 4.0
	var buf := PackedFloat32Array()
	buf.resize(int(SR * bar * 4.0))
	var roots: Array = [48, 43, 45, 41]
	var lead_base: Array = [72, 71, 69, 65]
	var lead_pattern: Array = [0, 4, 7, 12, 7, 4, 7, 4]
	for b in 4:
		for step_i in 8:
			_add_note(buf, bar * b + beat * 0.5 * step_i, beat * 0.45,
				_midi(int(roots[b]) + (7 if step_i % 4 == 3 else 0)), 0.16, "pulse")
			_add_note(buf, bar * b + beat * 0.5 * step_i, beat * 0.5,
				_midi(int(lead_base[b]) + int(lead_pattern[step_i])), 0.085, "square")
			_add_noise_hit(buf, bar * b + beat * (0.5 * step_i + 0.25), 0.04,
				0.05, 0.85, rng)
		_add_note(buf, bar * b, 0.14, 70.0, 0.32)
		_add_note(buf, bar * b + beat * 2.0, 0.14, 70.0, 0.32)
	return _to_loop_stream(buf, 0.44)


static func _track_explore() -> AudioStreamWAV:
	# Am(add9) - Fmaj7 - Cmaj7 - G, 84 bpm: exploracao calma, pad tri,
	# melodia esparsa e baixo redondo. Sem percussao.
	var beat: float = 60.0 / 84.0
	var bar: float = beat * 4.0
	var buf := PackedFloat32Array()
	buf.resize(int(SR * bar * 4.0))
	var chords: Array = [[57, 60, 71], [53, 57, 64], [48, 55, 59], [55, 59, 62]]
	var roots: Array = [45, 41, 48, 43]
	var melody: Array = [[0.0, 76], [2.5, 72], [4.0, 77], [6.5, 76],
		[8.0, 79], [10.5, 76], [12.0, 74], [14.0, 71]]
	for b in 4:
		for note in chords[b]:
			_add_note(buf, bar * b, bar * 1.02, _midi(int(note)), 0.09, "tri")
		_add_note(buf, bar * b, beat * 3.8, _midi(int(roots[b])), 0.16)
	for entry in melody:
		_add_note(buf, beat * float(entry[0]), beat * 1.6,
			_midi(int(entry[1])), 0.1, "tri")
	return _to_loop_stream(buf, 0.4)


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


static func _stinger_victory() -> AudioStreamWAV:
	# Fanfarra chiptune ~1.7s, sem loop (toca uma vez sobre a tela de vitoria).
	return _to_stream(_mix([
		_seq([[523.25, 0.14], [523.25, 0.14], [523.25, 0.14], [659.25, 0.3],
			[783.99, 0.14], [1046.5, 0.7]], "square", 0.42),
		_seq([[261.63, 0.14], [261.63, 0.14], [261.63, 0.14], [329.63, 0.3],
			[392.0, 0.14], [523.25, 0.7]], "tri", 0.4),
		_delay(_tone(2093.0, 2093.0, 0.6, 0.18, "tri"), 1.0)]))


static func _stinger_defeat() -> AudioStreamWAV:
	# Descida menor ~1.9s, sem loop.
	return _to_stream(_mix([
		_seq([[440.0, 0.3], [415.3, 0.3], [392.0, 0.3], [349.23, 0.9]],
			"tri", 0.55),
		_seq([[220.0, 0.3], [207.65, 0.3], [196.0, 0.3], [174.61, 0.9]],
			"sine", 0.5)]))


# ------------------------------------------------------------ primitivas DSP
static func _tone(freq0: float, freq1: float, dur: float, vol: float = 1.0,
		shape: String = "sine") -> PackedFloat32Array:
	# Um loop por forma de onda (dispatch fora do loop): e o caminho quente
	# de todo SFX/motivo de heroi gerado sob demanda.
	var n: int = int(SR * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var inv_n: float = 1.0 / float(n)
	var attack: float = 1.0 / (SR * 0.01)
	var phase: float = 0.0
	match shape:
		"square":
			for i in n:
				phase += TAU * (freq0 + (freq1 - freq0) * float(i) * inv_n) / SR
				var sv: float = sin(phase)
				var v: float = 0.6 * (1.0 if sv >= 0.0 else -1.0) + 0.4 * sv
				var decay: float = 1.0 - float(i) * inv_n
				out[i] = v * minf(1.0, float(i) * attack) * decay * sqrt(decay) * vol
		"pulse":
			for i in n:
				phase += TAU * (freq0 + (freq1 - freq0) * float(i) * inv_n) / SR
				var frac: float = phase / TAU
				var v: float = 0.7 * (1.0 if frac - floorf(frac) < 0.25 else -0.35) + 0.3 * sin(phase)
				var decay: float = 1.0 - float(i) * inv_n
				out[i] = v * minf(1.0, float(i) * attack) * decay * sqrt(decay) * vol
		"tri":
			for i in n:
				phase += TAU * (freq0 + (freq1 - freq0) * float(i) * inv_n) / SR
				var frac: float = phase / TAU
				var v: float = 2.0 * absf(2.0 * (frac - floorf(frac)) - 1.0) - 1.0
				var decay: float = 1.0 - float(i) * inv_n
				out[i] = v * minf(1.0, float(i) * attack) * decay * sqrt(decay) * vol
		"saw":
			for i in n:
				phase += TAU * (freq0 + (freq1 - freq0) * float(i) * inv_n) / SR
				var frac: float = phase / TAU
				var v: float = 2.0 * (frac - floorf(frac)) - 1.0
				var decay: float = 1.0 - float(i) * inv_n
				out[i] = v * minf(1.0, float(i) * attack) * decay * sqrt(decay) * vol
		_:
			for i in n:
				phase += TAU * (freq0 + (freq1 - freq0) * float(i) * inv_n) / SR
				var v: float = sin(phase)
				var decay: float = 1.0 - float(i) * inv_n
				out[i] = v * minf(1.0, float(i) * attack) * decay * sqrt(decay) * vol
	return out


static func _noise(rng: RandomNumberGenerator, dur: float, vol: float = 1.0,
		smooth: float = 0.2) -> PackedFloat32Array:
	var n: int = int(SR * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var last: float = 0.0
	for i in n:
		last = last * (1.0 - smooth) + rng.randf_range(-1.0, 1.0) * smooth
		var decay: float = 1.0 - float(i) / float(n)
		var env: float = minf(1.0, float(i) / (SR * 0.005)) * decay * decay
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


## Sequencia de [freq, dur] coladas (stingers e jingles de interface).
static func _seq(notes: Array, shape: String = "sine",
		vol: float = 0.8) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for note in notes:
		out.append_array(_tone(float(note[0]), float(note[0]), float(note[1]),
			vol, shape))
	return out


## Motivo de notas MIDI com leve sobreposicao (legato chiptune).
static func _note_seq(notes_midi: Array, step: float, shape: String,
		vol: float) -> PackedFloat32Array:
	var total: float = step * float(notes_midi.size()) + 0.3
	var out := PackedFloat32Array()
	out.resize(int(SR * total))
	for i in notes_midi.size():
		var note: PackedFloat32Array = _tone(_midi(int(notes_midi[i])),
			_midi(int(notes_midi[i])), step * 1.9, vol, shape)
		var offset: int = int(SR * step * float(i))
		for j in note.size():
			if offset + j < out.size():
				out[offset + j] += note[j]
	return out


static func _to_stream(samples: PackedFloat32Array) -> AudioStreamWAV:
	return _to_stream_peak(samples, 0.85)


static func _to_stream_peak(samples: PackedFloat32Array,
		peak_target: float) -> AudioStreamWAV:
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
