extends SceneTree
## Capturas da v1.3: batalha neo-fantasy em varias proporcoes (prova do
## corte de tela), ultimates tematicas no meio do efeito, combo alto com
## BREAK, hub/colecao na identidade nova e portrait pedindo girar.
##   xvfb-run -a godot --path . --resolution 1280x720 \
##     --script res://tests/capture_v14.gd

const OUT_DIR: String = "/home/hatch/workspace/jogo-profissional/v1.5/capturas"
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
	main.show_hub()
	await _wait(0.7)
	await _capture("hub.png")
	main.show_chapters()
	await _wait(0.8)
	await _capture("capitulos.png")
	main.save.data["tower_floor"] = 9
	main.save.data["tower_best"] = 8
	main.show_tower()
	await _wait(0.8)
	await _capture("torre.png")
	main.show_summon()
	await _wait(0.8)
	await _capture("invocacao.png")
	# Cerimonia de cartas: verso com brilho, depois virada.
	main._on_summon(10)
	await _wait(0.75)
	await _capture("cartas-suspense.png")
	await _wait(1.6)
	await _capture("cartas-viradas.png")
	await _wait(2.2)
	await _capture("invocacao-x10.png")
	main.show_collection()
	await _wait(0.8)
	await _capture("colecao.png")
	# Dialogo v1.5: fala completa + toque avanca (bug do Felipe).
	main.show_hub()
	await _wait(0.5)
	main.show_dialogue("intro")
	await _wait(2.5)
	await _capture("dialogo.png")
	main._dialogue_tap()
	await _wait(2.5)
	await _capture("dialogo-2.png")
	main._dialogue_queue.clear()
	main._next_dialogue_line()
	# Hub em 20:9 (moto g05) e 4:3: nada cortado, abas visiveis.
	root.size = Vector2i(1600, 720)
	main.show_hub()
	await _wait(0.9)
	await _capture("hub-20x9.png")
	root.size = Vector2i(1280, 960)
	main.show_hub()
	await _wait(0.9)
	await _capture("hub-4x3.png")
	root.size = Vector2i(1280, 720)
	await _wait(0.5)
	# Batalha nas proporcoes: 16:9, 20:9 (moto g05), 19.5:9, 4:3.
	main.show_battle()
	await _wait(0.9)
	main.battle.combo_player = 7
	main._refresh_battle()
	await _wait(0.4)
	await _capture("batalha-16x9.png")
	root.size = Vector2i(1600, 720)
	await _wait(0.9)
	await _capture("batalha-20x9.png")
	root.size = Vector2i(1560, 720)
	await _wait(0.9)
	await _capture("batalha-19x9.png")
	root.size = Vector2i(1280, 960)
	await _wait(0.9)
	await _capture("batalha-4x3.png")
	root.size = Vector2i(1280, 720)
	await _wait(0.9)
	# Batalha com os refeitos (Mira/Zara/Kaito) em campo.
	main.save.data["team"] = ["hero_mira", "hero_zara", "hero_kaito"]
	main.show_battle()
	await _wait(1.0)
	await _capture("batalha-novos.png")
	main.save.data["team"] = ["hero_gokun", "hero_naruko", "hero_ichiro"]
	main.show_battle()
	await _wait(0.9)
	# Combo alto com BREAK.
	main.battle.combo_player = 24
	main.battle.combo_enemy = 5
	main._refresh_battle()
	main.vfx.float_text(Vector2(640, 470), "BREAK! x20",
		Color.html("#ff2e3e"), 46)
	await _wait(0.25)
	await _capture("combo-break.png")
	# Ultimates tematicas no meio do efeito (cut-in pulado p/ encurtar).
	await _ultimate_capture(main, "hero_gokun", "ultimate-gokun-feixe.png")
	await _ultimate_capture(main, "hero_naruko", "ultimate-naruko.png")
	await _ultimate_capture(main, "hero_ichiro", "ultimate-ichiro.png")
	# Portrait pedindo girar.
	root.size = Vector2i(720, 1280)
	await _wait(0.8)
	await _capture("retrato-vire-o-celular.png")
	root.size = Vector2i(1280, 720)
	await _wait(0.4)
	print("CAPTURAS V1.5 OK em ", OUT_DIR)
	quit(0)


func _ultimate_capture(main: Control, hero_id: String, file_name: String) -> void:
	main.show_battle()
	await _wait(0.8)
	for c in main.battle.combatants:
		c["hp"] = int(c["max_hp"]) * 3
		c["max_hp"] = int(c["max_hp"]) * 3
		if String(c["hero_id"]) == hero_id:
			main.battle.current_uid = String(c["uid"])
			c["energy"] = 100
	main.battle_busy = false
	main._refresh_battle()
	await _wait(0.3)
	main._on_player_action("ultimate")
	await _wait(0.25)
	main.vfx.skip_cutin()
	# Espera a assinatura disparar de verdade (forma nao-carga no VFX).
	var guard: int = 0
	while guard < 90:
		guard += 1
		var fired: bool = false
		for shape in main.vfx._shapes:
			if String(shape["kind"]) != "charge":
				fired = true
		if fired:
			break
		await _wait(0.05)
	await _wait(0.20)
	await _capture(file_name)
	await _wait(2.2)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _capture(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = OUT_DIR + "/" + file_name
	var err: Error = image.save_png(path)
	print("captura ", path, " ", image.get_size(), " err=", err)
