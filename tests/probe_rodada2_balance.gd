extends SceneTree
## RODADA 2 probe proprio IA x IA (regra real):
## 1) Torre curva com equipe FIXA maxada andares 5..95 (monotonia?)
## 2) Todos os 36 nos de capitulo com equipe de progressao do capitulo
## 3) Contra elemental com poder comparavel no andar 20
## 4) Economia: 504 invocacoes da campanha completam colecao? copias?
const GameData = preload("res://src/data/game_data.gd")
const BattleCore = preload("res://src/core/battle_core.gd")
const SummonCore = preload("res://src/core/summon_core.gd")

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
	var hp_left: float = 0.0
	for r in runs:
		var b: RefCounted = BattleCore.new()
		b.setup(team, enemies.duplicate(), 987654 + r * 104729, opts)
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
	var out: Dictionary = {"win": 100.0 * float(wins) / float(runs),
		"rounds": rounds / runs, "hp": hp_left / runs}
	print("%-34s vitoria %5.1f%% rod %4.1f HPsobra %3.0f%%" % [
		label, out["win"], out["rounds"], out["hp"] * 100.0])
	return out

func _tower_opts(info: Dictionary, team: Array, level: int, stars: Dictionary) -> Dictionary:
	return {"enemy_mult": float(info["mult"]), "enemy_mults": info["enemy_mults"],
		"enemy_elites": info["enemy_elites"], "item_bonus": info["item_bonus"],
		"floor_event": String((info["event"] as Dictionary).get("id", "")),
		"enemy_level": int(info["level"]),
		"player_levels": _levels(team, level), "player_stars": stars,
		"player_relics": {"hero_gokun_is": "relic_furia",
			"hero_escanoro": "relic_amuleto", "hero_saito": "relic_elo"}}

func _initialize() -> void:
	print("=== 1) TORRE equipe FIXA maxada (gokun_is/escanoro/saito nv20 5*) ===")
	var team: Array = ["hero_gokun_is", "hero_escanoro", "hero_saito"]
	var stars: Dictionary = {"hero_gokun_is": 5, "hero_escanoro": 5, "hero_saito": 5}
	for floor_number in [5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, 85, 90, 95, 100]:
		var info: Dictionary = GameData.tower_floor(floor_number)
		_run("Torre %d %s %s" % [floor_number, info["kind"],
			String(info["arc"]["name"])], team, info["enemies"],
			_tower_opts(info, team, 20, stars))

	print("=== 2) TODOS OS NOS (equipe do chefao do capitulo, nivel do no+2) ===")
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
	for node_id in GameData.all_node_ids():
		var node: Dictionary = GameData.chapter_node(String(node_id))
		var cap: int = int(String(node["chapter_id"]).substr(3, 1))
		var entry: Array = chapter_teams[cap]
		var t: Array = entry[0]
		_run("%s %s" % [node_id, node["name"]], t, node["enemies"],
			{"enemy_mult": float(node["mult"]),
			"enemy_mults": node.get("enemy_mults", []),
			"enemy_elites": node.get("enemy_elites", []),
			"enemy_level": int(node["level"]),
			"player_levels": _levels(t, int(entry[1])),
			"player_stars": {}, "player_relics": {}}, 40)

	print("=== 3) ANDAR 20 contra elemental (poder comparavel) ===")
	var info20: Dictionary = GameData.tower_floor(20)
	print("inimigos andar20: ", info20["enemies"], " mult=", info20["mult"],
		" mults=", info20["enemy_mults"], " level=", info20["level"])
	for eid in info20["enemies"]:
		print("  ", eid, " elemento=", GameData.element_of(String(eid)),
			" nome=", GameData.get_hero(String(eid)).get("name", "?"))
	var base_team: Array = ["hero_toran", "hero_goji", "hero_gokun"]
	_run("20 equipe progressao", base_team, info20["enemies"],
		_tower_opts(info20, base_team, 12,
			{"hero_toran": 2, "hero_goji": 2, "hero_gokun": 3}))
	var counter_team: Array = ["hero_luna", "hero_rufio", "hero_kaito"]
	for hid in counter_team:
		print("  contra ", hid, " elemento=", GameData.element_of(hid),
			" raridade=", GameData.get_hero(hid).get("rarity", "?"))
	_run("20 equipe 'contra' do balance", counter_team, info20["enemies"],
		_tower_opts(info20, counter_team, 12,
			{"hero_luna": 2, "hero_rufio": 2, "hero_kaito": 2}))

	var campaign_crystals: int = 0
	for node_id in GameData.all_node_ids():
		var node: Dictionary = GameData.chapter_node(String(node_id))
		campaign_crystals += int(node["crystals"]) + int(node["first_bonus"])
	var campaign_pulls: int = campaign_crystals / GameData.SUMMON_COST_CRYSTALS
	print("=== 4) ECONOMIA: %d invocacoes (campanha 9 cap) x20 contas ===" % campaign_pulls)
	var complete: int = 0
	var roster_sizes: Array = []
	var max_copies: Array = []
	for trial in 20:
		var core: RefCounted = SummonCore.new()
		core.setup(31337 + trial * 777)
		var state: Dictionary = {}
		var roster: Dictionary = {}
		var copies: Dictionary = {}
		for i in campaign_pulls:
			var res: Dictionary = core.summon(state)
			state = res["state"]
			var hid: String = String(res["hero_id"])
			if roster.has(hid):
				copies[hid] = int(copies.get(hid, 0)) + int(
					GameData.EVOLUTION_CARDS_PER_DUPLICATE[String(res["rarity"])])
			else:
				roster[hid] = true
		roster_sizes.append(roster.size())
		var mc: int = 0
		for k in copies.keys():
			mc = maxi(mc, int(copies[k]))
		max_copies.append(mc)
		if roster.size() >= 35:
			complete += 1
	print("roster apos campanha: ", roster_sizes, " completas(35): ", complete, "/20")
	print("max cartas de evolucao de um heroi: ", max_copies)
	# quantas invocacoes p/ completar (mediana aprox, 10 contas)
	var to_complete: Array = []
	for trial in 10:
		var core2: RefCounted = SummonCore.new()
		core2.setup(555 + trial * 131)
		var state2: Dictionary = {}
		var roster2: Dictionary = {}
		var n: int = 0
		while roster2.size() < 35 and n < 5000:
			var res2: Dictionary = core2.summon(state2)
			state2 = res2["state"]
			roster2[String(res2["hero_id"])] = true
			n += 1
		to_complete.append(n)
	print("invocacoes p/ completar 35: ", to_complete)
	quit(0)
