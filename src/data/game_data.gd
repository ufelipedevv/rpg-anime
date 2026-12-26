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
# Uso em batalha (v0.3): estoque limitado por batalha, usar item gasta o
# turno de quem usa. Sem loja: item e tatica, nao grind.
const ITEMS: Dictionary = {
	"item_cura": {"id": "item_cura", "name": "Poção de Cura", "icon": "+", "heal": 150,
		"stock": 2, "description": "Cura 150 de HP do aliado mais ferido."},
	"item_energia": {"id": "item_energia", "name": "Cristal de Energia", "icon": "◆", "energy": 50,
		"stock": 2, "description": "+50 de energia para quem usa."},
	"item_revive": {"id": "item_revive", "name": "Pena de Retorno", "icon": "★", "revive_hp_percent": 40,
		"stock": 1, "description": "Levanta um aliado caído com 40% do HP."},
}
const ITEM_ORDER: Array = ["item_cura", "item_energia", "item_revive"]

# ------------------------------------------------------------------ estrelas
# Duplicata vira fragmentos (quantidade por classe); 10 fragmentos = 1
# estrela, máximo 5. Cada estrela: +6% HP e +6% ATK. Comum 5 estrelas
# compete com Raro sem estrela (regra do plano).
const FRAGMENTS_PER_STAR: int = 10
const MAX_STARS: int = 5
const STAR_STAT_BONUS: float = 0.06
const DUPLICATE_FRAGMENTS: Dictionary = {
	"comum": 3, "incomum": 5, "raro": 8, "mitico": 12, "lendario": 20,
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
	# --- inimigos novos da v0.3 (formas sombra proprias, sem reusar heroi) ---
	"enemy_lanca": {
		"id": "enemy_lanca", "name": "Lanceiro Sombrio", "rarity": "comum", "summonable": false,
		"hp": 320, "atk": 56, "def": 24, "speed": 96, "color": "#3a4a6a",
		"description": "Alcance longo, paciência curta.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Estocada", "special": "Lança Negra", "ultimate": "Chuva de Lanças"},
	},
	"enemy_fera": {
		"id": "enemy_fera", "name": "Fera da Arena", "rarity": "comum", "summonable": false,
		"hp": 350, "atk": 58, "def": 22, "speed": 104, "color": "#6a3a2e",
		"description": "Garras e instinto.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Garrada", "special": "Bote", "ultimate": "Fúria Selvagem"},
	},
	"enemy_mago": {
		"id": "enemy_mago", "name": "Mago do Eclipse", "rarity": "incomum", "summonable": false,
		"hp": 290, "atk": 62, "def": 20, "speed": 92, "color": "#4a2e6a",
		"description": "Magia de área.", "abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Fagulha Negra", "special": "Nova Sombria", "ultimate": "Eclipse Total"},
	},
	"enemy_guardiao": {
		"id": "enemy_guardiao", "name": "Guardião de Pedra", "rarity": "incomum", "summonable": false,
		"hp": 460, "atk": 50, "def": 42, "speed": 64, "color": "#4a4a52",
		"description": "Muralha viva.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Soco de Pedra", "special": "Impacto", "ultimate": "Terremoto"},
	},
	# --- chefoes (silhueta/sombra estilizada honesta ate sprite aprovado) ---
	"boss_celus": {
		"id": "boss_celus", "name": "Celus Sombrio", "rarity": "mitico", "summonable": false,
		"hp": 700, "atk": 58, "def": 34, "speed": 98, "color": "#3f7d4f", "boss": true, "scale": 1.26,
		"description": "O bioandroide perfeito, em forma de sombra.", "abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Golpe Perfeito", "special": "Onda Bio", "ultimate": "Explosão Perfeita"},
	},
	"boss_gokun_negro": {
		"id": "boss_gokun_negro", "name": "Gokun Negro", "rarity": "mitico", "summonable": false,
		"hp": 760, "atk": 63, "def": 36, "speed": 112, "color": "#2e2e4a", "boss": true, "scale": 1.22,
		"description": "A sombra do heroi, caçando a arena.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Soco Negro", "special": "Onda Negra", "ultimate": "Eclipse do Herói"},
	},
	"boss_sukun": {
		"id": "boss_sukun", "name": "Sukun Sombrio", "rarity": "lendario", "summonable": false,
		"hp": 800, "atk": 67, "def": 38, "speed": 104, "color": "#7d2e3a", "boss": true, "scale": 1.30,
		"description": "O rei das maldições, em forma de sombra.", "abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Corte Invisível", "special": "Desmantelar", "ultimate": "Santuario Malevolente"},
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


# ---------------------------------------------------------------- capítulos
# Mapa de nos: 3 capítulos x 4 batalhas (3 fases + chefão). Historia basica
# de arena: dialogo curto e pulável antes/depois do chefão. Recompensa em
# cristais (so jogando); primeira vez paga bônus.
const CHAPTERS: Array = [
	{
		"id": "cap1", "name": "Capítulo 1 — A Arena Desperta", "variant": "capitulo",
		"nodes": [
			{"id": "cap1_1", "name": "Sombras no Portão", "enemies": ["enemy_veloz", "enemy_sombra", "enemy_sombra"],
				"mult": 0.85, "crystals": 30, "first_bonus": 30},
			{"id": "cap1_2", "name": "Garras e Lanças", "enemies": ["enemy_fera", "enemy_lanca", "enemy_veloz"],
				"mult": 0.95, "crystals": 35, "first_bonus": 30},
			{"id": "cap1_3", "name": "O Mago do Eclipse", "enemies": ["enemy_mago", "enemy_brutamontes", "enemy_lanca"],
				"mult": 1.05, "crystals": 40, "first_bonus": 40},
			{"id": "cap1_boss", "name": "CHEFÃO: Celus Sombrio", "enemies": ["boss_celus", "enemy_sombra", "enemy_veloz"],
				"mult": 0.92, "crystals": 80, "first_bonus": 100, "boss": true},
		],
	},
	{
		"id": "cap2", "name": "Capítulo 2 — O Herói Negro", "variant": "invocacao",
		"nodes": [
			{"id": "cap2_1", "name": "Ecos da Arena", "enemies": ["enemy_lanca", "enemy_fera", "enemy_mago"],
				"mult": 1.05, "crystals": 45, "first_bonus": 40},
			{"id": "cap2_2", "name": "Muralha Viva", "enemies": ["enemy_guardiao", "enemy_mago", "enemy_veloz"],
				"mult": 1.12, "crystals": 50, "first_bonus": 40},
			{"id": "cap2_3", "name": "Caçada Sombria", "enemies": ["enemy_fera", "enemy_fera", "enemy_lanca"],
				"mult": 1.20, "crystals": 55, "first_bonus": 50},
			{"id": "cap2_boss", "name": "CHEFÃO: Gokun Negro", "enemies": ["boss_gokun_negro", "enemy_sombra", "enemy_veloz"],
				"mult": 1.02, "crystals": 100, "first_bonus": 120, "boss": true},
		],
	},
	{
		"id": "cap3", "name": "Capítulo 3 — O Rei das Maldições", "variant": "chefão",
		"nodes": [
			{"id": "cap3_1", "name": "Território Maldito", "enemies": ["enemy_mago", "enemy_guardiao", "enemy_fera"],
				"mult": 1.25, "crystals": 60, "first_bonus": 50},
			{"id": "cap3_2", "name": "Trono de Sombras", "enemies": ["enemy_guardiao", "enemy_lanca", "enemy_mago"],
				"mult": 1.32, "crystals": 65, "first_bonus": 60},
			{"id": "cap3_3", "name": "Última Guarda", "enemies": ["enemy_fera", "enemy_guardiao", "enemy_veloz"],
				"mult": 1.40, "crystals": 70, "first_bonus": 60},
			{"id": "cap3_boss", "name": "CHEFÃO: Sukun Sombrio", "enemies": ["boss_sukun", "enemy_lanca", "enemy_mago"],
				"mult": 1.05, "crystals": 140, "first_bonus": 160, "boss": true},
		],
	},
]

# Diálogos curtos (história básica de arena, pulável). speaker = hero_id
# (retrato) ou "" para narrador.
const DIALOGUES: Dictionary = {
	"intro": [
		{"speaker": "", "name": "Arena", "text": "Heróis de vários mundos foram reunidos numa arena. Chefões cada vez mais fortes esperam no topo."},
		{"speaker": "", "name": "Arena", "text": "Monte sua equipe, invoque heróis na sorte e suba. Cristais só vêm jogando."},
	],
	"cap1_boss_pre": [
		{"speaker": "boss_celus", "name": "Celus Sombrio", "text": "Então vocês são os heróis da arena... Perfeito. Vou absorver cada um."},
		{"speaker": "", "name": "Sua equipe", "text": "Ele fica mais forte na metade da vida. Guarde o ultimate e os itens!"},
	],
	"cap1_boss_pos": [
		{"speaker": "", "name": "Arena", "text": "Celus Sombrio caiu! A Torre foi liberada: andares sem fim, chefão a cada 10."},
	],
	"cap2_boss_pre": [
		{"speaker": "boss_gokun_negro", "name": "Gokun Negro", "text": "Eu sou o herói que a arena temia. Venham, se tiverem coragem."},
	],
	"cap2_boss_pos": [
		{"speaker": "", "name": "Arena", "text": "A sombra do herói se desfez. Só resta o rei das maldições."},
	],
	"cap3_boss_pre": [
		{"speaker": "boss_sukun", "name": "Sukun Sombrio", "text": "Divirtam-me, heróis. Ou virem poeira no meu santuário."},
	],
	"cap3_boss_pos": [
		{"speaker": "", "name": "Arena", "text": "VOCÊS VENCERAM A ARENA! A Torre continua aberta para quem quer subir mais."},
	],
	"torre_intro": [
		{"speaker": "", "name": "Torre", "text": "Andares sem fim. Cada andar, inimigos mais fortes. A cada 10, um chefão. Até onde sua equipe chega?"},
	],
}


static func chapter_node(node_id: String) -> Dictionary:
	for chapter in CHAPTERS:
		for node in chapter["nodes"]:
			if String(node["id"]) == node_id:
				var out: Dictionary = (node as Dictionary).duplicate(true)
				out["chapter_id"] = String(chapter["id"])
				out["chapter_name"] = String(chapter["name"])
				out["variant"] = String(chapter["variant"])
				return out
	return {}


static func all_node_ids() -> Array:
	var ids: Array = []
	for chapter in CHAPTERS:
		for node in chapter["nodes"]:
			ids.append(String(node["id"]))
	return ids


## Nó liberado se e o primeiro ou se o anterior foi vencido.
static func node_unlocked(node_id: String, cleared: Dictionary) -> bool:
	var ids: Array = all_node_ids()
	var idx: int = ids.find(node_id)
	if idx <= 0:
		return idx == 0
	return bool(cleared.get(String(ids[idx - 1]), false))


static func next_node_id(node_id: String) -> String:
	var ids: Array = all_node_ids()
	var idx: int = ids.find(node_id)
	if idx < 0 or idx + 1 >= ids.size():
		return ""
	return String(ids[idx + 1])


# --------------------------------------------------------------------- Torre
# Andares infinitos: multiplicador cresce 3% por andar; a cada 10, chefão
# (rotaciona os 3) + 2 sombras. Recompensa cresce com o andar.
const TOWER_ENEMY_ROTATION: Array = [
	["enemy_veloz", "enemy_sombra", "enemy_lanca"],
	["enemy_fera", "enemy_mago", "enemy_sombra"],
	["enemy_brutamontes", "enemy_lanca", "enemy_veloz"],
	["enemy_guardiao", "enemy_fera", "enemy_mago"],
	["enemy_mago", "enemy_lanca", "enemy_fera"],
]
const TOWER_BOSS_ROTATION: Array = ["boss_celus", "boss_gokun_negro", "boss_sukun"]


static func tower_floor(floor_number: int) -> Dictionary:
	var f: int = maxi(1, floor_number)
	var is_boss: bool = f % 10 == 0
	var enemies: Array
	if is_boss:
		var boss_id: String = String(TOWER_BOSS_ROTATION[(f / 10 - 1) % TOWER_BOSS_ROTATION.size()])
		enemies = [boss_id, "enemy_sombra", "enemy_lanca"]
	else:
		enemies = (TOWER_ENEMY_ROTATION[(f - 1) % TOWER_ENEMY_ROTATION.size()] as Array).duplicate()
	return {
		"floor": f, "boss": is_boss, "enemies": enemies,
		"mult": 0.82 + 0.03 * float(f - 1) + (0.10 if is_boss else 0.0),
		"crystals": (60 + f * 4) if is_boss else (20 + f * 2),
		"name": ("CHEFÃO do andar %d" % f) if is_boss else ("Andar %d" % f),
	}


# ------------------------------------------------------------------ estrelas
static func stars_for_fragments(fragments: int) -> int:
	return mini(MAX_STARS, maxi(0, fragments) / FRAGMENTS_PER_STAR)


static func star_multiplier(stars: int) -> float:
	return 1.0 + STAR_STAT_BONUS * float(clampi(stars, 0, MAX_STARS))
