extends SceneTree
## Capturas Rodada 1 (frente Balanceamento/VFX/Performance):
## impacto elemental power 3 (nucleo solido, anel continuo), ultimate
## do Escanoro no impacto, hub (placas ui-kit) e elenco.
##   xvfb-run -a godot --path . --resolution 1280x720 \
##     --script res://tests/capture_rodada1_bvp.gd
const OUT_DIR: String = "/home/hatch/workspace/jogo-profissional/rodada1-balance-vfx-perf/capturas"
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
	main.save.data["tutorial_done"] = true
	main.save.data["battle_speed"] = 1
	main.show_hub()
	await _wait(0.8)
	await _capture("hub-placas.png")
	main.show_collection()
	await _wait(0.8)
	await _capture("elenco.png")
	main.show_battle()
	await _wait(1.0)
	var enemy_center: Vector2 = Vector2(940, 330)
	var enemy_feet: Vector2 = Vector2(940, 440)
	for c in main.battle.combatants:
		if String(c["team"]) == "enemy":
			var node: Control = main.card_nodes[String(c["uid"])]
			enemy_center = node.center_global()
			enemy_feet = node.feet_global()
			break
	for element in ["fogo", "vento", "terra", "agua"]:
		main.vfx.impact_elemental(enemy_center, enemy_feet, Color.WHITE,
			3, 346, false, element, 1.0, "FRAQUEZA x1,6",
			Color.html("#ffb02e"))
		await _wait(0.15)
		await _capture("impacto3-" + element + ".png")
		await _wait(0.7)
	# Ultimate real do Escanoro: cut-in + frame de impacto.
	main.show_battle()
	await _wait(0.6)
	var actor_uid: String = ""
	for c in main.battle.combatants:
		c["hp"] = int(c["max_hp"]) * 4
		c["max_hp"] = int(c["max_hp"]) * 4
		if String(c["hero_id"]) == "hero_escanoro":
			actor_uid = String(c["uid"])
			main.battle.current_uid = actor_uid
			c["energy"] = 100
	main.battle_busy = false
	main._refresh_battle()
	await _wait(0.3)
	main._on_player_action("ultimate")
	var guard: int = 0
	while not main._ult_impact_done and guard < 200:
		guard += 1
		await _wait(0.05)
	await _wait(0.14)
	await _capture("ultimate-impacto-escanoro.png")
	print("CAPTURAS RODADA1 BVP OK em ", OUT_DIR)
	quit(0)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _capture(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = OUT_DIR + "/" + file_name
	var err: Error = image.save_png(path)
	print("captura ", path, " ", image.get_size(), " err=", err)
