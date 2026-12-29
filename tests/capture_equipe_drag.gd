extends SceneTree
## Capturas: sessao de equipe + selecao com Direct Drag Scrolling
## (lista rolada pelo arrasto). xvfb-run -a godot --path . \
##   --resolution 1280x720 --script res://tests/capture_equipe_drag.gd

const OUT_DIR: String = "/home/hatch/workspace/jogo-profissional/v1.7/capturas"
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
	main.save.data["tutorial_done"] = true

	main.show_collection()
	await _wait(0.9)
	await _capture("equipe-selecao-16x9.png")
	# Arrasta a lista p/ cima (gesto real nas funcoes do drag).
	var rect: Rect2 = main._roster_scroll_ref.get_global_rect()
	var center: Vector2 = rect.get_center()
	main._roster_drag_begin(center)
	for i in 8:
		main._roster_drag_move(center + Vector2(0, -45.0 * float(i + 1)))
		await _wait(0.03)
	main._roster_drag_end()
	await _wait(0.25)
	await _capture("equipe-selecao-arrastada.png")
	# 20:9 (moto g05).
	root.size = Vector2i(1600, 720)
	await _wait(0.9)
	await _capture("equipe-selecao-20x9.png")
	print("CAPTURAS EQUIPE/DRAG OK em ", OUT_DIR)
	quit(0)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _capture(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = OUT_DIR + "/" + file_name
	var err: Error = image.save_png(path)
	print("captura ", path, " ", image.get_size(), " err=", err)
