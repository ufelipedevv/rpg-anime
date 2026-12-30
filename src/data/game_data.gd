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
# v2.2 (grind, ordem do gerente): mitico 30->25 e lendario 80->60.
# Com pool lendario de 23, o tier 3 de um lendario especifico custava
# mediana ~2.269 invocacoes (Rodada 6); pity mais curto + poeira de
# evolucao (abaixo) cortam a mediana e principalmente a cauda (p90),
# sem inflar poder: stats/estrelas/evolucao (+15% teto) nao mudam.
const PITY_LIMITS: Dictionary = {"raro": 10, "mitico": 25, "lendario": 60}
# Taxa EFETIVA de longo prazo ja com o pity (Rodada 1, veredito AAA:
# tela anunciava lendario 1% e o real e 1,955%). Valor exato por DP
# estacionaria dos contadores de pity, confirmado por simulacao de
# 400 mil invocacoes (balance_table confere com tolerancia). A tela
# de invocacao deve mostrar ESTA taxa ao lado da base.
# v2.2: recalculada p/ pity 10/25/60 (DP estacionaria em
# v2.2-pendencias/sim_economia.py: antes 52,50/25,77/13,52/6,25/1,95).
const EFFECTIVE_CHANCES: Dictionary = {
	"comum": 52.21, "incomum": 25.63, "raro": 13.33,
	"mitico": 6.48, "lendario": 2.36,
}
# Rodada 2 (economia): custo 20. A campanha paga 5.040 cristais =
# 252 invocacoes (era 504: 17/20 contas completavam os 35 so com a
# campanha e o gacha morria). Com 252, mediana 33/35 e completar
# vira objetivo da Torre. Farm repetivel (Torre/Sobrevivencia/
# rapida) dobrou junto: invocacoes por batalha de farm nao mudam.
# Catalogo 20/raridade (135 invocaveis): com as 252 da campanha a
# mediana vira 88/135 (medida) (elenco forte, longe de completar) e completar
# sem ajuste levaria ~4.300 invocacoes em media (coupon collector,
# lendario 23 no pool a 1,96% efetivo) -- absurdo. Ajuste minimo:
# PITY DE COLECAO -- no maximo 40 invocacoes sem heroi NOVO; a 40a
# garante um faltante (raridade sorteada entre as que tem faltante,
# ponderada pelas chances base). Simulado: completar ~1.265
# invocacoes em media (p90 ~1.390), campanha continua 88/135.
# v2.2 (grind): 40->30. A campanha (252) segue com mediana ~88/135
# (a garantia quase nao morde no comeco); completar os 135 cai de
# mediana ~1.324 p/ ~1.120 invocacoes (sim_economia.py, mesmas seeds).
const PITY_NOVO_LIMIT: int = 30
const SUMMON_COST_CRYSTALS: int = 20
const VICTORY_CRYSTALS: int = 40
const STARTING_CRYSTALS: int = 200 # primeiro x10 continua possivel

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
		"id": "ability_special_area", "kind": "special", "power": 1.25,
		"energy_gain": 0, "energy_cost": 35, "target": "all_enemies",
	},
	"ability_ultimate_single": {
		"id": "ability_ultimate_single", "kind": "ultimate", "power": 3.2,
		"energy_gain": 0, "energy_cost": 100, "target": "single",
	},
	"ability_ultimate_area": {
		"id": "ability_ultimate_area", "kind": "ultimate", "power": 2.15,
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
# Catalogo 20/raridade: pool de cada classe cresceu (7/8/10/7/3 ->
# 27/28/30/27/23), entao a duplicata de um heroi ESPECIFICO ficou
# 3-7,7x mais rara. Fragmentos/cartas por duplicata escalam na
# mesma proporcao p/ o esperado em invocacoes ficar o da Rodada 2
# (tier 1 ~214-524, tier 3 ~643-1.571; balance_table confere).
# Duplicata lendaria vira evento raro e generoso (112 = 2 tiers +
# 12 cartas, estrela cheia): e o preco de manter o esperado sem
# mexer em custo/chance/regra 50+50+50 do gerente.
const DUPLICATE_FRAGMENTS: Dictionary = {
	"comum": 12, "incomum": 18, "raro": 24, "mitico": 46, "lendario": 112,
}
# Rodada 2: duplicata tambem rende CARTAS de evolucao por raridade
# (a regra do gerente continua 50+50+50 cartas). Antes era 1 carta
# por duplicata: tier 3 de um raro = ~10.154 invocacoes medidas,
# inalcancavel. Agora o esperado por raridade fica ~670-1.400
# invocacoes p/ tier 3 (~220-470 p/ tier 1), uniforme entre classes.
# (Valores reescalados no catalogo 20/raridade, ver acima.)
# Rodada 6 (medido, nao analitico): com 12/18/24/46/112 o teto
# discreto (ceil de 150/cartas) dobrava a mediana real do lendario
# (3.202 invocacoes p/ tier 3 de um heroi especifico, meta ~1.572).
# Valores novos dividem os 50 do tier sem desperdicio: duplicatas
# p/ tier 3 = 9/6/5/3/1, esperado ~460-1.300 invocacoes.
const EVOLUTION_CARDS_PER_DUPLICATE: Dictionary = {
	"comum": 17, "incomum": 25, "raro": 34, "mitico": 50, "lendario": 150,
}
# v2.2 (grind): POEIRA DE EVOLUCAO. Toda duplicata tambem rende poeira
# por raridade; 10 poeira = 1 carta coringa que completa a evolucao de
# QUALQUER heroi (consumida so no que faltar depois das cartas do
# proprio heroi; regra 50+50+50 do gerente nao muda). Sem isso, evoluir
# um lendario especifico dependia 100% de sair ELE de novo num pool de
# 23 (mediana ~2.269 invocacoes, Rodada 6) e duplicata dos outros 134
# nao ajudava em nada. Com poeira, todo grind conta p/ o heroi que o
# jogador escolheu: esperado ~2 poeira/invocacao com a colecao cheia
# (1 coringa a cada ~5 invocacoes). Save: campo aditivo
# "evolution_dust" (save antigo nasce 0, nada se perde).
const EVOLUTION_DUST_PER_DUPLICATE: Dictionary = {
	"comum": 1, "incomum": 2, "raro": 3, "mitico": 5, "lendario": 10,
}
const EVOLUTION_DUST_PER_CARD: int = 10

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
		"hp": 335, "atk": 58, "def": 26, "speed": 125, "color": "#ffb02e",
		"description": "Velocidade e clones. Age primeiro e prepara o campo.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Kunai Rápida", "special": "Esfera Espiral", "ultimate": "Esfera Gigante dos Clones"},
	},
	"hero_ichiro": {
		"id": "hero_ichiro", "name": "Ichirō", "rarity": "raro", "summonable": true,
		"hp": 355, "atk": 63, "def": 27, "speed": 107, "color": "#2e2e38",
		"description": "Espadachim de crítico. Dano altíssimo num alvo só, defesa baixa.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Corte Preciso", "special": "Onda Crescente Negra", "ultimate": "Onda Negra Final"},
	},
	# --- Comum (genericos) ---
	"hero_ninja_aprendiz": {
		"id": "hero_ninja_aprendiz", "name": "Shinora", "rarity": "comum", "summonable": true,
		"hp": 280, "atk": 49, "def": 24, "speed": 105, "color": "#7a8a99",
		"description": "Borboletas e veneno: rápida, precisa e letal.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Ferrão da Borboleta", "special": "Dança das Pétalas", "ultimate": "Enxame Venenoso"},
	},
	"hero_pirata_novato": {
		"id": "hero_pirata_novato", "name": "Sanjuro", "rarity": "comum", "summonable": true,
		"hp": 310, "atk": 48, "def": 26, "speed": 88, "color": "#a9744f",
		"description": "Cozinheiro pirata: perna de fogo e coração mole.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Espadada", "special": "Corte Giratório", "ultimate": "Golpe do Capitão"},
	},
	"hero_guerreiro_ki": {
		"id": "hero_guerreiro_ki", "name": "Kairo, o Guerreiro de Ki", "rarity": "comum", "summonable": true,
		"hp": 300, "atk": 50, "def": 25, "speed": 95, "color": "#c9a227",
		"description": "Veterano do deserto: punho do lobo e rajada de ki em área.", "abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Palma de Ki", "special": "Rajada", "ultimate": "Onda Total"},
	},
	"hero_shinigami_aprendiz": {
		"id": "hero_shinigami_aprendiz", "name": "Byakuro das Pétalas", "rarity": "comum", "summonable": true,
		"hp": 285, "atk": 52, "def": 22, "speed": 102, "color": "#4a4a5a",
		"description": "Capitão das pétalas: mil lâminas dançam por ele.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Corte", "special": "Passo Veloz", "ultimate": "Corte Espiritual"},
	},
	"hero_cacador_novato": {
		"id": "hero_cacador_novato", "name": "Caçador Novato", "rarity": "comum", "summonable": true,
		"hp": 305, "atk": 50, "def": 27, "speed": 92, "color": "#5a7d4f",
		"description": "Punho firme.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Soco", "special": "Soco Carregado", "ultimate": "Impacto Total"},
	},
	"hero_feiticeiro_aprendiz": {
		"id": "hero_feiticeiro_aprendiz", "name": "Feiticeiro Aprendiz", "rarity": "comum", "summonable": true,
		"hp": 285, "atk": 51, "def": 21, "speed": 90, "color": "#6a5a8a",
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
		"hp": 330, "atk": 57, "def": 29, "speed": 94, "color": "#2e7d5b",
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
		"hp": 390, "atk": 68, "def": 34, "speed": 112, "color": "#7a5cff",
		"description": "Espadachim do futuro, anti-chefão.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Corte Futuro", "special": "Queima de Ki", "ultimate": "Feixe da Espada da Esperança"},
	},
	"hero_goji": {
		"id": "hero_goji", "name": "Goji", "rarity": "mitico", "summonable": true,
		"hp": 380, "atk": 70, "def": 36, "speed": 106, "color": "#4a6aff",
		"description": "Feiticeiro vendado, escudo e atordoamento.", "abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Toque Infinito", "special": "Azul e Vermelho", "ultimate": "Fusão Roxa"},
	},
	"hero_vejiro": {
		"id": "hero_vejiro", "name": "Vejiro, o Príncipe", "rarity": "mitico", "summonable": true,
		"hp": 385, "atk": 72, "def": 32, "speed": 110, "color": "#5a3aff",
		"description": "Orgulho e poder bruto.", "abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Soco Real", "special": "Chuva de Ki", "ultimate": "Canhão do Príncipe"},
	},
	# --- Lendário ---
	"hero_gokun_is": {
		"id": "hero_gokun_is", "name": "Gokun Instinto Superior", "rarity": "lendario", "summonable": true,
		"hp": 440, "atk": 79, "def": 40, "speed": 130, "color": "#e8e8f2",
		"description": "O corpo se move sozinho.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Golpe Instintivo", "special": "Desvio Perfeito", "ultimate": "Rajada Instintiva"},
	},
	"hero_saito": {
		"id": "hero_saito", "name": "Saito, o Careca de Um Soco", "rarity": "lendario", "summonable": true,
		"hp": 420, "atk": 90, "def": 38, "speed": 85, "color": "#f5d921",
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
	"hero_mira": {
		"id": "hero_mira", "name": "Mira do Espelho", "rarity": "incomum", "summonable": true,
		"hp": 320, "atk": 56, "def": 26, "speed": 108, "color": "#4ad8e8",
		"description": "Forma demoníaca: garras, asas e atordoamento num alvo só.",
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
		"description": "Maga da água: dano em área forte sozinha; o veneno é só bônus.",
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
		"id": "hero_kaito", "name": "Gaaro da Areia", "rarity": "mitico", "summonable": true,
		"hp": 385, "atk": 69, "def": 35, "speed": 108, "color": "#2ee6a8",
		"description": "A areia protege ele sozinha: escudo vivo e caixão de areia.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Corte de Jade", "special": "Muralha de Cristal", "ultimate": "Espada da Montanha Partida"},
	},
	# --- v1.8: 8 novos do catalogo aprovado pelo Felipe (29/12/2026),
	# ordem do gerente Stanley: MUGEN amados e fortes, stats dentro da
	# faixa da raridade, equipe balanceada. ---
	"hero_escanoro": {
		"id": "hero_escanoro", "name": "Escanoro, o Sol do Meio-Dia", "rarity": "lendario", "summonable": true,
		"hp": 440, "atk": 86, "def": 39, "speed": 86, "color": "#ff9a1f",
		"description": "O orgulho do sol: dano pesado e lento, queima quem encosta.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Machado do Sol", "special": "Mini Sol", "ultimate": "Orgulho do Meio-Dia"},
	},
	"hero_sasuken": {
		"id": "hero_sasuken", "name": "Sasuken, o Vingador", "rarity": "mitico", "summonable": true,
		"hp": 382, "atk": 71, "def": 33, "speed": 112, "color": "#6a5cff",
		"description": "Vingador veloz: lâmina elétrica e atordoamento num alvo só.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Kunai Veloz", "special": "Lâmina Elétrica", "ultimate": "Armadura Espectral"},
	},
	"hero_meliodo": {
		"id": "hero_meliodo", "name": "Meliodo, o Pecado da Ira", "rarity": "mitico", "summonable": true,
		"hp": 386, "atk": 70, "def": 34, "speed": 112, "color": "#3ddc97",
		"description": "Capitão dos pecados: controle, contra-ataque e fúria em área.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Corte Demoníaco", "special": "Contra-Ataque Total", "ultimate": "Fúria do Pecado"},
	},
	"hero_aizeno": {
		"id": "hero_aizeno", "name": "Aizeno, o Capitão Traidor", "rarity": "mitico", "summonable": true,
		"hp": 384, "atk": 69, "def": 35, "speed": 108, "color": "#7fd4ff",
		"description": "Ilusão perfeita: controla o campo inteiro e envenena todos.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Corte Hipnótico", "special": "Prisão de Luz", "ultimate": "Hipnose Absoluta"},
	},
	"hero_acer": {
		"id": "hero_acer", "name": "Acer das Chamas", "rarity": "raro", "summonable": true,
		"hp": 348, "atk": 63, "def": 25, "speed": 104, "color": "#ff5a2e",
		"description": "Punho de fogo: dano em área com queimadura contínua.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Punho de Fogo", "special": "Colunas de Chamas", "ultimate": "Imperador das Chamas"},
	},
	"hero_erzana": {
		"id": "hero_erzana", "name": "Erzana, a Rainha das Fadas", "rarity": "raro", "summonable": true,
		"hp": 358, "atk": 61, "def": 30, "speed": 100, "color": "#ff4a7a",
		"description": "Rainha das espadas: híbrida sólida com escudo para a equipe.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Espada Celeste", "special": "Dança das Lâminas", "ultimate": "Armadura da Rainha"},
	},
	"hero_killuo": {
		"id": "hero_killuo", "name": "Killuo, o Assassino Elétrico", "rarity": "raro", "summonable": true,
		"hp": 328, "atk": 60, "def": 24, "speed": 124, "color": "#b8e6ff",
		"description": "Velocidade extrema: age primeiro e atordoa com eletricidade.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Garra Assassina", "special": "Relâmpago Veloz", "ultimate": "Deus do Trovão"},
	},
	"hero_astaro": {
		"id": "hero_astaro", "name": "Astaro, o Anti-Magia", "rarity": "incomum", "summonable": true,
		"hp": 325, "atk": 57, "def": 28, "speed": 96, "color": "#8a8a9a",
		"description": "Linha de frente anti-magia: aguenta dano e protege aliados.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Espada Negra", "special": "Corte Anti-Magia", "ultimate": "Demônio Interior"},
	},
	# --- 100 do catalogo 20/raridade aprovado por Felipe (29/12/2026):
	# sprite MUGEN profissional de pack de fa (autor no README/creditos),
	# nome ficticio, stats na faixa da raridade. Obitaro PROVISORIO
	# (slot do Madaro ate a cota do Drive resetar). ---
	"hero_alibaro": {
		"id": "hero_alibaro", "name": "Alibaro, o Príncipe", "rarity": "comum", "summonable": true,
		"hp": 294, "atk": 51, "def": 22, "speed": 99, "color": "#ff5a2e",
		"description": "Príncipe de espada flamejante e um gênio ao lado.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Corte de Fogo", "special": "Lâmina do Gênio", "ultimate": "Chamas do Palácio"},
	},
	"hero_apuru": {
		"id": "hero_apuru", "name": "Apuru, o Músico do Mar", "rarity": "comum", "summonable": true,
		"hp": 287, "atk": 47, "def": 24, "speed": 97, "color": "#ffd23f",
		"description": "Músico do mar: o corpo é instrumento, o ritmo é arma.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Nota Aguda", "special": "Explosão Sonora", "ultimate": "Sinfonia do Mar"},
	},
	"hero_bartolo": {
		"id": "hero_bartolo", "name": "Bartolo, o Canibal da Barreira", "rarity": "comum", "summonable": true,
		"hp": 310, "atk": 47, "def": 27, "speed": 84, "color": "#3ddc97",
		"description": "Fã número um com barreira invisível: ninguém passa.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Soco da Barreira", "special": "Muro Invisível", "ultimate": "Barreira Suprema"},
	},
	"hero_blastuga": {
		"id": "hero_blastuga", "name": "Blastuga, o Canhão de Água", "rarity": "comum", "summonable": true,
		"hp": 310, "atk": 47, "def": 27, "speed": 84, "color": "#3a8aff",
		"description": "Fortaleza de casco e canhões de água nas costas.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Jato de Água", "special": "Canhão Duplo", "ultimate": "Dilúvio do Casco"},
	},
	"hero_erisa": {
		"id": "hero_erisa", "name": "Erisa, a Espadachim Nobre", "rarity": "comum", "summonable": true,
		"hp": 291, "atk": 52, "def": 22, "speed": 94, "color": "#ff7ab0",
		"description": "Espadachim nobre de lâmina de vento e orgulho ferido.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Corte Nobre", "special": "Lâmina do Vento", "ultimate": "Dança da Espada Real"},
	},
	"hero_eujio": {
		"id": "hero_eujio", "name": "Eujio, o Cavaleiro do Gelo", "rarity": "comum", "summonable": true,
		"hp": 286, "atk": 49, "def": 24, "speed": 104, "color": "#9ad8ff",
		"description": "Cavaleiro de espada de gelo e juramento eterno.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Corte Gelado", "special": "Rosa de Gelo", "ultimate": "Jardim Congelado"},
	},
	"hero_gengaro": {
		"id": "hero_gengaro", "name": "Gengaro, o Sombra Viva", "rarity": "comum", "summonable": true,
		"hp": 286, "atk": 48, "def": 24, "speed": 95, "color": "#8a5cff",
		"description": "Sombra viva que ri no escuro e rouba o sono.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Garra Sombria", "special": "Pesadelo", "ultimate": "Gargalhada Final"},
	},
	"hero_hinara": {
		"id": "hero_hinara", "name": "Hinara, a Herdeira do Olhar", "rarity": "comum", "summonable": true,
		"hp": 292, "atk": 49, "def": 24, "speed": 105, "color": "#b8a8ff",
		"description": "Herdeira do olhar que enxerga tudo: palmas suaves que travam o rival.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Palma Suave", "special": "Palmas em Cascata", "ultimate": "Punhos do Leão Branco"},
	},
	"hero_inumaro": {
		"id": "hero_inumaro", "name": "Inumaro, a Voz Amaldiçoada", "rarity": "comum", "summonable": true,
		"hp": 305, "atk": 46, "def": 26, "speed": 93, "color": "#d8d8e8",
		"description": "Voz amaldiçoada: cada palavra vira ordem que o corpo obedece.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Palavra Curta", "special": "Não se Mexa", "ultimate": "Explode"},
	},
	"hero_jaburo": {
		"id": "hero_jaburo", "name": "Jaburo, o Unicórnio", "rarity": "comum", "summonable": true,
		"hp": 310, "atk": 47, "def": 27, "speed": 86, "color": "#7ad8ff",
		"description": "Cavaleiro do Unicórnio: chifre de cosmo e escudo de honra.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Soco de Cosmo", "special": "Chifre Galopante", "ultimate": "Galope do Unicórnio"},
	},
	"hero_kurino": {
		"id": "hero_kurino", "name": "Kurino, o Monge Careca", "rarity": "comum", "summonable": true,
		"hp": 291, "atk": 48, "def": 23, "speed": 86, "color": "#ff8c2e",
		"description": "Monge careca de coração gigante: disco de energia que corta e volta.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Soco do Templo", "special": "Disco Cortante", "ultimate": "Chuva de Discos"},
	},
	"hero_lenali": {
		"id": "hero_lenali", "name": "Lenali, a das Botas Negras", "rarity": "comum", "summonable": true,
		"hp": 286, "atk": 50, "def": 21, "speed": 105, "color": "#2ee6a8",
		"description": "Botas negras que quebram o chão: velocidade com peso.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Chute da Bota", "special": "Salto Sísmico", "ultimate": "Impacto das Botas"},
	},
	"hero_mercuria": {
		"id": "hero_mercuria", "name": "Mercuria, a da Neblina", "rarity": "comum", "summonable": true,
		"hp": 298, "atk": 48, "def": 23, "speed": 88, "color": "#57c8ff",
		"description": "Guardiã da neblina e da mente fria: some e congela.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Bolha de Névoa", "special": "Névoa Cegante", "ultimate": "Mar de Gelo"},
	},
	"hero_mistaro": {
		"id": "hero_mistaro", "name": "Mistaro, o Pistoleiro", "rarity": "comum", "summonable": true,
		"hp": 293, "atk": 51, "def": 22, "speed": 93, "color": "#c93a6a",
		"description": "Pistoleiro de seis balas com vontade própria.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Tiro Certeiro", "special": "Balas que Curvam", "ultimate": "Sexteto Fatal"},
	},
	"hero_miwana": {
		"id": "hero_miwana", "name": "Miwana, a Espadachim", "rarity": "comum", "summonable": true,
		"hp": 305, "atk": 47, "def": 26, "speed": 89, "color": "#4a7aff",
		"description": "Espadachim de katana simples e coragem rara: corta para proteger.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Corte Simples", "special": "Postura da Lâmina", "ultimate": "Corte que Protege"},
	},
	"hero_ranmaro": {
		"id": "hero_ranmaro", "name": "Ranmaro, o Meio-a-Meio", "rarity": "comum", "summonable": true,
		"hp": 287, "atk": 49, "def": 21, "speed": 104, "color": "#ff9a5a",
		"description": "Meio-a-meio das artes marciais: água fria muda tudo.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Soco Rápido", "special": "Punhos em Chuva", "ultimate": "Tornado do Dragão"},
	},
	"hero_ringoro": {
		"id": "hero_ringoro", "name": "Ringoro, o Relojoeiro", "rarity": "comum", "summonable": true,
		"hp": 285, "atk": 49, "def": 24, "speed": 98, "color": "#c98a4b",
		"description": "Relojoeiro do duelo: o tempo dele sempre acerta o alvo.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Tiro do Ponteiro", "special": "Minutos Roubados", "ultimate": "Hora Final"},
	},
	"hero_rubina": {
		"id": "hero_rubina", "name": "Rubina, a Rosa Veloz", "rarity": "comum", "summonable": true,
		"hp": 288, "atk": 50, "def": 21, "speed": 105, "color": "#ff2e4a",
		"description": "Rosa veloz de foice enorme e pétalas no rastro.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Corte da Foice", "special": "Pétalas Cortantes", "ultimate": "Tempestade de Rosas"},
	},
	"hero_videla": {
		"id": "hero_videla", "name": "Videla, a Lutadora", "rarity": "comum", "summonable": true,
		"hp": 281, "atk": 49, "def": 21, "speed": 105, "color": "#ff6a8a",
		"description": "Lutadora de rua de coração justo: chutes rápidos, só técnica.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Chute Alto", "special": "Sequência de Chutes", "ultimate": "Chute Giratório Final"},
	},
	"hero_yamaro": {
		"id": "hero_yamaro", "name": "Yamaro, o Lobo do Deserto", "rarity": "comum", "summonable": true,
		"hp": 294, "atk": 50, "def": 23, "speed": 86, "color": "#e8a13c",
		"description": "Lobo do deserto: garra que rasga e orgulho que não cai.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Garra do Lobo", "special": "Presas em Fúria", "ultimate": "Lobo Faminto Final"},
	},
	"hero_aijis": {
		"id": "hero_aijis", "name": "Aijis, a Androide do Coração", "rarity": "incomum", "summonable": true,
		"hp": 330, "atk": 55, "def": 29, "speed": 102, "color": "#ffd9a8",
		"description": "Androide de coração humano: metralha e protege quem ama.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Rajada Curta", "special": "Modo de Batalha", "ultimate": "Coração em Chamas"},
	},
	"hero_anina": {
		"id": "hero_anina", "name": "Anina, a Titã Fêmea", "rarity": "incomum", "summonable": true,
		"hp": 330, "atk": 53, "def": 29, "speed": 100, "color": "#e8b06a",
		"description": "Titã fêmea de cristal: endurece a pele e esmaga.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Soco Endurecido", "special": "Chute de Cristal", "ultimate": "Forma Titã"},
	},
	"hero_armostrong": {
		"id": "hero_armostrong", "name": "Armostrong, o Alquimista Forte", "rarity": "incomum", "summonable": true,
		"hp": 330, "atk": 53, "def": 29, "speed": 96, "color": "#ffd9a8",
		"description": "Alquimista forte de família: músculo, pedra e lágrima.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Soco Alquímico", "special": "Punho de Pedra da Família", "ultimate": "Técnica Secreta da Família"},
	},
	"hero_ayatoro": {
		"id": "hero_ayatoro", "name": "Ayatoro, o Coelho Negro", "rarity": "incomum", "summonable": true,
		"hp": 316, "atk": 58, "def": 24, "speed": 109, "color": "#6a5cff",
		"description": "Coelho negro de asas cortantes e raiva contida.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Asa Cortante", "special": "Plumas de Cristal", "ultimate": "Céu de Lâminas"},
	},
	"hero_escaro": {
		"id": "hero_escaro", "name": "Escaro, o da Destruição", "rarity": "incomum", "summonable": true,
		"hp": 311, "atk": 58, "def": 24, "speed": 101, "color": "#8a5a30",
		"description": "Braço da destruição: desmonta o que toca.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Toque que Desmonta", "special": "Braço Destruidor", "ultimate": "Destruição Total"},
	},
	"hero_hassano": {
		"id": "hero_hassano", "name": "Hassano, o Assassino", "rarity": "incomum", "summonable": true,
		"hp": 302, "atk": 57, "def": 23, "speed": 109, "color": "#6a6a8a",
		"description": "Assassino de mil faces: a adaga vem de onde ninguém vê.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Adaga Oculta", "special": "Dança das Facas", "ultimate": "Mil Faces"},
	},
	"hero_jairo": {
		"id": "hero_jairo", "name": "Jairo, o do Spin", "rarity": "incomum", "summonable": true,
		"hp": 309, "atk": 54, "def": 26, "speed": 106, "color": "#c98a4b",
		"description": "Esferas de aço girando na proporção perfeita.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Esfera Giratória", "special": "Spin Dourado", "ultimate": "Rotação Infinita"},
	},
	"hero_juzoro": {
		"id": "hero_juzoro", "name": "Juzoro, o Costurado", "rarity": "incomum", "summonable": true,
		"hp": 296, "atk": 57, "def": 23, "speed": 108, "color": "#e8e8f2",
		"description": "Costurado e risonho: foice grande, medo nenhum.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Corte da Foice Costurada", "special": "Dança Costurada", "ultimate": "Costura Final"},
	},
	"hero_kazukio": {
		"id": "hero_kazukio", "name": "Kazukio, o da Lança Solar", "rarity": "incomum", "summonable": true,
		"hp": 311, "atk": 57, "def": 24, "speed": 110, "color": "#ffb02e",
		"description": "Lança solar que queima a própria vida para proteger.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Lança Flamejante", "special": "Estocada Solar", "ultimate": "Sol Interior"},
	},
	"hero_kloe": {
		"id": "hero_kloe", "name": "Kloe, a Pequena Maga", "rarity": "incomum", "summonable": true,
		"hp": 295, "atk": 55, "def": 23, "speed": 111, "color": "#ff7ab0",
		"description": "Pequena maga de lâminas gêmeas e magia emprestada.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Corte Gêmeo", "special": "Lâminas Projetadas", "ultimate": "Chuva de Espadas"},
	},
	"hero_krorio": {
		"id": "hero_krorio", "name": "Krorio, o Vampiro", "rarity": "incomum", "summonable": true,
		"hp": 312, "atk": 58, "def": 24, "speed": 103, "color": "#b45cff",
		"description": "Vampiro de sangue que vira lâmina e sede sem fim.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Garra Carmesim", "special": "Lâminas de Sangue", "ultimate": "Banquete Escarlate"},
	},
	"hero_kulana": {
		"id": "hero_kulana", "name": "Kulana, a Princesa do Gelo", "rarity": "incomum", "summonable": true,
		"hp": 303, "atk": 56, "def": 26, "speed": 114, "color": "#9ad8ff",
		"description": "Princesa do gelo: patina, congela e quebra.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Chute Gelado", "special": "Sopro Congelante", "ultimate": "Diamante Eterno"},
	},
	"hero_maia_das_chamas": {
		"id": "hero_maia_das_chamas", "name": "Maia das Chamas", "rarity": "incomum", "summonable": true,
		"hp": 317, "atk": 56, "def": 25, "speed": 105, "color": "#ff4a2e",
		"description": "Leque de chamas e dança que incendeia a arena.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Leque Flamejante", "special": "Dança do Fogo", "ultimate": "Fênix Dançante"},
	},
	"hero_nomuro": {
		"id": "hero_nomuro", "name": "Nomuro, a Criatura da USJ", "rarity": "incomum", "summonable": true,
		"hp": 327, "atk": 55, "def": 29, "speed": 98, "color": "#5a5a72",
		"description": "Criatura feita para aguentar tudo e devolver em dobro.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Soco Brutal", "special": "Absorção de Impacto", "ultimate": "Regeneração Monstruosa"},
	},
	"hero_rafaelo": {
		"id": "hero_rafaelo", "name": "Rafaelo, o da Tartaruga", "rarity": "incomum", "summonable": true,
		"hp": 310, "atk": 57, "def": 24, "speed": 104, "color": "#c93a3a",
		"description": "Tartaruga de sai e temperamento explosivo.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Sai Giratório", "special": "Investida da Concha", "ultimate": "Fúria da Tartaruga"},
	},
	"hero_rohano": {
		"id": "hero_rohano", "name": "Rohano, o Mangaká", "rarity": "incomum", "summonable": true,
		"hp": 302, "atk": 56, "def": 26, "speed": 108, "color": "#3ddc97",
		"description": "Mangaká que lê a vida dos outros como página aberta.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Página Rasgada", "special": "Leitura Forçada", "ultimate": "Obra-Prima Final"},
	},
	"hero_serpiko": {
		"id": "hero_serpiko", "name": "Serpiko, o Espadachim do Vento", "rarity": "incomum", "summonable": true,
		"hp": 303, "atk": 57, "def": 23, "speed": 114, "color": "#7dd87d",
		"description": "Espadachim do vento de lâmina fina e passo leve.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Corte do Vento", "special": "Lâmina Sibilante", "ultimate": "Vendaval Cortante"},
	},
	"hero_shuno": {
		"id": "hero_shuno", "name": "Shuno, o da Corrente", "rarity": "incomum", "summonable": true,
		"hp": 321, "atk": 53, "def": 28, "speed": 104, "color": "#ff9ad8",
		"description": "Corrente de Andrômeda que protege antes de atacar.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Corrente Protetora", "special": "Nebulosa em Espiral", "ultimate": "Tempestade da Galáxia"},
	},
	"hero_tapiono": {
		"id": "hero_tapiono", "name": "Tapiono, o Herói da Ocarina", "rarity": "incomum", "summonable": true,
		"hp": 319, "atk": 54, "def": 28, "speed": 96, "color": "#ff7a3c",
		"description": "Herói da ocarina: melodia que sela o mal.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Corte do Herói", "special": "Melodia Seladora", "ultimate": "Canção da Ocarina"},
	},
	"hero_toruna": {
		"id": "hero_toruna", "name": "Toruna, a Empregada Dragão", "rarity": "incomum", "summonable": true,
		"hp": 325, "atk": 53, "def": 29, "speed": 96, "color": "#ff8a3c",
		"description": "Empregada dragão: serve chá e cospe fogo no mesmo turno.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Cauda de Dragão", "special": "Sopro de Fogo", "ultimate": "Dragão de Verdade"},
	},
	"hero_akamena": {
		"id": "hero_akamena", "name": "Akamena, a da Lâmina Venenosa", "rarity": "raro", "summonable": true,
		"hp": 330, "atk": 63, "def": 22, "speed": 124, "color": "#c9183a",
		"description": "Lâmina venenosa de um corte só: encostou, caiu.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Corte Silencioso", "special": "Lâmina Envenenada", "ultimate": "Um Corte Final"},
	},
	"hero_bakio": {
		"id": "hero_bakio", "name": "Bakio, o Ogro", "rarity": "raro", "summonable": true,
		"hp": 351, "atk": 66, "def": 23, "speed": 112, "color": "#d94f4f",
		"description": "Ogro das artes marciais: o corpo é a arma inteira.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Jab do Ogro", "special": "Sequência Brutal", "ultimate": "Punho que Quebra Ossos"},
	},
	"hero_greninjo": {
		"id": "hero_greninjo", "name": "Greninjo, o Ninja da Água", "rarity": "raro", "summonable": true,
		"hp": 328, "atk": 65, "def": 22, "speed": 122, "color": "#2e4a8a",
		"description": "Ninja da água de shuriken gigante e passo silencioso.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Kunai de Água", "special": "Shuriken Gigante", "ultimate": "Lâmina da Maré"},
	},
	"hero_gyomeio": {
		"id": "hero_gyomeio", "name": "Gyomeio, o Pilar da Rocha", "rarity": "raro", "summonable": true,
		"hp": 368, "atk": 60, "def": 29, "speed": 100, "color": "#a08a6a",
		"description": "Pilar da rocha: corrente, machado e oração.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Machado de Pedra", "special": "Corrente Sagrada", "ultimate": "Montanha que Cai"},
	},
	"hero_hakuryo": {
		"id": "hero_hakuryo", "name": "Hakuryo, o Príncipe Dragão", "rarity": "raro", "summonable": true,
		"hp": 351, "atk": 61, "def": 25, "speed": 113, "color": "#b8d8e8",
		"description": "Príncipe dragão de foice e plantas que devoram.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Foice do Dragão", "special": "Plantas Devoradoras", "ultimate": "Dragão Branco Interior"},
	},
	"hero_hamana": {
		"id": "hero_hamana", "name": "Hamana, a Rainha de Axis", "rarity": "raro", "summonable": true,
		"hp": 338, "atk": 62, "def": 25, "speed": 113, "color": "#ff9ad8",
		"description": "Rainha de Axis: funis voadores obedecem ao pensamento.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Funil Voador", "special": "Chuva de Funis", "ultimate": "Pressão da Rainha"},
	},
	"hero_kaitero": {
		"id": "hero_kaitero", "name": "Kaitero, o Caçador da Roleta", "rarity": "raro", "summonable": true,
		"hp": 339, "atk": 63, "def": 25, "speed": 119, "color": "#e8b06a",
		"description": "Caçador da roleta: a arma certa sai na sorte.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Corte da Roleta", "special": "Arma da Sorte", "ultimate": "Número Final"},
	},
	"hero_lukario": {
		"id": "hero_lukario", "name": "Lukario, o da Aura", "rarity": "raro", "summonable": true,
		"hp": 345, "atk": 65, "def": 23, "speed": 111, "color": "#3a6aff",
		"description": "Guardião da aura: sente o rival e responde com esfera azul.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Palma de Aura", "special": "Esfera de Aura", "ultimate": "Tempestade de Aura"},
	},
	"hero_maskaro": {
		"id": "hero_maskaro", "name": "Maskaro, o Máscara da Morte", "rarity": "raro", "summonable": true,
		"hp": 342, "atk": 63, "def": 25, "speed": 115, "color": "#b8a8ff",
		"description": "Máscara da morte que coleciona rostos e almas.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Soco do Submundo", "special": "Ondas do Inferno", "ultimate": "Coleção de Máscaras"},
	},
	"hero_metaro": {
		"id": "hero_metaro", "name": "Metaro, o Bastão de Metal", "rarity": "raro", "summonable": true,
		"hp": 344, "atk": 66, "def": 23, "speed": 105, "color": "#c93a3a",
		"description": "Bastão de metal e teimosia: quanto mais apanha, mais bate.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Bastonada", "special": "Swing Selvagem", "ultimate": "Home Run Final"},
	},
	"hero_mitsura": {
		"id": "hero_mitsura", "name": "Mitsura, a Pilar do Amor", "rarity": "raro", "summonable": true,
		"hp": 351, "atk": 62, "def": 25, "speed": 109, "color": "#ff9ad8",
		"description": "Pilar do amor de lâmina flexível como chicote.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Chicote de Lâmina", "special": "Dança do Amor", "ultimate": "Abraço Cortante"},
	},
	"hero_muijiro": {
		"id": "hero_muijiro", "name": "Muijiro, o Pilar da Névoa", "rarity": "raro", "summonable": true,
		"hp": 329, "atk": 63, "def": 22, "speed": 121, "color": "#9ad8c8",
		"description": "Pilar da névoa: some no ar e corta sem ser visto.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Corte da Névoa", "special": "Mar de Nuvens", "ultimate": "Névoa que Engole"},
	},
	"hero_natsuro": {
		"id": "hero_natsuro", "name": "Natsuro, o Salamandra", "rarity": "raro", "summonable": true,
		"hp": 345, "atk": 61, "def": 25, "speed": 104, "color": "#ff6a1a",
		"description": "Salamandra de fogo que come chama e devolve incêndio.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Punho de Fogo", "special": "Rugido Flamejante", "ultimate": "Chama do Dragão Rei"},
	},
	"hero_renjio": {
		"id": "hero_renjio", "name": "Renjio, o Tenente", "rarity": "raro", "summonable": true,
		"hp": 350, "atk": 61, "def": 25, "speed": 116, "color": "#ff5a3a",
		"description": "Tenente de espada que se estica em serpente de ossos.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Corte Esticado", "special": "Serpente de Ossos", "ultimate": "Rei Serpente de Ossos"},
	},
	"hero_shishiro": {
		"id": "hero_shishiro", "name": "Shishiro, o da Espada de Fogo", "rarity": "raro", "summonable": true,
		"hp": 350, "atk": 65, "def": 23, "speed": 110, "color": "#ff7a2e",
		"description": "Espada de fogo e corpo queimado: o forte sobrevive.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Corte da Lâmina de Fogo", "special": "Lâmina Secreta", "ultimate": "Chama que Não Apaga"},
	},
	"hero_suiryo": {
		"id": "hero_suiryo", "name": "Suiryo, o do Punho do Vazio", "rarity": "raro", "summonable": true,
		"hp": 334, "atk": 63, "def": 22, "speed": 120, "color": "#c9b8ff",
		"description": "Punho do vazio que dança e desvia de tudo.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Palma do Vazio", "special": "Dança do Desvio", "ultimate": "Vazio Absoluto"},
	},
	"hero_toumaro": {
		"id": "hero_toumaro", "name": "Toumaro, a Mão que Nega", "rarity": "raro", "summonable": true,
		"hp": 345, "atk": 62, "def": 25, "speed": 120, "color": "#d8d8e8",
		"description": "Mão que nega qualquer poder: azar dele, sorte sua.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Soco Negador", "special": "Toque que Apaga", "ultimate": "Punho do Azar"},
	},
	"hero_ushiwaka": {
		"id": "hero_ushiwaka", "name": "Ushiwaka, a General Veloz", "rarity": "raro", "summonable": true,
		"hp": 337, "atk": 64, "def": 22, "speed": 124, "color": "#7ad8c8",
		"description": "General veloz de passos que cruzam o campo num piscar.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Corte Veloz", "special": "Passos da General", "ultimate": "Dança dos Oito Barcos"},
	},
	"hero_yujin": {
		"id": "hero_yujin", "name": "Yujin, o Recipiente", "rarity": "raro", "summonable": true,
		"hp": 348, "atk": 66, "def": 23, "speed": 116, "color": "#ff8a9a",
		"description": "Recipiente de coração enorme e punho que distorce.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Soco Divergente", "special": "Impacto Duplo", "ultimate": "Punho da Alma"},
	},
	"hero_yusukio": {
		"id": "hero_yusukio", "name": "Yusukio, o Detetive Espiritual", "rarity": "raro", "summonable": true,
		"hp": 342, "atk": 66, "def": 23, "speed": 115, "color": "#57c8ff",
		"description": "Detetive espiritual de dedo que dispara luz.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Tiro Espiritual", "special": "Rajada do Dedo", "ultimate": "Canhão Espiritual"},
	},
	"hero_aiorio": {
		"id": "hero_aiorio", "name": "Aiorio, o Leão Dourado", "rarity": "mitico", "summonable": true,
		"hp": 380, "atk": 70, "def": 32, "speed": 106, "color": "#ffd23f",
		"description": "Leão dourado de punho na velocidade da luz.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Punho de Luz", "special": "Presas do Leão", "ultimate": "Cápsula de Relâmpagos"},
	},
	"hero_arimaro": {
		"id": "hero_arimaro", "name": "Arimaro, o Ceifador", "rarity": "mitico", "summonable": true,
		"hp": 380, "atk": 70, "def": 32, "speed": 112, "color": "#e8e8f2",
		"description": "Ceifador de maleta que vira arma: calmo e fatal.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Corte do Ceifador", "special": "Arma da Maleta", "ultimate": "Morte Silenciosa"},
	},
	"hero_artura": {
		"id": "hero_artura", "name": "Artura, a Rainha dos Cavaleiros", "rarity": "mitico", "summonable": true,
		"hp": 384, "atk": 69, "def": 33, "speed": 111, "color": "#3a6aff",
		"description": "Rainha dos cavaleiros de espada invisível e juramento.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Corte Invisível", "special": "Vento da Lâmina", "ultimate": "Espada da Promessa"},
	},
	"hero_dezessete": {
		"id": "hero_dezessete", "name": "Dezessete, o Androide", "rarity": "mitico", "summonable": true,
		"hp": 386, "atk": 69, "def": 35, "speed": 106, "color": "#3ddc97",
		"description": "Androide de barreira perfeita e energia sem fim.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Soco de Energia", "special": "Barreira Verde", "ultimate": "Chuva de Energia"},
	},
	"hero_emirio": {
		"id": "hero_emirio", "name": "Emirio, o Arqueiro Vermelho", "rarity": "mitico", "summonable": true,
		"hp": 390, "atk": 71, "def": 33, "speed": 109, "color": "#c93a3a",
		"description": "Arqueiro vermelho que projeta espadas do nada.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Espada Projetada", "special": "Chuva de Lâminas", "ultimate": "Mundo de Espadas"},
	},
	"hero_hiruzeno": {
		"id": "hero_hiruzeno", "name": "Hiruzeno, o Professor", "rarity": "mitico", "summonable": true,
		"hp": 386, "atk": 71, "def": 33, "speed": 106, "color": "#ff8a3c",
		"description": "Professor de todos os elementos e bastão que estica.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Soco do Professor", "special": "Bastão do Rei Macaco", "ultimate": "Cinco Elementos"},
	},
	"hero_inuyasho": {
		"id": "hero_inuyasho", "name": "Inuyasho, o Meio-Demônio", "rarity": "mitico", "summonable": true,
		"hp": 388, "atk": 69, "def": 33, "speed": 106, "color": "#ff4a2e",
		"description": "Meio-demônio de espada gigante e garra de sangue.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Garra de Sangue", "special": "Cicatriz do Vento", "ultimate": "Espada que Rasga o Céu"},
	},
	"hero_joniro": {
		"id": "hero_joniro", "name": "Joniro, o do Spin Infinito", "rarity": "mitico", "summonable": true,
		"hp": 389, "atk": 70, "def": 33, "speed": 112, "color": "#57c8ff",
		"description": "Spin infinito nas unhas: a rotação que nunca para.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Unha Giratória", "special": "Spin Dourado Infinito", "ultimate": "Rotação Eterna"},
	},
	"hero_kamuso": {
		"id": "hero_kamuso", "name": "Kamuso, o Aquário de Gelo", "rarity": "mitico", "summonable": true,
		"hp": 386, "atk": 71, "def": 33, "speed": 112, "color": "#9ad8ff",
		"description": "Aquário de gelo absoluto: congela até a alma.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Poeira de Diamante", "special": "Esquife de Gelo", "ultimate": "Zero Absoluto"},
	},
	"hero_kanekio": {
		"id": "hero_kanekio", "name": "Kanekio, o Olho Vermelho", "rarity": "mitico", "summonable": true,
		"hp": 387, "atk": 72, "def": 32, "speed": 111, "color": "#ff2e3e",
		"description": "Olho vermelho e tentáculos que protegem e devoram.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Tentáculo Carmesim", "special": "Fome Descontrolada", "ultimate": "Centopeia Interior"},
	},
	"hero_kujoro": {
		"id": "hero_kujoro", "name": "Kujoro, o Estrela do Mar", "rarity": "mitico", "summonable": true,
		"hp": 382, "atk": 71, "def": 33, "speed": 106, "color": "#8a5cff",
		"description": "Estrela do mar de punhos invisíveis em sequência.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Soco Estrela", "special": "Sequência Invisível", "ultimate": "Tempo Parado"},
	},
	"hero_leviro": {
		"id": "hero_leviro", "name": "Leviro, o Capitão", "rarity": "mitico", "summonable": true,
		"hp": 380, "atk": 72, "def": 32, "speed": 110, "color": "#7dd8c8",
		"description": "Capitão de lâminas giratórias e velocidade impossível.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Corte Giratório do Capitão", "special": "Giro Mortal", "ultimate": "Capitão da Humanidade"},
	},
	"hero_merlina": {
		"id": "hero_merlina", "name": "Merlina, a Maga dos Pecados", "rarity": "mitico", "summonable": true,
		"hp": 385, "atk": 70, "def": 33, "speed": 109, "color": "#b45cff",
		"description": "Maga dos pecados: esfera que dobra o espaço.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Esfera Mágica", "special": "Dobra do Espaço", "ultimate": "Pecado Absoluto"},
	},
	"hero_pikolo": {
		"id": "hero_pikolo", "name": "Pikolo, o Namekuseijin", "rarity": "mitico", "summonable": true,
		"hp": 388, "atk": 71, "def": 33, "speed": 106, "color": "#3f9e4d",
		"description": "Guerreiro verde de braços que esticam e canhão espiral.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Braço Esticado", "special": "Rajada de Ki", "ultimate": "Canhão Espiral Perfurante"},
	},
	"hero_reilei": {
		"id": "hero_reilei", "name": "Reilei, o Rei das Trevas", "rarity": "mitico", "summonable": true,
		"hp": 381, "atk": 71, "def": 32, "speed": 106, "color": "#d8d8c8",
		"description": "Rei das trevas de espada e presença que derruba.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Corte do Rei", "special": "Pressão Real", "ultimate": "Lâmina Lendária"},
	},
	"hero_riasa": {
		"id": "hero_riasa", "name": "Riasa, a Princesa da Destruição", "rarity": "mitico", "summonable": true,
		"hp": 383, "atk": 71, "def": 33, "speed": 109, "color": "#c9183a",
		"description": "Princesa da destruição: poder que apaga o que toca.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Esfera da Destruição Carmesim", "special": "Poder Carmesim", "ultimate": "Extinção Real"},
	},
	"hero_ryogina": {
		"id": "hero_ryogina", "name": "Ryogina, a dos Olhos da Morte", "rarity": "mitico", "summonable": true,
		"hp": 384, "atk": 71, "def": 32, "speed": 112, "color": "#ff7ab0",
		"description": "Olhos que veem a morte: corta a linha e tudo acaba.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Faca Precisa", "special": "Linhas da Morte", "ultimate": "Corte da Existência"},
	},
	"hero_ryukona": {
		"id": "hero_ryukona", "name": "Ryukona, a da Roupa Viva", "rarity": "mitico", "summonable": true,
		"hp": 385, "atk": 71, "def": 32, "speed": 112, "color": "#ff2e4a",
		"description": "Roupa viva e lâmina tesoura: vergonha nenhuma, força total.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Corte da Tesoura", "special": "Fio da Roupa Viva", "ultimate": "Sincronia Total"},
	},
	"hero_shikiro": {
		"id": "hero_shikiro", "name": "Shikiro, o Leão Dourado do Mar", "rarity": "mitico", "summonable": true,
		"hp": 390, "atk": 69, "def": 33, "speed": 107, "color": "#ffd23f",
		"description": "Leão dourado que faz ilhas flutuarem e caírem.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Soco Flutuante", "special": "Ilhas que Caem", "ultimate": "Fúria do Leão Dourado"},
	},
	"hero_yatoro": {
		"id": "hero_yatoro", "name": "Yatoro, o Deus Sem Templo", "rarity": "mitico", "summonable": true,
		"hp": 380, "atk": 72, "def": 32, "speed": 112, "color": "#57c8ff",
		"description": "Deus sem templo de espada e desejo atendido.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Corte Divino", "special": "Lâmina do Desejo", "ultimate": "Julgamento do Deus Pobre"},
	},
	"hero_acelerato": {
		"id": "hero_acelerato", "name": "Acelerato, o Vetor Absoluto", "rarity": "lendario", "summonable": true,
		"hp": 424, "atk": 82, "def": 38, "speed": 115, "color": "#e8e8f2",
		"description": "Vetor absoluto: tudo que encosta nele volta.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Toque Invertido", "special": "Vetor Reverso", "ultimate": "Asas Negras"},
	},
	"hero_adamo": {
		"id": "hero_adamo", "name": "Adamo, o Pai da Humanidade", "rarity": "lendario", "summonable": true,
		"hp": 421, "atk": 84, "def": 38, "speed": 128, "color": "#e8b06a",
		"description": "Pai da humanidade: copia qualquer técnica que vê.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Soco Copiado", "special": "Olhos que Copiam", "ultimate": "Punho que Superou os Deuses"},
	},
	"hero_baioneta": {
		"id": "hero_baioneta", "name": "Baioneta, a Bruxa que Mata Deuses", "rarity": "lendario", "summonable": true,
		"hp": 420, "atk": 85, "def": 38, "speed": 123, "color": "#ff2e7a",
		"description": "Bruxa que mata deuses: tiros nos saltos e cabelo vivo.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Tiro do Salto", "special": "Tempo da Bruxa", "ultimate": "Cabelo que Invoca"},
	},
	"hero_biruso": {
		"id": "hero_biruso", "name": "Biruso, o Deus da Destruição", "rarity": "lendario", "summonable": true,
		"hp": 426, "atk": 83, "def": 38, "speed": 97, "color": "#b45cff",
		"description": "Deus da destruição entediado: apaga com um dedo.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Toque Divino", "special": "Esfera do Apagamento", "ultimate": "Apagamento Divino"},
	},
	"hero_champao": {
		"id": "hero_champao", "name": "Champao, o Deus Guloso", "rarity": "lendario", "summonable": true,
		"hp": 440, "atk": 81, "def": 39, "speed": 93, "color": "#ff7ab0",
		"description": "Deus guloso de outro universo: destrói entre refeições.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Soco Guloso", "special": "Esfera da Fome", "ultimate": "Banquete da Destruição"},
	},
	"hero_garoro": {
		"id": "hero_garoro", "name": "Garoro, o Caçador de Heróis", "rarity": "lendario", "summonable": true,
		"hp": 425, "atk": 88, "def": 38, "speed": 109, "color": "#ff4a3a",
		"description": "Caçador de heróis que copia o estilo de quem enfrenta.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Punho da Água Corrente", "special": "Estilo Copiado", "ultimate": "Monstro Interior"},
	},
	"hero_gogeto": {
		"id": "hero_gogeto", "name": "Gogeto, a Fusão Suprema", "rarity": "lendario", "summonable": true,
		"hp": 427, "atk": 87, "def": 38, "speed": 108, "color": "#57c8ff",
		"description": "Fusão suprema de brincadeira e poder absurdo.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Soco da Fusão", "special": "Esferas Arco-Íris", "ultimate": "Onda Final da Fusão"},
	},
	"hero_kino": {
		"id": "hero_kino", "name": "Kino, o Imperador Eterno", "rarity": "lendario", "summonable": true,
		"hp": 424, "atk": 88, "def": 38, "speed": 103, "color": "#ffd9a8",
		"description": "Imperador eterno de armadura e orgulho de rei.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Soco Imperial", "special": "Armadura do Imperador", "ultimate": "Mandato do Céu"},
	},
	"hero_miutu": {
		"id": "hero_miutu", "name": "Miutu, o Clone Lendário", "rarity": "lendario", "summonable": true,
		"hp": 425, "atk": 84, "def": 38, "speed": 112, "color": "#b8a8ff",
		"description": "Clone lendário de mente que dobra colheres e destinos.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Onda Mental", "special": "Esfera Psíquica", "ultimate": "Mente Suprema"},
	},
	"hero_mobu": {
		"id": "hero_mobu", "name": "Mobu, o 100%", "rarity": "lendario", "summonable": true,
		"hp": 431, "atk": 83, "def": 38, "speed": 109, "color": "#9ad8ff",
		"description": "100%: quando a emoção estoura, a cidade treme.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Onda Psíquica", "special": "Explosão Emocional", "ultimate": "100% Liberado"},
	},
	"hero_obitaro": {
		"id": "hero_obitaro", "name": "Obitaro, o Jinchūriki Caído", "rarity": "lendario", "summonable": true,
		"hp": 428, "atk": 83, "def": 38, "speed": 117, "color": "#ff7a2e",
		"description": "PROVISÓRIO no catálogo: jinchūriki caído de olho que distorce o espaço.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Golpe do Olho", "special": "Distorção Espiral", "ultimate": "Esfera da Árvore Divina"},
	},
	"hero_palutina": {
		"id": "hero_palutina", "name": "Palutina, a Deusa da Luz", "rarity": "lendario", "summonable": true,
		"hp": 436, "atk": 82, "def": 39, "speed": 96, "color": "#ffd9a8",
		"description": "Deusa da luz de cajado e escudo celestial.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Raio de Luz", "special": "Escudo Celestial", "ultimate": "Luz da Deusa"},
	},
	"hero_reimuna": {
		"id": "hero_reimuna", "name": "Reimuna, a Sacerdotisa que Flutua", "rarity": "lendario", "summonable": true,
		"hp": 435, "atk": 83, "def": 38, "speed": 102, "color": "#ff4a6a",
		"description": "Sacerdotisa que flutua: esferas e selos em dança.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Selo de Papel", "special": "Esferas Flutuantes", "ultimate": "Fantasia da Sacerdotisa"},
	},
	"hero_rimuro": {
		"id": "hero_rimuro", "name": "Rimuro, o Slime Rei Demônio", "rarity": "lendario", "summonable": true,
		"hp": 435, "atk": 85, "def": 38, "speed": 98, "color": "#57c8ff",
		"description": "Slime rei demônio que devora e copia tudo.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Jato de Água do Slime", "special": "Predador Faminto", "ultimate": "Tempestade do Rei Demônio"},
	},
	"hero_sagaro": {
		"id": "hero_sagaro", "name": "Sagaro, o Gêmeos de Duas Faces", "rarity": "lendario", "summonable": true,
		"hp": 434, "atk": 84, "def": 38, "speed": 105, "color": "#ffd23f",
		"description": "Gêmeos de duas faces: outra dimensão num gesto.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Soco de Cosmo Gêmeo", "special": "Explosão Galáctica", "ultimate": "Outra Dimensão"},
	},
	"hero_sebastiano": {
		"id": "hero_sebastiano", "name": "Sebastiano, o Mordomo Demônio", "rarity": "lendario", "summonable": true,
		"hp": 420, "atk": 86, "def": 38, "speed": 128, "color": "#5a5a72",
		"description": "Mordomo demônio impecável: talheres viram armas.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Talher Preciso", "special": "Chuva de Facas", "ultimate": "Mordomo Perfeito"},
	},
	"hero_tatsuyo": {
		"id": "hero_tatsuyo", "name": "Tatsuyo, o Deus da Destruição Escolar", "rarity": "lendario", "summonable": true,
		"hp": 434, "atk": 88, "def": 38, "speed": 110, "color": "#2e4a8a",
		"description": "Destruição escolar: decompõe o alvo num instante.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Disparo Preciso", "special": "Decomposição", "ultimate": "Explosão de Matéria"},
	},
	"hero_vejito": {
		"id": "hero_vejito", "name": "Vejito, a Fusão dos Brincos", "rarity": "lendario", "summonable": true,
		"hp": 434, "atk": 88, "def": 38, "speed": 106, "color": "#3a6aff",
		"description": "Fusão dos brincos: espada de ki e deboche infinito.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Espada de Ki", "special": "Lâmina Espiritual", "ultimate": "Feixe Final da Fusão"},
	},
	"hero_vergilo": {
		"id": "hero_vergilo", "name": "Vergilo, o Caçador de Poder", "rarity": "lendario", "summonable": true,
		"hp": 433, "atk": 83, "def": 38, "speed": 99, "color": "#57c8ff",
		"description": "Caçador de poder de katana que corta o espaço.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Corte Dimensional", "special": "Lâminas Espectrais", "ultimate": "Julgamento Final"},
	},
	"hero_zenono": {
		"id": "hero_zenono", "name": "Zenono, o Hospedeiro do Demônio", "rarity": "lendario", "summonable": true,
		"hp": 428, "atk": 82, "def": 38, "speed": 121, "color": "#8a5cff",
		"description": "Hospedeiro do demônio: ossos que perfuram tudo.",
		"abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Osso Perfurante", "special": "Chuva de Ossos", "ultimate": "Demônio Interior Liberado"},
	},
	# --- inimigos da arena v0.1 (nao invocaveis) ---
	"enemy_sombra": {
		"id": "enemy_sombra", "name": "Friezon, o Tirano", "rarity": "comum", "summonable": false,
		"hp": 300, "atk": 50, "def": 25, "speed": 90, "color": "#23232e",
		"description": "Tirano galáctico. Subestimar ele é o último erro.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Golpe Sombrio", "special": "Investida Negra", "ultimate": "Eclipse"},
	},
	"enemy_brutamontes": {
		"id": "enemy_brutamontes", "name": "Brolin, o Brutamontes", "rarity": "comum", "summonable": false,
		"hp": 380, "atk": 54, "def": 30, "speed": 72, "color": "#5a4632",
		"description": "Lenda viva de fúria: lento, mas bate forte demais.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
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
		"hp": 720, "atk": 63, "def": 36, "speed": 112, "color": "#2e2e4a", "boss": true, "scale": 1.12,
		"description": "A versão sombria do herói, caçando a arena.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Soco Negro", "special": "Esfera Negra", "ultimate": "Feixe Negro do Eclipse"},
	},
	"boss_sukun": {
		"id": "boss_sukun", "name": "Sukun", "rarity": "lendario", "summonable": false,
		"hp": 800, "atk": 67, "def": 38, "speed": 104, "color": "#7d2e3a", "boss": true, "scale": 1.16,
		"description": "O rei das maldições. Divirta-o ou vire poeira.", "abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Corte Invisível", "special": "Desmantelar", "ultimate": "Santuário Malevolente"},
	},
	# --- vilões por arcos (catalogo aprovado pelo gerente Stanley e
	# pelo Felipe em 29/12/2026; sprite MUGEN profissional de pack de
	# fa, autor creditado no README/creditos, nome ficticio) ---
	"boss_obiton": {
		"id": "boss_obiton", "name": "Obiton, o Homem da Máscara", "rarity": "mitico", "summonable": false,
		"hp": 740, "atk": 64, "def": 35, "speed": 112, "color": "#7a3a8a", "boss": true, "scale": 1.12,
		"description": "A máscara que declarou guerra ao mundo. Intangível na fase 2.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Golpe da Máscara", "special": "Distorção Espiral", "ultimate": "Lua Vermelha Infinita"},
	},
	"enemy_orochin": {
		"id": "enemy_orochin", "name": "Orochin, a Serpente Branca", "rarity": "raro", "summonable": false,
		"hp": 400, "atk": 63, "def": 28, "speed": 104, "color": "#d8d8c8",
		"description": "Troca de pele e volta. Veneno e paciência de serpente.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Mordida da Serpente", "special": "Espada da Boca", "ultimate": "Oito Cabeças"},
	},
	"boss_kaidon": {
		"id": "boss_kaidon", "name": "Kaidon, o Rei das Feras", "rarity": "lendario", "summonable": false,
		"hp": 860, "atk": 68, "def": 40, "speed": 82, "color": "#3a6a8a", "boss": true, "scale": 1.18,
		"description": "A criatura mais forte do mar e da terra. Escamas de dragão.", "abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Clava do Rei", "special": "Sopro de Fogo", "ultimate": "Dragão do Apocalipse"},
	},
	"enemy_don_flamingo": {
		"id": "enemy_don_flamingo", "name": "Don Flamingo, o Marionetista", "rarity": "mitico", "summonable": false,
		"hp": 420, "atk": 66, "def": 30, "speed": 108, "color": "#ff7ab0",
		"description": "Fios invisíveis: todo mundo dança como ele quer.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Fio Cortante", "special": "Gaiola de Fios", "ultimate": "Marionete Suprema"},
	},
	"boss_yhwax": {
		"id": "boss_yhwax", "name": "Yhwax, o Rei de Mil Olhos", "rarity": "lendario", "summonable": false,
		"hp": 780, "atk": 67, "def": 38, "speed": 100, "color": "#2a2a3a", "boss": true, "scale": 1.12,
		"description": "Ele já viu o seu ultimate. E já escolheu o futuro sem ele.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Flecha do Rei", "special": "Olhos do Futuro", "ultimate": "Todo-Poderoso"},
	},
	"enemy_grinjo": {
		"id": "enemy_grinjo", "name": "Grinjo, a Pantera Azul", "rarity": "raro", "summonable": false,
		"hp": 390, "atk": 65, "def": 27, "speed": 122, "color": "#3fa7ff",
		"description": "O rei que quer ser rei. Ressurreição de pantera.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Garra Azul", "special": "Cero da Pantera", "ultimate": "Ressurreição"},
	},
	"boss_estaroso": {
		"id": "boss_estaroso", "name": "Estaroso, o Mandamento do Amor", "rarity": "mitico", "summonable": false,
		"hp": 760, "atk": 66, "def": 36, "speed": 104, "color": "#8a2a4a", "boss": true, "scale": 1.12,
		"description": "Quem odiar diante dele, perde a força de lutar.", "abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Espada do Amor", "special": "Chamas Negras", "ultimate": "Mandamento Final"},
	},
	"enemy_zeldrin": {
		"id": "enemy_zeldrin", "name": "Zeldrin, o Executor", "rarity": "raro", "summonable": false,
		"hp": 360, "atk": 64, "def": 29, "speed": 118, "color": "#c93a3a",
		"description": "Executor dos Dez Mandamentos. Alvo ferido, alvo morto.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Corte do Executor", "special": "Neblina Negra", "ultimate": "Sentença Final"},
	},
	"boss_akazon": {
		"id": "boss_akazon", "name": "Akazon, a Lua Lutadora", "rarity": "mitico", "summonable": false,
		"hp": 720, "atk": 69, "def": 33, "speed": 124, "color": "#ff5a3a", "boss": true, "scale": 1.10,
		"description": "A Lua Superior que só respeita quem luta até o fim.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Punho Destrutivo", "special": "Agulha da Bússola", "ultimate": "Morte Destrutiva"},
	},
	"enemy_susamara": {
		"id": "enemy_susamara", "name": "Susamara, a Temari Demoníaca", "rarity": "incomum", "summonable": false,
		"hp": 350, "atk": 60, "def": 25, "speed": 116, "color": "#ffb02e",
		"description": "Bolas temari que ricocheteiam em todo mundo.", "abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Temari Veloz", "special": "Ricochete Duplo", "ultimate": "Chuva de Temari"},
	},
	"enemy_tojin": {
		"id": "enemy_tojin", "name": "Tojin, o Assassino de Feiticeiros", "rarity": "mitico", "summonable": false,
		"hp": 430, "atk": 70, "def": 31, "speed": 116, "color": "#4a4a5a",
		"description": "Sem energia nenhuma — e é por isso que ele vence feiticeiros.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Lâmina Invertida", "special": "Arsenal Vivo", "ultimate": "Caçador de Feiticeiros"},
	},
	"boss_zamasun": {
		"id": "boss_zamasun", "name": "Zamasun Fundido, o Deus Caído", "rarity": "lendario", "summonable": false,
		"hp": 800, "atk": 68, "def": 37, "speed": 108, "color": "#7ad8c8", "boss": true, "scale": 1.14,
		"description": "Um deus que se fundiu ao próprio ódio. Imortal.", "abilities": {"basic": "ability_basic", "special": "ability_special_area", "ultimate": "ability_ultimate_area"},
		"technique_names": {"basic": "Lâmina Divina", "special": "Luz da Justiça", "ultimate": "Zero Mortais"},
	},
	"enemy_jirenon": {
		"id": "enemy_jirenon", "name": "Jirenon, o Muro Cinzento", "rarity": "lendario", "summonable": false,
		"hp": 460, "atk": 72, "def": 38, "speed": 102, "color": "#b8b8c8",
		"description": "Um muro que anda. O primeiro golpe nem arranha.", "abilities": {"basic": "ability_basic", "special": "ability_special_single", "ultimate": "ability_ultimate_single"},
		"technique_names": {"basic": "Punho do Muro", "special": "Olhar de Força", "ultimate": "Impacto Absoluto"},
	},
}

# ----------------------------------------------------------------- elementos
# v0.4: 4 elementos em ciclo. Quem esta no ciclo bate x1,5 em quem vem
# depois e apanha x0,8 de quem vem antes; o oposto do ciclo e neutro (x1).
# Rodada 1: era x2/x0,5 e o contra TRIVIALIZAVA. Rodada 3 (Game Tester):
# x1,6/x0,7 virou binario (Torre 65 contra 63,8% vs desfavorecida 0,0%
# IA x IA). Rodada 4: x1,5/x0,8 + adaptacao elemental na rodada
# (battle_core: bonus rende metade a cada golpe de matchup no mesmo
# alvo/rodada) + heroi que apanha na fraqueza desperta (+ATK/energia).
# Medido: contra 46,5% / mista 14,5% / desfavorecida 6,5% (200 seeds).
# DECISAO P/ RATIFICAR: gerente Stanley.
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
	"hero_ninja_aprendiz": "vento", "hero_pirata_novato": "fogo",
	"hero_guerreiro_ki": "fogo", "hero_shinigami_aprendiz": "agua",
	"hero_cacador_novato": "terra", "hero_feiticeiro_aprendiz": "agua",
	"hero_gonn": "terra", "hero_renjiro": "fogo", "hero_zoron": "agua",
	"hero_edu": "terra", "hero_rufio": "agua", "hero_jin": "agua",
	"hero_toran": "fogo", "hero_goji": "vento", "hero_vejiro": "fogo",
	"hero_gokun_is": "vento", "hero_saito": "terra",
	"enemy_sombra": "agua", "enemy_brutamontes": "terra",
	"enemy_veloz": "vento",
	"boss_celus": "terra", "boss_gokun_negro": "fogo", "boss_sukun": "terra",
	# v1.4 originais (Hana saiu na padronizacao v1.7: generica, ordem do gerente)
	"hero_tetsu": "terra", "hero_mira": "agua",
	"hero_zara": "fogo", "hero_niko": "vento", "hero_luna": "agua",
	"hero_renzo": "fogo", "hero_kaito": "terra",
	"hero_escanoro": "fogo", "hero_sasuken": "vento", "hero_meliodo": "vento", "hero_aizeno": "agua",
	"hero_acer": "fogo", "hero_erzana": "terra", "hero_killuo": "vento", "hero_astaro": "terra",
	# vilões por arcos (catalogo aprovado)
	"boss_obiton": "vento", "enemy_orochin": "terra", "boss_kaidon": "terra",
	"enemy_don_flamingo": "vento", "boss_yhwax": "agua", "enemy_grinjo": "vento",
	"boss_estaroso": "fogo", "enemy_zeldrin": "fogo", "boss_akazon": "fogo",
	"enemy_susamara": "terra", "enemy_tojin": "terra", "boss_zamasun": "agua",
	"enemy_jirenon": "terra",
	# 100 do catalogo 20/raridade aprovado (29/12/2026)
	"hero_alibaro": "fogo", "hero_apuru": "vento", "hero_bartolo": "terra",
	"hero_blastuga": "agua", "hero_erisa": "fogo", "hero_eujio": "agua",
	"hero_gengaro": "agua", "hero_hinara": "vento", "hero_inumaro": "vento",
	"hero_jaburo": "terra", "hero_kurino": "fogo", "hero_lenali": "vento",
	"hero_mercuria": "agua", "hero_mistaro": "fogo", "hero_miwana": "agua",
	"hero_ranmaro": "agua", "hero_ringoro": "terra", "hero_rubina": "vento",
	"hero_videla": "terra", "hero_yamaro": "terra", "hero_aijis": "terra",
	"hero_anina": "terra", "hero_armostrong": "terra", "hero_ayatoro": "vento",
	"hero_escaro": "fogo", "hero_hassano": "agua", "hero_jairo": "terra",
	"hero_juzoro": "vento", "hero_kazukio": "fogo", "hero_kloe": "vento",
	"hero_krorio": "agua", "hero_kulana": "agua", "hero_maia_das_chamas": "fogo",
	"hero_nomuro": "terra", "hero_rafaelo": "terra", "hero_rohano": "vento",
	"hero_serpiko": "vento", "hero_shuno": "agua", "hero_tapiono": "vento",
	"hero_toruna": "fogo", "hero_akamena": "agua", "hero_bakio": "terra",
	"hero_greninjo": "agua", "hero_gyomeio": "terra", "hero_hakuryo": "vento",
	"hero_hamana": "vento", "hero_kaitero": "terra", "hero_lukario": "terra",
	"hero_maskaro": "agua", "hero_metaro": "terra", "hero_mitsura": "vento",
	"hero_muijiro": "agua", "hero_natsuro": "fogo", "hero_renjio": "fogo",
	"hero_shishiro": "fogo", "hero_suiryo": "vento", "hero_toumaro": "terra",
	"hero_ushiwaka": "vento", "hero_yujin": "terra", "hero_yusukio": "vento",
	"hero_aiorio": "fogo", "hero_arimaro": "vento", "hero_artura": "vento",
	"hero_dezessete": "vento", "hero_emirio": "fogo", "hero_hiruzeno": "fogo",
	"hero_inuyasho": "fogo", "hero_joniro": "vento", "hero_kamuso": "agua",
	"hero_kanekio": "agua", "hero_kujoro": "terra", "hero_leviro": "vento",
	"hero_merlina": "agua", "hero_pikolo": "terra", "hero_reilei": "terra",
	"hero_riasa": "fogo", "hero_ryogina": "agua", "hero_ryukona": "fogo",
	"hero_shikiro": "terra", "hero_yatoro": "vento", "hero_acelerato": "vento",
	"hero_adamo": "vento", "hero_baioneta": "fogo", "hero_biruso": "fogo",
	"hero_champao": "fogo", "hero_garoro": "terra", "hero_gogeto": "fogo",
	"hero_kino": "terra", "hero_miutu": "agua", "hero_mobu": "vento",
	"hero_obitaro": "terra", "hero_palutina": "agua", "hero_reimuna": "vento",
	"hero_rimuro": "agua", "hero_sagaro": "agua", "hero_sebastiano": "agua",
	"hero_tatsuyo": "agua", "hero_vejito": "vento", "hero_vergilo": "vento",
	"hero_zenono": "terra",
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
		"turns": 3, "tick_percent": 5.0, "max_stacks": 2,
		"description": "5% do HP máximo por turno, 3 turnos, acumula x2."},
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
	"hero_pirata_novato": "queimadura", "hero_guerreiro_ki": "queimadura",
	"hero_shinigami_aprendiz": "veneno", "hero_cacador_novato": "atordoamento",
	"hero_feiticeiro_aprendiz": "veneno", "hero_gonn": "atordoamento",
	"hero_renjiro": "queimadura", "hero_zoron": "atordoamento",
	"hero_edu": "escudo", "hero_rufio": "escudo", "hero_jin": "veneno",
	"hero_toran": "queimadura", "hero_goji": "escudo",
	"hero_vejiro": "queimadura", "hero_gokun_is": "atordoamento",
	"hero_saito": "atordoamento",
	"enemy_sombra": "veneno", "enemy_brutamontes": "atordoamento",
	"enemy_veloz": "veneno",
	"boss_celus": "veneno", "boss_gokun_negro": "queimadura",
	"boss_sukun": "veneno",
	# v1.4 originais (Luna: veneno e bonus, kit funciona sem)
	"hero_tetsu": "escudo", "hero_mira": "atordoamento",
	"hero_zara": "queimadura", "hero_niko": "atordoamento",
	"hero_luna": "veneno", "hero_renzo": "queimadura", "hero_kaito": "escudo",
	"hero_escanoro": "queimadura", "hero_sasuken": "atordoamento", "hero_meliodo": "atordoamento", "hero_aizeno": "veneno",
	"hero_acer": "queimadura", "hero_erzana": "escudo", "hero_killuo": "atordoamento", "hero_astaro": "escudo",
	"boss_obiton": "atordoamento", "enemy_orochin": "veneno",
	"boss_kaidon": "escudo", "enemy_don_flamingo": "atordoamento",
	"boss_yhwax": "veneno", "enemy_grinjo": "atordoamento",
	"boss_estaroso": "queimadura", "enemy_zeldrin": "queimadura",
	"boss_akazon": "queimadura", "enemy_susamara": "escudo",
	"enemy_tojin": "escudo", "boss_zamasun": "veneno",
	"enemy_jirenon": "escudo",
	# 100 do catalogo 20/raridade aprovado (29/12/2026)
	"hero_alibaro": "queimadura", "hero_apuru": "atordoamento", "hero_bartolo": "escudo",
	"hero_blastuga": "escudo", "hero_erisa": "queimadura", "hero_eujio": "atordoamento",
	"hero_gengaro": "veneno", "hero_hinara": "atordoamento", "hero_inumaro": "atordoamento",
	"hero_jaburo": "escudo", "hero_kurino": "atordoamento", "hero_lenali": "atordoamento",
	"hero_mercuria": "veneno", "hero_mistaro": "veneno", "hero_miwana": "escudo",
	"hero_ranmaro": "atordoamento", "hero_ringoro": "veneno", "hero_rubina": "atordoamento",
	"hero_videla": "atordoamento", "hero_yamaro": "atordoamento", "hero_aijis": "escudo",
	"hero_anina": "escudo", "hero_armostrong": "escudo", "hero_ayatoro": "veneno",
	"hero_escaro": "queimadura", "hero_hassano": "veneno", "hero_jairo": "veneno",
	"hero_juzoro": "veneno", "hero_kazukio": "queimadura", "hero_kloe": "atordoamento",
	"hero_krorio": "veneno", "hero_kulana": "atordoamento", "hero_maia_das_chamas": "queimadura",
	"hero_nomuro": "escudo", "hero_rafaelo": "atordoamento", "hero_rohano": "atordoamento",
	"hero_serpiko": "veneno", "hero_shuno": "escudo", "hero_tapiono": "escudo",
	"hero_toruna": "queimadura", "hero_akamena": "veneno", "hero_bakio": "atordoamento",
	"hero_greninjo": "veneno", "hero_gyomeio": "escudo", "hero_hakuryo": "veneno",
	"hero_hamana": "atordoamento", "hero_kaitero": "veneno", "hero_lukario": "atordoamento",
	"hero_maskaro": "veneno", "hero_metaro": "atordoamento", "hero_mitsura": "queimadura",
	"hero_muijiro": "atordoamento", "hero_natsuro": "queimadura", "hero_renjio": "queimadura",
	"hero_shishiro": "queimadura", "hero_suiryo": "atordoamento", "hero_toumaro": "escudo",
	"hero_ushiwaka": "atordoamento", "hero_yujin": "atordoamento", "hero_yusukio": "atordoamento",
	"hero_aiorio": "queimadura", "hero_arimaro": "veneno", "hero_artura": "escudo",
	"hero_dezessete": "escudo", "hero_emirio": "queimadura", "hero_hiruzeno": "queimadura",
	"hero_inuyasho": "queimadura", "hero_joniro": "veneno", "hero_kamuso": "atordoamento",
	"hero_kanekio": "veneno", "hero_kujoro": "atordoamento", "hero_leviro": "atordoamento",
	"hero_merlina": "veneno", "hero_pikolo": "escudo", "hero_reilei": "escudo",
	"hero_riasa": "queimadura", "hero_ryogina": "veneno", "hero_ryukona": "queimadura",
	"hero_shikiro": "atordoamento", "hero_yatoro": "atordoamento", "hero_acelerato": "escudo",
	"hero_adamo": "atordoamento", "hero_baioneta": "queimadura", "hero_biruso": "queimadura",
	"hero_champao": "queimadura", "hero_garoro": "atordoamento", "hero_gogeto": "queimadura",
	"hero_kino": "escudo", "hero_miutu": "atordoamento", "hero_mobu": "atordoamento",
	"hero_obitaro": "atordoamento", "hero_palutina": "escudo", "hero_reimuna": "escudo",
	"hero_rimuro": "veneno", "hero_sagaro": "veneno", "hero_sebastiano": "veneno",
	"hero_tatsuyo": "veneno", "hero_vejito": "atordoamento", "hero_vergilo": "atordoamento",
	"hero_zenono": "veneno",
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


const ELEMENT_ADVANTAGE_MULT: float = 1.5
const ELEMENT_DISADVANTAGE_MULT: float = 0.8


## Vantagem elemental: 1.5 (bate), 0.8 (apanha), 1.0 (neutro).
static func element_multiplier(attacker_element: String, defender_element: String) -> float:
	if String(ELEMENTS.get(attacker_element, {}).get("beats", "")) == defender_element:
		return ELEMENT_ADVANTAGE_MULT
	if String(ELEMENTS.get(defender_element, {}).get("beats", "")) == attacker_element:
		return ELEMENT_DISADVANTAGE_MULT
	return 1.0


## Rotulo curto do multiplicador p/ UI ("x1,5" / "x0,8" / ""): fonte
## unica, p/ texto da tela nunca divergir da regra (era "x2" fixo).
## Adaptacao (Rodada 4) gera valores intermediarios (x1,25, x0,9):
## 2 casas quando nao e decimo exato, p/ o rotulo nao mentir.
static func element_mult_label(mult: float) -> String:
	if mult > 1.0 or mult < 1.0:
		# Virgula decimal (pt-BR): "x1,5"/"x0,8", nunca "x1.5".
		if absf(mult * 10.0 - roundf(mult * 10.0)) < 0.001:
			return ("x%.1f" % mult).replace(".", ",")
		return ("x%.2f" % mult).replace(".", ",")
	return ""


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
			return "Friezon"
		"enemy_veloz":
			return "Veloz"
		"enemy_brutamontes":
			return "Brolin"
		"boss_celus":
			return "Celus"
		"boss_gokun_negro":
			return "Gokun Negro"
		"boss_sukun":
			return "Sukun"
		"boss_obiton":
			return "Obiton"
		"enemy_orochin":
			return "Orochin"
		"boss_kaidon":
			return "Kaidon"
		"enemy_don_flamingo":
			return "Don Flamingo"
		"boss_yhwax":
			return "Yhwax"
		"enemy_grinjo":
			return "Grinjo"
		"boss_estaroso":
			return "Estaroso"
		"enemy_zeldrin":
			return "Zeldrin"
		"boss_akazon":
			return "Akazon"
		"enemy_susamara":
			return "Susamara"
		"enemy_tojin":
			return "Tojin"
		"boss_zamasun":
			return "Zamasun"
		"enemy_jirenon":
			return "Jirenon"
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
				"mult": 1.32, "crystals": 20, "first_bonus": 20, "xp": 40, "objective_xp": 30, "level": 1},
			{"id": "cap1_2", "name": "Brolin, o Brutamontes", "enemies": ["enemy_brutamontes", "enemy_veloz", "enemy_sombra"],
				"mult": 1.38, "crystals": 22, "first_bonus": 20, "xp": 45, "objective_xp": 30, "level": 2},
			{"id": "cap1_3", "name": "Guarda da Arena", "enemies": ["enemy_sombra", "enemy_brutamontes", "enemy_veloz"],
				"mult": 1.52, "crystals": 25, "first_bonus": 25, "xp": 50, "objective_xp": 30, "level": 3},
			{"id": "cap1_boss", "name": "CHEFÃO: Celus", "enemies": ["boss_celus", "enemy_sombra", "enemy_veloz"],
				"mult": 1.22, "crystals": 50, "first_bonus": 60, "xp": 90, "objective_xp": 70, "level": 4, "boss": true},
		],
	},
	{
		"id": "cap2", "name": "Capítulo 2 — O Herói Negro", "variant": "invocacao",
		"nodes": [
			{"id": "cap2_1", "name": "Ecos da Arena", "enemies": ["enemy_veloz", "enemy_veloz", "enemy_brutamontes"],
				"mult": 1.70, "crystals": 28, "first_bonus": 25, "xp": 60, "objective_xp": 40, "level": 5},
			{"id": "cap2_2", "name": "Muralha Viva", "enemies": ["enemy_brutamontes", "enemy_brutamontes", "enemy_sombra"],
				"mult": 1.45, "crystals": 30, "first_bonus": 25, "xp": 65, "objective_xp": 40, "level": 6},
			{"id": "cap2_3", "name": "Caçada Veloz", "enemies": ["enemy_veloz", "enemy_sombra", "enemy_veloz"],
				"mult": 1.78, "crystals": 32, "first_bonus": 30, "xp": 70, "objective_xp": 40, "level": 6},
			{"id": "cap2_boss", "name": "CHEFÃO: Gokun Negro", "enemies": ["boss_gokun_negro", "enemy_sombra", "enemy_veloz"],
				"mult": 1.30, "crystals": 60, "first_bonus": 70, "xp": 110, "objective_xp": 90, "level": 7, "boss": true},
		],
	},
	{
		"id": "cap3", "name": "Capítulo 3 — O Rei das Maldições", "variant": "chefao",
		"nodes": [
			{"id": "cap3_1", "name": "Território Maldito", "enemies": ["enemy_brutamontes", "enemy_sombra", "enemy_veloz"],
				"mult": 1.58, "crystals": 35, "first_bonus": 30, "xp": 80, "objective_xp": 50, "level": 7},
			{"id": "cap3_2", "name": "Trono de Sombras", "enemies": ["enemy_brutamontes", "enemy_veloz", "enemy_brutamontes"],
				"mult": 2.12, "crystals": 38, "first_bonus": 35, "xp": 85, "objective_xp": 50, "level": 8},
			{"id": "cap3_3", "name": "Última Guarda", "enemies": ["enemy_veloz", "enemy_brutamontes", "enemy_sombra"],
				"mult": 1.98, "crystals": 40, "first_bonus": 35, "xp": 90, "objective_xp": 50, "level": 8},
			{"id": "cap3_boss", "name": "CHEFÃO: Sukun", "enemies": ["boss_sukun", "enemy_veloz", "enemy_sombra"],
				"mult": 1.38, "crystals": 80, "first_bonus": 90, "xp": 140, "objective_xp": 110, "level": 9, "boss": true},
		],
	},
	# --- capitulos 4-9 por anime (catalogo aprovado): mesma estrutura
	# 3 fases + chefão, tenente na fase 2, desbloqueio em sequencia.
	# 1a vez paga o total do catalogo (cristais/XP) + pontos de fusão
	# p/ equipe no chefão; repeticao paga ~40% (crystals sem bonus).
	{
		"id": "cap4", "name": "Capítulo 4 — A Lua Vermelha", "variant": "capitulo",
		"nodes": [
			{"id": "cap4_1", "name": "Portão da Vila", "enemies": ["enemy_veloz", "enemy_sombra", "enemy_sombra"],
				"mult": 2.25, "crystals": 55, "first_bonus": 55, "xp": 110, "objective_xp": 70, "level": 10},
			{"id": "cap4_2", "name": "Orochin, a Serpente Branca", "enemies": ["enemy_orochin", "enemy_veloz", "enemy_sombra"],
				"mult": 2.30, "crystals": 60, "first_bonus": 60, "xp": 120, "objective_xp": 80, "level": 11, "elite": true},
			{"id": "cap4_3", "name": "Lua Vermelha", "enemies": ["enemy_orochin", "enemy_brutamontes", "enemy_veloz"],
				"mult": 2.30, "crystals": 65, "first_bonus": 65, "xp": 130, "objective_xp": 90, "level": 11},
			{"id": "cap4_boss", "name": "CHEFÃO: Obiton", "enemies": ["boss_obiton", "enemy_orochin", "enemy_veloz"],
				"mult": 1.48, "crystals": 35, "first_bonus": 100, "xp": 90, "objective_xp": 130, "level": 12, "boss": true, "fusion_points": 10},
		],
	},
	{
	# v2.2 (parede cap5, Rodada 7): trio inicial nv14 vencia o chefao
	# so 15,8% (0 estrelas) na Rodada 7 e 5,0% medido pos-50
	# obrigatorios (stats novos); mult do chefao 1.56->1.42 (-9%,
	# varredura em tests/probe_v22_cap5.gd: iniciais 0/3 estrelas
	# 5,0/26,7% -> 20,0/51,7%) e das fases 1/3 2.35/2.45->2.30/2.38
	# (elite cap5_2 fica: ja era 95% sem estrelas). Sem inflar poder.
		"id": "cap5", "name": "Capítulo 5 — O Rei das Feras", "variant": "invocacao",
		"nodes": [
			{"id": "cap5_1", "name": "Porto das Feras", "enemies": ["enemy_brutamontes", "enemy_veloz", "enemy_sombra"],
				"mult": 2.30, "crystals": 60, "first_bonus": 65, "xp": 130, "objective_xp": 80, "level": 12},
			{"id": "cap5_2", "name": "Don Flamingo, o Marionetista", "enemies": ["enemy_don_flamingo", "enemy_veloz", "enemy_sombra"],
				"mult": 2.35, "crystals": 65, "first_bonus": 70, "xp": 140, "objective_xp": 90, "level": 13, "elite": true},
			{"id": "cap5_3", "name": "Telhado da Ilha", "enemies": ["enemy_don_flamingo", "enemy_brutamontes", "enemy_veloz"],
				"mult": 2.38, "crystals": 70, "first_bonus": 75, "xp": 150, "objective_xp": 100, "level": 13},
			{"id": "cap5_boss", "name": "CHEFÃO: Kaidon", "enemies": ["boss_kaidon", "enemy_don_flamingo", "enemy_veloz"],
				"mult": 1.47, "crystals": 55, "first_bonus": 100, "xp": 110, "objective_xp": 150, "level": 14, "boss": true, "fusion_points": 12},
		],
	},
	{
		"id": "cap6", "name": "Capítulo 6 — O Rei Quincy", "variant": "chefao",
		"nodes": [
			{"id": "cap6_1", "name": "Cidade Espiritual", "enemies": ["enemy_veloz", "enemy_veloz", "enemy_sombra"],
				"mult": 2.35, "crystals": 70, "first_bonus": 70, "xp": 150, "objective_xp": 90, "level": 14},
			{"id": "cap6_2", "name": "Grinjo, a Pantera Azul", "enemies": ["enemy_grinjo", "enemy_veloz", "enemy_sombra"],
				"mult": 2.20, "crystals": 75, "first_bonus": 75, "xp": 160, "objective_xp": 100, "level": 14, "elite": true},
			{"id": "cap6_3", "name": "Palácio de Gelo", "enemies": ["enemy_grinjo", "enemy_brutamontes", "enemy_veloz"],
				"mult": 1.92, "crystals": 80, "first_bonus": 80, "xp": 170, "objective_xp": 110, "level": 15},
			{"id": "cap6_boss", "name": "CHEFÃO: Yhwax", "enemies": ["boss_yhwax", "enemy_grinjo", "enemy_veloz"],
				"mult": 1.72, "crystals": 60, "first_bonus": 120, "xp": 120, "objective_xp": 180, "level": 15, "boss": true, "fusion_points": 14},
		],
	},
	{
		"id": "cap7", "name": "Capítulo 7 — Os Dez Mandamentos", "variant": "capitulo",
		"nodes": [
			{"id": "cap7_1", "name": "Reino em Chamas", "enemies": ["enemy_brutamontes", "enemy_sombra", "enemy_veloz"],
				"mult": 2.45, "crystals": 80, "first_bonus": 75, "xp": 170, "objective_xp": 100, "level": 15},
			{"id": "cap7_2", "name": "Zeldrin, o Executor", "enemies": ["enemy_zeldrin", "enemy_veloz", "enemy_sombra"],
				"mult": 2.10, "crystals": 85, "first_bonus": 80, "xp": 180, "objective_xp": 110, "level": 16, "elite": true},
			{"id": "cap7_3", "name": "Mandamento do Amor", "enemies": ["enemy_zeldrin", "enemy_brutamontes", "enemy_veloz"],
				"mult": 2.05, "crystals": 90, "first_bonus": 85, "xp": 190, "objective_xp": 120, "level": 16},
			{"id": "cap7_boss", "name": "CHEFÃO: Estaroso", "enemies": ["boss_estaroso", "enemy_zeldrin", "enemy_veloz"],
				"mult": 1.46, "crystals": 70, "first_bonus": 145, "xp": 130, "objective_xp": 230, "level": 17, "boss": true, "fusion_points": 16},
		],
	},
	{
		"id": "cap8", "name": "Capítulo 8 — A Lua Superior", "variant": "invocacao",
		"nodes": [
			{"id": "cap8_1", "name": "Floresta da Seleção", "enemies": ["enemy_veloz", "enemy_brutamontes", "enemy_sombra"],
				"mult": 2.60, "crystals": 90, "first_bonus": 85, "xp": 190, "objective_xp": 110, "level": 17},
			{"id": "cap8_2", "name": "Susamara, a Temari Demoníaca", "enemies": ["enemy_susamara", "enemy_veloz", "enemy_sombra"],
				"mult": 2.45, "crystals": 95, "first_bonus": 90, "xp": 200, "objective_xp": 120, "level": 17, "elite": true},
			{"id": "cap8_3", "name": "Trem Infinito", "enemies": ["enemy_susamara", "enemy_brutamontes", "enemy_veloz"],
				"mult": 2.35, "crystals": 100, "first_bonus": 95, "xp": 210, "objective_xp": 130, "level": 18},
			{"id": "cap8_boss", "name": "CHEFÃO: Akazon", "enemies": ["boss_akazon", "enemy_susamara", "enemy_veloz"],
				"mult": 1.82, "crystals": 75, "first_bonus": 170, "xp": 140, "objective_xp": 300, "level": 18, "boss": true, "fusion_points": 18},
		],
	},
	{
		"id": "cap9", "name": "Capítulo 9 — Os Deuses Caídos", "variant": "chefao",
		"nodes": [
			{"id": "cap9_1", "name": "Futuro em Ruínas", "enemies": ["enemy_brutamontes", "enemy_brutamontes", "enemy_veloz"],
				"mult": 2.65, "crystals": 105, "first_bonus": 95, "xp": 220, "objective_xp": 130, "level": 18},
			{"id": "cap9_2", "name": "Jirenon, o Muro Cinzento", "enemies": ["enemy_jirenon", "enemy_veloz", "enemy_sombra"],
				"mult": 2.55, "crystals": 110, "first_bonus": 100, "xp": 230, "objective_xp": 140, "level": 19, "elite": true},
			{"id": "cap9_3", "name": "Céu Partido", "enemies": ["enemy_jirenon", "enemy_brutamontes", "enemy_veloz"],
				"mult": 2.75, "crystals": 115, "first_bonus": 105, "xp": 240, "objective_xp": 150, "level": 19},
			{"id": "cap9_boss", "name": "CHEFÃO: Zamasun Fundido", "enemies": ["boss_zamasun", "enemy_jirenon", "enemy_veloz"],
				"mult": 1.84, "crystals": 90, "first_bonus": 200, "xp": 160, "objective_xp": 290, "level": 20, "boss": true, "fusion_points": 20},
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
	"cap4_boss_pre": [
		{"speaker": "boss_obiton", "name": "Obiton", "text": "Este mundo é uma mentira. A Lua Vermelha vai consertar tudo."},
	],
	"cap4_boss_pos": [
		{"speaker": "", "name": "Arena", "text": "A máscara rachou. O mar e o céu ainda guardam reis piores."},
	],
	"cap5_boss_pre": [
		{"speaker": "boss_kaidon", "name": "Kaidon", "text": "WORORORO! Venham, piratas de araque!"},
	],
	"cap5_boss_pos": [
		{"speaker": "", "name": "Arena", "text": "O Rei das Feras caiu. Um rei de mil olhos observa de longe."},
	],
	"cap6_boss_pre": [
		{"speaker": "boss_yhwax", "name": "Yhwax", "text": "Eu já vi esta luta terminar. Vocês só não sabem ainda."},
	],
	"cap6_boss_pos": [
		{"speaker": "", "name": "Arena", "text": "O futuro mudou. Os Dez Mandamentos marcham."},
	],
	"cap7_boss_pre": [
		{"speaker": "boss_estaroso", "name": "Estaroso", "text": "Quem me odiar, perde a força. É o mandamento do amor."},
	],
	"cap7_boss_pos": [
		{"speaker": "", "name": "Arena", "text": "O amor caiu. A Lua Superior espera na floresta."},
	],
	"cap8_boss_pre": [
		{"speaker": "boss_akazon", "name": "Akazon", "text": "Torne-se demônio e lute comigo para sempre!"},
	],
	"cap8_boss_pos": [
		{"speaker": "", "name": "Arena", "text": "A Lua Superior se apagou. Só restam os deuses caídos."},
	],
	"cap9_boss_pre": [
		{"speaker": "boss_zamasun", "name": "Zamasun", "text": "Mortais... o plano Zero Mortais termina aqui."},
	],
	"cap9_boss_pos": [
		{"speaker": "", "name": "Arena", "text": "VOCÊS VENCERAM TODOS OS ARCOS! A Torre continua, ciclo após ciclo."},
	],
	"torre_intro": [
		{"speaker": "", "name": "Torre", "text": "Andares sem fim. Cada andar, inimigos mais fortes. A cada 10, um chefão. Até onde sua equipe chega?"},
	],
}


## Poder bruto de um personagem (formula do catalogo aprovado):
## HP + ATK*3 + DEF*2 + VEL. Usado p/ compensar o mult quando um
## vilão novo (mais forte que a escolta antiga) entra na composicao,
## preservando a curva de balanceamento da Rodada 1.
static func power_of(hero_id: String) -> float:
	var hero: Dictionary = HEROES.get(hero_id, {})
	return float(hero.get("hp", 0)) + 3.0 * float(hero.get("atk", 0)) \
		+ 2.0 * float(hero.get("def", 0)) + float(hero.get("speed", 0))


## Fator que iguala o poder efetivo ao da referencia antiga do slot.
# Calibracao por vilao/tenente (Rodada 2, medida IA x IA): poder
# bruto nao captura trait/elemento/area. Estaroso (amor) e Zamasun
# (imortal) rendiam ~2x o poder no papel (chefao 50 = 18%, 90 =
# 1,7% p/ equipe maxada); Sukun rendia abaixo (chefao 70 = 75%
# apos elite 65 = 40%). Fator <1 enfraquece o slot, >1 fortalece.
# Rodada 5 (ALTO da Rodada 4): os buffs so-do-jogador escancararam o
# serrote entre arcos -- chefao 50/80 = 100%/90% e cap6 = 90,8% sem
# estrelas (vilao/tenente fracos demais no slot), enquanto chefao
# 90/100 e cap9 ja estavam no ponto ou duros. Sobe o slot fraco
# (estaroso/yhwax/grinjo/zeldrin/gokun_negro/akazon/kaidon/obiton/
# don_flamingo/jirenon/tojin), desce so o zamasun (cap9 era pico
# isolado: degrau de 42 pontos sobre o cap8). Medido IA x IA no
# probe_rodada5_calibragem, seeds frescas do Game Tester.
const SLOT_CALIBRATION: Dictionary = {
	"boss_estaroso": 1.06, "boss_zamasun": 0.80, "boss_yhwax": 0.92,
	"boss_akazon": 0.94, "boss_kaidon": 0.92, "boss_obiton": 0.88,
	"boss_sukun": 0.96, "boss_celus": 0.94, "boss_gokun_negro": 1.08,
	"enemy_tojin": 0.78, "enemy_jirenon": 0.78, "enemy_grinjo": 1.00, "enemy_zeldrin": 1.04,
	"enemy_susamara": 1.20, "enemy_don_flamingo": 1.12,
	"enemy_orochin": 1.36, "enemy_sombra": 1.20,
	"enemy_brutamontes": 1.20,
}


static func comp_factor(hero_id: String, reference_id: String) -> float:
	var power: float = power_of(hero_id)
	if power <= 0.0:
		return 1.0
	# Rodada 2: expoente 1,0 (normalizacao linear de poder). O 2,4
	# supercompensava: chefao/tenente ficavam MUITO abaixo da
	# referencia e o elite/fase normal virava a parede (serrote
	# invertido medido pelo Game Tester: elite 65 = 1,7% vs
	# chefao 70 = 85%). Com 1,0 o slot vale a referencia x mult.
	return clampf(power_of(reference_id) / power, 0.42, 1.0) \
		* float(SLOT_CALIBRATION.get(hero_id, 1.0))


static func chapter_node(node_id: String) -> Dictionary:
	for chapter in CHAPTERS:
		for node in chapter["nodes"]:
			if String(node["id"]) == node_id:
				var out: Dictionary = (node as Dictionary).duplicate(true)
				out["chapter_id"] = String(chapter["id"])
				out["chapter_name"] = String(chapter["name"])
				out["variant"] = String(chapter["variant"])
				# Mult individual compensado: chefão referencia Celus,
				# tenente/elite referencia Friezon, escolta sem ajuste.
				var mult: float = float(out.get("mult", 1.0))
				var mults: Array = []
				var elites: Array = []
				for i in (out["enemies"] as Array).size():
					var enemy_id: String = String(out["enemies"][i])
					var factor: float = 1.0
					if bool(HEROES.get(enemy_id, {}).get("boss", false)):
						factor = comp_factor(enemy_id, "boss_celus")
					elif i == 0 and (bool(out.get("elite", false))
							or enemy_id.begins_with("enemy_")
							and enemy_id not in ["enemy_sombra",
								"enemy_brutamontes", "enemy_veloz"]):
						# Tenente na fase 3 tambem compensa (Rodada 2:
						# cap9_3 sem compensacao = 0% vs chefao 42,5%).
						factor = comp_factor(enemy_id, "enemy_sombra")
					elif i == 1 and bool(out.get("boss", false)):
						factor = comp_factor(enemy_id, "enemy_sombra")
					mults.append(mult * factor)
					elites.append(i == 0 and bool(out.get("elite", false)))
				out["enemy_mults"] = mults
				out["enemy_elites"] = elites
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
# DIFICULDADE (sem teto prático; curva refeita na Rodada 2 do Game
# Tester -- era serrote invertido: elite 65 = 1,7% vs chefao 70 =
# 85%, 75/85/90 = 0% p/ equipe maxada IA x IA):
# - mult(f) = 0.82 + 0.021*(f-1) + 0.02*floor(f/10) ate o 40; acima,
#   0,010/andar (rampa sem penhasco). Andar 50: x1,83; 100: x2,38.
# - O nível do inimigo trava em MAX_LEVEL (20), mas o mult NÃO trava:
#   passado o cap, é o mult que continua escalando HP/ATK sem limite.
# - Chefão do arco a cada 10 (slot x1,10; marco x1,14) = pico do arco.
# - Mini-elite a cada 5 (5, 15, 25...): tenente x1,70 (marco x2,08)
#   e capangas x1,12 -- sempre mais facil que o chefao do arco.
# - Andar normal acima do 20 ganha reforço crescente (teto +18%),
#   sem passar do elite/chefao do arco.
# - Slot de vilao/tenente normalizado por poder (comp_factor linear)
#   + calibracao por trait (SLOT_CALIBRATION), medida IA x IA.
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
const TOWER_ELITE_FACTOR: float = 1.80 # mult individual do mini-elite (Rodada 5: elite era passeio c/ evo)
const TOWER_MILESTONE_ELITE_FACTOR: float = 2.18 # elite de marco (25, 75...)
const TOWER_MILESTONE_BOSS_FACTOR: float = 1.14 # Rodada 5: marco morde (50 era 100%)
const TOWER_BOSS_FACTOR: float = 1.10 # chefao e o pico do arco (Rodada 2)
const TOWER_ELITE_ESCORT_FACTOR: float = 1.12
const TOWER_ELITE_GROWTH_PER_FLOOR: float = 0.0 # Rodada 2: sem crescimento extra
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


## Multiplicador de força do andar. Cresce em TODO andar, sem teto.
## Rodada 5 (ALTO da Rodada 4: Torre 50 meta 45% real 100%, chefao
## 80 sem evolucao 90%): inclinacao maior no meio (ate o 80, +6%
## sobre a curva antiga no andar 65) e achatada no topo 80-110
## (100 igual, 110 -3%), onde a curva ja estava no ponto com
## evolucao tier 3 e sem evolucao o 105 era penhasco. Depois do 110
## volta a inclinacao de endgame: a rampa continua sem teto.
static func tower_mult(floor_number: int) -> float:
	var f: int = maxi(1, floor_number)
	if f <= 40:
		return 0.82 + 0.025 * float(f - 1) + 0.02 * float(f / 10)
	if f <= 80:
		return 1.875 + 0.0125 * float(f - 40) + 0.01 * float((f - 40) / 10)
	if f <= 110:
		return 2.415 + 0.004 * float(f - 80) + 0.01 * float((f - 80) / 10)
	return 2.570 + 0.005 * float(f - 110) + 0.01 * float((f - 110) / 10)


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
	return 8 * f if tower_is_milestone(f) else 0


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
	var elite_bonus: int = (16 + f * 2) if is_elite else 0
	var first_bonus: int = (40 + f * 4) if is_boss else (10 + f * 2)
	var milestone_bonus: int = tower_milestone_bonus(f)
	var fragments: int = 0
	if is_boss:
		fragments = 3 + f / 10
	elif is_elite:
		fragments = 2
	if is_milestone:
		fragments += 5
	# Evento do andar (v1.9): bonus de cristais fora da base (a base
	# continua monotônica); entra no total de 1a vez e no de repeticao.
	var event: Dictionary = tower_event(f)
	var event_percent: float = float(event.get("crystal_bonus_percent", 0.0)) / 100.0
	var event_bonus_first: int = int(round(float(crystals_base + elite_bonus
		+ first_bonus) * event_percent))
	var event_bonus_repeat: int = int(round(float(crystals_base + elite_bonus)
		* event_percent))
	var xp: int = 40 + f * 4
	var objective_xp: int = (40 + f * 4) if is_boss else (20 + f * 2)
	return {
		"crystals_base": crystals_base,
		"elite_bonus": elite_bonus,
		"first_bonus": first_bonus,
		"milestone_bonus": milestone_bonus,
		# Primeira vez (com marco): base + elite + primeira vez + marco.
		"crystals_first_clear": crystals_base + elite_bonus + first_bonus
			+ milestone_bonus + event_bonus_first,
		"event_bonus": event_bonus_first,
		"event_bonus_repeat": event_bonus_repeat,
		# Repetição: só a base (e o bônus de elite, que é do andar).
		"crystals_repeat": crystals_base + elite_bonus + event_bonus_repeat,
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
		crystals = int(rewards["crystals_first_clear"])
		if not milestone_due:
			crystals -= int(rewards["milestone_bonus"])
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
		"event_bonus": int(rewards["event_bonus"]) if first_clear
			else int(rewards["event_bonus_repeat"]),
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
	var arc: Dictionary = tower_arc(f)
	if is_boss:
		# Chefão do arco + tenente + escolta (catalogo aprovado).
		# Mult compensado pelo poder bruto: vilão novo nao vira parede
		# e a curva balanceada da Rodada 1 fica intacta.
		enemies = [String(arc["villain_id"]),
			String(arc.get("lieutenant_id", "enemy_sombra")), "enemy_veloz"]
		# Rodada 5: passado o 110 o fator do chefao afrouxa devagar
		# (ciclo 2 dos arcos virava parede seca: evo3 140 = 14-18%
		# contra 49% no 130). O mult do andar continua subindo.
		var boss_factor: float = TOWER_BOSS_FACTOR
		var milestone_factor: float = TOWER_MILESTONE_BOSS_FACTOR
		if f > 110:
			var taper: float = minf(0.12, 0.004 * float(f - 110))
			boss_factor -= taper
			milestone_factor -= taper * 0.5 # marco segue mordendo no ciclo 2
		enemy_mults = [mult * boss_factor
				* comp_factor(enemies[0], "boss_celus"),
			mult * comp_factor(enemies[1], "enemy_sombra"), mult]
		if is_milestone and f > 10:
			# Chefão de marco (50, 100...): o marco maior morde de verdade.
			enemy_mults[0] = mult * milestone_factor \
				* comp_factor(enemies[0], "boss_celus")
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
			enemies[0] = String(arc.get("lieutenant_id", "enemy_brutamontes"))
			var elite_factor: float = (TOWER_MILESTONE_ELITE_FACTOR
				if is_milestone else TOWER_ELITE_FACTOR) \
				+ TOWER_ELITE_GROWTH_PER_FLOOR * float(maxi(0, f - 25))
			# Rodada 5 (MEDIO da Rodada 4): sem evolucao o penhasco
			# migrou p/ o elite 105 (100: 40% -> 105: 11,7%). Passado
			# o marco 100 o elite afrouxa devagar e o chefao do arco
			# segue sendo o pico; evolucao continua sendo a chave do
			# topo, sem parede seca logo depois do marco.
			if f > 100:
				elite_factor -= minf(0.16, 0.008 * float(f - 100))
			enemy_mults[0] = mult * elite_factor \
				* comp_factor(enemies[0], "enemy_brutamontes")
			enemy_mults[1] = mult * TOWER_ELITE_ESCORT_FACTOR
			enemy_mults[2] = mult * TOWER_ELITE_ESCORT_FACTOR
			enemy_elites[0] = true
		else:
			# Andar normal do topo nao pode ser passeio entre elite e
			# chefao (fixa maxada: normal 54 = 100%/HP61%): reforco
			# crescente apos o 20, com teto p/ nao explodir no infinito.
			# Rodada 5: normal do meio/topo era passeio (64-99 =
			# 97-100% p/ maxada, HP sobrando 40-57%). Reforco maior.
			var normal_boost: float = 1.0 + minf(0.52,
				0.014 * float(maxi(0, f - 20)))
			# Passado o 85 o reforco afrouxa: normal 89/99 nao pode
			# ficar tao duro quanto o chefao do arco (90/100).
			if f > 85:
				normal_boost -= 0.0025 * float(f - 85)
			enemy_mults = [mult * normal_boost, mult * normal_boost,
				mult * normal_boost]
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
		"event": tower_event(f), # v1.9: {} ou {id,name,description,...}
		"arc": arc, # arco do andar (catalogo aprovado)
		"scenario_id": String(arc.get("boss_scenario_id" if is_boss else
			("elite_scenario_id" if is_elite else "common_scenario_id"), "")),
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

# ------------------------------------------------- EXPANSÃO v1.9 (mecânicas)
# Design completo em ~/workspace/jogo-profissional/v1.9/EXPANSAO-MECANICAS.md
# Tudo aqui é dado puro + função pura: a regra mora no battle_core, a tela
# só mostra. Nenhum ID novo de personagem; save antigo continua válido
# (relíquia possuída é derivada do progresso, equipada vai no save).

# --- Sinergia elemental da equipe (montar equipe vira decisão) ---
# harmonia: 3 elementos diferentes -> +15 de energia inicial p/ equipe.
# ressonância: 2 do mesmo elemento -> o par ganha +6% HP/ATK.
# ressonância total: 3 do mesmo -> +12% HP/ATK (risco: um elemento
# inimigo bate x1,5 nos três). Só equipe do jogador; desligável por option.
const SYNERGY_DEFS: Dictionary = {
	"harmonia": {"name": "Harmonia Elemental", "energy_bonus": 15,
		"description": "3 elementos diferentes: equipe começa com +15 de energia."},
	"ressonancia": {"name": "Ressonância", "stat_bonus": 0.06,
		"description": "2 heróis do mesmo elemento: o par ganha +6% de HP e ATK."},
	"ressonancia_total": {"name": "Ressonância Total", "stat_bonus": 0.12,
		"description": "3 heróis do mesmo elemento: +12% de HP e ATK, mas um elemento inimigo bate x1,5 em todos."},
}


## Sinergia de uma equipe (lista de hero_ids). {} se nenhuma.
static func team_synergy(hero_ids: Array) -> Dictionary:
	var elements: Array = []
	for hero_id in hero_ids:
		elements.append(element_of(String(hero_id)))
	if elements.size() < 2:
		return {}
	var counts: Dictionary = {}
	for element in elements:
		counts[element] = int(counts.get(element, 0)) + 1
	var best_element: String = ""
	var best_count: int = 0
	for element in counts.keys():
		if int(counts[element]) > best_count:
			best_count = int(counts[element])
			best_element = String(element)
	if best_count >= 3:
		var def: Dictionary = SYNERGY_DEFS["ressonancia_total"]
		return {"kind": "ressonancia_total", "element": best_element,
			"name": String(def["name"]), "description": String(def["description"])}
	if best_count == 2:
		var def2: Dictionary = SYNERGY_DEFS["ressonancia"]
		return {"kind": "ressonancia", "element": best_element,
			"name": String(def2["name"]), "description": String(def2["description"])}
	var def3: Dictionary = SYNERGY_DEFS["harmonia"]
	return {"kind": "harmonia", "element": "",
		"name": String(def3["name"]), "description": String(def3["description"])}


# --- Relíquias (equipamento leve: 1 por herói, conquista determinística) ---
# Sem gacha: cada relíquia cai de um marco fixo (chefão de capítulo ou
# andar da Torre). Efeito pequeno de propósito (+6-12%): escolha, não
# obrigação. BattleCore recebe options["player_relics"] = {hero_id: id}.
const RELICS: Dictionary = {
	"relic_pedra": {"id": "relic_pedra", "name": "Coração de Pedra", "icon": "■",
		"description": "+12% de HP.", "unlock": "Vencer Celus (Capítulo 1)"},
	"relic_vento": {"id": "relic_vento", "name": "Botas do Vento", "icon": "»",
		"description": "+12 de velocidade (age antes na fila).",
		"unlock": "Vencer Gokun Negro (Capítulo 2)"},
	"relic_furia": {"id": "relic_furia", "name": "Relíquia da Fúria", "icon": "▲",
		"description": "+8% de ATK.", "unlock": "Vencer Sukun (Capítulo 3)"},
	"relic_amuleto": {"id": "relic_amuleto", "name": "Amuleto da Vantagem", "icon": "◆",
		"description": "Vantagem elemental rende +24 de energia (em vez de +16).",
		"unlock": "Vencer o andar 10 da Torre"},
	"relic_elo": {"id": "relic_elo", "name": "Elo da Dupla", "icon": "♥",
		"description": "Técnica em Dupla mais forte (55% em vez de 35%) e o parceiro gasta só 15 de energia.",
		"unlock": "Vencer o andar 25 da Torre"},
	"relic_fenix": {"id": "relic_fenix", "name": "Pena da Fênix Menor", "icon": "★",
		"description": "Ao cair, levanta 1 vez por batalha com 25% do HP.",
		"unlock": "Vencer o andar 50 da Torre"},
}
const RELIC_ORDER: Array = ["relic_pedra", "relic_vento", "relic_furia",
	"relic_amuleto", "relic_elo", "relic_fenix"]
const RELIC_UNLOCK_NODES: Dictionary = {
	"cap1_boss": "relic_pedra", "cap2_boss": "relic_vento",
	"cap3_boss": "relic_furia",
}
const RELIC_UNLOCK_TOWER: Dictionary = {
	10: "relic_amuleto", 25: "relic_elo", 50: "relic_fenix",
}


## Relíquias já conquistadas, derivadas do progresso (save antigo ganha
## as que já merecia, sem migração). cleared = save.cleared_nodes.
static func relics_unlocked(cleared: Dictionary, tower_best: int) -> Array:
	var out: Array = []
	for node_id in RELIC_UNLOCK_NODES.keys():
		if bool(cleared.get(String(node_id), false)):
			out.append(String(RELIC_UNLOCK_NODES[node_id]))
	for floor_number in RELIC_UNLOCK_TOWER.keys():
		if tower_best >= int(floor_number):
			out.append(String(RELIC_UNLOCK_TOWER[floor_number]))
	out.sort_custom(func(a: String, b: String) -> bool:
		return RELIC_ORDER.find(a) < RELIC_ORDER.find(b))
	return out


# --- Chefões: trait de identidade (fase 2) + fase 3 (25% do HP) ---
# fase 2 (50%): +25% ATK, +40 energia e o trait acorda.
# fase 3 (25%): +15% ATK, +10 velocidade, limpa status, +50 energia.
const BOSS_TRAITS: Dictionary = {
	"boss_celus": {"id": "absorcao", "name": "Absorção Perfeita",
		"description": "Na fase 2, Celus regenera 3% do HP máximo no começo do turno dele."},
	"boss_gokun_negro": {"id": "furia_negra", "name": "Fúria Negra",
		"description": "Na fase 2, Gokun Negro tem +10% de chance de crítico."},
	"boss_sukun": {"id": "santuario", "name": "Santuário Malevolente",
		"description": "Na fase 2, quem acerta Sukun tem 35% de chance de ficar envenenado."},
	# vilões por arcos (catalogo aprovado; tenente elite tambem ativa)
	"boss_obiton": {"id": "intangivel", "name": "Intangível",
		"description": "Fase 2: esquiva do 1º golpe de cada rodada."},
	"enemy_orochin": {"id": "troca_pele", "name": "Troca de Pele",
		"description": "Abaixo de 50% de HP, limpa os status 1 vez."},
	"boss_kaidon": {"id": "escamas", "name": "Escamas de Dragão",
		"description": "Fase 2: ganha escudo de 12% do HP máximo."},
	"enemy_don_flamingo": {"id": "fios", "name": "Fios do Marionetista",
		"description": "Elite: o especial dele atordoa quase sempre."},
	"boss_yhwax": {"id": "previsao", "name": "Todo-Poderoso",
		"description": "Fase 2: ultimates contra ele causam 30% menos dano."},
	"enemy_grinjo": {"id": "ressurreicao", "name": "Ressurreição",
		"description": "Elite/fase 2: crítico +10 pontos."},
	"boss_estaroso": {"id": "amor", "name": "Mandamento do Amor",
		"description": "Fase 2: quem acerta ele pode perder o turno."},
	"enemy_zeldrin": {"id": "execucao", "name": "Executor",
		"description": "Elite: +20% de dano em alvo abaixo de 50% de HP."},
	"boss_akazon": {"id": "regeneracao", "name": "Regeneração",
		"description": "Fase 2: regenera 4% do HP por rodada."},
	"enemy_susamara": {"id": "temari", "name": "Temari Ricochete",
		"description": "Elite: o especial acerta um segundo alvo."},
	"enemy_tojin": {"id": "sem_energia", "name": "Restrição Celestial",
		"description": "Sem energia: imune a atordoamento."},
	"boss_zamasun": {"id": "imortal", "name": "Imortal",
		"description": "Fase 2: revive 1 vez com 25% do HP."},
	"enemy_jirenon": {"id": "muro", "name": "Muro Cinzento",
		"description": "Elite: o 1º golpe de cada rodada nele causa 40% menos."},
}


static func boss_trait(hero_id: String) -> Dictionary:
	return (BOSS_TRAITS.get(hero_id, {}) as Dictionary).duplicate(true)


# --- Eventos da Torre (variedade sem inimigo novo) ---
# Andar com f % 5 == 3 (3, 8, 13, 18...) tem evento, girando a lista.
# Chefão/elite nunca têm evento (são o evento). O evento muda a regra da
# batalha (battle_core, option "floor_event") e paga cristais extras.
const TOWER_EVENTS: Dictionary = {
	"evento_furia": {"id": "evento_furia", "name": "Fúria da Torre",
		"description": "Inimigos com +15% de ATK e -10% de HP. Recompensa +25% de cristais.",
		"crystal_bonus_percent": 25.0},
	"evento_energia": {"id": "evento_energia", "name": "Energia Selvagem",
		"description": "Ataque básico gera +10 de energia extra para todos. Recompensa +15% de cristais.",
		"crystal_bonus_percent": 15.0},
	"evento_muralha": {"id": "evento_muralha", "name": "Muralha Viva",
		"description": "Inimigos com +20% de HP e -15% de ATK. Recompensa +25% de cristais.",
		"crystal_bonus_percent": 25.0},
	"evento_combo": {"id": "evento_combo", "name": "Combo Infinito",
		"description": "O combo não quebra ao apanhar. Recompensa +15% de cristais.",
		"crystal_bonus_percent": 15.0},
	"evento_nevoa": {"id": "evento_nevoa", "name": "Névoa da Arena",
		"description": "Sem críticos para ninguém. Recompensa +20% de cristais.",
		"crystal_bonus_percent": 20.0},
}
const TOWER_EVENT_ORDER: Array = ["evento_furia", "evento_energia",
	"evento_muralha", "evento_combo", "evento_nevoa"]


## Evento do andar ({} se não tiver). Determinístico: mesmo andar,
## mesmo evento, para sempre (save/online não dessincronizam).
static func tower_event(floor_number: int) -> Dictionary:
	var f: int = maxi(1, floor_number)
	if f % 5 != 3:
		return {}
	var idx: int = ((f - 3) / 5) % TOWER_EVENT_ORDER.size()
	return (TOWER_EVENTS[String(TOWER_EVENT_ORDER[idx])] as Dictionary).duplicate(true)


# --- Modo Sobrevivência (expansão: ondas sem fim, elenco existente) ---
# Onda n: trio da rotação da Torre, chefão a cada 5 ondas. Entre ondas a
# equipe cura 25% do HP máximo (a tela aplica via option player_hp_frac
# do BattleCore) e a energia volta ao inicial. Recompensa por onda
# vencida; recorde de ondas no save (campo survival_best, ver save_data).
const SURVIVAL_HEAL_BETWEEN: float = 0.25


static func survival_wave(wave: int) -> Dictionary:
	var w: int = maxi(1, wave)
	var is_boss: bool = w % 5 == 0
	var enemies: Array
	if is_boss:
		var boss_id: String = String(TOWER_BOSS_ROTATION[
			(w / 5 - 1) % TOWER_BOSS_ROTATION.size()])
		enemies = [boss_id, "enemy_sombra", "enemy_veloz"]
	else:
		var rotation: Array = TOWER_ENEMY_ROTATION
		if w >= 30:
			rotation = TOWER_ENEMY_ROTATION_TOP
		elif w >= 15:
			rotation = TOWER_ENEMY_ROTATION_HIGH
		enemies = (rotation[(w - 1) % rotation.size()] as Array).duplicate()
	return {
		"wave": w, "boss": is_boss, "enemies": enemies,
		"mult": 0.85 + 0.06 * float(w - 1) + (0.10 if is_boss else 0.0),
		"level": clampi(3 + w / 2, 4, MAX_LEVEL),
		"crystals": (80 + w * 8) if is_boss else (24 + w * 4),
		"xp": 30 + w * 6,
		"name": ("ONDA %d — CHEFÃO" % w) if is_boss else ("Onda %d" % w),
	}


# --- Tutorial v1.9 (texto pronto p/ UI; ensina os sistemas novos) ---
const TUTORIAL_STEPS_V19: Array = [
	"TUTORIAL 1/8 — Toque num inimigo para mirar. A linha no topo mostra a ordem dos turnos (quem é mais rápido age antes).",
	"TUTORIAL 2/8 — ATACAR gera +25 de energia. Apanhar também gera energia: quem apanha, revida com ultimate!",
	"TUTORIAL 3/8 — ESPECIAL gasta energia e pode aplicar status: queimadura, veneno, atordoamento ou escudo.",
	"TUTORIAL 4/8 — Com 100 de energia vem o ULTIMATE temático de cada herói. DEFENDER corta o dano pela metade e gera +20.",
	"TUTORIAL 5/8 — Elementos: Fogo > Vento > Terra > Água > Fogo. Acertar a fraqueza bate x1,5 e rende VANTAGEM: +16 de energia. Quem apanha na fraqueza se adapta e revida mais forte!",
	"TUTORIAL 6/8 — COMBO: cada golpe soma +2% de dano (até +30%). No x10 vem BREAK! e energia pra equipe. Se um inimigo acertar vocês, o combo quebra!",
	"TUTORIAL 7/8 — TÉCNICA EM DUPLA: usou Especial com um aliado cheio de energia (80+)? Ele entra junto num golpe combinado!",
	"TUTORIAL 8/8 — SINERGIA: 3 elementos diferentes = +15 de energia inicial; 2 iguais = +6% de HP/ATK. Relíquias de chefões e da Torre equipam 1 por herói. Boa luta!",
]

# ------------------------------------------- ESTRUTURA P/ CATÁLOGO (gerente)
# Catalogo aprovado pelo gerente Stanley e pelo Felipe (29/12/2026):
# 9 arcos em ciclo de 90 andares, tenente elite no andar 5 da faixa e
# chefão do arco no andar 10. Arco sem cenario MUGEN aprovado
# (One Piece/Bleach/Nanatsu/Herói Negro) usa o cenario procedural.

# --- Arcos da Torre: faixa de 10 andares = 1 arco (tema de anime) ---
const TOWER_ARCS: Array = [
	{"id": "arco_tirano", "name": "Arco 1 — O Tirano", "floor_from": 1, "floor_to": 10,
		"theme": "eclipse", "villain_id": "boss_celus", "lieutenant_id": "enemy_sombra",
		"scenario_id": "mugen_arena_celus", "common_scenario_id": "mugen_arena_celus",
		"elite_scenario_id": "mugen_arena_celus", "boss_scenario_id": "mugen_arena_celus",
		"status": "ativo"},
	{"id": "arco_lua_vermelha", "name": "Arco 2 — A Lua Vermelha", "floor_from": 11, "floor_to": 20,
		"theme": "lua_vermelha", "villain_id": "boss_obiton", "lieutenant_id": "enemy_orochin",
		"scenario_id": "mugen_vila_folha", "common_scenario_id": "mugen_vila_folha",
		"elite_scenario_id": "mugen_esconderijo_floresta", "boss_scenario_id": "mugen_camara_pilares",
		"status": "ativo"},
	{"id": "arco_rei_feras", "name": "Arco 3 — O Rei das Feras", "floor_from": 21, "floor_to": 30,
		"theme": "fera", "villain_id": "boss_kaidon", "lieutenant_id": "enemy_don_flamingo",
		"scenario_id": "", "common_scenario_id": "", "elite_scenario_id": "",
		"boss_scenario_id": "", "status": "ativo"},
	{"id": "arco_rei_quincy", "name": "Arco 4 — O Rei Quincy", "floor_from": 31, "floor_to": 40,
		"theme": "gelo", "villain_id": "boss_yhwax", "lieutenant_id": "enemy_grinjo",
		"scenario_id": "", "common_scenario_id": "", "elite_scenario_id": "",
		"boss_scenario_id": "", "status": "ativo"},
	{"id": "arco_mandamentos", "name": "Arco 5 — Os Dez Mandamentos", "floor_from": 41, "floor_to": 50,
		"theme": "chamas", "villain_id": "boss_estaroso", "lieutenant_id": "enemy_zeldrin",
		"scenario_id": "", "common_scenario_id": "", "elite_scenario_id": "",
		"boss_scenario_id": "", "status": "ativo"},
	{"id": "arco_lua_superior", "name": "Arco 6 — A Lua Superior", "floor_from": 51, "floor_to": 60,
		"theme": "floresta", "villain_id": "boss_akazon", "lieutenant_id": "enemy_susamara",
		"scenario_id": "mugen_floresta_profunda", "common_scenario_id": "mugen_floresta_profunda",
		"elite_scenario_id": "mugen_floresta_profunda", "boss_scenario_id": "mugen_floresta_profunda",
		"status": "ativo"},
	{"id": "arco_maldicoes", "name": "Arco 7 — O Rei das Maldições", "floor_from": 61, "floor_to": 70,
		"theme": "santuario", "villain_id": "boss_sukun", "lieutenant_id": "enemy_tojin",
		"scenario_id": "mugen_escola_jujutsu", "common_scenario_id": "mugen_escola_jujutsu",
		"elite_scenario_id": "mugen_escola_jujutsu", "boss_scenario_id": "mugen_santuario_malevolente",
		"status": "ativo"},
	{"id": "arco_heroi_negro", "name": "Arco 8 — O Herói Negro", "floor_from": 71, "floor_to": 80,
		"theme": "eclipse", "villain_id": "boss_gokun_negro", "lieutenant_id": "enemy_brutamontes",
		"scenario_id": "", "common_scenario_id": "", "elite_scenario_id": "",
		"boss_scenario_id": "", "status": "ativo"},
	{"id": "arco_deuses", "name": "Arco 9 — Os Deuses Caídos", "floor_from": 81, "floor_to": 90,
		"theme": "deuses", "villain_id": "boss_zamasun", "lieutenant_id": "enemy_jirenon",
		"scenario_id": "mugen_arena_celus", "common_scenario_id": "mugen_arena_celus",
		"elite_scenario_id": "mugen_arena_celus", "boss_scenario_id": "mugen_arena_celus",
		"status": "ativo"},
]


## Arco de um andar: ciclo de 90 (9 arcos x 10), repetindo sem teto
## com o multiplicador crescendo (catalogo aprovado).
static func tower_arc(floor_number: int) -> Dictionary:
	var f: int = maxi(1, floor_number)
	var in_cycle: int = (f - 1) % 90 + 1
	for arc in TOWER_ARCS:
		if in_cycle >= int(arc["floor_from"]) and in_cycle <= int(arc["floor_to"]):
			var out: Dictionary = (arc as Dictionary).duplicate(true)
			out["cycle"] = (f - 1) / 90 + 1
			return out
	return (TOWER_ARCS[0] as Dictionary).duplicate(true)


# --- Fases por anime: 5 fases por arco (3 + elite tenente + chefão) ---
static func arc_phases(arc_id: String) -> Array:
	var arc: Dictionary = {}
	for entry in TOWER_ARCS:
		if String(entry["id"]) == arc_id:
			arc = entry
	if arc.is_empty():
		return []
	var base_floor: int = int(arc["floor_from"])
	var phases: Array = []
	var kinds: Array = ["normal", "normal", "normal", "elite", "chefao"]
	for i in kinds.size():
		var floor_ref: int = base_floor + i * 2
		var info: Dictionary = tower_floor(floor_ref)
		var enemies: Array = (info["enemies"] as Array).duplicate()
		if String(kinds[i]) == "chefao":
			enemies = [String(arc["villain_id"]),
				String(arc.get("lieutenant_id", "enemy_sombra")), "enemy_veloz"]
		elif String(kinds[i]) == "elite":
			enemies[0] = String(arc.get("lieutenant_id", enemies[0]))
		phases.append({
			"id": "%s_fase%d" % [arc_id, i + 1],
			"arc_id": arc_id, "kind": String(kinds[i]),
			"name": "%s — Fase %d" % [String(arc["name"]), i + 1],
			"enemies": enemies, "mult": float(info["mult"]),
			"level": int(info["level"]),
			"crystals": int(info["rewards"]["crystals_base"]),
			"xp": int(info["xp"]),
			"villain_id": String(arc["villain_id"]) if String(kinds[i]) == "chefao" else "",
			"scenario_id": String(arc["scenario_id"]),
			"status": String(arc["status"]),
		})
	return phases


# --- Evolução por cartas: 50+50+50, design muda (gerente Stanley) ---
# Regra do gerente (29/12/2026): TODOS os personagens base têm 3
# evoluções a 50 cartas cada e o design muda a cada evolução. Onde o
# catalogo aprovado tem sprite MUGEN da transformação, a forma troca
# de verdade (EVOLUTION_FORMS); nos demais, aura/titulo/carta sobem
# e a forma entra quando houver pack aprovado -- nunca personagem
# desenhado por codigo. Forma suprema/versao mais velha de outro
# personagem e carta separada (ex.: Gokun Instinto Superior).
# +5% HP/ATK por tier (teto +15%); tier 3 tambem +10% no ultimate.
const EVOLUTION_ENABLED: bool = true
const EVOLUTION_MAX_TIER: int = 3
const EVOLUTION_STAT_BONUS_PER_TIER: float = 0.05
const EVOLUTION_TIERS: Array = [
	{"tier": 1, "name": "Despertado", "copies_cost": 50, "min_level": 1},
	{"tier": 2, "name": "Ascendido", "copies_cost": 50, "min_level": 1},
	{"tier": 3, "name": "Supremo", "copies_cost": 50, "min_level": 1},
]

## Formas MUGEN aprovadas: base = pasta em assets/heroes com o sprite
## da transformação, autor creditado. Tier 1 = forma Desperta (ou a
## unica forma do catalogo); tier 2/3 = Suprema quando existe.
const EVOLUTION_FORMS: Dictionary = {
	"hero_gokun": {
		1: {"name": "Gokun Super Saiyajin", "base": "gokun-ssj",
			"author": "Shiruzato/Mythos (.def Mikel8888)", "inspiration": "Goku Super Saiyajin (Dragon Ball)"},
		2: {"name": "Gokun Super Saiyajin 3", "base": "gokun-ssj3",
			"author": "Shiruzato/Mythos (.def Mikel8888)", "inspiration": "Goku Super Saiyajin 3 (Dragon Ball)"},
	},
	"hero_vejiro": {
		1: {"name": "Vejiro Super Saiyajin", "base": "vejiro-ssj",
			"author": "Shiruzato/Mythos (.def Mikel8888)", "inspiration": "Vegeta Super Saiyajin (Dragon Ball)"},
		2: {"name": "Vejiro Azul Evoluído", "base": "vejiro-ssb-evo",
			"author": "Shiruzato/Mythos (.def Mikel8888)", "inspiration": "Vegeta Blue Evolution (Dragon Ball)"},
	},
	"hero_ichiro": {
		1: {"name": "Ichirō Bankai", "base": "ichiro-bankai",
			"author": "AkashiMugen (pack ed. Andrew55)", "inspiration": "Ichigo Bankai (Bleach)"},
		2: {"name": "Ichirō Hollow Supremo", "base": "ichiro-vasto",
			"author": "Salah Uchiha e Gusutabo", "inspiration": "Ichigo Vasto Lorde (Bleach)"},
	},
	"hero_sasuken": {
		1: {"name": "Sasuken Manto Akatsuki", "base": "sasuken-akatsuki",
			"author": "kimisei", "inspiration": "Sasuke Akatsuki (Naruto)"},
	},
	"hero_meliodo": {
		1: {"name": "Meliodo Modo Assalto", "base": "meliodo-assault",
			"author": "TPHD (edited Kuro/Jt)", "inspiration": "Meliodas Assault Mode (Nanatsu)"},
	},
	"hero_killuo": {
		1: {"name": "Killuo Velocidade Divina", "base": "killuo-godspeed",
			"author": "Petamynx", "inspiration": "Killua Godspeed (Hunter x Hunter)"},
	},
	"hero_astaro": {
		1: {"name": "Astaro Negro", "base": "astaro-black",
			"author": "Stardust Style", "inspiration": "Asta Black (Black Clover)"},
	},
	"hero_toran": {
		1: {"name": "Tōran Super Saiyajin Fúria", "base": "toran-ssj-rage",
			"author": "Lucas", "inspiration": "Trunks SSJ Rage (Dragon Ball)"},
	},
	# 50 obrigatorios aprovados por Felipe (29/12/2026): evolucao
	# com mudanca de design p/ todos (catalogo-50-obrigatorios).
	"hero_kurino": {
		1: {"name": "Kurino Lâmina de Ki", "base": "kurino-evo",
			"author": "SILLY_DEV", "inspiration": "Krillin com lâmina de ki / Kienzan (Dragon Ball)"},
	},
	"hero_hinara": {
		1: {"name": "Hinara Punhos de Leão", "base": "hinara-evo",
			"author": "Xyubo", "inspiration": "Hinata Hyuga com Punhos de Leão Gêmeos (Naruto)"},
	},
	"hero_miwana": {
		1: {"name": "Miwana Lâmina Desembainhada", "base": "miwana-evo",
			"author": "BloodBathAnim", "inspiration": "Miwa Kasumi no saque rápido da katana / Batto Sword Drawing (Jujutsu Kaisen)"},
	},
	"hero_apuru": {
		1: {"name": "Apuru Corpo-Instrumento", "base": "apuru-evo",
			"author": "Kennedy Mugen", "inspiration": "Scratchmen Apoo com o corpo virando instrumento pela fruta Oto Oto (One Piece)"},
	},
	"hero_bartolo": {
		1: {"name": "Bartolo Barreira Erguida", "base": "bartolo-evo",
			"author": "Kennedy Mugen", "inspiration": "Bartolomeo com a barreira da fruta Bari Bari (One Piece)"},
	},
	"hero_alibaro": {
		1: {"name": "Alibaro Djinn Equip", "base": "alibaro-evo",
			"author": "Stardust Style", "inspiration": "Alibaba Saluja em Djinn Equip de Amon (Magi)"},
	},
	"hero_eujio": {
		1: {"name": "Eujio Lâmina Rubra", "base": "eujio-evo",
			"author": "Burako, Edited By Kuro", "inspiration": "Eugeo com a lâmina rubra despertada (Sword Art Online Alicization)"},
	},
	"hero_lenali": {
		1: {"name": "Lenali Innocence Despertada", "base": "lenali-evo",
			"author": "Planeptune", "inspiration": "Lenalee Lee com a Innocence Dark Boots despertada (D.Gray-man)"},
	},
	"hero_mistaro": {
		1: {"name": "Mistaro com Stand", "base": "mistaro-evo",
			"author": "Xyubo", "inspiration": "Guido Mista com o Stand Sex Pistols (JoJo's Bizarre Adventure)"},
	},
	"hero_ringoro": {
		1: {"name": "Ringoro Rebobinado", "base": "ringoro-evo",
			"author": "FISHY,繁,Ice-Bear", "inspiration": "Ringo Roadagain rebobinando o tempo com o Stand Mandom (JoJo Steel Ball Run)"},
	},
	"hero_mercuria": {
		1: {"name": "Mercuria Super Harpa", "base": "mercuria-evo",
			"author": "sakuraka", "inspiration": "Super Sailor Mercury com a harpa Aqua Rhapsody (Sailor Moon)"},
	},
	"hero_yamaro": {
		1: {"name": "Yamaro Cabelo Longo", "base": "yamaro-evo",
			"author": "SILLY_DEV", "inspiration": "Yamcha de cabelo longo da era clássica (Dragon Ball)"},
	},
	"hero_rubina": {
		1: {"name": "Rubina Capuz Vermelho", "base": "rubina-evo",
			"author": "Stardust Style", "inspiration": "Ruby Rose de capuz vermelho erguido (RWBY)"},
	},
	"hero_inumaro": {
		1: {"name": "Inumaro Voz Liberada", "base": "inumaro-evo",
			"author": "Ozaler27", "inspiration": "Toge Inumaki de gola aberta mostrando as marcas da Fala Amaldiçoada (Jujutsu Kaisen)"},
	},
	"hero_erisa": {
		1: {"name": "Erisa Duas Tranças", "base": "erisa-evo",
			"author": "Stardust Style", "inspiration": "Eris Boreas Greyrat de cabelo preso em duas caudas (Mushoku Tensei)"},
	},
	"hero_ranmaro": {
		1: {"name": "Ranmaro Forma Feminina", "base": "ranmaro-evo",
			"author": "Stardust Style", "inspiration": "Ranma Saotome na forma feminina de cabelo vermelho (Ranma 1/2)"},
	},
	"hero_blastuga": {
		1: {"name": "Blastuga Mega", "base": "blastuga-evo",
			"author": "Xenodar123", "inspiration": "Mega Blastoise (Pokémon)"},
	},
	"hero_gengaro": {
		1: {"name": "Gengaro Sombra Alongada", "base": "gengaro-evo",
			"author": "Arxhie_V3noct", "inspiration": "Gengar em forma de sombra alongada / Mega Gengar emergindo da sombra (Pokémon)"},
	},
	"hero_anina": {
		1: {"name": "Anina Titã Fêmea", "base": "anina-evo",
			"author": "Stardust Style", "inspiration": "Annie Leonhart forma Titã Fêmea (Attack on Titan)"},
	},
	"hero_ayatoro": {
		1: {"name": "Ayatoro Kagune Liberada", "base": "ayatoro-evo",
			"author": "Rivelio", "inspiration": "Ayato Kirishima com kagune ukaku e máscara (Tokyo Ghoul)"},
	},
	"hero_krorio": {
		1: {"name": "Krorio Innocence Despertada", "base": "krorio-evo",
			"author": "Ozaler27", "inspiration": "Arystar Krory com Innocence ativada (D.Gray-man)"},
	},
	"hero_rafaelo": {
		1: {"name": "Rafaelo Vigilante Noturno", "base": "rafaelo-evo",
			"author": "Ismael005 Ortiz", "inspiration": "Raphael como Nightwatcher (Tartarugas Ninja, filme 2007)"},
	},
	"hero_jairo": {
		1: {"name": "Jairo Cavaleiro do Spin", "base": "jairo-evo",
			"author": "Dano", "inspiration": "Gyro Zeppeli montado no cavalo Valkyrie (JoJo Steel Ball Run)"},
	},
	"hero_juzoro": {
		1: {"name": "Juzoro Quinque Jason", "base": "juzoro-evo",
			"author": "Stardust Style", "inspiration": "Juuzou Suzuya com a quinque foice Jason (Tokyo Ghoul)"},
	},
	"hero_aijis": {
		1: {"name": "Aijis Uniforme Escolar", "base": "aijis-evo",
			"author": "Planeptune", "inspiration": "Aigis com uniforme escolar de inverno (Persona 3)"},
	},
	"hero_rohano": {
		1: {"name": "Rohano Stand Manifestado", "base": "rohano-evo",
			"author": "Xyubo", "inspiration": "Rohan Kishibe com o Stand Heaven's Door manifestado (JoJo Diamond is Unbreakable)"},
	},
	"hero_kazukio": {
		1: {"name": "Kazukio Victor", "base": "kazukio-evo",
			"author": "Petamynx", "inspiration": "Kazuki Muto Victorization (Buso Renkin)"},
	},
	"hero_hassano": {
		1: {"name": "Hassano Braço Amaldiçoado", "base": "hassano-evo",
			"author": "Stardust Style", "inspiration": "Hassan Sabbah com o braço de Shaytan exposto / Zabaniya (Fate/stay night)"},
	},
	"hero_kulana": {
		1: {"name": "Kulana Adulta do Gelo", "base": "kulana-evo",
			"author": "DivineWolf (author=\"DivineWolf\" no DivineKula.def)", "inspiration": "Kula Diamond versão adulta estilo Capcom vs. SNK (The King of Fighters)"},
	},
	"hero_maia_das_chamas": {
		1: {"name": "Maia Adulta das Chamas", "base": "maia-das-chamas-evo",
			"author": "DivineWolf (author=\"DivineWolf\" no DivineMai.def)", "inspiration": "Mai Shiranui versão adulta estilo Capcom vs. SNK 2 (Fatal Fury/The King of Fighters)"},
	},
	"hero_renjio": {
		1: {"name": "Renjio Bankai Verdadeira", "base": "renjio-evo",
			"author": "Petamynx", "inspiration": "Renji Abarai True Bankai / Soo Zabimaru (Bleach TYBW)"},
	},
	"hero_yusukio": {
		1: {"name": "Yusukio Mazoku", "base": "yusukio-evo",
			"author": "Tyler", "inspiration": "Yusuke Urameshi forma Mazoku/demônio (Yu Yu Hakusho)"},
	},
	"hero_hakuryo": {
		1: {"name": "Hakuryo Djinn Equip", "base": "hakuryo-evo",
			"author": "Ozaler27", "inspiration": "Hakuryuu Ren Djinn Equip de Zagan (Magi)"},
	},
	"hero_hamana": {
		1: {"name": "Hamana Qubeley", "base": "hamana-evo",
			"author": "Planeptune", "inspiration": "Haman Karn pilotando o mobile suit Qubeley (Mobile Suit Gundam ZZ)"},
	},
	"hero_yujin": {
		1: {"name": "Yujin Possuído", "base": "yujin-evo",
			"author": "Stardust Style", "inspiration": "Yuji Itadori possuído por Ryomen Sukuna (Jujutsu Kaisen)"},
	},
	"hero_naruko": {
		1: {"name": "Naruko Manto Kurama", "base": "naruko-evo",
			"author": "InSeph", "inspiration": "Naruto Kurama Chakra Mode (Naruto Shippuden)"},
	},
	"hero_erzana": {
		1: {"name": "Erzana Armadura Celestial", "base": "erzana-evo",
			"author": "Stardust Style", "inspiration": "Erza Scarlet Heaven's Wheel Armor (Fairy Tail)"},
	},
	"hero_dezessete": {
		1: {"name": "Dezessete Supremo", "base": "dezessete-evo",
			"author": "Knightmare (author=\"Knightmare\" no Super_17.def; cabeçalho KNIGHTMARE404, sprite base creditado a MATTFV)", "inspiration": "Super Androide 17 (Dragon Ball GT)"},
	},
	"hero_miutu": {
		1: {"name": "Mega Miutu Y", "base": "miutu-evo",
			"author": "Gladiacloud 'n Solarflared (author no m2y.def)", "inspiration": "Mega Mewtwo Y (Pokémon)"},
	},
	"hero_vergilo": {
		1: {"name": "Vergilo Gatilho Demoníaco", "base": "vergilo-evo",
			"author": "bugya (Author no vergil.def)", "inspiration": "Vergil Devil Trigger (Devil May Cry 3)"},
	},
	"hero_zenono": {
		1: {"name": "Zenono Possuído pelo Demônio", "base": "zenono-evo",
			"author": "Stardust Style (author no Zenon.def)", "inspiration": "Zenon Zogratis forma demônio / Devil Power (Black Clover)"},
	},
	"hero_rimuro": {
		1: {"name": "Rimuro Rei Demônio Alado", "base": "rimuro-evo",
			"author": "Stardust Style (author no Rimuru Tempest.def)", "inspiration": "Rimuru Tempest Rei Demônio com asas de demônio (Tensei Shitara Slime Datta Ken)"},
	},
	"hero_mobu": {
		1: {"name": "Mobu Forma Sombra ???%", "base": "mobu-evo",
			"author": "Lucas (author no Mob.def)", "inspiration": "Mob forma ???% (Mob Psycho 100)"},
	},
}


## Forma do heroi no tier ({} = design base + aura/titulo do tier).
static func form_for_tier(hero_id: String, tier: int) -> Dictionary:
	if tier <= 0 or not EVOLUTION_FORMS.has(hero_id):
		return {}
	var forms: Dictionary = EVOLUTION_FORMS[hero_id]
	if tier >= 2 and forms.has(2):
		return (forms[2] as Dictionary).duplicate(true)
	return (forms.get(1, {}) as Dictionary).duplicate(true)


## Nome exibido no tier: forma quando existe, senao nome + titulo.
static func display_name_tier(hero_id: String, tier: int) -> String:
	var form: Dictionary = form_for_tier(hero_id, tier)
	if not form.is_empty():
		return String(form["name"])
	if tier > 0:
		return "%s %s" % [short_name(hero_id),
			String(EVOLUTION_TIERS[mini(tier, 3) - 1]["name"])]
	return String(HEROES.get(hero_id, {}).get("name", hero_id))


static func evolution_multiplier(tier: int) -> float:
	return 1.0 + EVOLUTION_STAT_BONUS_PER_TIER \
		* float(clampi(tier, 0, EVOLUTION_MAX_TIER))


## Cartas coringa que a poeira guardada compra (10 poeira = 1 carta).
static func dust_cards(dust: int) -> int:
	return maxi(0, dust) / EVOLUTION_DUST_PER_CARD


## Próximo tier alcançável com as cópias/nível atuais ({} se no teto ou
## se ainda não dá). Pura: a UI mostra o botão, o save guarda o tier.
## v2.2: poeira (dust) completa o que faltar em cartas coringa; as
## cartas do próprio herói são consumidas primeiro (dust_needed).
static func evolution_next(current_tier: int, copies: int, level: int,
		dust: int = 0) -> Dictionary:
	if current_tier >= EVOLUTION_MAX_TIER:
		return {}
	var def: Dictionary = EVOLUTION_TIERS[clampi(current_tier, 0, EVOLUTION_MAX_TIER - 1)]
	var out: Dictionary = def.duplicate(true)
	var cost: int = int(def["copies_cost"])
	out["can_evolve"] = copies + dust_cards(dust) >= cost \
		and level >= int(def["min_level"])
	out["copies_missing"] = maxi(0, cost - copies - dust_cards(dust))
	out["dust_cards"] = dust_cards(dust)
	out["dust_needed"] = maxi(0, cost - copies) * EVOLUTION_DUST_PER_CARD
	return out


## Contrato p/ UI (frente UI/UX): prévia da evolução de um herói.
## stat_deltas = ganho de HP/ATK ao subir o próximo tier (base sem
## estrela/nível, p/ comparativo na tela). {} se no teto.
static func evolution_for(hero_id: String, current_tier: int,
		copies: int, level: int, dust: int = 0) -> Dictionary:
	var next: Dictionary = evolution_next(current_tier, copies, level, dust)
	if next.is_empty():
		return {}
	var hero: Dictionary = get_hero(hero_id)
	var gain: float = EVOLUTION_STAT_BONUS_PER_TIER
	next["hero_id"] = hero_id
	next["cards_needed"] = int(next["copies_cost"])
	next["fragments_needed"] = 0
	next["crystals"] = 0
	next["stat_deltas"] = {
		"hp": int(round(float(hero.get("hp", 0)) * gain)),
		"atk": int(round(float(hero.get("atk", 0)) * gain)),
	}
	next["enabled"] = EVOLUTION_ENABLED
	return next


## Aplica a evolução no dicionário do save (consome cópias, sobe tier).
## Com a flag desligada recusa sem tocar em nada (aguarda catálogo).
static func apply_evolution(save: Dictionary, hero_id: String,
		level: int) -> Dictionary:
	if not EVOLUTION_ENABLED:
		return {"ok": false, "error": "evolucao_aguardando_catalogo"}
	var copies_map: Dictionary = save.get("hero_copies", {})
	var evo_map: Dictionary = save.get("hero_evolution", {})
	var tier: int = int(evo_map.get(hero_id, 0))
	var copies: int = int(copies_map.get(hero_id, 0))
	var dust: int = maxi(0, int(save.get("evolution_dust", 0)))
	var next: Dictionary = evolution_next(tier, copies, level, dust)
	if next.is_empty() or not bool(next["can_evolve"]):
		return {"ok": false, "error": "sem_cartas_ou_nivel"}
	# Cartas do herói primeiro; poeira só completa o que faltar.
	var cost: int = int(next["copies_cost"])
	var copies_spent: int = mini(copies, cost)
	var dust_spent: int = (cost - copies_spent) * EVOLUTION_DUST_PER_CARD
	copies_map[hero_id] = copies - copies_spent
	evo_map[hero_id] = tier + 1
	save["hero_copies"] = copies_map
	save["hero_evolution"] = evo_map
	save["evolution_dust"] = dust - dust_spent
	return {"ok": true, "error": "", "tier": tier + 1,
		"name": String(next["name"]), "dust_spent": dust_spent}
