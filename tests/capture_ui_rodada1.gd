extends SceneTree
## Capturas da frente UI/Batalha apos correcoes da Rodada 1 do
## Game Tester: mesmo tour do veredito + cut-in fresco + resize
## no meio da batalha. Saida em v1.9/capturas-ui-rodada1/.
##   xvfb-run -a godot --path . --resolution 1280x720 \
##     --script res://tests/capture_ui_rodada1.gd
const OUT_DIR: String = "/home/hatch/workspace/jogo-profissional/v1.9/capturas-ui-rodada1"
const GameData = preload("res://src/data/game_data.gd")

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	root.size = Vector2i(1280, 720)
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Control = scene.instantiate()
	root.add_child(main)
	await _wait(0.5)
	main.save.data["chosen_hero_id"] = "hero_gokun"
	main.save.data["roster"] = []
	for hero_id in GameData.HEROES.keys():
		if bool(GameData.HEROES[hero_id].get("summonable", false)):
			main.save.data["roster"].append(String(hero_id))
	main.save.data["team"] = ["hero_escanoro", "hero_sasuken", "hero_killuo"]
	main.save.data["crystals"] = 500
	main.save.data["wins"] = 14
	main.save.data["losses"] = 2
	main.save.data["cleared_nodes"] = {"cap1_1": true, "cap1_2": true, "cap1_3": true, "cap1_boss": true}
	main.save.data["tutorial_done"] = true
	main.save.data["battle_speed"] = 1
	main.save.data["seen_dialogues"] = {"torre_intro": true}
	main.save.data["tower_best"] = 24
	main.save.data["tower_floor"] = 25

	main.show_hub(); await _wait(0.9); await _capture("hub-16x9.png")
	main.show_collection(); await _wait(0.9); await _capture("elenco-16x9.png")
	main.show_summon(); await _wait(0.9); await _capture("invocacao-16x9.png")
	main.show_chapters(); await _wait(0.9); await _capture("capitulos-16x9.png")
	main.show_tower(); await _wait(0.9); await _capture("torre-16x9.png")
	main.show_credits(); await _wait(0.9); await _capture("creditos-16x9.png")
	main.show_settings(); await _wait(0.9); await _capture("config-16x9.png")
	main.show_relics(); await _wait(0.9); await _capture("reliquias-16x9.png")

	main.show_battle(); await _wait(1.1); await _capture("batalha-16x9.png")
	_dump_banner(main, "batalha 16:9")
	root.size = Vector2i(1600, 720); await _wait(0.9); await _capture("batalha-20x9.png")
	_dump_banner(main, "apos resize 20:9")
	root.size = Vector2i(1280, 960); await _wait(0.9); await _capture("batalha-4x3.png")
	root.size = Vector2i(720, 1280); await _wait(0.9); await _capture("portrait-virar.png")
	root.size = Vector2i(1280, 720); await _wait(0.9); await _capture("batalha-volta-16x9.png")

	# Hub/elenco nas outras proporcoes.
	root.size = Vector2i(1600, 720)
	main.show_hub(); await _wait(0.8); await _capture("hub-20x9.png")
	main.show_collection(); await _wait(0.8); await _capture("elenco-20x9.png")
	root.size = Vector2i(1280, 960)
	main.show_hub(); await _wait(0.8); await _capture("hub-4x3.png")
	main.show_collection(); await _wait(0.8); await _capture("elenco-4x3.png")
	root.size = Vector2i(1280, 720); await _wait(0.5)

	# Cut-in ultimate Escanoro (boot de batalha fresco).
	main.show_battle(); await _wait(0.9)
	_dump_banner(main, "antes da ultimate")
	var actor_uid: String = ""
	for c in main.battle.combatants:
		c["hp"] = int(c["max_hp"]) * 4
		c["max_hp"] = int(c["max_hp"]) * 4
		c["energy"] = 100
		if String(c["hero_id"]) == "hero_escanoro":
			actor_uid = String(c["uid"])
			main.battle.current_uid = actor_uid
	if actor_uid != "":
		main.battle_busy = false
		main._refresh_battle()
		await _wait(0.3)
		main._on_player_action("ultimate")
		var guard: int = 0
		while not main.vfx.cutin_active() and guard < 100:
			guard += 1
			await _wait(0.05)
		await _wait(0.42); await _capture("cutin-escanoro.png")
		# Resize no meio do cut-in nao pode quebrar nem gerar erro.
		root.size = Vector2i(1600, 720); await _wait(0.25)
		await _capture("cutin-resize-20x9.png")
		root.size = Vector2i(1280, 720)
		var g2: int = 0
		while not main._ult_impact_done and g2 < 160:
			g2 += 1
			await _wait(0.05)
		await _wait(0.16); await _capture("ultimate-impacto-escanoro.png")
		await _wait(2.5)
	print("CAPTURAS UI RODADA1 OK em ", OUT_DIR)
	quit(0)

func _dump_banner(main: Control, tag: String) -> void:
	var banner: Variant = main.get("_battle_banner")
	if banner != null and is_instance_valid(banner):
		print("[", tag, "] banner pos=", banner.position, " size=", banner.size,
			" alpha=", banner.modulate.a)
	else:
		print("[", tag, "] banner null/invalido")
	for uid in main.card_nodes:
		var node: Control = main.card_nodes[uid]
		print("[", tag, "] placa ", uid, " rect=", node.plate_global_rect())

func _wait(sec: float) -> void:
	await create_timer(sec).timeout

func _capture(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	print("capture ", file_name, " err=", image.save_png(OUT_DIR + "/" + file_name),
		" size=", image.get_size())
