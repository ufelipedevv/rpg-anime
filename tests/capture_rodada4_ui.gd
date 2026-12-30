extends SceneTree
## RODADA 4 (polimento): capturas de conferencia das sobreposicoes do
## veredito Rodada 3 -- hub (SOBREVIVENCIA), elenco (EQUIPE PRINCIPAL,
## sem chip ARENA), resultado x10 (raridade inteira), torre/capitulos/
## reliquias (header), batalha (banner sinergia + VANTAGEM no ator),
## portrait (sem caixa vertical) e cut-in com resize (sem fantasma).
## Rodar com HOME isolado + xvfb (save real da VM intacto):
##   HOME=/tmp/r4home xvfb-run -a godot --path . --script res://tests/capture_rodada4_ui.gd
const OUT_DIR: String = "/home/hatch/workspace/jogo-profissional/rodada4-polimento/capturas"
const GameData = preload("res://src/data/game_data.gd")

var main: Control
var fails: Array = []

func _check(cond: bool, label: String) -> void:
	print(("OK  - " if cond else "FAIL- ") + label)
	if not cond:
		fails.append(label)

func _wait(sec: float) -> void:
	await create_timer(sec).timeout

func _capture(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	print("capture ", file_name, " err=", image.save_png(OUT_DIR + "/" + file_name),
		" size=", image.get_size())

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	root.size = Vector2i(1280, 720)
	var scene: PackedScene = load("res://scenes/main.tscn")
	main = scene.instantiate()
	root.add_child(main)
	await _wait(0.6)
	main._on_switch_account("teste_donos")
	await _wait(0.4)
	var roster: Array = []
	for rarity in GameData.RARITY_ORDER:
		for hero_id in GameData.summon_pool(String(rarity)):
			roster.append(String(hero_id))
	main.save.data["chosen_hero_id"] = "hero_gokun"
	main.save.data["roster"] = roster
	main.save.data["team"] = ["hero_escanoro", "hero_sasuken", "hero_killuo"]
	main.save.data["crystals"] = 963679
	main.save.data["tutorial_done"] = true
	main.save.data["seen_dialogues"] = {"intro": true, "torre_intro": true}
	var frags: Dictionary = {}
	for hero_id in roster:
		frags[String(hero_id)] = 1220
	main.save.data["fragments"] = frags
	var cleared: Dictionary = {}
	for node_id in GameData.all_node_ids():
		cleared[String(node_id)] = true
	main.save.data["cleared_nodes"] = cleared
	main.save.data["tower_floor"] = 65
	main.save.data["tower_best"] = 64
	main._persist()

	main.show_hub(); await _wait(0.9); await _capture("hub.png")
	main.collection_selected = "hero_escanoro"
	main.show_collection(); await _wait(0.9); await _capture("elenco.png")
	# Resultado x10 montado com raridades mistas (novo + duplicata).
	var batch: Array = []
	for hero_id in ["hero_ninja_aprendiz", "hero_toran", "hero_tetsu",
			"hero_pirata_novato", "hero_naruko", "hero_cacador_novato",
			"hero_niko", "hero_tetsu", "hero_feiticeiro_aprendiz", "hero_zoron"]:
		var hero: Dictionary = GameData.get_hero(hero_id)
		batch.append({"hero_id": hero_id, "rarity": String(hero["rarity"]),
			"duplicate": hero_id in ["hero_tetsu", "hero_pirata_novato"],
			"fragments_gained": 3, "copies_gained": 3})
	main.last_summon_batch = batch
	main.last_summon_result = batch[batch.size() - 1]
	main.show_summon(); await _wait(0.9); await _capture("invocacao-resultado.png")
	main.last_summon_batch = []
	main.last_summon_result = {}
	main.show_tower(); await _wait(0.9); await _capture("torre-65.png")
	main.chapter_tab = 8
	main.chapter_selected_node = ""
	main.show_chapters(); await _wait(0.9); await _capture("capitulos.png")
	main.show_relics(); await _wait(0.9); await _capture("reliquias.png")
	main.show_help(); await _wait(0.9); await _capture("ajuda.png")

	# Batalha Torre 65: banner de sinergia no inicio + acao com vantagem.
	main._start_tower_battle()
	await _wait(0.55); await _capture("batalha-banner-sinergia.png")
	await _wait(1.4); await _capture("batalha-torre65.png")
	for i in 3:
		var g: int = 0
		while main.battle_busy and g < 80:
			g += 1
			await _wait(0.1)
		if main.battle != null and not main.battle.is_finished():
			main._on_player_action("basic")
			await _wait(0.55)
			await _capture("batalha-acao-%d.png" % i)
			await _wait(1.4)
	# Cut-in ultimate com resize no meio (sem fantasma).
	if main.battle != null and not main.battle.is_finished():
		var actor_uid: String = ""
		for c in main.battle.combatants:
			c["max_hp"] = int(c["max_hp"]) * 4
			c["hp"] = int(c["max_hp"])
			c["energy"] = 100
			if String(c["hero_id"]) == "hero_escanoro":
				actor_uid = String(c["uid"])
				main.battle.current_uid = actor_uid
		if actor_uid != "":
			main.battle_busy = false
			main._refresh_battle()
			await _wait(0.3)
			main._on_player_action("ultimate")
			var g2: int = 0
			while not main.vfx.cutin_active() and g2 < 100:
				g2 += 1
				await _wait(0.05)
			_check(main.vfx.cutin_active(), "cut-in ativo p/ resize")
			await _wait(0.55); await _capture("cutin.png")
			root.size = Vector2i(1600, 720)
			await _wait(0.3); await _capture("cutin-resize-20x9.png")
			root.size = Vector2i(1280, 720)
			await _wait(2.2)
	# Portrait: aviso de girar sem caixa vertical.
	root.size = Vector2i(720, 1280); await _wait(0.9)
	await _capture("portrait-virar.png")
	root.size = Vector2i(1280, 720); await _wait(0.6)
	main.show_hub(); await _wait(0.9); await _capture("hub-volta.png")
	print("RODADA4 CAPTURAS FIM falhas=", fails.size(), " ", fails)
	quit(0 if fails.is_empty() else 1)
