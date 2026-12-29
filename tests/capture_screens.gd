extends SceneTree
## Captura screenshots reais do jogo (1280x720) para conferir o visual da
## v1.1: escolha, hub, capítulos, torre, elenco, invocação, batalha, itens,
## chefão, diálogo, ultimate, vitória e derrota.
##   xvfb-run -a godot --path . --resolution 1280x720 \
##     --script res://tests/capture_screens.gd
## Saida: ~/workspace/jogo-profissional/v1.1/capturas/*.png

const OUT_DIR: String = "/home/hatch/workspace/jogo-profissional/v1.1/capturas"
const GameData = preload("res://src/data/game_data.gd")


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	root.size = Vector2i(1280, 720)
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Control = scene.instantiate()
	root.add_child(main)
	await _wait(0.4)
	main.show_choice()
	await _wait(0.7)
	await _capture("escolha.png")
	# Save de exemplo: elenco variado, capítulo 1 vencido, torre no andar 9.
	main.save.data["chosen_hero_id"] = "hero_gokun"
	main.save.data["roster"] = []
	for hero_id in GameData.HEROES.keys():
		if bool(GameData.HEROES[hero_id].get("summonable", false)):
			main.save.data["roster"].append(String(hero_id))
	main.save.data["team"] = ["hero_toran", "hero_goji", "hero_gokun_is"]
	main.save.data["crystals"] = 260
	main.save.data["wins"] = 14
	main.save.data["losses"] = 2
	main.save.data["fragments"] = {"hero_gonn": 23, "hero_gokun": 12, "hero_toran": 8}
	main.save.data["cleared_nodes"] = {"cap1_1": true, "cap1_2": true,
		"cap1_3": true, "cap1_boss": true, "cap2_1": true}
	main.save.data["tower_best"] = 8
	main.save.data["tower_floor"] = 9
	main.save.data["seen_dialogues"] = {"intro": true, "torre_intro": true,
		"cap1_boss_pre": true, "cap1_boss_pos": true}
	main.save.data["hero_xp"] = {"hero_gokun": 620, "hero_naruko": 540,
		"hero_ichiro": 470, "hero_toran": 300, "hero_gonn": 120}
	main.save.data["tutorial_done"] = true
	main.show_hub()
	await _wait(0.7)
	await _capture("hub.png")
	main.chapter_tab = 1
	main.chapter_selected_node = ""
	main.show_chapters()
	await _wait(0.7)
	await _capture("capitulos.png")
	main.show_tower()
	await _wait(0.7)
	await _capture("torre.png")
	main.show_settings()
	await _wait(0.7)
	await _capture("configuracoes.png")
	main.show_help()
	await _wait(0.7)
	await _capture("como-jogar.png")
	main.show_credits()
	await _wait(0.7)
	await _capture("creditos.png")
	main.collection_message = ""
	main.show_collection()
	await _wait(0.8)
	await _capture("colecao.png")
	# Invocação x10 (resultado em grade) e revelação lendária.
	main.last_summon_batch = []
	for hero_id in ["hero_ninja_aprendiz", "hero_gonn", "hero_rufio",
			"hero_pirata_novato", "hero_toran", "hero_cacador_novato",
			"hero_edu", "hero_naruko", "hero_feiticeiro_aprendiz", "hero_goji"]:
		var hero: Dictionary = GameData.get_hero(hero_id)
		main.last_summon_batch.append({"hero_id": hero_id,
			"rarity": String(hero["rarity"]), "duplicate": hero_id != "hero_edu",
			"fragments_gained": 5, "pity_triggered": ""})
	main.last_summon_result = main.last_summon_batch[9]
	main.show_summon()
	await _wait(0.7)
	await _capture("invocacao-x10.png")
	main.last_summon_batch = []
	main.last_summon_result = {"hero_id": "hero_saito", "rarity": "lendario",
		"duplicate": false, "pity_triggered": ""}
	main.show_summon()
	await _wait(0.2)
	main.vfx.portal(Vector2(340, 576), Color.html("#f5b921"), true)
	await _wait(0.5)
	await _capture("invocacao.png")
	await _wait(1.0)
	# Tutorial guiado na primeira batalha.
	main.save.data["tutorial_done"] = false
	main.show_battle()
	await _wait(0.9)
	await _capture("tutorial.png")
	main._tutorial_finish()
	# Batalha rápida (inimigos-sombra distintos) com status ativos.
	main.show_battle()
	await _wait(0.9)
	for c in main.battle.combatants:
		match String(c["hero_id"]):
			"enemy_veloz":
				c["statuses"] = {"queimadura": {"turns": 2, "stacks": 1}}
			"enemy_sombra":
				c["statuses"] = {"veneno": {"turns": 3, "stacks": 2}}
			"enemy_brutamontes":
				c["statuses"] = {"atordoamento": {"turns": 1, "stacks": 1}}
			"hero_gokun":
				c["statuses"] = {"escudo": {"turns": 2, "stacks": 1, "shield_hp": 64}}
	main._refresh_battle()
	await _wait(0.5)
	await _capture("batalha-status.png")
	await _capture("batalha.png")
	# Corpo a corpo v1.1: heroi avancou e esta no impacto do golpe.
	for c in main.battle.combatants:
		if String(c["team"]) == "player":
			main.battle.current_uid = String(c["uid"])
			break
	main.battle_busy = false
	main._refresh_battle()
	await _wait(0.3)
	main._on_player_action("basic")
	await _wait(0.58)
	await _capture("batalha-corpo-a-corpo.png")
	await _wait(1.6)
	# Itens abertos.
	main._items_open = true
	main._refresh_battle()
	await _wait(0.4)
	await _capture("batalha-itens.png")
	main._items_open = false
	main._refresh_battle()
	# Ultimate com cut-in.
	var current: Dictionary = main.battle.current()
	current["energy"] = 100
	main._refresh_battle()
	await _wait(0.3)
	main._on_player_action("ultimate")
	await _wait(0.55)
	await _capture("ultimate.png")
	await _wait(2.6)
	# Batalha de chefão (Celus) + diálogo.
	main._start_chapter_battle("cap1_boss")
	await _wait(0.9)
	await _capture("batalha-chefao.png")
	main.save.data["seen_dialogues"]["cap3_boss_pre"] = true
	main._start_chapter_battle("cap3_boss")
	await _wait(0.9)
	await _capture("batalha-chefao-final.png")
	main._start_chapter_battle("cap1_boss")
	await _wait(0.9)
	main.show_dialogue("cap1_boss_pre")
	await _wait(0.5)
	await _capture("dialogo.png")
	main._dialogue_queue.clear()
	main._next_dialogue_line()
	await _wait(0.3)
	# Vitória forçada (recompensas) e derrota.
	for c in main.battle.combatants:
		if String(c["team"]) == "enemy":
			c["hp"] = 1
	var cur2: Dictionary = main.battle.current()
	if String(cur2["team"]) != "player":
		for c in main.battle.combatants:
			if String(c["team"]) == "player":
				main.battle.current_uid = String(c["uid"])
				break
	main.battle_busy = false
	var actor: Dictionary = main.battle.current()
	actor["energy"] = 100
	main._refresh_battle()
	await _wait(0.3)
	main._on_player_action("ultimate")
	await _wait(4.2)
	await _capture("vitoria.png")
	main.show_battle()
	await _wait(0.8)
	for c in main.battle.combatants:
		if String(c["team"]) == "player":
			c["hp"] = 0
			c["alive"] = false
	main.battle._check_winner()
	main._finish_battle()
	main._refresh_battle()
	await _wait(0.6)
	await _capture("derrota.png")
	# Retrato: tela pedindo para girar (sem rotacao de 90 graus).
	root.size = Vector2i(720, 1280)
	await _wait(0.7)
	await _capture("retrato-vire-o-celular.png")
	root.size = Vector2i(1280, 720)
	await _wait(0.4)
	print("CAPTURAS OK em ", OUT_DIR)
	quit(0)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _capture(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = OUT_DIR + "/" + file_name
	var err: Error = image.save_png(path)
	print("captura ", path, " ", image.get_size(), " err=", err)
