extends SceneTree
## Capturas da v1.6: selecao nova (roster rolavel + preview grande),
## Torre infinita (marco/elite), batalha com botoes de padding padrao,
## ultimate cinematografica (cut-in e impacto) e configuracoes de audio.
##   xvfb-run -a godot --path . --resolution 1280x720 \
##     --script res://tests/capture_v16.gd

const OUT_DIR: String = "/home/hatch/workspace/jogo-profissional/v1.6/capturas"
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
	main.save.data["crystals"] = 260
	main.save.data["wins"] = 14
	main.save.data["losses"] = 2
	main.save.data["cleared_nodes"] = {"cap1_1": true, "cap1_2": true,
		"cap1_3": true, "cap1_boss": true}
	main.save.data["tutorial_done"] = true
	main.save.data["battle_speed"] = 1
	main.save.data["seen_dialogues"] = {"torre_intro": true}

	# Selecao nova: heroi largo no preview (prova de nao-corte).
	main.show_collection()
	await _wait(0.8)
	main._on_collection_tap("hero_shinigami_aprendiz")
	await _wait(0.8)
	await _capture("selecao-nova.png")
	main._on_collection_tap("hero_gokun")
	await _wait(0.8)
	await _capture("selecao-gokun.png")
	# Selecao em 20:9 (moto g05) e 4:3.
	root.size = Vector2i(1600, 720)
	await _wait(0.9)
	await _capture("selecao-20x9.png")
	root.size = Vector2i(1280, 960)
	await _wait(0.9)
	await _capture("selecao-4x3.png")
	root.size = Vector2i(1280, 720)
	await _wait(0.5)

	# Torre: andar de marco 25 (elite + bonus) e andar comum subindo.
	main.save.data["tower_best"] = 24
	main.save.data["tower_floor"] = 25
	main.save.data["tower_milestones"] = {"10": true}
	main.show_tower()
	await _wait(0.8)
	await _capture("torre-marco25.png")
	main.save.data["tower_best"] = 8
	main.save.data["tower_floor"] = 9
	main.show_tower()
	await _wait(0.8)
	await _capture("torre-andar9.png")

	# Hub (sprite fit) e configuracoes de audio.
	main.show_hub()
	await _wait(0.8)
	await _capture("hub.png")
	main.show_settings()
	await _wait(0.8)
	await _capture("configuracoes-audio.png")

	# Batalha com botoes: 16:9, 20:9, 4:3.
	main.show_battle()
	await _wait(1.0)
	await _capture("batalha-botoes-16x9.png")
	root.size = Vector2i(1600, 720)
	await _wait(0.9)
	await _capture("batalha-botoes-20x9.png")
	root.size = Vector2i(1280, 960)
	await _wait(0.9)
	await _capture("batalha-botoes-4x3.png")
	root.size = Vector2i(1280, 720)
	await _wait(0.6)

	# Batalha da Torre com elite destacado.
	main.save.data["tower_best"] = 24
	main.save.data["tower_floor"] = 25
	main._start_tower_battle()
	await _wait(1.1)
	await _capture("batalha-torre-elite.png")

	# Ultimate cinematografica: cut-in e impacto (Gokun), cut-in Naruko.
	await _ultimate_captures(main, "hero_gokun",
		"ultimate-cutin-gokun.png", "ultimate-impacto-gokun.png")
	await _ultimate_captures(main, "hero_naruko",
		"ultimate-cutin-naruko.png", "ultimate-impacto-naruko.png")
	print("CAPTURAS V1.6 OK em ", OUT_DIR)
	quit(0)


func _ultimate_captures(main: Control, hero_id: String,
		cutin_file: String, impact_file: String) -> void:
	main.show_battle()
	await _wait(0.9)
	for c in main.battle.combatants:
		c["hp"] = int(c["max_hp"]) * 4
		c["max_hp"] = int(c["max_hp"]) * 4
		if String(c["hero_id"]) == hero_id:
			main.battle.current_uid = String(c["uid"])
			c["energy"] = 100
	main.battle_busy = false
	main._refresh_battle()
	await _wait(0.3)
	main._on_player_action("ultimate")
	# Espera o cut-in abrir e captura no auge (slide completo),
	# sem depender do ritmo de quadros da maquina de captura.
	var cutin_guard: int = 0
	while not main.vfx.cutin_active() and cutin_guard < 80:
		cutin_guard += 1
		await _wait(0.05)
	await _wait(0.42)
	await _capture(cutin_file)
	# Espera o frame de impacto (dano entra nele) e captura o finisher.
	var guard: int = 0
	while not main._ult_impact_done and guard < 120:
		guard += 1
		await _wait(0.05)
	await _wait(0.16)
	await _capture(impact_file)
	guard = 0
	while (main._ult_active or main.battle_busy) and guard < 160:
		guard += 1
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
