extends RefCounted
## Sistema de audio 16-bit/chiptune 100% procedural (v1.9, expansao).
## v1.9: loudness por categoria (pico + RMS alvo, nao so pico: interface
## nao grita acima da ultimate), motivos autorais dos 8 herois novos,
## impactos por peso/elemento, pack de expansao (combo, fraqueza, tiers
## de invocacao, torre/raid/loja) e trilhas com RMS consistente.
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
	# impactos por peso e por elemento (v1.9): o main escolhe pelo dano,
	# critico, fraqueza e tamanho do alvo (ver NOTAS-AUDIO.md)
	"impact_leve", "impact_medio", "impact_pesado",
	"impact_fogo", "impact_vento", "impact_terra", "impact_agua",
	# expansao v1.9: mecanicas e conteudo novos
	"combo_10", "combo_20", "combo_30", "fraqueza", "resistencia",
	"parry", "contra_ataque", "escudo_hit", "escudo_quebra",
	"cura_area", "buff_area", "dash", "teleporte", "portal_abrir",
	"carta_virar", "invocacao_raro", "invocacao_mitico",
	"invocacao_lendario", "fanfarra_lendaria",
	"moeda", "cristal", "compra", "bau_abrir", "forja", "evoluir",
	"torre_andar", "sino_chefao", "raid_alerta", "morte", "reviver",
]

const TRACK_KEYS: Array = [
	"menu", "select", "explore", "battle", "boss", "victory", "defeat",
	# expansao v1.9 (loops): Torre infinita, raid cooperativa e loja/forja
	"torre", "raid", "loja",
]

## Pack de expansao para preload em fila (1 sintese por quadro no main).
const EXPANSION_SFX_KEYS: Array = [
	"impact_leve", "impact_medio", "impact_pesado", "impact_fogo",
	"impact_vento", "impact_terra", "impact_agua", "combo_10", "combo_20",
	"combo_30", "fraqueza", "resistencia", "parry", "contra_ataque",
	"escudo_hit", "escudo_quebra", "cura_area", "buff_area", "dash",
	"teleporte", "portal_abrir", "carta_virar", "invocacao_raro",
	"invocacao_mitico", "invocacao_lendario", "fanfarra_lendaria",
	"moeda", "cristal", "compra", "bau_abrir", "forja", "evoluir",
	"torre_andar", "sino_chefao", "raid_alerta", "morte", "reviver",
]

## Motivos AUTORAIS dos 8 herois da v1.8 (nada de hash generico): notas,
## ritmo, timbre e textura pensados pela fantasia de cada um. O motivo de
## 4 notas assina basic/especial; ult_notes assina a ultimate.
const _AUTHORED_MOTIFS: Dictionary = {
	# Sol do meio-dia: quintas majestosas e lentas, brilho solar por cima.
	"hero_escanoro": {"root": 57, "wave": "square", "step": 0.16,
		"notes": [57, 64, 69, 76], "rhythm": [1.4, 0.8, 1.0, 1.8],
		"texture": "solar", "ult_notes": [57, 64, 69, 76, 81],
		"riser_down": false},
	# Vingador eletrico: corte descendente rapido que resolve agudo.
	"hero_sasuken": {"root": 72, "wave": "saw", "step": 0.075,
		"notes": [84, 79, 76, 88], "rhythm": [0.6, 0.6, 0.6, 1.6],
		"texture": "eletrica", "ult_notes": [88, 84, 79, 76, 91],
		"riser_down": false},
	# Pecado da ira: menor com tritono, sub grave rosnando por baixo.
	"hero_meliodo": {"root": 62, "wave": "tri", "step": 0.11,
		"notes": [62, 65, 61, 69], "rhythm": [1.0, 0.6, 1.4, 1.0],
		"texture": "demonio", "ult_notes": [61, 62, 65, 69, 74],
		"riser_down": false},
	# Ilusao perfeita: palindromo hipnotico com eco e coro desafinado.
	"hero_aizeno": {"root": 72, "wave": "pulse", "step": 0.13,
		"notes": [72, 76, 79, 76], "rhythm": [1.0, 1.0, 1.0, 1.6],
		"texture": "ilusao", "ult_notes": [72, 76, 79, 84, 79],
		"riser_down": false},
	# Punho de fogo: socos repetidos na mesma nota, depois explode p/ cima.
	"hero_acer": {"root": 65, "wave": "square", "step": 0.09,
		"notes": [65, 65, 72, 77], "rhythm": [0.7, 0.7, 1.0, 1.5],
		"texture": "chama", "ult_notes": [65, 72, 77, 84, 89],
		"riser_down": false},
	# Rainha das espadas: danca ascendente com laminas metalicas.
	"hero_erzana": {"root": 76, "wave": "tri", "step": 0.095,
		"notes": [76, 79, 83, 88], "rhythm": [0.8, 0.8, 0.8, 1.4],
		"texture": "laminas", "ult_notes": [88, 83, 79, 83, 91],
		"riser_down": false},
	# Assassino eletrico: zigzag agudo rapidissimo, quase um relampago.
	"hero_killuo": {"root": 79, "wave": "pulse", "step": 0.065,
		"notes": [83, 79, 86, 91], "rhythm": [0.55, 0.55, 0.55, 1.3],
		"texture": "eletrica_aguda", "ult_notes": [91, 86, 93, 98, 103],
		"riser_down": false},
	# Anti-magia: grave, seco, tritono sem brilho; a ultimate DESCE.
	"hero_astaro": {"root": 50, "wave": "saw", "step": 0.14,
		"notes": [50, 50, 56, 50], "rhythm": [1.2, 0.7, 1.2, 1.8],
		"texture": "antimagia", "ult_notes": [62, 56, 50, 45, 38],
		"riser_down": true},
}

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
	if EXPANSION_SFX_KEYS.has(key):
		return _finish_sfx(key, _build_expansion_sfx(key, rng))
	match key:
		# ---------------------------------------------------------- interface
		"nav":
			return _finish_sfx(key, _tone(660.0, 880.0, 0.05, 0.35, "square"))
		"click":
			return _finish_sfx(key, _tone(740.0, 980.0, 0.07, 0.5))
		"select":
			return _finish_sfx(key, _seq([[880.0, 0.06], [1318.5, 0.1]], "square", 0.4))
		"confirm":
			return _finish_sfx(key, _mix([
				_seq([[523.25, 0.08], [659.25, 0.08], [783.99, 0.08],
					[1046.5, 0.22]], "square", 0.42),
				_seq([[261.63, 0.08], [329.63, 0.08], [392.0, 0.08],
					[523.25, 0.22]], "tri", 0.35)]))
		"cancel":
			return _finish_sfx(key, _seq([[659.25, 0.09], [440.0, 0.16]], "square", 0.4))
		"error":
			return _finish_sfx(key, _mix([_tone(165.0, 147.0, 0.22, 0.55, "square"),
				_delay(_tone(165.0, 147.0, 0.22, 0.45, "square"), 0.13)]))
		"card":
			return _finish_sfx(key, _mix([_noise(rng, 0.16, 0.5, 0.35),
				_delay(_tone(1567.98, 2093.0, 0.18, 0.4, "tri"), 0.1)]))
		"reward":
			return _finish_sfx(key, _seq([[1318.5, 0.09], [1760.0, 0.2]], "tri", 0.55))
		"turn":
			return _finish_sfx(key, _seq([[783.99, 0.09], [1046.5, 0.16]], "tri", 0.45))
		# ------------------------------------------------------------- combate
		"basic":
			return _finish_sfx(key, _mix([_noise(rng, 0.14, 0.7, 0.3),
				_tone(320.0, 90.0, 0.16, 0.8, "tri")]))
		"basic_fogo":
			return _finish_sfx(key, _mix([_noise(rng, 0.28, 0.85, 0.12),
				_tone(520.0, 110.0, 0.26, 0.6, "saw")]))
		"basic_vento":
			return _finish_sfx(key, _mix([_noise(rng, 0.22, 0.55, 0.45),
				_tone(500.0, 1500.0, 0.2, 0.35, "tri")]))
		"basic_terra":
			return _finish_sfx(key, _mix([_tone(130.0, 48.0, 0.3, 1.0, "square"),
				_noise(rng, 0.2, 0.7, 0.08)]))
		"basic_agua":
			return _finish_sfx(key, _mix([_tone(900.0, 420.0, 0.22, 0.5),
				_delay(_tone(660.0, 990.0, 0.16, 0.35), 0.1),
				_noise(rng, 0.24, 0.35, 0.25)]))
		"impact":
			return _finish_sfx(key, _mix([_noise(rng, 0.18, 0.9, 0.35),
				_tone(160.0, 55.0, 0.22, 1.0)]))
		"crit":
			return _finish_sfx(key, _mix([_noise(rng, 0.22, 1.0, 0.4),
				_tone(1567.98, 2093.0, 0.22, 0.55), _tone(140.0, 50.0, 0.28, 1.0)]))
		"explosion":
			return _finish_sfx(key, _mix([_noise(rng, 0.8, 1.0, 0.06),
				_tone(110.0, 30.0, 0.85, 1.1),
				_delay(_noise(rng, 0.5, 0.6, 0.15), 0.08)]))
		"hurt":
			return _finish_sfx(key, _mix([_tone(330.0, 140.0, 0.18, 0.6, "square"),
				_noise(rng, 0.12, 0.5, 0.3)]))
		"dodge":
			return _finish_sfx(key, _mix([_noise(rng, 0.16, 0.45, 0.5),
				_tone(900.0, 1700.0, 0.14, 0.25, "tri")]))
		"defend":
			return _finish_sfx(key, _mix([_tone(220.0, 180.0, 0.2, 0.7, "square"),
				_noise(rng, 0.12, 0.25, 0.5)]))
		"break":
			return _finish_sfx(key, _mix([_noise(rng, 0.3, 0.8, 0.7),
				_tone(2093.0, 1567.98, 0.3, 0.45, "tri"),
				_delay(_tone(2637.0, 2093.0, 0.22, 0.3, "tri"), 0.07)]))
		"charge":
			return _finish_sfx(key, _mix([_tone(220.0, 1320.0, 0.55, 0.4, "saw"),
				_tone(440.0, 1760.0, 0.55, 0.22, "square")]))
		# ------------------------------------------- especial / ultimate base
		"special":
			return _finish_sfx(key, _mix([
				_tone(300.0, 1400.0, 0.35, 0.55, "saw"), _noise(rng, 0.4, 0.35, 0.15),
				_delay(_mix([_noise(rng, 0.25, 0.8, 0.3),
					_tone(200.0, 60.0, 0.3, 0.9)]), 0.32)]))
		"ultimate":
			return _finish_sfx(key, _mix([
				_tone(120.0, 900.0, 0.6, 0.6, "saw"), _noise(rng, 0.7, 0.3, 0.08),
				_delay(_mix([_noise(rng, 0.7, 1.0, 0.12),
					_tone(90.0, 35.0, 0.8, 1.1)]), 0.55)]))
		# ------------------------------------------------- suporte / resultado
		"heal":
			return _finish_sfx(key, _seq([[659.25, 0.12], [783.99, 0.12],
				[1046.5, 0.28]], "tri", 0.6))
		"buff":
			return _finish_sfx(key, _mix([
				_seq([[523.25, 0.09], [659.25, 0.09], [783.99, 0.09],
					[1046.5, 0.3]], "square", 0.38),
				_delay(_tone(2093.0, 2093.0, 0.3, 0.2, "tri"), 0.27)]))
		"debuff":
			return _finish_sfx(key, _mix([
				_seq([[783.99, 0.11], [622.25, 0.11], [466.16, 0.11],
					[349.23, 0.3]], "saw", 0.32),
				_tone(392.0, 174.61, 0.55, 0.3, "tri")]))
		"shield":
			return _finish_sfx(key, _mix([_tone(1174.66, 1174.66, 0.35, 0.5),
				_tone(1760.0, 1760.0, 0.28, 0.3), _noise(rng, 0.08, 0.2, 0.6)]))
		"burn":
			return _finish_sfx(key, _mix([_noise(rng, 0.45, 0.8, 0.08),
				_tone(180.0, 70.0, 0.4, 0.5)]))
		"poison":
			return _finish_sfx(key, _seq([[440.0, 0.09], [392.0, 0.09],
				[349.23, 0.09], [293.66, 0.22]], "tri", 0.55))
		"stun":
			return _finish_sfx(key, _mix([_tone(880.0, 660.0, 0.16, 0.45, "square"),
				_delay(_tone(880.0, 660.0, 0.16, 0.4, "square"), 0.18),
				_delay(_tone(880.0, 590.0, 0.24, 0.4, "square"), 0.36)]))
		"summon":
			return _finish_sfx(key, _mix([
				_tone(600.0, 1800.0, 0.7, 0.4), _tone(900.0, 2400.0, 0.7, 0.25),
				_delay(_tone(1567.98, 1567.98, 0.5, 0.5), 0.65)]))
		"levelup":
			return _finish_sfx(key, _seq([[523.25, 0.11], [659.25, 0.11],
				[783.99, 0.11], [1046.5, 0.16], [1318.5, 0.42]], "square", 0.5))
		"victory":
			return _finish_sfx(key, _seq([[523.25, 0.16], [659.25, 0.16],
				[783.99, 0.16], [1046.5, 0.45]], "square", 0.5))
		"defeat":
			return _finish_sfx(key, _seq([[392.0, 0.25], [329.63, 0.25],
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
	return _finish_sfx("ultimate" if big else "special", _mix(layers))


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
	if _AUTHORED_MOTIFS.has(hero_id):
		var authored: Dictionary = _AUTHORED_MOTIFS[hero_id]
		return {"hero_id": hero_id, "element": elem,
			"root_midi": int(authored["root"]),
			"wave": String(authored["wave"]),
			"notes": (authored["notes"] as Array).duplicate(),
			"step": float(authored["step"]), "rhythm": -1,
			"rhythm_pattern": (authored["rhythm"] as Array).duplicate(),
			"texture": String(authored["texture"]), "authored": true,
			"ult_notes": (authored["ult_notes"] as Array).duplicate(),
			"riser_down": bool(authored["riser_down"])}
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
		"wave": wave, "notes": notes, "step": step, "rhythm": rhythm,
		"rhythm_pattern": [1.0, 1.0, 1.0, 1.0], "texture": "",
		"authored": false, "ult_notes": [], "riser_down": false}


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
	var pattern: Array = info["rhythm_pattern"]
	var texture: String = String(info["texture"])
	var motif_dur: float = 0.0
	for mult in pattern:
		motif_dur += step * float(mult)
	var stream: AudioStreamWAV
	match kind:
		"basic":
			# Golpe curto: 2 primeiras notas do motivo (com o ritmo autoral)
			# + material do elemento + textura do personagem.
			var basic_dur: float = step * (float(pattern[0]) + float(pattern[1]))
			stream = _finish_sfx(kind, _mix([
				_note_seq_rhythm([notes[0], notes[1]], step,
					[pattern[0], pattern[1]], wave, 0.5),
				_element_layer(elem, basic_dur + 0.08, rng),
				_texture_layer(texture, basic_dur + 0.1, rng, notes, step,
					pattern)]))
		"ultimate":
			# Cinematografica assinada: riser (sobe, ou DESCE no anti-magia),
			# motivo de ultimate autoral (ou motivo +12/+24 no fallback),
			# textura, elemento e impacto final sincronizado na ultima nota.
			var ult_notes: Array = (info["ult_notes"] as Array).duplicate()
			if ult_notes.is_empty():
				for n in notes:
					ult_notes.append(int(n) + 12)
				ult_notes.append(int(notes[3]) + 24)
			var ult_pattern: Array = []
			for i in ult_notes.size():
				ult_pattern.append(float(pattern[i % pattern.size()]))
			ult_pattern[ult_pattern.size() - 1] = 2.2
			var ult_dur: float = 0.0
			for mult in ult_pattern:
				ult_dur += step * float(mult)
			var motif_at: float = 0.38
			var root_freq: float = _midi(int(info["root_midi"]))
			var riser: PackedFloat32Array
			if bool(info["riser_down"]):
				riser = _tone(root_freq * 4.0, root_freq, motif_at, 0.5, "saw")
			elif texture == "solar":
				# Sol nascendo: swell lento com vibrato, sem pressa.
				riser = _mix([_tone_vibrato(root_freq * 2.0, motif_at + 0.2,
					0.4, "tri", 5.0, 0.01),
					_noise_swell(rng, motif_at + 0.25, 0.35, 0.12)])
			elif texture.begins_with("eletrica"):
				riser = _mix([_tone(root_freq * 2.0, root_freq * 6.0,
					motif_at, 0.35, "saw"),
					_crackle(rng, motif_at, 0.5, 90.0)])
			else:
				riser = _tone(root_freq, root_freq * 4.0, motif_at, 0.45, "saw")
			var last_at: float = motif_at + ult_dur - step * 2.2
			stream = _finish_sfx(kind, _mix([
				riser,
				_delay(_note_seq_rhythm(ult_notes, step, ult_pattern, wave,
					0.52), motif_at),
				_delay(_note_seq_rhythm(ult_notes, step, ult_pattern, "tri",
					0.28), motif_at),
				_delay(_texture_layer(texture, ult_dur + 0.35, rng,
					ult_notes, step, ult_pattern), motif_at),
				_delay(_element_layer(elem, ult_dur + 0.2, rng), motif_at),
				_delay(_mix([_noise(rng, 0.8, 1.0, 0.09),
					_tone(95.0, 32.0, 0.9, 1.1)]), last_at)]))
		_:  # special
			var special_layers: Array = [
				_note_seq_rhythm(notes, step, pattern, wave, 0.5),
				_delay(_element_layer(elem, motif_dur, rng), step * 0.5),
				_texture_layer(texture, motif_dur + 0.25, rng, notes, step,
					pattern),
				_delay(_tone(_midi(int(notes[3]) + 12),
					_midi(int(notes[3]) + 12), 0.25, 0.22, "tri"), motif_dur)]
			if texture == "ilusao":
				# Eco hipnotico: o motivo inteiro se repete sumindo.
				special_layers.append(_delay(_note_seq_rhythm(notes, step,
					pattern, wave, 0.2), motif_dur * 0.55))
			stream = _finish_sfx(kind, _mix(special_layers))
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
		"torre":
			stream = _track_torre()
		"raid":
			stream = _track_raid()
		"loja":
			stream = _track_loja()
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
		last = last * (1.0 - smooth) + (rng.randf() * 2.0 - 1.0) * smooth
		var decay: float = 1.0 - float(i) / float(count)
		var env: float = decay * decay
		buf[(start_i + i) % n] += last * env * vol * 2.0


## Loop com loudness consistente: RMS alvo (dBFS) com teto de pico 0.62.
## Sem fade nas bordas (fade em loop = buraco/clique); o wrap das notas
## em _add_note/_add_noise_hit mantem a emenda continua e o DC e removido
## em _to_stream_peak_rms.
static func _to_loop_stream(buf: PackedFloat32Array, rms_db: float) -> AudioStreamWAV:
	# Micro-crossfade circular (256 amostras ~12 ms): a cauda se funde
	# no inicio e a emenda do loop nao clica nem com transiente no bar 1.
	var width: int = mini(256, buf.size() / 4)
	var head: PackedFloat32Array = buf.slice(0, width)
	for i in width:
		var alpha: float = float(i) / float(width)
		buf[i] = head[i] * alpha + buf[buf.size() - width + i] * (1.0 - alpha)
	var stream: AudioStreamWAV = _to_stream_peak_rms(buf, 0.62, rms_db, true)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	# Loop termina antes da cauda ja fundida no inicio (crossfade acima).
	stream.loop_end = buf.size() - width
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
	return _to_loop_stream(buf, -21.5)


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
	return _to_loop_stream(buf, -21.0)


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
	return _to_loop_stream(buf, -21.5)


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
	return _to_loop_stream(buf, -20.5)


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
	return _to_loop_stream(buf, -20.5)


static func _track_torre() -> AudioStreamWAV:
	# Torre infinita, 140 bpm: ostinato que SOBE um tom a cada compasso
	# (Dm - Em - F#m - Gm), sensacao de andar cada vez mais alto/perigoso.
	# O loop volta ao Dm como a Torre volta a te desafiar.
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var beat: float = 60.0 / 140.0
	var bar: float = beat * 4.0
	var buf := PackedFloat32Array()
	buf.resize(int(SR * bar * 4.0))
	var roots: Array = [38, 40, 42, 43]
	for b in 4:
		for step_i in 16:
			var pattern: Array = [0, 0, 12, 0, 0, 10, 0, 12,
				0, 0, 12, 0, 15, 12, 10, 7]
			_add_note(buf, bar * b + beat * 0.25 * step_i, beat * 0.24,
				_midi(int(roots[b]) + int(pattern[step_i])), 0.19, "saw_soft")
		for step_i in 8:
			_add_note(buf, bar * b + beat * 0.5 * step_i, beat * 0.4,
				_midi(int(roots[b]) + 24 + [0, 3, 7, 10][step_i % 4]),
				0.06, "square")
		for beat_i in 4:
			_add_note(buf, bar * b + beat * beat_i, 0.14, 58.0, 0.5)
			if beat_i % 2 == 1:
				_add_noise_hit(buf, bar * b + beat * beat_i, 0.09, 0.14,
					0.5, rng)
		_add_note(buf, bar * b, bar * 0.98, _midi(int(roots[b]) + 36),
			0.045, "tri")
	return _to_loop_stream(buf, -20.5)


static func _track_raid() -> AudioStreamWAV:
	# Raid cooperativa, 152 bpm: quintas de "coro" square sobre tambor
	# tribal (bumbo sincopado), harmonia heroica Am - F - G - Am.
	var rng := RandomNumberGenerator.new()
	rng.seed = 47
	var beat: float = 60.0 / 152.0
	var bar: float = beat * 4.0
	var buf := PackedFloat32Array()
	buf.resize(int(SR * bar * 4.0))
	var roots: Array = [45, 41, 43, 45]
	var choir: Array = [69, 65, 67, 69]
	for b in 4:
		for step_i in 8:
			_add_note(buf, bar * b + beat * 0.5 * step_i, beat * 0.44,
				_midi(int(roots[b]) + (12 if step_i % 4 == 2 else 0)),
				0.22, "saw_soft")
		# Coro em quintas: nota longa + quinta acima, respiro no fim do bar.
		_add_note(buf, bar * b, beat * 2.8, _midi(int(choir[b])), 0.075,
			"square")
		_add_note(buf, bar * b, beat * 2.8, _midi(int(choir[b]) + 7),
			0.06, "square")
		_add_note(buf, bar * b + beat * 3.0, beat * 0.9,
			_midi(int(choir[b]) + 12), 0.07, "square")
		for hit in [0.0, 0.75, 1.5, 2.0, 2.75, 3.5]:
			_add_note(buf, bar * b + beat * float(hit), 0.15, 52.0, 0.55)
		for step_i in 16:
			_add_noise_hit(buf, bar * b + beat * 0.25 * step_i, 0.035,
				0.045, 0.85, rng)
	return _to_loop_stream(buf, -20.5)


static func _track_loja() -> AudioStreamWAV:
	# Loja/forja, 100 bpm: arpejo maior relaxado com brilho de moeda
	# (tri agudo esparso), sem percussao pesada. C - Am - F - G.
	var beat: float = 60.0 / 100.0
	var bar: float = beat * 4.0
	var buf := PackedFloat32Array()
	buf.resize(int(SR * bar * 4.0))
	var chords: Array = [[60, 64, 67], [57, 60, 64], [53, 57, 60],
		[55, 59, 62]]
	var roots: Array = [48, 45, 41, 43]
	for b in 4:
		for step_i in 8:
			var chord: Array = chords[b]
			_add_note(buf, bar * b + beat * 0.5 * step_i, beat * 0.52,
				_midi(int(chord[step_i % 3]) + (12 if step_i >= 6 else 0)),
				0.1, "tri")
		_add_note(buf, bar * b, beat * 1.8, _midi(int(roots[b])), 0.17)
		_add_note(buf, bar * b + beat * 2.0, beat * 1.8,
			_midi(int(roots[b]) + 7), 0.12)
		# Brilho de moeda no fim de cada compasso.
		_add_note(buf, bar * b + beat * 3.5, beat * 0.45,
			_midi(int(chords[b][2]) + 24), 0.05, "tri")
	return _to_loop_stream(buf, -21.5)


static func _stinger_victory() -> AudioStreamWAV:
	# Fanfarra chiptune ~1.7s, sem loop (toca uma vez sobre a tela de vitoria).
	return _to_stream_peak_rms(_mix([
		_seq([[523.25, 0.14], [523.25, 0.14], [523.25, 0.14], [659.25, 0.3],
			[783.99, 0.14], [1046.5, 0.7]], "square", 0.42),
		_seq([[261.63, 0.14], [261.63, 0.14], [261.63, 0.14], [329.63, 0.3],
			[392.0, 0.14], [523.25, 0.7]], "tri", 0.4),
		_delay(_tone(2093.0, 2093.0, 0.6, 0.18, "tri"), 1.0)]), 0.8, -16.5)


static func _stinger_defeat() -> AudioStreamWAV:
	# Descida menor ~1.9s, sem loop.
	return _to_stream_peak_rms(_mix([
		_seq([[440.0, 0.3], [415.3, 0.3], [392.0, 0.3], [349.23, 0.9]],
			"tri", 0.55),
		_seq([[220.0, 0.3], [207.65, 0.3], [196.0, 0.3], [174.61, 0.9]],
			"sine", 0.5)]), 0.75, -17.5)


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
				out[i] = v * minf(1.0, float(i) * attack) * decay * (0.45 + 0.55 * decay) * vol
		"pulse":
			for i in n:
				phase += TAU * (freq0 + (freq1 - freq0) * float(i) * inv_n) / SR
				var frac: float = phase / TAU
				var v: float = 0.7 * (1.0 if frac - floorf(frac) < 0.25 else -0.35) + 0.3 * sin(phase)
				var decay: float = 1.0 - float(i) * inv_n
				out[i] = v * minf(1.0, float(i) * attack) * decay * (0.45 + 0.55 * decay) * vol
		"tri":
			for i in n:
				phase += TAU * (freq0 + (freq1 - freq0) * float(i) * inv_n) / SR
				var frac: float = phase / TAU
				var v: float = 2.0 * absf(2.0 * (frac - floorf(frac)) - 1.0) - 1.0
				var decay: float = 1.0 - float(i) * inv_n
				out[i] = v * minf(1.0, float(i) * attack) * decay * (0.45 + 0.55 * decay) * vol
		"saw":
			for i in n:
				phase += TAU * (freq0 + (freq1 - freq0) * float(i) * inv_n) / SR
				var frac: float = phase / TAU
				var v: float = 2.0 * (frac - floorf(frac)) - 1.0
				var decay: float = 1.0 - float(i) * inv_n
				out[i] = v * minf(1.0, float(i) * attack) * decay * (0.45 + 0.55 * decay) * vol
		_:
			for i in n:
				phase += TAU * (freq0 + (freq1 - freq0) * float(i) * inv_n) / SR
				var v: float = sin(phase)
				var decay: float = 1.0 - float(i) * inv_n
				out[i] = v * minf(1.0, float(i) * attack) * decay * (0.45 + 0.55 * decay) * vol
	return out


static func _noise(rng: RandomNumberGenerator, dur: float, vol: float = 1.0,
		smooth: float = 0.2) -> PackedFloat32Array:
	var n: int = int(SR * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var last: float = 0.0
	for i in n:
		last = last * (1.0 - smooth) + (rng.randf() * 2.0 - 1.0) * smooth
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


## Loudness por categoria: [pico linear maximo, RMS alvo em dBFS].
## Antes (v1.8) tudo era normalizado so pelo pico 0.85: "nav" tinha RMS
## -8,1 dB e a ultimate de heroi -18,4 dB (interface 10 dB acima da
## cinematografica). Agora cada categoria tem lugar no mix; os volumes
## de chamada do main (-8 nav, -4 impacto, -2 basic...) foram levados
## em conta nestes alvos.
static func _loudness_targets(key: String) -> Array:
	match key:
		"nav", "click":
			return [0.35, -16.0]
		"select", "card", "turn", "carta_virar", "moeda":
			return [0.55, -16.5]
		"confirm", "cancel", "reward", "cristal", "compra":
			return [0.6, -15.5]
		"error":
			return [0.5, -16.0]
		"basic", "basic_fogo", "basic_vento", "basic_terra", "basic_agua":
			return [0.78, -16.5]
		"impact_leve", "fraqueza":
			return [0.72, -16.5]
		"impact", "impact_medio", "impact_fogo", "impact_vento", "impact_terra", "impact_agua", "break", "escudo_quebra":
			return [0.82, -15.5]
		"impact_pesado", "crit", "contra_ataque":
			return [0.85, -14.5]
		"explosion", "ultimate", "ultimate_fogo", "ultimate_vento", "ultimate_terra", "ultimate_agua", "fanfarra_lendaria":
			return [0.92, -15.0]
		"special", "special_fogo", "special_vento", "special_terra", "special_agua", "summon", "invocacao_mitico", "invocacao_lendario", "sino_chefao", "raid_alerta":
			return [0.88, -16.0]
		"charge", "dash", "teleporte", "portal_abrir":
			return [0.55, -17.0]
		"combo_10", "combo_20", "combo_30", "parry", "evoluir", "torre_andar", "bau_abrir", "forja", "invocacao_raro", "levelup", "victory", "defeat", "reviver":
			return [0.78, -15.5]
		_:  # hurt/dodge/defend/heal/buff/debuff/shield/burn/poison/stun/
			# resistencia/escudo_hit/cura_area/buff_area/morte
			return [0.62, -17.0]


static func _finish_sfx(key: String,
		samples: PackedFloat32Array) -> AudioStreamWAV:
	var targets: Array = _loudness_targets(key)
	return _to_stream_peak_rms(samples, float(targets[0]), float(targets[1]))


## Normaliza por pico E RMS (vale o menor ganho: nunca clipa, e sons
## densos nao gritam acima dos transientes). Remove DC (ondas pulse/
## square assimetricas) e aplica micro-fades anti-clique (0,5 ms na
## entrada para nao matar o transiente, 8 ms na saida). Em loop, sem
## fades: a emenda ja e continua pelo wrap.
static func _to_stream_peak_rms(samples: PackedFloat32Array,
		peak_target: float, rms_db: float,
		is_loop: bool = false) -> AudioStreamWAV:
	var n: int = samples.size()
	var sum_v: float = 0.0
	var energy: float = 0.0
	var peak: float = 0.000001
	for s in samples:
		sum_v += s
		energy += s * s
		peak = maxf(peak, absf(s))
	var mean: float = sum_v / float(maxi(n, 1))
	peak += absf(mean)
	var variance: float = maxf(energy / float(maxi(n, 1)) - mean * mean, 0.0)
	var rms: float = sqrt(variance)
	var gain: float = peak_target / peak
	if rms > 0.000001:
		gain = minf(gain, pow(10.0, rms_db / 20.0) / rms)
	var fade_in: int = 0 if is_loop else int(SR * 0.0005)
	var fade_out: int = 0 if is_loop else int(SR * 0.008)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var env: float = 1.0
		if i < fade_in:
			env = float(i) / float(fade_in)
		elif i >= n - fade_out:
			env = float(n - i) / float(fade_out)
		data.encode_s16(i * 2,
			int(clampf((samples[i] - mean) * gain * env, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SR
	stream.stereo = false
	stream.data = data
	return stream


# ------------------------------------------- pack de expansao v1.9 (SFX)
## Impacto por peso: transiente + corpo que desce (quanto mais pesado,
## mais grave e longo) + sub. Elemento troca o "material" por cima.
static func _impact(weight: String, element: String,
		rng: RandomNumberGenerator) -> PackedFloat32Array:
	var body_freq: float = 240.0
	var body_end: float = 95.0
	var dur: float = 0.16
	var noise_smooth: float = 0.4
	match weight:
		"pesado":
			body_freq = 110.0
			body_end = 34.0
			dur = 0.42
			noise_smooth = 0.1
		"medio":
			body_freq = 170.0
			body_end = 55.0
			dur = 0.26
			noise_smooth = 0.22
	var layers: Array = [
		_noise(rng, dur * 0.7, 0.95, noise_smooth),
		_tone(body_freq, body_end, dur, 1.0),
		_tone(body_freq * 0.5, body_end * 0.8, dur * 1.15, 0.7)]
	if element != "":
		layers.append(_element_layer(element, dur + 0.08, rng))
	if weight == "pesado":
		layers.append(_delay(_noise(rng, 0.35, 0.5, 0.06), 0.05))
	return _mix(layers)


static func _build_expansion_sfx(key: String,
		rng: RandomNumberGenerator) -> PackedFloat32Array:
	match key:
		"impact_leve":
			return _impact("leve", "", rng)
		"impact_medio":
			return _impact("medio", "", rng)
		"impact_pesado":
			return _impact("pesado", "", rng)
		"impact_fogo":
			return _mix([_impact("medio", "fogo", rng),
				_crackle(rng, 0.35, 0.45, 70.0)])
		"impact_vento":
			return _mix([_impact("leve", "vento", rng),
				_tone(1400.0, 2600.0, 0.18, 0.25, "tri")])
		"impact_terra":
			return _mix([_impact("pesado", "terra", rng),
				_noise(rng, 0.3, 0.6, 0.05)])
		"impact_agua":
			return _mix([_impact("medio", "agua", rng),
				_delay(_tone(700.0, 1150.0, 0.14, 0.3), 0.07),
				_delay(_tone(520.0, 900.0, 0.12, 0.22), 0.15)])
		# Marcos de combo (v1.2): mesma celula, uma oitava de empolgacao
		# a cada marco; combo_30 ganha fanfarra curta.
		"combo_10":
			return _seq([[1046.5, 0.07], [1318.5, 0.14]], "square", 0.45)
		"combo_20":
			return _seq([[1318.5, 0.07], [1568.0, 0.07], [2093.0, 0.16]],
				"square", 0.45)
		"combo_30":
			return _mix([_seq([[1568.0, 0.07], [2093.0, 0.07],
					[2637.0, 0.07], [3136.0, 0.3]], "square", 0.45),
				_delay(_tone(2093.0, 2093.0, 0.35, 0.2, "tri"), 0.2)])
		# Fraqueza x2: brilho que "confirma"; resistencia x0,5: baque surdo.
		"fraqueza":
			return _mix([_tone(1568.0, 2637.0, 0.16, 0.45, "tri"),
				_metallic(2093.0, 0.25, 0.3)])
		"resistencia":
			return _mix([_tone(180.0, 110.0, 0.18, 0.8, "square"),
				_noise(rng, 0.1, 0.35, 0.12)])
		"parry":
			return _mix([_metallic(1568.0, 0.3, 0.55),
				_noise(rng, 0.08, 0.5, 0.6)])
		"contra_ataque":
			return _mix([_metallic(1318.5, 0.25, 0.5),
				_delay(_impact("medio", "", rng), 0.09)])
		"escudo_hit":
			return _mix([_tone(880.0, 880.0, 0.16, 0.4),
				_metallic(1760.0, 0.18, 0.25)])
		"escudo_quebra":
			return _mix([_noise(rng, 0.3, 0.85, 0.65),
				_metallic(2637.0, 0.4, 0.4),
				_delay(_metallic(2093.0, 0.3, 0.3), 0.06),
				_tone(300.0, 90.0, 0.3, 0.7)])
		"cura_area":
			return _mix([_seq([[523.25, 0.14], [659.25, 0.14],
					[783.99, 0.14], [1046.5, 0.4]], "tri", 0.5),
				_delay(_seq([[261.63, 0.14], [329.63, 0.14],
					[392.0, 0.14], [523.25, 0.4]], "sine", 0.45), 0.05)])
		"buff_area":
			return _mix([_seq([[392.0, 0.1], [523.25, 0.1], [659.25, 0.1],
					[783.99, 0.35]], "square", 0.38),
				_delay(_tone(1568.0, 1568.0, 0.4, 0.18, "tri"), 0.3)])
		"dash":
			return _mix([_noise_swell(rng, 0.18, 0.6, 0.5),
				_tone(500.0, 1600.0, 0.16, 0.2, "tri")])
		"teleporte":
			return _mix([_tone(1800.0, 300.0, 0.22, 0.4),
				_delay(_tone(300.0, 1800.0, 0.22, 0.4), 0.2),
				_noise(rng, 0.4, 0.25, 0.45)])
		"portal_abrir":
			return _mix([_tone_vibrato(220.0, 0.8, 0.45, "tri", 6.0, 0.03),
				_tone(110.0, 440.0, 0.8, 0.35, "saw"),
				_noise_swell(rng, 0.8, 0.3, 0.15)])
		"carta_virar":
			return _mix([_noise(rng, 0.12, 0.55, 0.5),
				_delay(_tone(1174.66, 1568.0, 0.12, 0.3, "tri"), 0.06)])
		# Tiers de invocacao: quanto mais raro, mais notas e mais brilho.
		"invocacao_raro":
			return _seq([[659.25, 0.1], [880.0, 0.1], [1174.66, 0.3]],
				"tri", 0.5)
		"invocacao_mitico":
			return _mix([_seq([[523.25, 0.1], [659.25, 0.1], [880.0, 0.1],
					[1174.66, 0.12], [1568.0, 0.45]], "square", 0.4),
				_delay(_tone(2093.0, 2093.0, 0.5, 0.2, "tri"), 0.42)])
		"invocacao_lendario":
			return _mix([_tone(196.0, 784.0, 0.5, 0.4, "saw"),
				_delay(_seq([[783.99, 0.12], [1046.5, 0.12],
					[1318.5, 0.12], [1568.0, 0.6]], "square", 0.42), 0.45),
				_delay(_crackle(rng, 0.7, 0.35, 60.0), 0.45)])
		"fanfarra_lendaria":
			return _mix([_seq([[523.25, 0.14], [659.25, 0.14],
					[783.99, 0.14], [1046.5, 0.28], [783.99, 0.14],
					[1046.5, 0.7]], "square", 0.42),
				_seq([[261.63, 0.14], [329.63, 0.14], [392.0, 0.14],
					[523.25, 0.28], [392.0, 0.14], [523.25, 0.7]],
					"tri", 0.4),
				_delay(_crackle(rng, 0.8, 0.3, 55.0), 0.8)])
		"moeda":
			return _seq([[1975.5, 0.06], [2637.0, 0.18]], "square", 0.35)
		"cristal":
			return _mix([_metallic(2637.0, 0.35, 0.35),
				_delay(_metallic(3136.0, 0.3, 0.25), 0.08)])
		"compra":
			return _mix([_seq([[1318.5, 0.07], [1760.0, 0.16]], "tri", 0.45),
				_delay(_seq([[1975.5, 0.05], [2637.0, 0.14]],
					"square", 0.25), 0.12)])
		"bau_abrir":
			return _mix([_noise(rng, 0.25, 0.5, 0.1),
				_tone(140.0, 90.0, 0.3, 0.7, "square"),
				_delay(_seq([[783.99, 0.1], [1046.5, 0.1],
					[1318.5, 0.35]], "tri", 0.45), 0.28)])
		"forja":
			return _mix([_metallic(1046.5, 0.35, 0.6),
				_delay(_metallic(1318.5, 0.35, 0.55), 0.28),
				_noise(rng, 0.12, 0.4, 0.3)])
		"evoluir":
			return _mix([_seq([[659.25, 0.1], [783.99, 0.1], [1046.5, 0.1],
					[1318.5, 0.45]], "square", 0.42),
				_delay(_metallic(2093.0, 0.5, 0.25), 0.3)])
		"torre_andar":
			return _mix([_tone(220.0, 880.0, 0.45, 0.35, "saw"),
				_delay(_seq([[880.0, 0.12], [1174.66, 0.35]],
					"square", 0.4), 0.42)])
		"sino_chefao":
			return _mix([_metallic(196.0, 1.1, 0.7),
				_delay(_metallic(196.0, 1.0, 0.6), 0.55),
				_tone(98.0, 65.0, 1.2, 0.6)])
		"raid_alerta":
			return _mix([_seq([[440.0, 0.14], [440.0, 0.14], [587.33, 0.4]],
				"square", 0.45),
				_seq([[220.0, 0.14], [220.0, 0.14], [293.66, 0.4]],
				"tri", 0.45)])
		"morte":
			return _mix([_tone(392.0, 98.0, 0.55, 0.55, "tri"),
				_noise(rng, 0.4, 0.4, 0.15)])
		"reviver":
			return _mix([_tone(261.63, 1046.5, 0.6, 0.35, "tri"),
				_delay(_seq([[1046.5, 0.12], [1318.5, 0.4]],
					"tri", 0.45), 0.55)])
		_:
			return _impact("medio", "", rng)


## Textura do personagem autoral por cima do motivo (assinatura timbrica).
static func _texture_layer(texture: String, dur: float,
		rng: RandomNumberGenerator, notes: Array, step: float,
		pattern: Array) -> PackedFloat32Array:
	match texture:
		"solar":
			# Brilho de sol: oitava aguda com vibrato + crepitar suave.
			return _mix([_tone_vibrato(_midi(int(notes[notes.size() - 1]) + 12),
					dur, 0.16, "tri", 5.5, 0.012),
				_crackle(rng, dur, 0.16, 35.0)])
		"eletrica", "eletrica_aguda":
			return _crackle(rng, dur, 0.42, 110.0)
		"demonio":
			# Rosnado: sub uma oitava abaixo com vibrato lento e fundo.
			return _tone_vibrato(_midi(int(notes[0]) - 12), dur, 0.42,
				"saw", 7.0, 0.05)
		"ilusao":
			# Coro desafinado (+0,4%): a mesma nota "duplicada" da ilusao.
			var layers: Array = []
			var at: float = 0.0
			for i in notes.size():
				var note_dur: float = step * float(pattern[i % pattern.size()])
				layers.append(_delay(_tone(_midi(int(notes[i])) * 1.004,
					_midi(int(notes[i])) * 1.004, note_dur * 1.8, 0.2,
					"pulse"), at))
				at += note_dur
			return _mix(layers)
		"chama":
			return _mix([_noise(rng, dur, 0.4, 0.09),
				_crackle(rng, dur, 0.3, 65.0)])
		"laminas":
			var layers2: Array = []
			var at2: float = 0.0
			for i in notes.size():
				layers2.append(_delay(_metallic(_midi(int(notes[i]) + 12),
					0.28, 0.22), at2))
				at2 += step * float(pattern[i % pattern.size()])
			return _mix(layers2)
		"antimagia":
			# Vazio anti-magia: sub seco + segunda menor dissonante, sem eco.
			return _mix([_tone(_midi(int(notes[0]) - 12),
					_midi(int(notes[0]) - 12), dur, 0.45, "square"),
				_tone(_midi(int(notes[0]) + 1), _midi(int(notes[0]) + 1),
					dur * 0.7, 0.14, "saw")])
		_:
			var empty := PackedFloat32Array()
			empty.resize(int(SR * 0.01))
			return empty


## Motivo com ritmo por nota (multiplicadores do step), legato chiptune.
static func _note_seq_rhythm(notes_midi: Array, step: float,
		pattern: Array, shape: String, vol: float) -> PackedFloat32Array:
	var total: float = 0.12
	for i in notes_midi.size():
		total += step * float(pattern[i % pattern.size()])
	var out := PackedFloat32Array()
	out.resize(int(SR * total))
	var at: float = 0.0
	for i in notes_midi.size():
		var note_dur: float = step * float(pattern[i % pattern.size()])
		var note: PackedFloat32Array = _tone(_midi(int(notes_midi[i])),
			_midi(int(notes_midi[i])), note_dur * 1.9, vol, shape)
		var offset: int = int(SR * at)
		for j in note.size():
			if offset + j < out.size():
				out[offset + j] += note[j]
		at += note_dur
	return out


## Crepitar eletrico/fogo: impulsos aleatorios curtos com decaimento.
static func _crackle(rng: RandomNumberGenerator, dur: float, vol: float,
		density: float) -> PackedFloat32Array:
	var n: int = int(SR * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var count: int = int(dur * density)
	for c in count:
		var at: int = rng.randi_range(0, maxi(n - 200, 1))
		var amp: float = rng.randf_range(0.4, 1.0) * vol
		var sign: float = 1.0 if rng.randf() < 0.5 else -1.0
		for j in 90:
			if at + j < n:
				out[at + j] += sign * amp * pow(1.0 - float(j) / 90.0, 2.0) \
					* rng.randf_range(0.3, 1.0)
	return out


## Metal/lamina/sino: parciais inarmonicos com decaimento rapido.
static func _metallic(freq: float, dur: float, vol: float) -> PackedFloat32Array:
	var n: int = int(SR * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var partials: Array = [[1.0, 1.0], [2.76, 0.55], [5.4, 0.3], [8.9, 0.16]]
	for i in n:
		var t: float = float(i) / SR
		var decay: float = exp(-t * 14.0)
		var v: float = 0.0
		for partial in partials:
			v += float(partial[1]) * sin(TAU * freq * float(partial[0]) * t)
		out[i] = v * decay * vol * 0.55
	return out


## Ruido com envelope de subida e descida (whoosh/swell), sem clique.
static func _noise_swell(rng: RandomNumberGenerator, dur: float,
		vol: float, smooth: float) -> PackedFloat32Array:
	var n: int = int(SR * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var last: float = 0.0
	for i in n:
		last = last * (1.0 - smooth) + (rng.randf() * 2.0 - 1.0) * smooth
		var frac: float = float(i) / float(n)
		out[i] = last * sin(PI * frac) * vol * 2.2
	return out


## Tom sustentado com vibrato (sol, demonio, portal).
static func _tone_vibrato(freq: float, dur: float, vol: float,
		shape: String, vib_rate: float, vib_depth: float) -> PackedFloat32Array:
	var n: int = int(SR * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i in n:
		var t: float = float(i) / SR
		var f: float = freq * (1.0 + vib_depth * sin(TAU * vib_rate * t))
		phase += TAU * f / SR
		var v: float = sin(phase)
		if shape == "saw":
			var frac: float = phase / TAU
			v = 0.6 * (2.0 * (frac - floorf(frac)) - 1.0) + 0.4 * v
		elif shape == "tri":
			var frac2: float = phase / TAU
			v = 2.0 * absf(2.0 * (frac2 - floorf(frac2)) - 1.0) - 1.0
		var frac_t: float = float(i) / float(n)
		var env: float = minf(1.0, float(i) / (SR * 0.03)) \
			* pow(1.0 - frac_t, 1.5)
		out[i] = v * env * vol
	return out
