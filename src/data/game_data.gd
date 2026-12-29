extends RefCounted
## Dados do jogo FORA das cenas (arquitetura pronta para online futuro).
##
## Regras:
## - Todo herói, habilidade e item tem ID estavel (string). ID nunca muda depois
##   de publicado: save e, no futuro, servidor referenciam o ID, não o nome.
## - Nomes sao ficticios (jogo de fa gratuito, sem monetizacao).
## - Nenhum dado aqui referencia sprite/animação (o mapa visual vive em
##   src/ui/hero_sprites.gd). Sprite novo so entra depois que o Felipe ver a
##   previa e aprovar (regra fixa dele); o elenco inteiro foi aprovado em
##   26/12/2026. O campo "color" e a cor de identidade/VFX do heroi.
## - v1.0: inimigos sem pack aprovado (lanceiro/fera/mago/guardiao das
##   versoes sombra) sairam do jogo -- capitulos e Torre usam so os 3
##   inimigos e 3 chefoes com sprite proprio.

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
		"technique_names": {"basic": "Soco de Ki", "special": "Esferas de Ki", "ultimate": "Onda Suprema Azul"},
	},
	"hero_naruko": {
		"id": "hero_naruko", "name": "Naruko", "rarity": "raro", "summonable": true,
		"hp": 320, "atk": 54, "def": 26, "speed": 125, "color": "#ffb02e",
		"description": "Velocidade e clones. Age primeiro e prepara o campo.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Kunai Rápida", "special": "Esfera Espiral", "ultimate": "Esfera Gigante dos Clones"},
	},
	"hero_ichiro": {
		"id": "hero_ichiro", "name": "Ichirō", "rarity": "raro", "summonable": true,
		"hp": 330, "atk": 68, "def": 20, "speed": 110, "color": "#2e2e38",
		"description": "Espadachim de crítico. Dano altíssimo num alvo só, defesa baixa.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Corte Preciso", "special": "Onda Crescente Negra", "ultimate": "Onda Negra Final"},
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
		"technique_names": {"basic": "Soco", "special": "Punho de Pedra", "ultimate": "Punho de Pedra Total"},
	},
	"hero_renjiro": {
		"id": "hero_renjiro", "name": "Renjiro das Chamas", "rarity": "incomum", "summonable": true,
		"hp": 315, "atk": 57, "def": 25, "speed": 104, "color": "#e04a2e",
		"description": "Espada de fogo.", "abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Corte Flamejante", "special": "Onda de Fogo", "ultimate": "Dragão de Chamas"},
	},
	"hero_zoron": {
		"id": "hero_zoron", "name": "Zoron das Três Espadas", "rarity": "incomum", "summonable": true,
		"hp": 340, "atk": 59, "def": 29, "speed": 94, "color": "#2e7d5b",
		"description": "Três espadas, zero paciência.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Corte Triplo", "special": "Tornado de Lâminas", "ultimate": "Demônio das Três Espadas"},
	},
	"hero_edu": {
		"id": "hero_edu", "name": "Edu, o Alquimista", "rarity": "incomum", "summonable": true,
		"hp": 305, "atk": 53, "def": 30, "speed": 96, "color": "#c0392b",
		"description": "Transmuta o campo de batalha.", "abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Lança de Pedra", "special": "Muro de Espinhos", "ultimate": "Círculo de Transmutação"},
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
		"technique_names": {"basic": "Corte Futuro", "special": "Queima de Ki", "ultimate": "Feixe da Espada da Esperança"},
	},
	"hero_goji": {
		"id": "hero_goji", "name": "Goji", "rarity": "mitico", "summonable": true,
		"hp": 380, "atk": 72, "def": 36, "speed": 106, "color": "#4a6aff",
		"description": "Feiticeiro vendado, escudo e atordoamento.", "abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Toque Infinito", "special": "Azul e Vermelho", "ultimate": "Fusão Roxa"},
	},
	"hero_vejiro": {
		"id": "hero_vejiro", "name": "Vejiro, o Príncipe", "rarity": "mitico", "summonable": true,
		"hp": 385, "atk": 74, "def": 32, "speed": 110, "color": "#5a3aff",
		"description": "Orgulho e poder bruto.", "abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Soco Real", "special": "Chuva de Ki", "ultimate": "Canhão do Príncipe"},
	},
	# --- Lendário ---
	"hero_gokun_is": {
		"id": "hero_gokun_is", "name": "Gokun Instinto Superior", "rarity": "lendario", "summonable": true,
		"hp": 440, "atk": 82, "def": 40, "speed": 130, "color": "#e8e8f2",
		"description": "O corpo se move sozinho.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Golpe Instintivo", "special": "Desvio Perfeito", "ultimate": "Rajada Instintiva"},
	},
	"hero_saito": {
		"id": "hero_saito", "name": "Saito, o Careca de Um Soco", "rarity": "lendario", "summonable": true,
		"hp": 420, "atk": 95, "def": 38, "speed": 85, "color": "#f5d921",
		"description": "Um soco. Só um. Energia carrega devagar no futuro balanceamento.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Soco Normal", "special": "Soco Sério", "ultimate": "SOCÃO"},
	},
	# --- v1.4: 8 personagens ORIGINAIS (proposta do Silva/gerente, com as
	# correcoes do Felipe: raridade sem inflacao -- 2 comuns, 3 incomuns,
	# 2 raros, 1 mitico, nenhum lendario novo; Niko com UM elemento so
	# (vento); Luna funciona sozinha, o veneno e bonus, nao dependencia.
	# Stats dentro da faixa da raridade do elenco atual. Sprites pixel
	# originais desenhados por codigo (v1.4/gerar-originais.py), dispensa
	# de aprovacao previa nesta etapa dada pelo Felipe. ---
	"hero_tetsu": {
		"id": "hero_tetsu", "name": "Tetsu, o Ferreiro", "rarity": "comum", "summonable": true,
		"hp": 310, "atk": 45, "def": 28, "speed": 84, "color": "#e08a3c",
		"description": "Muralha de martelo: aguenta tudo, bate em área, é lento.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Martelada", "special": "Giro da Forja", "ultimate": "Martelo da Montanha"},
	},
	"hero_hana": {
		"id": "hero_hana", "name": "Hana das Pétalas", "rarity": "comum", "summonable": true,
		"hp": 275, "atk": 50, "def": 22, "speed": 98, "color": "#ff7ab8",
		"description": "Pétalas que cortam e envenenam. Frágil, mas o jardim inteiro ataca.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Toque de Pétala", "special": "Espinhos do Jardim", "ultimate": "Jardim em Fúria"},
	},
	"hero_mira": {
		"id": "hero_mira", "name": "Mira do Espelho", "rarity": "incomum", "summonable": true,
		"hp": 310, "atk": 56, "def": 26, "speed": 108, "color": "#4ad8e8",
		"description": "Lança e escudo-espelho: reflete a luz e atordoa num alvo só.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Lançada do Reflexo", "special": "Lança Espelhada", "ultimate": "Mil Reflexos"},
	},
	"hero_zara": {
		"id": "hero_zara", "name": "Zara, a Dançarina das Chamas", "rarity": "incomum", "summonable": true,
		"hp": 295, "atk": 58, "def": 23, "speed": 106, "color": "#ff4a6a",
		"description": "Dança com chakram de fogo: dano em área e queimadura.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Corte do Chakram", "special": "Dança das Brasas", "ultimate": "Redemoinho de Fogo"},
	},
	"hero_niko": {
		"id": "hero_niko", "name": "Niko do Vento", "rarity": "incomum", "summonable": true,
		"hp": 300, "atk": 53, "def": 24, "speed": 114, "color": "#f2c14e",
		"description": "Um elemento só: vento. Bumerangue rápido que atordoa.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Bumerangue Veloz", "special": "Volta Dupla", "ultimate": "Chuva de Bumerangues"},
	},
	"hero_luna": {
		"id": "hero_luna", "name": "Luna da Maré", "rarity": "raro", "summonable": true,
		"hp": 345, "atk": 61, "def": 27, "speed": 102, "color": "#9a8aff",
		"description": "Maré e lua cheia: dano em área forte sozinha; o veneno é só bônus.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Toque da Maré", "special": "Onda da Lua Cheia", "ultimate": "Eclipse da Maré Alta"},
	},
	"hero_renzo": {
		"id": "hero_renzo", "name": "Renzo das Brasas", "rarity": "raro", "summonable": true,
		"hp": 330, "atk": 65, "def": 22, "speed": 114, "color": "#ff6a1a",
		"description": "Espadachim de brasa: dano alto num alvo, defesa baixa.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Corte de Brasa", "special": "Lâmina Incandescente", "ultimate": "Crescente de Cinzas"},
	},
	"hero_kaito": {
		"id": "hero_kaito", "name": "Kaito do Jade", "rarity": "mitico", "summonable": true,
		"hp": 385, "atk": 71, "def": 35, "speed": 108, "color": "#2ee6a8",
		"description": "Espadão de cristal de jade e escudo de pedra: muralha que corta.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Corte de Jade", "special": "Muralha de Cristal", "ultimate": "Espada da Montanha Partida"},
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
	# --- chefoes (sprite proprio aprovado no lote de 26/12/2026) ---
	"boss_celus": {
		"id": "boss_celus", "name": "Celus", "rarity": "mitico", "summonable": false,
		"hp": 700, "atk": 58, "def": 34, "speed": 98, "color": "#3f7d4f", "boss": true, "scale": 1.14,
		"description": "O bioandroide perfeito. Quer absorver os heróis da arena.", "abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Golpe Perfeito", "special": "Onda Bio", "ultimate": "Feixe Perfeito"},
	},
	"boss_gokun_negro": {
		"id": "boss_gokun_negro", "name": "Gokun Negro", "rarity": "mitico", "summonable": false,
		"hp": 760, "atk": 63, "def": 36, "speed": 112, "color": "#2e2e4a", "boss": true, "scale": 1.12,
		"description": "A versão sombria do herói, caçando a arena.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Soco Negro", "special": "Esfera Negra", "ultimate": "Feixe Negro do Eclipse"},
	},
	"boss_sukun": {
		"id": "boss_sukun", "name": "Sukun", "rarity": "lendario", "summonable": false,
		"hp": 800, "atk": 67, "def": 38, "speed": 104, "color": "#7d2e3a", "boss": true, "scale": 1.16,
		"description": "O rei das maldições. Divirta-o ou vire poeira.", "abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Corte Invisível", "special": "Desmantelar", "ultimate": "Santuário Malevolente"},
	},
}

# ----------------------------------------------------------------- elementos
# v0.4: 4 elementos em ciclo. Quem esta no ciclo bate x2 em quem vem depois
# e apanha x0,5 de quem vem antes; o oposto do ciclo e neutro (x1).
#   Fogo > Vento > Terra > Agua > Fogo
# Icone = simbolo geometrico + nome em pilula colorida (legivel sem emoji).
const ELEMENT_ORDER: Array = ["fogo", "vento", "terra", "agua"]
const ELEMENTS: Dictionary = {
	"fogo": {"name": "Fogo", "icon": "▲", "color": "#ff5a2e", "beats": "vento"},
	"vento": {"name": "Vento", "icon": "»", "color": "#3ddc97", "beats": "terra"},
	"terra": {"name": "Terra", "icon": "■", "color": "#c98a4b", "beats": "agua"},
	"agua": {"name": "Água", "icon": "▼", "color": "#2e9bff", "beats": "fogo"},
}
const HERO_ELEMENTS: Dictionary = {
	"hero_gokun": "fogo", "hero_naruko": "vento", "hero_ichiro": "terra",
	"hero_ninja_aprendiz": "vento", "hero_pirata_novato": "agua",
	"hero_guerreiro_ki": "fogo", "hero_shinigami_aprendiz": "terra",
	"hero_cacador_novato": "terra", "hero_feiticeiro_aprendiz": "agua",
	"hero_gonn": "terra", "hero_renjiro": "fogo", "hero_zoron": "agua",
	"hero_edu": "terra", "hero_rufio": "agua", "hero_jin": "terra",
	"hero_toran": "fogo", "hero_goji": "vento", "hero_vejiro": "fogo",
	"hero_gokun_is": "vento", "hero_saito": "terra",
	"enemy_sombra": "agua", "enemy_brutamontes": "terra",
	"enemy_veloz": "vento",
	"boss_celus": "terra", "boss_gokun_negro": "fogo", "boss_sukun": "terra",
	# v1.4 originais: 2 por elemento (Niko = vento, um elemento so)
	"hero_tetsu": "terra", "hero_hana": "vento", "hero_mira": "agua",
	"hero_zara": "fogo", "hero_niko": "vento", "hero_luna": "agua",
	"hero_renzo": "fogo", "hero_kaito": "terra",
}

# -------------------------------------------------------------------- status
# v0.4: exatamente os 4 status do plano. Cada heroi/inimigo tem UM status de
# assinatura: especial tem chance de aplicar, ultimate aplica quase sempre.
# - queimadura: dano forte por 2 turnos (inicio do turno da vitima)
# - veneno: dano menor por 3 turnos, acumula ate 2 pilhas
# - atordoamento: perde o proximo turno (chefao resiste metade; depois de
#   atordoado ganha imunidade curta para nao virar trava infinita)
# - escudo: bolha que absorve dano (quem aplica ganha em si mesmo)
const STATUS_DEFS: Dictionary = {
	"queimadura": {"name": "Queimadura", "chip": "QUEIMA", "color": "#ff6a2e",
		"turns": 2, "tick_percent": 6.0, "max_stacks": 1,
		"description": "6% do HP máximo por turno, 2 turnos."},
	"veneno": {"name": "Veneno", "chip": "VENENO", "color": "#58d13d",
		"turns": 3, "tick_percent": 4.0, "max_stacks": 2,
		"description": "4% do HP máximo por turno, 3 turnos, acumula x2."},
	"atordoamento": {"name": "Atordoamento", "chip": "ATORDOADO", "color": "#ffd23f",
		"turns": 1, "tick_percent": 0.0, "max_stacks": 1,
		"description": "Perde o próximo turno."},
	"escudo": {"name": "Escudo", "chip": "ESCUDO", "color": "#57c8ff",
		"turns": 2, "tick_percent": 0.0, "max_stacks": 1,
		"description": "Absorve dano igual a 18% do HP máximo por 2 turnos."},
}
const HERO_STATUS: Dictionary = {
	"hero_gokun": "queimadura", "hero_naruko": "atordoamento",
	"hero_ichiro": "veneno", "hero_ninja_aprendiz": "veneno",
	"hero_pirata_novato": "escudo", "hero_guerreiro_ki": "queimadura",
	"hero_shinigami_aprendiz": "veneno", "hero_cacador_novato": "atordoamento",
	"hero_feiticeiro_aprendiz": "atordoamento", "hero_gonn": "atordoamento",
	"hero_renjiro": "queimadura", "hero_zoron": "atordoamento",
	"hero_edu": "escudo", "hero_rufio": "atordoamento", "hero_jin": "veneno",
	"hero_toran": "queimadura", "hero_goji": "escudo",
	"hero_vejiro": "queimadura", "hero_gokun_is": "atordoamento",
	"hero_saito": "atordoamento",
	"enemy_sombra": "veneno", "enemy_brutamontes": "atordoamento",
	"enemy_veloz": "veneno",
	"boss_celus": "veneno", "boss_gokun_negro": "queimadura",
	"boss_sukun": "veneno",
	# v1.4 originais: 2 por status (Luna: veneno e bonus, kit funciona sem)
	"hero_tetsu": "escudo", "hero_hana": "veneno", "hero_mira": "atordoamento",
	"hero_zara": "queimadura", "hero_niko": "atordoamento",
	"hero_luna": "veneno", "hero_renzo": "queimadura", "hero_kaito": "escudo",
}
# Chance de aplicar o status de assinatura por tipo de acao.
const STATUS_CHANCE: Dictionary = {
	"basic": 0.0, "special": 0.65, "special_area": 0.45,
	"ultimate": 1.0, "ultimate_area": 0.75,
}
const SHIELD_PERCENT: float = 18.0
const BOSS_STUN_RESIST: float = 0.5

# --------------------------------------------------------------- nivel / XP
# v0.4: nivel maximo 20 (plano). Curva: primeiros niveis em 1-2 batalhas,
# perto do 20 pede ~6-8 batalhas de Torre (XP da Torre cresce com o andar).
# XP vem de vitoria + objetivo de primeira vez; derrota da 25% (sem farm
# obrigatorio e sem batalha totalmente perdida). Banco recebe metade.
const MAX_LEVEL: int = 20
const LEVEL_STAT_BONUS: float = 0.022 # +2,2% HP/ATK por nivel acima do 1
const QUICK_BATTLE_XP: int = 35
const DEFEAT_XP_FACTOR: float = 0.25
const BENCH_XP_FACTOR: float = 0.5


static func element_of(hero_id: String) -> String:
	return String(HERO_ELEMENTS.get(hero_id, "terra"))


static func status_of(hero_id: String) -> String:
	return String(HERO_STATUS.get(hero_id, "veneno"))


static func element_name(element: String) -> String:
	return String(ELEMENTS.get(element, {}).get("name", element))


static func element_icon(element: String) -> String:
	return String(ELEMENTS.get(element, {}).get("icon", "?"))


## Vantagem elemental: 2.0 (bate), 0.5 (apanha), 1.0 (neutro).
static func element_multiplier(attacker_element: String, defender_element: String) -> float:
	if String(ELEMENTS.get(attacker_element, {}).get("beats", "")) == defender_element:
		return 2.0
	if String(ELEMENTS.get(defender_element, {}).get("beats", "")) == attacker_element:
		return 0.5
	return 1.0


static func xp_to_next(level: int) -> int:
	if level >= MAX_LEVEL:
		return 0
	return int(round(30.0 * pow(float(maxi(1, level)), 1.15)))


static func total_xp_for_level(level: int) -> int:
	var total: int = 0
	for l in range(1, clampi(level, 1, MAX_LEVEL)):
		total += xp_to_next(l)
	return total


static func level_for_xp(total_xp: int) -> int:
	var level: int = 1
	var remaining: int = maxi(0, total_xp)
	while level < MAX_LEVEL and remaining >= xp_to_next(level):
		remaining -= xp_to_next(level)
		level += 1
	return level


## {level, into (XP dentro do nivel), need (XP p/ proximo), fraction}
static func xp_progress(total_xp: int) -> Dictionary:
	var level: int = level_for_xp(total_xp)
	var into: int = maxi(0, total_xp) - total_xp_for_level(level)
	var need: int = xp_to_next(level)
	return {"level": level, "into": into, "need": need,
		"fraction": 1.0 if need <= 0 else clampf(float(into) / float(need), 0.0, 1.0)}


static func level_multiplier(level: int) -> float:
	return 1.0 + LEVEL_STAT_BONUS * float(clampi(level, 1, MAX_LEVEL) - 1)


const STARTER_IDS: Array = ["hero_gokun", "hero_naruko", "hero_ichiro"]
const ARENA_ENEMY_IDS: Array = ["enemy_veloz", "enemy_sombra", "enemy_brutamontes"]
# Companheiros iniciais para a batalha 3x3 funcionar ja na v0.1,
# enquanto o jogador ainda não invocou o resto da equipe.
const STARTING_COMPANION_IDS: Array = ["hero_ninja_aprendiz", "hero_pirata_novato"]


static func get_hero(hero_id: String) -> Dictionary:
	if not HEROES.has(hero_id):
		return {}
	var hero: Dictionary = (HEROES[hero_id] as Dictionary).duplicate(true)
	hero["element"] = element_of(hero_id)
	hero["status"] = status_of(hero_id)
	return hero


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


## Nome curto para placas/fila (cabe sem cortar).
static func short_name(hero_id: String) -> String:
	match hero_id:
		"hero_gokun_is":
			return "Gokun IS"
		"hero_saito":
			return "Saito"
		"hero_zoron":
			return "Zoron"
		"hero_edu":
			return "Edu"
		"hero_renjiro":
			return "Renjiro"
		"hero_jin":
			return "Jin"
		"hero_vejiro":
			return "Vejiro"
		"enemy_sombra":
			return "Sombra"
		"enemy_veloz":
			return "Veloz"
		"enemy_brutamontes":
			return "Bruta"
		"boss_celus":
			return "Celus"
		"boss_gokun_negro":
			return "Gokun Negro"
		"boss_sukun":
			return "Sukun"
	var full: String = String(get_hero(hero_id).get("name", hero_id))
	return full.split(" ")[0].trim_suffix(",")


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
				"mult": 0.85, "crystals": 30, "first_bonus": 30, "xp": 40, "objective_xp": 30, "level": 1},
			{"id": "cap1_2", "name": "O Brutamontes", "enemies": ["enemy_brutamontes", "enemy_veloz", "enemy_sombra"],
				"mult": 0.95, "crystals": 35, "first_bonus": 30, "xp": 45, "objective_xp": 30, "level": 2},
			{"id": "cap1_3", "name": "Guarda da Arena", "enemies": ["enemy_sombra", "enemy_brutamontes", "enemy_veloz"],
				"mult": 1.05, "crystals": 40, "first_bonus": 40, "xp": 50, "objective_xp": 30, "level": 3},
			{"id": "cap1_boss", "name": "CHEFÃO: Celus", "enemies": ["boss_celus", "enemy_sombra", "enemy_veloz"],
				"mult": 0.92, "crystals": 80, "first_bonus": 100, "xp": 90, "objective_xp": 70, "level": 4, "boss": true},
		],
	},
	{
		"id": "cap2", "name": "Capítulo 2 — O Herói Negro", "variant": "invocacao",
		"nodes": [
			{"id": "cap2_1", "name": "Ecos da Arena", "enemies": ["enemy_veloz", "enemy_veloz", "enemy_brutamontes"],
				"mult": 1.05, "crystals": 45, "first_bonus": 40, "xp": 60, "objective_xp": 40, "level": 5},
			{"id": "cap2_2", "name": "Muralha Viva", "enemies": ["enemy_brutamontes", "enemy_brutamontes", "enemy_sombra"],
				"mult": 1.12, "crystals": 50, "first_bonus": 40, "xp": 65, "objective_xp": 40, "level": 6},
			{"id": "cap2_3", "name": "Caçada Veloz", "enemies": ["enemy_veloz", "enemy_sombra", "enemy_veloz"],
				"mult": 1.20, "crystals": 55, "first_bonus": 50, "xp": 70, "objective_xp": 40, "level": 6},
			{"id": "cap2_boss", "name": "CHEFÃO: Gokun Negro", "enemies": ["boss_gokun_negro", "enemy_sombra", "enemy_veloz"],
				"mult": 0.98, "crystals": 100, "first_bonus": 120, "xp": 110, "objective_xp": 90, "level": 7, "boss": true},
		],
	},
	{
		"id": "cap3", "name": "Capítulo 3 — O Rei das Maldições", "variant": "chefão",
		"nodes": [
			{"id": "cap3_1", "name": "Território Maldito", "enemies": ["enemy_brutamontes", "enemy_sombra", "enemy_veloz"],
				"mult": 1.25, "crystals": 60, "first_bonus": 50, "xp": 80, "objective_xp": 50, "level": 7},
			{"id": "cap3_2", "name": "Trono de Sombras", "enemies": ["enemy_brutamontes", "enemy_veloz", "enemy_brutamontes"],
				"mult": 1.32, "crystals": 65, "first_bonus": 60, "xp": 85, "objective_xp": 50, "level": 8},
			{"id": "cap3_3", "name": "Última Guarda", "enemies": ["enemy_veloz", "enemy_brutamontes", "enemy_sombra"],
				"mult": 1.40, "crystals": 70, "first_bonus": 60, "xp": 90, "objective_xp": 50, "level": 8},
			{"id": "cap3_boss", "name": "CHEFÃO: Sukun", "enemies": ["boss_sukun", "enemy_veloz", "enemy_sombra"],
				"mult": 1.14, "crystals": 140, "first_bonus": 160, "xp": 140, "objective_xp": 110, "level": 9, "boss": true},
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
		{"speaker": "boss_celus", "name": "Celus", "text": "Então vocês são os heróis da arena... Perfeito. Vou absorver cada um."},
		{"speaker": "", "name": "Sua equipe", "text": "Ele fica mais forte na metade da vida. Guarde o ultimate e os itens!"},
	],
	"cap1_boss_pos": [
		{"speaker": "", "name": "Arena", "text": "Celus caiu! A Torre foi liberada: andares sem fim, chefão a cada 10."},
	],
	"cap2_boss_pre": [
		{"speaker": "boss_gokun_negro", "name": "Gokun Negro", "text": "Eu sou o herói que a arena temia. Venham, se tiverem coragem."},
	],
	"cap2_boss_pos": [
		{"speaker": "", "name": "Arena", "text": "A sombra do herói se desfez. Só resta o rei das maldições."},
	],
	"cap3_boss_pre": [
		{"speaker": "boss_sukun", "name": "Sukun", "text": "Divirtam-me, heróis. Ou virem poeira no meu santuário."},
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
# TORRE INFINITA (v1.6): andares sem fim de verdade, dificuldade e
# recompensa crescendo para sempre. Pedido do Felipe: "torre infinita
# onde você pode ganhar cristais, um monte de coisa ao decorrer dos
# níveis que você vai passando, mas com o nível dificultando".
#
# DIFICULDADE (sem teto prático):
# - mult(f) = 0.82 + 0.022*(f-1) + 0.03*floor(f/10). O passo de +0,03 de
#   cada chefão é PERMANENTE (a Torre fica mais forte depois de cada
#   chefão), então o mult sobe em TODO andar, sem cair depois do chefão:
#   dificuldade estritamente monotônica. Andares 1-9 idênticos à v1.5,
#   andar 20 idêntico, e do 30 em diante acima da curva antiga (passo
#   de 0,06 derrubava a vitória do andar 20 p/ o piso da meta: 15%).
# - O nível do inimigo trava em MAX_LEVEL (20), mas o mult NÃO trava:
#   passado o cap, é o mult que continua escalando HP/ATK sem limite
#   (andar 50: x2,05; 100: x3,30; 500: x13,30). power_index resume isso.
# - Chefão a cada 10 (rotaciona os 3, capangas variam com a altura).
# - Mini-elite a cada 5 (5, 15, 25...): o inimigo do slot 0 é ELITE, com
#   mult individual x1,30 (enemy_mults) e composição mais pesada.
# - Marco maior em 10, 25, 50, 75, 100, 125... (10 e depois a cada 25):
#   elite/chefão do marco é ainda mais forte (x1,45 / x1,15) e paga
#   bônus de marco UMA vez só (save: tower_milestones).
# - Composição endurece com a altura: rotações próprias a partir dos
#   andares 30 e 60 (mais Brutamontes/Veloz repetidos).
# - Faixa de dificuldade nomeada a cada 10 andares (difficulty_tier /
#   difficulty_name), sem teto: o número da faixa cresce para sempre.
#
# RECOMPENSA ("um monte de coisa", só sistemas que já existem):
# - Cristais: base crescente (normal 20+2f, chefão 60+4f), bônus de
#   elite, bônus de primeira vez e bônus de marco (uma vez só).
# - Fragmentos por herói da equipe (elite/chefão/marco, só 1ª vez):
#   alimenta o sistema de estrelas que já existe.
# - XP crescente (40+4f) + XP de objetivo na primeira vez.
# - Itens: item_bonus é estoque EXTRA na batalha daquele andar (item é
#   estoque por batalha, não existe inventário — nada de moeda nova).
#
# COMO A UI CONSOME:
# - Tela da Torre: tower_floor(andar) — campos legados (enemies, mult,
#   crystals, xp, level, name, boss) + elite, milestone, kind,
#   difficulty_name, next_boss_floor, next_milestone, rewards{...}.
# - Batalha: passar "enemy_mult": info.mult, "enemy_mults":
#   info.enemy_mults, "enemy_elites": info.enemy_elites e "item_bonus":
#   info.item_bonus nas options do BattleCore.setup (sem enemy_mults, o
#   elite vira inimigo comum — o mult individual é o que faz o elite).
# - Vitória: tower_reward(andar, save.tower_best, save.tower_milestones)
#   devolve o total a conceder (cristais/XP/fragmentos por herói) e
#   milestone_to_claim; a UI concede, marca tower_milestones[str(andar)]
#   quando milestone_to_claim > 0 e avança tower_best/tower_floor.
#   NÃO somar info.crystals por cima: tower_reward já é o total.
# - Save antigo sem tower_milestones: tower_unclaimed_milestones(
#   tower_best, tower_milestones) lista os marcos já passados e ainda
#   não pagos, para a UI pagar o retroativo uma vez e marcar.
const TOWER_ENEMY_ROTATION: Array = [
	["enemy_veloz", "enemy_sombra", "enemy_brutamontes"],
	["enemy_brutamontes", "enemy_veloz", "enemy_sombra"],
	["enemy_sombra", "enemy_brutamontes", "enemy_veloz"],
	["enemy_veloz", "enemy_veloz", "enemy_brutamontes"],
	["enemy_brutamontes", "enemy_sombra", "enemy_brutamontes"],
]
# Andar 30+: composições mais pesadas (dois tanques ou dois velozes).
const TOWER_ENEMY_ROTATION_HIGH: Array = [
	["enemy_brutamontes", "enemy_brutamontes", "enemy_veloz"],
	["enemy_veloz", "enemy_veloz", "enemy_brutamontes"],
	["enemy_brutamontes", "enemy_veloz", "enemy_brutamontes"],
	["enemy_sombra", "enemy_brutamontes", "enemy_brutamontes"],
	["enemy_veloz", "enemy_brutamontes", "enemy_veloz"],
]
# Andar 60+: o topo da Torre não perdoa (só tanque e velocidade).
const TOWER_ENEMY_ROTATION_TOP: Array = [
	["enemy_brutamontes", "enemy_brutamontes", "enemy_brutamontes"],
	["enemy_veloz", "enemy_brutamontes", "enemy_veloz"],
	["enemy_brutamontes", "enemy_veloz", "enemy_brutamontes"],
	["enemy_veloz", "enemy_veloz", "enemy_brutamontes"],
	["enemy_brutamontes", "enemy_brutamontes", "enemy_veloz"],
]
const TOWER_BOSS_ROTATION: Array = ["boss_celus", "boss_gokun_negro", "boss_sukun"]
# Capangas do chefão por altura: [a partir do andar, par de capangas].
const TOWER_BOSS_ESCORTS: Array = [
	[60, ["enemy_brutamontes", "enemy_veloz"]],
	[30, ["enemy_brutamontes", "enemy_sombra"]],
	[1, ["enemy_sombra", "enemy_veloz"]],
]
const TOWER_ELITE_FACTOR: float = 1.30 # mult individual do mini-elite
const TOWER_MILESTONE_ELITE_FACTOR: float = 1.45 # elite de marco (25, 75...)
const TOWER_MILESTONE_BOSS_FACTOR: float = 1.15 # chefão de marco (50, 100...)
# Faixas de dificuldade: uma a cada 10 andares; depois da última o nome
# fica e o número da faixa continua subindo (sem teto).
const TOWER_DIFFICULTY_NAMES: Array = [
	"Base da Torre", "Desafiante", "Veterano", "Mestre", "Grão-Mestre",
	"Lendário", "Mítico", "Celestial", "Divino", "Além do Infinito",
]


static func tower_is_boss(floor_number: int) -> bool:
	return maxi(1, floor_number) % 10 == 0


## Mini-elite a cada 5 andares que não são de chefão (5, 15, 25...).
static func tower_is_elite(floor_number: int) -> bool:
	var f: int = maxi(1, floor_number)
	return f % 5 == 0 and not tower_is_boss(f)


## Marco maior: andar 10 e depois a cada 25 (25, 50, 75, 100...).
static func tower_is_milestone(floor_number: int) -> bool:
	var f: int = maxi(1, floor_number)
	return f == 10 or f % 25 == 0


## Multiplicador de força do andar. Cresce em TODO andar, sem teto:
## 0.82 + 0.022/andar + 0.03 permanente por chefão já passado.
static func tower_mult(floor_number: int) -> float:
	var f: int = maxi(1, floor_number)
	return 0.82 + 0.022 * float(f - 1) + 0.03 * float(f / 10)


## Nível do inimigo: sobe até o cap; acima dele quem escala é o mult.
static func tower_enemy_level(floor_number: int) -> int:
	return clampi(2 + maxi(1, floor_number) / 2, 4, MAX_LEVEL)


## {tier, name}: faixa nomeada a cada 10 andares, número sem teto.
static func tower_difficulty(floor_number: int) -> Dictionary:
	var f: int = maxi(1, floor_number)
	var tier: int = (f - 1) / 10 + 1
	var tier_name: String = String(TOWER_DIFFICULTY_NAMES[
		mini(tier - 1, TOWER_DIFFICULTY_NAMES.size() - 1)])
	return {"tier": tier, "name": "Faixa %d — %s" % [tier, tier_name]}


## Próximo andar de chefão a partir de f (o próprio f, se for chefão).
static func tower_next_boss_floor(floor_number: int) -> int:
	var f: int = maxi(1, floor_number)
	return ((f + 9) / 10) * 10


## Próximo marco a partir de f (o próprio f, se for marco).
static func tower_next_milestone(floor_number: int) -> int:
	var f: int = maxi(1, floor_number)
	if f <= 10:
		return 10
	return ((f + 24) / 25) * 25


## Bônus de cristais do marco (pago uma vez só): 4 por andar do marco.
static func tower_milestone_bonus(floor_number: int) -> int:
	var f: int = maxi(1, floor_number)
	return 4 * f if tower_is_milestone(f) else 0


## Todos os marcos até o andar dado (para retroativo de save antigo).
static func tower_milestones_up_to(floor_number: int) -> Array:
	var out: Array = []
	var f: int = maxi(0, floor_number)
	if f >= 10:
		out.append(10)
	var m: int = 25
	while m <= f:
		out.append(m)
		m += 25
	return out


## Marcos já vencidos (<= tower_best) e ainda não pagos. Save antigo,
## sem tower_milestones, entra aqui: a UI paga e marca uma vez só.
## Devolve [{floor, crystals}, ...] em ordem crescente.
static func tower_unclaimed_milestones(tower_best: int,
		claimed: Dictionary) -> Array:
	var out: Array = []
	for m in tower_milestones_up_to(tower_best):
		if not bool(claimed.get(str(int(m)), false)):
			out.append({"floor": int(m),
				"crystals": tower_milestone_bonus(int(m))})
	return out


## Recompensa detalhada do andar (sem considerar save): componentes e
## totais de primeira vez vs repetição. tower_reward aplica o save.
static func tower_rewards(floor_number: int) -> Dictionary:
	var f: int = maxi(1, floor_number)
	var is_boss: bool = tower_is_boss(f)
	var is_elite: bool = tower_is_elite(f)
	var is_milestone: bool = tower_is_milestone(f)
	var crystals_base: int = (60 + f * 4) if is_boss else (20 + f * 2)
	var elite_bonus: int = (10 + f) if is_elite else 0
	var first_bonus: int = (30 + f * 3) if is_boss else (5 + f)
	var milestone_bonus: int = tower_milestone_bonus(f)
	var fragments: int = 0
	if is_boss:
		fragments = 3 + f / 10
	elif is_elite:
		fragments = 2
	if is_milestone:
		fragments += 5
	var xp: int = 40 + f * 4
	var objective_xp: int = (40 + f * 4) if is_boss else (20 + f * 2)
	return {
		"crystals_base": crystals_base,
		"elite_bonus": elite_bonus,
		"first_bonus": first_bonus,
		"milestone_bonus": milestone_bonus,
		# Primeira vez (com marco): base + elite + primeira vez + marco.
		"crystals_first_clear": crystals_base + elite_bonus + first_bonus
			+ milestone_bonus,
		# Repetição: só a base (e o bônus de elite, que é do andar).
		"crystals_repeat": crystals_base + elite_bonus,
		"fragments_per_hero": fragments, # só na primeira vez
		"xp": xp,
		"objective_xp": objective_xp, # só na primeira vez
		"xp_first_clear": xp + objective_xp,
	}


## O que conceder ao VENCER o andar, já considerando o save.
## Primeira vez = andar acima do recorde (tower_best). Bônus de marco só
## sai se ainda não estiver em claimed (tower_milestones do save); nesse
## caso milestone_to_claim = andar, para a UI marcar depois de conceder.
## Devolve o TOTAL (não somar info.crystals por cima).
static func tower_reward(floor_number: int, tower_best: int,
		claimed: Dictionary) -> Dictionary:
	var f: int = maxi(1, floor_number)
	var rewards: Dictionary = tower_rewards(f)
	var first_clear: bool = f > tower_best
	var milestone_due: bool = tower_is_milestone(f) \
		and not bool(claimed.get(str(f), false))
	var crystals: int = int(rewards["crystals_repeat"])
	if first_clear:
		crystals = int(rewards["crystals_base"]) \
			+ int(rewards["elite_bonus"]) + int(rewards["first_bonus"])
		if milestone_due:
			crystals += int(rewards["milestone_bonus"])
	return {
		"floor": f,
		"first_clear": first_clear,
		"crystals": crystals,
		"crystals_base": int(rewards["crystals_base"]),
		"elite_bonus": int(rewards["elite_bonus"]),
		"first_bonus": int(rewards["first_bonus"]) if first_clear else 0,
		"milestone_bonus": int(rewards["milestone_bonus"])
			if (first_clear and milestone_due) else 0,
		"milestone_to_claim": f if (first_clear and milestone_due) else 0,
		"fragments_per_hero": int(rewards["fragments_per_hero"])
			if first_clear else 0,
		"xp": int(rewards["xp"]),
		"objective_xp": int(rewards["objective_xp"]) if first_clear else 0,
		"xp_total": int(rewards["xp"])
			+ (int(rewards["objective_xp"]) if first_clear else 0),
	}


static func tower_floor(floor_number: int) -> Dictionary:
	var f: int = maxi(1, floor_number)
	var is_boss: bool = tower_is_boss(f)
	var is_elite: bool = tower_is_elite(f)
	var is_milestone: bool = tower_is_milestone(f)
	var mult: float = tower_mult(f)
	var level: int = tower_enemy_level(f)
	var enemies: Array
	var enemy_mults: Array = [mult, mult, mult]
	var enemy_elites: Array = [false, false, false]
	if is_boss:
		var boss_id: String = String(TOWER_BOSS_ROTATION[(f / 10 - 1) % TOWER_BOSS_ROTATION.size()])
		var escorts: Array = ["enemy_sombra", "enemy_veloz"]
		for entry in TOWER_BOSS_ESCORTS:
			if f >= int(entry[0]):
				escorts = (entry[1] as Array).duplicate()
				break
		enemies = [boss_id, String(escorts[0]), String(escorts[1])]
		if is_milestone and f > 10:
			# Chefão de marco (50, 100...): o marco maior morde de verdade.
			enemy_mults[0] = mult * TOWER_MILESTONE_BOSS_FACTOR
			enemy_elites[0] = true
	else:
		var rotation: Array = TOWER_ENEMY_ROTATION
		if f >= 60:
			rotation = TOWER_ENEMY_ROTATION_TOP
		elif f >= 30:
			rotation = TOWER_ENEMY_ROTATION_HIGH
		enemies = (rotation[(f - 1) % rotation.size()] as Array).duplicate()
		if is_elite:
			# Mini-elite: slot 0 vira o tanque da composição, mais forte
			# que o andar (mult individual) e marcado para a UI destacar.
			enemies[0] = "enemy_brutamontes"
			enemy_mults[0] = mult * (TOWER_MILESTONE_ELITE_FACTOR
				if is_milestone else TOWER_ELITE_FACTOR)
			enemy_elites[0] = true
	var rewards: Dictionary = tower_rewards(f)
	var difficulty: Dictionary = tower_difficulty(f)
	var kind: String = "normal"
	if is_boss:
		kind = "milestone_boss" if is_milestone else "boss"
	elif is_elite:
		kind = "milestone_elite" if is_milestone else "elite"
	var floor_name: String = "Andar %d" % f
	if is_boss and is_milestone:
		floor_name = "MARCO — CHEFÃO do andar %d" % f
	elif is_boss:
		floor_name = "CHEFÃO do andar %d" % f
	elif is_elite and is_milestone:
		floor_name = "MARCO — ELITE do andar %d" % f
	elif is_elite:
		floor_name = "ELITE do andar %d" % f
	# Estoque extra de itens NA batalha deste andar (ajuda a subir):
	# elite +1 cura, chefão +1 energia, marco +1 pena de retorno.
	var item_bonus: Dictionary = {}
	if is_elite:
		item_bonus["item_cura"] = 1
	if is_boss:
		item_bonus["item_energia"] = 1
	if is_milestone:
		item_bonus["item_revive"] = 1
	return {
		"floor": f, "boss": is_boss, "elite": is_elite,
		"milestone": is_milestone, "kind": kind, "enemies": enemies,
		"mult": mult, "enemy_mults": enemy_mults,
		"enemy_elites": enemy_elites, "item_bonus": item_bonus,
		"level": level, "level_capped": level >= MAX_LEVEL,
		# Força efetiva do andar (mult x nível): monotônica e sem teto,
		# continua subindo depois que o nível trava no cap.
		"power_index": mult * level_multiplier(level),
		"difficulty_tier": int(difficulty["tier"]),
		"difficulty_name": String(difficulty["name"]),
		"next_boss_floor": tower_next_boss_floor(f),
		"next_milestone": tower_next_milestone(f),
		"floors_to_milestone": tower_next_milestone(f) - f,
		"rewards": rewards,
		# Legado (padrão dos capítulos): crystals = base, first_bonus à
		# parte. Para conceder, prefira tower_reward() (total pronto).
		"crystals": int(rewards["crystals_base"]),
		"first_bonus": int(rewards["first_bonus"]),
		"milestone_bonus": int(rewards["milestone_bonus"]),
		"fragments_per_hero": int(rewards["fragments_per_hero"]),
		"xp": int(rewards["xp"]),
		"objective_xp": int(rewards["objective_xp"]),
		"name": floor_name,
	}


# ------------------------------------------------------------------ estrelas
static func stars_for_fragments(fragments: int) -> int:
	return mini(MAX_STARS, maxi(0, fragments) / FRAGMENTS_PER_STAR)


static func star_multiplier(stars: int) -> float:
	return 1.0 + STAR_STAT_BONUS * float(clampi(stars, 0, MAX_STARS))
