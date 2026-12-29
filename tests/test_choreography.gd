extends SceneTree
## Teste da coreografia v1.1 (headless): corpo a corpo com aproximacao e
## retorno, turno so avanca depois da animacao, especial/ultimate, area
## multi-alvo, morte do alvo no meio, cancelamento (fugir) sem travar e
## botao de tela cheia presente. Nao mexe em regra: so apresentacao.
##   godot --headless --path . --script res://tests/test_choreography.gd

var _failures: int = 0
var _checks: int = 0


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if condition:
		print("  ok - ", label)
	else:
		_failures += 1
		print("  FALHOU - ", label)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _force_turn(main: Control, team: String) -> Dictionary:
	for c in main.battle.combatants:
		if String(c["team"]) == team and bool(c["alive"]):
			main.battle.current_uid = String(c["uid"])
			main.battle_busy = false
			main._refresh_battle()
			return c
	return {}


func _initialize() -> void:
	root.size = Vector2i(1280, 720)
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Control = scene.instantiate()
	root.add_child(main)
	await _wait(0.4)
	main.save.data["chosen_hero_id"] = "hero_gokun"
	main.save.data["roster"] = ["hero_gokun", "hero_naruko", "hero_ichiro"]
	main.save.data["team"] = ["hero_gokun", "hero_naruko", "hero_ichiro"]
	main.save.data["tutorial_done"] = true
	main.save.data["battle_speed"] = 2
	_check(main._fs_button != null, "botao de tela cheia presente")
	_check(main._fullscreen_supported(), "fullscreen suportado/fallback ok")

	# --- Basico do heroi: avanca, bate, volta; turno so depois.
	main.show_battle()
	await _wait(0.5)
	var hero: Dictionary = _force_turn(main, "player")
	var hero_node: Control = main.card_nodes[String(hero["uid"])]
	var home_feet: Vector2 = hero_node.hero_home_feet_global()
	var target_uid: String = main.selected_target_uid
	var target_node: Control = main.card_nodes[target_uid]
	var target_feet: Vector2 = target_node.hero_home_feet_global()
	main._on_player_action("basic")
	await _wait(0.35) # preparacao + dash (2x)
	var moved_feet: Vector2 = hero_node.feet_global()
	_check(moved_feet.x > home_feet.x + 120.0,
		"heroi avancou ate perto do alvo (%.0f -> %.0f)" % [home_feet.x, moved_feet.x])
	_check(moved_feet.x < target_feet.x - 40.0,
		"heroi nao sobrepos o inimigo (gap %.0f)" % (target_feet.x - moved_feet.x))
	_check(main.battle_busy, "turno travado durante a animacao")
	await _wait(2.2)
	_check(not hero_node.is_moved(), "heroi voltou a posicao original")
	_check(hero_node.feet_global().distance_to(home_feet) < 3.0,
		"pes de volta em casa apos o retorno")
	_check(Engine.time_scale == 1.0, "hit-stop nao vazou (time_scale=1)")

	# --- Basico do inimigo: mesmo fluxo, espelhado.
	main.show_battle()
	await _wait(0.5)
	var enemy: Dictionary = _force_turn(main, "enemy")
	var enemy_node: Control = main.card_nodes[String(enemy["uid"])]
	var enemy_home: Vector2 = enemy_node.hero_home_feet_global()
	# Simula a acao do inimigo pela mesma coreografia da IA.
	main.battle_busy = true
	var result: Dictionary = main.battle.apply_action(
		String(enemy["uid"]), "basic", String(_force_turn_peek(main, "player")))
	main._acting_uid = String(enemy["uid"])
	var fx_done: Array = [false]
	_play_and_flag(main, result["events"], "basic", fx_done)
	await _wait(0.35)
	_check(enemy_node.feet_global().x < enemy_home.x - 120.0,
		"inimigo avancou ate perto do heroi")
	await _wait(2.4)
	_check(fx_done[0], "coreografia do inimigo concluiu")
	_check(enemy_node.feet_global().distance_to(enemy_home) < 3.0,
		"inimigo voltou a posicao original")
	main.battle_busy = false

	# --- Especial em 1 alvo + ultimate em area (multi-alvo).
	main.show_battle()
	await _wait(0.5)
	var hero2: Dictionary = _force_turn(main, "player")
	hero2["energy"] = 100
	var hero2_node: Control = main.card_nodes[String(hero2["uid"])]
	var home2: Vector2 = hero2_node.hero_home_feet_global()
	main._refresh_battle()
	main._on_player_action("special")
	await _wait(3.0)
	_check(hero2_node.feet_global().distance_to(home2) < 3.0,
		"especial: voltou para casa")
	hero2 = _force_turn(main, "player")
	hero2["energy"] = 100
	main._refresh_battle()
	var hp_before: int = 0
	for c in main.battle.combatants:
		if String(c["team"]) == "enemy":
			hp_before += int(c["hp"])
	main._on_player_action("ultimate")
	await _wait(0.7) # cut-in
	main.vfx.skip_cutin()
	await _wait(4.0)
	var hp_after: int = 0
	for c in main.battle.combatants:
		if String(c["team"]) == "enemy":
			hp_after += int(c["hp"])
	_check(hp_after < hp_before, "ultimate em area acertou o grupo")
	_check(hero2_node.feet_global().distance_to(home2) < 3.0,
		"ultimate: voltou para casa")
	_check(main._battle_root.scale == Vector2.ONE, "camera voltou ao normal")

	# --- Morte do alvo no meio: nao trava, atacante volta.
	main.show_battle()
	await _wait(0.5)
	var hero3: Dictionary = _force_turn(main, "player")
	for c in main.battle.combatants:
		if String(c["team"]) == "enemy":
			c["hp"] = 1
	var hero3_node: Control = main.card_nodes[String(hero3["uid"])]
	var home3: Vector2 = hero3_node.hero_home_feet_global()
	main._refresh_battle()
	main._on_player_action("basic")
	await _wait(3.0)
	_check(hero3_node.feet_global().distance_to(home3) < 3.0,
		"alvo morreu no golpe e o atacante voltou")

	# --- Cancelamento: fugir no meio do dash nao trava nem vaza zoom.
	main.show_battle()
	await _wait(0.5)
	var hero4: Dictionary = _force_turn(main, "player")
	hero4["energy"] = 100
	main._refresh_battle()
	main._on_player_action("ultimate")
	await _wait(0.5)
	main.vfx.skip_cutin()
	await _wait(0.25)
	main.battle_generation += 1
	main.show_hub()
	await _wait(1.2)
	_check(Engine.time_scale == 1.0, "cancelamento: time_scale restaurado")
	_check(main.vfx.scale == Vector2.ONE, "cancelamento: zoom resetado")
	_check(main.screen_root.position == Vector2.ZERO,
		"cancelamento: shake nao vazou")

	print("COREOGRAFIA: %d passaram, %d falharam" % [_checks - _failures, _failures])
	quit(1 if _failures > 0 else 0)


func _force_turn_peek(main: Control, team: String) -> String:
	for c in main.battle.combatants:
		if String(c["team"]) == team and bool(c["alive"]):
			return String(c["uid"])
	return ""


func _play_and_flag(main: Control, events: Array, kind: String,
		flag: Array) -> void:
	await main._play_events_fx(events, kind, main.battle_generation)
	flag[0] = true
