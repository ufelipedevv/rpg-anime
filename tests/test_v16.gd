extends SceneTree
## Testes da integracao UI v1.6 (frente C):
## - selecao nova: roster rolavel + preview, sprite sem corte p/ todos
## - padding padrao de botoes (batalha inclusive)
## - Torre: UI liga elite/mult/itens, marco paga uma vez, retroativo
## - ultimate cinematografica: trava de reentrada + dano so no impacto
## - audio: sliders/mudo persistem no save, trilha por tela
## Rodar: godot --headless --path . --script res://tests/test_v16.gd

const GameData = preload("res://src/data/game_data.gd")
const HeroSprites = preload("res://src/ui/hero_sprites.gd")
const UiKit = preload("res://src/ui/ui_kit.gd")
const SaveData = preload("res://src/core/save_data.gd")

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
	main.save.data["cleared_nodes"] = {"cap1_boss": true}
	main.save.data["battle_speed"] = 1

	_test_no_cut(main)
	await _test_selection_screen(main)
	await _test_button_padding(main)
	await _test_tower_flow(main)
	await _test_ultimate(main)
	await _test_audio_settings(main)

	print("V1.6 UI: %d passaram, %d falharam" % [passed, failed])
	quit(1 if failed > 0 else 0)


## Sprite inteiro dentro da caixa (margem de seguranca) p/ TODO o elenco:
## miniatura do roster, preview grande e carta de invocacao.
func _test_no_cut(main: Control) -> void:
	var boxes: Array = [
		["miniatura roster", main.SELECTION_THUMB_BOX],
		["preview grande", main.SELECTION_PREVIEW_MIN_BOX],
		["carta invocacao", Vector2(238, 250)],
		["palco escolha inicial", Vector2(346, 138)],
	]
	for entry in boxes:
		var box: Vector2 = entry[1]
		var worst: String = ""
		for hero_id in GameData.HEROES.keys():
			var rect: Rect2 = HeroSprites.fit_rect(String(hero_id), box, 5.0)
			if rect.position.x < 4.9 or rect.position.y < 4.9 \
					or rect.end.x > box.x - 4.9 or rect.end.y > box.y - 4.9:
				worst = String(hero_id)
		check(worst == "", "sem corte em %s p/ todos os herois%s" % [
			String(entry[0]), "" if worst == "" else " (pior: " + worst + ")"])


func _test_selection_screen(main: Control) -> void:
	main.show_collection()
	await process_frame
	await process_frame
	var scrolls: Array = []
	var previews: Array = []
	_find_by_meta(main.screen_root, "roster_scroll", scrolls)
	_find_by_meta(main.screen_root, "selection_preview", previews)
	check(scrolls.size() == 1 and scrolls[0] is ScrollContainer,
		"roster vertical rolavel (ScrollContainer) presente")
	check(previews.size() == 1, "painel grande de preview presente")
	var cards: Array = get_nodes_in_group("collection_card")
	check(cards.size() == main._summonable_total(),
		"roster lista todos os %d invocaveis" % main._summonable_total())
	# Preview do selecionado: sprite fit dentro do palco.
	main._on_collection_tap("hero_shinigami_aprendiz") # o mais largo
	await process_frame
	await process_frame
	var sprites: Array = []
	_find_by_meta(main.screen_root, "preview_sprite", sprites)
	check(sprites.size() == 1, "sprite do preview presente")
	if sprites.size() == 1:
		var spr: Control = sprites[0]
		var rect: Rect2 = spr.drawn_idle_rect()
		check(rect.position.x >= 4.9 and rect.position.y >= 4.9
			and rect.end.x <= spr.size.x - 4.9
			and rect.end.y <= spr.size.y - 4.9,
			"preview do heroi mais largo sem corte (rect %s em %s)" % [
				str(rect), str(spr.size)])
	# Trilha da selecao.
	check(main._music_wanted == "select", "trilha select na selecao")


func _find_by_meta(node: Node, meta: String, out: Array) -> void:
	if node.has_meta(meta):
		out.append(node)
	for child in node.get_children():
		_find_by_meta(child, meta, out)


func _test_button_padding(main: Control) -> void: # async
	var btn: Button = UiKit.big_button("TESTE", Color.html("#2563c9"), 22, 56)
	var style: StyleBoxFlat = btn.get_theme_stylebox("normal")
	check(style.content_margin_left == UiKit.BTN_PAD_X
		and style.content_margin_right == UiKit.BTN_PAD_X
		and style.content_margin_top == UiKit.BTN_PAD_Y
		and style.content_margin_bottom == UiKit.BTN_PAD_Y,
		"big_button usa o padding padrao")
	var gold: Button = UiKit.gold_button("TESTE", 24, 58)
	var gstyle: StyleBoxFlat = gold.get_theme_stylebox("normal")
	check(gstyle.content_margin_left == UiKit.BTN_PAD_X
		and gstyle.content_margin_top == UiKit.BTN_PAD_Y,
		"gold_button usa o padding padrao")
	btn.queue_free()
	gold.queue_free()
	# Botoes de batalha (v1.7): coluna unica com placa do kit em
	# um pouco maior (62, pedido do Felipe) + tecnica/descricao.
	main.show_battle()
	await process_frame
	await process_frame
	var heights: Array = []
	var kit_heights_ok: bool = true
	for child in main._actions_box.get_children():
		if child is Control and child.has_meta("kit_button"):
			heights.append(child.custom_minimum_size.y)
			var kit_btn: TextureButton = child.get_meta("kit_button")
			if kit_btn.custom_minimum_size.y != UiKit.BATTLE_BTN_H:
				kit_heights_ok = false
	check(heights.size() == 5 and heights.all(
		func(h: Variant) -> bool: return float(h) == UiKit.BTN_ACTION_H),
		"5 colunas de batalha com altura unica (%s)" % str(heights))
	check(kit_heights_ok,
		"placas de batalha do kit um pouco maiores (62)")


func _test_tower_flow(main: Control) -> void:
	# Retroativo: recorde 25 sem marcos marcados paga 10+25 uma vez.
	main.save.data["tower_best"] = 25
	main.save.data["tower_floor"] = 26
	main.save.data["tower_milestones"] = {}
	var crystals_before: int = int(main.save.data["crystals"])
	main.show_tower()
	await process_frame
	var expected_retro: int = GameData.tower_milestone_bonus(10) \
		+ GameData.tower_milestone_bonus(25)
	check(int(main.save.data["crystals"]) == crystals_before + expected_retro,
		"retroativo de marcos pago (+%d)" % expected_retro)
	check(main._tower_notice != "", "aviso de retroativo na tela da Torre")
	main.show_tower()
	await process_frame
	check(int(main.save.data["crystals"]) == crystals_before + expected_retro,
		"retroativo nao paga duas vezes")
	# Andar de marco/elite: batalha recebe elite, mult individual e itens.
	main.save.data["tower_best"] = 24
	main.save.data["tower_floor"] = 25
	main.save.data["tower_milestones"] = {"10": true}
	main.save.data["seen_dialogues"] = {"torre_intro": true}
	main._start_tower_battle()
	await process_frame
	await process_frame
	var info: Dictionary = GameData.tower_floor(25)
	check(main.battle != null, "batalha da Torre iniciou")
	var elite_count: int = 0
	for c in main.battle.combatants:
		if bool(c.get("elite", false)):
			elite_count += 1
	check(elite_count == 1, "elite marcado no combatente da Torre")
	check(int(main.battle.items.get("item_revive", 0)) == 2,
		"item_bonus do marco entrou no estoque (+1 pena)")
	check(main._music_wanted == "battle", "trilha battle na Torre (sem chefao)")
	# Vitoria no marco: concede tower_reward total e marca uma vez.
	var reward: Dictionary = GameData.tower_reward(25, 24, {"10": true})
	var crystals_pre_win: int = int(main.save.data["crystals"])
	var frags_pre: int = int((main.save.data["fragments"] as Dictionary).get(
		"hero_gokun", 0))
	main.battle.winner = "player"
	main._finish_battle()
	check(int(main.save.data["crystals"]) == crystals_pre_win + int(reward["crystals"]),
		"vitoria concede tower_reward total (+%d, sem somar base)" % int(reward["crystals"]))
	check(bool((main.save.data["tower_milestones"] as Dictionary).get("25", false)),
		"marco 25 marcado como pago")
	check(int((main.save.data["fragments"] as Dictionary).get("hero_gokun", 0))
		== frags_pre + int(reward["fragments_per_hero"]),
		"fragmentos do marco p/ equipe")
	check(int(main.save.data["tower_best"]) == 25
		and int(main.save.data["tower_floor"]) == 26,
		"recorde/andar avancaram")
	check(main._music_wanted == "victory", "stinger victory ao vencer")
	# Repetir o andar 25: sem bonus de marco de novo.
	main.save.data["tower_floor"] = 25
	main._start_tower_battle()
	await process_frame
	await process_frame
	var reward_repeat: Dictionary = GameData.tower_reward(25, 25,
		main.save.data["tower_milestones"])
	var crystals_pre_repeat: int = int(main.save.data["crystals"])
	main.battle.winner = "player"
	main._finish_battle()
	check(int(main.save.data["crystals"])
		== crystals_pre_repeat + int(reward_repeat["crystals"])
		and int(reward_repeat["milestone_bonus"]) == 0,
		"repeticao do marco sem bonus de novo")


func _test_ultimate(main: Control) -> void:
	main.show_battle()
	await process_frame
	await process_frame
	# Prepara: heroi do jogador com energia cheia e a vez dele.
	var actor: Dictionary = {}
	for c in main.battle.combatants:
		c["hp"] = int(c["max_hp"]) * 4
		c["max_hp"] = int(c["max_hp"]) * 4
		if String(c["hero_id"]) == "hero_gokun":
			actor = c
			c["energy"] = 100
	main.battle.current_uid = String(actor["uid"])
	main.battle_busy = false
	main._refresh_battle()
	await process_frame
	var enemy_hp_before: int = 0
	for c in main.battle.combatants:
		if String(c["team"]) == "enemy":
			enemy_hp_before += int(c["hp"])
	var combo_before: int = int(main.battle.combo_player)
	# Dispara sem esperar: cinematografica comeca, dano ainda NAO entrou.
	var accepted: bool = main._on_player_action("ultimate")
	check(accepted, "ultimate aceita")
	await process_frame
	check(main._ult_active, "cinematografica ativa (trava ligada)")
	var enemy_hp_during: int = 0
	for c in main.battle.combatants:
		if String(c["team"]) == "enemy":
			enemy_hp_during += int(c["hp"])
	check(enemy_hp_during == enemy_hp_before and not main._ult_impact_done,
		"dano NAO aplicado antes do frame de impacto")
	# Segunda ativacao simultanea e recusada.
	var second: bool = main._on_player_action("ultimate")
	check(not second, "segunda ultimate simultanea recusada")
	var direct: Dictionary = await main._play_ultimate_cinematic(
		String(actor["uid"]), main.selected_target_uid, main.battle_generation)
	check(not bool(direct["ok"])
		and String(direct["error"]) == "ultimate_em_andamento",
		"reentrada direta na cinematografica recusada")
	# Espera o impacto: dano entra so nele.
	var guard: int = 0
	while not main._ult_impact_done and guard < 200:
		guard += 1
		await create_timer(0.05).timeout
	check(main._ult_impact_done, "frame de impacto chegou")
	var combo_at_impact: int = int(main.battle.combo_player)
	var enemy_hp_after: int = 0
	for c in main.battle.combatants:
		if String(c["team"]) == "enemy":
			enemy_hp_after += int(c["hp"])
	check(enemy_hp_after < enemy_hp_before,
		"dano aplicado no impacto (%d -> %d)" % [enemy_hp_before, enemy_hp_after])
	# Espera a sequencia terminar e a batalha continuar integra.
	guard = 0
	while (main._ult_active or main.battle_busy) and guard < 300:
		guard += 1
		await create_timer(0.05).timeout
	check(not main._ult_active and not main.battle_busy,
		"cinematografica terminou e liberou a batalha")
	check(combo_at_impact > combo_before,
		"combo somou com a ultimate (batalha integra)")
	check(not main.battle.is_finished(), "batalha continua depois da ultimate")


func _test_audio_settings(main: Control) -> void:
	main.show_settings()
	await process_frame
	await process_frame
	var sliders: Array = []
	_find_sliders(main.screen_root, sliders)
	check(sliders.size() == 2, "sliders de musica e SFX presentes")
	# Ajusta pelos sliders e confere persistencia no save.
	for slider in sliders:
		slider.value = 40.0 if String(slider.get_meta("volume_key")) == "music_volume" else 55.0
	await process_frame
	check(absf(main.audio.music_volume() - 0.40) < 0.001
		and absf(main.audio.sfx_volume() - 0.55) < 0.001,
		"sliders ajustam volumes independentes")
	check(absf(float(main.save.data["music_volume"]) - 0.40) < 0.001
		and absf(float(main.save.data["sfx_volume"]) - 0.55) < 0.001,
		"volumes persistidos no save")
	# Mudo persiste e sobrevive a roundtrip do save.
	main.audio.set_muted(true)
	main._persist_audio_settings()
	var reloaded: RefCounted = SaveData.new()
	check(reloaded.from_dict(main.save.to_dict())
		and bool(reloaded.data.get("muted", false))
		and absf(float(reloaded.data["music_volume"]) - 0.40) < 0.001,
		"mudo+volumes sobrevivem ao roundtrip do save")
	main.audio.set_muted(false)
	main._persist_audio_settings()
	# Trilha por tela.
	main.show_hub()
	await process_frame
	check(main._music_wanted == "menu", "trilha menu no hub")
	main.show_chapters()
	await process_frame
	check(main._music_wanted == "explore", "trilha explore nos capitulos")
	main.show_collection()
	await process_frame
	check(main._music_wanted == "select", "trilha select no elenco")


func _find_sliders(node: Node, out: Array) -> void:
	if node is HSlider:
		out.append(node)
	for child in node.get_children():
		_find_sliders(child, out)
