extends SceneTree
## Testes v1.9 da frente CENARIOS: reinos da Torre, microvariacao
## por andar, roteamento da expansao (cap4/raid/treino) e suporte a
## cenario externo MUGEN (validacao, fallback, liga/desliga).
## 9 cenarios externos MUGEN registrados (catalogo aprovado pelo
## gerente Stanley e pelo Felipe em 29/12/2026).
## Rodar: godot --headless --path . --script res://tests/test_cenarios_v19.gd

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
	# Reinos: 8 ceus distintos num ciclo de 80 andares.
	var realm_ids: Dictionary = {}
	for floor_number in [3, 13, 23, 33, 43, 53, 63, 73]:
		realm_ids[String(BattleScenarios.tower_realm(
			floor_number)["id"])] = true
	_check(realm_ids.size() == 8, "8 reinos distintos na Torre")
	_check(BattleScenarios.tower_realm(83)["id"]
		== BattleScenarios.tower_realm(3)["id"],
		"reino cicla apos 80 andares")
	_check(BattleScenarios.tower_realm(43)["id"]
		!= BattleScenarios.tower_realm(3)["id"],
		"andar 43 nao repete o ceu do andar 3 (mesma runa ciano)")
	# Microvariacao determinista por andar.
	_check(BattleScenarios.tower_seed(7)
		== BattleScenarios.tower_seed(7), "seed do andar determinista")
	_check(BattleScenarios.tower_seed(7)
		!= BattleScenarios.tower_seed(8), "seed muda por andar")

	# Expansao: roteamento pronto p/ conteudo novo.
	_check(BattleScenarios.for_context({"mode": "chapter",
		"chapter_id": "cap4", "enemies": []})
		== "cap4_cidade_suspensa", "cap4 -> cidade suspensa")
	_check(BattleScenarios.for_context({"mode": "chapter",
		"chapter_id": "cap4", "boss": true, "enemies": []})
		== "chefao_guardiao_ceu", "chefao cap4 -> guardiao")
	_check(BattleScenarios.for_context({"mode": "raid"})
		== "raid_portal", "raid -> portal")
	_check(BattleScenarios.for_context({"mode": "treino"})
		== "dojo_amanhecer", "treino -> dojo")
	for scenario_id in BattleScenarios.EXPANSION_CATALOG.keys():
		_check(BattleScenarios.is_scenario(String(scenario_id)),
			"expansao %s reconhecida" % scenario_id)

	# Externo MUGEN: 9 cenarios do catalogo aprovado.
	_check(BattleScenarios.EXTERNAL_STAGES.size() == 9,
		"9 cenarios externos MUGEN registrados")

	# Validacao de formato.
	var valid_def: Dictionary = {
		"id": "mugen_teste", "name": "Stage de Teste",
		"inspiration": "obra declarada", "author": "autor",
		"source": "pack de origem", "license": "registrada",
		"accent": "#35d6ff", "veil": 0.22, "ground_y": 0.78,
		"mote": ["#ffe6bb", "poeira", 24],
		"layers": [{"texture":
			"res://assets/heroes/gokun/idle_00.png",
			"parallax": 0.0}],
		"animated": {"texture":
			"res://assets/heroes/gokun/idle_00.png",
			"frame_w": 32, "frame_h": 32, "frames": 2, "fps": 8},
	}
	_check(BattleScenarios.validate_external_stage(valid_def).is_empty(),
		"definicao externa valida passa")
	var broken_def: Dictionary = valid_def.duplicate(true)
	broken_def["author"] = ""
	broken_def["ground_y"] = 0.2
	broken_def["layers"] = []
	_check(BattleScenarios.validate_external_stage(broken_def).size() >= 3,
		"definicao quebrada acumula erros")

	# Liga/desliga na arena, com fallback sem quebrar.
	var bg: Control = ArenaBackground.new()
	root.add_child(bg)
	await process_frame
	bg.set_scenario("cap2_eclipse")
	_check(bg.set_external_stage(valid_def),
		"cenario externo liga")
	_check(bg.has_external_stage()
		and bg.scenario() == "mugen_teste",
		"arena reporta o cenario externo")
	var missing_def: Dictionary = valid_def.duplicate(true)
	missing_def["layers"] = [{"texture":
		"res://assets/stages/nao_existe.png", "parallax": 0.0}]
	_check(not bg.set_external_stage(missing_def),
		"textura faltando -> false (fallback)")
	_check(bg.has_external_stage(),
		"fallback mantem o fundo anterior")
	bg.set_scenario("torre_topo", 43, "")
	_check(not bg.has_external_stage()
		and bg.scenario() == "torre_topo",
		"voltar p/ procedural limpa o externo")

	print("CENARIOS V1.9: %d passaram, %d falharam" % [passed, failed])
	quit(1 if failed > 0 else 0)
