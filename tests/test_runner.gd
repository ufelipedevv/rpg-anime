extends SceneTree
## Testes headless do nucleo (sem UI): compilacao de todos os scripts,
## batalha simulada ate vitória/derrota, invocação/pity, save serializável.
## Rodar: godot --headless --path . --script res://tests/test_runner.gd

const GameData = preload("res://src/data/game_data.gd")
const BattleCore = preload("res://src/core/battle_core.gd")
const SummonCore = preload("res://src/core/summon_core.gd")
const SaveData = preload("res://src/core/save_data.gd")

var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	var tests: Array = [
		"test_all_scripts_compile",
		"test_data_ids_and_chances",
		"test_damage_formula",
		"test_turn_queue_by_speed",
		"test_energy_rules",
		"test_battle_simulated_to_end",
		"test_battle_serialization_roundtrip",
		"test_summon_pity",
		"test_summon_distribution_sane",
		"test_save_roundtrip",
		"test_chapters_and_tower_data",
		"test_items_in_battle",
		"test_stars_and_boss_phase",
		"test_save_v1_migration",
		"test_elements_and_status_data",
		"test_status_battle_rules",
		"test_xp_curve_and_levels",
		"test_save_v2_migration_v04",
		"test_v22_pendencias",
	]
	for test_name in tests:
		if call(String(test_name)) != true:
			failed += 1
			push_error("FAIL %s: não terminou (erro de runtime?)" % String(test_name))
	print("RESULTADO: %d passaram, %d falharam" % [passed, failed])
	quit(1 if failed > 0 else 0)


func check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
		print("  ok - ", label)
	else:
		failed += 1
		push_error("FAIL - " + label)
		print("  FALHOU - ", label)


func test_all_scripts_compile() -> bool:
	var paths: Array = [
		"res://src/data/game_data.gd",
		"res://src/core/battle_core.gd",
		"res://src/core/summon_core.gd",
		"res://src/core/save_data.gd",
		"res://src/ui/main.gd",
		"res://src/ui/hero_placeholder.gd",
		"res://src/ui/hero_sprites.gd",
		"res://src/ui/vfx.gd",
		"res://src/ui/sound_synth.gd",
		"res://src/ui/arena_background.gd",
		"res://src/ui/ui_kit.gd",
		"res://src/ui/combatant_view.gd",
		"res://src/ui/shadow_fighter.gd",
		"res://src/ui/pixel_font_data.gd",
		"res://src/ui/pixel_kit.gd",
		"res://scenes/main.tscn",
		"res://scenes/hero_placeholder.tscn",
	]
	for path in paths:
		check(load(String(path)) != null, "carrega/compila " + String(path))
	return true


func test_data_ids_and_chances() -> bool:
	var total: float = 0.0
	for rarity in GameData.RARITY_ORDER:
		total += float(GameData.RARITIES[rarity]["chance"])
		check(not GameData.summon_pool(String(rarity)).is_empty(),
			"pool de invocação não vazio: " + String(rarity))
	check(absf(total - 100.0) < 0.001, "chances somam 100 (soma=%s)" % str(total))
	for hero_id in GameData.STARTER_IDS:
		var hero: Dictionary = GameData.get_hero(String(hero_id))
		check(not hero.is_empty() and String(hero["rarity"]) == "raro",
			"inicial existe e e Raro: " + String(hero_id))
	for hero_id in GameData.HEROES.keys():
		var hero: Dictionary = GameData.HEROES[hero_id]
		check(String(hero["id"]) == String(hero_id), "id estavel bate com a chave: " + String(hero_id))
		for kind in ["basic", "special", "ultimate"]:
			check(not GameData.ability_for_kind(String(hero_id), kind).is_empty(),
				"%s tem habilidade %s" % [String(hero_id), kind])
	return true


func test_damage_formula() -> bool:
	# 100 atk, power 1.0, defesa 100 -> 100*100/200 = 50
	check(BattleCore.calculate_damage(100, 1.0, 100, 1.0, false, false) == 50,
		"formula dano*100/(100+defesa)")
	check(BattleCore.calculate_damage(100, 1.0, 100, 1.0, true, false) == 75,
		"crítico 1.5x")
	check(BattleCore.calculate_damage(100, 1.0, 100, 1.0, false, true) == 25,
		"defender corta dano pela metade")
	check(BattleCore.calculate_damage(10, 1.0, 10000, 0.9, false, false) == 1,
		"dano minimo 1 (defesa nunca da imunidade)")
	return true


func _new_battle(seed_value: int) -> RefCounted:
	var battle: RefCounted = BattleCore.new()
	battle.setup(["hero_gokun", "hero_naruko", "hero_ichiro"],
		GameData.ARENA_ENEMY_IDS.duplicate(), seed_value)
	return battle


func test_turn_queue_by_speed() -> bool:
	var battle: RefCounted = _new_battle(42)
	var queue: Array = battle.peek_queue(6)
	check(queue.size() == 6, "fila visivel tem 6 turnos")
	# Velocidades: Naruko 125, Veloz 122, Ichirō 110, Gokun 100, Sombra 90, Brutamontes 72
	var names: Array = []
	for uid in queue:
		names.append(String(battle.get_combatant(String(uid))["name"]))
	print("  fila: ", " > ".join(names))
	check(String(battle.current()["hero_id"]) == "hero_naruko",
		"mais rápido (Naruko, vel 125) abre a batalha")
	var speeds: Array = []
	for uid in queue:
		speeds.append(int(battle.get_combatant(String(uid))["speed"]))
	var ordered: bool = true
	for i in range(1, speeds.size()):
		if int(speeds[i]) > int(speeds[i - 1]):
			ordered = false
	check(ordered, "fila da rodada em ordem de velocidade")
	return true


func test_energy_rules() -> bool:
	var battle: RefCounted = _new_battle(7)
	var actor: Dictionary = battle.current()
	var before: int = int(actor["energy"])
	check(not bool(battle.can_use(String(actor["uid"]), "ultimate")["ok"]),
		"ultimate bloqueado sem 100 de energia")
	var result: Dictionary = battle.apply_action(String(actor["uid"]), "basic", "")
	check(bool(result["ok"]), "ataque básico aplica")
	check(int(actor["energy"]) == mini(100, before + 25), "básico gera 25 de energia")
	# Defender: energia +20 e flag ligada ate o próximo turno dele.
	var battle2: RefCounted = _new_battle(7)
	var actor2: Dictionary = battle2.current()
	var result2: Dictionary = battle2.apply_action(String(actor2["uid"]), "defend", "")
	check(bool(result2["ok"]) and bool(actor2["defending"]), "defender liga a defesa")
	check(int(actor2["energy"]) == 45, "defender gera 20 de energia (25 inicial + 20)")
	return true


func test_battle_simulated_to_end() -> bool:
	for seed_value in [1, 42, 2026]:
		var battle: RefCounted = _new_battle(seed_value)
		var guard: int = 0
		while not battle.is_finished() and guard < 500:
			guard += 1
			var current: Dictionary = battle.current()
			var choice: Dictionary = battle.choose_ai_action(String(current["uid"]))
			var result: Dictionary = battle.apply_action(
				String(current["uid"]), String(choice["kind"]), String(choice["target_uid"]))
			if not bool(result["ok"]):
				check(false, "acao da IA valida (seed %d): %s" % [seed_value, String(result["error"])])
				break
		check(battle.is_finished(), "batalha simulada termina (seed %d)" % seed_value)
		print("  seed %d: vencedor=%s acoes=%d rodadas=%d" % [
			seed_value, String(battle.winner), int(battle.action_count), int(battle.round_number)])
		check(int(battle.action_count) >= 6 and int(battle.action_count) <= 120,
			"duração de batalha sã (seed %d, %d acoes)" % [seed_value, int(battle.action_count)])
	return true


func test_battle_serialization_roundtrip() -> bool:
	var battle: RefCounted = _new_battle(99)
	for i in 5:
		var current: Dictionary = battle.current()
		var choice: Dictionary = battle.choose_ai_action(String(current["uid"]))
		battle.apply_action(String(current["uid"]), String(choice["kind"]), String(choice["target_uid"]))
	var snapshot: Dictionary = battle.to_dict()
	var json_text: String = JSON.stringify(snapshot)
	var parsed: Variant = JSON.parse_string(json_text)
	check(typeof(parsed) == TYPE_DICTIONARY, "estado da batalha vira JSON e volta")
	var restored: RefCounted = BattleCore.new()
	check(restored.from_dict(parsed), "from_dict aceita o estado salvo")
	check(String(restored.current_uid) == String(battle.current_uid),
		"turno atual preservado na serialização")
	check(int(restored.action_count) == int(battle.action_count),
		"contagem de acoes preservada")
	return true


func test_summon_pity() -> bool:
	var summoner: RefCounted = SummonCore.new()
	summoner.setup(1234)
	# Pity lendario (v2.2: 60): 59 sem lendario -> a 60a e garantido.
	var state: Dictionary = SummonCore.default_pity_state()
	state["pity_lendario"] = int(GameData.PITY_LIMITS["lendario"]) - 1
	var result: Dictionary = summoner.summon(state)
	check(String(result["rarity"]) == "lendario", "pity 60 garante Lendário")
	check(String(result["pity_triggered"]) == "lendario", "pity_triggered marca lendario")
	check(int(result["state"]["pity_lendario"]) == 0, "contador de pity zera apos lendario")
	# Pity mitico (v2.2: 25): 24 sem mitico+ -> a 25a e mitico+.
	state = SummonCore.default_pity_state()
	state["pity_mitico"] = int(GameData.PITY_LIMITS["mitico"]) - 1
	result = summoner.summon(state)
	check(GameData.rarity_index(String(result["rarity"])) >= GameData.rarity_index("mitico"),
		"pity 25 garante Mítico+ (veio %s)" % String(result["rarity"]))
	# Pity raro: 9 sem raro+ -> a 10a e raro ou melhor.
	state = SummonCore.default_pity_state()
	state["pity_raro"] = 9
	result = summoner.summon(state)
	check(GameData.rarity_index(String(result["rarity"])) >= GameData.rarity_index("raro"),
		"pity 10 garante Raro+ (veio %s)" % String(result["rarity"]))
	check(GameData.get_hero(String(result["hero_id"]))["rarity"] == result["rarity"],
		"herói sorteado pertence a classe sorteada")
	# Pity de colecao (135 invocaveis, v2.2: 30): 29 sem novo -> a 30a garante
	# um faltante (aqui so falta hero_kurino no elenco passado).
	var roster: Array = []
	for rarity in GameData.RARITY_ORDER:
		for hero_id in GameData.summon_pool(String(rarity)):
			if String(hero_id) != "hero_kurino":
				roster.append(String(hero_id))
	state = SummonCore.default_pity_state()
	state["pity_novo"] = GameData.PITY_NOVO_LIMIT - 1
	result = summoner.summon(state, roster)
	check(String(result["hero_id"]) == "hero_kurino",
		"pity de colecao garante o faltante")
	check(String(result["pity_triggered"]) == "novo",
		"pity_triggered marca novo")
	check(int(result["state"]["pity_novo"]) == 0,
		"contador de colecao zera apos heroi novo")
	return true


func test_summon_distribution_sane() -> bool:
	var summoner: RefCounted = SummonCore.new()
	summoner.setup(555)
	var state: Dictionary = SummonCore.default_pity_state()
	var counts: Dictionary = {}
	var total: int = 4000
	for i in total:
		var result: Dictionary = summoner.summon(state)
		state = result["state"]
		counts[result["rarity"]] = int(counts.get(result["rarity"], 0)) + 1
	print("  distribuicao em %d invocações (com pity): %s" % [total, str(counts)])
	# Com pity, comum fica abaixo de 55% e lendario acima de 1%: faixas largas.
	check(float(counts.get("comum", 0)) / total < 0.58, "comum perto/abaixo de 55%")
	check(float(counts.get("lendario", 0)) / total > 0.005, "lendario aparece (pity ajuda)")
	check(int(state["total_summons"]) == total, "contador total de invocações")
	return true


func test_save_roundtrip() -> bool:
	var save: RefCounted = SaveData.new()
	save.data["chosen_hero_id"] = "hero_naruko"
	save.data["roster"] = ["hero_naruko", "hero_gokun"]
	save.data["team"] = ["hero_naruko", "hero_gokun"]
	save.data["crystals"] = 77
	save.data["pity"]["pity_raro"] = 4
	var parsed: Variant = JSON.parse_string(JSON.stringify(save.to_dict()))
	var restored: RefCounted = SaveData.new()
	check(restored.from_dict(parsed), "save versionado faz roundtrip JSON")
	check(String(restored.data["chosen_hero_id"]) == "hero_naruko", "herói escolhido preservado")
	check(int(restored.data["crystals"]) == 77, "cristais preservados")
	check(int(restored.data["pity"]["pity_raro"]) == 4, "pity preservado")
	check(int(restored.data["version"]) == SaveData.CURRENT_VERSION, "versão do save presente")
	var future: Dictionary = save.to_dict()
	future["version"] = SaveData.CURRENT_VERSION + 1
	check(not SaveData.new().from_dict(future), "save de versão futura e recusado sem apagar")
	return true


func test_chapters_and_tower_data() -> bool:
	check(GameData.CHAPTERS.size() == 9, "9 capitulos (4-9 por anime, catalogo aprovado)")
	check(GameData.all_node_ids().size() == 36, "36 batalhas no mapa de nos (9 capitulos)")
	for chapter in GameData.CHAPTERS:
		check((chapter["nodes"] as Array).size() == 4,
			String(chapter["id"]) + " tem 4 nos")
		check(bool(chapter["nodes"][3].get("boss", false)),
			String(chapter["id"]) + " termina em chefao")
	check(GameData.node_unlocked("cap1_1", {}), "primeiro no liberado")
	check(not GameData.node_unlocked("cap1_2", {}), "segundo no bloqueado sem vencer")
	check(GameData.node_unlocked("cap1_2", {"cap1_1": true}), "vencer libera o proximo")
	check(GameData.next_node_id("cap1_boss") == "cap2_1", "capitulo seguinte encadeia")
	for floor_number in [1, 9, 10, 20, 30, 100]:
		var info: Dictionary = GameData.tower_floor(floor_number)
		check(bool(info["boss"]) == (floor_number % 10 == 0),
			"torre andar %d chefao=%s" % [floor_number, str(info["boss"])])
		check((info["enemies"] as Array).size() == 3, "torre andar %d tem 3 inimigos" % floor_number)
	check(float(GameData.tower_floor(20)["mult"]) > float(GameData.tower_floor(10)["mult"]),
		"torre fica mais forte com o andar")
	check(not GameData.DIALOGUES.is_empty(), "dialogos da historia basica existem")
	return true


func test_items_in_battle() -> bool:
	var battle: RefCounted = _new_battle(11)
	var actor: Dictionary = battle.current()
	# Cura: fere um aliado e usa a pocao (alvo automatico = mais ferido).
	var ally: Dictionary = {}
	for c in battle.combatants:
		if String(c["team"]) == String(actor["team"]) and String(c["uid"]) != String(actor["uid"]):
			ally = c
	ally["hp"] = 50
	var result: Dictionary = battle.apply_item(String(actor["uid"]), "item_cura")
	check(bool(result["ok"]), "pocao de cura aplica")
	check(int(ally["hp"]) == 200, "cura 150 no aliado mais ferido (%d)" % int(ally["hp"]))
	check(int(battle.items["item_cura"]) == 1, "estoque de cura limitado diminui")
	# Revive: derruba um aliado e levanta com a pena.
	var battle2: RefCounted = _new_battle(12)
	var actor2: Dictionary = battle2.current()
	var fallen: Dictionary = {}
	for c in battle2.combatants:
		if String(c["team"]) == String(actor2["team"]) and String(c["uid"]) != String(actor2["uid"]):
			fallen = c
	fallen["hp"] = 0
	fallen["alive"] = false
	var result2: Dictionary = battle2.apply_item(String(actor2["uid"]), "item_revive")
	check(bool(result2["ok"]) and bool(fallen["alive"]), "pena de retorno revive aliado")
	check(int(fallen["hp"]) > 0, "revivido volta com HP")
	# Energia: +50 para quem usa.
	var battle3: RefCounted = _new_battle(13)
	var actor3: Dictionary = battle3.current()
	var result3: Dictionary = battle3.apply_item(String(actor3["uid"]), "item_energia")
	check(bool(result3["ok"]) and int(actor3["energy"]) == 75, "cristal de energia +50")
	# Sem estoque / sem alvo: recusa sem gastar turno.
	check(not bool(battle3.can_use_item(String(battle3.current_uid), "item_revive")["ok"]),
		"revive recusado sem ninguem caido")
	return true


func test_stars_and_boss_phase() -> bool:
	check(GameData.stars_for_fragments(0) == 0, "0 fragmentos = 0 estrelas")
	check(GameData.stars_for_fragments(10) == 1, "10 fragmentos = 1 estrela")
	check(GameData.stars_for_fragments(999) == 5, "estrela maxima 5")
	check(absf(GameData.star_multiplier(5) - 1.30) < 0.001, "5 estrelas = +30%")
	# Estrela entra na batalha (HP/ATK maiores).
	var battle: RefCounted = BattleCore.new()
	battle.setup(["hero_gokun"], ["boss_celus"], 5,
		{"player_stars": {"hero_gokun": 5}})
	var hero: Dictionary = battle.combatants[0]
	check(int(hero["max_hp"]) == int(round(360.0 * 1.30)), "estrela sobe HP na batalha")
	# Chefao muda de fase na metade da vida.
	var boss: Dictionary = battle.combatants[1]
	boss["hp"] = int(boss["max_hp"]) / 2 + 10
	var actor: Dictionary = battle.current()
	if String(actor["team"]) != "player":
		battle.current_uid = String(hero["uid"])
		actor = hero
	actor["energy"] = 100
	var atk_before: int = int(boss["atk"])
	var result: Dictionary = battle.apply_action(String(actor["uid"]), "ultimate",
		String(boss["uid"]))
	var phase_seen: bool = false
	for event in result["events"]:
		if String(event.get("type", "")) == "boss_phase":
			phase_seen = true
	check(phase_seen and bool(boss["phase2"]), "chefao entra na fase 2 na metade da vida")
	check(int(boss["atk"]) > atk_before, "fase 2 sobe o ATK do chefao")
	return true


func test_save_v1_migration() -> bool:
	var old: Dictionary = {
		"version": 1, "chosen_hero_id": "hero_gokun",
		"roster": ["hero_gokun"], "team": ["hero_gokun"], "fragments": {},
		"crystals": 55, "pity": {"pity_raro": 2}, "wins": 3, "losses": 1,
		"reduce_fx": true,
	}
	var save: RefCounted = SaveData.new()
	check(save.from_dict(old), "save v1 migra para a versao atual")
	check(int(save.data["crystals"]) == 55, "migracao preserva cristais")
	check(int(save.data["version"]) == SaveData.CURRENT_VERSION, "migracao sobe a versao")
	check((save.data["cleared_nodes"] as Dictionary).is_empty(), "capitulos comecam limpos")
	check(int(save.data["tower_floor"]) == 1, "torre comeca no andar 1")
	return true


func test_elements_and_status_data() -> bool:
	check(GameData.ELEMENT_ORDER.size() == 4, "4 elementos")
	check(GameData.STATUS_DEFS.size() == 4, "exatamente 4 status (plano)")
	check(GameData.element_multiplier("fogo", "vento") == 1.5, "fogo bate em vento x1,5 (Rodada 4)")
	check(GameData.element_multiplier("vento", "fogo") == 0.8, "vento apanha de fogo x0,8 (Rodada 4)")
	check(GameData.element_multiplier("fogo", "terra") == 1.0, "fogo x terra neutro")
	check(GameData.element_multiplier("agua", "fogo") == 1.5, "agua bate em fogo x1,5 (Rodada 4)")
	check(BattleCore.calculate_damage(100, 1.0, 100, 1.0, false, false, 2.0) == 100,
		"vantagem elemental dobra o dano")
	check(BattleCore.calculate_damage(100, 1.0, 100, 1.0, false, false, 0.5) == 25,
		"desvantagem elemental corta o dano")
	# Rodada 4: rotulo honesto do multiplicador adaptado.
	check(GameData.element_mult_label(1.5) == "x1,5", "label vantagem x1,5")
	check(GameData.element_mult_label(0.8) == "x0,8", "label desvantagem x0,8")
	check(GameData.element_mult_label(1.25) == "x1,25", "label adaptado x1,25")
	check(GameData.element_mult_label(0.9) == "x0,9", "label adaptado x0,9")
	check(GameData.element_mult_label(1.0) == "", "label neutro vazio")
	# Rodada 4: adaptacao na rodada (bonus rende metade a cada golpe
	# de matchup no mesmo alvo) + heroi que apanha na fraqueza desperta.
	var adapt: RefCounted = BattleCore.new()
	adapt.setup(["hero_gokun"], ["enemy_veloz"], 7) # fogo > vento
	var gokun: Dictionary = adapt.get_combatant("player_0:hero_gokun")
	var veloz: Dictionary = adapt.get_combatant("enemy_0:enemy_veloz")
	check(absf(adapt._adapted_element_mult(gokun, veloz) - 1.5) < 0.001,
		"adaptacao: 1o golpe na fraqueza x1,5 cheio")
	check(absf(adapt._adapted_element_mult(gokun, veloz) - 1.25) < 0.001,
		"adaptacao: 2o golpe na mesma rodada x1,25")
	check(absf(adapt._adapted_element_mult(gokun, veloz) - 1.125) < 0.001,
		"adaptacao: 3o golpe na mesma rodada x1,125")
	adapt.round_number += 1
	check(absf(adapt._adapted_element_mult(gokun, veloz) - 1.5) < 0.001,
		"adaptacao: rodada nova reseta o bonus")
	var wake: RefCounted = BattleCore.new()
	wake.setup(["hero_naruko"], ["enemy_brutamontes"], 11) # terra > agua? naruko vento; brutamontes terra: vento > terra
	var naruko_w: Dictionary = wake.get_combatant("player_0:hero_naruko")
	var atk_before: int = int(naruko_w["atk"])
	# Forca o turno do inimigo com vantagem: troca elementos no estado.
	naruko_w["element"] = "agua"
	var brut: Dictionary = wake.get_combatant("enemy_0:enemy_brutamontes")
	wake.current_uid = String(brut["uid"])
	wake.queue = []
	var wake_result: Dictionary = wake.apply_action(String(brut["uid"]),
		"basic", String(naruko_w["uid"]))
	var adaptation_seen: bool = false
	for event in wake_result["events"]:
		if String(event.get("type", "")) == "adaptation":
			adaptation_seen = true
	check(adaptation_seen, "adaptacao: evento ao apanhar na fraqueza")
	check(int(naruko_w["atk"]) > atk_before,
		"adaptacao: ATK do heroi sobe ao apanhar na fraqueza")
	check(int(naruko_w.get("adaptation_stacks", 0)) == 1,
		"adaptacao: pilha registrada no combatente")
	for hero_id in GameData.HEROES.keys():
		check(GameData.ELEMENTS.has(GameData.element_of(String(hero_id))),
			String(hero_id) + " tem elemento valido")
		check(GameData.STATUS_DEFS.has(GameData.status_of(String(hero_id))),
			String(hero_id) + " tem status de assinatura valido")
	return true


func test_status_battle_rules() -> bool:
	# Atordoamento: ultimate da Naruko pula o turno da Sombra e da imunidade.
	var battle: RefCounted = BattleCore.new()
	battle.setup(["hero_naruko"], ["enemy_sombra"], 3)
	var naruko: Dictionary = battle.current()
	naruko["energy"] = 100
	var result: Dictionary = battle.apply_action(String(naruko["uid"]), "ultimate", "")
	var stunned_seen: bool = false
	for event in result["events"]:
		if String(event.get("type", "")) == "stunned":
			stunned_seen = true
	check(stunned_seen, "atordoado perde o turno (evento stunned)")
	check(String(battle.current()["hero_id"]) == "hero_naruko",
		"turno volta para a Naruko apos o pulo")
	var sombra: Dictionary = battle.combatants[1]
	check(int(sombra["stun_immune"]) > 0, "imunidade curta apos atordoamento")
	# Queimadura: tick de 6% no inicio do turno da vitima.
	var battle2: RefCounted = BattleCore.new()
	battle2.setup(["hero_renjiro"], ["enemy_brutamontes"], 5)
	var renjiro: Dictionary = battle2.current()
	var brute: Dictionary = battle2.combatants[1]
	brute["statuses"] = {"queimadura": {"turns": 2, "stacks": 1}}
	var hp_before: int = int(brute["hp"])
	var result2: Dictionary = battle2.apply_action(String(renjiro["uid"]), "defend", "")
	var tick_amount: int = 0
	for event in result2["events"]:
		if String(event.get("type", "")) == "status_tick":
			tick_amount = int(event["amount"])
	check(tick_amount == maxi(1, int(round(float(brute["max_hp"]) * 0.06))),
		"queimadura da 6%% do HP maximo (%d)" % tick_amount)
	check(int(brute["hp"]) == hp_before - tick_amount, "tick reduz o HP")
	# Veneno acumula: 2 pilhas = 8%.
	var battle3: RefCounted = BattleCore.new()
	battle3.setup(["hero_ichiro"], ["enemy_brutamontes"], 5)
	var ichiro: Dictionary = battle3.current()
	var brute3: Dictionary = battle3.combatants[1]
	brute3["statuses"] = {"veneno": {"turns": 3, "stacks": 2}}
	var result3: Dictionary = battle3.apply_action(String(ichiro["uid"]), "defend", "")
	var poison_tick: int = 0
	for event in result3["events"]:
		if String(event.get("type", "")) == "status_tick":
			poison_tick = int(event["amount"])
	# Rodada 4: veneno 5%/turno (era 4%); x2 = 10% do HP maximo.
	check(poison_tick == maxi(1, int(round(float(brute3["max_hp"]) * 0.10))),
		"veneno x2 da 10%% do HP maximo (%d)" % poison_tick)
	# Escudo: especial do Edu levanta bolha e absorve o proximo golpe.
	var battle4: RefCounted = BattleCore.new()
	battle4.setup(["hero_edu"], ["enemy_veloz"], 9)
	var veloz: Dictionary = battle4.current()
	battle4.apply_action(String(veloz["uid"]), "basic", "")
	var edu: Dictionary = battle4.current()
	edu["energy"] = 100
	battle4.apply_action(String(edu["uid"]), "special", "")
	check(BattleCore.shield_hp_of(edu) > 0, "especial de assinatura levanta escudo")
	var edu_hp: int = int(edu["hp"])
	var veloz2: Dictionary = battle4.current()
	var result4: Dictionary = battle4.apply_action(String(veloz2["uid"]), "basic", "")
	var absorbed: int = 0
	for event in result4["events"]:
		if String(event.get("type", "")) == "damage":
			absorbed = int(event.get("absorbed", 0))
	check(absorbed > 0, "escudo absorve dano (%d)" % absorbed)
	check(edu_hp - int(edu["hp"]) < absorbed,
		"escudo segurou a maior parte do golpe (HP -%d, absorveu %d)" % [
			edu_hp - int(edu["hp"]), absorbed])
	# Nivel escala HP na batalha.
	var battle5: RefCounted = BattleCore.new()
	battle5.setup(["hero_gokun"], ["enemy_sombra"], 1,
		{"player_levels": {"hero_gokun": 20}, "enemy_level": 20})
	check(int(battle5.combatants[0]["level"]) == 20, "nivel entra no combatente")
	check(int(battle5.combatants[0]["max_hp"]) > 360, "nivel 20 tem HP maior")
	return true


func test_xp_curve_and_levels() -> bool:
	check(GameData.MAX_LEVEL == 20, "nivel maximo 20 (plano)")
	check(GameData.level_for_xp(0) == 1, "0 XP = nivel 1")
	check(GameData.level_for_xp(GameData.xp_to_next(1)) == 2, "primeira vitoria sobe de nivel")
	check(GameData.xp_to_next(1) <= 40, "nivel 2 em 1 batalha (%d XP)" % GameData.xp_to_next(1))
	var previous: int = 0
	var increasing: bool = true
	for level in range(1, 20):
		if GameData.xp_to_next(level) <= previous:
			increasing = false
		previous = GameData.xp_to_next(level)
	check(increasing, "curva de XP sempre crescente")
	check(GameData.level_for_xp(GameData.total_xp_for_level(20)) == 20,
		"XP total da curva chega ao nivel 20")
	check(GameData.level_for_xp(999999) == 20, "XP alem do teto nao passa do 20")
	check(absf(GameData.level_multiplier(20) - 1.418) < 0.01,
		"nivel 20 = +41,8%% HP/ATK")
	# Campanha inteira (vitorias + objetivos) sem farm: nivel esperado.
	var campaign_xp: int = 0
	for node_id in GameData.all_node_ids():
		var node: Dictionary = GameData.chapter_node(String(node_id))
		campaign_xp += int(node["xp"]) + int(node["objective_xp"])
	var campaign_level: int = GameData.level_for_xp(campaign_xp)
	print("  campanha sem farm: %d XP -> nivel %d" % [campaign_xp, campaign_level])
	check(campaign_level >= 14 and campaign_level <= 20,
		"campanha leva ao nivel %d sem farm obrigatorio" % campaign_level)
	return true


func test_save_v2_migration_v04() -> bool:
	var old: Dictionary = {
		"version": 2, "chosen_hero_id": "hero_gokun",
		"roster": ["hero_gokun", "hero_naruko"], "team": ["hero_gokun"],
		"fragments": {"hero_gokun": 12}, "crystals": 123,
		"pity": {"pity_raro": 3}, "wins": 9, "losses": 1, "reduce_fx": true,
		"cleared_nodes": {"cap1_1": true}, "tower_best": 4, "tower_floor": 5,
		"battle_speed": 2, "seen_dialogues": {"intro": true},
	}
	var save: RefCounted = SaveData.new()
	check(save.from_dict(old), "save v2 (v0.3) migra para v3 (v0.4)")
	check(int(save.data["crystals"]) == 123, "migracao preserva cristais")
	check(bool(save.data["cleared_nodes"].get("cap1_1", false)),
		"migracao preserva fases vencidas")
	check(int(save.data["tower_floor"]) == 5, "migracao preserva Torre")
	check((save.data["hero_xp"] as Dictionary).is_empty(), "XP comeca limpo na migracao")
	check(bool(save.data["tutorial_done"]), "veterano nao recebe tutorial de novo")
	check(bool(save.data["reduce_shake"]) and bool(save.data["reduce_flash"])
		and bool(save.data["reduce_particles"]),
		"reduce_fx antigo vira as tres opcoes separadas")
	check(float(save.data["music_volume"]) > 0.0 and float(save.data["sfx_volume"]) > 0.0,
		"volumes padrao na migracao")
	save.data["hero_xp"] = {"hero_gokun": 500}
	var parsed: Variant = JSON.parse_string(JSON.stringify(save.to_dict()))
	var restored: RefCounted = SaveData.new()
	check(restored.from_dict(parsed), "save v3 faz roundtrip")
	check(int(restored.data["hero_xp"]["hero_gokun"]) == 500, "XP preservado no roundtrip")
	return true


## v2.2 pendencias: Yamaro duplicado, grind (pity/poeira/cap5).
func test_v22_pendencias() -> bool:
	# Yamaro duplicado resolvido renomeando o antigo; ID estavel.
	check(String(GameData.get_hero("hero_guerreiro_ki")["name"]) \
		== "Kairo, o Guerreiro de Ki", "antigo Yamaro virou Kairo (ID intacto)")
	check(String(GameData.get_hero("hero_yamaro")["name"]) \
		== "Yamaro, o Lobo do Deserto", "Yamaro do catalogo 100 fica")
	var short_names: Dictionary = {}
	var dup_short: String = ""
	for hero_id in GameData.HEROES.keys():
		if bool(GameData.HEROES[hero_id].get("summonable", false)):
			var sn: String = GameData.short_name(String(hero_id))
			if short_names.has(sn):
				dup_short = sn
			short_names[sn] = hero_id
	check(dup_short == "", "nenhum nome curto duplicado no elenco (%s)" % dup_short)
	check(short_names.size() == 135, "135 invocaveis com nome curto unico")
	# Save de quem tinha o antigo: roster/equipe/cartas/XP preservados.
	var save: RefCounted = SaveData.new()
	check(save.from_dict({"version": 4,
		"roster": ["hero_guerreiro_ki", "hero_yamaro"],
		"team": ["hero_guerreiro_ki"],
		"hero_copies": {"hero_guerreiro_ki": 34},
		"hero_xp": {"hero_guerreiro_ki": 900},
		"fragments": {"hero_guerreiro_ki": 24}}),
		"save com os dois Yamaro antigos carrega")
	check((save.data["roster"] as Array).size() == 2
		and String((save.data["team"] as Array)[0]) == "hero_guerreiro_ki"
		and int(save.data["hero_copies"]["hero_guerreiro_ki"]) == 34
		and int(save.data["hero_xp"]["hero_guerreiro_ki"]) == 900,
		"renomear nao perde progresso de ninguem")
	check(int(save.data.get("evolution_dust", -1)) == 0,
		"save antigo nasce com poeira 0 (campo aditivo)")
	# Pity novo do grind.
	check(int(GameData.PITY_LIMITS["lendario"]) == 60
		and int(GameData.PITY_LIMITS["mitico"]) == 25
		and int(GameData.PITY_LIMITS["raro"]) == 10
		and GameData.PITY_NOVO_LIMIT == 30,
		"pity v2.2: raro 10 / mitico 25 / lendario 60 / novo 30")
	# Poeira: 10 = 1 coringa, cartas do heroi primeiro.
	check(GameData.dust_cards(0) == 0 and GameData.dust_cards(9) == 0
		and GameData.dust_cards(10) == 1 and GameData.dust_cards(259) == 25,
		"poeira converte 10:1 em carta coringa")
	var evo_save: Dictionary = {"hero_copies": {"hero_biruso": 49},
		"hero_evolution": {}, "evolution_dust": 10}
	var res: Dictionary = GameData.apply_evolution(evo_save, "hero_biruso", 20)
	check(bool(res["ok"]) and int(res["dust_spent"]) == 10
		and int(evo_save["evolution_dust"]) == 0
		and int(evo_save["hero_copies"]["hero_biruso"]) == 0,
		"49 cartas + 10 poeira evolui (poeira so completa)")
	evo_save = {"hero_copies": {"hero_biruso": 80},
		"hero_evolution": {}, "evolution_dust": 500}
	res = GameData.apply_evolution(evo_save, "hero_biruso", 20)
	check(bool(res["ok"]) and int(res["dust_spent"]) == 0
		and int(evo_save["hero_copies"]["hero_biruso"]) == 30
		and int(evo_save["evolution_dust"]) == 500,
		"com cartas de sobra a poeira nao e tocada")
	evo_save = {"hero_copies": {}, "hero_evolution": {},
		"evolution_dust": 499}
	res = GameData.apply_evolution(evo_save, "hero_biruso", 20)
	check(not bool(res["ok"]) and int(evo_save["evolution_dust"]) == 499,
		"poeira insuficiente recusa sem consumir nada")
	evo_save = {"hero_copies": {}, "hero_evolution": {},
		"evolution_dust": 500}
	res = GameData.apply_evolution(evo_save, "hero_biruso", 20)
	check(bool(res["ok"]) and int(evo_save["evolution_dust"]) == 0,
		"500 poeira = 50 coringa evolui sem duplicata do heroi")
	# Poeira saneia no save (tipo errado/negativo nao aborta).
	var save2: RefCounted = SaveData.new()
	check(save2.from_dict({"version": 4, "evolution_dust": -50})
		and int(save2.data["evolution_dust"]) == 0,
		"poeira negativa saneia p/ 0")
	check(save2.from_dict({"version": 4, "evolution_dust": "muita"})
		and int(save2.data["evolution_dust"]) == 0,
		"poeira tipo errado saneia p/ 0")
	# Parede cap5 suavizada sem inflar poder do jogador.
	check(float(GameData.chapter_node("cap5_boss")["mult"]) <= 1.47
		and float(GameData.chapter_node("cap5_3")["mult"]) < 2.45
		and float(GameData.chapter_node("cap5_1")["mult"]) < 2.35,
		"cap5: mults abaixo dos da parede (chefao/fases 1 e 3)")
	return true
