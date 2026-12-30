extends SceneTree
## Capturas da integracao do catalogo aprovado (29/12/2026):
## capitulos 9 abas, creditos, colecao evoluida, batalhas por arco
## com cenario MUGEN (JJK/HxH) e forma SSJ3 em batalha.
##   xvfb-run -a godot --path . --resolution 1280x720 \
##     --script res://tests/capture_expansao.gd

const OUT_DIR: String = "/home/hatch/workspace/jogo-profissional/v1.9/integracao-expansao/capturas"
const GameData = preload("res://src/data/game_data.gd")


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	print("captura ", name, " err=", image.save_png(OUT_DIR + "/" + name))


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
	main.save.data["team"] = ["hero_gokun", "hero_ichiro", "hero_meliodo"]
	main.save.data["hero_evolution"] = {"hero_gokun": 3, "hero_ichiro": 1,
		"hero_meliodo": 1}
	main.save.data["hero_copies"] = {"hero_gokun": 12}
	main.save.data["tutorial_done"] = true
	var cleared: Dictionary = {}
	for node_id in GameData.all_node_ids():
		cleared[String(node_id)] = true
	main.save.data["cleared_nodes"] = cleared
	main.save.data["seen_dialogues"] = {"intro": true, "torre_intro": true}
	main.chapter_tab = 8
	main.chapter_selected_node = ""
	main.show_chapters()
	await _wait(0.8)
	await _capture("capitulos-9-abas.png")
	main.show_credits()
	await _wait(0.8)
	await _capture("creditos.png")
	main.collection_selected = "hero_gokun"
	main.collection_message = ""
	main.show_collection()
	await _wait(0.9)
	await _capture("colecao-gokun-ssj3.png")
	# Batalhas por arco/capitulo/sobrevivencia.
	var battles: Array = [
		["torre-70-sukun-jjk.png", _tower_context(70)],
		["torre-65-tojin-escola.png", _tower_context(65)],
		["cap4-obiton.png", _chapter_context("cap4_boss")],
		["cap5-kaidon.png", _chapter_context("cap5_boss")],
		["cap9-zamasun-formas.png", _chapter_context("cap9_boss")],
		["sobrevivencia-hxh.png", {
			"mode": "survival", "wave": 5,
			"enemies": ["boss_celus", "enemy_sombra", "enemy_veloz"],
			"mult": 1.2, "crystals": 60, "first_bonus": 0,
			"variant": "torre", "title": "Sobrevivência — ONDA 5",
			"boss": true, "xp": 60, "objective_xp": 0, "enemy_level": 8}],
	]
	for entry in battles:
		main.show_battle(entry[1])
		await _wait(1.0)
		await _capture(String(entry[0]))
	quit(0)


func _tower_context(floor_number: int) -> Dictionary:
	var info: Dictionary = GameData.tower_floor(floor_number)
	return {
		"mode": "tower", "floor": floor_number,
		"enemies": (info["enemies"] as Array).duplicate(),
		"mult": float(info["mult"]),
		"enemy_mults": (info["enemy_mults"] as Array).duplicate(),
		"enemy_elites": (info["enemy_elites"] as Array).duplicate(),
		"item_bonus": (info["item_bonus"] as Dictionary).duplicate(),
		"crystals": 0, "first_bonus": 0, "variant": "torre",
		"title": String(info["name"]) + " · " + String(info["arc"]["name"]),
		"boss": bool(info["boss"]), "elite": bool(info["elite"]),
		"scenario_id": String(info.get("scenario_id", "")),
		"xp": int(info["xp"]), "objective_xp": int(info["objective_xp"]),
		"enemy_level": int(info["level"]),
	}


func _chapter_context(node_id: String) -> Dictionary:
	var node: Dictionary = GameData.chapter_node(node_id)
	return {
		"mode": "chapter", "node_id": node_id,
		"chapter_id": String(node["chapter_id"]),
		"enemies": (node["enemies"] as Array).duplicate(),
		"mult": float(node["mult"]), "crystals": int(node["crystals"]),
		"first_bonus": int(node["first_bonus"]),
		"variant": String(node["variant"]), "title": String(node["name"]),
		"boss": bool(node.get("boss", false)),
		"elite": bool(node.get("elite", false)),
		"enemy_mults": (node["enemy_mults"] as Array).duplicate(),
		"enemy_elites": (node["enemy_elites"] as Array).duplicate(),
		"xp": int(node["xp"]), "objective_xp": int(node["objective_xp"]),
		"enemy_level": int(node["level"]),
	}
