extends RefCounted
## Dados do jogo FORA das cenas (arquitetura pronta para online futuro).
##
## Regras:
## - Todo herói, habilidade e item tem ID estavel (string). ID nunca muda depois
##   de publicado: save e, no futuro, servidor referenciam o ID, não o nome.
## - Nomes sao ficticios (jogo de fa gratuito, sem monetizacao).
## - Nenhum dado aqui referencia sprite/animação (o mapa visual vive em
##   src/ui/hero_sprites.gd). Sprite novo so entra depois que o Felipe ver a
##   previa e aprovar (regra fixa dele); os 3 iniciais foram aprovados em
##   26/12/2026. O campo "color" e a cor de identidade/VFX do heroi.

# ---------------------------------------------------------------- raridades
# Ordem crescente. Chances da invocação somam 100 (conferido em teste).
const RARITY_ORDER: Array = ["comum", "incomum", "raro", "mitico", "lendario"]
const RARITIES: Dictionary = {
	"comum": {"name": "Comum", "chance": 55.0, "color": "#9aa0a6"},
	"incomum": {"name": "Incomum", "chance": 27.0, "color": "#43d17c"},
	"raro": {"name": "Raro", "chance": 12.0, "color": "#3fa7ff"},
	"mitico": {"name": "Mítico", "chance": 5.0, "color": "#b45cff"},
	"lendario": {"name": "Lendário", "chance": 1.0, "color": "#f5b921"},
}
# Pity: garantia NO MAXIMO na invocação de numero limite
# (ex.: raro+ garantido ate a 10a invocação sem raro+).
const PITY_LIMITS: Dictionary = {"raro": 10, "mitico": 30, "lendario": 80}
const SUMMON_COST_CRYSTALS: int = 10
const VICTORY_CRYSTALS: int = 30
const STARTING_CRYSTALS: int = 100

# --------------------------------------------------------------- habilidades
# kind: basic (gera energia) / special (gasta) / ultimate (100) / defend.
# target: single / all_enemies / self.
const ABILITIES: Dictionary = {
	"ability_basic": {
		"id": "ability_basic", "kind": "basic", "power": 1.0,
		"energy_gain": 25, "energy_cost": 0, "target": "single",
	},
	"ability_special_single": {
		"id": "ability_special_single", "kind": "special", "power": 1.8,
		"energy_gain": 0, "energy_cost": 30, "target": "single",
	},
	"ability_special_area": {
		"id": "ability_special_area", "kind": "special", "power": 1.1,
		"energy_gain": 0, "energy_cost": 35, "target": "all_enemies",
	},
	"ability_ultimate_single": {
		"id": "ability_ultimate_single", "kind": "ultimate", "power": 3.2,
		"energy_gain": 0, "energy_cost": 100, "target": "single",
	},
	"ability_ultimate_area": {
		"id": "ability_ultimate_area", "kind": "ultimate", "power": 2.0,
		"energy_gain": 0, "energy_cost": 100, "target": "all_enemies",
	},
	"ability_defend": {
		"id": "ability_defend", "kind": "defend", "power": 0.0,
		"energy_gain": 20, "energy_cost": 0, "target": "self",
	},
}

# -------------------------------------------------------------------- itens
# IDs estaveis ja reservados; uso em batalha entra em versão seguinte.
const ITEMS: Dictionary = {
	"item_cura": {"id": "item_cura", "name": "Poção de Cura", "heal": 120},
	"item_energia": {"id": "item_energia", "name": "Cristal de Energia", "energy": 50},
	"item_revive": {"id": "item_revive", "name": "Pena de Retorno", "revive_hp_percent": 30},
}

# -------------------------------------------------------------------- heróis
# abilities: mapa kind -> ability_id. technique_names: nome exibido por kind.
const HEROES: Dictionary = {
	# --- escolha inicial 1 de 3 (classe Raro) ---
	"hero_gokun": {
		"id": "hero_gokun", "name": "Gokun", "rarity": "raro", "summonable": true,
		"hp": 360, "atk": 58, "def": 30, "speed": 100, "color": "#ff8c2e",
		"description": "Equilibrado, dano em área. O mais fácil de aprender.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Soco de Ki", "special": "Onda de Ki", "ultimate": "Explosão Suprema"},
	},
	"hero_naruko": {
		"id": "hero_naruko", "name": "Naruko", "rarity": "raro", "summonable": true,
		"hp": 320, "atk": 54, "def": 26, "speed": 125, "color": "#ffb02e",
		"description": "Velocidade e clones. Age primeiro e prepara o campo.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Kunai Rápida", "special": "Clone das Sombras", "ultimate": "Tempestade de Clones"},
	},
	"hero_ichiro": {
		"id": "hero_ichiro", "name": "Ichirō", "rarity": "raro", "summonable": true,
		"hp": 330, "atk": 68, "def": 20, "speed": 110, "color": "#2e2e38",
		"description": "Espadachim de crítico. Dano altíssimo num alvo só, defesa baixa.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Corte Preciso", "special": "Lâmina Negra", "ultimate": "Corte Final"},
	},
	# --- Comum (genericos) ---
	"hero_ninja_aprendiz": {
		"id": "hero_ninja_aprendiz", "name": "Ninja Aprendiz", "rarity": "comum", "summonable": true,
		"hp": 280, "atk": 46, "def": 24, "speed": 105, "color": "#7a8a99",
		"description": "Rápido e simples.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Shuriken", "special": "Investida", "ultimate": "Chuva de Shuriken"},
	},
	"hero_pirata_novato": {
		"id": "hero_pirata_novato", "name": "Pirata Novato", "rarity": "comum", "summonable": true,
		"hp": 310, "atk": 48, "def": 26, "speed": 88, "color": "#a9744f",
		"description": "Aguenta pancada.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Espadada", "special": "Corte Giratório", "ultimate": "Golpe do Capitão"},
	},
	"hero_guerreiro_ki": {
		"id": "hero_guerreiro_ki", "name": "Guerreiro de Ki", "rarity": "comum", "summonable": true,
		"hp": 300, "atk": 50, "def": 25, "speed": 95, "color": "#c9a227",
		"description": "Energia bruta.", "abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Palma de Ki", "special": "Rajada", "ultimate": "Onda Total"},
	},
	"hero_shinigami_aprendiz": {
		"id": "hero_shinigami_aprendiz", "name": "Shinigami Aprendiz", "rarity": "comum", "summonable": true,
		"hp": 285, "atk": 52, "def": 22, "speed": 102, "color": "#4a4a5a",
		"description": "Espada leve, mão pesada.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Corte", "special": "Passo Veloz", "ultimate": "Corte Espiritual"},
	},
	"hero_cacador_novato": {
		"id": "hero_cacador_novato", "name": "Caçador Novato", "rarity": "comum", "summonable": true,
		"hp": 295, "atk": 47, "def": 27, "speed": 92, "color": "#5a7d4f",
		"description": "Punho firme.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Soco", "special": "Soco Carregado", "ultimate": "Impacto Total"},
	},
	"hero_feiticeiro_aprendiz": {
		"id": "hero_feiticeiro_aprendiz", "name": "Feiticeiro Aprendiz", "rarity": "comum", "summonable": true,
		"hp": 270, "atk": 51, "def": 21, "speed": 90, "color": "#6a5a8a",
		"description": "Magia instável, dano sério.", "abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Fagulha", "special": "Explosão Menor", "ultimate": "Ruptura"},
	},
	# --- Incomum ---
	"hero_gonn": {
		"id": "hero_gonn", "name": "Gonn", "rarity": "incomum", "summonable": true,
		"hp": 320, "atk": 55, "def": 28, "speed": 98, "color": "#3f9e4d",
		"description": "Soco que carrega como pedra.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Soco", "special": "Pedra", "ultimate": "Pedra Total"},
	},
	"hero_renjiro": {
		"id": "hero_renjiro", "name": "Renjiro das Chamas", "rarity": "incomum", "summonable": true,
		"hp": 315, "atk": 57, "def": 25, "speed": 104, "color": "#e04a2e",
		"description": "Espada de fogo.", "abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Corte Flamejante", "special": "Onda de Fogo", "ultimate": "Inferno"},
	},
	"hero_zoron": {
		"id": "hero_zoron", "name": "Zoron das Três Espadas", "rarity": "incomum", "summonable": true,
		"hp": 340, "atk": 59, "def": 29, "speed": 94, "color": "#2e7d5b",
		"description": "Três espadas, zero paciência.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Corte Triplo", "special": "Tornado de Lâminas", "ultimate": "Demônio das Espadas"},
	},
	"hero_edu": {
		"id": "hero_edu", "name": "Edu, o Alquimista", "rarity": "incomum", "summonable": true,
		"hp": 305, "atk": 53, "def": 30, "speed": 96, "color": "#c0392b",
		"description": "Transmuta o campo de batalha.", "abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Lança de Pedra", "special": "Muro de Espinhos", "ultimate": "Colapso Alquímico"},
	},
	# --- Raro (alem dos iniciais) ---
	"hero_rufio": {
		"id": "hero_rufio", "name": "Rúfio", "rarity": "raro", "summonable": true,
		"hp": 370, "atk": 60, "def": 28, "speed": 108, "color": "#d94f4f",
		"description": "Pirata de borracha, controle de campo.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Soco Esticado", "special": "Metralhadora de Socos", "ultimate": "Soco Gigante"},
	},
	"hero_jin": {
		"id": "hero_jin", "name": "Jin das Sombras", "rarity": "raro", "summonable": true,
		"hp": 335, "atk": 62, "def": 24, "speed": 118, "color": "#3a2e5a",
		"description": "Soldado das sombras.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Adaga Sombria", "special": "Extração", "ultimate": "Exército Sombrio"},
	},
	# --- Mítico ---
	"hero_toran": {
		"id": "hero_toran", "name": "Tōran", "rarity": "mitico", "summonable": true,
		"hp": 390, "atk": 70, "def": 34, "speed": 112, "color": "#7a5cff",
		"description": "Espadachim do futuro, anti-chefão.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Corte Futuro", "special": "Queima de Ki", "ultimate": "Espada da Esperança"},
	},
	"hero_goji": {
		"id": "hero_goji", "name": "Goji", "rarity": "mitico", "summonable": true,
		"hp": 380, "atk": 72, "def": 36, "speed": 106, "color": "#4a6aff",
		"description": "Feiticeiro vendado, escudo e atordoamento.", "abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Toque Infinito", "special": "Azul e Vermelho", "ultimate": "Vazio Roxo"},
	},
	"hero_vejiro": {
		"id": "hero_vejiro", "name": "Vejiro, o Príncipe", "rarity": "mitico", "summonable": true,
		"hp": 385, "atk": 74, "def": 32, "speed": 110, "color": "#5a3aff",
		"description": "Orgulho e poder bruto.", "abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Soco Real", "special": "Chuva de Ki", "ultimate": "Canhão Final"},
	},
	# --- Lendário ---
	"hero_gokun_is": {
		"id": "hero_gokun_is", "name": "Gokun Instinto Superior", "rarity": "lendario", "summonable": true,
		"hp": 440, "atk": 82, "def": 40, "speed": 130, "color": "#e8e8f2",
		"description": "O corpo se move sozinho.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Golpe Instintivo", "special": "Desvio Perfeito", "ultimate": "Instinto Total"},
	},
	"hero_saito": {
		"id": "hero_saito", "name": "Saito, o Careca de Um Soco", "rarity": "lendario", "summonable": true,
		"hp": 420, "atk": 95, "def": 38, "speed": 85, "color": "#f5d921",
		"description": "Um soco. Só um. Energia carrega devagar no futuro balanceamento.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Soco Normal", "special": "Soco Sério", "ultimate": "SOCÃO"},
	},
	# --- inimigos da arena v0.1 (nao invocaveis) ---
	"enemy_sombra": {
		"id": "enemy_sombra", "name": "Sombra da Arena", "rarity": "comum", "summonable": false,
		"hp": 300, "atk": 50, "def": 25, "speed": 90, "color": "#23232e",
		"description": "Desafiante da arena.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Golpe Sombrio", "special": "Investida Negra", "ultimate": "Eclipse"},
	},
	"enemy_brutamontes": {
		"id": "enemy_brutamontes", "name": "Brutamontes", "rarity": "comum", "summonable": false,
		"hp": 380, "atk": 54, "def": 30, "speed": 72, "color": "#5a4632",
		"description": "Lento, mas bate forte.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Pancada", "special": "Pancada Dupla", "ultimate": "Terremoto"},
	},
	"enemy_veloz": {
		"id": "enemy_veloz", "name": "Veloz Sombrio", "rarity": "comum", "summonable": false,
		"hp": 260, "atk": 52, "def": 20, "speed": 122, "color": "#2e4a5a",
		"description": "Age antes de você piscar.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Corte Rápido", "special": "Dança de Lâminas", "ultimate": "Mil Cortes"},
	},
}

const STARTER_IDS: Array = ["hero_gokun", "hero_naruko", "hero_ichiro"]
const ARENA_ENEMY_IDS: Array = ["enemy_veloz", "enemy_sombra", "enemy_brutamontes"]
# Companheiros iniciais para a batalha 3x3 funcionar ja na v0.1,
# enquanto o jogador ainda não invocou o resto da equipe.
const STARTING_COMPANION_IDS: Array = ["hero_ninja_aprendiz", "hero_pirata_novato"]


static func get_hero(hero_id: String) -> Dictionary:
	if not HEROES.has(hero_id):
		return {}
	return (HEROES[hero_id] as Dictionary).duplicate(true)


static func get_ability(ability_id: String) -> Dictionary:
	if not ABILITIES.has(ability_id):
		return {}
	return (ABILITIES[ability_id] as Dictionary).duplicate(true)


static func ability_for_kind(hero_id: String, kind: String) -> Dictionary:
	var hero: Dictionary = get_hero(hero_id)
	if hero.is_empty():
		return {}
	if kind == "defend":
		return get_ability("ability_defend")
	var abilities: Dictionary = hero.get("abilities", {})
	if not abilities.has(kind):
		return {}
	return get_ability(String(abilities[kind]))


static func technique_name(hero_id: String, kind: String) -> String:
	if kind == "defend":
		return "Defender"
	var hero: Dictionary = get_hero(hero_id)
	var names: Dictionary = hero.get("technique_names", {})
	return String(names.get(kind, kind))


static func rarity_index(rarity: String) -> int:
	return RARITY_ORDER.find(rarity)


static func rarity_name(rarity: String) -> String:
	var data: Dictionary = RARITIES.get(rarity, {})
	return String(data.get("name", rarity))


static func summon_pool(rarity: String) -> Array:
	var pool: Array = []
	for hero_id in HEROES.keys():
		var hero: Dictionary = HEROES[hero_id]
		if bool(hero.get("summonable", false)) and String(hero.get("rarity", "")) == rarity:
			pool.append(String(hero_id))
	pool.sort()
	return pool
