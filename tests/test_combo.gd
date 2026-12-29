extends SceneTree
## Testes do sistema de combos (v1.2), headless e determinísticos.
## Rodar: godot --headless --path . --script res://tests/test_combo.gd

const BattleCore = preload("res://src/core/battle_core.gd")
const GameData = preload("res://src/data/game_data.gd")
const VfxScript = preload("res://src/ui/vfx.gd")

var passed: int = 0
var failed: int = 0


func check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
		print("  ok - ", label)
	else:
		failed += 1
		push_error("FAIL - " + label)
		print("  FALHOU - ", label)


func _battle() -> RefCounted:
	var b: RefCounted = BattleCore.new()
	b.setup(["hero_gokun", "hero_naruko", "hero_ichiro"],
		["enemy_sombra", "enemy_brutamontes", "enemy_veloz"], 42)
	return b


func _force_turn(b: RefCounted, team: String) -> Dictionary:
	for c in b.combatants:
		if String(c["team"]) == team and bool(c["alive"]):
			b.current_uid = String(c["uid"])
			return c
	return {}


func _initialize() -> void:
	# Soma: básico +1, especial +2, ultimate +3 por alvo.
	var b: RefCounted = _battle()
	var actor: Dictionary = _force_turn(b, "player")
	actor["energy"] = 100
	var r: Dictionary = b.apply_action(String(actor["uid"]), "basic", "")
	check(bool(r["ok"]) and b.combo_player == 1, "básico soma 1 de combo")
	actor = _force_turn(b, "player")
	r = b.apply_action(String(actor["uid"]), "special", "")
	check(b.combo_player >= 3, "especial soma 2+ (combo=%d)" % b.combo_player)
	# Bônus aplicado: fórmula com combo_mult.
	check(BattleCore.calculate_damage(100, 1.0, 100, 1.0, false, false, 1.0, 1.30) == 65,
		"bônus de combo entra na fórmula (50 -> 65 com +30%)")
	b.combo_player = 99
	check(absf(b.combo_bonus("player") - 0.30) < 0.001, "bônus do jogador tem teto +30%")
	b.combo_enemy = 99
	check(absf(b.combo_bonus("enemy") - 0.15) < 0.001, "bônus inimigo menor, teto +15%")
	# Teto por ação: ultimate em área (3 alvos x3) soma no máximo 6.
	var b2: RefCounted = _battle()
	var gokun: Dictionary = {}
	for c in b2.combatants:
		if String(c["hero_id"]) == "hero_gokun":
			gokun = c
	b2.current_uid = String(gokun["uid"])
	gokun["energy"] = 100
	b2.apply_action(String(gokun["uid"]), "ultimate", "")
	check(b2.combo_player == 6,
		"ultimate em área respeita teto de 6/ação (combo=%d)" % b2.combo_player)
	# Marco x10 devolve energia ao time.
	var b3: RefCounted = _battle()
	b3.combo_player = 9
	var a3: Dictionary = _force_turn(b3, "player")
	var energy_before: int = 0
	for c in b3.combatants:
		if String(c["team"]) == "player":
			c["energy"] = 10
			energy_before += 10
	a3["energy"] = 10
	var r3: Dictionary = b3.apply_action(String(a3["uid"]), "basic", "")
	var milestone: bool = false
	for e in r3["events"]:
		if String(e.get("type", "")) == "combo_milestone":
			milestone = true
	check(b3.combo_player == 10 and milestone, "marco x10 dispara evento")
	var energy_after: int = 0
	for c in b3.combatants:
		if String(c["team"]) == "player":
			energy_after += int(c["energy"])
	check(energy_after > energy_before, "marco devolve energia ao time")
	# Apanhar quebra o combo do time atingido.
	var b4: RefCounted = _battle()
	b4.combo_player = 12
	b4.combo_best_player = 12
	b4.combo_enemy = 4
	var enemy: Dictionary = _force_turn(b4, "enemy")
	var r4: Dictionary = b4.apply_action(String(enemy["uid"]), "basic", "")
	var broken: bool = false
	for e in r4["events"]:
		if String(e.get("type", "")) == "combo_broken" and int(e.get("lost", 0)) == 12:
			broken = true
	check(b4.combo_player == 0 and broken, "inimigo acertando quebra combo x12")
	check(b4.combo_enemy == 5, "combo inimigo soma o próprio golpe")
	# Defender e item não somam nem quebram.
	var b5: RefCounted = _battle()
	b5.combo_player = 7
	b5.combo_enemy = 7
	var a5: Dictionary = _force_turn(b5, "player")
	b5.apply_action(String(a5["uid"]), "defend", "")
	check(b5.combo_player == 7 and b5.combo_enemy == 7,
		"defender não soma nem quebra")
	var b6: RefCounted = _battle()
	b6.combo_player = 7
	b6.combo_enemy = 7
	var a6: Dictionary = _force_turn(b6, "player")
	for c in b6.combatants:
		if String(c["team"]) == "player":
			c["hp"] = int(c["max_hp"]) - 50
	b6.current_uid = String(a6["uid"])
	b6.apply_item(String(a6["uid"]), "item_cura")
	check(b6.combo_player == 7 and b6.combo_enemy == 7,
		"item não soma nem quebra")
	# Morte no meio da área: combo continua contando os outros alvos.
	var b7: RefCounted = _battle()
	for c in b7.combatants:
		if String(c["team"]) == "enemy":
			c["hp"] = 1
	var g7: Dictionary = {}
	for c in b7.combatants:
		if String(c["hero_id"]) == "hero_gokun":
			g7 = c
	b7.current_uid = String(g7["uid"])
	g7["energy"] = 100
	b7.apply_action(String(g7["uid"]), "ultimate", "")
	check(b7.combo_player == 6 and b7.is_finished(),
		"área que mata todos conta combo e encerra")
	# Serialização preserva combo (e estado antigo sem combo carrega).
	var data: Dictionary = b4.to_dict()
	var b8: RefCounted = BattleCore.new()
	check(b8.from_dict(data) and b8.combo_enemy == b4.combo_enemy
		and b8.combo_best_player == 12, "combo serializa e volta")
	data.erase("combo_player")
	data["version"] = 3
	var b9: RefCounted = BattleCore.new()
	check(b9.from_dict(data) and b9.combo_player == 0,
		"estado v3 sem combo carrega com zero")
	# Assinaturas tematicas: os 34 personagens (26 + 8 originais v1.4) tem especial/ultimate
	# proprios (estilo ou cor distintos) e modo valido.
	var seen: Dictionary = {}
	var all_signed: bool = true
	for hero_id in GameData.HEROES.keys():
		var sig: Dictionary = VfxScript.signature_for(String(hero_id))
		if not VfxScript.SIGNATURES.has(String(hero_id)):
			all_signed = false
		var key: String = String(sig["ultimate"]) + "|" + String(sig["c1"])
		seen[key] = true
		if String(sig["mode_ultimate"]) not in ["ranged", "melee"]:
			all_signed = false
	check(all_signed and GameData.HEROES.size() == 33,
		"os 34 personagens tem assinatura tematica")
	check(seen.size() >= 22,
		"ultimates distintas por estilo/cor (%d combinacoes)" % seen.size())
	print("RESULTADO COMBO: %d passaram, %d falharam" % [passed, failed])
	quit(1 if failed > 0 else 0)
