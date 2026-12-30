extends SceneTree
## RODADA 4 probe IA x IA (regra real, seeds do Game Tester Rodada 3
## p/ comparabilidade: 987654 + r*104729):
## 1) Contra elemental Torre 65 (contra vs desfavorecida, nv20 2*)
## 2) Torre pos-100 com evolucao tier 3 (penhasco 105->110)
## 3) Curva fixa maxada sem evolucao 45..100 (efeito colateral)
## 4) Chefões cap6-9 sem estrelas e com 3 estrelas+reliquias (pico cap7)
## Rodar: godot --headless --path . --script res://tests/probe_rodada4_balance.gd
## Ferramenta de sensibilidade: TOWER_SCALE=0.9 escala os mults da
## Torre no probe (sem tocar no jogo) p/ medir elasticidade da curva.
const GameData = preload("res://src/data/game_data.gd")
const BattleCore = preload("res://src/core/battle_core.gd")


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
	print("%-40s vitoria %5.1f%% rod %4.1f HPsobra %3.0f%%" % [
		label, out["win"], out["rounds"], out["hp"] * 100.0])
	return out


func _tower_opts(info: Dictionary, team: Array, level: int, stars: Dictionary) -> Dictionary:
	var scale: float = float(OS.get_environment("TOWER_SCALE")) if OS.has_environment("TOWER_SCALE") else 1.0
	var mults: Array = []
	for m in info["enemy_mults"]:
		mults.append(float(m) * scale)
	return {"enemy_mult": float(info["mult"]) * scale, "enemy_mults": mults,
		"enemy_elites": info["enemy_elites"], "item_bonus": info["item_bonus"],
		"floor_event": String((info["event"] as Dictionary).get("id", "")),
		"enemy_level": int(info["level"]),
		"player_levels": _levels(team, level), "player_stars": stars,
		"player_relics": {"hero_gokun_is": "relic_furia",
			"hero_escanoro": "relic_amuleto", "hero_saito": "relic_elo"}}


func _initialize() -> void:
	var only: String = ""
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		only = args[0]
	print("elemental: vantagem x%.2f desvantagem x%.2f" % [
		GameData.ELEMENT_ADVANTAGE_MULT, GameData.ELEMENT_DISADVANTAGE_MULT])
	print("=== 1) CONTRA ELEMENTAL Torre 65 (nv20 2*, 200 seeds) ===")
	var info65: Dictionary = GameData.tower_floor(65)
	print("inimigos65: ", info65["enemies"], " mult=", info65["mult"],
		" mults=", info65["enemy_mults"])
	for t in [["hero_goji", "hero_meliodo", "hero_toran"],
			["hero_escanoro", "hero_aizeno", "hero_meliodo"],
			["hero_aizeno", "hero_luna", "hero_kaito"]]:
		var stars: Dictionary = {}
		for h in t:
			stars[h] = 2
		_run("65 %s" % str(t), t, info65["enemies"],
			_tower_opts(info65, t, 20, stars), 200)
	print("=== 1b) CONTRA ELEMENTAL andar 20 (progressao vs desfavorecida) ===")
	var info20: Dictionary = GameData.tower_floor(20)
	print("inimigos20: ", info20["enemies"])
	var base_team: Array = ["hero_toran", "hero_goji", "hero_gokun"]
	_run("20 equipe progressao", base_team, info20["enemies"],
		_tower_opts(info20, base_team, 12,
			{"hero_toran": 2, "hero_goji": 2, "hero_gokun": 3}), 120)

	if only == "elem":
		quit(0)
		return
	print("=== 2) TORRE pos-100 evolucao tier3 (maxada 5*, 120 seeds) ===")
	var team: Array = ["hero_gokun_is", "hero_escanoro", "hero_saito"]
	var stars5: Dictionary = {"hero_gokun_is": 5, "hero_escanoro": 5, "hero_saito": 5}
	for f in [90, 95, 100, 105, 110, 115, 120, 125, 130, 140, 150]:
		var info: Dictionary = GameData.tower_floor(f)
		var o: Dictionary = _tower_opts(info, team, 20, stars5)
		o["player_evolutions"] = {"hero_gokun_is": 3, "hero_escanoro": 3, "hero_saito": 3}
		_run("TorreEvo3 %d %s %s" % [f, info["kind"],
			String(info["arc"]["name"])], team, info["enemies"], o, 120)

	print("=== 3) TORRE fixa maxada SEM evolucao 45..100 (60 seeds) ===")
	for f in [45, 50, 55, 60, 65, 70, 75, 80, 85, 90, 95, 100]:
		var info2: Dictionary = GameData.tower_floor(f)
		_run("Torre %d %s" % [f, info2["kind"]], team, info2["enemies"],
			_tower_opts(info2, team, 20, stars5), 60)

	print("=== 4) CAPITULOS 6-9 chefao (sem estrelas, equipe do capitulo) ===")
	var chapter_teams: Dictionary = {
		6: [["hero_ichiro", "hero_gokun", "hero_toran"], 15],
		7: [["hero_meliodo", "hero_escanoro", "hero_gokun"], 17],
		8: [["hero_gokun_is", "hero_toran", "hero_goji"], 18],
		9: [["hero_gokun_is", "hero_escanoro", "hero_saito"], 20],
	}
	for cap in [6, 7, 8, 9]:
		for suffix in ["_3", "_boss"]:
			var node_id: String = "cap%d%s" % [cap, suffix]
			var node: Dictionary = GameData.chapter_node(node_id)
			var t2: Array = chapter_teams[cap][0]
			_run(node_id + " sem estrelas", t2, node["enemies"],
				{"enemy_mult": float(node["mult"]),
				"enemy_mults": node.get("enemy_mults", []),
				"enemy_elites": node.get("enemy_elites", []),
				"enemy_level": int(node["level"]),
				"player_levels": _levels(t2, int(chapter_teams[cap][1])),
				"player_stars": {}, "player_relics": {}}, 120)
	print("=== 4b) CAPITULOS 6-9 chefao (3 estrelas + reliquias) ===")
	for cap in [6, 7, 8, 9]:
		var node_id2: String = "cap%d_boss" % cap
		var node2: Dictionary = GameData.chapter_node(node_id2)
		var t3: Array = chapter_teams[cap][0]
		var st: Dictionary = {}
		for h in t3:
			st[h] = 3
		_run(node_id2 + " c/3estrelas", t3, node2["enemies"],
			{"enemy_mult": float(node2["mult"]),
			"enemy_mults": node2.get("enemy_mults", []),
			"enemy_elites": node2.get("enemy_elites", []),
			"enemy_level": int(node2["level"]),
			"player_levels": _levels(t3, int(chapter_teams[cap][1])),
			"player_stars": st,
			"player_relics": {"hero_gokun": "relic_pedra",
				"hero_escanoro": "relic_amuleto", "hero_gokun_is": "relic_furia",
				"hero_saito": "relic_elo", "hero_toran": "relic_vento"}}, 120)
	quit(0)
