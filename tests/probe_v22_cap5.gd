extends SceneTree
## Probe v2.2: parede cap5 do trio inicial, MESMO metodo/seeds do
## probe da Rodada 7 (itens revive/cura, seeds 2026122901+r*104729,
## 120 runs): mult antigo 1.56 x mult atual do no.
const GameData = preload("res://src/data/game_data.gd")
const BattleCore = preload("res://src/core/battle_core.gd")

func _initialize() -> void:
	var node: Dictionary = GameData.chapter_node("cap5_boss")
	var team: Array = ["hero_gokun", "hero_naruko", "hero_ichiro"]
	for mult in [1.56, 1.48, 1.47, 1.45, 1.42, 1.40, 1.36]:
		for stars in [0, 3]:
			var wins: int = 0
			var runs: int = 120
			for r in runs:
				var b: RefCounted = BattleCore.new()
				var levels: Dictionary = {}
				var star_map: Dictionary = {}
				for h in team:
					levels[String(h)] = 14
					star_map[String(h)] = stars
				var scaled_mults: Array = []
				for m in node.get("enemy_mults", []):
					scaled_mults.append(float(m) * mult / float(node["mult"]))
				b.setup(team, node["enemies"].duplicate(),
					2026122901 + r * 104729,
					{"synergy": true, "enemy_mult": mult,
					"enemy_mults": scaled_mults,
					"enemy_elites": node.get("enemy_elites", []),
					"enemy_level": int(node["level"]),
					"player_levels": levels, "player_stars": star_map,
					"player_relics": {}})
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
						result = b.apply_action(String(cur["uid"]),
							String(choice["kind"]), String(choice["target_uid"]))
					if not bool(result["ok"]):
						b.apply_action(String(cur["uid"]), "basic", "")
				if String(b.winner) == "player":
					wins += 1
			print("cap5_boss mult %.2f trio inicial nv14 %d estrelas: %.1f%% (%d/%d)" % [
				mult, stars, 100.0 * wins / runs, wins, runs])
	quit(0)
