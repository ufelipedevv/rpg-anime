extends SceneTree
## RODADA 2 (frente UI/UX): capturas de conferencia dos itens do
## veredito -- hub/elenco/invocacao/capitulos/torre/ajuda/config,
## batalha 16:9 -> resize 20:9 -> resize 4:3 no meio do turno
## inimigo -> portrait, cut-in com resize no meio, sair da batalha
## no meio da coreografia (sem SCRIPT ERROR no log).
## Rodar com HOME isolado + xvfb (save real da VM intacto).
const OUT_DIR: String = "/home/hatch/workspace/jogo-profissional/v1.9/capturas-ui-rodada2"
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

func _labels_text(node: Node, out: Array) -> void:
	if node is Label:
		out.append((node as Label).text)
	for child in node.get_children():
		_labels_text(child, out)

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	root.size = Vector2i(1280, 720)
	var scene: PackedScene = load("res://scenes/main.tscn")
	main = scene.instantiate()
	root.add_child(main)
	await _wait(0.6)
	# Conta de teste com o mesmo cenario do veredito (898.459 cristais,
	# elenco cheio, Gokun SSJ3, Torre 65).
	main._on_switch_account("teste_donos")
	await _wait(0.4)
	var roster: Array = []
	for rarity in GameData.RARITY_ORDER:
		for hero_id in GameData.summon_pool(String(rarity)):
			roster.append(String(hero_id))
	main.save.data["chosen_hero_id"] = "hero_gokun"
	main.save.data["roster"] = roster
	main.save.data["team"] = ["hero_escanoro", "hero_sasuken", "hero_killuo"]
	main.save.data["crystals"] = 898459
	main.save.data["tutorial_done"] = true
	main.save.data["seen_dialogues"] = {"intro": true, "torre_intro": true}
	main.save.data["hero_evolution"] = {"hero_gokun": 3}
	main.save.data["hero_copies"] = {"hero_escanoro": 12}
	var frags: Dictionary = {}
	for hero_id in roster:
		frags[String(hero_id)] = 1220
	main.save.data["fragments"] = frags
	main.save.data["cleared_nodes"] = {"cap1_boss": true}
	main.save.data["tower_floor"] = 65
	main.save.data["tower_best"] = 64
	main._persist()
	_check(GameData.element_mult_label(1.6) == "x1,6", "label vantagem x1,6")
	_check(GameData.element_mult_label(0.7) == "x0,7", "label desvantagem x0,7")

	main.show_hub(); await _wait(0.9); await _capture("hub-16x9.png")
	main.collection_selected = "hero_escanoro"
	main.show_collection(); await _wait(0.9); await _capture("elenco-escanoro.png")
	main.collection_selected = "hero_gokun"
	main.show_collection(); await _wait(0.9); await _capture("elenco-gokun-ssj3.png")
	var texts: Array = []
	_labels_text(main, texts)
	_check(texts.any(func(t: String) -> bool: return t.contains("Super Saiyajin 3")),
		"ficha mostra nome da forma SSJ3")
	_check(texts.any(func(t: String) -> bool: return t.contains("Evolução 3/3")),
		"ficha mostra evolucao 3/3")
	main.show_summon(); await _wait(0.9); await _capture("invocacao-chances.png")
	texts.clear(); _labels_text(main, texts)
	_check(texts.any(func(t: String) -> bool: return t.contains("real 1,96%")),
		"invocacao mostra lendario real 1,96%")
	_check(texts.any(func(t: String) -> bool: return t.contains("real 52,50%")),
		"invocacao mostra comum real 52,50%")
	main._on_summon(10)
	await _wait(1.1); await _capture("invocacao-cerimonia.png")
	await _wait(4.5); await _capture("invocacao-resultado.png")
	main.chapter_tab = 8
	main.chapter_selected_node = ""
	main.show_chapters(); await _wait(0.9); await _capture("capitulos-cap9.png")
	main.show_tower(); await _wait(0.9); await _capture("torre-65.png")
	main.show_help(); await _wait(0.9); await _capture("ajuda.png")
	texts.clear(); _labels_text(main, texts)
	_check(not texts.any(func(t: String) -> bool: return t.contains("x2,") or t.contains("bate x2")),
		"ajuda sem x2 mentiroso")
	main.show_settings(); await _wait(0.9); await _capture("config.png")

	# Batalha cap9 + resizes no meio do turno inimigo (relayout).
	main.save.data["team"] = ["hero_gokun", "hero_escanoro", "hero_ichiro"]
	main._persist()
	main.show_battle(_chapter_context("cap9_boss")); await _wait(1.0)
	await _capture("batalha-cap9-16x9.png")
	root.size = Vector2i(1600, 720); await _wait(0.7)
	await _capture("batalha-cap9-20x9.png")
	root.size = Vector2i(1280, 960); await _wait(0.7)
	await _capture("batalha-cap9-4x3.png")
	root.size = Vector2i(720, 1280); await _wait(0.8)
	await _capture("portrait-virar.png")
	root.size = Vector2i(1280, 720); await _wait(1.2)
	await _capture("batalha-volta-16x9.png")

	# Hub/elenco/invocacao nas outras proporcoes.
	main.show_hub(); await _wait(0.8)
	root.size = Vector2i(1600, 720); await _wait(0.8); await _capture("hub-20x9.png")
	root.size = Vector2i(1280, 960); await _wait(0.8); await _capture("hub-4x3.png")
	main.collection_selected = "hero_escanoro"
	main.show_collection(); await _wait(0.8); await _capture("elenco-4x3.png")
	main.show_summon(); await _wait(0.8); await _capture("invocacao-4x3.png")
	root.size = Vector2i(1600, 720); await _wait(0.8); await _capture("invocacao-20x9.png")
	root.size = Vector2i(1280, 720); await _wait(0.8)

	# Cut-in Escanoro + resize no meio (heroi inteiro, faixa viva).
	main.save.data["team"] = ["hero_escanoro", "hero_sasuken", "hero_killuo"]
	main.show_battle(_chapter_context("cap7_boss"))
	await _wait(1.0)
	var actor_uid: String = ""
	for c in main.battle.combatants:
		c["max_hp"] = int(c["max_hp"]) * 4
		c["hp"] = int(c["max_hp"])
		c["energy"] = 100
		if String(c["hero_id"]) == "hero_escanoro":
			actor_uid = String(c["uid"])
			main.battle.current_uid = actor_uid
	main.battle_busy = false
	main._refresh_battle()
	await _wait(0.3)
	main._on_player_action("ultimate")
	var g: int = 0
	while not main.vfx.cutin_active() and g < 100:
		g += 1
		await _wait(0.05)
	await _wait(0.18); await _capture("cutin-escanoro.png")
	root.size = Vector2i(1600, 720)
	await _wait(0.05); await _capture("cutin-resize-20x9.png")
	root.size = Vector2i(1280, 960)
	await _wait(0.05); await _capture("cutin-resize-4x3.png")
	_check(main.vfx.cutin_active(), "cut-in ainda ativo apos resizes")
	root.size = Vector2i(1280, 720)
	var g3: int = 0
	while main.battle_busy and g3 < 200:
		g3 += 1
		await _wait(0.1)
	await _capture("ultimate-depois.png")

	# Sair no meio da coreografia: espera a vez do jogador (turnos
	# inimigos passam), basico e foge durante o avanco.
	var g2: int = 0
	while g2 < 300:
		g2 += 1
		if main.battle == null or main.battle.is_finished():
			break
		if not main.battle_busy \
				and String(main.battle.current().get("team", "")) == "player":
			break
		await _wait(0.1)
	if main.battle != null and not main.battle.is_finished() \
			and not main.battle_busy \
			and String(main.battle.current().get("team", "")) == "player":
		main._on_player_action("basic")
		await _wait(0.32) # no meio do avanco/animacao
		main.battle_generation += 1
		main.show_hub()
		await _wait(1.2)
		await _capture("hub-apos-fugir-meio-animacao.png")
		_check(main._current_screen == "hub", "fugiu no meio e caiu no hub")
	else:
		_check(false, "fugir no meio: vez do jogador nao chegou")

	# Sair no meio da ultimate/cut-in (mesma familia do SCRIPT ERROR).
	main.show_battle(_chapter_context("cap7_boss"))
	await _wait(1.0)
	for c in main.battle.combatants:
		c["max_hp"] = int(c["max_hp"]) * 4
		c["hp"] = int(c["max_hp"])
		c["energy"] = 100
		if String(c["hero_id"]) == "hero_escanoro":
			main.battle.current_uid = String(c["uid"])
	main.battle_busy = false
	main._refresh_battle()
	await _wait(0.3)
	main._on_player_action("ultimate")
	var g4: int = 0
	while not main.vfx.cutin_active() and g4 < 100:
		g4 += 1
		await _wait(0.05)
	await _wait(0.25) # cut-in na tela
	main.battle_generation += 1
	main.show_hub()
	await _wait(1.5)
	await _capture("hub-apos-fugir-meio-ultimate.png")
	_check(main._current_screen == "hub", "fugiu no cut-in e caiu no hub")
	print("RODADA2 UI CAPTURAS FIM falhas=", fails.size(), " ", fails)
	quit(0 if fails.is_empty() else 1)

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
		"scenario_id": String(node.get("scenario_id", "")),
	}
