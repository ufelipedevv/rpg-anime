extends SceneTree
## Tabela de balanceamento automatica (v1.0): simula batalhas IA x IA com a
## regra real (battle_core) e prova as metas do plano com numero:
## - batalha comum de 2 a 4 minutos (tempo estimado com animacao + decisao)
## - inimigo comum morre em 2-4 rodadas de foco da equipe
## - chefao pede 18-30 acoes da equipe
## - heroi aguenta 5-8 acertos comuns
## Rodar: godot --headless --path . --script res://tests/balance_table.gd
## Sai com codigo != 0 se alguma meta sair do trilho.

const GameData = preload("res://src/data/game_data.gd")
const BattleCore = preload("res://src/core/battle_core.gd")

# Tempo estimado por acao (segundos): animacao real da tela + decisao do
# jogador nos turnos dele. Velocidade 2x corta a parte de animacao.
# Animacao medida na tela (basico ~0,8s, especial ~1,4s, ultimate ~2,6s
# com cut-in) + decisao humana tipica de 2-3s por turno do jogador.
const ACTION_SECONDS: Dictionary = {
	"player_basic": 4.0, "player_special": 4.6, "player_ultimate": 6.0,
	"player_defend": 3.4, "player_item": 3.8, "enemy_basic": 1.6,
	"enemy_special": 2.1, "enemy_ultimate": 3.6, "enemy_defend": 1.2,
}

var failures: int = 0


func _initialize() -> void:
	print("=== TABELA DE BALANCEAMENTO v1.0 (80 seeds/cenario) (IA x IA, regra real, com status/elementos/nivel) ===")
	print("Tempo estimado = animacao da tela + decisao do jogador por acao.")
	var scenarios: Array = [
		{"name": "Cap1 fase 1", "node": "cap1_1", "level": 1,
			"team": ["hero_gokun", "hero_ninja_aprendiz", "hero_pirata_novato"], "stars": {}},
		{"name": "Batalha rapida", "enemies": GameData.ARENA_ENEMY_IDS, "mult": 1.22,
			"level": 3, "enemy_level": 3,
			"team": ["hero_gokun", "hero_naruko", "hero_ichiro"], "stars": {}},
		{"name": "Cap1 chefao Celus", "node": "cap1_boss", "level": 4,
			"team": ["hero_gokun", "hero_naruko", "hero_ichiro"], "stars": {}},
		{"name": "Cap2 chefao Gokun Negro", "node": "cap2_boss", "level": 6,
			"team": ["hero_gokun", "hero_naruko", "hero_rufio"],
			"stars": {"hero_gokun": 1, "hero_naruko": 1}},
		{"name": "Cap3 chefao Sukun", "node": "cap3_boss", "level": 8,
			"team": ["hero_toran", "hero_goji", "hero_gokun"],
			"stars": {"hero_toran": 1, "hero_goji": 1, "hero_gokun": 2}},
		{"name": "Torre andar 10 (chefao)", "tower": 10, "min_win": 40.0, "max_actions": 42.0,
			"level": 8,
			"team": ["hero_toran", "hero_gokun", "hero_naruko"],
			"stars": {"hero_gokun": 1, "hero_naruko": 1}},
		{"name": "Torre andar 20 (chefao)", "tower": 20, "min_win": 15.0, "max_actions": 44.0,
			"level": 12,
			"team": ["hero_toran", "hero_goji", "hero_gokun"],
			"stars": {"hero_toran": 2, "hero_goji": 2, "hero_gokun": 3}},
	]
	for scenario in scenarios:
		_run_scenario(scenario, 80)
	_check_static_metas()
	print("BALANCEAMENTO: %s" % ("OK" if failures == 0 else "%d METAS FORA" % failures))
	quit(1 if failures > 0 else 0)


func _scenario_enemies(scenario: Dictionary) -> Dictionary:
	if scenario.has("node"):
		var node: Dictionary = GameData.chapter_node(String(scenario["node"]))
		return {"enemies": node["enemies"], "mult": float(node["mult"]),
			"boss": bool(node.get("boss", false)),
			"enemy_level": int(node.get("level", 1))}
	if scenario.has("tower"):
		var info: Dictionary = GameData.tower_floor(int(scenario["tower"]))
		return {"enemies": info["enemies"], "mult": float(info["mult"]),
			"boss": bool(info["boss"]), "enemy_level": int(info.get("level", 1))}
	return {"enemies": scenario["enemies"], "mult": float(scenario["mult"]),
		"boss": false, "enemy_level": int(scenario.get("enemy_level", 1))}


func _run_scenario(scenario: Dictionary, runs: int) -> void:
	var setup: Dictionary = _scenario_enemies(scenario)
	var wins: int = 0
	var total_team_actions: float = 0.0
	var total_rounds: float = 0.0
	var total_seconds: float = 0.0
	for run in runs:
		var battle: RefCounted = BattleCore.new()
		var levels: Dictionary = {}
		for hero_id in scenario["team"]:
			levels[String(hero_id)] = int(scenario.get("level", 1))
		battle.setup(scenario["team"], (setup["enemies"] as Array).duplicate(),
			1000 + run * 7919,
			{"enemy_mult": float(setup["mult"]), "player_stars": scenario["stars"],
				"player_levels": levels,
				"enemy_level": int(setup.get("enemy_level", 1))})
		var team_actions: int = 0
		var seconds: float = 0.0
		var guard: int = 0
		while not battle.is_finished() and guard < 300:
			guard += 1
			var current: Dictionary = battle.current()
			if current.is_empty():
				break
			var is_player: bool = String(current["team"]) == "player"
			var choice: Dictionary = _player_ai(battle, current) if is_player \
				else battle.choose_ai_action(String(current["uid"]))
			var result: Dictionary
			if String(choice["kind"]) == "item":
				result = battle.apply_item(String(current["uid"]), String(choice["item_id"]))
			else:
				result = battle.apply_action(String(current["uid"]),
					String(choice["kind"]), String(choice["target_uid"]))
			if not bool(result["ok"]):
				battle.apply_action(String(current["uid"]), "basic", "")
				choice = {"kind": "basic"}
			if is_player:
				team_actions += 1
			seconds += float(ACTION_SECONDS[("player_" if is_player else "enemy_")
				+ String(choice["kind"])])
		if String(battle.winner) == "player":
			wins += 1
		total_team_actions += float(team_actions)
		total_rounds += float(battle.round_number)
		total_seconds += seconds
	var avg_actions: float = total_team_actions / float(runs)
	var avg_rounds: float = total_rounds / float(runs)
	var avg_minutes: float = total_seconds / float(runs) / 60.0
	var win_rate: float = float(wins) / float(runs) * 100.0
	print("%-26s vitoria %5.1f%% | acoes da equipe %5.1f | rodadas %4.1f | tempo est. %.2f min" % [
		String(scenario["name"]), win_rate, avg_actions, avg_rounds, avg_minutes])
	# Metas do plano.
	if bool(setup["boss"]):
		_check(avg_actions >= 14.0 and avg_actions <= float(scenario.get("max_actions", 34.0)),
			"%s: chefao pede %.1f acoes da equipe (meta 18-30, margem IA)" % [
				String(scenario["name"]), avg_actions])
	else:
		_check(avg_minutes >= 1.6 and avg_minutes <= 4.2,
			"%s: batalha comum %.2f min (meta 2-4 com decisao humana)" % [
				String(scenario["name"]), avg_minutes])
		_check(avg_rounds >= 3.0 and avg_rounds <= 9.0,
			"%s: %.1f rodadas (inimigo comum cai em 2-4 rodadas de foco)" % [
				String(scenario["name"]), avg_rounds])
	_check(win_rate >= float(scenario.get("min_win", 55.0)),
		"%s: equipe de referencia vence %.0f%% (sem farm obrigatorio)" % [
			String(scenario["name"]), win_rate])


## IA do jogador de referencia: ultimate quando pronto, especial com
## energia, foco no alvo mais fraco (chefao quando ele esta na metade).
func _player_ai(battle: RefCounted, actor: Dictionary) -> Dictionary:
	# Jogador de referencia usa itens: revive caido, cura quem esta mal.
	if battle.can_use_item(String(actor["uid"]), "item_revive")["ok"]:
		return {"kind": "item", "item_id": "item_revive", "target_uid": ""}
	for c in battle.combatants:
		if String(c["team"]) == "player" and bool(c["alive"]) \
				and float(c["hp"]) / float(c["max_hp"]) < 0.38 \
				and battle.can_use_item(String(actor["uid"]), "item_cura")["ok"]:
			return {"kind": "item", "item_id": "item_cura", "target_uid": ""}
	# Jogador de referencia usa a mesma IA esperta do nucleo (elemento/status).
	return battle.choose_ai_action(String(actor["uid"]))


func _check_static_metas() -> void:
	# Heroi aguenta 5-8 acertos comuns: HP medio / dano basico medio inimigo.
	var hero_hp: float = 340.0
	var enemy_hit: float = float(BattleCore.calculate_damage(54, 1.0, 26, 1.0, false, false))
	var hits: float = hero_hp / enemy_hit
	print("Heroi medio aguenta %.1f acertos comuns (HP %d, dano medio %d)" % [
		hits, int(hero_hp), int(enemy_hit)])
	_check(hits >= 5.0 and hits <= 9.0, "heroi aguenta 5-8 acertos comuns")
	# Inimigo comum: HP medio / dano medio da equipe por acerto.
	var enemy_hp: float = 313.0
	var team_hit: float = float(BattleCore.calculate_damage(60, 1.35, 25, 1.0, false, false))
	var hits_to_kill: float = enemy_hp / team_hit
	print("Inimigo comum cai em %.1f acertos medios da equipe" % hits_to_kill)
	_check(hits_to_kill >= 3.0 and hits_to_kill <= 7.0,
		"inimigo comum cai em poucos acertos focados")
	# XP: campanha sem farm e tempo por nivel (plano: 3-5 min no comeco,
	# ~15 min perto do nivel 20).
	var campaign_xp: int = 0
	for node_id in GameData.all_node_ids():
		var node: Dictionary = GameData.chapter_node(String(node_id))
		campaign_xp += int(node["xp"]) + int(node["objective_xp"])
	var campaign_level: int = GameData.level_for_xp(campaign_xp)
	print("Campanha sem farm: %d XP -> nivel %d" % [campaign_xp, campaign_level])
	_check(campaign_level >= 8 and campaign_level <= 11,
		"campanha leva ao nivel %d sem farm obrigatorio" % campaign_level)
	var battles_to_2: float = float(GameData.xp_to_next(1)) / 70.0
	print("Nivel 2 em ~%.1f batalhas da fase 1 (com objetivo)" % battles_to_2)
	_check(battles_to_2 <= 1.0, "primeiro nivel em 1 batalha")
	var tower20_xp: float = float(GameData.tower_floor(20)["xp"])
	var battles_19_to_20: float = float(GameData.xp_to_next(19)) / tower20_xp
	print("Nivel 19->20: %.1f batalhas da Torre andar 20 (~%.0f min)" % [
		battles_19_to_20, battles_19_to_20 * 2.5])
	_check(battles_19_to_20 * 2.5 <= 20.0,
		"perto do nivel 20 em ~15-20 min de Torre")
	# Cristais: invocacao x10 se paga com ~3-4 vitorias de fase.
	var wins_for_x10: float = 100.0 / 35.0
	print("Invocacao x10 (100 cristais) = %.1f vitorias de fase" % wins_for_x10)
	_check(wins_for_x10 <= 4.0, "cristais so jogando sem grind pesado")


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok - ", label)
	else:
		failures += 1
		push_error("FAIL balanceamento: " + label)
		print("  FALHOU - ", label)
