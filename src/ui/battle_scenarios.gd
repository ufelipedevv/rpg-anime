extends RefCounted
## Catalogo e selecao dos CENARIOS DE BATALHA (v1.7, pedido do Felipe).
##
## Cada contexto de batalha tem cenario pixel proprio, na identidade da
## casa (azul-marinho / ouro / ciano), desenhado em arena_background.gd
## (set_scenario). Menu/hub/colecao/invocacao continuam com as variantes
## de paleta da arena classica -- cenario novo e so da batalha.
##
## Selecao (for_context, funcao pura e testavel):
## - batalha rapida            -> arena_classica (arena do por do sol)
## - capitulo 1 (fases)        -> cap1_portao      (portao da arena)
## - chefao Celus              -> chefao_celus     (nucleo da arena)
## - capitulo 2 (fases)        -> cap2_eclipse     (eclipse roxo)
## - chefao Gokun Negro        -> chefao_gokun_negro (eclipse partido)
## - capitulo 3 (fases)        -> cap3_santuario   (santuario maldito)
## - chefao Sukun              -> chefao_sukun     (santuario do rei)
## - Torre (andar comum)       -> torre_topo       (acima das nuvens;
##                                runas mudam de cor a cada 10 andares)
## - Torre elite (5, 15, ...)  -> torre_elite      (topo dourado)
## - Torre chefao (10, 20...)  -> torre_chefao     (trono do andar,
##                                cristal na cor do chefao da rotacao)
## Contexto desconhecido/incompleto cai na arena_classica (nunca quebra).

const CLASSIC: String = "arena_classica"

const CATALOG: Dictionary = {
	"arena_classica": {
		"name": "Arena Clássica",
		"where": "Batalha Rápida",
		"desc": "Arena de pedra ao pôr do sol, arquibancada e braseiros.",
	},
	"cap1_portao": {
		"name": "Portão da Arena",
		"where": "Capítulo 1 — A Arena Desperta",
		"desc": "Amanhecer azul-marinho, portão de pedra e ouro, bandeiras e montanhas.",
	},
	"chefao_celus": {
		"name": "Núcleo da Arena",
		"where": "Chefão do Capítulo 1 — Celus",
		"desc": "Casulo-núcleo rachado brilhando em verde, raízes e esporos no chão rachado.",
	},
	"cap2_eclipse": {
		"name": "Eclipse Roxo",
		"where": "Capítulo 2 — O Herói Negro",
		"desc": "Lua negra com anel dourado, ruínas flutuantes e runas ciano.",
	},
	"chefao_gokun_negro": {
		"name": "Eclipse Partido",
		"where": "Chefão do Capítulo 2 — Gokun Negro",
		"desc": "Anel do eclipse quebrado em vermelho, ilhas inclinadas e brasas.",
	},
	"cap3_santuario": {
		"name": "Santuário Maldito",
		"where": "Capítulo 3 — O Rei das Maldições",
		"desc": "Torii escuro, lanternas de pedra acesas, árvores mortas e névoa baixa.",
	},
	"chefao_sukun": {
		"name": "Santuário do Rei",
		"where": "Chefão do Capítulo 3 — Sukun",
		"desc": "Escadaria e pavilhão do trono sob lua vermelha, fileiras de velas.",
	},
	"torre_topo": {
		"name": "Topo da Torre",
		"where": "Torre Infinita — andar comum",
		"desc": "Disco rúnico acima das nuvens; a cor das runas sobe a cada 10 andares.",
	},
	"torre_elite": {
		"name": "Topo Dourado",
		"where": "Torre Infinita — andar de elite",
		"desc": "Anel dourado gigante atrás do disco e cristais de ouro.",
	},
	"torre_chefao": {
		"name": "Trono do Andar",
		"where": "Torre Infinita — andar de chefão",
		"desc": "Eclipse sobre o topo e cristal gigante na cor do chefão do andar.",
	},
}

## Chefao (capitulo ou rotacao da Torre) -> cenario/cor de destaque.
const BOSS_SCENARIO: Dictionary = {
	"boss_celus": "chefao_celus",
	"boss_gokun_negro": "chefao_gokun_negro",
	"boss_sukun": "chefao_sukun",
}
const BOSS_ACCENT: Dictionary = {
	"boss_celus": "#43d17c",
	"boss_gokun_negro": "#ff4a4a",
	"boss_sukun": "#ff5a3a",
}

## Faixa da Torre (a cada 10 andares) -> cor das runas/cristais.
const TOWER_BAND_COLORS: Array = ["#35d6ff", "#f5b921", "#b45cff", "#ff5a3a"]


static func is_scenario(scenario_id: String) -> bool:
	return CATALOG.has(scenario_id)


static func scenario_name(scenario_id: String) -> String:
	return String(CATALOG.get(scenario_id, CATALOG[CLASSIC])["name"])


## Cor das runas do topo conforme a faixa de 10 andares (1-9 ciano,
## 10-19 ouro, 20-29 roxo, 30+ vermelho, depois cicla).
static func tower_band_color(floor_number: int) -> String:
	var band: int = maxi(0, floor_number) / 10
	return String(TOWER_BAND_COLORS[band % TOWER_BAND_COLORS.size()])


static func boss_accent(boss_id: String) -> String:
	return String(BOSS_ACCENT.get(boss_id, "#f5b921"))


## O coracao da frente: contexto da batalha -> cenario. Aceita o
## dicionario que a UI ja monta (mode/node_id/chapter_id/floor/boss/
## elite/enemies) e nunca devolve id fora do catalogo.
static func for_context(context: Dictionary) -> String:
	var mode: String = String(context.get("mode", "quick"))
	var enemies: Array = context.get("enemies", [])
	var boss_id: String = String(enemies[0]) if not enemies.is_empty() else ""
	var is_boss: bool = bool(context.get("boss", false)) \
		or BOSS_SCENARIO.has(boss_id)
	match mode:
		"tower":
			if is_boss:
				return "torre_chefao"
			if bool(context.get("elite", false)):
				return "torre_elite"
			return "torre_topo"
		"chapter":
			if is_boss and BOSS_SCENARIO.has(boss_id):
				return String(BOSS_SCENARIO[boss_id])
			var chapter_id: String = String(context.get("chapter_id", ""))
			if chapter_id == "":
				# Contextos antigos so trazem o no (cap1_1, cap2_boss...).
				chapter_id = String(context.get("node_id", "")).split("_")[0]
			match chapter_id:
				"cap1":
					return "cap1_portao"
				"cap2":
					return "cap2_eclipse"
				"cap3":
					return "cap3_santuario"
			return CLASSIC
		_:
			return CLASSIC
