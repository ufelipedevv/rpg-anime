extends SceneTree
## Prova visual do SUPORTE a cenario externo MUGEN (v1.9): usa uma
## imagem qualquer ja existente no disco como textura de stage SO
## p/ provar escala/ancora do chao/veu/pads. Nao e cenario novo,
## nao entra no jogo -- cenario externo de verdade so apos o
## catalogo com previas ser aprovado pelo gerente Stanley.
##   xvfb-run -a godot --path . --resolution 1280x720 \
##     --script res://tests/capture_externo_v19.gd

const OUT: String = "/home/hatch/workspace/jogo-profissional/v1.9/capturas-cenarios/prova-suporte-externo.png"
const GameData = preload("res://src/data/game_data.gd")
const ArenaBackground = preload("res://src/ui/arena_background.gd")


func _initialize() -> void:
	root.size = Vector2i(1280, 720)
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Control = scene.instantiate()
	root.add_child(main)
	await create_timer(0.4).timeout
	main.save.data["chosen_hero_id"] = "hero_gokun"
	main.save.data["roster"] = []
	for hero_id in GameData.HEROES.keys():
		if bool(GameData.HEROES[hero_id].get("summonable", false)):
			main.save.data["roster"].append(String(hero_id))
	main.save.data["team"] = ["hero_gokun", "hero_naruko", "hero_ichiro"]
	main.save.data["tutorial_done"] = true
	main.show_battle()
	await create_timer(0.8).timeout
	# Textura sintetica de prova (captura antiga reutilizada).
	var img: Image = Image.load_from_file(
		"/home/hatch/workspace/jogo-profissional/v1.7/capturas-cenarios/cap-cap2_1.png")
	var tex: Texture2D = ImageTexture.create_from_image(img)
	ArenaBackground._texture_cache["prova://stage"] = tex
	var bg: Node = get_first_node_in_group("arena_background")
	var ok: bool = bg.set_external_stage({
		"id": "prova_suporte", "name": "Prova de Suporte",
		"inspiration": "nenhuma (prova tecnica)",
		"author": "equipe", "source": "captura local",
		"license": "uso interno de teste",
		"accent": "#35d6ff", "veil": 0.30, "ground_y": 0.72,
		"focus_x": 0.5, "mote": ["#d9c2ff", "runa", 24],
		"layers": [{"texture": "prova://stage", "parallax": 0.0}],
	})
	print("externo ligou: ", ok)
	await create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	print("captura ", OUT, " err=", image.save_png(OUT))
	quit(0)
