extends SceneTree
## RODADA 5 (calibragem): capturas de conferencia das sobreposicoes
## residuais do veredito Rodada 4 (MEDIO 4 + BAIXO 8) e do aviso de
## evolucao pos-100 na Torre (MEDIO 3): batalha (chevrons SUA VEZ/
## INIMIGO + caixa COMBO), invocacao (CHANCES/GARANTIAS), elenco
## (barras HP/ATK/DEF/VEL), reliquias (subtitulo), sobrevivencia
## (linhas), configuracoes (botao SOM), torre 95 (aviso evolucao),
## capitulos (LUTAR bloqueado) e ajuda (regra elemental nova).
## Rodar com HOME isolado + xvfb (save real da VM intacto):
##   HOME=/tmp/r5home xvfb-run -a godot --path . --script res://tests/capture_rodada5_ui.gd
const OUT_DIR: String = "/home/hatch/workspace/jogo-profissional/rodada5-calibragem/capturas"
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
	main.save.data["tower_floor"] = 95
	main.save.data["tower_best"] = 94
	main._persist()

	main.show_hub(); await _wait(0.9); await _capture("hub.png")
	main.collection_selected = "hero_escanoro"
	main.show_collection(); await _wait(0.9); await _capture("elenco.png")
	main.last_summon_batch = []
	main.last_summon_result = {}
	main.show_summon(); await _wait(0.9); await _capture("invocacao-chances.png")
	main.show_relics(); await _wait(0.9); await _capture("reliquias.png")
	main.show_survival(); await _wait(0.9); await _capture("sobrevivencia.png")
	main.show_settings(); await _wait(0.9); await _capture("configuracoes-som.png")
	main.show_tower(); await _wait(0.9); await _capture("torre-95-aviso-evolucao.png")
	main.show_help(); await _wait(0.9); await _capture("ajuda.png")
	# Capitulo com no bloqueado selecionado: LUTAR desabilitado.
	main.save.data["cleared_nodes"] = {}
	main.chapter_tab = 8
	main.chapter_selected_node = "cap9_boss"
	main.show_chapters(); await _wait(0.9); await _capture("capitulos-bloqueado.png")
	main.save.data["cleared_nodes"] = cleared
	# Batalha Torre 65: chevrons + caixa COMBO apos acoes.
	main.save.data["tower_floor"] = 65
	main.save.data["tower_best"] = 64
	main._start_tower_battle()
	await _wait(1.6); await _capture("batalha-torre65.png")
	for i in 4:
		var g: int = 0
		while main.battle_busy and g < 80:
			g += 1
			await _wait(0.1)
		if main.battle != null and not main.battle.is_finished():
			main._on_player_action("basic")
			await _wait(0.55)
			await _capture("batalha-acao-%d.png" % i)
			await _wait(1.4)
	_check(main._combo_panel != null, "painel de combo existe")
	print("RODADA5 CAPTURAS FIM falhas=", fails.size(), " ", fails)
	quit(0 if fails.is_empty() else 1)
