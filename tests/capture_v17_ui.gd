extends SceneTree
## Capturas da frente UI v1.7: batalha sem corte em 16:9/20:9/4:3,
## kit placa-lamina (hub/config/invocacao/batalha), itens, elite,
## cut-in sem duplicar (heroi e inimigo) e impacto.
##   xvfb-run -a godot --path . --resolution 1280x720 \
##     --script res://tests/capture_v17_ui.gd

const OUT_DIR: String = "/home/hatch/workspace/jogo-profissional/v1.7/capturas-ui"
const GameData = preload("res://src/data/game_data.gd")


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	root.size = Vector2i(1280, 720)
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Control = scene.instantiate()
	root.add_child(main)
	await _wait(0.4)
	main.save.data["chosen_hero_id"] = "hero_gokun"
	main.save.data["roster"] = []
	for hero_id in GameData.HEROES.keys():
		if bool(GameData.HEROES[hero_id].get("summonable", false)):
			main.save.data["roster"].append(String(hero_id))
	main.save.data["team"] = ["hero_gokun", "hero_naruko", "hero_ichiro"]
	main.save.data["crystals"] = 500
	main.save.data["wins"] = 14
	main.save.data["losses"] = 2
	main.save.data["cleared_nodes"] = {"cap1_1": true, "cap1_2": true,
		"cap1_3": true, "cap1_boss": true}
	main.save.data["tutorial_done"] = true
	main.save.data["battle_speed"] = 1
	main.save.data["seen_dialogues"] = {"torre_intro": true}

	main.show_hub()
	await _wait(0.9)
	await _capture("hub-kit.png")
	main.show_settings()
	await _wait(0.8)
	await _capture("configuracoes-audio.png")
	main.show_summon()
	await _wait(0.8)
	await _capture("invocacao-kit.png")

	# Batalha sem corte nas tres proporcoes + metricas no log.
	main.show_battle()
	await _wait(1.0)
	_print_layout(main, "16:9")
	await _capture("batalha-16x9.png")
	root.size = Vector2i(1600, 720)
	await _wait(0.9)
	_print_layout(main, "20:9")
	await _capture("batalha-20x9.png")
	root.size = Vector2i(1280, 960)
	await _wait(0.9)
	_print_layout(main, "4:3")
	await _capture("batalha-4x3.png")
	root.size = Vector2i(1280, 720)
	await _wait(0.7)

	# Submenu de itens (placa VOLTAR do kit + itens dinamicos).
	main._items_open = true
	main._refresh_battle()
	await _wait(0.6)
	await _capture("batalha-itens.png")
	main._items_open = false

	# Batalha da Torre com elite.
	main.save.data["tower_best"] = 24
	main.save.data["tower_floor"] = 25
	main._start_tower_battle()
	await _wait(1.1)
	_print_layout(main, "elite")
	await _capture("batalha-torre-elite.png")

	# Cut-in do heroi (sem duplicar, inimigo inteiro) + impacto.
	await _ultimate_captures(main, "hero_gokun", true,
		"ultimate-cutin-gokun.png", "ultimate-impacto-gokun.png")
	# Cut-in do inimigo da frente (entra pela direita, titulo a esquerda).
	await _ultimate_captures(main, "", false,
		"ultimate-cutin-inimigo.png", "")
	print("CAPTURAS V1.7 UI OK em ", OUT_DIR)
	quit(0)


func _print_layout(main: Control, label: String) -> void:
	var panel_top: float = main._action_panel.get_global_rect().position.y
	var worst_feet: float = 0.0
	var worst_body_bottom: float = 0.0
	var highest_plate: float = 99999.0
	for uid in main.card_nodes:
		var node: Control = main.card_nodes[uid]
		worst_feet = maxf(worst_feet, node.hero_home_feet_global().y)
		var hero: Control = node.hero_node()
		var rect: Rect2 = hero.drawn_idle_rect()
		worst_body_bottom = maxf(worst_body_bottom,
			hero.global_position.y + rect.end.y)
		highest_plate = minf(highest_plate, node.global_position.y + 34.0)
	print("LAYOUT ", label, " view=", main.get_viewport_rect().size,
		" painel_top=", panel_top, " pes_mais_baixos=", worst_feet,
		" corpo_mais_baixo=", worst_body_bottom,
		" placa_mais_alta=", highest_plate)


func _ultimate_captures(main: Control, hero_id: String, player: bool,
		cutin_file: String, impact_file: String) -> void:
	main.show_battle()
	await _wait(0.9)
	var actor_uid: String = ""
	for c in main.battle.combatants:
		c["hp"] = int(c["max_hp"]) * 4
		c["max_hp"] = int(c["max_hp"]) * 4
		var is_actor: bool = String(c["hero_id"]) == hero_id if player \
			else String(c["team"]) == "enemy" and int(c["slot"]) == 0
		if is_actor:
			actor_uid = String(c["uid"])
			main.battle.current_uid = actor_uid
			c["energy"] = 100
	main.battle_busy = false
	main._refresh_battle()
	await _wait(0.3)
	if player:
		main._on_player_action("ultimate")
	else:
		main.battle_busy = false
		main._acting_uid = actor_uid
		main._run_enemy_turns()
	var cutin_guard: int = 0
	while not main.vfx.cutin_active() and cutin_guard < 100:
		cutin_guard += 1
		await _wait(0.05)
	await _wait(0.42)
	await _capture(cutin_file)
	if impact_file != "":
		var guard: int = 0
		while not main._ult_impact_done and guard < 140:
			guard += 1
			await _wait(0.05)
		await _wait(0.16)
		await _capture(impact_file)
	var guard2: int = 0
	while (main._ult_active or main.battle_busy) and guard2 < 200:
		guard2 += 1
		await _wait(0.05)
	await _wait(0.4)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _capture(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = OUT_DIR + "/" + file_name
	var err: Error = image.save_png(path)
	print("captura ", path, " ", image.get_size(), " err=", err)
