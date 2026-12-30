extends SceneTree
## Busca/filtro do elenco (Rodada 7 Game Tester): 135 invocaveis
## achaveis por nome (sem acento/caixa), raridade, elemento e
## "so os meus", com estado vazio e limpar voltando a lista inteira.
## Rodar: godot --headless --path . --script res://tests/test_collection_filter.gd

const GameData = preload("res://src/data/game_data.gd")

var passed: int = 0
var failed: int = 0


func check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
		print("  ok - ", label)
	else:
		failed += 1
		push_error("FAIL " + label)


func _cards() -> int:
	return get_nodes_in_group("collection_card").size()


func _initialize() -> void:
	await process_frame
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Control = scene.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.save.data["chosen_hero_id"] = "hero_gokun"
	main.save.data["roster"] = ["hero_gokun", "hero_naruko", "hero_ichiro"]
	main.save.data["team"] = ["hero_gokun", "hero_naruko", "hero_ichiro"]
	main.show_collection()
	await process_frame
	check(_cards() == 135, "sem filtro lista os 135 invocaveis")

	# Busca por nome, caixa e acento nao importam.
	main._set_collection_filter("biruso", "", "", false)
	await process_frame
	check(_cards() == 1, "busca 'biruso' = 1 heroi")
	main._set_collection_filter("ICHIRŌ", "", "", false)
	await process_frame
	check(_cards() == 1, "busca 'ICHIRŌ' (caixa+acento) = 1 heroi")
	main._set_collection_filter("ichiro", "", "", false)
	await process_frame
	check(_cards() == 1, "busca 'ichiro' sem acento acha Ichirō")
	main._set_collection_filter("rufio", "", "", false)
	await process_frame
	check(_cards() == 1, "busca 'rufio' sem acento acha Rúfio")

	# Raridade: pools reais do GameData.
	for rarity in GameData.RARITY_ORDER:
		main._set_collection_filter("", String(rarity), "", false)
		await process_frame
		check(_cards() == GameData.summon_pool(String(rarity)).size(),
			"filtro raridade %s = pool real (%d)" % [
				rarity, GameData.summon_pool(String(rarity)).size()])

	# Elemento: contagem confere com element_of de todos os invocaveis.
	for element in GameData.ELEMENT_ORDER:
		var expected: int = 0
		for rarity in GameData.RARITY_ORDER:
			for hero_id in GameData.summon_pool(String(rarity)):
				if GameData.element_of(String(hero_id)) == String(element):
					expected += 1
		main._set_collection_filter("", "", String(element), false)
		await process_frame
		check(_cards() == expected,
			"filtro elemento %s = %d herois" % [element, expected])

	# So os meus + combinacoes.
	main._set_collection_filter("", "", "", true)
	await process_frame
	check(_cards() == 3, "'so os meus' = roster de 3")
	main._set_collection_filter("", "raro", "", true)
	await process_frame
	check(_cards() == 3, "raro + meus = os 3 iniciais raros")
	main._set_collection_filter("", "lendario", "", true)
	await process_frame
	check(_cards() == 0, "lendario + meus (sem lendario) = estado vazio")

	# Busca sem resultado e limpar.
	main._set_collection_filter("zzzznaoexiste", "", "", false)
	await process_frame
	check(_cards() == 0, "busca sem resultado = 0 cards")
	main._set_collection_filter("", "", "", false)
	await process_frame
	check(_cards() == 135, "limpar filtros volta aos 135")

	# Filtro sobrevive a selecionar heroi (tela reconstrói no toque).
	main._set_collection_filter("", "lendario", "", false)
	await process_frame
	main._on_collection_tap("hero_biruso")
	await process_frame
	await process_frame
	check(_cards() == GameData.summon_pool("lendario").size(),
		"filtro persiste apos tocar num heroi")
	check(main.collection_selected == "hero_biruso",
		"preview trocou p/ o heroi tocado com filtro ativo")
	main._set_collection_filter("", "", "", false)
	await process_frame

	print("BUSCA/FILTRO ELENCO: %d passaram, %d falharam" % [passed, failed])
	quit(0 if failed == 0 else 1)
