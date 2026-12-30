extends SceneTree
## Testes da frente UI v1.7:
## - batalha: nenhum personagem cortado/escondido pela UI de baixo
##   (pes e corpo inteiro acima do painel de acoes) e placas abaixo
##   da faixa de legenda (HUD fora dos personagens)
## - kit placa-lamina integrado: botoes de batalha em tamanho normal
##   (56, igual aos outros), estados normal/pressed/disabled
## - configuracoes: VOLTAR dentro do painel de audio, sem sobrepor
## - cut-in: ator nao duplica (corpo some no splash) e sem zoom
##   cortando o inimigo da borda
## Rodar: godot --headless --path . --script res://tests/test_v17_ui.gd

const GameData = preload("res://src/data/game_data.gd")
const UiKit = preload("res://src/ui/ui_kit.gd")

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
	root.size = Vector2i(1280, 720) # deterministico (headless varia)
	root.content_scale_size = Vector2i(1280, 720)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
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
	main.save.data["crystals"] = 500

	_test_kit_textures()
	await _test_battle_layout(main)
	await _test_v18_audit(main)
	await _test_settings_back(main)
	await _test_cutin(main)

	print("V1.7 UI: %d passaram, %d falharam" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _test_kit_textures() -> void:
	var names: Array = [
		"botao-batalha-atacar", "botao-batalha-defender",
		"botao-batalha-especial", "botao-batalha-ultimate",
		"botao-batalha-itens", "botao-batalha-voltar", "botao-voltar",
		"botao-fugir", "botao-pular", "botao-entendi", "botao-escolher",
		"botao-principal-batalhar", "botao-principal-lutar",
		"botao-como-jogar", "botao-tutorial", "botao-som-ligado",
		"botao-som-mudo", "botao-toggle-on", "botao-toggle-off",
		"botao-velocidade-1x", "botao-velocidade-2x",
		"botao-invocar-x1", "botao-invocar-x10", "botao-ir-capitulos",
		"botao-proxima-fase", "botao-proximo-andar", "botao-lutar-de-novo",
		"botao-voltar-arena", "aba-inicio-ativa", "aba-batalha-inativa",
		"aba-invocacao-ativa", "aba-equipe-inativa", "aba-torre-ativa",
		"card-modo-capitulos", "card-modo-torre", "icone-tela-cheia",
		"icone-configuracoes", "icone-fechar",
	]
	var all_ok: bool = true
	for kit_name in names:
		for state in ["normal", "pressed"]:
			if UiKit.kit_texture(String(kit_name), state) == null:
				all_ok = false
				print("    falta textura ", kit_name, "-", state)
	check(all_ok, "texturas do kit placa-lamina carregam (%d placas)" % names.size())
	var btn: TextureButton = UiKit.kit_button("botao-batalha-atacar")
	check(btn.custom_minimum_size.y == UiKit.KIT_BTN_H
		and btn.texture_disabled != null
		and btn.stretch_mode == TextureButton.STRETCH_KEEP_ASPECT_CENTERED,
		"botao de batalha do kit em tamanho normal, sem esticar")
	btn.queue_free()


func _test_battle_layout(main: Control) -> void:
	main.show_battle()
	await process_frame
	await process_frame
	await create_timer(0.3).timeout
	var panel_top: float = main._action_panel.get_global_rect().position.y
	var view: Vector2 = main.get_viewport_rect().size
	check(main.card_nodes.size() == 6, "6 combatentes na arena")
	var feet_ok: bool = true
	var body_ok: bool = true
	var plate_ok: bool = true
	for uid in main.card_nodes:
		var node: Control = main.card_nodes[uid]
		if node.hero_home_feet_global().y > panel_top - 6.0:
			feet_ok = false
			print("    pes atras do painel: ", uid, " ",
				node.hero_home_feet_global().y, " > ", panel_top)
		var hero: Control = node.hero_node()
		var rect: Rect2 = hero.drawn_idle_rect()
		var global_rect: Rect2 = Rect2(hero.global_position + rect.position,
			rect.size)
		if global_rect.end.y > panel_top + 2.0 \
				or global_rect.position.y < 68.0 \
				or global_rect.position.x < -4.0 \
				or global_rect.end.x > view.x + 4.0:
			body_ok = false
			print("    corpo cortado: ", uid, " ", global_rect,
				" painel_top=", panel_top, " view=", view)
		# Placa (topo da vista + zona da seta) abaixo da legenda (98).
		if node.global_position.y + 34.0 < 98.0:
			plate_ok = false
			print("    placa sob a legenda: ", uid, " ",
				node.global_position.y + 34.0)
	check(feet_ok, "pes de todos acima do painel de acoes (ninguem escondido)")
	check(body_ok, "corpo inteiro de todos dentro da arena, sem corte")
	check(plate_ok, "placas abaixo da faixa de legenda (HUD fora do corpo)")
	# Colunas de acao do kit: 5, mesma altura, placa de batalha de 62.
	var columns: Array = main._actions_box.get_children()
	check(columns.size() == 5, "5 colunas de acao na batalha")
	var kit_ok: bool = columns.size() == 5
	var ult_disabled: bool = false
	for column in columns:
		if not column.has_meta("kit_button"):
			kit_ok = false
			continue
		var kit_btn: TextureButton = column.get_meta("kit_button")
		if kit_btn.custom_minimum_size.y != UiKit.BATTLE_BTN_H \
				or kit_btn.texture_normal == null \
				or column.custom_minimum_size.y != UiKit.BTN_ACTION_H:
			kit_ok = false
		if String(column.get_meta("action_kind", "")) == "ultimate":
			ult_disabled = kit_btn.disabled \
				and kit_btn.texture_disabled != null
	check(kit_ok, "acoes com placa do kit um pouco maior (62), altura unica")
	var rects_ok: bool = true
	var prev_end: float = -1.0
	for column in columns:
		var r: Rect2 = (column.get_meta("kit_button") as TextureButton).get_global_rect()
		if r.position.x < prev_end - 0.5 or r.end.x > view.x + 0.5 \
				or r.end.y > view.y + 0.5:
			rects_ok = false
			print("    placa sobreposta/fora: ", r, " view=", view)
		prev_end = r.end.x
	check(rects_ok, "placas de batalha sem sobreposicao e dentro da tela")
	check(ult_disabled, "ultimate sem energia usa estado disabled do kit")
	# Registro dentro do painel (nao flutua sobre os pes).
	check(main._log_panel.get_global_rect().position.y >= panel_top,
		"registro dentro do painel de acoes")


## Auditoria v1.8 (Silva): hub sem nome cortado, creditos sem
## VOLTAR sobre o texto, invocacao sem citar Zara/Niko, batalha
## sem cartao sobre sprite alheio.
func _all_labels(node: Node, out: Array) -> void:
	if node is Label:
		out.append(node)
	for child in node.get_children():
		_all_labels(child, out)


func _test_v18_audit(main: Control) -> void:
	root.size = Vector2i(1280, 720)
	await process_frame
	main.save.data["team"] = ["hero_escanoro", "hero_sasuken", "hero_killuo"]
	main.show_hub()
	await process_frame
	await process_frame
	var labels: Array = []
	_all_labels(main.screen_root, labels)
	var escanoro_ok: bool = false
	for label in labels:
		if label.text == "Escanoro":
			var font: Font = label.get_theme_font("font")
			var size_px: int = label.get_theme_font_size("font_size")
			var text_w: float = font.get_string_size(label.text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
			escanoro_ok = text_w <= label.size.x + 1.0
			print("    hub Escanoro texto=", text_w, " label=", label.size.x)
	check(escanoro_ok, "hub: nome Escanoro inteiro no card, sem corte")
	main.show_summon()
	await process_frame
	await process_frame
	labels.clear()
	_all_labels(main.screen_root, labels)
	var cites: bool = false
	for label in labels:
		if "Zara" in label.text or "Niko" in label.text:
			cites = true
	check(not cites, "invocacao: painel de chances nao cita Zara/Niko")
	main.show_credits()
	await process_frame
	await process_frame
	var panel_rect := Rect2()
	var back_rect := Rect2()
	var stack: Array = [main.screen_root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is PanelContainer and node.size.x > 1000.0:
			panel_rect = node.get_global_rect()
		if node is TextureButton and node.tooltip_text == "Voltar":
			back_rect = node.get_global_rect()
		for child in node.get_children():
			stack.append(child)
	var outro_rect := Rect2()
	labels.clear()
	_all_labels(main.screen_root, labels)
	for label in labels:
		if label.text.begins_with("Cenários MUGEN"):
			outro_rect = label.get_global_rect()
	check(panel_rect.encloses(back_rect)
		and outro_rect.size != Vector2.ZERO
		and not outro_rect.intersects(back_rect),
		"creditos: VOLTAR em fluxo, sem sobrepor o texto (%s x %s)"
		% [str(back_rect), str(outro_rect)])
	main.show_battle()
	await process_frame
	await create_timer(0.3).timeout
	var overlap_ok: bool = true
	for uid in main.card_nodes:
		var node: Control = main.card_nodes[uid]
		var plate: Rect2 = node.plate_global_rect()
		for other_uid in main.card_nodes:
			if other_uid == uid:
				continue
			var other: Control = main.card_nodes[other_uid]
			var hero: Control = other.hero_node()
			var rect: Rect2 = hero.drawn_idle_rect()
			var sprite_rect: Rect2 = Rect2(
				hero.global_position + rect.position, rect.size)
			if plate.intersects(sprite_rect):
				overlap_ok = false
				print("    cartao sobre sprite: ", uid, " ", plate,
					" x ", other_uid, " ", sprite_rect)
	check(overlap_ok, "batalha: nenhum cartao sobre sprite alheio")
	main.save.data["team"] = ["hero_gokun", "hero_naruko", "hero_ichiro"]


func _find_meta(node: Node, meta: String) -> Node:
	if node.has_meta(meta):
		return node
	for child in node.get_children():
		var found: Node = _find_meta(child, meta)
		if found != null:
			return found
	return null


func _test_settings_back(main: Control) -> void:
	main.show_settings()
	await process_frame
	await process_frame
	var panel: Control = _find_meta(main.screen_root, "settings_panel")
	var back: Control = _find_meta(main.screen_root, "settings_back")
	check(panel != null and back != null,
		"configuracoes com painel e VOLTAR do kit")
	if panel != null and back != null:
		var panel_rect: Rect2 = panel.get_global_rect()
		var back_rect: Rect2 = back.get_global_rect()
		check(panel_rect.encloses(back_rect),
			"VOLTAR dentro do painel de audio, sem sobrepor a borda (%s em %s)"
			% [str(back_rect), str(panel_rect)])
		check(panel_rect.end.y <= main.get_viewport_rect().size.y,
			"painel de audio inteiro na tela")


func _test_cutin(main: Control) -> void:
	main.show_battle()
	await process_frame
	await create_timer(0.4).timeout
	var actor_uid: String = ""
	for c in main.battle.combatants:
		c["hp"] = int(c["max_hp"]) * 4
		c["max_hp"] = int(c["max_hp"]) * 4
		if String(c["hero_id"]) == "hero_gokun":
			actor_uid = String(c["uid"])
			main.battle.current_uid = actor_uid
			c["energy"] = 100
	main.battle_busy = false
	main._refresh_battle()
	await process_frame
	main._on_player_action("ultimate")
	var guard: int = 0
	while not main.vfx.cutin_active() and guard < 80:
		guard += 1
		await create_timer(0.05).timeout
	check(main.vfx.cutin_active(), "cut-in da ultimate abriu")
	var actor_node: Control = main.card_nodes[actor_uid]
	check(not actor_node.hero_node().visible,
		"corpo do ator some no cut-in (sem duplicar o Gokun)")
	check(absf(float(main._cam_zoom) - 1.0) < 0.02,
		"sem zoom durante o cut-in (inimigo nao sai do quadro)")
	guard = 0
	while (main._ult_active or main.battle_busy) and guard < 300:
		guard += 1
		await create_timer(0.05).timeout
	check(not main._ult_active and not main.battle_busy,
		"cinematografica terminou e liberou a batalha")
	check(actor_node.hero_node().visible,
		"corpo do ator volta depois do cut-in")
