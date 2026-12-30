extends SceneTree
## Probe Rodada 1 (frente Balanceamento): curva fina da Torre IA x IA.
## - progressao plausivel a cada 5 andares (equipe/nivel/estrelas sobem);
## - equipe fixa maxada nos andares 15-60 (isola a curva do andar);
## - contra elemental vs equipe desfavorecida no andar 20.
## Rodar: godot --headless --path . --script res://tests/probe_rodada1_balance.gd

const GameData = preload("res://src/data/game_data.gd")
const BattleCore = preload("res://src/core/battle_core.gd")

const RUNS: int = 80
const ACTION_SECONDS: Dictionary = {
	"player_basic": 4.0, "player_special": 4.6, "player_ultimate": 6.0,
	"player_defend": 3.4, "player_item": 3.8, "enemy_basic": 1.6,
	"enemy_special": 2.1, "enemy_ultimate": 3.6, "enemy_defend": 1.2,
}
const RELICS: Dictionary = {"hero_gokun": "relic_pedra",
	"hero_toran": "relic_vento", "hero_gokun_is": "relic_furia",
	"hero_escanoro": "relic_amuleto", "hero_saito": "relic_elo"}


func _initialize() -> void:
	print("=== PROBE TORRE (%d seeds) ===" % RUNS)
	var prog: Array = [
		[5, ["hero_gokun", "hero_naruko", "hero_ichiro"], 6, {"hero_gokun": 1}],
		[10, ["hero_toran", "hero_gokun", "hero_naruko"], 8,
			{"hero_gokun": 1, "hero_naruko": 1}],
		[15, ["hero_toran", "hero_goji", "hero_gokun"], 10,
			{"hero_gokun": 2, "hero_toran": 1}],
		[20, ["hero_toran", "hero_goji", "hero_gokun"], 12,
			{"hero_toran": 2, "hero_goji": 2, "hero_gokun": 3}],
		[25, ["hero_gokun_is", "hero_toran", "hero_goji"], 14,
			{"hero_toran": 2, "hero_goji": 2}],
		[30, ["hero_gokun_is", "hero_toran", "hero_goji"], 16,
			{"hero_gokun_is": 1, "hero_toran": 3, "hero_goji": 3}],
		[35, ["hero_gokun_is", "hero_escanoro", "hero_saito"], 18,
			{"hero_gokun_is": 2, "hero_escanoro": 1, "hero_saito": 1}],
		[40, ["hero_gokun_is", "hero_escanoro", "hero_saito"], 20,
			{"hero_gokun_is": 3, "hero_escanoro": 2, "hero_saito": 2}],
		[45, ["hero_gokun_is", "hero_escanoro", "hero_saito"], 20,
			{"hero_gokun_is": 4, "hero_escanoro": 4, "hero_saito": 4}],
		[50, ["hero_gokun_is", "hero_escanoro", "hero_saito"], 20,
			{"hero_gokun_is": 5, "hero_escanoro": 5, "hero_saito": 5}],
		[60, ["hero_gokun_is", "hero_escanoro", "hero_saito"], 20,
			{"hero_gokun_is": 5, "hero_escanoro": 5, "hero_saito": 5}],
	]
	for row in prog:
		_tower(int(row[0]), row[1], int(row[2]), row[3], "prog")
	print("-- equipe fixa maxada (curva pura do andar) --")
	var fixed: Array = ["hero_gokun_is", "hero_escanoro", "hero_saito"]
	var fixed_stars: Dictionary = {"hero_gokun_is": 5, "hero_escanoro": 5,
		"hero_saito": 5}
	for f in [15, 20, 24, 25, 30, 34, 35, 40, 44, 45, 50, 54, 55, 60]:
		_tower(f, fixed, 20, fixed_stars, "fixa")
	print("-- andar 20: desfavorecida vs contra elemental --")
	_tower(20, ["hero_toran", "hero_goji", "hero_gokun"], 12,
		{"hero_toran": 2, "hero_goji": 2, "hero_gokun": 3}, "desfav")
	_tower(20, ["hero_luna", "hero_rufio", "hero_kaito"], 12,
		{"hero_luna": 2, "hero_rufio": 2, "hero_kaito": 2}, "contra")
	quit(0)


func _levels(team: Array, level: int) -> Dictionary:
	var d: Dictionary = {}
	for h in team:
		d[String(h)] = level
	return d


func _tower(floor_number: int, team: Array, level: int, stars: Dictionary,
		tag: String) -> void:
	var info: Dictionary = GameData.tower_floor(floor_number)
	var out: Dictionary = _run(team, info["enemies"],
		{"enemy_mult": float(info["mult"]), "enemy_mults": info["enemy_mults"],
		"enemy_elites": info["enemy_elites"], "item_bonus": info["item_bonus"],
		"floor_event": String((info["event"] as Dictionary).get("id", "")),
		"enemy_level": int(info["level"]),
		"player_levels": _levels(team, level), "player_stars": stars,
		"player_relics": RELICS})
	print("Torre %-3d %-6s %-15s mult %.2f vitoria %5.1f%% rod %4.1f HPsobra %3.0f%% %.2fmin" % [
		floor_number, tag, String(info["kind"]), float(info["mult"]),
		out["win"], out["rounds"], out["hp"] * 100.0, out["minutes"]])


func _run(team: Array, enemies: Array, opts: Dictionary) -> Dictionary:
	opts["synergy"] = true
	var wins: int = 0
	var rounds: float = 0.0
	var hp_left: float = 0.0
	var seconds: float = 0.0
	for r in RUNS:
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
	return {"win": 100.0 * float(wins) / float(RUNS),
		"rounds": rounds / RUNS, "hp": hp_left / RUNS,
		"minutes": seconds / RUNS / 60.0}
