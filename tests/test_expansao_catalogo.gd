extends SceneTree
## Expansao do catalogo aprovado (Felipe, 29/12/2026): vilões por arcos
## na Torre, capitulos 4-9 por anime, evolucao por cartas com forma
## MUGEN (design muda) e cenarios MUGEN proporcionais (JJK/HxH inclusos).
## Rodar: godot --headless --path . --script res://tests/test_expansao_catalogo.gd

const GameData = preload("res://src/data/game_data.gd")
const BattleCore = preload("res://src/core/battle_core.gd")
const BattleScenarios = preload("res://src/ui/battle_scenarios.gd")
const HeroSprites = preload("res://src/ui/hero_sprites.gd")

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
	_test_viloes_e_arcos()
	_test_capitulos()
	_test_evolucao_formas()
	_test_cenarios()
	_test_traits()
	print("EXPANSAO CATALOGO: %d passaram, %d falharam" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _test_viloes_e_arcos() -> void:
	check(GameData.HEROES.size() == 154, "elenco 154 (54 + 100 do catalogo 20/raridade)")
	check(GameData.TOWER_ARCS.size() == 9, "9 arcos na Torre")
	var bosses: Array = []
	for arc in GameData.TOWER_ARCS:
		check(String(arc["status"]) == "ativo", "arco ativo: " + String(arc["name"]))
		check(GameData.HEROES.has(String(arc["villain_id"])),
			"chefão do arco existe: " + String(arc["villain_id"]))
		check(GameData.HEROES.has(String(arc["lieutenant_id"])),
			"tenente do arco existe: " + String(arc["lieutenant_id"]))
		bosses.append(String(arc["villain_id"]))
	# Chefão de cada faixa de 10 = chefão do arco; elite no 5 = tenente.
	for f in [10, 20, 30, 40, 50, 60, 70, 80, 90, 100, 110]:
		var info: Dictionary = GameData.tower_floor(f)
		var arc: Dictionary = GameData.tower_arc(f)
		check(String(info["enemies"][0]) == String(arc["villain_id"]),
			"andar %d chefão %s" % [f, String(info["enemies"][0])])
		check(String(info["enemies"][1]) == String(arc["lieutenant_id"]),
			"andar %d tenente junto do chefão" % f)
	for f in [5, 15, 25, 35, 45, 55, 65, 75, 85, 95]:
		var info2: Dictionary = GameData.tower_floor(f)
		var arc2: Dictionary = GameData.tower_arc(f)
		check(String(info2["enemies"][0]) == String(arc2["lieutenant_id"]),
			"andar %d elite tenente %s" % [f, String(info2["enemies"][0])])
		check(bool(info2["enemy_elites"][0]), "andar %d elite marcado" % f)
	# Ciclo de 90: andar 100 volta ao arco 1 (Celus), 95 ao tenente dele.
	check(String(GameData.tower_floor(100)["enemies"][0]) == "boss_celus",
		"ciclo repete apos o 90")
	# Sprite proprio de cada vilão novo, sem tint/recolor.
	for hero_id in ["boss_obiton", "enemy_orochin", "boss_kaidon",
			"enemy_don_flamingo", "boss_yhwax", "enemy_grinjo",
			"boss_estaroso", "enemy_zeldrin", "boss_akazon",
			"enemy_susamara", "enemy_tojin", "boss_zamasun", "enemy_jirenon"]:
		check(HeroSprites.has_approved_sprite(hero_id),
			hero_id + " sprite MUGEN proprio")
		var frames: SpriteFrames = HeroSprites.sprite_frames(
			HeroSprites.base_for(hero_id))
		check(frames != null and frames.get_frame_count("idle") > 0
			and frames.get_frame_count("ultimate") > 0,
			hero_id + " animacoes completas")


func _test_capitulos() -> void:
	check(GameData.CHAPTERS.size() == 9, "9 capitulos (1-3 + 4-9 por anime)")
	var total_crystals: int = 0
	for chapter in GameData.CHAPTERS:
		check((chapter["nodes"] as Array).size() == 4,
			String(chapter["name"]) + " tem 4 fases")
	for node_id in ["cap4_boss", "cap5_boss", "cap6_boss", "cap7_boss",
			"cap8_boss", "cap9_boss"]:
		var node: Dictionary = GameData.chapter_node(node_id)
		check(not node.is_empty() and bool(node.get("boss", false)),
			node_id + " chefão do capitulo")
		check(int(node.get("fusion_points", 0)) > 0,
			node_id + " paga pontos de fusão na 1a vez")
		check((node.get("enemy_mults", []) as Array).size() == 3,
			node_id + " mult compensado por vilão")
	for chapter in GameData.CHAPTERS.slice(3):
		for node in chapter["nodes"]:
			total_crystals += int(node["crystals"]) + int(node["first_bonus"])
	check(total_crystals >= 4000 and total_crystals <= 4300,
		"capitulos 4-9 pagam ~4.115 cristais na 1a vez (%d)" % total_crystals)
	# Desbloqueio em sequencia atravessa os capitulos novos.
	check(GameData.node_unlocked("cap4_1", {"cap3_boss": true}),
		"cap4 libera apos o cap3")
	check(not GameData.node_unlocked("cap9_boss", {"cap3_boss": true}),
		"cap9 nao pula a fila")


func _test_evolucao_formas() -> void:
	check(GameData.EVOLUTION_ENABLED, "evolucao por cartas ligada (catalogo aprovado)")
	# Regra do gerente: 50+50+50 cartas, design muda a cada evolucao.
	for tier_def in GameData.EVOLUTION_TIERS:
		check(int(tier_def["copies_cost"]) == 50,
			"evolucao tier %d custa 50 cartas" % int(tier_def["tier"]))
	check(String(GameData.form_for_tier("hero_gokun", 1).get("name", ""))
		== "Gokun Super Saiyajin", "Gokun Evo I vira Super Saiyajin")
	check(String(GameData.form_for_tier("hero_gokun", 2).get("name", ""))
		== "Gokun Super Saiyajin 3", "Gokun Evo II vira Super Saiyajin 3")
	check(String(GameData.form_for_tier("hero_gokun", 3).get("name", ""))
		== "Gokun Super Saiyajin 3", "Gokun Evo III mantem forma Suprema")
	check(GameData.form_for_tier("hero_gokun", 0).is_empty(),
		"sem evolucao, forma base")
	check(String(GameData.form_for_tier("hero_meliodo", 1).get("name", ""))
		== "Meliodo Modo Assalto", "Meliodo Evo I Modo Assalto")
	check(GameData.display_name_tier("hero_naruko", 1) != "Naruko",
		"sem pack de forma, titulo do tier muda o design da carta")
	# Toda forma tem sprite proprio no manifest, distinto da base.
	for hero_id in GameData.EVOLUTION_FORMS.keys():
		for tier_key in GameData.EVOLUTION_FORMS[hero_id].keys():
			var form: Dictionary = GameData.EVOLUTION_FORMS[hero_id][tier_key]
			var info: Dictionary = HeroSprites.hero_info(String(form["base"]))
			check(not info.is_empty()
				and String(form["base"]) != HeroSprites.base_for(String(hero_id)),
				"forma %s sprite proprio" % String(form["name"]))
	# Batalha: ★5 entra com forma, nome e ultimate +10% registrados.
	var battle: RefCounted = BattleCore.new()
	battle.setup(["hero_gokun", "hero_naruko", "hero_ichiro"],
		["boss_obiton", "enemy_orochin", "enemy_veloz"], 777,
		{"player_evolutions": {"hero_gokun": 3, "hero_ichiro": 1},
			"enemy_mult": 1.0, "enemy_level": 10,
			"player_levels": {"hero_gokun": 12, "hero_naruko": 12,
				"hero_ichiro": 12}})
	var gokun: Dictionary = {}
	var ichiro: Dictionary = {}
	for c in battle.combatants:
		if String(c["hero_id"]) == "hero_gokun":
			gokun = c
		if String(c["hero_id"]) == "hero_ichiro":
			ichiro = c
	check(String(gokun.get("form_base", "")) == "gokun-ssj3",
		"batalha usa sprite da forma Suprema (Evo III)")
	check(String(gokun.get("form_name", "")) == "Gokun Super Saiyajin 3",
		"batalha mostra nome da forma")
	check(String(ichiro.get("form_base", "")) == "ichiro-bankai",
		"Ichirō Evo I entra de Bankai")


func _test_cenarios() -> void:
	check(BattleScenarios.EXTERNAL_STAGES.size() == 9,
		"9 cenarios MUGEN aprovados registrados")
	for stage_id in BattleScenarios.EXTERNAL_STAGES.keys():
		var def: Dictionary = BattleScenarios.EXTERNAL_STAGES[stage_id]
		check(BattleScenarios.validate_external_stage(def).is_empty(),
			stage_id + " definicao valida (autor/fonte/licenca/chao)")
		var tex_path: String = String(def["layers"][0]["texture"])
		check(ResourceLoader.exists(tex_path), stage_id + " textura existe")
		var gy: float = float(def["ground_y"])
		check(gy >= 0.7 and gy <= 0.95,
			stage_id + " ground_y ancorado nos pes (%.2f)" % gy)
	# Roteamento: arco/capitulo/sobrevivencia caem no cenario do tema.
	check(String(GameData.tower_floor(70)["scenario_id"])
		== "mugen_santuario_malevolente",
		"Torre 70 cenario do arco = Santuario Malevolente (JJK)")
	check(BattleScenarios.for_context({"mode": "tower", "floor": 70,
		"boss": true, "enemies": ["boss_sukun"],
		"scenario_id": "mugen_santuario_malevolente"})
		== "mugen_santuario_malevolente", "contexto Torre 70 roteia JJK")
	check(String(GameData.tower_floor(65)["scenario_id"])
		== "mugen_escola_jujutsu",
		"Torre 65 elite = Escola Jujutsu (JJK)")
	check(BattleScenarios.for_context({"mode": "chapter",
		"chapter_id": "cap4", "node_id": "cap4_boss", "boss": true,
		"enemies": ["boss_obiton"]}) == "mugen_camara_pilares",
		"Cap.4 chefão = Camara dos Pilares")
	check(BattleScenarios.for_context({"mode": "survival", "wave": 3,
		"enemies": ["enemy_veloz"]}) == "mugen_cidade_exame",
		"Sobrevivencia = Cidade do Exame (HxH)")
	check(BattleScenarios.for_context({"mode": "survival", "wave": 5,
		"boss": true, "enemies": ["boss_celus"]}) == "mugen_ilha_baleia",
		"Sobrevivencia chefão = Ilha da Baleia (HxH)")


func _test_traits() -> void:
	for boss_id in ["boss_obiton", "boss_kaidon", "boss_yhwax",
			"boss_estaroso", "boss_akazon", "boss_zamasun"]:
		check(not GameData.boss_trait(boss_id).is_empty(),
			boss_id + " trait de fase 2 proprio")
	# Zamasun imortal: cai e revive 1x com 25% na fase 2.
	var battle: RefCounted = BattleCore.new()
	battle.setup(["hero_gokun_is", "hero_escanoro", "hero_saito"],
		["boss_zamasun", "enemy_veloz", "enemy_sombra"], 4242,
		{"enemy_mult": 0.6, "enemy_level": 5,
			"player_levels": {"hero_gokun_is": 20, "hero_escanoro": 20,
				"hero_saito": 20},
			"player_stars": {"hero_gokun_is": 5, "hero_escanoro": 5,
				"hero_saito": 5}})
	var zamasun: Dictionary = {}
	for c in battle.combatants:
		if String(c["hero_id"]) == "boss_zamasun":
			zamasun = c
	zamasun["phase2"] = true
	zamasun["hp"] = 1
	var guard: int = 0
	var revived: bool = false
	while guard < 60 and not battle.is_finished():
		guard += 1
		var cur: Dictionary = battle.current()
		if cur.is_empty():
			break
		var target_uid: String = String(zamasun["uid"]) \
			if String(cur["team"]) == "player" else ""
		var result: Dictionary = battle.apply_action(
			String(cur["uid"]), "basic", target_uid)
		for event in result.get("events", []):
			if String(event.get("type", "")) == "imortal_revive":
				revived = true
		if revived:
			break
	check(revived, "Zamasun revive 1x (imortal)")
	check(bool(zamasun["alive"]) and int(zamasun["hp"]) > 0,
		"Zamasun de pe apos reviver")
