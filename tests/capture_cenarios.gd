extends SceneTree
## Capturas dos CENARIOS DE BATALHA (v1.7): uma batalha real em cada
## cenario (rapida, 3 capitulos, 3 chefoes, Torre comum/elite/chefao)
## + responsivo 20:9 e 4:3. Entrada pelos caminhos reais do jogo
## (_start_chapter_battle/_start_tower_battle/show_battle).
##   xvfb-run -a godot --path . --resolution 1280x720 \
##     --script res://tests/capture_cenarios.gd

const OUT_DIR: String = "/home/hatch/workspace/jogo-profissional/v1.7/capturas-cenarios"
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
	# Dialogos ja vistos: captura vai direto para a batalha.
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

	# Torre: comum (faixa ciano), elite, chefao e comum faixa roxa.
	for floor_number in [3, 5, 10, 23]:
		main.save.data["tower_best"] = maxi(0, floor_number - 1)
		main.save.data["tower_floor"] = floor_number
		main._start_tower_battle()
		await _wait(1.0)
		await _capture("torre-andar%02d.png" % floor_number)

	# Responsivo: santuario em 20:9 (moto g05) e topo da Torre em 4:3.
	root.size = Vector2i(1600, 720)
	await _wait(0.4)
	main._start_chapter_battle("cap3_1")
	await _wait(1.0)
	await _capture("cap3-santuario-20x9.png")
	root.size = Vector2i(1280, 960)
	await _wait(0.4)
	main.save.data["tower_floor"] = 3
	main._start_tower_battle()
	await _wait(1.0)
	await _capture("torre-topo-4x3.png")

	print("CAPTURAS CENARIOS OK em ", OUT_DIR)
	quit(0)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _capture(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = OUT_DIR + "/" + file_name
	var err: Error = image.save_png(path)
	print("captura ", path, " ", image.get_size(), " err=", err)
