extends SceneTree
## Capturas dos CENARIOS v1.9: os 10 atuais + reinos da Torre
## (andares 3/13/23/33/43/53/63/73, elite e chefao em faixas
## diferentes) + expansao (cap4, guardiao, raid, dojo) + responsivo.
##   xvfb-run -a godot --path . --resolution 1280x720 \
##     --script res://tests/capture_cenarios_v19.gd

const OUT_DIR: String = "/home/hatch/workspace/jogo-profissional/v1.9/capturas-cenarios"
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
	main.save.data["tutorial_done"] = true
	main.save.data["battle_speed"] = 1
	main.save.data["seen_dialogues"] = {
		"torre_intro": true, "cap1_boss_pre": true,
		"cap2_boss_pre": true, "cap3_boss_pre": true}

	main.show_battle()
	await _wait(1.0)
	await _capture("01-arena-classica-rapida.png")

	for node_id in ["cap1_1", "cap1_boss", "cap2_1", "cap2_boss",
			"cap3_1", "cap3_boss"]:
		main._start_chapter_battle(node_id)
		await _wait(1.0)
		await _capture("cap-%s.png" % node_id)

	# Torre: um andar comum por reino (8 faixas) + elite/chefao em
	# faixas diferentes p/ provar que herdam o reino.
	for floor_number in [3, 13, 23, 33, 43, 53, 63, 73, 5, 55, 10, 70]:
		main.save.data["tower_best"] = maxi(0, floor_number - 1)
		main.save.data["tower_floor"] = floor_number
		main._start_tower_battle()
		await _wait(1.0)
		await _capture("torre-andar%02d.png" % floor_number)

	# Expansao: troca o cenario do fundo da batalha atual (a frente
	# de conteudo ainda nao criou cap4/raid/treino).
	main.show_battle()
	await _wait(0.8)
	var bg: Node = get_first_node_in_group("arena_background")
	for scenario_id in ["cap4_cidade_suspensa", "chefao_guardiao_ceu",
			"raid_portal", "dojo_amanhecer"]:
		bg.set_scenario(scenario_id)
		await _wait(0.8)
		await _capture("expansao-%s.png" % scenario_id)

	# Responsivo: santuario em 20:9 (moto g05) e Torre em 4:3.
	root.size = Vector2i(1600, 720)
	await _wait(0.4)
	main._start_chapter_battle("cap3_1")
	await _wait(1.0)
	await _capture("cap3-santuario-20x9.png")
	root.size = Vector2i(1280, 960)
	await _wait(0.4)
	main.save.data["tower_floor"] = 43
	main._start_tower_battle()
	await _wait(1.0)
	await _capture("torre-reino-4x3.png")

	print("CAPTURAS CENARIOS V1.9 OK em ", OUT_DIR)
	quit(0)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _capture(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = OUT_DIR + "/" + file_name
	var err: Error = image.save_png(path)
	print("captura ", path, " ", image.get_size(), " err=", err)
