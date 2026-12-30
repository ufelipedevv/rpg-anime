extends SceneTree
## Portao de qualidade v1.9: save corrompido/adulterado e validacao
## de combate. Adaptado do PR #2 "Harden saves and combat validation"
## (base v1.5, NAO mergeado) para a realidade da v1.8:
## - volumes sao float 0..1 (no PR eram int 0..100; merge direto do
##   PR zeraria o volume: int(0.7) == 0);
## - save atual tem tower_milestones/relics/survival que o PR nao
##   conhecia -- a integracao tem que preservar a limpeza atual
##   (hero_hana +30 cristais, milestones) e somar a do PR.
## Enquanto houver FALHA aqui, e bug latente conhecido (ver
## v1.9/NOTAS-PERF.md), nao teste errado.
## Rodar: godot --headless --path . --script res://tests/test_save_hardening.gd

const BattleCore = preload("res://src/core/battle_core.gd")
const GameData = preload("res://src/data/game_data.gd")
const SaveData = preload("res://src/core/save_data.gd")
const SummonCore = preload("res://src/core/summon_core.gd")

var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	_test_save_validation_and_migration()
	_test_save_wrong_types_no_crash()
	_test_empty_target_does_not_consume_action()
	_test_duo_attack_respects_shields()
	_test_game_data_references()
	_test_summon_seed_reproducibility()
	print("SAVE HARDENING: %d passaram, %d falharam" % [passed, failed])
	quit(1 if failed > 0 else 0)


func check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
		print("  ok - ", label)
	else:
		failed += 1
		push_error("FAIL - " + label)
		print("  FALHOU - ", label)


func _test_save_validation_and_migration() -> void:
	var save: RefCounted = SaveData.new()
	var before: Dictionary = save.to_dict()
	check(not save.from_dict({"version": "bad"}),
		"rejeita versao nao numerica")
	check(save.to_dict() == before,
		"save invalido nao muta o progresso atual")
	check(not save.from_dict({"version": -1}), "rejeita versao negativa")
	var loaded: bool = save.from_dict({
		"version": 2,
		"chosen_hero_id": "hero_gokun",
		"roster": ["hero_gokun", "hero_gokun", "boss_sukun", 42],
		"team": ["hero_gokun", "boss_sukun"],
		"pity": {"pity_raro": 999},
		"music_volume": 150,
		"tower_floor": -4,
		"crystals": -500,
		"battle_speed": 99,
	})
	check(loaded, "migra save antigo")
	check(save.data["roster"] == ["hero_gokun"],
		"remove duplicata, nao-invocavel e nao-string do elenco")
	check(save.data["team"] == ["hero_gokun"],
		"equipe so com heroi possuido")
	check(int(save.data["pity"]["pity_raro"]) < int(GameData.PITY_LIMITS["raro"]),
		"pity abaixo do teto da garantia")
	check(absf(float(save.data["music_volume"]) - 1.0) < 0.001,
		"volume antigo 150 vira 1.0 (0..1, nao zera)")
	check(int(save.data["tower_floor"]) == 1, "andar da torre em faixa valida")
	check(int(save.data["crystals"]) >= 0, "cristais nunca negativos")
	check(int(save.data["battle_speed"]) >= 1
		and int(save.data["battle_speed"]) <= 2,
		"velocidade de batalha em 1..2")


func _test_save_wrong_types_no_crash() -> void:
	# Tipo errado em campo aninhado nao pode abortar from_dict com
	# SCRIPT ERROR (hoje: pity=42 e roster com int abortam e o jogo
	# cai para o padrao, apagando o progresso no proximo persist).
	var save: RefCounted = SaveData.new()
	check(save.from_dict({"version": 4, "pity": 42}),
		"pity com tipo errado nao quebra o load")
	check(save.from_dict({"version": 4, "roster": "hero_gokun"}),
		"roster string nao quebra o load")
	check(save.from_dict({"version": 4,
		"fragments": {"hero_gokun": -5, "hero_naruko": "x"},
		"hero_xp": {"hero_gokun": -100}}),
		"fragmentos/XP invalidos nao quebram o load")
	check(int(save.data["fragments"].get("hero_gokun", 0)) >= 0
		and int(save.data["hero_xp"].get("hero_gokun", 0)) >= 0,
		"fragmentos/XP nunca negativos apos load")


func _test_empty_target_does_not_consume_action() -> void:
	var battle: RefCounted = BattleCore.new()
	battle.setup(["hero_gokun_is"], ["enemy_sombra"], 101)
	var actor: Dictionary = battle.current()
	var target: Dictionary = battle.get_combatant("enemy_0:enemy_sombra")
	target["alive"] = false
	var energy_before: int = int(actor["energy"])
	var actions_before: int = int(battle.action_count)
	var result: Dictionary = battle.apply_action(
		String(actor["uid"]), "basic", String(target["uid"]))
	check(not bool(result["ok"]) and String(result["error"]) == "sem_alvo",
		"acao sem alvo e rejeitada")
	check(int(actor["energy"]) == energy_before
		and int(battle.action_count) == actions_before,
		"acao falha nao gasta/ganha energia nem avanca action_count")


func _test_duo_attack_respects_shields() -> void:
	var battle: RefCounted = BattleCore.new()
	battle.setup(["hero_gokun_is", "hero_naruko"], ["enemy_sombra"], 202)
	var actor: Dictionary = battle.current()
	var partner: Dictionary = battle.get_combatant("player_1:hero_naruko")
	var target: Dictionary = battle.get_combatant("enemy_0:enemy_sombra")
	actor["energy"] = 100
	partner["energy"] = BattleCore.DUO_ALLY_ENERGY
	target["statuses"]["escudo"] = {
		"turns": 2, "stacks": 1, "shield_hp": 10000,
	}
	var result: Dictionary = battle.apply_action(
		String(actor["uid"]), "special", String(target["uid"]))
	var duo_event: Dictionary = {}
	for event in result["events"]:
		if String(event.get("type", "")) == "duo":
			duo_event = event
			break
	check(bool(result["ok"]) and not duo_event.is_empty(),
		"especial dispara a Tecnica em Dupla")
	check(int(duo_event.get("absorbed", 0)) > 0,
		"dano da dupla e absorvido pelo escudo")
	check(int(target["hp"]) == int(target["max_hp"]),
		"dupla nao fura escudo")
	check(int(partner["energy"]) == BattleCore.DUO_ALLY_ENERGY - BattleCore.DUO_COST,
		"parceiro paga o custo da dupla")


func _test_game_data_references() -> void:
	var rarity_total: float = 0.0
	for rarity in GameData.RARITY_ORDER:
		rarity_total += float(GameData.RARITIES[rarity]["chance"])
	check(is_equal_approx(rarity_total, 100.0),
		"chances de raridade somam 100%")
	var refs_ok: bool = true
	for hero_id in GameData.HEROES:
		var hero: Dictionary = GameData.HEROES[hero_id]
		for kind in hero["abilities"]:
			if GameData.ability_for_kind(String(hero_id), String(kind)).is_empty():
				refs_ok = false
		if not GameData.ELEMENTS.has(GameData.element_of(String(hero_id))):
			refs_ok = false
		if not GameData.STATUS_DEFS.has(GameData.status_of(String(hero_id))):
			refs_ok = false
	check(refs_ok, "referencias habilidade/elemento/status existem")


func _test_summon_seed_reproducibility() -> void:
	var first: RefCounted = SummonCore.new()
	var second: RefCounted = SummonCore.new()
	first.setup(303)
	second.setup(303)
	check(first.summon(SummonCore.default_pity_state())
		== second.summon(SummonCore.default_pity_state()),
		"mesma seed de invocacao, mesmo resultado")
