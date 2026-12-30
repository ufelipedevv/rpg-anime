extends SceneTree
## Tabela de balanceamento v1.9: simula IA x IA com a regra real
## (battle_core + sinergia/relíquias/eventos como a UI deve passar) e
## prova as metas com número. Relatório: v1.9/BALANCEAMENTO.md.
## Rodar: godot --headless --path . --script res://tests/balance_table.gd

const GameData = preload("res://src/data/game_data.gd")
const BattleCore = preload("res://src/core/battle_core.gd")
const SummonCore = preload("res://src/core/summon_core.gd")
const SaveData = preload("res://src/core/save_data.gd")

const ACTION_SECONDS: Dictionary = {
	"player_basic": 4.0, "player_special": 4.6, "player_ultimate": 6.0,
	"player_defend": 3.4, "player_item": 3.8, "enemy_basic": 1.6,
	"enemy_special": 2.1, "enemy_ultimate": 3.6, "enemy_defend": 1.2,
}

var failures: int = 0


func _initialize() -> void:
	print("=== BALANCEAMENTO v1.9 (60 seeds/cenário, IA x IA, regra real) ===")
	_chapters()
	_all_chapter_nodes()
	_tower()
	_tower_fixed_curve()
	_rarity_and_starters()
	_expansion_checks()
	_economy_checks()
	print("BALANCEAMENTO: %s" % ("OK" if failures == 0 else "%d METAS FORA" % failures))
	quit(1 if failures > 0 else 0)


func _levels(team: Array, level: int) -> Dictionary:
	var d: Dictionary = {}
	for h in team:
		d[String(h)] = level
	return d


func _run(label: String, team: Array, enemies: Array, opts: Dictionary,
		runs: int = 60) -> Dictionary:
	opts["synergy"] = true
	var wins: int = 0
	var rounds: float = 0.0
	var pactions: float = 0.0
	var ult: float = 0.0
	var duo: float = 0.0
	var hp_left: float = 0.0
	var seconds: float = 0.0
	for r in runs:
		var b: RefCounted = BattleCore.new()
		b.setup(team, enemies.duplicate(), 4242 + r * 7919, opts)
		var guard: int = 0
		while not b.is_finished() and guard < 400:
			guard += 1
			var cur: Dictionary = b.current()
			if cur.is_empty():
				break
			var is_player: bool = String(cur["team"]) == "player"
			var choice: Dictionary
			if is_player and b.can_use_item(String(cur["uid"]), "item_revive")["ok"]:
				choice = {"kind": "item", "item_id": "item_revive", "target_uid": ""}
			else:
				var heal: bool = false
				if is_player:
					for c in b.combatants:
						if String(c["team"]) == "player" and bool(c["alive"]) \
								and float(c["hp"]) / float(c["max_hp"]) < 0.38 \
								and b.can_use_item(String(cur["uid"]), "item_cura")["ok"]:
							heal = true
				choice = {"kind": "item", "item_id": "item_cura", "target_uid": ""} \
					if heal else b.choose_ai_action(String(cur["uid"]))
			var result: Dictionary
			if String(choice["kind"]) == "item":
				result = b.apply_item(String(cur["uid"]), String(choice["item_id"]))
			else:
				result = b.apply_action(String(cur["uid"]), String(choice["kind"]),
					String(choice["target_uid"]))
			if not bool(result["ok"]):
				b.apply_action(String(cur["uid"]), "basic", "")
				choice = {"kind": "basic"}
			if is_player:
				pactions += 1.0
				if String(choice["kind"]) == "ultimate":
					ult += 1.0
			for ev in result["events"]:
				if String(ev.get("type", "")) == "duo":
					duo += 1.0
			seconds += float(ACTION_SECONDS[("player_" if is_player else "enemy_")
				+ String(choice["kind"])])
		if String(b.winner) == "player":
			wins += 1
		rounds += float(b.round_number)
		var hp: float = 0.0
		var max_hp: float = 0.0
		for c in b.combatants:
			if String(c["team"]) == "player":
				hp += float(maxi(0, int(c["hp"])))
				max_hp += float(c["max_hp"])
		hp_left += hp / maxf(1.0, max_hp)
	var out: Dictionary = {
		"win": 100.0 * float(wins) / float(runs), "rounds": rounds / runs,
		"pactions": pactions / runs, "ult": ult / runs, "duo": duo / runs,
		"hp": hp_left / runs, "minutes": seconds / runs / 60.0}
	print("%-30s vitória %5.1f%% rod %4.1f ações %5.1f HPsobra %3.0f%% ult %.1f duo %.1f %.2fmin" % [
		label, out["win"], out["rounds"], out["pactions"], out["hp"] * 100.0,
		out["ult"], out["duo"], out["minutes"]])
	return out


func _chapters() -> void:
	print("-- Capítulos (equipe plausível de progressão) --")
	var prog: Array = [
		["cap1_1", ["hero_gokun", "hero_ninja_aprendiz", "hero_pirata_novato"], 1, {}, {}],
		["cap1_2", ["hero_gokun", "hero_ninja_aprendiz", "hero_pirata_novato"], 2, {}, {}],
		["cap1_3", ["hero_gokun", "hero_naruko", "hero_pirata_novato"], 3, {}, {}],
		["cap1_boss", ["hero_gokun", "hero_naruko", "hero_ichiro"], 4, {}, {}],
		["cap2_1", ["hero_gokun", "hero_naruko", "hero_zoron"], 5, {"hero_gokun": 1},
			{"hero_gokun": "relic_pedra"}],
		["cap2_2", ["hero_gokun", "hero_naruko", "hero_zoron"], 6, {"hero_gokun": 1},
			{"hero_gokun": "relic_pedra"}],
		["cap2_3", ["hero_rufio", "hero_naruko", "hero_gokun"], 6,
			{"hero_gokun": 1, "hero_naruko": 1}, {"hero_gokun": "relic_pedra"}],
		["cap2_boss", ["hero_rufio", "hero_naruko", "hero_gokun"], 7,
			{"hero_gokun": 1, "hero_naruko": 1}, {"hero_gokun": "relic_pedra"}],
		["cap3_1", ["hero_toran", "hero_rufio", "hero_gokun"], 7,
			{"hero_gokun": 2, "hero_rufio": 1},
			{"hero_gokun": "relic_pedra", "hero_toran": "relic_vento"}],
		["cap3_2", ["hero_toran", "hero_goji", "hero_gokun"], 8, {"hero_gokun": 2},
			{"hero_gokun": "relic_pedra", "hero_toran": "relic_vento"}],
		["cap3_3", ["hero_toran", "hero_goji", "hero_gokun"], 8,
			{"hero_gokun": 2, "hero_toran": 1},
			{"hero_gokun": "relic_pedra", "hero_toran": "relic_vento"}],
		["cap3_boss", ["hero_toran", "hero_goji", "hero_gokun"], 9,
			{"hero_gokun": 2, "hero_toran": 1, "hero_goji": 1},
			{"hero_gokun": "relic_pedra", "hero_toran": "relic_vento"}],
		# Capitulos 4-9 por anime (catalogo aprovado): elite + chefão
		# de cada arco com equipe plausivel da progressao.
		["cap4_2", ["hero_toran", "hero_goji", "hero_gokun"], 11,
			{"hero_gokun": 2, "hero_toran": 2}, {"hero_gokun": "relic_pedra"}],
		["cap4_boss", ["hero_toran", "hero_goji", "hero_gokun"], 12,
			{"hero_gokun": 2, "hero_toran": 2, "hero_goji": 2},
			{"hero_gokun": "relic_pedra", "hero_toran": "relic_vento"}],
		["cap5_boss", ["hero_escanoro", "hero_renjiro", "hero_acer"], 14,
			{"hero_escanoro": 2, "hero_renjiro": 3, "hero_acer": 3},
			{"hero_escanoro": "relic_amuleto"}],
		["cap6_boss", ["hero_ichiro", "hero_gokun", "hero_toran"], 15,
			{"hero_ichiro": 3, "hero_gokun": 3}, {"hero_gokun": "relic_pedra"}],
		["cap7_boss", ["hero_meliodo", "hero_escanoro", "hero_gokun"], 17,
			{"hero_meliodo": 3, "hero_escanoro": 3}, {"hero_gokun": "relic_pedra"}],
		["cap8_boss", ["hero_gokun_is", "hero_toran", "hero_goji"], 18,
			{"hero_gokun_is": 3, "hero_toran": 3}, {"hero_gokun_is": "relic_furia"}],
		["cap9_boss", ["hero_gokun_is", "hero_escanoro", "hero_saito"], 20,
			{"hero_gokun_is": 5, "hero_escanoro": 5, "hero_saito": 5},
			{"hero_gokun_is": "relic_furia", "hero_escanoro": "relic_amuleto"}],
	]
	for p in prog:
		var node: Dictionary = GameData.chapter_node(String(p[0]))
		var out: Dictionary = _run("%s %s" % [p[0], node["name"]], p[1],
			node["enemies"], {"enemy_mult": float(node["mult"]),
			"enemy_mults": node.get("enemy_mults", []),
			"enemy_elites": node.get("enemy_elites", []),
			"enemy_level": int(node["level"]),
			"player_levels": _levels(p[1], int(p[2])), "player_stars": p[3],
			"player_relics": p[4]})
		var is_boss: bool = bool(node.get("boss", false))
		_check(out["win"] >= (70.0 if is_boss else 80.0),
			"%s vitória %.0f%% sem farm obrigatório" % [p[0], out["win"]])
		# Rodada 5 (ALTO da Rodada 4): piso sem teto deixou a
		# dificuldade despencar sem falhar (cap6 90,8% sem estrelas,
		# Torre 50 meta 45% real 100%). Chefao tardio com equipe de
		# progressao tambem tem teto de vitoria.
		if String(p[0]) in ["cap6_boss", "cap7_boss", "cap8_boss", "cap9_boss"]:
			_check(out["win"] <= 95.0,
				"%s vitória %.0f%% abaixo do teto 95%% (tensao)" % [p[0], out["win"]])
		# Rodada 1: tensao e duracao tambem tem teto (campanha era
		# 88-100% com HP sobrando 14-64% e batalha de 2-2,5 min).
		_check(out["hp"] <= (0.42 if is_boss else 0.62),
			"%s HP sobrando %.0f%% (tensao)" % [p[0], out["hp"] * 100.0])
		# Kaidon e gigante tanque: chefao de capitulo aceita 2.75min.
		_check(out["minutes"] <= (2.75 if String(p[0]) == "cap5_boss"
			else (2.35 if is_boss else 2.15)),
			"%s dura %.2f min (grind)" % [p[0], out["minutes"]])
		_check(out["rounds"] <= 13.0, "%s dura %.1f rodadas (TTK são)" % [p[0], out["rounds"]])
		if is_boss:
			_check(out["ult"] >= 0.7,
				"%s ultimate aparece (%.1f/batalha da equipe)" % [p[0], out["ult"]])


func _tower() -> void:
	print("-- Torre por faixa --")
	var rows: Array = [
		[1, ["hero_gokun", "hero_naruko", "hero_ichiro"], 5, {}, 90.0],
		[5, ["hero_gokun", "hero_naruko", "hero_ichiro"], 6, {"hero_gokun": 1}, 85.0],
		[10, ["hero_toran", "hero_gokun", "hero_naruko"], 8,
			{"hero_gokun": 1, "hero_naruko": 1}, 85.0],
		[15, ["hero_toran", "hero_goji", "hero_gokun"], 10,
			{"hero_gokun": 2, "hero_toran": 1}, 75.0],
		[20, ["hero_toran", "hero_goji", "hero_gokun"], 12,
			{"hero_toran": 2, "hero_goji": 2, "hero_gokun": 3}, 60.0, 99.0],
		[25, ["hero_gokun_is", "hero_toran", "hero_goji"], 14,
			{"hero_toran": 2, "hero_goji": 2}, 82.0],
		[30, ["hero_gokun_is", "hero_toran", "hero_goji"], 16,
			{"hero_gokun_is": 1, "hero_toran": 3, "hero_goji": 3}, 80.0],
		[40, ["hero_gokun_is", "hero_escanoro", "hero_saito"], 20,
			{"hero_gokun_is": 3, "hero_escanoro": 2, "hero_saito": 2}, 55.0, 82.0],
		[50, ["hero_gokun_is", "hero_escanoro", "hero_saito"], 20,
			{"hero_gokun_is": 5, "hero_escanoro": 5, "hero_saito": 5}, 45.0, 85.0],
	]
	for row in rows:
		var info: Dictionary = GameData.tower_floor(int(row[0]))
		var out: Dictionary = _run("Torre %d (%s)" % [int(row[0]), info["kind"]],
			row[1], info["enemies"],
			{"enemy_mult": float(info["mult"]), "enemy_mults": info["enemy_mults"],
			"enemy_elites": info["enemy_elites"], "item_bonus": info["item_bonus"],
			"floor_event": String((info["event"] as Dictionary).get("id", "")),
			"enemy_level": int(info["level"]),
			"player_levels": _levels(row[1], int(row[2])), "player_stars": row[3],
			"player_relics": {"hero_gokun": "relic_pedra", "hero_toran": "relic_vento",
				"hero_gokun_is": "relic_furia", "hero_escanoro": "relic_amuleto",
				"hero_saito": "relic_elo"}})
		_check(out["win"] >= float(row[4]),
			"Torre %d vitória %.0f%% (meta %.0f%%)" % [int(row[0]), out["win"], float(row[4])])
		# Rodada 5: teto de vitoria (row[5] quando existe) -- a meta
		# e piso, nao alvo; sem teto o meio da Torre voltou a 98-100%
		# sem nenhum assert falhar.
		if row.size() > 5:
			_check(out["win"] <= float(row[5]),
				"Torre %d vitória %.0f%% abaixo do teto %.0f%%"
				% [int(row[0]), out["win"], float(row[5])])
	# Contra-jogo elemental (Rodada 2: o teste antigo era vazio --
	# a equipe "contra" perdia 88% e o assert passava perdendo).
	# Elite 65 = Tojin (terra) + Brutamontes (terra) + Veloz (vento):
	# contra = vento/vento/fogo, desfavorecida = agua/agua/terra,
	# poder comparavel (mitico/mitico/raro vs mitico/raro/mitico).
	var info65: Dictionary = GameData.tower_floor(65)
	var counter_team: Array = ["hero_goji", "hero_meliodo", "hero_toran"]
	var counter: Dictionary = _run("Torre 65 c/ contra elemental", counter_team,
		info65["enemies"],
		{"enemy_mult": float(info65["mult"]), "enemy_mults": info65["enemy_mults"],
		"enemy_elites": info65["enemy_elites"], "item_bonus": info65["item_bonus"],
		"enemy_level": int(info65["level"]),
		"player_levels": _levels(counter_team, 20),
		"player_stars": {"hero_goji": 2, "hero_meliodo": 2, "hero_toran": 2}})
	var weak_team: Array = ["hero_aizeno", "hero_luna", "hero_kaito"]
	var weak: Dictionary = _run("Torre 65 desfavorecida", weak_team,
		info65["enemies"],
		{"enemy_mult": float(info65["mult"]), "enemy_mults": info65["enemy_mults"],
		"enemy_elites": info65["enemy_elites"], "item_bonus": info65["item_bonus"],
		"enemy_level": int(info65["level"]),
		"player_levels": _levels(weak_team, 20),
		"player_stars": {"hero_aizeno": 2, "hero_luna": 2, "hero_kaito": 2}})
	_check(counter["win"] >= weak["win"] + 10.0
		or counter["hp"] >= weak["hp"] + 0.10,
		"contra elemental vence mais (%.0f%%/HP%.0f%% vs %.0f%%/HP%.0f%%)"
		% [counter["win"], counter["hp"] * 100.0, weak["win"], weak["hp"] * 100.0])
	_check(counter["hp"] <= 0.60,
		"contra elemental nao trivializa (HP sobrando %.0f%%)"
		% (counter["hp"] * 100.0))
	# Rodada 4 (ALTO do Game Tester): contra nao pode ser binario --
	# desfavorecida vence algo (>0) e o contra segue decisivo.
	_check(weak["win"] > 0.0,
		"desfavorecida nao e parede absoluta (%.0f%% > 0)" % weak["win"])
	_check(counter["win"] >= weak["win"] + 15.0,
		"contra segue decisivo sem apagar a luta (%.0f%% vs %.0f%%)"
		% [counter["win"], weak["win"]])
	# Rodada 5 (MEDIO da Rodada 4): contra perdeu o premio -- miticos
	# no contra (38,5%) nao batiam lendarios neutros (40,5%). Montar o
	# contra tem que compensar trocar raridade por elemento, sem
	# trivializar (teto) e sem a desfavorecida virar parede (piso).
	var neutral_team: Array = ["hero_gokun_is", "hero_escanoro", "hero_saito"]
	var neutral: Dictionary = _run("Torre 65 lendarios neutros", neutral_team,
		info65["enemies"],
		{"enemy_mult": float(info65["mult"]), "enemy_mults": info65["enemy_mults"],
		"enemy_elites": info65["enemy_elites"], "item_bonus": info65["item_bonus"],
		"enemy_level": int(info65["level"]),
		"player_levels": _levels(neutral_team, 20),
		"player_stars": {"hero_gokun_is": 2, "hero_escanoro": 2, "hero_saito": 2},
		"player_relics": {"hero_gokun_is": "relic_furia",
			"hero_escanoro": "relic_amuleto", "hero_saito": "relic_elo"}})
	_check(counter["win"] >= neutral["win"] + 5.0,
		"contra tem premio vs lendarios neutros (%.0f%% vs %.0f%%)"
		% [counter["win"], neutral["win"]])
	_check(counter["win"] <= 75.0,
		"contra nao trivializa o elite (%.0f%% <= teto 75%%)" % counter["win"])
	_check(weak["win"] >= 3.0,
		"desfavorecida acima do piso (%.0f%% >= 3%%, nao e parede)" % weak["win"])


## Rodada 2: TODOS os 36 nos com a mesma equipe do capitulo (sem
## estrelas/reliquias: absoluto pessimista, ordem e o que importa).
## Fase normal NUNCA mais dura que o chefao do capitulo.
func _all_chapter_nodes() -> void:
	print("-- Todos os nos (ordem interna, equipe fixa do capitulo) --")
	var chapter_teams: Dictionary = {
		1: [["hero_gokun", "hero_naruko", "hero_ichiro"], 4],
		2: [["hero_rufio", "hero_naruko", "hero_gokun"], 7],
		3: [["hero_toran", "hero_goji", "hero_gokun"], 9],
		4: [["hero_toran", "hero_goji", "hero_gokun"], 12],
		5: [["hero_escanoro", "hero_renjiro", "hero_acer"], 14],
		6: [["hero_ichiro", "hero_gokun", "hero_toran"], 15],
		7: [["hero_meliodo", "hero_escanoro", "hero_gokun"], 17],
		8: [["hero_gokun_is", "hero_toran", "hero_goji"], 18],
		9: [["hero_gokun_is", "hero_escanoro", "hero_saito"], 20],
	}
	var results: Dictionary = {}
	for node_id in GameData.all_node_ids():
		var node: Dictionary = GameData.chapter_node(String(node_id))
		var cap: int = int(String(node["chapter_id"]).substr(3, 1))
		var entry: Array = chapter_teams[cap]
		var team: Array = entry[0]
		results[node_id] = _run("%s %s" % [node_id, node["name"]], team,
			node["enemies"],
			{"enemy_mult": float(node["mult"]),
			"enemy_mults": node.get("enemy_mults", []),
			"enemy_elites": node.get("enemy_elites", []),
			"enemy_level": int(node["level"]),
			"player_levels": _levels(team, int(entry[1])),
			"player_stars": {}, "player_relics": {}}, 40)
	for cap in range(1, 10):
		var boss: Dictionary = results["cap%d_boss" % cap]
		for suffix in ["_1", "_2", "_3"]:
			var normal: Dictionary = results["cap%d%s" % [cap, suffix]]
			_check(boss["win"] <= normal["win"] + 10.0
				and boss["hp"] <= normal["hp"] + 0.05,
				"cap%d%s nao e mais dura que o chefao (%.0f%%/HP%.0f%% vs %.0f%%/HP%.0f%%)"
				% [cap, suffix, normal["win"], normal["hp"] * 100.0,
				boss["win"], boss["hp"] * 100.0])
			_check(normal["win"] >= 55.0,
				"cap%d%s vencivel sem farm (%.0f%%)" % [cap, suffix, normal["win"]])
		_check(boss["win"] >= 25.0,
			"cap%d_boss nao e parede (%.0f%% sem estrelas)" % [cap, boss["win"]])
	# Penhasco cap5 -> cap6 com a MESMA equipe (a que venceu o cap5):
	var cap5_team: Array = chapter_teams[5][0]
	var cliff: Dictionary = {}
	for node_id in ["cap5_3", "cap6_1", "cap6_3"]:
		var node2: Dictionary = GameData.chapter_node(node_id)
		cliff[node_id] = _run("penhasco %s (equipe cap5)" % node_id, cap5_team,
			node2["enemies"],
			{"enemy_mult": float(node2["mult"]),
			"enemy_mults": node2.get("enemy_mults", []),
			"enemy_elites": node2.get("enemy_elites", []),
			"enemy_level": int(node2["level"]),
			"player_levels": _levels(cap5_team, 14),
			"player_stars": {}, "player_relics": {}}, 40)
	_check(cliff["cap6_1"]["win"] >= cliff["cap5_3"]["win"] - 30.0,
		"sem penhasco cap5_3 -> cap6_1 mesma equipe (%.0f%% -> %.0f%%)"
		% [cliff["cap5_3"]["win"], cliff["cap6_1"]["win"]])
	_check(cliff["cap6_3"]["win"] >= 40.0,
		"cap6_3 com equipe do cap5 nao e parede (%.0f%%)" % cliff["cap6_3"]["win"])
	# Rodada 4 (MEDIO do Game Tester): cap. 7 nao e o pico da campanha;
	# chefao nao fica mais facil conforme o capitulo avanca (6->9),
	# tolerancia de ruido de 12 pontos entre capitulos vizinhos.
	for cap in range(6, 9):
		var boss_a: Dictionary = results["cap%d_boss" % cap]
		var boss_b: Dictionary = results["cap%d_boss" % (cap + 1)]
		_check(boss_b["win"] <= boss_a["win"] + 12.0,
			"chefao cap%d nao e vale apos cap%d (%.0f%% vs %.0f%%)"
			% [cap + 1, cap, boss_b["win"], boss_a["win"]])
	# Rodada 5: teto sem estrelas (cap6 era 90,8%) e sem pico isolado
	# no fim (cap9 era degrau de 42 pontos sobre o cap8).
	for cap in range(5, 10):
		_check(results["cap%d_boss" % cap]["win"] <= 78.0,
			"chefao cap%d sem estrelas %.0f%% abaixo do teto 78%%"
			% [cap, results["cap%d_boss" % cap]["win"]])
	_check(results["cap9_boss"]["win"] >= results["cap8_boss"]["win"] - 25.0,
		"cap9 sem pico isolado (%.0f%% vs cap8 %.0f%%, degrau max 25)"
		% [results["cap9_boss"]["win"], results["cap8_boss"]["win"]])


## Rodada 2: curva da Torre com equipe FIXA maxada (nv20 5 estrelas,
## sem evolucao) andares 5..100 + normais do topo. Elite nunca mais
## duro que o chefao do arco, normal nunca mais duro que o chefao,
## sem parede 0% ate o 100.
func _tower_fixed_curve() -> void:
	print("-- Torre curva fixa maxada 5..100 (elite < chefao do arco) --")
	var team: Array = ["hero_gokun_is", "hero_escanoro", "hero_saito"]
	var stars: Dictionary = {"hero_gokun_is": 5, "hero_escanoro": 5, "hero_saito": 5}
	var results: Dictionary = {}
	for floor_number in [5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60,
			64, 65, 69, 70, 75, 79, 80, 84, 85, 89, 90, 94, 95, 99, 100, 105]:
		var info: Dictionary = GameData.tower_floor(floor_number)
		results[floor_number] = _run("Torre %d (%s)" % [floor_number, info["kind"]],
			team, info["enemies"],
			{"enemy_mult": float(info["mult"]), "enemy_mults": info["enemy_mults"],
			"enemy_elites": info["enemy_elites"], "item_bonus": info["item_bonus"],
			"floor_event": String((info["event"] as Dictionary).get("id", "")),
			"enemy_level": int(info["level"]),
			"player_levels": _levels(team, 20), "player_stars": stars,
			"player_relics": {"hero_gokun_is": "relic_furia",
				"hero_escanoro": "relic_amuleto", "hero_saito": "relic_elo"}}, 40)
	for arc_start in range(0, 100, 10):
		var elite: Dictionary = results[arc_start + 5]
		var boss: Dictionary = results[arc_start + 10]
		_check(elite["win"] >= boss["win"] - 6.0 and elite["hp"] >= boss["hp"] - 0.03,
			"elite %d nao e mais duro que chefao %d (%.0f%%/HP%.0f%% vs %.0f%%/HP%.0f%%)"
			% [arc_start + 5, arc_start + 10, elite["win"], elite["hp"] * 100.0,
			boss["win"], boss["hp"] * 100.0])
	for normal_floor in [64, 69, 79, 84, 89, 94, 99]:
		var boss_floor: int = (normal_floor / 10 + 1) * 10
		var normal: Dictionary = results[normal_floor]
		var boss2: Dictionary = results[boss_floor]
		_check(normal["win"] >= boss2["win"] - 6.0
			and normal["hp"] > boss2["hp"],
			"normal %d nao e mais duro que chefao %d (%.0f%%/HP%.0f%% vs %.0f%%/HP%.0f%%)"
			% [normal_floor, boss_floor, normal["win"], normal["hp"] * 100.0,
			boss2["win"], boss2["hp"] * 100.0])
	_check(results[100]["win"] >= 10.0,
		"chefao 100 sem parede 0%% p/ maxada sem evolucao (%.0f%%)" % results[100]["win"])
	_check(results[95]["win"] >= 15.0,
		"elite 95 sem parede 0%% (%.0f%%)" % results[95]["win"])
	_check(results[90]["win"] > 0.0 and results[85]["win"] > 0.0,
		"arco 9 sem parede 0%% (elite 85 %.0f%%, chefao 90 %.0f%%)"
		% [results[85]["win"], results[90]["win"]])
	# Rodada 4 (MEDIO): pos-100 com evolucao tier 3 sem penhasco --
	# elite 105 -> chefao 110 nao derruba mais de 35 pontos.
	var evo_results: Dictionary = {}
	for floor_number in [100, 105, 110, 115, 120, 130]:
		var info_evo: Dictionary = GameData.tower_floor(floor_number)
		evo_results[floor_number] = _run("TorreEvo3 %d (%s)" % [floor_number,
			info_evo["kind"]], team, info_evo["enemies"],
			{"enemy_mult": float(info_evo["mult"]),
			"enemy_mults": info_evo["enemy_mults"],
			"enemy_elites": info_evo["enemy_elites"],
			"item_bonus": info_evo["item_bonus"],
			"floor_event": String((info_evo["event"] as Dictionary).get("id", "")),
			"enemy_level": int(info_evo["level"]),
			"player_levels": _levels(team, 20), "player_stars": stars,
			"player_relics": {"hero_gokun_is": "relic_furia",
				"hero_escanoro": "relic_amuleto", "hero_saito": "relic_elo"},
			"player_evolutions": {"hero_gokun_is": 3, "hero_escanoro": 3,
				"hero_saito": 3}}, 60)
	_check(evo_results[110]["win"] >= evo_results[105]["win"] - 35.0,
		"sem penhasco pos-100: elite 105 %.0f%% -> chefao 110 %.0f%% (tier 3)"
		% [evo_results[105]["win"], evo_results[110]["win"]])
	_check(evo_results[110]["win"] >= 25.0,
		"chefao 110 vencivel com tier 3 (%.0f%%)" % evo_results[110]["win"])
	# Rodada 5: tetos da curva fixa maxada (50 era 100%, 80 era 90%
	# sem evolucao) e penhasco sem evolucao no 105 sob controle
	# (era 100: 40% -> 105: 11,7%).
	_check(results[50]["win"] <= 85.0,
		"chefao 50 maxada %.0f%% abaixo do teto 85%%" % results[50]["win"])
	_check(results[80]["win"] <= 65.0,
		"chefao 80 maxada sem evolucao %.0f%% abaixo do teto 65%%" % results[80]["win"])
	_check(results[105]["win"] >= 8.0
		and results[105]["win"] >= results[100]["win"] - 25.0,
		"sem penhasco sem evolucao: 100 %.0f%% -> elite 105 %.0f%%"
		% [results[100]["win"], results[105]["win"]])
	_check(results[100]["win"] < results[50]["win"]
		and results[50]["win"] < results[20]["win"] + 1.0,
		"curva desce no topo (20: %.0f%%, 50: %.0f%%, 100: %.0f%%)"
		% [results[20]["win"], results[50]["win"], results[100]["win"]])


func _rarity_and_starters() -> void:
	print("-- Raridades e iniciais --")
	var rarity_teams: Dictionary = {
		"comum": ["hero_ninja_aprendiz", "hero_pirata_novato", "hero_guerreiro_ki"],
		"incomum": ["hero_gonn", "hero_renjiro", "hero_zoron"],
		"raro": ["hero_gokun", "hero_naruko", "hero_ichiro"],
		"mitico": ["hero_toran", "hero_goji", "hero_vejiro"],
		"lendario": ["hero_gokun_is", "hero_saito", "hero_escanoro"],
	}
	var wins_by_rarity: Dictionary = {}
	for rarity in GameData.RARITY_ORDER:
		var team: Array = rarity_teams[rarity]
		var out: Dictionary = _run("Equipe %s vs arena x1.30" % rarity, team,
			GameData.ARENA_ENEMY_IDS,
			{"enemy_mult": 1.30, "enemy_level": 6, "player_levels": _levels(team, 6)})
		wins_by_rarity[rarity] = out["win"]
	_check(float(wins_by_rarity["lendario"]) >= float(wins_by_rarity["mitico"])
		and float(wins_by_rarity["mitico"]) >= float(wins_by_rarity["raro"])
		and float(wins_by_rarity["raro"]) >= float(wins_by_rarity["comum"]),
		"raridade maior = equipe mais forte (ordem preservada)")
	for starter in GameData.STARTER_IDS:
		var team2: Array = [String(starter), "hero_ninja_aprendiz", "hero_pirata_novato"]
		var out2: Dictionary = _run("Rápida c/ %s lvl1" % starter, team2,
			GameData.ARENA_ENEMY_IDS,
			{"enemy_mult": 1.22, "enemy_level": 1, "player_levels": _levels(team2, 1)})
		_check(out2["win"] >= 85.0,
			"inicial %s não é armadilha (%.0f%%)" % [starter, out2["win"]])


func _expansion_checks() -> void:
	print("-- Expansão v1.9 (unidade) --")
	# Sinergia
	_check(String(GameData.team_synergy(
		["hero_gokun", "hero_naruko", "hero_ichiro"])["kind"]) == "harmonia",
		"3 elementos diferentes = Harmonia")
	_check(String(GameData.team_synergy(
		["hero_gokun", "hero_renzo", "hero_naruko"])["kind"]) == "ressonancia",
		"2 do mesmo elemento = Ressonância")
	_check(String(GameData.team_synergy(
		["hero_gokun", "hero_renzo", "hero_acer"])["kind"]) == "ressonancia_total",
		"3 do mesmo elemento = Ressonância Total")
	var b: RefCounted = BattleCore.new()
	b.setup(["hero_gokun", "hero_naruko", "hero_ichiro"], GameData.ARENA_ENEMY_IDS,
		7, {"synergy": true})
	_check(int(b.combatants[0]["energy"]) == 40, "Harmonia: +15 energia inicial")
	# Relíquias: posse derivada + efeito
	_check(GameData.relics_unlocked({"cap1_boss": true}, 10)
		== ["relic_pedra", "relic_amuleto"], "relíquia deriva do progresso")
	var b2: RefCounted = BattleCore.new()
	b2.setup(["hero_gokun", "hero_naruko", "hero_ichiro"], GameData.ARENA_ENEMY_IDS,
		7, {"player_relics": {"hero_gokun": "relic_furia",
		"hero_naruko": "relic_pedra", "hero_ichiro": "relic_vento"}})
	_check(int(b2.combatants[0]["atk"]) > int(GameData.get_hero("hero_gokun")["atk"]),
		"Relíquia da Fúria sobe ATK")
	_check(int(b2.combatants[2]["speed"]) == 119, "Botas do Vento +12 velocidade")
	# Fênix levanta 1x
	var b3: RefCounted = BattleCore.new()
	b3.setup(["hero_gokun", "hero_naruko", "hero_ichiro"], GameData.ARENA_ENEMY_IDS,
		7, {"player_relics": {"hero_gokun": "relic_fenix"}})
	var gokun: Dictionary = b3.combatants[0]
	gokun["hp"] = 1
	var fenix_events: Array = []
	gokun["alive"] = false
	_check(b3._maybe_fenix(gokun, fenix_events) and bool(gokun["alive"])
		and int(gokun["hp"]) > 1, "Pena da Fênix levanta com 25% HP")
	gokun["alive"] = false
	_check(not b3._maybe_fenix(gokun, fenix_events), "Fênix só 1x por batalha")
	# Eventos da Torre determinísticos, fora de chefão/elite
	_check(not GameData.tower_event(3).is_empty()
		and GameData.tower_event(3) == GameData.tower_event(3),
		"evento do andar 3 existe e é determinístico")
	_check(GameData.tower_event(10).is_empty() and GameData.tower_event(5).is_empty(),
		"chefão/elite sem evento")
	var seen_events: Dictionary = {}
	for f in range(1, 60):
		var ev: Dictionary = GameData.tower_event(f)
		if not ev.is_empty():
			seen_events[String(ev["id"])] = true
	_check(seen_events.size() == GameData.TOWER_EVENTS.size(),
		"os 5 eventos aparecem na rotação")
	# Chefão fase 3
	var b4: RefCounted = BattleCore.new()
	b4.setup(["hero_gokun", "hero_naruko", "hero_ichiro"], ["boss_sukun"],
		7, {})
	var sukun: Dictionary = b4.combatants[3]
	sukun["hp"] = int(float(sukun["max_hp"]) * 0.20)
	var phase_events: Array = []
	b4._check_boss_phases(sukun, phase_events)
	_check(bool(sukun["phase2"]) and bool(sukun["phase3"])
		and phase_events.size() == 2, "chefão entra fase 2 e 3 (trait+furia)")
	# Sobrevivência escala e tem chefão a cada 5
	_check(bool(GameData.survival_wave(5)["boss"])
		and not bool(GameData.survival_wave(4)["boss"]),
		"Sobrevivência: chefão a cada 5 ondas")
	_check(float(GameData.survival_wave(20)["mult"])
		> float(GameData.survival_wave(10)["mult"]),
		"Sobrevivência: mult cresce sem teto")
	# Arcos/fases (estrutura p/ catálogo, sem vilão novo)
	_check(String(GameData.tower_arc(1)["villain_id"]) == "boss_celus"
		and String(GameData.tower_arc(20)["villain_id"]) == "boss_obiton",
		"arcos da Torre por faixa de 10 (catalogo aprovado)")
	_check(String(GameData.tower_arc(500)["status"]) == "ativo",
		"ciclo de 90 arcos repete sem teto")
	var phases: Array = GameData.arc_phases("arco_tirano")
	_check(phases.size() == 5 and String(phases[4]["kind"]) == "chefao",
		"fases por arco: 3 normais + elite + chefão")
	# Evolução atrás de flag, com teto e custo
	_check(GameData.EVOLUTION_ENABLED, "evolução 50+50+50 ligada (gerente)")
	_check(absf(GameData.evolution_multiplier(3) - 1.15) < 0.001
		and absf(GameData.evolution_multiplier(99) - 1.15) < 0.001,
		"evolução teto +15% no tier 3")
	_check(bool(GameData.evolution_next(0, 50, 1)["can_evolve"])
		and not bool(GameData.evolution_next(0, 49, 20)["can_evolve"])
		and GameData.evolution_next(3, 999, 20).is_empty(),
		"evolução pede 50 cartas por tier e para no teto")
	var b5: RefCounted = BattleCore.new()
	b5.setup(["hero_ninja_aprendiz", "hero_naruko", "hero_ichiro"],
		GameData.ARENA_ENEMY_IDS, 7,
		{"player_evolutions": {"hero_ninja_aprendiz": 3}})
	_check(int(b5.combatants[0]["atk"])
		> int(GameData.get_hero("hero_ninja_aprendiz")["atk"]),
		"núcleo aplica evolução via option")
	_check(int(GameData.evolution_for("hero_gokun", 0, 3, 5)["cards_needed"]) == 50
		and not bool(GameData.apply_evolution(
			{"hero_copies": {"hero_gokun": 49}, "hero_evolution": {}},
			"hero_gokun", 20)["ok"]),
		"contrato UI evolução: 50 cartas p/ evoluir, 49 nao basta")
	# Save: campos novos nascem e saneiam
	var save: RefCounted = SaveData.new()
	_check(save.from_dict({"version": 4, "crystals": 50,
		"relics_equipped": {"hero_gokun": "relic_furia", "hero_x": "relic_furia",
			"hero_naruko": "relic_furia"},
		"hero_evolution": {"hero_gokun": 99}, "survival_best": 12}),
		"save antigo carrega com campos da expansão")
	_check((save.data["relics_equipped"] as Dictionary).size() == 1
		and int(save.data["hero_evolution"]["hero_gokun"]) == 3
		and int(save.data["survival_best"]) == 12,
		"save saneia relíquia duplicada e tier acima do teto")


func _economy_checks() -> void:
	print("-- Economia --")
	var campaign_crystals: int = 0
	var campaign_xp: int = 0
	for node_id in GameData.all_node_ids():
		var node: Dictionary = GameData.chapter_node(String(node_id))
		campaign_crystals += int(node["crystals"]) + int(node["first_bonus"])
		campaign_xp += int(node["xp"]) + int(node["objective_xp"])
	print("Campanha 1ª vez: %d cristais (%d invocações), %d XP -> nível %d" % [
		campaign_crystals, campaign_crystals / GameData.SUMMON_COST_CRYSTALS,
		campaign_xp, GameData.level_for_xp(campaign_xp)])
	# 9 capitulos (catalogo aprovado): total maior, mas espalhado em
	# 36 fases ate o endgame -- teto novo proporcional.
	_check(campaign_crystals <= 6500,
		"campanha não trivializa a coleção (9 capitulos)")
	# Rodada 2: campanha = ~252 invocacoes, nao completa a colecao.
	var campaign_pulls: int = campaign_crystals / GameData.SUMMON_COST_CRYSTALS
	_check(campaign_pulls >= 200 and campaign_pulls <= 300,
		"campanha paga %d invocacoes (meta 200-300)" % campaign_pulls)
	# Catalogo 20/raridade: 135 invocaveis, pity de colecao ligado
	# (roster passado como na UI). Campanha deixa elenco forte sem
	# completar; completar vira objetivo de Torre alcancavel.
	var total_summonable: int = 0
	for rarity in GameData.RARITY_ORDER:
		total_summonable += GameData.summon_pool(String(rarity)).size()
	_check(total_summonable == 135, "135 invocaveis (35 + 100 do catalogo)")
	var complete_accounts: int = 0
	var roster_sizes: Array = []
	for trial in 40:
		var core: RefCounted = SummonCore.new()
		core.setup(31337 + trial * 777)
		var state: Dictionary = {}
		var roster: Dictionary = {}
		for i in campaign_pulls:
			var res: Dictionary = core.summon(state, roster.keys())
			state = res["state"]
			roster[String(res["hero_id"])] = true
		roster_sizes.append(roster.size())
		if roster.size() >= total_summonable:
			complete_accounts += 1
	roster_sizes.sort()
	print("  campanha: %d/40 contas completam os %d, mediana %d/%d" % [
		complete_accounts, total_summonable,
		int(roster_sizes[20]), total_summonable])
	_check(complete_accounts == 0,
		"campanha nao completa a colecao (%d/40 contas)" % complete_accounts)
	_check(int(roster_sizes[20]) >= 80,
		"campanha deixa elenco forte (mediana %d/%d)" % [
			int(roster_sizes[20]), total_summonable])
	# Completar a colecao com pity de colecao: mediana simulada
	# (12 contas) bem abaixo do absurdo sem ajuste (~4.300).
	var to_complete: Array = []
	for trial in 12:
		var core2: RefCounted = SummonCore.new()
		core2.setup(424242 + trial * 31337)
		var state2: Dictionary = {}
		var roster2: Dictionary = {}
		var pulls2: int = 0
		while roster2.size() < total_summonable and pulls2 < 6000:
			var res2: Dictionary = core2.summon(state2, roster2.keys())
			state2 = res2["state"]
			roster2[String(res2["hero_id"])] = true
			pulls2 += 1
		to_complete.append(pulls2)
	to_complete.sort()
	print("  completar %d: mediana %d invocacoes (12 contas)" % [
		total_summonable, int(to_complete[6])])
	_check(int(to_complete[6]) <= 1600,
		"colecao completavel com pity de colecao (mediana %d)" % int(to_complete[6]))
	# Evolucao alcancavel: esperado analitico por raridade.
	# v2.2: poeira de duplicata (10 = 1 coringa) entra na conta --
	# taxa de cartas/invocacao = duplicata do heroi + poeira media/10
	# (poeira media com colecao cheia; no comeco rende menos, a
	# simulacao abaixo e a medida que vale p/ o lendario).
	var dust_rate: float = 0.0
	for rarity in GameData.RARITY_ORDER:
		dust_rate += float(GameData.EFFECTIVE_CHANCES[rarity]) / 100.0 \
			* float(GameData.EVOLUTION_DUST_PER_DUPLICATE[rarity])
	for rarity in GameData.RARITY_ORDER:
		var pool_size: int = GameData.summon_pool(String(rarity)).size()
		var specific: float = float(GameData.EFFECTIVE_CHANCES[rarity]) / 100.0 / pool_size
		var cards: int = int(GameData.EVOLUTION_CARDS_PER_DUPLICATE[rarity])
		var rate: float = specific * cards \
			+ dust_rate / float(GameData.EVOLUTION_DUST_PER_CARD)
		var tier1_pulls: float = 50.0 / rate
		var tier3_pulls: float = 150.0 / rate
		print("  evolucao %s: tier1 ~%.0f invocacoes, tier3 ~%.0f (c/ poeira)" % [
			rarity, tier1_pulls, tier3_pulls])
		_check(tier1_pulls <= 350.0 and tier3_pulls <= 900.0,
			"evolucao %s alcancavel (tier3 ~%.0f invocacoes)" % [rarity, tier3_pulls])
	# v2.2 simulado na regra real: tier 3 de UM lendario especifico
	# de zero (obter + 150 cartas entre duplicata dele e poeira).
	# Era mediana ~2.269 (Rodada 6, pity 80/40 sem poeira).
	var tier3_lend: Array = []
	for trial in 16:
		var core3: RefCounted = SummonCore.new()
		core3.setup(777001 + trial * 31337)
		var state3: Dictionary = {}
		var roster3: Dictionary = {}
		var cards3: int = 0
		var dust3: int = 0
		var pulls3: int = 0
		while pulls3 < 8000:
			var res3: Dictionary = core3.summon(state3, roster3.keys())
			state3 = res3["state"]
			pulls3 += 1
			var hid3: String = String(res3["hero_id"])
			if roster3.has(hid3):
				if hid3 == "hero_biruso":
					cards3 += int(GameData.EVOLUTION_CARDS_PER_DUPLICATE["lendario"])
				dust3 += int(GameData.EVOLUTION_DUST_PER_DUPLICATE[String(res3["rarity"])])
			else:
				roster3[hid3] = true
			if roster3.has("hero_biruso") \
					and cards3 + GameData.dust_cards(dust3) >= 150:
				break
		tier3_lend.append(pulls3)
	tier3_lend.sort()
	print("  tier3 lendario especifico simulado: mediana %d invocacoes (16 contas)" % int(tier3_lend[8]))
	_check(int(tier3_lend[8]) <= 1100,
		"grind tier3 lendario sem parede (mediana %d)" % int(tier3_lend[8]))
	_check(GameData.level_for_xp(campaign_xp) >= 14
		and GameData.level_for_xp(campaign_xp) <= 20,
		"campanha leva ao nível %d sem farm" % GameData.level_for_xp(campaign_xp))
	var repeat20: int = int(GameData.tower_rewards(20)["crystals_repeat"])
	print("Torre 20 repetição: %d cristais | rápida: %d | x10 = %d" % [
		repeat20, GameData.VICTORY_CRYSTALS, GameData.SUMMON_COST_CRYSTALS * 10])
	_check(repeat20 <= 160, "farm repetido não paga x10 por batalha")
	_check(repeat20 / GameData.SUMMON_COST_CRYSTALS >= 5
		and repeat20 / GameData.SUMMON_COST_CRYSTALS <= 8,
		"farm Torre 20 paga %d invocacoes/batalha" % (repeat20 / GameData.SUMMON_COST_CRYSTALS))
	_check(GameData.STARTING_CRYSTALS >= GameData.SUMMON_COST_CRYSTALS * 10,
		"cristais iniciais pagam o primeiro x10")
	# Pity/distribuição real (20 mil invocações simuladas)
	var summon: RefCounted = SummonCore.new()
	summon.setup(12345)
	var state: Dictionary = SummonCore.default_pity_state()
	var counts: Dictionary = {}
	var pulls: int = 20000
	for i in pulls:
		var result: Dictionary = summon.summon(state)
		state = result["state"]
		counts[String(result["rarity"])] = int(counts.get(String(result["rarity"]), 0)) + 1
	for rarity in GameData.RARITY_ORDER:
		var real_pct: float = 100.0 * float(counts.get(rarity, 0)) / pulls
		print("  %s: %.2f%% real (base %.0f%%, efetiva exibida %.2f%%)" % [
			rarity, real_pct, float(GameData.RARITIES[rarity]["chance"]),
			float(GameData.EFFECTIVE_CHANCES[rarity])])
		# Rodada 1: taxa efetiva exibida na tela = taxa real medida.
		_check(absf(real_pct - float(GameData.EFFECTIVE_CHANCES[rarity])) < 0.9,
			"taxa efetiva exibida bate com a real: " + String(rarity))
	# XP perto do teto
	var battles_19_20: float = float(GameData.xp_to_next(19)) \
		/ float(GameData.tower_floor(20)["xp"])
	_check(battles_19_20 <= 9.0, "19->20 em %.1f batalhas da Torre 20" % battles_19_20)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok - ", label)
	else:
		failures += 1
		push_error("FAIL balanceamento: " + label)
		print("  FALHOU - ", label)
