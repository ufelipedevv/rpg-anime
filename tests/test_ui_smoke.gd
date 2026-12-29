extends SceneTree
## Smoke test da UI headless (v0.2): instancia a cena principal e abre as
## telas (escolha, hub, elenco, invocação, créditos, batalha), conferindo
## cenário de arena em todas, elenco inteiro visível e mira padrão.
## Rodar: godot --headless --path . --script res://tests/test_ui_smoke.gd

const GameData = preload("res://src/data/game_data.gd")

var failed: int = 0


func _initialize() -> void:
	await process_frame
	var scene: PackedScene = load("res://scenes/main.tscn")
	if scene == null:
		push_error("FAIL cena principal nao carregou")
		quit(1)
		return
	var main: Control = scene.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	_check_screen(main, "tela inicial (escolha ou hub)")
	main.show_choice()
	await process_frame
	_check_screen(main, "tela de escolha 1 de 3")
	main.save.data["chosen_hero_id"] = "hero_gokun"
	main.save.data["roster"] = ["hero_gokun", "hero_naruko", "hero_ichiro"]
	main.save.data["team"] = ["hero_gokun", "hero_naruko", "hero_ichiro"]
	main.show_hub()
	await process_frame
	_check_screen(main, "hub da arena")
	main.show_collection()
	await process_frame
	_check_screen(main, "tela de elenco/equipe")
	var cards: Array = get_nodes_in_group("collection_card")
	var total: int = 0
	for rarity in GameData.RARITY_ORDER:
		total += GameData.summon_pool(String(rarity)).size()
	if cards.size() != total:
		failed += 1
		push_error("FAIL elenco mostra %d cartoes, esperado %d (todos os invocaveis)" % [
			cards.size(), total])
	else:
		print("  ok - elenco mostra todos os %d herois invocaveis" % total)
	# Selecao v1.6: toque no roster so mostra no preview; equipe muda
	# no botao de confirmar do preview.
	main._on_collection_tap("hero_ichiro")
	await process_frame
	if main.collection_selected != "hero_ichiro" \
			or (main.save.data["team"] as Array).size() != 3:
		failed += 1
		push_error("FAIL toque no roster nao selecionou p/ preview")
	else:
		print("  ok - toque no roster seleciona p/ preview (equipe intacta)")
	main._on_collection_team_toggle("hero_ichiro")
	await process_frame
	if (main.save.data["team"] as Array).size() != 2:
		failed += 1
		push_error("FAIL confirmar no preview nao tirou heroi da equipe")
	else:
		print("  ok - confirmar no preview tira heroi da equipe")
	main._on_collection_team_toggle("hero_ichiro")
	await process_frame
	if (main.save.data["team"] as Array).size() != 3:
		failed += 1
		push_error("FAIL confirmar no preview nao recolocou heroi na equipe")
	else:
		print("  ok - confirmar no preview recoloca heroi na equipe")
	main._on_collection_team_toggle("hero_gokun_is") # nao tem: nao entra
	await process_frame
	if (main.save.data["team"] as Array).has("hero_gokun_is"):
		failed += 1
		push_error("FAIL heroi nao possuido entrou na equipe")
	else:
		print("  ok - silhueta (nao possuido) nao entra na equipe")
	main.show_chapters()
	await process_frame
	_check_screen(main, "mapa de capitulos")
	main.show_tower()
	await process_frame
	_check_screen(main, "torre (bloqueada sem chefao do cap1)")
	main.save.data["cleared_nodes"] = {"cap1_1": true, "cap1_2": true,
		"cap1_3": true, "cap1_boss": true}
	main.show_tower()
	await process_frame
	_check_screen(main, "torre liberada")
	main.show_summon()
	await process_frame
	_check_screen(main, "tela de invocacao")
	main.show_credits()
	await process_frame
	_check_screen(main, "tela de creditos dos sprites")
	main.show_help()
	await process_frame
	_check_screen(main, "tela como jogar (v0.5)")
	main.show_settings()
	await process_frame
	_check_screen(main, "tela de configuracoes (som/FX/tutorial)")
	# Acessibilidade (v0.5): toggles separados chegam no VFX e salvam.
	for key in ["reduce_shake", "reduce_flash", "reduce_particles"]:
		main.save.data[key] = true
	main._apply_fx_settings()
	if main.vfx.reduce_shake and main.vfx.reduce_flash \
			and main.vfx.reduce_particles:
		print("  ok - reduzir shake/flash/particulas aplicado no VFX")
	else:
		failed += 1
		push_error("FAIL toggles de acessibilidade nao chegaram no VFX")
	for key in ["reduce_shake", "reduce_flash", "reduce_particles"]:
		main.save.data[key] = false
	main._apply_fx_settings()
	# Audio v1.6: diretor presente, bloqueado ate o 1o toque (autoplay).
	if main.audio != null and not main.audio.is_unlocked():
		print("  ok - audio bloqueado ate o primeiro toque")
	else:
		failed += 1
		push_error("FAIL diretor de audio ausente/desbloqueado cedo")
	var vol_before: float = main.audio.music_volume()
	main._change_volume("music_volume", -10)
	await process_frame
	if absf(main.audio.music_volume() - (vol_before - 0.1)) > 0.001 \
			or absf(float(main.save.data["music_volume"])
				- main.audio.music_volume()) > 0.001:
		failed += 1
		push_error("FAIL volume de musica nao mudou/persistiu")
	else:
		print("  ok - volume de musica ajustavel e salvo (0..1)")
	main._change_volume("music_volume", 10)
	await process_frame
	# Tutorial guiado aparece na primeira batalha e e pulavel.
	main.save.data["tutorial_done"] = false
	main.show_battle()
	await process_frame
	_check_screen(main, "tela de batalha 3x3")
	if main._tutorial_panel == null or not main._tutorial_panel.visible:
		failed += 1
		push_error("FAIL tutorial nao apareceu na primeira batalha")
	else:
		print("  ok - tutorial guiado visivel na primeira batalha")
	main._tutorial_finish()
	await process_frame
	if main._tutorial_panel.visible or not bool(main.save.data["tutorial_done"]):
		failed += 1
		push_error("FAIL pular tutorial nao fechou/salvou")
	else:
		print("  ok - tutorial pulavel e salvo como feito")
	if main.battle == null or main.battle.peek_queue(6).size() != 6:
		failed += 1
		push_error("FAIL batalha da UI sem fila de turnos")
	else:
		print("  ok - batalha da UI com fila de turnos de 6")
	if main.card_nodes.size() != 6:
		failed += 1
		push_error("FAIL batalha sem os 6 combatentes na arena (%d)" % main.card_nodes.size())
	else:
		print("  ok - 6 combatentes em formacao na arena")
	var target: Dictionary = main.battle.get_combatant(main.selected_target_uid)
	if target.is_empty() or String(target["team"]) != "enemy" or not bool(target["alive"]):
		failed += 1
		push_error("FAIL mira padrao nao esta num inimigo vivo")
	else:
		print("  ok - mira padrao num inimigo vivo (%s)" % String(target["name"]))
	if main.orientation_overlay == null:
		failed += 1
		push_error("FAIL overlay de orientacao ausente")
	else:
		print("  ok - overlay 'vire o celular' presente (retrato)")
	# Dialogo (v1.5, bug do Felipe): toque avanca. 1o toque completa a
	# fala digitando, 2o avanca; toque simulado no botao invisivel.
	main.show_hub()
	await process_frame
	var dlg_done: Array = [false]
	main.show_dialogue("intro", func() -> void: dlg_done[0] = true)
	await process_frame
	var guard: int = 0
	while not dlg_done[0] and guard < 40:
		guard += 1
		var tap_btn: Button = null
		if main._dialogue_overlay != null:
			for child in main._dialogue_overlay.get_children():
				if child is Button and child.flat:
					tap_btn = child
		if tap_btn == null:
			break
		tap_btn.pressed.emit()
		await process_frame
	if dlg_done[0]:
		print("  ok - toque no dialogo avanca ate o fim (%d toques)" % guard)
	else:
		failed += 1
		push_error("FAIL toque no dialogo nao avancou (bug v1.4)")
	print("UI SMOKE: %s" % ("OK" if failed == 0 else "%d FALHAS" % failed))
	quit(1 if failed > 0 else 0)


func _check_screen(main: Control, label: String) -> void:
	if main.screen_root == null or main.screen_root.get_child_count() == 0:
		failed += 1
		push_error("FAIL tela vazia: " + label)
		return
	print("  ok - ", label)
	if get_nodes_in_group("arena_background").is_empty():
		failed += 1
		push_error("FAIL sem cenario de arena: " + label)
	else:
		print("  ok - cenario de arena presente: ", label)
