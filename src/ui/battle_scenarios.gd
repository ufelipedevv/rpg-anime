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
##
## EXPANSAO (v1.9, design): a Torre nao e mais um cenario so com a cor
## da runa trocando -- cada faixa de 10 andares e um REINO (ceu, astro,
## chao e atmosfera proprios, 8 reinos em ciclo = 80 andares ate o ceu
## repetir, e mesmo assim a microvariacao por andar muda rochas,
## cristais e runas). E ha cenarios prontos p/ conteudo novo sem mexer
## na UI: capitulo 4 (cidade suspensa + guardiao), modo raid/coop
## (portal) e modo treino/dojo -- for_context ja reconhece esses
## contextos; basta a frente de conteudo criar as fases/modos.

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
	# vilões por arcos (catalogo aprovado): cenario MUGEN do tema
	"boss_obiton": "mugen_camara_pilares",
	"boss_kaidon": "torre_chefao",
	"boss_yhwax": "torre_chefao",
	"boss_estaroso": "torre_chefao",
	"boss_akazon": "mugen_floresta_profunda",
	"boss_zamasun": "mugen_arena_celus",
}
const BOSS_ACCENT: Dictionary = {
	"boss_celus": "#43d17c",
	"boss_gokun_negro": "#ff4a4a",
	"boss_sukun": "#ff5a3a",
	"boss_obiton": "#b45cff",
	"boss_kaidon": "#35d6ff",
	"boss_yhwax": "#7ad8ff",
	"boss_estaroso": "#ff7ab0",
	"boss_akazon": "#ff5a3a",
	"boss_zamasun": "#7ad8c8",
}

## Faixa da Torre (a cada 10 andares) -> cor das runas/cristais.
const TOWER_BAND_COLORS: Array = ["#35d6ff", "#f5b921", "#b45cff", "#ff5a3a"]

## Cenarios da EXPANSAO (v1.9): fora do catalogo principal de proposito
## (o teste do catalogo segue valendo p/ os 10 atuais), mas a arena ja
## desenha todos e for_context ja roteia capitulo 4 / raid / treino.
const EXPANSION_CATALOG: Dictionary = {
	"cap4_cidade_suspensa": {
		"name": "Cidade Suspensa",
		"where": "Capítulo 4 — O Céu Partido (proposta)",
		"desc": "Ilhas-cidade com torres e pontes, cachoeiras caindo no vazio e pétalas no vento.",
	},
	"chefao_guardiao_ceu": {
		"name": "Portão do Guardião",
		"where": "Chefão do Capítulo 4 (proposta)",
		"desc": "Anel-portão partido sobre a cidade inclinada, raios pixel e cinzas subindo.",
	},
	"raid_portal": {
		"name": "Portal da Raid",
		"where": "Modo Raid / co-op (proposta)",
		"desc": "Portal rúnico gigante entre as equipes, estilhaços flutuantes e anéis no chão.",
	},
	"dojo_amanhecer": {
		"name": "Dojô do Amanhecer",
		"where": "Modo Treino (proposta)",
		"desc": "Dojô de madeira com portas acesas, bambuzal, cerejeira e chão de tábuas.",
	},
}

## Reinos da Torre: um ceu por faixa de 10 andares, ciclo de 8 (80
## andares). A cor da runa continua ciclando a cada 4 faixas
## (tower_band_color); o reino muda ceu/astro/chao/atmosfera, entao o
## andar 43 nao parece o andar 3 mesmo com a runa ciano de volta.
## celestial: lua | sol | eclipse | eclipse_partido | crescente.
## ground: runico | rachado | lajes. mote: modo das particulas
## ambiente (ver Motes em arena_background.gd).
const TOWER_REALMS: Array = [
	{"id": "ceu_ciano", "name": "Céu Ciano",
		"sky": ["#05081f", "#101a44", "#24356e", "#4a3a7d"],
		"celestial": "lua", "ground": "runico", "mote": "runa",
		"cloud": "#8aa8e0", "rock": "#2a3c78", "rock_top": "#46599c"},
	{"id": "aurora_dourada", "name": "Aurora Dourada",
		"sky": ["#140f33", "#3d2560", "#8a4470", "#ffb36b"],
		"celestial": "sol", "ground": "runico", "mote": "poeira",
		"cloud": "#e8a88a", "rock": "#4a3468", "rock_top": "#75588c"},
	{"id": "vazio_roxo", "name": "Vazio Roxo",
		"sky": ["#0a0626", "#24104e", "#471a6e", "#6e2a7d"],
		"celestial": "eclipse", "ground": "runico", "mote": "runa",
		"cloud": "#5e4a99", "rock": "#33245e", "rock_top": "#523e84"},
	{"id": "brasa_vermelha", "name": "Brasa Vermelha",
		"sky": ["#160a1e", "#3d1230", "#7d2440", "#c95a36"],
		"celestial": "sol", "ground": "rachado", "mote": "brasa",
		"cloud": "#8a5a5e", "rock": "#47204f", "rock_top": "#7d3a5e"},
	{"id": "mar_esmeralda", "name": "Mar de Nuvens Esmeralda",
		"sky": ["#041c26", "#0d3d4a", "#176e66", "#4aa88a"],
		"celestial": "lua", "ground": "runico", "mote": "nevoa",
		"cloud": "#8ad8c2", "rock": "#17424a", "rock_top": "#2e6e66"},
	{"id": "crepusculo_rosa", "name": "Crepúsculo Rosa",
		"sky": ["#1e1038", "#4a2560", "#a04a72", "#ff9a7a"],
		"celestial": "sol", "ground": "lajes", "mote": "petala",
		"cloud": "#e8a0b8", "rock": "#4a2c5e", "rock_top": "#75507d"},
	{"id": "noite_profunda", "name": "Noite Profunda",
		"sky": ["#02040f", "#08122e", "#122452", "#24356e"],
		"celestial": "crescente", "ground": "runico", "mote": "neve",
		"cloud": "#5e78b8", "rock": "#1c2a52", "rock_top": "#36497d"},
	{"id": "eclipse_carmesim", "name": "Eclipse Carmesim",
		"sky": ["#0d0518", "#2e0f2e", "#5e1a3a", "#99303a"],
		"celestial": "eclipse_partido", "ground": "rachado",
		"mote": "cinza", "cloud": "#6e3a4a", "rock": "#33163d",
		"rock_top": "#5e2c52"},
]


## ------------------------------------------------------------------
## CENARIO EXTERNO MUGEN (suporte tecnico v1.9, ordem do gerente
## Stanley): NENHUM cenario externo entra ainda -- o catalogo com
## previas reais vai p/ aprovacao dele antes. O que existe e o
## suporte: registro vazio + formato + validacao. Quando um cenario
## for aprovado, basta registrar a definicao aqui (ou chamar
## ArenaBackground.set_external_stage direto) que ele vira fundo de
## batalha com camadas, escala, chao ancorado e veu de legibilidade
## (desenho em arena_background.gd, _draw_external_stage).
##
## Formato da definicao (Dictionary):
## {
##   "id": "mugen_nome_unico", "name": "Nome exibido",
##   "inspiration": "anime/obra de origem (declarada)",
##   "author": "autor do stage", "source": "url/pack de origem",
##   "license": "licenca/termos registrados",
##   "accent": "#35d6ff",          # cor dos pads/emblema
##   "veil": 0.22,                 # veu escuro 0..0.6 (legibilidade)
##   "ground_y": 0.78,             # linha do chao NA IMAGEM (0..1):
##                                 # ancora nos pes da fileira de tras
##   "focus_x": 0.5,               # centro de interesse horizontal
##   "mote": ["#ffe6bb", "poeira", 24],  # atmosfera (opcional)
##   "layers": [                   # 1..4 camadas, fundo -> frente
##     {"texture": "res://assets/stages/x/fundo.png",
##      "parallax": 0.0,           # 0=longe, 1=perto (escala/offset)
##      "alpha": 1.0, "offset_y": 0.0},
##     {"texture": "res://assets/stages/x/frente.png",
##      "parallax": 1.0, "foreground": true}  # alpha PNG nos cantos
##   ],
##   "animated": {                 # opcional, 1 elemento animado
##     "texture": "res://assets/stages/x/cachoeira.png",
##     "frame_w": 64, "frame_h": 128, "frames": 6, "fps": 8,
##     "pos": [0.5, 0.45], "scale": 2.0}
## }
## Orcamento (moto g05): textura <= 2048x1152 por camada, <= 4
## camadas, filtro NEAREST (padrao do projeto), sem redraw por
## frame -- so o elemento animado redesenha, no fps dele (<= 10).
## Cenarios MUGEN do catalogo aprovado (gerente Stanley/Felipe,
## 29/12/2026): textura unica 1280x720 pre-renderizada, 1 draw call,
## ground_y conferido no recorte (pes ancorados, ninguem flutua),
## veu de legibilidade e sombra/pads da arena por cima.
const EXTERNAL_STAGES: Dictionary = {
	"mugen_arena_celus": {
		"id": "mugen_arena_celus", "name": "Arena dos Jogos do Celus",
		"inspiration": "Dragon Ball — Cell Games Arena",
		"author": "não creditado no .def (Jump Stars Ultimate Battle)",
		"source": "archive.org — pack de fã MUGEN",
		"license": "pack de fã gratuito sem licença declarada; jogo de fã sem monetização, autor creditado",
		"accent": "#43d17c", "veil": 0.22, "ground_y": 0.833, "focus_x": 0.5,
		"mote": ["#c8ffb0", "poeira", 14],
		"layers": [{"texture": "res://assets/stages/arena-celus/fundo.png", "parallax": 0.0}],
	},
	"mugen_vila_folha": {
		"id": "mugen_vila_folha", "name": "Vila da Folha",
		"inspiration": "Naruto — Konoha",
		"author": "Alexei Roschak (kenshinx0)",
		"source": "pack de fã MUGEN (MediaFire)",
		"license": "pack de fã gratuito sem licença declarada; jogo de fã sem monetização, autor creditado",
		"accent": "#ffb02e", "veil": 0.18, "ground_y": 0.80, "focus_x": 0.5,
		"mote": ["#ffe9b0", "petala", 16],
		"layers": [{"texture": "res://assets/stages/vila-da-folha/fundo.png", "parallax": 0.0}],
	},
	"mugen_camara_pilares": {
		"id": "mugen_camara_pilares", "name": "Câmara dos Pilares da Vila da Folha",
		"inspiration": "Naruto — câmara dos pilares (chefão Obiton)",
		"author": "Sebastian",
		"source": "pack de fã MUGEN (MediaFire)",
		"license": "pack de fã gratuito sem licença declarada; jogo de fã sem monetização, autor creditado",
		"accent": "#b45cff", "veil": 0.22, "ground_y": 0.778, "focus_x": 0.5,
		"mote": ["#d8b0ff", "cinza", 14],
		"layers": [{"texture": "res://assets/stages/camara-pilares/fundo.png", "parallax": 0.0}],
	},
	"mugen_esconderijo_floresta": {
		"id": "mugen_esconderijo_floresta", "name": "Esconderijo da Floresta",
		"inspiration": "Naruto — esconderijo (elite Orochin)",
		"author": "Sebastian",
		"source": "pack de fã MUGEN (MediaFire)",
		"license": "pack de fã gratuito sem licença declarada; jogo de fã sem monetização, autor creditado",
		"accent": "#7ad88a", "veil": 0.15, "ground_y": 0.942, "focus_x": 0.5,
		"mote": ["#b0ffc8", "esporo", 16],
		"layers": [{"texture": "res://assets/stages/esconderijo-floresta/fundo.png", "parallax": 0.0}],
	},
	"mugen_floresta_profunda": {
		"id": "mugen_floresta_profunda", "name": "Floresta Profunda",
		"inspiration": "Demon Slayer — floresta da seleção",
		"author": "Alexei Roschak (kenshinx0)",
		"source": "pack de fã MUGEN (MediaFire)",
		"license": "pack de fã gratuito sem licença declarada; jogo de fã sem monetização, autor creditado",
		"accent": "#ffb02e", "veil": 0.20, "ground_y": 0.833, "focus_x": 0.5,
		"mote": ["#ffd8a0", "esporo", 18],
		"layers": [{"texture": "res://assets/stages/floresta-profunda/fundo.png", "parallax": 0.0}],
	},
	"mugen_santuario_malevolente": {
		"id": "mugen_santuario_malevolente", "name": "Santuário Malevolente",
		"inspiration": "Jujutsu Kaisen — Fukuma Mizushi (Sukun)",
		"author": "Joey Jostar",
		"source": "pack de fã MUGEN (MediaFire)",
		"license": "pack de fã gratuito sem licença declarada; jogo de fã sem monetização, autor creditado",
		"accent": "#ff5a3a", "veil": 0.12, "ground_y": 0.75, "focus_x": 0.5,
		"mote": ["#ffb0a0", "brasa", 16],
		"layers": [{"texture": "res://assets/stages/santuario-malevolente/fundo.png", "parallax": 0.0}],
	},
	"mugen_escola_jujutsu": {
		"id": "mugen_escola_jujutsu", "name": "Escola Jujutsu de Tóquio",
		"inspiration": "Jujutsu Kaisen — escola (elite Tojin)",
		"author": "Mugen Gamer",
		"source": "pack de fã MUGEN HD (MediaFire)",
		"license": "pack de fã gratuito sem licença declarada; jogo de fã sem monetização, autor creditado",
		"accent": "#35d6ff", "veil": 0.15, "ground_y": 0.92, "focus_x": 0.5,
		"mote": ["#b0e8ff", "poeira", 12],
		"layers": [{"texture": "res://assets/stages/escola-jujutsu/fundo.png", "parallax": 0.0}],
	},
	"mugen_cidade_exame": {
		"id": "mugen_cidade_exame", "name": "Cidade do Exame",
		"inspiration": "Hunter x Hunter — cidade do exame Hunter",
		"author": "danteg9",
		"source": "pack de fã MUGEN HD (MediaFire)",
		"license": "pack de fã gratuito sem licença declarada; jogo de fã sem monetização, autor creditado",
		"accent": "#f5b921", "veil": 0.18, "ground_y": 0.82, "focus_x": 0.5,
		"mote": ["#ffe9b0", "poeira", 14],
		"layers": [{"texture": "res://assets/stages/cidade-do-exame/fundo.png", "parallax": 0.0}],
	},
	"mugen_ilha_baleia": {
		"id": "mugen_ilha_baleia", "name": "Ilha da Baleia",
		"inspiration": "Hunter x Hunter — Ilha da Baleia",
		"author": "danteg9",
		"source": "pack de fã MUGEN HD (MediaFire)",
		"license": "pack de fã gratuito sem licença declarada; jogo de fã sem monetização, autor creditado",
		"accent": "#35d6ff", "veil": 0.15, "ground_y": 0.81, "focus_x": 0.5,
		"mote": ["#b0f0ff", "petala", 14],
		"layers": [{"texture": "res://assets/stages/ilha-da-baleia/fundo.png", "parallax": 0.0}],
	},
}

const EXTERNAL_MAX_LAYERS: int = 4
const EXTERNAL_MAX_TEXTURE: int = 2048
const MOTE_MODES: Array = ["poeira", "brasa", "esporo", "cinza",
	"petala", "neve", "nevoa", "runa"]


## Valida uma definicao de cenario externo. Devolve lista de erros
## (vazia = valida). Nao carrega textura: so confere o formato, p/
## a frente do catalogo validar antes de baixar/integrar.
static func validate_external_stage(def: Dictionary) -> Array:
	var errors: Array = []
	for field in ["id", "name", "inspiration", "author", "source",
			"license"]:
		if String(def.get(field, "")) == "":
			errors.append("campo obrigatorio vazio: " + field)
	var layers: Array = def.get("layers", [])
	if layers.is_empty() or layers.size() > EXTERNAL_MAX_LAYERS:
		errors.append("layers deve ter 1..%d camadas"
			% EXTERNAL_MAX_LAYERS)
	for i in layers.size():
		var layer: Dictionary = layers[i]
		if String(layer.get("texture", "")) == "":
			errors.append("camada %d sem texture" % i)
		var parallax: float = float(layer.get("parallax", 0.0))
		if parallax < 0.0 or parallax > 1.0:
			errors.append("camada %d parallax fora de 0..1" % i)
	var ground_y: float = float(def.get("ground_y", 0.78))
	if ground_y < 0.45 or ground_y > 0.95:
		errors.append("ground_y fora de 0.45..0.95 (chao ilegivel)")
	var veil: float = float(def.get("veil", 0.22))
	if veil < 0.0 or veil > 0.6:
		errors.append("veil fora de 0..0.6")
	if def.has("mote"):
		var mote: Array = def["mote"]
		if mote.size() != 3 or not MOTE_MODES.has(String(mote[1])):
			errors.append("mote deve ser [cor, modo valido, qtd]")
	if def.has("animated"):
		var anim: Dictionary = def["animated"]
		if String(anim.get("texture", "")) == "" \
				or int(anim.get("frames", 0)) < 2 \
				or int(anim.get("frame_w", 0)) <= 0 \
				or int(anim.get("frame_h", 0)) <= 0:
			errors.append("animated incompleto (texture/frames/frame_w/h)")
		if float(anim.get("fps", 8.0)) > 10.0:
			errors.append("animated fps acima de 10 (orcamento)")
	return errors


static func is_scenario(scenario_id: String) -> bool:
	return CATALOG.has(scenario_id) \
		or EXPANSION_CATALOG.has(scenario_id) \
		or EXTERNAL_STAGES.has(scenario_id)


static func scenario_name(scenario_id: String) -> String:
	if CATALOG.has(scenario_id):
		return String(CATALOG[scenario_id]["name"])
	if EXPANSION_CATALOG.has(scenario_id):
		return String(EXPANSION_CATALOG[scenario_id]["name"])
	if EXTERNAL_STAGES.has(scenario_id):
		return String(EXTERNAL_STAGES[scenario_id].get("name",
			scenario_id))
	return String(CATALOG[CLASSIC]["name"])


## Todos os ids desenhaveis (10 atuais + expansao), p/ capturas/testes.
static func all_scenario_ids() -> Array:
	var ids: Array = CATALOG.keys()
	ids.append_array(EXPANSION_CATALOG.keys())
	ids.append_array(EXTERNAL_STAGES.keys())
	return ids


## Cor das runas do topo conforme a faixa de 10 andares (1-9 ciano,
## 10-19 ouro, 20-29 roxo, 30+ vermelho, depois cicla).
static func tower_band_color(floor_number: int) -> String:
	var band: int = maxi(0, floor_number) / 10
	return String(TOWER_BAND_COLORS[band % TOWER_BAND_COLORS.size()])


## Indice do reino da faixa (0-7, ciclo de 80 andares).
static func tower_realm_index(floor_number: int) -> int:
	var band: int = maxi(0, floor_number) / 10
	return band % TOWER_REALMS.size()


static func tower_realm(floor_number: int) -> Dictionary:
	return TOWER_REALMS[tower_realm_index(floor_number)]


## Semente determinista por andar: microvariacao (posicao das rochas,
## cristais, rotacao das runas, nuvens) sem repetir igual a cada
## andar e sem sorteio em tempo de execucao (mesmo andar, mesmo ceu).
static func tower_seed(floor_number: int) -> int:
	var f: int = maxi(1, floor_number)
	return (f * 2654435761) % 2147483647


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
	# Cenario explicito do arco/no (catalogo aprovado) vence o padrao.
	var explicit: String = String(context.get("scenario_id", ""))
	if explicit != "" and is_scenario(explicit):
		return explicit
	match mode:
		"raid", "coop", "evento_raid":
			return "raid_portal"
		"training", "treino", "dojo":
			return "dojo_amanhecer"
		"survival", "sobrevivencia":
			# Hunter x Hunter: exame nas ondas, Ilha da Baleia no chefão.
			return "mugen_ilha_baleia" if is_boss else "mugen_cidade_exame"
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
				"cap4":
					# A Lua Vermelha: Vila da Folha; elite no
					# esconderijo; chefão cai no BOSS_SCENARIO acima.
					if bool(context.get("elite", false)):
						return "mugen_esconderijo_floresta"
					if not enemies.is_empty():
						return "mugen_vila_folha"
					return "chefao_guardiao_ceu" if is_boss \
						else "cap4_cidade_suspensa"
				"cap5", "cap6", "cap7":
					# Sem stage MUGEN aprovado (OP/Bleach/Nanatsu):
					# procedural do chefão/elite segura o tema.
					return "torre_chefao" if is_boss else "torre_elite"
				"cap8":
					return "mugen_floresta_profunda"
				"cap9":
					return "mugen_arena_celus"
			return CLASSIC
		_:
			return CLASSIC
