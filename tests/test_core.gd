extends SceneTree

const BattleCore = preload("res://src/core/battle_core.gd")
const GameData = preload("res://src/data/game_data.gd")
const SaveData = preload("res://src/core/save_data.gd")
const SummonCore = preload("res://src/core/summon_core.gd")

var failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if condition:
		return
	failures += 1
	push_error("FAIL: " + message)


func _run() -> void:
	_test_save_validation_and_migration()
	_test_empty_target_does_not_consume_action()
	_test_duo_attack_respects_shields()
	_test_game_data_references()
	_test_summon_seed_reproducibility()
	if failures == 0:
		print("Core tests passed.")
	else:
		print("%d core test(s) failed." % failures)
	quit(1 if failures > 0 else 0)


func _test_save_validation_and_migration() -> void:
	var save: RefCounted = SaveData.new()
	var before: Dictionary = save.to_dict()
	_check(not save.from_dict({"version": "bad"}),
		"rejects non-numeric save version")
	_check(save.to_dict() == before,
		"invalid save does not mutate current progress")

	var loaded: bool = save.from_dict({
		"version": 2,
		"chosen_hero_id": "hero_gokun",
		"roster": ["hero_gokun", "hero_gokun", "boss_sukun", 42],
		"team": ["hero_gokun", "boss_sukun"],
		"pity": {"pity_raro": 999},
		"music_volume": 150,
		"tower_floor": -4,
	})
	_check(loaded, "migrates an older save")
	_check(save.data["roster"] == ["hero_gokun"],
		"removes invalid and duplicate roster members")
	_check(save.data["team"] == ["hero_gokun"],
		"filters team members not owned by the player")
	_check(int(save.data["pity"]["pity_raro"]) == 9,
		"caps pity below the guaranteed summon threshold")
	_check(int(save.data["music_volume"]) == 100,
		"clamps audio settings")
	_check(int(save.data["tower_floor"]) == 1,
		"keeps tower floor in a valid range")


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
	_check(not bool(result["ok"]) and String(result["error"]) == "sem_alvo",
		"rejects an action with no remaining target")
	_check(int(actor["energy"]) == energy_before
			and int(battle.action_count) == actions_before,
		"failed action does not spend energy or advance action count")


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
	_check(bool(result["ok"]) and not duo_event.is_empty(),
		"special action triggers the available duo technique")
	_check(int(duo_event.get("absorbed", 0)) > 0,
		"duo damage is absorbed by the target shield")
	_check(int(target["hp"]) == int(target["max_hp"]),
		"duo damage cannot bypass the target shield")
	_check(int(partner["energy"]) == BattleCore.DUO_ALLY_ENERGY - BattleCore.DUO_COST,
		"duo partner pays the documented energy cost")


func _test_game_data_references() -> void:
	var rarity_total: float = 0.0
	for rarity in GameData.RARITY_ORDER:
		rarity_total += float(GameData.RARITIES[rarity]["chance"])
	_check(is_equal_approx(rarity_total, 100.0),
		"summon rarity probabilities total 100 percent")
	for hero_id in GameData.HEROES:
		var hero: Dictionary = GameData.HEROES[hero_id]
		for kind in hero["abilities"]:
			_check(not GameData.ability_for_kind(String(hero_id), String(kind)).is_empty(),
				"hero ability reference exists: %s/%s" % [hero_id, kind])
		_check(GameData.ELEMENTS.has(GameData.element_of(String(hero_id))),
			"hero element reference exists: %s" % hero_id)
		_check(GameData.STATUS_DEFS.has(GameData.status_of(String(hero_id))),
			"hero status reference exists: %s" % hero_id)


func _test_summon_seed_reproducibility() -> void:
	var first: RefCounted = SummonCore.new()
	var second: RefCounted = SummonCore.new()
	first.setup(303)
	second.setup(303)
	var first_result: Dictionary = first.summon(SummonCore.default_pity_state())
	var second_result: Dictionary = second.summon(SummonCore.default_pity_state())
	_check(first_result == second_result,
		"identical summon seeds produce identical results")
