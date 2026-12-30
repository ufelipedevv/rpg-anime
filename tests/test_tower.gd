extends SceneTree
## Testes headless da TORRE INFINITA (v1.6, frente A: nucleo/dados).
## Prova com numero: andares geram sem fim (1..500+), dificuldade sobe em
## todo andar e nao trava no cap de nivel, recompensa escala, marco paga
## uma vez so e save antigo sem os campos novos carrega com padrao.
## Rodar: godot --headless --path . --script res://tests/test_tower.gd

const GameData = preload("res://src/data/game_data.gd")
const BattleCore = preload("res://src/core/battle_core.gd")
const SaveData = preload("res://src/core/save_data.gd")

var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	var tests: Array = [
		"test_floors_generate_forever",
		"test_difficulty_monotonic_no_cap",
		"test_elite_boss_milestone_cadence",
		"test_rewards_scale",
		"test_milestone_paid_once",
		"test_old_save_loads_with_defaults",
		"test_elite_reaches_battle_core",
	]
	for test_name in tests:
		if call(String(test_name)) != true:
			failed += 1
			push_error("FAIL %s: nao terminou (erro de runtime?)" % String(test_name))
	print("TORRE INFINITA: %d passaram, %d falharam" % [passed, failed])
	quit(1 if failed > 0 else 0)


func check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
		print("  ok - ", label)
	else:
		failed += 1
		push_error("FAIL - " + label)
		print("  FALHOU - ", label)


func test_floors_generate_forever() -> bool:
	for f in [1, 9, 10, 50, 100, 500, 1000]:
		var info: Dictionary = GameData.tower_floor(f)
		check(int(info["floor"]) == f, "andar %d gera" % f)
		check((info["enemies"] as Array).size() == 3,
			"andar %d tem 3 inimigos" % f)
		for enemy_id in info["enemies"]:
			check(GameData.HEROES.has(String(enemy_id)),
				"andar %d inimigo %s existe" % [f, String(enemy_id)])
		check((info["enemy_mults"] as Array).size() == 3,
			"andar %d tem mult por inimigo" % f)
		check(bool(info["boss"]) == (f % 10 == 0),
			"andar %d chefao=%s" % [f, str(info["boss"])])
		check(String(info["difficulty_name"]) != "",
			"andar %d tem faixa nomeada (%s)" % [f, String(info["difficulty_name"])])
	# Curva Rodada 5 (ALTO da Rodada 4: meio da Torre abaixo das
	# metas): inclinacao maior ate o 80, achatada no topo 80-110.
	check(absf(float(GameData.tower_floor(1)["mult"]) - 0.82) < 0.0001,
		"andar 1 mult 0,82 (igual v1.5)")
	check(absf(float(GameData.tower_floor(10)["mult"]) - 1.065) < 0.0001,
		"andar 10 mult 1,065 (curva Rodada 5: 0,025/andar + 0,02/chefao)")
	check(absf(float(GameData.tower_floor(20)["mult"]) - 1.335) < 0.0001,
		"andar 20 mult 1,335 (curva Rodada 5, sem serrote)")
	print("  mult: andar 1 x%.3f | 10 x%.3f | 50 x%.3f | 100 x%.3f | 500 x%.3f" % [
		float(GameData.tower_floor(1)["mult"]),
		float(GameData.tower_floor(10)["mult"]),
		float(GameData.tower_floor(50)["mult"]),
		float(GameData.tower_floor(100)["mult"]),
		float(GameData.tower_floor(500)["mult"])])
	return true


func test_difficulty_monotonic_no_cap() -> bool:
	# Mult e power_index sobem em TODO andar, inclusive depois do chefao
	# (o passo do chefao e permanente) e depois do cap de nivel.
	var prev_mult: float = 0.0
	var prev_power: float = 0.0
	var monotonic: bool = true
	for f in range(1, 601):
		var info: Dictionary = GameData.tower_floor(f)
		if float(info["mult"]) <= prev_mult \
				or float(info["power_index"]) <= prev_power:
			monotonic = false
			print("  quebra de monotonicidade no andar %d" % f)
			break
		prev_mult = float(info["mult"])
		prev_power = float(info["power_index"])
	check(monotonic, "mult e power_index sobem em todo andar 1..600")
	check(int(GameData.tower_floor(500)["level"]) == GameData.MAX_LEVEL,
		"nivel do inimigo trava no cap (%d)" % GameData.MAX_LEVEL)
	check(bool(GameData.tower_floor(500)["level_capped"]),
		"andar 500 marca level_capped")
	# Rodada 5: topo achatado de proposito (penhasco pos-100); a
	# rampa segue sem teto, so mais suave no endgame.
	check(float(GameData.tower_floor(500)["mult"])
			> float(GameData.tower_floor(100)["mult"]) * 1.8,
		"mult continua escalando muito alem do cap (500 >> 100)")
	check(int(GameData.tower_floor(500)["difficulty_tier"])
			> int(GameData.tower_floor(100)["difficulty_tier"]),
		"faixa de dificuldade tambem nao tem teto")
	return true


func test_elite_boss_milestone_cadence() -> bool:
	check(bool(GameData.tower_floor(5)["elite"]), "andar 5 e mini-elite")
	check(bool(GameData.tower_floor(15)["elite"]), "andar 15 e mini-elite")
	check(not bool(GameData.tower_floor(10)["elite"]),
		"andar 10 e chefao, nao mini-elite")
	check(bool(GameData.tower_floor(10)["milestone"]), "andar 10 e marco")
	check(bool(GameData.tower_floor(25)["milestone"]), "andar 25 e marco")
	check(bool(GameData.tower_floor(50)["milestone"]), "andar 50 e marco")
	check(bool(GameData.tower_floor(100)["milestone"]), "andar 100 e marco")
	check(not bool(GameData.tower_floor(20)["milestone"]),
		"andar 20 e chefao comum, sem marco")
	check(String(GameData.tower_floor(25)["kind"]) == "milestone_elite",
		"andar 25 = elite de marco")
	check(String(GameData.tower_floor(50)["kind"]) == "milestone_boss",
		"andar 50 = chefao de marco")
	# Elite e mais forte que o andar; chefao de marco tambem.
	var elite_info: Dictionary = GameData.tower_floor(15)
	check(float(elite_info["enemy_mults"][0]) > float(elite_info["mult"]),
		"elite do andar 15 tem mult individual maior (x%.2f > x%.2f)" % [
			float(elite_info["enemy_mults"][0]), float(elite_info["mult"])])
	check(bool(elite_info["enemy_elites"][0]), "elite marcado p/ UI")
	var marco_info: Dictionary = GameData.tower_floor(50)
	# Forca efetiva = mult individual x poder bruto do chefão do arco
	# (vilão novo mais forte entra com mult compensado, catalogo).
	var marco_power: float = float(marco_info["enemy_mults"][0]) \
		* GameData.power_of(String(marco_info["enemies"][0]))
	check(bool(marco_info["enemy_elites"][0])
		and marco_power > float(marco_info["mult"]) * 900.0,
		"chefao de marco do andar 50 e mais forte que o andar")
	# Proximos marcos/chefao para a UI mostrar a subida.
	check(int(GameData.tower_floor(1)["next_milestone"]) == 10,
		"do andar 1, proximo marco e o 10")
	check(int(GameData.tower_floor(11)["next_milestone"]) == 25,
		"do andar 11, proximo marco e o 25")
	check(int(GameData.tower_floor(26)["next_milestone"]) == 50,
		"do andar 26, proximo marco e o 50")
	check(int(GameData.tower_floor(11)["next_boss_floor"]) == 20,
		"do andar 11, proximo chefao e o 20")
	# Composicao endurece com a altura (rotacoes 30+/60+).
	check(GameData.tower_floor(60)["enemies"] != GameData.tower_floor(1)["enemies"],
		"composicao do andar 60 difere da base")
	return true


func test_rewards_scale() -> bool:
	# Base de cristais e XP sobem com o andar (comparando o mesmo tipo:
	# normal com normal, chefao com chefao, marco com marco).
	var prev_normal: int = 0
	var prev_xp: int = 0
	var monotonic: bool = true
	for f in range(1, 301):
		var rewards: Dictionary = GameData.tower_rewards(f)
		if int(rewards["xp"]) <= prev_xp:
			monotonic = false
			break
		prev_xp = int(rewards["xp"])
		if not GameData.tower_is_boss(f):
			# Base sobe sempre; elite/chefao/marco sao picos por cima
			# dela (o "um monte" daquele andar), nao a tendencia.
			if int(rewards["crystals_base"]) <= prev_normal:
				monotonic = false
				break
			prev_normal = int(rewards["crystals_base"])
	check(monotonic, "XP sobe em todo andar e base de cristais idem (1..300)")
	check(int(GameData.tower_rewards(100)["crystals_base"])
			> int(GameData.tower_rewards(50)["crystals_base"]),
		"chefao do 100 paga mais que o do 50")
	check(GameData.tower_milestone_bonus(100)
			> GameData.tower_milestone_bonus(50),
		"bonus de marco cresce (100 > 50)")
	check(int(GameData.tower_rewards(10)["crystals_first_clear"])
			> int(GameData.tower_rewards(10)["crystals_repeat"]),
		"primeira vez paga mais que repeticao")
	check(int(GameData.tower_rewards(50)["fragments_per_hero"]) > 0,
		"marco paga fragmentos por heroi da equipe")
	check(int(GameData.tower_rewards(3)["fragments_per_hero"]) == 0,
		"andar comum nao paga fragmento (elite/chefao/marco pagam)")
	print("  cristais 1a vez: andar 1 = %d | 10 = %d | 25 = %d | 50 = %d | 100 = %d" % [
		int(GameData.tower_rewards(1)["crystals_first_clear"]),
		int(GameData.tower_rewards(10)["crystals_first_clear"]),
		int(GameData.tower_rewards(25)["crystals_first_clear"]),
		int(GameData.tower_rewards(50)["crystals_first_clear"]),
		int(GameData.tower_rewards(100)["crystals_first_clear"])])
	return true


func test_milestone_paid_once() -> bool:
	# Primeira vez no marco 10: bonus entra e pede marcacao.
	var first: Dictionary = GameData.tower_reward(10, 9, {})
	check(bool(first["first_clear"]), "andar 10 acima do recorde e 1a vez")
	check(int(first["milestone_bonus"]) == GameData.tower_milestone_bonus(10),
		"marco 10 paga o bonus na 1a vez (%d cristais)" % int(first["milestone_bonus"]))
	check(int(first["milestone_to_claim"]) == 10,
		"recompensa pede marcar o marco 10 no save")
	check(int(first["crystals"])
			== int(GameData.tower_rewards(10)["crystals_first_clear"]),
		"total da 1a vez bate com a tabela de recompensas")
	# Ja marcado: nunca paga de novo, nem forcando "primeira vez".
	var again: Dictionary = GameData.tower_reward(10, 9, {"10": true})
	check(int(again["milestone_bonus"]) == 0,
		"marco ja marcado nao paga de novo")
	check(int(again["milestone_to_claim"]) == 0,
		"marco ja marcado nao pede marcacao")
	# Repeticao (andar ja vencido): sem primeira vez, marco nem fragmento.
	var repeat_reward: Dictionary = GameData.tower_reward(10, 10, {})
	check(not bool(repeat_reward["first_clear"]),
		"andar no recorde e repeticao")
	check(int(repeat_reward["first_bonus"]) == 0
			and int(repeat_reward["milestone_bonus"]) == 0
			and int(repeat_reward["fragments_per_hero"]) == 0,
		"repeticao nao paga primeira vez/marco/fragmento")
	check(int(repeat_reward["crystals"])
			== int(GameData.tower_rewards(10)["crystals_repeat"]),
		"repeticao paga so a base")
	# Retroativo: recorde 60 sem nenhum marco marcado = 10, 25, 50 a pagar.
	var unclaimed: Array = GameData.tower_unclaimed_milestones(60, {})
	check(unclaimed.size() == 3, "retroativo lista 3 marcos (10/25/50)")
	var total: int = 0
	for entry in unclaimed:
		total += int(entry["crystals"])
	check(total == 80 + 200 + 400,
		"retroativo soma 680 cristais (80+200+400, Rodada 2)")
	check(GameData.tower_unclaimed_milestones(60,
		{"10": true, "25": true, "50": true}).is_empty(),
		"marcos marcados nao voltam no retroativo")
	return true


func test_old_save_loads_with_defaults() -> bool:
	# Save v3 (v1.5) sem tower_milestones: carrega, ganha {} e nada se perde.
	var old: Dictionary = {
		"version": 3, "chosen_hero_id": "hero_gokun",
		"roster": ["hero_gokun", "hero_naruko"], "team": ["hero_gokun"],
		"fragments": {"hero_gokun": 12}, "crystals": 777,
		"pity": {"pity_raro": 3}, "wins": 20, "losses": 2,
		"cleared_nodes": {"cap1_boss": true},
		"tower_best": 14, "tower_floor": 15,
		"hero_xp": {"hero_gokun": 900}, "tutorial_done": true,
	}
	var save: RefCounted = SaveData.new()
	check(save.from_dict(old), "save v3 (sem campos novos) carrega")
	check(int(save.data["version"]) == SaveData.CURRENT_VERSION,
		"save migra para a versao atual")
	check((save.data["tower_milestones"] as Dictionary).is_empty(),
		"tower_milestones nasce vazio no save antigo")
	check(int(save.data["tower_best"]) == 14
			and int(save.data["tower_floor"]) == 15,
		"recorde e andar da Torre preservados")
	check(int(save.data["crystals"]) == 777, "cristais preservados")
	# E o retroativo enxerga o marco 10 ja passado por esse jogador.
	var unclaimed: Array = GameData.tower_unclaimed_milestones(
		int(save.data["tower_best"]), save.data["tower_milestones"])
	check(unclaimed.size() == 1 and int(unclaimed[0]["floor"]) == 10,
		"jogador antigo tem o marco 10 a receber (retroativo)")
	# Roundtrip JSON com marco marcado preserva a marcacao.
	save.data["tower_milestones"] = {"10": true, "25": true}
	var parsed: Variant = JSON.parse_string(JSON.stringify(save.to_dict()))
	var restored: RefCounted = SaveData.new()
	check(restored.from_dict(parsed), "save novo faz roundtrip JSON")
	check(bool(restored.data["tower_milestones"].get("10", false))
			and bool(restored.data["tower_milestones"].get("25", false)),
		"marcos marcados sobrevivem ao roundtrip")
	return true


func test_elite_reaches_battle_core() -> bool:
	# O elite da Torre entra na batalha de verdade: slot 0 mais forte e
	# marcado, item_bonus vira estoque extra, e tudo serializa.
	var info: Dictionary = GameData.tower_floor(15)
	var battle: RefCounted = BattleCore.new()
	battle.setup(["hero_gokun", "hero_naruko", "hero_ichiro"],
		(info["enemies"] as Array).duplicate(), 4242,
		{"enemy_mult": float(info["mult"]),
			"enemy_mults": info["enemy_mults"],
			"enemy_elites": info["enemy_elites"],
			"enemy_level": int(info["level"]),
			"item_bonus": info["item_bonus"]})
	var elite: Dictionary = {}
	var normal: Dictionary = {}
	for c in battle.combatants:
		if String(c["team"]) == "enemy" and int(c["slot"]) == 0:
			elite = c
		if String(c["team"]) == "enemy" and int(c["slot"]) == 1:
			normal = c
	check(bool(elite.get("elite", false)), "elite marcado no combatente")
	check(not bool(normal.get("elite", true)), "capanga nao e elite")
	# Mesmo andar sem enemy_mults: o slot 0 teria menos HP (elite morde).
	var plain: RefCounted = BattleCore.new()
	plain.setup(["hero_gokun", "hero_naruko", "hero_ichiro"],
		(info["enemies"] as Array).duplicate(), 4242,
		{"enemy_mult": float(info["mult"]),
			"enemy_level": int(info["level"])})
	var plain_elite_hp: int = 0
	for c in plain.combatants:
		if String(c["team"]) == "enemy" and int(c["slot"]) == 0:
			plain_elite_hp = int(c["max_hp"])
	check(int(elite["max_hp"]) > plain_elite_hp,
		"elite tem mais HP que o mesmo inimigo sem mult individual (%d > %d)" % [
			int(elite["max_hp"]), plain_elite_hp])
	check(int(battle.items["item_cura"])
			== int(GameData.ITEMS["item_cura"]["stock"]) + 1,
		"item_bonus do elite vira +1 pocao de cura na batalha")
	# Serializacao preserva mults individuais e a marca de elite.
	var restored: RefCounted = BattleCore.new()
	check(restored.from_dict(battle.to_dict()), "batalha da Torre serializa")
	var restored_elite: bool = false
	for c in restored.combatants:
		if String(c["team"]) == "enemy" and int(c["slot"]) == 0:
			restored_elite = bool(c.get("elite", false))
	check(restored_elite, "marca de elite sobrevive a serializacao")
	check((restored.enemy_mults as Array).size() == 3,
		"enemy_mults sobrevivem a serializacao")
	return true
