extends RefCounted
## Sprites aprovados pelo Felipe (26/12/2026, "Padroniza") ligados no
## AnimationSlot. Frames extraidos dos packs MUGEN por
## v0.1/extrair-sprites-jogo.py -> assets/heroes/<heroi>/*.png + manifest.json.
##
## Padronizacao (altura-alvo do idle = 180 px de exibicao, ancora nos pes):
##   gokun  idle 49px  escala 3.6735  canvas 74x65   eixo (29,60)
##   naruko idle 117px escala 1.5385  canvas 157x137 eixo (61,125)
##   ichiro idle 109px escala 1.6514  canvas 184x154 eixo (80,142)
## Canvas unico por heroi com o eixo MUGEN (pes) em posicao fixa: todo frame
## de toda animacao compartilha a mesma ancora, ninguem flutua nem pula.
##
## Heroi sem pack proprio (comuns/incomuns/etc. e inimigos da arena) reusa um
## dos 3 conjuntos aprovados com recolor (plano: generico usa sprite
## recolorido; inimigo usa paleta sombria). Sprite NOVO continua exigindo
## previa aprovada pelo Felipe antes de entrar.

const MANIFEST_PATH: String = "res://assets/heroes/manifest.json"
const GameData = preload("res://src/data/game_data.gd")

# hero_id -> [conjunto base, tint]. Sem tint = cor original do pack.
const SPRITE_MAP: Dictionary = {
	"hero_gokun": ["gokun", Color(1, 1, 1)],
	"hero_naruko": ["naruko", Color(1, 1, 1)],
	"hero_ichiro": ["ichiro", Color(1, 1, 1)],
	"hero_ninja_aprendiz": ["naruko", Color(0.75, 0.85, 1.0)],
	"hero_pirata_novato": ["ichiro", Color(1.0, 0.8, 0.65)],
	"hero_guerreiro_ki": ["gokun", Color(0.85, 0.95, 1.0)],
	"hero_shinigami_aprendiz": ["ichiro", Color(0.8, 0.8, 0.95)],
	"hero_cacador_novato": ["gokun", Color(0.8, 1.0, 0.8)],
	"hero_feiticeiro_aprendiz": ["naruko", Color(0.9, 0.75, 1.0)],
	"hero_gonn": ["gokun", Color(0.75, 1.0, 0.75)],
	"hero_renjiro": ["ichiro", Color(1.0, 0.7, 0.6)],
	"hero_zoron": ["ichiro", Color(0.7, 1.0, 0.85)],
	"hero_edu": ["naruko", Color(1.0, 0.75, 0.75)],
	"hero_rufio": ["gokun", Color(1.0, 0.75, 0.75)],
	"hero_jin": ["ichiro", Color(0.75, 0.7, 1.0)],
	"hero_toran": ["ichiro", Color(0.85, 0.8, 1.0)],
	"hero_goji": ["gokun", Color(0.8, 0.85, 1.0)],
	"hero_vejiro": ["gokun", Color(0.8, 0.75, 1.0)],
	"hero_gokun_is": ["gokun", Color(1.15, 1.15, 1.25)],
	"hero_saito": ["naruko", Color(1.1, 1.05, 0.8)],
	# Inimigos: mesmo sprite, paleta sombria (modulate escuro azulado).
	"enemy_veloz": ["naruko", Color(0.55, 0.60, 0.88)],
	"enemy_sombra": ["ichiro", Color(0.50, 0.53, 0.80)],
	"enemy_brutamontes": ["gokun", Color(0.68, 0.56, 0.72)],
}

static var _manifest: Dictionary = {}
static var _frames_cache: Dictionary = {}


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


## Cor de energia/VFX por heroi (aura, projetil, raio).
static func energy_color(hero_id: String) -> Color:
	match base_for(hero_id):
		"gokun":
			return Color.html("#ffb02e")
		"naruko":
			return Color.html("#3fa7ff")
		"ichiro":
			return Color.html("#b45cff")
	return Color.html(String(GameData.get_hero(hero_id).get("color", "#ffffff")))
