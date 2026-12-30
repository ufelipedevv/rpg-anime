extends RefCounted
## Sprites aprovados pelo Felipe ligados no AnimationSlot.
## - 3 iniciais: aprovados em 26/12/2026 ("Padroniza"), extraidos por
##   v0.1/extrair-sprites-jogo.py.
## - Demais 23 (17 herois, 3 inimigos, 3 chefoes): lote de previas aprovado
##   em 26/12/2026 ("Integra tudo"), extraidos por v1.0/extrair-sprites-v1.py.
##   Goji usa a versao alternativa do lote (consistente, derrota caido).
## Frames em assets/heroes/<personagem>/*.png + manifest.json.
##
## Padronizacao: altura-alvo do idle ~180 px de exibicao (ajuste fino por
## silhueta no manifest: target_height_px), ancora nos pes. Canvas unico por
## personagem com o eixo MUGEN (pes) em posicao fixa: todo frame de toda
## animacao compartilha a mesma ancora, ninguem flutua nem pula.
##
## TODOS os personagens tem sprite proprio -- nenhum corpo repetido ou
## recolorido. A forma sombra (shadow_fighter.gd) ficou so como fallback
## defensivo. Sprite NOVO continua exigindo previa aprovada pelo Felipe.

const MANIFEST_PATH: String = "res://assets/heroes/manifest.json"
const GameData = preload("res://src/data/game_data.gd")

# Todos os 41 personagens aprovados, cada um com o proprio sprite.
const SPRITE_MAP: Dictionary = {
	"hero_gokun": ["gokun", Color(1, 1, 1)],
	"hero_naruko": ["naruko", Color(1, 1, 1)],
	"hero_ichiro": ["ichiro", Color(1, 1, 1)],
	"hero_ninja_aprendiz": ["ninja-aprendiz", Color(1, 1, 1)],
	"hero_pirata_novato": ["pirata-novato", Color(1, 1, 1)],
	"hero_guerreiro_ki": ["guerreiro-ki", Color(1, 1, 1)],
	"hero_shinigami_aprendiz": ["shinigami-aprendiz", Color(1, 1, 1)],
	"hero_cacador_novato": ["cacador-novato", Color(1, 1, 1)],
	"hero_feiticeiro_aprendiz": ["feiticeiro-aprendiz", Color(1, 1, 1)],
	"hero_gonn": ["gonn", Color(1, 1, 1)],
	"hero_renjiro": ["renjiro", Color(1, 1, 1)],
	"hero_zoron": ["zoron", Color(1, 1, 1)],
	"hero_edu": ["edu", Color(1, 1, 1)],
	"hero_rufio": ["rufio", Color(1, 1, 1)],
	"hero_jin": ["jin", Color(1, 1, 1)],
	"hero_toran": ["toran", Color(1, 1, 1)],
	"hero_goji": ["goji", Color(1, 1, 1)],
	"hero_vejiro": ["vejiro", Color(1, 1, 1)],
	"hero_gokun_is": ["gokun-is", Color(1, 1, 1)],
	"hero_saito": ["saito", Color(1, 1, 1)],
	"enemy_sombra": ["sombra", Color(1, 1, 1)],
	"enemy_brutamontes": ["brutamontes", Color(1, 1, 1)],
	"enemy_veloz": ["veloz", Color(1, 1, 1)],
	"boss_celus": ["celus", Color(1, 1, 1)],
	"boss_gokun_negro": ["gokun-negro", Color(1, 1, 1)],
	"boss_sukun": ["sukun", Color(1, 1, 1)],
	# v1.4: 8 originais, sprite pixel proprio desenhado por codigo
	# (dispensa de aprovacao previa nesta etapa dada pelo Felipe).
	"hero_tetsu": ["tetsu", Color(1, 1, 1)],
	"hero_mira": ["mira", Color(1, 1, 1)],
	"hero_zara": ["zara", Color(1, 1, 1)],
	"hero_niko": ["niko", Color(1, 1, 1)],
	"hero_luna": ["luna", Color(1, 1, 1)],
	"hero_renzo": ["renzo", Color(1, 1, 1)],
	"hero_kaito": ["kaito", Color(1, 1, 1)],
	# v1.8: 8 novos do catalogo aprovado pelo Felipe
	"hero_escanoro": ["escanoro", Color(1, 1, 1)],
	"hero_sasuken": ["sasuken", Color(1, 1, 1)],
	"hero_meliodo": ["meliodo", Color(1, 1, 1)],
	"hero_aizeno": ["aizeno", Color(1, 1, 1)],
	"hero_acer": ["acer", Color(1, 1, 1)],
	"hero_erzana": ["erzana", Color(1, 1, 1)],
	"hero_killuo": ["killuo", Color(1, 1, 1)],
	"hero_astaro": ["astaro", Color(1, 1, 1)],
	# Expansao catalogo aprovado (29/12/2026): 13 vilões por arcos.
	# Sprite MUGEN profissional de pack de fa, autor creditado no
	# README/creditos; nunca personagem desenhado por codigo.
	"boss_obiton": ["obiton", Color(1, 1, 1)],
	"enemy_orochin": ["orochin", Color(1, 1, 1)],
	"boss_kaidon": ["kaidon", Color(1, 1, 1)],
	"enemy_don_flamingo": ["don-flamingo", Color(1, 1, 1)],
	"boss_yhwax": ["yhwax", Color(1, 1, 1)],
	"enemy_grinjo": ["grinjo", Color(1, 1, 1)],
	"boss_estaroso": ["estaroso", Color(1, 1, 1)],
	"enemy_zeldrin": ["zeldrin", Color(1, 1, 1)],
	"boss_akazon": ["akazon", Color(1, 1, 1)],
	"enemy_susamara": ["susamara", Color(1, 1, 1)],
	"enemy_tojin": ["tojin", Color(1, 1, 1)],
	"boss_zamasun": ["zamasun", Color(1, 1, 1)],
	"enemy_jirenon": ["jirenon", Color(1, 1, 1)],
	# 100 do catalogo 20/raridade aprovado por Felipe (29/12/2026);
	# base = slug do catalogo (frente sprites cria assets/heroes/<slug>).
	"hero_alibaro": ["alibaro", Color(1, 1, 1)],
	"hero_apuru": ["apuru", Color(1, 1, 1)],
	"hero_bartolo": ["bartolo", Color(1, 1, 1)],
	"hero_blastuga": ["blastuga", Color(1, 1, 1)],
	"hero_erisa": ["erisa", Color(1, 1, 1)],
	"hero_eujio": ["eujio", Color(1, 1, 1)],
	"hero_gengaro": ["gengaro", Color(1, 1, 1)],
	"hero_hinara": ["hinara", Color(1, 1, 1)],
	"hero_inumaro": ["inumaro", Color(1, 1, 1)],
	"hero_jaburo": ["jaburo", Color(1, 1, 1)],
	"hero_kurino": ["kurino", Color(1, 1, 1)],
	"hero_lenali": ["lenali", Color(1, 1, 1)],
	"hero_mercuria": ["mercuria", Color(1, 1, 1)],
	"hero_mistaro": ["mistaro", Color(1, 1, 1)],
	"hero_miwana": ["miwana", Color(1, 1, 1)],
	"hero_ranmaro": ["ranmaro", Color(1, 1, 1)],
	"hero_ringoro": ["ringoro", Color(1, 1, 1)],
	"hero_rubina": ["rubina", Color(1, 1, 1)],
	"hero_videla": ["videla", Color(1, 1, 1)],
	"hero_yamaro": ["yamaro", Color(1, 1, 1)],
	"hero_aijis": ["aijis", Color(1, 1, 1)],
	"hero_anina": ["anina", Color(1, 1, 1)],
	"hero_armostrong": ["armostrong", Color(1, 1, 1)],
	"hero_ayatoro": ["ayatoro", Color(1, 1, 1)],
	"hero_escaro": ["escaro", Color(1, 1, 1)],
	"hero_hassano": ["hassano", Color(1, 1, 1)],
	"hero_jairo": ["jairo", Color(1, 1, 1)],
	"hero_juzoro": ["juzoro", Color(1, 1, 1)],
	"hero_kazukio": ["kazukio", Color(1, 1, 1)],
	"hero_kloe": ["kloe", Color(1, 1, 1)],
	"hero_krorio": ["krorio", Color(1, 1, 1)],
	"hero_kulana": ["kulana", Color(1, 1, 1)],
	"hero_maia_das_chamas": ["maia-das-chamas", Color(1, 1, 1)],
	"hero_nomuro": ["nomuro", Color(1, 1, 1)],
	"hero_rafaelo": ["rafaelo", Color(1, 1, 1)],
	"hero_rohano": ["rohano", Color(1, 1, 1)],
	"hero_serpiko": ["serpiko", Color(1, 1, 1)],
	"hero_shuno": ["shuno", Color(1, 1, 1)],
	"hero_tapiono": ["tapiono", Color(1, 1, 1)],
	"hero_toruna": ["toruna", Color(1, 1, 1)],
	"hero_akamena": ["akamena", Color(1, 1, 1)],
	"hero_bakio": ["bakio", Color(1, 1, 1)],
	"hero_greninjo": ["greninjo", Color(1, 1, 1)],
	"hero_gyomeio": ["gyomeio", Color(1, 1, 1)],
	"hero_hakuryo": ["hakuryo", Color(1, 1, 1)],
	"hero_hamana": ["hamana", Color(1, 1, 1)],
	"hero_kaitero": ["kaitero", Color(1, 1, 1)],
	"hero_lukario": ["lukario", Color(1, 1, 1)],
	"hero_maskaro": ["maskaro", Color(1, 1, 1)],
	"hero_metaro": ["metaro", Color(1, 1, 1)],
	"hero_mitsura": ["mitsura", Color(1, 1, 1)],
	"hero_muijiro": ["muijiro", Color(1, 1, 1)],
	"hero_natsuro": ["natsuro", Color(1, 1, 1)],
	"hero_renjio": ["renjio", Color(1, 1, 1)],
	"hero_shishiro": ["shishiro", Color(1, 1, 1)],
	"hero_suiryo": ["suiryo", Color(1, 1, 1)],
	"hero_toumaro": ["toumaro", Color(1, 1, 1)],
	"hero_ushiwaka": ["ushiwaka", Color(1, 1, 1)],
	"hero_yujin": ["yujin", Color(1, 1, 1)],
	"hero_yusukio": ["yusukio", Color(1, 1, 1)],
	"hero_aiorio": ["aiorio", Color(1, 1, 1)],
	"hero_arimaro": ["arimaro", Color(1, 1, 1)],
	"hero_artura": ["artura", Color(1, 1, 1)],
	"hero_dezessete": ["dezessete", Color(1, 1, 1)],
	"hero_emirio": ["emirio", Color(1, 1, 1)],
	"hero_hiruzeno": ["hiruzeno", Color(1, 1, 1)],
	"hero_inuyasho": ["inuyasho", Color(1, 1, 1)],
	"hero_joniro": ["joniro", Color(1, 1, 1)],
	"hero_kamuso": ["kamuso", Color(1, 1, 1)],
	"hero_kanekio": ["kanekio", Color(1, 1, 1)],
	"hero_kujoro": ["kujoro", Color(1, 1, 1)],
	"hero_leviro": ["leviro", Color(1, 1, 1)],
	"hero_merlina": ["merlina", Color(1, 1, 1)],
	"hero_pikolo": ["pikolo", Color(1, 1, 1)],
	"hero_reilei": ["reilei", Color(1, 1, 1)],
	"hero_riasa": ["riasa", Color(1, 1, 1)],
	"hero_ryogina": ["ryogina", Color(1, 1, 1)],
	"hero_ryukona": ["ryukona", Color(1, 1, 1)],
	"hero_shikiro": ["shikiro", Color(1, 1, 1)],
	"hero_yatoro": ["yatoro", Color(1, 1, 1)],
	"hero_acelerato": ["acelerato", Color(1, 1, 1)],
	"hero_adamo": ["adamo", Color(1, 1, 1)],
	"hero_baioneta": ["baioneta", Color(1, 1, 1)],
	"hero_biruso": ["biruso", Color(1, 1, 1)],
	"hero_champao": ["champao", Color(1, 1, 1)],
	"hero_garoro": ["garoro", Color(1, 1, 1)],
	"hero_gogeto": ["gogeto", Color(1, 1, 1)],
	"hero_kino": ["kino", Color(1, 1, 1)],
	"hero_miutu": ["miutu", Color(1, 1, 1)],
	"hero_mobu": ["mobu", Color(1, 1, 1)],
	"hero_obitaro": ["obitaro", Color(1, 1, 1)],
	"hero_palutina": ["palutina", Color(1, 1, 1)],
	"hero_reimuna": ["reimuna", Color(1, 1, 1)],
	"hero_rimuro": ["rimuro", Color(1, 1, 1)],
	"hero_sagaro": ["sagaro", Color(1, 1, 1)],
	"hero_sebastiano": ["sebastiano", Color(1, 1, 1)],
	"hero_tatsuyo": ["tatsuyo", Color(1, 1, 1)],
	"hero_vejito": ["vejito", Color(1, 1, 1)],
	"hero_vergilo": ["vergilo", Color(1, 1, 1)],
	"hero_zenono": ["zenono", Color(1, 1, 1)],
}
# Elenco completo aprovado (154): 54 anteriores + 100 do catalogo 20/raridade.
const APPROVED_IDS: Array = [
	"hero_gokun", "hero_naruko", "hero_ichiro", "hero_ninja_aprendiz", "hero_pirata_novato", "hero_guerreiro_ki",
	"hero_shinigami_aprendiz", "hero_cacador_novato", "hero_feiticeiro_aprendiz", "hero_gonn", "hero_renjiro", "hero_zoron",
	"hero_edu", "hero_rufio", "hero_jin", "hero_toran", "hero_goji", "hero_vejiro",
	"hero_gokun_is", "hero_saito", "enemy_sombra", "enemy_brutamontes", "enemy_veloz", "boss_celus",
	"boss_gokun_negro", "boss_sukun", "hero_tetsu", "hero_mira", "hero_zara", "hero_niko",
	"hero_luna", "hero_renzo", "hero_kaito", "hero_escanoro", "hero_sasuken", "hero_meliodo",
	"hero_aizeno", "hero_acer", "hero_erzana", "hero_killuo", "hero_astaro", "boss_obiton",
	"enemy_orochin", "boss_kaidon", "enemy_don_flamingo", "boss_yhwax", "enemy_grinjo", "boss_estaroso",
	"enemy_zeldrin", "boss_akazon", "enemy_susamara", "enemy_tojin", "boss_zamasun", "enemy_jirenon",
	"hero_alibaro", "hero_apuru", "hero_bartolo", "hero_blastuga", "hero_erisa", "hero_eujio",
	"hero_gengaro", "hero_hinara", "hero_inumaro", "hero_jaburo", "hero_kurino", "hero_lenali",
	"hero_mercuria", "hero_mistaro", "hero_miwana", "hero_ranmaro", "hero_ringoro", "hero_rubina",
	"hero_videla", "hero_yamaro", "hero_aijis", "hero_anina", "hero_armostrong", "hero_ayatoro",
	"hero_escaro", "hero_hassano", "hero_jairo", "hero_juzoro", "hero_kazukio", "hero_kloe",
	"hero_krorio", "hero_kulana", "hero_maia_das_chamas", "hero_nomuro", "hero_rafaelo", "hero_rohano",
	"hero_serpiko", "hero_shuno", "hero_tapiono", "hero_toruna", "hero_akamena", "hero_bakio",
	"hero_greninjo", "hero_gyomeio", "hero_hakuryo", "hero_hamana", "hero_kaitero", "hero_lukario",
	"hero_maskaro", "hero_metaro", "hero_mitsura", "hero_muijiro", "hero_natsuro", "hero_renjio",
	"hero_shishiro", "hero_suiryo", "hero_toumaro", "hero_ushiwaka", "hero_yujin", "hero_yusukio",
	"hero_aiorio", "hero_arimaro", "hero_artura", "hero_dezessete", "hero_emirio", "hero_hiruzeno",
	"hero_inuyasho", "hero_joniro", "hero_kamuso", "hero_kanekio", "hero_kujoro", "hero_leviro",
	"hero_merlina", "hero_pikolo", "hero_reilei", "hero_riasa", "hero_ryogina", "hero_ryukona",
	"hero_shikiro", "hero_yatoro", "hero_acelerato", "hero_adamo", "hero_baioneta", "hero_biruso",
	"hero_champao", "hero_garoro", "hero_gogeto", "hero_kino", "hero_miutu", "hero_mobu",
	"hero_obitaro", "hero_palutina", "hero_reimuna", "hero_rimuro", "hero_sagaro", "hero_sebastiano",
	"hero_tatsuyo", "hero_vejito", "hero_vergilo", "hero_zenono",
]


static func has_approved_sprite(hero_id: String) -> bool:
	# SPRITE_MAP tem exatamente os mesmos 154 ids (conferido em teste):
	# has() em Dictionary e O(1), na Array era varredura linear.
	return SPRITE_MAP.has(hero_id)


static var _manifest: Dictionary = {}
static var _frames_cache: Dictionary = {}
static var _frames_lru: Array = [] # bases, menos recente primeiro
static var _idle_frames_cache: Dictionary = {}
static var _idle_lru: Array = []
static var _thumb_cache: Dictionary = {}
static var _idle_bounds_cache: Dictionary = {}
static var _duration_cache: Dictionary = {}
static var _energy_cache: Dictionary = {}

## v1.9 (performance): teto de conjuntos COMPLETOS (7 animacoes) em
## cache. Os 41 juntos sao 1253 texturas / ~72,9 MiB de VRAM RGBA --
## a tela de elenco carregava todos e o cache nunca soltava nada,
## pesando no moto g05 e no Safari (limite de memoria de aba).
## Batalha usa no maximo 6 + cut-in; 14 cobre batalha + preview +
## invocacao com folga. Despejar do cache NAO quebra quem esta
## usando: o AnimatedSprite2D segura a referencia do SpriteFrames;
## so o proximo pedido recarrega do disco/PCK.
const MAX_CACHED_BASES: int = 14


static func cached_base_count() -> int:
	return _frames_cache.size()


static func _touch_lru(base: String) -> void:
	_frames_lru.erase(base)
	_frames_lru.append(base)
	while _frames_lru.size() > MAX_CACHED_BASES:
		var evicted: String = String(_frames_lru.pop_front())
		_frames_cache.erase(evicted)


static func _load_manifest() -> Dictionary:
	if not _manifest.is_empty():
		return _manifest
	var file: FileAccess = FileAccess.open(MANIFEST_PATH, FileAccess.READ)
	if file == null:
		push_error("manifest de sprites nao encontrado: " + MANIFEST_PATH)
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		_manifest = parsed
	return _manifest


static func base_for(hero_id: String) -> String:
	var entry: Array = SPRITE_MAP.get(hero_id, [])
	return String(entry[0]) if entry.size() > 0 else ""


static func tint_for(hero_id: String) -> Color:
	var entry: Array = SPRITE_MAP.get(hero_id, [])
	return entry[1] if entry.size() > 1 else Color(1, 1, 1)


static func hero_info(base: String) -> Dictionary:
	var heroes: Dictionary = _load_manifest().get("heroes", {})
	return heroes.get(base, {})


## SpriteFrames do conjunto base (cacheado; compartilhado entre instancias).
## Velocidade 60 fps e duracao do frame = ticks do .air (tempo real MUGEN).
static func sprite_frames(base: String) -> SpriteFrames:
	if _frames_cache.has(base):
		_touch_lru(base)
		return _frames_cache[base]
	var info: Dictionary = hero_info(base)
	if info.is_empty():
		return null
	var frames: SpriteFrames = SpriteFrames.new()
	frames.remove_animation("default")
	var animations: Dictionary = info.get("animations", {})
	# Mesmo arquivo aparece em varias animacoes (1440 referencias p/
	# 1253 PNGs): dedup local evita 187 idas ao ResourceLoader.
	var seen: Dictionary = {}
	for anim_name in animations.keys():
		var anim: Dictionary = animations[anim_name]
		frames.add_animation(String(anim_name))
		frames.set_animation_loop(String(anim_name), bool(anim.get("loop", false)))
		frames.set_animation_speed(String(anim_name), 60.0)
		for frame in anim.get("frames", []):
			var path: String = "res://assets/heroes/%s/%s" % [base, String(frame["file"])]
			if not seen.has(path):
				seen[path] = load(path)
			var texture: Texture2D = seen[path]
			if texture != null:
				frames.add_frame(String(anim_name), texture, float(frame["ticks"]))
	_frames_cache[base] = frames
	_touch_lru(base)
	return frames


## v1.9: SpriteFrames SO com o idle (cards do elenco, preview, fila).
## Idle dos 41 = 194 texturas / ~11,0 MiB contra 72,9 MiB do conjunto
## completo -- quem so mostra o personagem parado/animado no idle
## nao precisa pagar attack/special/ultimate/hurt/defeat/victory.
## Cache proprio com teto LRU desde a Rodada 6 (154 personagens).
## Rodada 6 (154 personagens): idle de todos = 761 texturas/28,4 MiB.
## Cache com teto LRU (48 bases ~ 8,8 MiB); quem esta na tela segura
## a referencia, despejar nao quebra. Lista do elenco usa thumb de
## 1 frame (idle_first_texture), nao o idle animado de 135 herois.
const MAX_CACHED_IDLE_BASES: int = 48


static func idle_cached_count() -> int:
	return _idle_frames_cache.size()


static func idle_frames(base: String) -> SpriteFrames:
	if _idle_frames_cache.has(base):
		_idle_lru.erase(base)
		_idle_lru.append(base)
		return _idle_frames_cache[base]
	var anim: Dictionary = hero_info(base).get("animations", {}).get("idle", {})
	if anim.is_empty():
		return null
	var frames: SpriteFrames = SpriteFrames.new()
	frames.remove_animation("default")
	frames.add_animation("idle")
	frames.set_animation_loop("idle", bool(anim.get("loop", true)))
	frames.set_animation_speed("idle", 60.0)
	for frame in anim.get("frames", []):
		var path: String = "res://assets/heroes/%s/%s" % [base, String(frame["file"])]
		var texture: Texture2D = load(path)
		if texture != null:
			frames.add_frame("idle", texture, float(frame["ticks"]))
	_idle_frames_cache[base] = frames
	_idle_lru.append(base)
	while _idle_lru.size() > MAX_CACHED_IDLE_BASES:
		_idle_frames_cache.erase(String(_idle_lru.pop_front()))
	return frames


## Textura de UM frame do idle carregando SO esse arquivo (thumb da
## lista de 135): nao monta o idle animado inteiro.
static func idle_first_texture(base: String) -> Texture2D:
	if _thumb_cache.has(base):
		return _thumb_cache[base]
	var anim: Dictionary = hero_info(base).get("animations", {}).get("idle", {})
	var frames_arr: Array = anim.get("frames", [])
	if frames_arr.is_empty():
		return null
	var tex: Texture2D = load("res://assets/heroes/%s/%s"
		% [base, String(frames_arr[0]["file"])])
	if tex != null:
		_thumb_cache[base] = tex
	return tex


## v1.9: textura de UM frame do idle (retrato/chip), sem montar o
## conjunto completo. Retorna a textura compartilhada do idle_frames.
static func idle_texture(hero_id: String, frame_index: int = 0) -> Texture2D:
	var base: String = base_for(hero_id)
	if base == "":
		return null
	var frames: SpriteFrames = idle_frames(base)
	if frames == null or frames.get_frame_count("idle") == 0:
		return null
	var idx: int = clampi(frame_index, 0, frames.get_frame_count("idle") - 1)
	return frames.get_frame_texture("idle", idx)


## Duracao real (segundos) de uma animacao, para a tela sincronizar o VFX.
static func animation_duration(base: String, anim_name: String) -> float:
	var key: String = base + "/" + anim_name
	if _duration_cache.has(key):
		return float(_duration_cache[key])
	var anim: Dictionary = hero_info(base).get("animations", {}).get(anim_name, {})
	var ticks: float = 0.0
	for frame in anim.get("frames", []):
		ticks += float(frame["ticks"])
	var duration: float = ticks / 60.0
	_duration_cache[key] = duration
	return duration


## Cor de energia/VFX por heroi (aura, projetil, raio): cor de identidade
## do heroi, clareada se for escura demais para brilhar na arena.
static func energy_color(hero_id: String) -> Color:
	if _energy_cache.has(hero_id):
		return _energy_cache[hero_id]
	var c: Color = Color.html(String(GameData.get_hero(hero_id).get("color", "#ffffff")))
	if c.get_luminance() < 0.25:
		c = c.lightened(0.5)
	_energy_cache[hero_id] = c
	return c


## Padronizacao pixel: NUNCA suavizar (LINEAR borrou tudo na v1.3).
## v1.7 (Felipe: "quero tudo padronizado"): altura de exibicao
## normalizada por personagem (manifest: target_height_px /
## idle_height_px = scale), ancora nos pes, NEAREST. A escala 3x fixa
## da v1.4 fazia o idle variar de 117 a 204 px na tela; agora o elenco
## inteiro fica na faixa de 158-196 px (estatura/pose), como na folha
## "depois" da auditoria de padronizacao.
static func texture_filter_for(hero_id: String) -> CanvasItem.TextureFilter:
	return CanvasItem.TEXTURE_FILTER_NEAREST


## Escala normalizada do manifest x exibicao (profundidade frente/
## fundo e chefao multiplicam por cima). Sem arredondar para inteiro:
## arredondar era o que despadronizava a altura entre personagens.
static func normalized_scale(info: Dictionary, display_scale: float) -> float:
	return float(info.get("scale", 3.0)) * display_scale


## Compat: nome antigo usado por outras telas/testes.
static func integer_scale(info: Dictionary, display_scale: float) -> float:
	return normalized_scale(info, display_scale)


## Retangulo REAL do corpo no idle (uniao dos frames idle, em px do
## canvas MUGEN). O canvas inteiro e bem maior que o corpo (espaco dos
## golpes: ex. shinigami 166x83 com corpo de 91x44) -- encaixar pelo
## canvas encolhe demais e encaixar por escala fixa CORTA o personagem
## no card (queixa do Felipe na v1.5). Quem mostra sprite parado
## (selecao, preview, cartas) encaixa por este retangulo.
static func idle_bounds(hero_id: String) -> Rect2:
	return idle_bounds_base(base_for(hero_id))


## idle_bounds direto pela base do manifest (forma evoluida ★3/★5
## tem base propria; o encaixe sem corte vale igual p/ ela).
static func idle_bounds_base(base: String) -> Rect2:
	if _idle_bounds_cache.has(base):
		return _idle_bounds_cache[base]
	var bounds: Rect2 = Rect2()
	# Rodada 1 (perf): retangulo pre-computado no manifest (uniao do
	# alfa dos frames idle). Antes a 1a abertura do elenco pagava
	# ~1,1 s de get_image()/get_used_rect() nos 41 herois so p/ medir
	# card. Fallback abaixo continua p/ manifest antigo/sem o campo.
	var pre: Array = hero_info(base).get("idle_bounds", [])
	if pre.size() == 4:
		bounds = Rect2(float(pre[0]), float(pre[1]),
			float(pre[2]), float(pre[3]))
		_idle_bounds_cache[base] = bounds
		return bounds
	# v1.9: SO o idle. Antes chamava sprite_frames() (7 animacoes) --
	# medir o card de um heroi carregava o conjunto inteiro dele, e o
	# elenco inteiro = 72,9 MiB de VRAM so para desenhar os cards.
	var frames: SpriteFrames = idle_frames(base) if base != "" else null
	if frames != null and frames.has_animation("idle"):
		for i in frames.get_frame_count("idle"):
			var texture: Texture2D = frames.get_frame_texture("idle", i)
			if texture == null:
				continue
			var used: Rect2 = Rect2(texture.get_image().get_used_rect())
			bounds = used if bounds.size == Vector2.ZERO else bounds.merge(used)
	_idle_bounds_cache[base] = bounds
	return bounds


## Maior escala que mantem o idle INTEIRO dentro da caixa com margem de
## seguranca dos dois lados. Escala inteira sempre que couber (pixel
## uniforme); caixa menor que o corpo em 1x usa a fracao exata do
## encaixe -- encolher um pouco e melhor que cortar cabeca/espada.
static func fit_scale(hero_id: String, box: Vector2,
		margin: float = 6.0) -> float:
	return fit_scale_base(base_for(hero_id), box, margin)


static func fit_scale_base(base: String, box: Vector2,
		margin: float = 6.0) -> float:
	var bounds: Rect2 = idle_bounds_base(base)
	if bounds.size.x <= 0.0 or bounds.size.y <= 0.0:
		return 1.0
	var avail: Vector2 = Vector2(maxf(8.0, box.x - margin * 2.0),
		maxf(8.0, box.y - margin * 2.0))
	var exact: float = minf(avail.x / bounds.size.x,
		avail.y / bounds.size.y)
	# v2.2.3: escala exata, sem floor inteiro -- floor fazia sprite
	# alto (Mercuria/Erisa/Byakuro) cair p/ 1x minúsculo na carta
	# enquanto sprite baixo ia p/ 3x. Altura final igual p/ todos.
	return exact


## Retangulo onde o idle e desenhado dentro da caixa (centrado na
## horizontal, pes encostados embaixo com a margem). E a prova de
## nao-corte: este retangulo sempre cabe na caixa com margem.
static func fit_rect(hero_id: String, box: Vector2,
		margin: float = 6.0) -> Rect2:
	return fit_rect_base(base_for(hero_id), box, margin)


static func fit_rect_base(base: String, box: Vector2,
		margin: float = 6.0) -> Rect2:
	var bounds: Rect2 = idle_bounds_base(base)
	var s: float = fit_scale_base(base, box, margin)
	var drawn: Vector2 = bounds.size * s
	return Rect2(Vector2((box.x - drawn.x) * 0.5, box.y - margin - drawn.y),
		drawn)
