extends SceneTree
## Capturas v1.8: 8 novos herois (hub, invocacao, creditos, selecao,
## batalha com novos nas 3 proporcoes, cut-in Escanoro/Sasuken).
const OUT_DIR: String = "/home/hatch/workspace/jogo-profissional/v1.8/capturas"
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
	main.save.data["team"] = ["hero_escanoro", "hero_sasuken", "hero_killuo"]
	main.save.data["crystals"] = 500
	main.save.data["tutorial_done"] = true
	main.save.data["battle_speed"] = 1
	main.save.data["seen_dialogues"] = {"torre_intro": true}
	main.show_hub()
	await _wait(0.9)
	await _capture("hub-v18.png")
	main.show_summon()
	await _wait(0.8)
	await _capture("invocacao-v18.png")
	main.show_credits()
	await _wait(0.8)
	await _capture("creditos-v18.png")
	main.show_collection()
	await _wait(0.9)
	await _capture("selecao-v18.png")
	main.show_battle()
	await _wait(1.0)
	await _capture("batalha-novos-16x9.png")
	root.size = Vector2i(1600, 720)
	await _wait(0.9)
	await _capture("batalha-novos-20x9.png")
	root.size = Vector2i(1280, 960)
	await _wait(0.9)
	await _capture("batalha-novos-4x3.png")
	root.size = Vector2i(1280, 720)
	await _wait(0.7)
	await _ultimate_captures(main, "hero_escanoro", "ultimate-cutin-escanoro.png", "ultimate-impacto-escanoro.png")
	await _ultimate_captures(main, "hero_sasuken", "ultimate-cutin-sasuken.png", "")
	print("CAPTURAS V1.8 OK em ", OUT_DIR)
	quit(0)

func _ultimate_captures(main: Control, hero_id: String, cutin_file: String, impact_file: String) -> void:
	main.show_battle()
	await _wait(0.9)
	var actor_uid: String = ""
	for c in main.battle.combatants:
		c["hp"] = int(c["max_hp"]) * 4
		c["max_hp"] = int(c["max_hp"]) * 4
		if String(c["hero_id"]) == hero_id:
			actor_uid = String(c["uid"])
			main.battle.current_uid = actor_uid
			c["energy"] = 100
	main.battle_busy = false
	main._refresh_battle()
	await _wait(0.3)
	main._on_player_action("ultimate")
	var guard: int = 0
	while not main.vfx.cutin_active() and guard < 100:
		guard += 1
		await _wait(0.05)
	await _wait(0.42)
	await _capture(cutin_file)
	if impact_file != "":
		var g2: int = 0
		while not main._ult_impact_done and g2 < 140:
			g2 += 1
			await _wait(0.05)
		await _wait(0.16)
		await _capture(impact_file)
	var g3: int = 0
	while (main._ult_active or main.battle_busy) and g3 < 200:
		g3 += 1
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
