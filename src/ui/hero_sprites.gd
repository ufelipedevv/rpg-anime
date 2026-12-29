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

# Todos os 26 personagens aprovados, cada um com o proprio sprite.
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
}
# 26 do elenco original + 8 originais v1.4 (dispensa do Felipe nesta etapa).
const APPROVED_IDS: Array = ["hero_gokun", "hero_naruko", "hero_ichiro", "hero_ninja_aprendiz", "hero_pirata_novato", "hero_guerreiro_ki", "hero_shinigami_aprendiz", "hero_cacador_novato", "hero_feiticeiro_aprendiz", "hero_gonn", "hero_renjiro", "hero_zoron", "hero_edu", "hero_rufio", "hero_jin", "hero_toran", "hero_goji", "hero_vejiro", "hero_gokun_is", "hero_saito", "enemy_sombra", "enemy_brutamontes", "enemy_veloz", "boss_celus", "boss_gokun_negro", "boss_sukun", "hero_tetsu", "hero_mira", "hero_zara", "hero_niko", "hero_luna", "hero_renzo", "hero_kaito"]


static func has_approved_sprite(hero_id: String) -> bool:
	return APPROVED_IDS.has(hero_id)


static var _manifest: Dictionary = {}
static var _frames_cache: Dictionary = {}
static var _idle_bounds_cache: Dictionary = {}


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
		return _frames_cache[base]
	var info: Dictionary = hero_info(base)
	if info.is_empty():
		return null
	var frames: SpriteFrames = SpriteFrames.new()
	frames.remove_animation("default")
	var animations: Dictionary = info.get("animations", {})
	for anim_name in animations.keys():
		var anim: Dictionary = animations[anim_name]
		frames.add_animation(String(anim_name))
		frames.set_animation_loop(String(anim_name), bool(anim.get("loop", false)))
		frames.set_animation_speed(String(anim_name), 60.0)
		for frame in anim.get("frames", []):
			var path: String = "res://assets/heroes/%s/%s" % [base, String(frame["file"])]
			var texture: Texture2D = load(path)
			if texture != null:
				frames.add_frame(String(anim_name), texture, float(frame["ticks"]))
	_frames_cache[base] = frames
	return frames


## Duracao real (segundos) de uma animacao, para a tela sincronizar o VFX.
static func animation_duration(base: String, anim_name: String) -> float:
	var anim: Dictionary = hero_info(base).get("animations", {}).get(anim_name, {})
	var ticks: float = 0.0
	for frame in anim.get("frames", []):
		ticks += float(frame["ticks"])
	return ticks / 60.0


## Cor de energia/VFX por heroi (aura, projetil, raio): cor de identidade
## do heroi, clareada se for escura demais para brilhar na arena.
static func energy_color(hero_id: String) -> Color:
	var c: Color = Color.html(String(GameData.get_hero(hero_id).get("color", "#ffffff")))
	if c.get_luminance() < 0.25:
		c = c.lightened(0.5)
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
	if _idle_bounds_cache.has(hero_id):
		return _idle_bounds_cache[hero_id]
	var bounds: Rect2 = Rect2()
	var base: String = base_for(hero_id)
	var frames: SpriteFrames = sprite_frames(base) if base != "" else null
	if frames != null and frames.has_animation("idle"):
		for i in frames.get_frame_count("idle"):
			var texture: Texture2D = frames.get_frame_texture("idle", i)
			if texture == null:
				continue
			var used: Rect2 = Rect2(texture.get_image().get_used_rect())
			bounds = used if bounds.size == Vector2.ZERO else bounds.merge(used)
	_idle_bounds_cache[hero_id] = bounds
	return bounds


## Maior escala que mantem o idle INTEIRO dentro da caixa com margem de
## seguranca dos dois lados. Escala inteira sempre que couber (pixel
## uniforme); caixa menor que o corpo em 1x usa a fracao exata do
## encaixe -- encolher um pouco e melhor que cortar cabeca/espada.
static func fit_scale(hero_id: String, box: Vector2,
		margin: float = 6.0) -> float:
	var bounds: Rect2 = idle_bounds(hero_id)
	if bounds.size.x <= 0.0 or bounds.size.y <= 0.0:
		return 1.0
	var avail: Vector2 = Vector2(maxf(8.0, box.x - margin * 2.0),
		maxf(8.0, box.y - margin * 2.0))
	var exact: float = minf(avail.x / bounds.size.x,
		avail.y / bounds.size.y)
	if exact >= 1.0:
		return float(maxi(1, int(floor(exact))))
	return exact


## Retangulo onde o idle e desenhado dentro da caixa (centrado na
## horizontal, pes encostados embaixo com a margem). E a prova de
## nao-corte: este retangulo sempre cabe na caixa com margem.
static func fit_rect(hero_id: String, box: Vector2,
		margin: float = 6.0) -> Rect2:
	var bounds: Rect2 = idle_bounds(hero_id)
	var s: float = fit_scale(hero_id, box, margin)
	var drawn: Vector2 = bounds.size * s
	return Rect2(Vector2((box.x - drawn.x) * 0.5, box.y - margin - drawn.y),
		drawn)
