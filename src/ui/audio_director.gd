extends Node
## Diretor de audio da v1.9: musica com crossfade equal-power e duracao
## por transicao, duck suave, limiter no Master + compressor no bus SFX,
## pool de SFX com prioridade/cap por familia/variacao de pitch.
## prioridade, sobre o catalogo procedural do SoundSynth.
##
## Integracao na UI (main.gd):
##   const AudioDirector = preload("res://src/ui/audio_director.gd")
##   var audio = AudioDirector.new()
##   add_child(audio)
##   audio.apply_settings(save.data)          # le music_volume/sfx_volume/muted
##   # no primeiro toque/clique (autoplay web):
##   audio.unlock()
##   # ao trocar de tela:
##   audio.play_music("menu" | "select" | "explore" | "battle" | "boss")
##   audio.play_sfx("confirm")                # qualquer chave de SFX_KEYS
##   audio.play_hero_skill(hero_id, "special", GameData.element_of(hero_id))
##   audio.play_hero_skill(hero_id, "ultimate", elemento)  # duck na musica
##   # tela de configuracoes:
##   audio.set_music_volume(0.0..1.0); audio.set_sfx_volume(0.0..1.0)
##   audio.set_muted(true/false)
##   save.data.merge(audio.get_settings(), true)  # persistir no save
##
## Regras:
## - Antes de unlock(): play_music so guarda a trilha desejada; play_sfx e
##   ignorado sem erro (o navegador bloqueia audio sem gesto do usuario).
## - Pool de MAX_VOICES vozes: clique/navegacao nunca empilha nem rouba
##   voz; especial/ultimate/impacto furam roubando a voz menos importante.
## - Volumes independentes musica/SFX (buses "Music"/"SFX", criados se
##   faltarem) + mudo geral. apply_settings aceita 0..1 ou % legado (70).

signal unlocked
signal track_changed(track: String)
signal settings_changed(settings: Dictionary)
signal sfx_played(key: String, priority: int)
signal music_finished(track: String)  # stinger acabou (main volta ao menu)

const SoundSynth = preload("res://src/ui/sound_synth.gd")

const MAX_VOICES: int = 8
const MUSIC_BUS: String = "Music"
const SFX_BUS: String = "SFX"
const DEFAULT_CROSSFADE: float = 0.7
const ANTISTACK_MS: int = 50

## 0 = interface descartavel ... 5 = cinematografico (nunca perde voz).
const PRIORITIES: Dictionary = {
	"nav": 0, "click": 0,
	"select": 1, "card": 1,
	"confirm": 2, "cancel": 2, "error": 2, "reward": 2, "turn": 2,
	"basic": 3, "basic_fogo": 3, "basic_vento": 3, "basic_terra": 3,
	"basic_agua": 3, "hurt": 3, "dodge": 3, "defend": 3, "heal": 3,
	"buff": 3, "debuff": 3, "shield": 3, "burn": 3, "poison": 3,
	"stun": 3, "charge": 3,
	"impact": 4, "crit": 4, "explosion": 4, "break": 4, "special": 4,
	"special_fogo": 4, "special_vento": 4, "special_terra": 4,
	"special_agua": 4, "levelup": 4, "summon": 4,
	"ultimate": 5, "ultimate_fogo": 5, "ultimate_vento": 5,
	"ultimate_terra": 5, "ultimate_agua": 5, "victory": 5, "defeat": 5,
	# expansao v1.9
	"impact_leve": 3, "resistencia": 3, "escudo_hit": 3, "dash": 3,
	"moeda": 1, "carta_virar": 1, "cristal": 2, "compra": 2,
	"impact_medio": 4, "impact_fogo": 4, "impact_vento": 4,
	"impact_terra": 4, "impact_agua": 4, "fraqueza": 4, "parry": 4,
	"contra_ataque": 4, "escudo_quebra": 4, "combo_10": 4,
	"combo_20": 4, "combo_30": 4, "cura_area": 4, "buff_area": 4,
	"teleporte": 4, "portal_abrir": 4, "invocacao_raro": 4,
	"invocacao_mitico": 4, "bau_abrir": 4, "forja": 3, "evoluir": 4,
	"torre_andar": 4, "morte": 4, "reviver": 4,
	"impact_pesado": 5, "invocacao_lendario": 5, "fanfarra_lendaria": 5,
	"sino_chefao": 5, "raid_alerta": 5,
}

## Cap de vozes simultaneas por familia: 4 impactos identicos em fase
## somavam +9,9 dBFS (clip). Familia = prefixo antes de "_".
const FAMILY_CAPS: Dictionary = {"impact": 2, "basic": 3, "hero": 4}
## Variacao de pitch em rajada (anti metralhadora/fase coerente).
const PITCH_STEPS: Array = [1.0, 0.97, 1.03, 0.94, 1.06]

var _music_volume: float = 0.7
var _sfx_volume: float = 0.9
var _muted: bool = false
var _unlocked: bool = false
var _setup_done: bool = false

var _music_players: Array = []       # 2 AudioStreamPlayer (crossfade)
var _music_idx: int = 0              # player da trilha atual
var _track: String = ""              # trilha atual/desejada
var _fade_t: float = 1.0             # 1 = sem fade em andamento
var _fade_dur: float = DEFAULT_CROSSFADE
var _duck_db: float = 0.0        # alvo do duck
var _duck_current_db: float = 0.0  # valor suavizado (attack/release)
var _duck_timer: float = 0.0
var _pitch_counter: Dictionary = {}  # familia -> proximo passo de pitch

var _voices: Array = []              # [{player, key, priority, started_ms}]


func _ready() -> void:
	_ensure_setup()


func _ensure_setup() -> void:
	if _setup_done:
		return
	_setup_done = true
	_ensure_bus(MUSIC_BUS)
	_ensure_bus(SFX_BUS)
	_ensure_mix_safety()
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.bus = MUSIC_BUS
		add_child(player)
		player.finished.connect(_on_music_finished.bind(player))
		_music_players.append(player)
	for i in MAX_VOICES:
		var player := AudioStreamPlayer.new()
		player.bus = SFX_BUS
		add_child(player)
		_voices.append({"player": player, "key": "", "priority": -1,
			"started_ms": 0})
	_apply_buses()


## Rede de seguranca do mix: limiter no Master (teto -1 dB, nada clipa
## mesmo com 8 vozes + musica) e compressor leve no bus SFX (rajada de
## impactos em area nao estoura). Idempotente: nao duplica efeito.
static func _ensure_mix_safety() -> void:
	var master_idx: int = AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		var has_limiter: bool = false
		for i in AudioServer.get_bus_effect_count(master_idx):
			if AudioServer.get_bus_effect(master_idx, i) is AudioEffectLimiter:
				has_limiter = true
		if not has_limiter:
			var limiter := AudioEffectLimiter.new()
			limiter.ceiling_db = -1.0
			limiter.threshold_db = -3.0
			AudioServer.add_bus_effect(master_idx, limiter)
	var sfx_idx: int = AudioServer.get_bus_index(SFX_BUS)
	if sfx_idx >= 0:
		var has_comp: bool = false
		for i in AudioServer.get_bus_effect_count(sfx_idx):
			if AudioServer.get_bus_effect(sfx_idx, i) is AudioEffectCompressor:
				has_comp = true
		if not has_comp:
			var comp := AudioEffectCompressor.new()
			comp.threshold = -14.0
			comp.ratio = 4.0
			comp.attack_us = 2000.0
			comp.release_ms = 120.0
			comp.gain = 0.0
			AudioServer.add_bus_effect(sfx_idx, comp)


static func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) < 0:
		var idx: int = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, "Master")


# ------------------------------------------------------------------ unlock
## Primeiro gesto do usuario. Idempotente: chamadas seguintes nao fazem
## nada. Retorna true so na primeira vez.
func unlock() -> bool:
	_ensure_setup()
	if _unlocked:
		return false
	_unlocked = true
	unlocked.emit()
	if _track != "":
		var wanted: String = _track
		_track = ""
		play_music(wanted)
	return true


func is_unlocked() -> bool:
	return _unlocked


# ------------------------------------------------------------------- musica
## Troca de trilha com crossfade suave. Antes do unlock, so registra a
## desejada. Mesma trilha tocando = no-op. Retorna se comecou a tocar.
## crossfade < 0 (padrao) = duracao automatica pela transicao:
## chefao/raid entra rapido, stinger de vitoria/derrota nao borra o
## ataque da fanfarra, voltar ao menu/explorar respira.
func play_music(track: String, crossfade: float = -1.0) -> bool:
	_ensure_setup()
	if track == "":
		stop_music(crossfade)
		return false
	if not _unlocked:
		_track = track
		return false
	var current: AudioStreamPlayer = _music_players[_music_idx]
	if track == _track and current.playing:
		return true
	var stream: AudioStreamWAV = SoundSynth.make_track(track)
	if crossfade < 0.0:
		crossfade = _auto_crossfade(_track, track)
	_track = track
	_music_idx = 1 - _music_idx
	var next: AudioStreamPlayer = _music_players[_music_idx]
	next.stream = stream
	next.volume_db = -40.0
	if is_inside_tree():
		next.play()
	_fade_t = 0.0
	_fade_dur = maxf(crossfade, 0.01)
	_apply_music_volumes()
	track_changed.emit(track)
	return true


static func _auto_crossfade(from_track: String, to_track: String) -> float:
	if to_track in ["victory", "defeat"]:
		return 0.25
	if to_track in ["boss", "raid"]:
		return 0.35
	if to_track in ["battle", "torre"]:
		return 0.5
	if from_track in ["battle", "boss", "torre", "raid"]:
		return 1.0
	return DEFAULT_CROSSFADE


func _on_music_finished(player: AudioStreamPlayer) -> void:
	if _music_players.size() == 2 \
			and player == _music_players[_music_idx] and _track != "":
		music_finished.emit(_track)


func stop_music(fade: float = 0.5) -> void:
	_ensure_setup()
	_track = ""
	_fade_t = 0.0
	_fade_dur = maxf(fade, 0.01)
	# Fade-out do player atual: ele vira o "antigo" do crossfade.
	_music_idx = 1 - _music_idx
	var silent: AudioStreamPlayer = _music_players[_music_idx]
	silent.stop()
	silent.stream = null
	_apply_music_volumes()


func current_track() -> String:
	return _track


func is_music_playing() -> bool:
	_ensure_setup()
	return (_music_players[_music_idx] as AudioStreamPlayer).playing


## Abaixa a musica por alguns instantes (ultimate cinematografica).
func duck_music(db: float = -7.0, seconds: float = 1.4) -> void:
	_duck_db = minf(_duck_db, db) if _duck_timer > 0.0 else db
	_duck_timer = maxf(_duck_timer, seconds)


func _process(delta: float) -> void:
	if _fade_t < 1.0:
		_fade_t = minf(1.0, _fade_t + delta / _fade_dur)
		if _fade_t >= 1.0:
			var old: AudioStreamPlayer = _music_players[1 - _music_idx]
			old.stop()
		_apply_music_volumes()
	if _duck_timer > 0.0:
		_duck_timer -= delta
		if _duck_timer <= 0.0:
			_duck_db = 0.0
	# Duck com attack/release suaves (antes: degrau instantaneo = clique/
	# pumping audivel na volta da musica).
	var duck_target: float = _duck_db if _duck_timer > 0.0 else 0.0
	if not is_equal_approx(_duck_current_db, duck_target):
		var rate: float = 60.0 if duck_target < _duck_current_db else 14.0
		_duck_current_db = move_toward(_duck_current_db, duck_target,
			rate * delta)
		_apply_music_volumes()


func _apply_music_volumes() -> void:
	if _music_players.size() < 2:
		return
	var duck_linear: float = db_to_linear(_duck_current_db)
	# Equal-power: crossfade linear tinha buraco de ~3 dB no meio.
	var new_linear: float = sqrt(_fade_t) * duck_linear
	var old_linear: float = sqrt(1.0 - _fade_t) * duck_linear
	var current: AudioStreamPlayer = _music_players[_music_idx]
	var old: AudioStreamPlayer = _music_players[1 - _music_idx]
	current.volume_db = linear_to_db(maxf(new_linear, 0.0001))
	old.volume_db = linear_to_db(maxf(old_linear, 0.0001))


# ---------------------------------------------------------------------- SFX
## Toca um SFX do catalogo. priority < 0 = padrao da chave (PRIORITIES).
## Retorna false se ignorado (sem unlock, anti-empilhamento ou pool cheio
## de vozes mais importantes).
func play_sfx(key: String, priority: int = -1, volume_db: float = 0.0,
		pitch_scale: float = 1.0) -> bool:
	var stream: AudioStreamWAV = SoundSynth.make_sfx(key)
	if stream == null:
		return false
	var prio: int = int(PRIORITIES.get(key, 3)) if priority < 0 else priority
	var played: bool = _play_stream(stream, key, prio, volume_db, pitch_scale)
	if played and key in ["explosion", "impact_pesado", "sino_chefao"]:
		duck_music(-4.0, 0.6)
	return played


## Som com identidade do personagem: basic/special/ultimate proprios.
## Ultimate abaixa a musica (duck) para a cinematografica respirar.
func play_hero_skill(hero_id: String, kind: String = "special",
		element: String = "", volume_db: float = 0.0) -> bool:
	var stream: AudioStreamWAV = SoundSynth.make_hero_skill(hero_id, kind, element)
	var prio: int = 5 if kind == "ultimate" else (4 if kind == "special" else 3)
	var played: bool = _play_stream(stream, "hero:" + hero_id + ":" + kind,
		prio, volume_db, 1.0)
	if played and kind == "ultimate":
		duck_music()
	return played


func _play_stream(stream: AudioStreamWAV, key: String, priority: int,
		volume_db: float, pitch_scale: float) -> bool:
	_ensure_setup()
	if not _unlocked or stream == null:
		return false
	var now: int = Time.get_ticks_msec()
	# Anti-empilhamento: interface nao duplica; mesmo som em rajada <50ms
	# so passa se for cinematografico.
	for voice in _voices:
		var player: AudioStreamPlayer = voice["player"]
		if player.playing and String(voice["key"]) == key:
			if priority <= 1:
				return false
			if priority < 5 and now - int(voice["started_ms"]) < ANTISTACK_MS:
				return false
	# Cap por familia: impacto em area nao empilha 4+ copias em fase;
	# o excedente rouba a voz mais antiga da mesma familia.
	var family: String = key.split(":")[0].split("_")[0]
	if FAMILY_CAPS.has(family):
		var family_voices: Array = []
		for voice in _voices:
			var player: AudioStreamPlayer = voice["player"]
			if player.playing and String(voice["key"]).split(":")[0] \
					.split("_")[0] == family:
				family_voices.append(voice)
		if family_voices.size() >= int(FAMILY_CAPS[family]):
			family_voices.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				return int(a["started_ms"]) < int(b["started_ms"]))
			var oldest: Dictionary = family_voices[0]
			(oldest["player"] as AudioStreamPlayer).stop()
	var slot: Dictionary = {}
	var weakest: Dictionary = {}
	for voice in _voices:
		var player: AudioStreamPlayer = voice["player"]
		if not player.playing:
			slot = voice
			break
		if weakest.is_empty() or int(voice["priority"]) < int(weakest["priority"]) \
				or (int(voice["priority"]) == int(weakest["priority"])
					and int(voice["started_ms"])
						< int(weakest["started_ms"])):
			weakest = voice
	if slot.is_empty():
		if weakest.is_empty() or priority < int(weakest["priority"]):
			return false
		# Igual prioridade so rouba se a voz ja teve seu momento (>500 ms):
		# ultimate nao fica bloqueada por outra ultimate velha.
		if priority == int(weakest["priority"]) \
				and now - int(weakest["started_ms"]) < 500:
			return false
		slot = weakest  # fura: rouba a voz menos importante/mais antiga
	var target: AudioStreamPlayer = slot["player"]
	target.stop()
	target.stream = stream
	# Trim por densidade: quanto mais vozes, cada nova entra um pouco
	# mais baixa (cinematografico quase nao perde).
	var active: int = active_voice_count()
	var trim_db: float = -maxf(0.0, float(active - 2)) \
		* (0.75 if priority >= 5 else 2.0)
	target.volume_db = volume_db + trim_db
	if is_equal_approx(pitch_scale, 1.0) and priority >= 3 and priority < 5:
		var step_i: int = int(_pitch_counter.get(family, 0))
		_pitch_counter[family] = step_i + 1
		pitch_scale = float(PITCH_STEPS[step_i % PITCH_STEPS.size()])
	target.pitch_scale = pitch_scale
	if is_inside_tree():
		target.play()
	slot["key"] = key
	slot["priority"] = priority
	slot["started_ms"] = now
	sfx_played.emit(key, priority)
	return true


func active_voice_count() -> int:
	_ensure_setup()
	var count: int = 0
	for voice in _voices:
		if (voice["player"] as AudioStreamPlayer).playing:
			count += 1
	return count


## Chaves tocando agora (debug/teste).
func active_voice_keys() -> Array:
	_ensure_setup()
	var keys: Array = []
	for voice in _voices:
		if (voice["player"] as AudioStreamPlayer).playing:
			keys.append(String(voice["key"]))
	return keys


## Pre-gera sons/trilha num quadro livre para nao travar no primeiro uso.
func preload_sfx(keys: Array) -> void:
	SoundSynth.warmup(keys)


## Chaves do pack de expansao p/ o main enfileirar 1 sintese por quadro.
func expansion_sfx_keys() -> Array:
	return SoundSynth.EXPANSION_SFX_KEYS.duplicate()


func preload_track(track: String) -> void:
	SoundSynth.make_track(track)


## Pre-gera os sons do grupo no inicio da batalha (quadro de transicao),
## para especial/ultimate nao pagarem a sintese no meio da animacao.
func preload_hero_skill(hero_id: String, kind: String = "special",
		element: String = "") -> void:
	SoundSynth.make_hero_skill(hero_id, kind, element)


# ------------------------------------------------------- volume / mudo / save
func set_music_volume(value: float) -> void:
	_music_volume = clampf(value, 0.0, 1.0)
	_apply_buses()
	settings_changed.emit(get_settings())


func set_sfx_volume(value: float) -> void:
	_sfx_volume = clampf(value, 0.0, 1.0)
	_apply_buses()
	settings_changed.emit(get_settings())


func set_muted(value: bool) -> void:
	_muted = value
	_apply_buses()
	settings_changed.emit(get_settings())


func toggle_mute() -> bool:
	set_muted(not _muted)
	return _muted


func music_volume() -> float:
	return _music_volume


func sfx_volume() -> float:
	return _sfx_volume


func is_muted() -> bool:
	return _muted


## Dicionario simples para a UI gravar no save (merge em save.data).
func get_settings() -> Dictionary:
	return {"music_volume": _music_volume, "sfx_volume": _sfx_volume,
		"muted": _muted}


## Le do save. Aceita 0..1 (novo) e 0..100 (legado v1.5: 70/90).
## Chaves ausentes mantem o valor atual.
func apply_settings(settings: Dictionary) -> void:
	_ensure_setup()
	if settings.has("music_volume"):
		_music_volume = _as_unit(settings["music_volume"])
	if settings.has("sfx_volume"):
		_sfx_volume = _as_unit(settings["sfx_volume"])
	if settings.has("muted"):
		_muted = bool(settings["muted"])
	elif settings.has("mute"):
		_muted = bool(settings["mute"])
	_apply_buses()
	settings_changed.emit(get_settings())


static func _as_unit(value: Variant) -> float:
	var v: float = float(value)
	if v > 1.0:
		v /= 100.0
	return clampf(v, 0.0, 1.0)


func _apply_buses() -> void:
	_ensure_bus(MUSIC_BUS)
	_ensure_bus(SFX_BUS)
	_apply_bus(MUSIC_BUS, _music_volume)
	_apply_bus(SFX_BUS, _sfx_volume)


func _apply_bus(bus_name: String, volume: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	if _muted or volume <= 0.0:
		AudioServer.set_bus_mute(idx, true)
	else:
		AudioServer.set_bus_mute(idx, false)
		AudioServer.set_bus_volume_db(idx, linear_to_db(volume))
