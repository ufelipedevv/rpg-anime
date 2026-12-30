extends SceneTree
## Testes dos CENARIOS DE BATALHA (v1.7): selecao por contexto
## (capitulo/Torre/chefao/rapida), catalogo completo, faixa da Torre,
## arena aceitando cada cenario e variante do capitulo 3 valida.
## Rodar: godot --headless --path . --script res://tests/test_scenarios.gd

const GameData = preload("res://src/data/game_data.gd")
const BattleScenarios = preload("res://src/ui/battle_scenarios.gd")
const ArenaBackground = preload("res://src/ui/arena_background.gd")

var passed: int = 0
var failed: int = 0


func _check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
		print("  ok - ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func _initialize() -> void:
	# Catalogo: todo cenario tem nome/onde/descricao, sem id vazio.
	_check(BattleScenarios.CATALOG.size() == 10,
		"catalogo com 10 cenarios (classica + 9)")
	for scenario_id in BattleScenarios.CATALOG.keys():
		var entry: Dictionary = BattleScenarios.CATALOG[scenario_id]
		_check(String(entry.get("name", "")) != ""
			and String(entry.get("where", "")) != ""
			and String(entry.get("desc", "")) != "",
			"cenario %s catalogado" % scenario_id)

	# Capitulos: as 36 fases caem no cenario do capitulo/chefao.
	var expected_nodes: Dictionary = {
		"cap1_1": "cap1_portao", "cap1_2": "cap1_portao",
		"cap1_3": "cap1_portao", "cap1_boss": "chefao_celus",
		"cap2_1": "cap2_eclipse", "cap2_2": "cap2_eclipse",
		"cap2_3": "cap2_eclipse", "cap2_boss": "chefao_gokun_negro",
		"cap3_1": "cap3_santuario", "cap3_2": "cap3_santuario",
		"cap3_3": "cap3_santuario", "cap3_boss": "chefao_sukun",
		"cap4_1": "mugen_vila_folha", "cap4_2": "mugen_vila_folha",
		"cap4_3": "mugen_vila_folha", "cap4_boss": "mugen_camara_pilares",
		"cap5_1": "torre_elite", "cap5_2": "torre_elite",
		"cap5_3": "torre_elite", "cap5_boss": "torre_chefao",
		"cap6_1": "torre_elite", "cap6_2": "torre_elite",
		"cap6_3": "torre_elite", "cap6_boss": "torre_chefao",
		"cap7_1": "torre_elite", "cap7_2": "torre_elite",
		"cap7_3": "torre_elite", "cap7_boss": "torre_chefao",
		"cap8_1": "mugen_floresta_profunda", "cap8_2": "mugen_floresta_profunda",
		"cap8_3": "mugen_floresta_profunda", "cap8_boss": "mugen_floresta_profunda",
		"cap9_1": "mugen_arena_celus", "cap9_2": "mugen_arena_celus",
		"cap9_3": "mugen_arena_celus", "cap9_boss": "mugen_arena_celus",
	}
	for node_id in GameData.all_node_ids():
		var node: Dictionary = GameData.chapter_node(String(node_id))
		var context: Dictionary = {
			"mode": "chapter", "node_id": node_id,
			"chapter_id": String(node["chapter_id"]),
			"enemies": node["enemies"],
			"boss": bool(node.get("boss", false)),
		}
		_check(BattleScenarios.for_context(context)
			== String(expected_nodes[node_id]),
			"fase %s -> %s" % [node_id, expected_nodes[node_id]])
		# Contexto antigo sem chapter_id tambem resolve pelo no.
		context.erase("chapter_id")
		_check(BattleScenarios.for_context(context)
			== String(expected_nodes[node_id]),
			"fase %s sem chapter_id resolve" % node_id)

	# Torre: comum/elite/chefao pelos andares reais do GameData.
	var tower_expected: Dictionary = {
		1: "torre_topo", 4: "torre_topo", 5: "torre_elite",
		9: "torre_topo", 10: "torre_chefao", 15: "torre_elite",
		20: "torre_chefao", 25: "torre_elite", 30: "torre_chefao",
		37: "torre_topo",
	}
	for floor_number in tower_expected.keys():
		var info: Dictionary = GameData.tower_floor(int(floor_number))
		var context: Dictionary = {
			"mode": "tower", "floor": floor_number,
			"enemies": info["enemies"], "boss": bool(info["boss"]),
			"elite": bool(info["elite"]),
		}
		_check(BattleScenarios.for_context(context)
			== String(tower_expected[floor_number]),
			"Torre andar %d -> %s" % [floor_number,
				tower_expected[floor_number]])

	# Faixa de runas sobe a cada 10 andares e cicla.
	_check(BattleScenarios.tower_band_color(1) == "#35d6ff", "faixa 1-9 ciano")
	_check(BattleScenarios.tower_band_color(12) == "#f5b921", "faixa 10-19 ouro")
	_check(BattleScenarios.tower_band_color(25) == "#b45cff", "faixa 20-29 roxo")
	_check(BattleScenarios.tower_band_color(33) == "#ff5a3a", "faixa 30-39 vermelho")
	_check(BattleScenarios.tower_band_color(45) == "#35d6ff", "faixa cicla")

	# Cor do cristal por chefao da rotacao.
	_check(BattleScenarios.boss_accent("boss_celus") == "#43d17c", "Celus verde")
	_check(BattleScenarios.boss_accent("boss_sukun") == "#ff5a3a", "Sukun vermelho")
	_check(BattleScenarios.boss_accent("desconhecido") == "#f5b921",
		"chefao desconhecido cai no ouro")

	# Rapida/desconhecido/vazio: arena classica, nunca quebra.
	_check(BattleScenarios.for_context({"mode": "quick"}) == "arena_classica",
		"batalha rapida -> arena classica")
	_check(BattleScenarios.for_context({}) == "arena_classica",
		"contexto vazio -> arena classica")
	_check(BattleScenarios.for_context({"mode": "chapter",
		"node_id": "cap99_1", "enemies": []}) == "arena_classica",
		"capitulo desconhecido -> arena classica")

	# Arena aceita cada cenario do catalogo; id invalido volta p/ classica.
	var bg: Control = ArenaBackground.new()
	root.add_child(bg)
	await process_frame
	for scenario_id in BattleScenarios.CATALOG.keys():
		bg.set_scenario(String(scenario_id), 25, "boss_sukun")
		_check(bg.scenario() == String(scenario_id),
			"arena aceita %s" % scenario_id)
	bg.set_scenario("nao_existe")
	_check(bg.scenario() == "arena_classica",
		"cenario invalido -> arena classica")

	# Variante de cada capitulo existe na paleta (regressao "chefão").
	for chapter in GameData.CHAPTERS:
		_check(ArenaBackground.PALETTES.has(String(chapter["variant"])),
			"variante do %s existe na paleta" % chapter["id"])
	bg.set_variant("chefão")
	_check(bg._variant == "chefao", "alias chefão -> chefao")

	print("CENARIOS: %d passaram, %d falharam" % [passed, failed])
	quit(1 if failed > 0 else 0)
