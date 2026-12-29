extends SceneTree
## Teste do Direct Drag Scrolling do roster + sessao de equipe
## (pedido do Felipe): arrastar a area dos personagens rola sem
## selecionar; toque curto seleciona; inercia desacelera e para
## nos limites; scrollbar continua funcionando; faixa da equipe
## principal presente com os 3 cards.
## Rodar: godot --headless --path . --script res://tests/test_drag_scroll.gd

const GameData = preload("res://src/data/game_data.gd")

var failed: int = 0
var passed: int = 0


func check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
		print("  ok - ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func _initialize() -> void:
	await process_frame
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Control = scene.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.save.data["chosen_hero_id"] = "hero_gokun"
	main.save.data["roster"] = []
	for hero_id in GameData.HEROES.keys():
		if bool(GameData.HEROES[hero_id].get("summonable", false)):
			main.save.data["roster"].append(String(hero_id))
	main.save.data["team"] = ["hero_gokun", "hero_naruko", "hero_ichiro"]
	main.save.data["tutorial_done"] = true

	main.show_collection()
	await process_frame
	await process_frame
	await process_frame

	# Sessao de equipe: faixa + 3 cards da equipe principal.
	var sections: Array = []
	_find_by_meta(main.screen_root, "team_section", sections)
	check(sections.size() == 1, "sessao de equipe presente")
	var team_cards: Array = get_nodes_in_group("team_section_card")
	check(team_cards.size() == 3, "equipe principal com 3 cards")
	var team_ids: Array = []
	for card in team_cards:
		team_ids.append(String(card.get_meta("hero_id")))
	check(team_ids == ["hero_gokun", "hero_naruko", "hero_ichiro"],
		"cards sao os 3 da equipe principal")

	var scroll: ScrollContainer = main._roster_scroll_ref
	check(scroll != null, "roster scroll registrado")
	var rect: Rect2 = scroll.get_global_rect()
	var center: Vector2 = rect.get_center()
	main._roster_scroll_ref.scroll_vertical = 0
	await process_frame
	var selected_before: String = main.collection_selected

	# Arrasto p/ cima: rola a lista e NAO seleciona.
	main._roster_drag_begin(center)
	for i in 6:
		main._roster_drag_move(center + Vector2(0, -40.0 * float(i + 1)))
	check(main._drag_moved, "arrasto alem do limiar vira gesto")
	check(scroll.scroll_vertical > 100,
		"arrastar p/ cima rolou a lista (scroll=%d)" % scroll.scroll_vertical)
	main._roster_drag_end()
	check(main._suppress_next_tap, "soltar arrasto suprime o clique")
	main._on_collection_tap("hero_ichiro") # clique do soltar
	check(main.collection_selected == selected_before,
		"arrastar nao selecionou personagem")
	check(absf(main._inertia_velocity) > 0.0, "inercia apos soltar")

	# Inercia desacelera e para dentro dos limites.
	var v0: float = absf(main._inertia_velocity)
	for i in 240:
		main._process_roster_inertia(1.0 / 60.0)
	check(is_zero_approx(main._inertia_velocity),
		"inercia desacelerou ate parar (v0=%.0f)" % v0)
	check(scroll.scroll_vertical >= 0
		and float(scroll.scroll_vertical) <= main._roster_scroll_max(),
		"parou dentro dos limites (scroll=%d max=%.0f)" % [
			scroll.scroll_vertical, main._roster_scroll_max()])

	# Toque curto (sem arrastar) seleciona normalmente.
	main._roster_drag_begin(center)
	main._roster_drag_move(center + Vector2(0, 4))
	main._roster_drag_end()
	check(not main._suppress_next_tap, "toque curto nao suprime clique")
	main._on_collection_tap("hero_naruko")
	check(main.collection_selected == "hero_naruko",
		"toque seleciona o personagem")
	await process_frame
	await process_frame

	# Scrollbar continua funcionando sozinha.
	scroll = main._roster_scroll_ref
	var bar: VScrollBar = scroll.get_v_scroll_bar()
	bar.value = 300.0
	await process_frame
	check(scroll.scroll_vertical >= 290,
		"scrollbar ainda rola (scroll=%d)" % scroll.scroll_vertical)

	print("DRAG SCROLL: %d passaram, %d falharam" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _find_by_meta(node: Node, meta: String, out: Array) -> void:
	if node.has_meta(meta):
		out.append(node)
	for child in node.get_children():
		_find_by_meta(child, meta, out)
