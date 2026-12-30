extends SceneTree
## RODADA 5 calibragem (ALTO da Rodada 4): probe IA x IA com escala
## parametrica dos mults inimigos (sem tocar no jogo) p/ medir a
## elasticidade antes de mexer na curva. Env:
##   SCALES="1.0,1.1,1.2" RUNS=120 SEED_BASE=555001 MODE=tower|cap|contra|all
## Seeds padrao = frescas do Game Tester Rodada 4 (555001 + r*7919).
const GameData = preload("res://src/data/game_data.gd")
const BattleCore = preload("res://src/core/battle_core.gd")

var runs: int = 120
var seed_base: int = 555001


func _levels(team: Array, level: int) -> Dictionary:
	var d: Dictionary = {}
	for h in team:
		d[String(h)] = level
	return d


func _stars(team: Array, n: int) -> Dictionary:
	var d: Dictionary = {}
	for h in team:
		d[h] = n
	return d


func _run(label: String, team: Array, enemies: Array, opts: Dictionary) -> float:
	opts["synergy"] = true
	var wins: int = 0
	var rounds: float = 0.0
	var hp_left: float = 0.0
	for r in runs:
		var b: RefCounted = BattleCore.new()
		b.setup(team, enemies.duplicate(), seed_base + r * 7919, opts)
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
	var win: float = 100.0 * float(wins) / float(runs)
	print("%-44s vitoria %5.1f%% rod %4.1f HPsobra %3.0f%%" % [
		label, win, rounds / runs, hp_left / runs * 100.0])
	return win


func _scaled(mults: Array, scale: float) -> Array:
	var out: Array = []
	for m in mults:
		out.append(float(m) * scale)
	return out


func _tower_opts(info: Dictionary, team: Array, level: int, stars: Dictionary,
		scale: float) -> Dictionary:
	return {"enemy_mult": float(info["mult"]) * scale,
		"enemy_mults": _scaled(info["enemy_mults"], scale),
		"enemy_elites": info["enemy_elites"], "item_bonus": info["item_bonus"],
		"floor_event": String((info["event"] as Dictionary).get("id", "")),
		"enemy_level": int(info["level"]),
		"player_levels": _levels(team, level), "player_stars": stars,
		"player_relics": {"hero_gokun_is": "relic_furia",
			"hero_escanoro": "relic_amuleto", "hero_saito": "relic_elo"}}


func _initialize() -> void:
	runs = int(OS.get_environment("RUNS")) if OS.has_environment("RUNS") else 120
	seed_base = int(OS.get_environment("SEED_BASE")) \
		if OS.has_environment("SEED_BASE") else 555001
	var mode: String = OS.get_environment("MODE") if OS.has_environment("MODE") else "all"
	var scales: Array = []
	var raw: String = OS.get_environment("SCALES") \
		if OS.has_environment("SCALES") else "1.0"
	for s in raw.split(","):
		scales.append(float(s))
	print("probe rodada5 mode=%s runs=%d seed=%d scales=%s" % [mode, runs, seed_base, str(scales)])
	var maxed: Array = ["hero_gokun_is", "hero_escanoro", "hero_saito"]
	if mode in ["all", "tower"]:
		# Progressao (linhas do balance_table)
		var prog: Array = [
			[20, ["hero_toran", "hero_goji", "hero_gokun"], 12,
				{"hero_toran": 2, "hero_goji": 2, "hero_gokun": 3}],
			[40, maxed, 20, {"hero_gokun_is": 3, "hero_escanoro": 2, "hero_saito": 2}],
			[50, maxed, 20, _stars(maxed, 5)],
		]
		for scale in scales:
			print("=== TORRE progressao escala %.2f ===" % scale)
			for row in prog:
				var info: Dictionary = GameData.tower_floor(int(row[0]))
				_run("TorreProg %d %s x%.2f" % [row[0], info["kind"], scale],
					row[1], info["enemies"],
					_tower_opts(info, row[1], int(row[2]), row[3], scale))
		for scale in scales:
			print("=== TORRE maxada sem evo escala %.2f ===" % scale)
			for f in [40, 50, 55, 60, 64, 65, 70, 75, 79, 80, 85, 89, 90, 95, 99, 100, 105, 110]:
				var info2: Dictionary = GameData.tower_floor(f)
				_run("Torre %d %s x%.2f" % [f, info2["kind"], scale], maxed,
					info2["enemies"],
					_tower_opts(info2, maxed, 20, _stars(maxed, 5), scale))
		for scale in scales:
			print("=== TORRE evo3 escala %.2f ===" % scale)
			for f in [100, 105, 110, 115, 120, 125, 130, 135, 140, 145, 150]:
				var info3: Dictionary = GameData.tower_floor(f)
				var o: Dictionary = _tower_opts(info3, maxed, 20, _stars(maxed, 5), scale)
				o["player_evolutions"] = {"hero_gokun_is": 3, "hero_escanoro": 3,
					"hero_saito": 3}
				_run("TorreEvo3 %d %s x%.2f" % [f, info3["kind"], scale], maxed,
					info3["enemies"], o)
	if mode in ["all", "contra"]:
		var info65: Dictionary = GameData.tower_floor(65)
		for scale in scales:
			print("=== CONTRA 65 escala %.2f ===" % scale)
			for t in [["hero_goji", "hero_meliodo", "hero_toran"],
					["hero_gokun_is", "hero_escanoro", "hero_saito"],
					["hero_aizeno", "hero_luna", "hero_kaito"]]:
				_run("65 %s x%.2f" % [str(t), scale], t, info65["enemies"],
					_tower_opts(info65, t, 20, _stars(t, 2), scale))
	if mode in ["all", "cap"]:
		var chapter_teams: Dictionary = {
			4: [["hero_toran", "hero_goji", "hero_gokun"], 12],
			5: [["hero_escanoro", "hero_renjiro", "hero_acer"], 14],
			6: [["hero_ichiro", "hero_gokun", "hero_toran"], 15],
			7: [["hero_meliodo", "hero_escanoro", "hero_gokun"], 17],
			8: [["hero_gokun_is", "hero_toran", "hero_goji"], 18],
			9: [["hero_gokun_is", "hero_escanoro", "hero_saito"], 20],
		}
		for scale in scales:
			print("=== CAP sem estrelas escala %.2f ===" % scale)
			for cap in [4, 5, 6, 7, 8, 9]:
				for suffix in ["_1", "_2", "_3", "_boss"]:
					var node_id: String = "cap%d%s" % [cap, suffix]
					var node: Dictionary = GameData.chapter_node(node_id)
					var t2: Array = chapter_teams[cap][0]
					_run("%s sem* x%.2f" % [node_id, scale], t2, node["enemies"],
						{"enemy_mult": float(node["mult"]) * scale,
						"enemy_mults": _scaled(node.get("enemy_mults", []), scale),
						"enemy_elites": node.get("enemy_elites", []),
						"enemy_level": int(node["level"]),
						"player_levels": _levels(t2, int(chapter_teams[cap][1])),
						"player_stars": {}, "player_relics": {}})
		for scale in scales:
			print("=== CAP boss 3 estrelas+reliquias escala %.2f ===" % scale)
			for cap in [5, 6, 7, 8, 9]:
				var node_id2: String = "cap%d_boss" % cap
				var node2: Dictionary = GameData.chapter_node(node_id2)
				var t3: Array = chapter_teams[cap][0]
				_run("%s c/3* x%.2f" % [node_id2, scale], t3, node2["enemies"],
					{"enemy_mult": float(node2["mult"]) * scale,
					"enemy_mults": _scaled(node2.get("enemy_mults", []), scale),
					"enemy_elites": node2.get("enemy_elites", []),
					"enemy_level": int(node2["level"]),
					"player_levels": _levels(t3, int(chapter_teams[cap][1])),
					"player_stars": _stars(t3, 3),
					"player_relics": {"hero_gokun": "relic_pedra",
						"hero_escanoro": "relic_amuleto", "hero_gokun_is": "relic_furia",
						"hero_saito": "relic_elo", "hero_toran": "relic_vento"}})
	quit(0)
