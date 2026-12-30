extends SceneTree
## Catalogo 50 obrigatorios aprovado pelo Felipe (v2.1): os 50 base em
## HEROES com raridade/stats de catalogo-50-obrigatorios/dados-50.json
## (piramide 18 comum / 12 incomum / 10 raro / 5 mitico / 5 lendario) e
## forma evoluida de TODOS em EVOLUTION_FORMS (tier 1 = forma_evoluida do
## catalogo; 7 ja existiam com bases proprias gokun-ssj etc., os demais
## com base <slug>-evo), base da forma no manifest com as 7 animacoes e
## display_name_tier trocando no tier 1.
## PREPARADO em v2.1-50/ -- copiar para tests/ apos a integracao e rodar:
##   cp ~/workspace/jogo-profissional/v2.1-50/test_50_obrigatorios.gd tests/
##   ~/workspace/godot/engine/Godot_v4.3-stable_linux.x86_64 --headless --path . --script res://tests/test_50_obrigatorios.gd

const GameData = preload("res://src/data/game_data.gd")
const HeroSprites = preload("res://src/ui/hero_sprites.gd")

## Gerado de dados-50.json (ficticio/raridade/hp/atk/def_/vel/forma_evoluida).
const OBRIGATORIOS_50: Array = [
	{"id": "hero_kurino", "name": "Kurino, o Monge Careca", "rarity": "comum", "hp": 291, "atk": 48, "def": 23, "speed": 86, "form": "Kurino Lâmina de Ki"},
	{"id": "hero_hinara", "name": "Hinara, a Herdeira do Olhar", "rarity": "comum", "hp": 292, "atk": 49, "def": 24, "speed": 105, "form": "Hinara Punhos de Leão"},
	{"id": "hero_miwana", "name": "Miwana, a Espadachim", "rarity": "comum", "hp": 305, "atk": 47, "def": 26, "speed": 89, "form": "Miwana Lâmina Desembainhada"},
	{"id": "hero_apuru", "name": "Apuru, o Músico do Mar", "rarity": "comum", "hp": 287, "atk": 47, "def": 24, "speed": 97, "form": "Apuru Corpo-Instrumento"},
	{"id": "hero_bartolo", "name": "Bartolo, o Canibal da Barreira", "rarity": "comum", "hp": 310, "atk": 47, "def": 27, "speed": 84, "form": "Bartolo Barreira Erguida"},
	{"id": "hero_alibaro", "name": "Alibaro, o Príncipe", "rarity": "comum", "hp": 294, "atk": 51, "def": 22, "speed": 99, "form": "Alibaro Djinn Equip"},
	{"id": "hero_eujio", "name": "Eujio, o Cavaleiro do Gelo", "rarity": "comum", "hp": 286, "atk": 49, "def": 24, "speed": 104, "form": "Eujio Lâmina Rubra"},
	{"id": "hero_lenali", "name": "Lenali, a das Botas Negras", "rarity": "comum", "hp": 286, "atk": 50, "def": 21, "speed": 105, "form": "Lenali Innocence Despertada"},
	{"id": "hero_mistaro", "name": "Mistaro, o Pistoleiro", "rarity": "comum", "hp": 293, "atk": 51, "def": 22, "speed": 93, "form": "Mistaro com Stand"},
	{"id": "hero_ringoro", "name": "Ringoro, o Relojoeiro", "rarity": "comum", "hp": 285, "atk": 49, "def": 24, "speed": 98, "form": "Ringoro Rebobinado"},
	{"id": "hero_mercuria", "name": "Mercuria, a da Neblina", "rarity": "comum", "hp": 298, "atk": 48, "def": 23, "speed": 88, "form": "Mercuria Super Harpa"},
	{"id": "hero_yamaro", "name": "Yamaro, o Lobo do Deserto", "rarity": "comum", "hp": 294, "atk": 50, "def": 23, "speed": 86, "form": "Yamaro Cabelo Longo"},
	{"id": "hero_rubina", "name": "Rubina, a Rosa Veloz", "rarity": "comum", "hp": 288, "atk": 50, "def": 21, "speed": 105, "form": "Rubina Capuz Vermelho"},
	{"id": "hero_inumaro", "name": "Inumaro, a Voz Amaldiçoada", "rarity": "comum", "hp": 305, "atk": 46, "def": 26, "speed": 93, "form": "Inumaro Voz Liberada"},
	{"id": "hero_erisa", "name": "Erisa, a Espadachim Nobre", "rarity": "comum", "hp": 291, "atk": 52, "def": 22, "speed": 94, "form": "Erisa Duas Tranças"},
	{"id": "hero_ranmaro", "name": "Ranmaro, o Meio-a-Meio", "rarity": "comum", "hp": 287, "atk": 49, "def": 21, "speed": 104, "form": "Ranmaro Forma Feminina"},
	{"id": "hero_blastuga", "name": "Blastuga, o Canhão de Água", "rarity": "comum", "hp": 310, "atk": 47, "def": 27, "speed": 84, "form": "Blastuga Mega"},
	{"id": "hero_gengaro", "name": "Gengaro, o Sombra Viva", "rarity": "comum", "hp": 286, "atk": 48, "def": 24, "speed": 95, "form": "Gengaro Sombra Alongada"},
	{"id": "hero_anina", "name": "Anina, a Titã Fêmea", "rarity": "incomum", "hp": 330, "atk": 53, "def": 29, "speed": 100, "form": "Anina Titã Fêmea"},
	{"id": "hero_ayatoro", "name": "Ayatoro, o Coelho Negro", "rarity": "incomum", "hp": 316, "atk": 58, "def": 24, "speed": 109, "form": "Ayatoro Kagune Liberada"},
	{"id": "hero_krorio", "name": "Krorio, o Vampiro", "rarity": "incomum", "hp": 312, "atk": 58, "def": 24, "speed": 103, "form": "Krorio Innocence Despertada"},
	{"id": "hero_rafaelo", "name": "Rafaelo, o da Tartaruga", "rarity": "incomum", "hp": 310, "atk": 57, "def": 24, "speed": 104, "form": "Rafaelo Vigilante Noturno"},
	{"id": "hero_jairo", "name": "Jairo, o do Spin", "rarity": "incomum", "hp": 309, "atk": 54, "def": 26, "speed": 106, "form": "Jairo Cavaleiro do Spin"},
	{"id": "hero_juzoro", "name": "Juzoro, o Costurado", "rarity": "incomum", "hp": 296, "atk": 57, "def": 23, "speed": 108, "form": "Juzoro Quinque Jason"},
	{"id": "hero_aijis", "name": "Aijis, a Androide do Coração", "rarity": "incomum", "hp": 330, "atk": 55, "def": 29, "speed": 102, "form": "Aijis Uniforme Escolar"},
	{"id": "hero_rohano", "name": "Rohano, o Mangaká", "rarity": "incomum", "hp": 302, "atk": 56, "def": 26, "speed": 108, "form": "Rohano Stand Manifestado"},
	{"id": "hero_kazukio", "name": "Kazukio, o da Lança Solar", "rarity": "incomum", "hp": 311, "atk": 57, "def": 24, "speed": 110, "form": "Kazukio Victor"},
	{"id": "hero_hassano", "name": "Hassano, o Assassino", "rarity": "incomum", "hp": 302, "atk": 57, "def": 23, "speed": 109, "form": "Hassano Braço Amaldiçoado"},
	{"id": "hero_kulana", "name": "Kulana, a Princesa do Gelo", "rarity": "incomum", "hp": 303, "atk": 56, "def": 26, "speed": 114, "form": "Kulana Adulta do Gelo"},
	{"id": "hero_maia_das_chamas", "name": "Maia das Chamas", "rarity": "incomum", "hp": 317, "atk": 56, "def": 25, "speed": 105, "form": "Maia Adulta das Chamas"},
	{"id": "hero_renjio", "name": "Renjio, o Tenente", "rarity": "raro", "hp": 350, "atk": 61, "def": 25, "speed": 116, "form": "Renjio Bankai Verdadeira"},
	{"id": "hero_yusukio", "name": "Yusukio, o Detetive Espiritual", "rarity": "raro", "hp": 342, "atk": 66, "def": 23, "speed": 115, "form": "Yusukio Mazoku"},
	{"id": "hero_hakuryo", "name": "Hakuryo, o Príncipe Dragão", "rarity": "raro", "hp": 351, "atk": 61, "def": 25, "speed": 113, "form": "Hakuryo Djinn Equip"},
	{"id": "hero_hamana", "name": "Hamana, a Rainha de Axis", "rarity": "raro", "hp": 338, "atk": 62, "def": 25, "speed": 113, "form": "Hamana Qubeley"},
	{"id": "hero_yujin", "name": "Yujin, o Recipiente", "rarity": "raro", "hp": 348, "atk": 66, "def": 23, "speed": 116, "form": "Yujin Possuído"},
	{"id": "hero_gokun", "name": "Gokun", "rarity": "raro", "hp": 360, "atk": 58, "def": 30, "speed": 100, "form": "Gokun Super Saiyajin"},
	{"id": "hero_naruko", "name": "Naruko", "rarity": "raro", "hp": 335, "atk": 58, "def": 26, "speed": 125, "form": "Naruko Manto Kurama"},
	{"id": "hero_ichiro", "name": "Ichirō", "rarity": "raro", "hp": 355, "atk": 63, "def": 27, "speed": 107, "form": "Ichirō Bankai"},
	{"id": "hero_erzana", "name": "Erzana, a Rainha das Fadas", "rarity": "raro", "hp": 358, "atk": 61, "def": 30, "speed": 100, "form": "Erzana Armadura Celestial"},
	{"id": "hero_killuo", "name": "Killuo, o Assassino Elétrico", "rarity": "raro", "hp": 328, "atk": 60, "def": 24, "speed": 124, "form": "Killuo Velocidade Divina"},
	{"id": "hero_vejiro", "name": "Vejiro, o Príncipe", "rarity": "mitico", "hp": 385, "atk": 72, "def": 32, "speed": 110, "form": "Vejiro Super Saiyajin"},
	{"id": "hero_sasuken", "name": "Sasuken, o Vingador", "rarity": "mitico", "hp": 382, "atk": 71, "def": 33, "speed": 112, "form": "Sasuken Manto Akatsuki"},
	{"id": "hero_meliodo", "name": "Meliodo, o Pecado da Ira", "rarity": "mitico", "hp": 386, "atk": 70, "def": 34, "speed": 112, "form": "Meliodo Modo Assalto"},
	{"id": "hero_toran", "name": "Tōran", "rarity": "mitico", "hp": 390, "atk": 68, "def": 34, "speed": 112, "form": "Tōran Super Saiyajin Fúria"},
	{"id": "hero_dezessete", "name": "Dezessete, o Androide", "rarity": "mitico", "hp": 386, "atk": 69, "def": 35, "speed": 106, "form": "Dezessete Supremo"},
	{"id": "hero_miutu", "name": "Miutu, o Clone Lendário", "rarity": "lendario", "hp": 425, "atk": 84, "def": 38, "speed": 112, "form": "Mega Miutu Y"},
	{"id": "hero_vergilo", "name": "Vergilo, o Caçador de Poder", "rarity": "lendario", "hp": 433, "atk": 83, "def": 38, "speed": 99, "form": "Vergilo Gatilho Demoníaco"},
	{"id": "hero_zenono", "name": "Zenono, o Hospedeiro do Demônio", "rarity": "lendario", "hp": 428, "atk": 82, "def": 38, "speed": 121, "form": "Zenono Possuído pelo Demônio"},
	{"id": "hero_rimuro", "name": "Rimuro, o Slime Rei Demônio", "rarity": "lendario", "hp": 435, "atk": 85, "def": 38, "speed": 98, "form": "Rimuro Rei Demônio Alado"},
	{"id": "hero_mobu", "name": "Mobu, o 100%", "rarity": "lendario", "hp": 431, "atk": 83, "def": 38, "speed": 109, "form": "Mobu Forma Sombra ???%"},
]

const ANIMACOES_7: Array = ["idle", "attack", "special", "ultimate",
	"hurt", "defeat", "victory"]
const PIRAMIDE: Dictionary = {"comum": 18, "incomum": 12, "raro": 10,
	"mitico": 5, "lendario": 5}

var passed: int = 0
var failed: int = 0


func check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
		print("  ok - ", label)
	else:
		failed += 1
		push_error("FAIL - " + label)
		print("  FALHOU - ", label)


func _initialize() -> void:
	_test_piramide_e_stats()
	_test_formas_evoluidas()
	print("50 OBRIGATORIOS: %d passaram, %d falharam" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _test_piramide_e_stats() -> void:
	check(OBRIGATORIOS_50.size() == 50, "catalogo tem 50 obrigatorios")
	var contagem: Dictionary = {}
	for entry in OBRIGATORIOS_50:
		var rarity: String = String(entry["rarity"])
		contagem[rarity] = int(contagem.get(rarity, 0)) + 1
	for rarity in PIRAMIDE.keys():
		check(int(contagem.get(rarity, 0)) == int(PIRAMIDE[rarity]),
			"piramide %s = %d" % [rarity, int(PIRAMIDE[rarity])])
	for entry in OBRIGATORIOS_50:
		var hero_id: String = String(entry["id"])
		var hero: Dictionary = GameData.HEROES.get(hero_id, {})
		check(not hero.is_empty(), hero_id + " existe em HEROES")
		if hero.is_empty():
			continue
		check(String(hero["name"]) == String(entry["name"])
			and String(hero["rarity"]) == String(entry["rarity"])
			and bool(hero["summonable"]),
			hero_id + " nome/raridade/invocavel do catalogo")
		check(int(hero["hp"]) == int(entry["hp"])
			and int(hero["atk"]) == int(entry["atk"])
			and int(hero["def"]) == int(entry["def"])
			and int(hero["speed"]) == int(entry["speed"]),
			hero_id + " stats hp/atk/def/vel do dados-50 (%d/%d/%d/%d)"
			% [int(entry["hp"]), int(entry["atk"]), int(entry["def"]),
				int(entry["speed"])])


func _test_formas_evoluidas() -> void:
	for entry in OBRIGATORIOS_50:
		var hero_id: String = String(entry["id"])
		var form_name: String = String(entry["form"])
		check(GameData.EVOLUTION_FORMS.has(hero_id),
			hero_id + " tem forma em EVOLUTION_FORMS")
		var form: Dictionary = GameData.form_for_tier(hero_id, 1)
		check(String(form.get("name", "")) == form_name,
			hero_id + " forma tier 1 = " + form_name)
		var base: String = String(form.get("base", ""))
		check(base != "" and base != HeroSprites.base_for(hero_id),
			hero_id + " base da forma propria (%s)" % base)
		var info: Dictionary = HeroSprites.hero_info(base)
		check(not info.is_empty(),
			hero_id + " base %s existe no manifest" % base)
		var animations: Dictionary = info.get("animations", {})
		check(animations.size() == 7,
			hero_id + " forma com 7 animacoes (%d)" % animations.size())
		for anim in ANIMACOES_7:
			var frames: Array = animations.get(anim, {}).get("frames", [])
			check(not frames.is_empty(),
				hero_id + " forma animacao " + anim + " com frames")
		check(GameData.display_name_tier(hero_id, 0) == String(entry["name"]),
			hero_id + " display_name_tier 0 = nome base")
		check(GameData.display_name_tier(hero_id, 1) == form_name,
			hero_id + " display_name_tier 1 troca para a forma")
