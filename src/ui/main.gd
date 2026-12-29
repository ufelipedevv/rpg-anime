extends Control
## Telas do jogo (v1.6: selecao com roster vertical + preview grande sem
## corte, padding padrao de botoes, Torre Infinita ligada na UI,
## ultimate cinematografica com dano no frame de impacto e audio
## chiptune completo via AudioDirector; v1.3: design da previa -- menu,
## BATALHAR dourado gigante, cards, abas fixas e heroi em destaque;
## v1.2: UI neo-fantasy da referencia do Felipe, ultimates
## tematicas por personagem, sistema de combos e correcao do corte de tela
## no fullscreen -- layout reconstruido a cada mudanca de tamanho).
## corpo a corpo com aproximacao/retorno, VFX por elemento, ultimates
## cinematograficas curtas, fullscreen + responsivo. Elenco inteiro com
## sprite proprio aprovado pelo Felipe em 26/12/2026, sem corpo repetido;
## nenhuma animacao nova de personagem -- so as aprovadas + Tween/VFX).
## - Conteudo: mapa de capitulos (3x4 com chefoes), Torre infinita com
##   chefao a cada 10, itens em batalha, estrelas por fragmentos, invocacao
##   x1/x10 com pity visivel, dialogos curtos pulaveis, velocidade 1x/2x.
## - Direcao de arte: arena em camadas por tela, fonte display, botoes
##   grandes com brilho, placas enxutas (personagem aparece, nao formulario).
## A tela so DESENHA e manda intencao para o nucleo (battle/summon/save).
## Orientacao web fora do Muse: retrato pede para virar; deitado, tela
## cheia. SEM rotacao de 90 graus.

const GameData = preload("res://src/data/game_data.gd")
const BattleCore = preload("res://src/core/battle_core.gd")
const SummonCore = preload("res://src/core/summon_core.gd")
const SaveData = preload("res://src/core/save_data.gd")
const PlaceholderScene: PackedScene = preload("res://scenes/hero_placeholder.tscn")
const HeroSprites = preload("res://src/ui/hero_sprites.gd")
const VfxScript = preload("res://src/ui/vfx.gd")
const SoundSynth = preload("res://src/ui/sound_synth.gd")
const ArenaBackground = preload("res://src/ui/arena_background.gd")
const BattleScenarios = preload("res://src/ui/battle_scenarios.gd")
const UiKit = preload("res://src/ui/ui_kit.gd")
const CombatantView = preload("res://src/ui/combatant_view.gd")
const PixelKit = preload("res://src/ui/pixel_kit.gd")
const AudioDirector = preload("res://src/ui/audio_director.gd")

const VERSION_TEXT: String = "v1.7 — elenco padronizado, cenários, equipe e arrastar lista"
const TAB_BAR_H: float = 72.0 # barra de abas fixa (v1.3)
# Formacao na arena: [x dos pes (fracao), fileira (0=frente, 1=tras),
# escala]. v1.7 (queixa do Felipe: Gokun escondido atras do painel):
# o Y dos pes NAO e fracao da tela -- e ancorado ACIMA do painel de
# acoes em qualquer proporcao (16:9, 20:9, 4:3), entao nenhum
# personagem fica cortado/escondido pela UI de baixo. X escalonado
# p/ a placa da frente nao cobrir o corpo de tras (HUD fora do corpo).
const PLAYER_FORMATION: Array = [
	[0.225, 0, 1.06], [0.088, 1, 0.94], [0.352, 1, 0.94],
]
const ENEMY_FORMATION: Array = [
	[0.775, 0, 1.06], [0.912, 1, 0.94], [0.648, 1, 0.94],
]
# Painel de acoes v1.7: registro (26) + botoes do kit em tamanho
# normal com tecnica/descricao (100) + margens. Registro DENTRO do
# painel -- a faixa flutuante antiga passava sobre os pes da frente.
const BATTLE_ACTION_H: float = 172.0

var save: RefCounted = SaveData.new()
var summon_core: RefCounted = SummonCore.new()
var battle: RefCounted = null
var screen_root: Control
var orientation_overlay: Control
var battle_log: Array = []
var selected_target_uid: String = ""
var battle_busy: bool = false
var battle_generation: int = 0
var reward_given: bool = false
var fullscreen_tried: bool = false
var last_summon_result: Dictionary = {}
var last_summon_batch: Array = []
var vfx: Control
var card_nodes: Dictionary = {}
var audio: Node = null # AudioDirector (v1.6): musica/SFX/volume/mudo
var _music_wanted: String = ""
var _preload_queue: Array = [] # tarefas de audio, 1 por quadro
var reduce_fx: bool = false
var collection_message: String = ""
var collection_selected: String = ""
var chapter_tab: int = 0
var chapter_selected_node: String = ""
var battle_context: Dictionary = {}
var _acting_uid: String = ""
var _items_open: bool = false
var _last_rewards: Dictionary = {}
var _dialogue_queue: Array = []
var _dialogue_done: Callable = Callable()
var _dialogue_overlay: Control = null
var _dialogue_body: Label = null # fala atual (efeito de digitacao v1.5)
var _dialogue_full_text: String = ""
var _dialogue_tween: Tween = null

var _battle_root: Control = null
var _queue_box: HBoxContainer = null
var _round_label: Label = null
var _log_label: Label = null
var _info_title: Label = null
var _info_name: Label = null
var _info_hint: Label = null
var _info_portrait: TextureRect = null
var _actions_box: HBoxContainer = null
var _finish_overlay: Control = null
var _boss_bar: Control = null
var _boss_label: Label = null
var _speed_button: TextureButton = null
var _tutorial_step: int = -1
var _tutorial_panel: PanelContainer = null
var _tutorial_label: Label = null
var _fs_button: TextureButton = null
var _fs_poll_acc: float = 0.0
var _action_signature: String = ""
var _queue_signature: String = ""
var _camera_tween: Tween = null
var _current_screen: String = "hub"
var _resize_pending: bool = false
var _last_view_size: Vector2 = Vector2.ZERO
var _phase_chevrons: Dictionary = {}
var _combo_panel: PanelContainer = null
var _combo_label: Label = null
var _combo_bonus_label: Label = null
var _enemy_combo_label: Label = null
var _wipe: Control = null
var _summon_animating: bool = false
# Ultimate cinematografica (v1.6): trava de reentrada + estado p/ teste.
var _ult_active: bool = false
var _ult_skip: bool = false
var _ult_impact_done: bool = false
var _ult_actor_uid: String = ""
var _arena_layer: Control = null # combatentes (camera zoom/pan so aqui)
var _action_panel: PanelContainer = null
var _top_bar: PanelContainer = null
var _log_panel: PanelContainer = null
var _letterbox: Control = null
var _battle_hud: Array = [] # todo o HUD normal (some na cinematografica)
var _cinematic_hidden: Dictionary = {} # node -> visibilidade anterior
var _last_turn_uid: String = ""
var _tower_notice: String = "" # aviso de retroativo de marcos


func _ready() -> void:
	summon_core.setup(int(Time.get_unix_time_from_system()) % 100000000)
	save.load_from_file()
	screen_root = Control.new()
	screen_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(screen_root)
	vfx = VfxScript.new()
	vfx.shake_target = screen_root
	add_child(vfx)
	_apply_fx_settings()
	_setup_audio()
	orientation_overlay = _make_orientation_overlay()
	add_child(orientation_overlay)
	_fs_button = _make_fullscreen_button()
	add_child(_fs_button)
	if OS.has_feature("web"):
		# Na web quem mostra o botao e o shell HTML (botao DOM real):
		# o clique dele e gesto direto, entao o Safari (iPad) aceita o
		# webkitRequestFullscreen e o iPhone cai no pseudo-fullscreen
		# do shell. Via JavaScriptBridge o gesto se perdia e o Safari
		# recusava/ignorava. O espaco no canto continua reservado.
		_fs_button.visible = false
	_wipe = PixelKit.PixelWipe.new()
	add_child(_wipe)
	_last_view_size = get_viewport_rect().size
	get_viewport().size_changed.connect(func() -> void:
		_resize_pending = true)
	if String(save.data.get("chosen_hero_id", "")) == "":
		show_choice()
	else:
		show_hub()


func _process(delta: float) -> void:
	_process_preload_queue()
	_process_roster_inertia(delta)
	var view_size: Vector2 = get_viewport_rect().size
	orientation_overlay.visible = view_size.y > view_size.x
	# CORTE DE TELA (v1.2): entrar/sair do fullscreen muda o viewport, mas
	# as telas sao montadas com posicoes absolutas do tamanho antigo -- era
	# isso que cortava parte da tela no moto g05. Agora a tela atual e
	# reconstruida no tamanho novo (batalha preserva o estado; se estiver
	# no meio de uma animacao, espera ela terminar).
	if _resize_pending and view_size != _last_view_size \
			and view_size.x > 0.0 and view_size.y > 0.0:
		if not battle_busy and not _ult_active and _dialogue_overlay == null:
			_resize_pending = false
			_last_view_size = view_size
			_rebuild_current_screen()
	elif view_size == _last_view_size:
		_resize_pending = false
	if _fs_button != null:
		var inset: Vector4 = _safe_insets()
		_fs_button.offset_left = -76.0 - inset.z
		_fs_button.offset_right = -10.0 - inset.z
		_fs_button.offset_top = 10.0 + inset.y
		_fs_button.offset_bottom = 62.0 + inset.y
		_fs_poll_acc += delta
		if _fs_poll_acc >= 0.6:
			_fs_poll_acc = 0.0
			_refresh_fullscreen_label()


func _rebuild_current_screen() -> void:
	match _current_screen:
		"choice":
			show_choice()
		"settings":
			show_settings()
		"help":
			show_help()
		"credits":
			show_credits()
		"chapters":
			show_chapters()
		"tower":
			show_tower()
		"summon":
			show_summon()
		"collection":
			show_collection()
		"battle":
			if battle != null:
				_build_battle_screen()
				_refresh_tutorial()
				_refresh_battle()
			else:
				show_hub()
		_:
			show_hub()


func _input(event: InputEvent) -> void:
	var pressed_input: bool = (event is InputEventMouseButton and event.pressed) \
		or (event is InputEventScreenTouch and event.pressed) \
		or (event is InputEventKey and event.pressed)
	if pressed_input:
		_unlock_audio() # 1o toque em qualquer tela destrava o som
	if _ult_active and pressed_input:
		# Toque pula a cinematografica COMPRIMINDO as esperas: a ordem
		# (cut-in -> carga -> impacto/dano -> finisher) nao muda, so
		# acelera -- sincronia som/VFX/dano preservada.
		_ult_skip = true
		if vfx != null and vfx.cutin_active():
			vfx.skip_cutin()
	# Direct Drag Scrolling do roster (dedo ou mouse na area da lista).
	if event is InputEventScreenTouch:
		if event.pressed:
			_roster_drag_begin(event.position)
		else:
			_roster_drag_end()
	elif event is InputEventScreenDrag:
		_roster_drag_move(event.position)
	elif event is InputEventMouseButton \
			and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_roster_drag_begin(event.position)
		else:
			_roster_drag_end()
	elif event is InputEventMouseMotion \
			and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_roster_drag_move(event.position)
	# Auto-fullscreen no primeiro toque: quem faz e o shell HTML, com
	# gesto direto no navegador (o Safari recusa pedido via Godot).


func _make_orientation_overlay() -> Control:
	var overlay: ColorRect = ColorRect.new()
	overlay.color = Color.html("#141c4a")
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg: Control = ArenaBackground.new()
	bg.set_variant("hub")
	overlay.add_child(bg)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(box)
	var phone: PanelContainer = UiKit.panel(Color(0.10, 0.12, 0.28, 0.92),
		UiKit.GOLD, 3, 18)
	phone.custom_minimum_size = Vector2(210, 112)
	phone.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var phone_label: Label = UiKit.label("⛶ ARENA", 26, UiKit.GOLD, 4, true)
	phone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	phone_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	phone.add_child(phone_label)
	box.add_child(phone)
	var title: Label = UiKit.label("VIRE O CELULAR", 48, Color.WHITE, 8, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var sub: Label = UiKit.label("O jogo é jogado deitado, em tela cheia.\nToque em ⛶ no canto para tela cheia.", 24, Color.WHITE, 4)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	overlay.visible = false
	# Celular girando em loop (apresentacao; sem animacao de personagem).
	phone.pivot_offset = Vector2(105, 56)
	var spin: Tween = phone.create_tween()
	spin.set_loops()
	spin.tween_property(phone, "rotation", -PI * 0.5, 0.9) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	spin.tween_interval(0.55)
	spin.tween_property(phone, "rotation", 0.0, 0.9) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	spin.tween_interval(0.55)
	return overlay


# ------------------------------------------------------- tela cheia (v1.1)
## Botao persistente em todas as telas (inclusive no aviso de girar).
## Web: Fullscreen API via JavaScriptBridge (entrada/saida normais do
## navegador); sem suporte, cai para o modo janela do Godot e, no pior
## caso, o jogo ja ocupa 100% do viewport pelo shell HTML/CSS.
func _make_fullscreen_button() -> TextureButton:
	# Icone do kit placa-lamina (v1.7), tamanho normal no canto.
	var button: TextureButton = UiKit.kit_button("icone-tela-cheia", 52,
		"Tela cheia")
	button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	button.offset_left = -76.0
	button.offset_right = -10.0
	button.offset_top = 10.0
	button.offset_bottom = 62.0
	button.z_index = 200
	button.z_as_relative = false
	button.pressed.connect(func() -> void:
		fullscreen_tried = true
		_toggle_fullscreen())
	return button


func _js_bridge() -> Object:
	if OS.has_feature("web") and Engine.has_singleton("JavaScriptBridge"):
		return Engine.get_singleton("JavaScriptBridge")
	return null


func _fullscreen_supported() -> bool:
	# Web sempre tem caminho: Fullscreen API (Android/Chrome/iPad) ou
	# pseudo-fullscreen do shell (Safari iPhone, sem a API).
	return true


func _is_fullscreen() -> bool:
	var bridge: Object = _js_bridge()
	if bridge != null:
		return bool(bridge.eval(
			"!!(window.__rpgFs && window.__rpgFs.isActive())", true))
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN


func _request_fullscreen(enter: bool) -> void:
	var bridge: Object = _js_bridge()
	if bridge != null:
		# Shell decide: API padrao, webkit (Safari iPad/Mac) ou
		# pseudo-fullscreen (Safari iPhone). Botao DOM do shell e o
		# caminho com gesto garantido; aqui e so fallback interno.
		bridge.eval("window.__rpgFs && window.__rpgFs.%s()"
			% ("enter" if enter else "exit"), true)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN
		if enter else DisplayServer.WINDOW_MODE_WINDOWED)


func _toggle_fullscreen() -> void:
	_request_fullscreen(not _is_fullscreen())
	_refresh_fullscreen_label()


func _refresh_fullscreen_label() -> void:
	if _fs_button == null:
		return
	if not _fullscreen_supported():
		UiKit.kit_set(_fs_button, "icone-tela-cheia", 52)
		_fs_button.tooltip_text = "Navegador sem tela cheia: o jogo já ocupa a tela toda"
		return
	var active: bool = _is_fullscreen()
	UiKit.kit_set(_fs_button,
		"icone-fechar" if active else "icone-tela-cheia", 52)
	_fs_button.tooltip_text = "Sair da tela cheia" if active else "Tela cheia"


## Insets da safe area (notch/barras) em coordenadas do viewport.
## x=esquerda, y=topo, z=direita, w=baixo. Sem safe area valida, zero.
func _safe_insets() -> Vector4:
	var window_size: Vector2i = DisplayServer.window_get_size()
	if window_size.x <= 0 or window_size.y <= 0:
		return Vector4.ZERO
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	if safe.size.x <= 0 or safe.size.y <= 0 \
			or safe.size.x > window_size.x or safe.size.y > window_size.y \
			or safe.position.x < 0 or safe.position.y < 0:
		return Vector4.ZERO
	var view: Vector2 = get_viewport_rect().size
	var ratio: Vector2 = view / Vector2(window_size)
	return Vector4(
		clampf(float(safe.position.x) * ratio.x, 0.0, 72.0),
		clampf(float(safe.position.y) * ratio.y, 0.0, 48.0),
		clampf(float(window_size.x - safe.end.x) * ratio.x, 0.0, 72.0),
		clampf(float(window_size.y - safe.end.y) * ratio.y, 0.0, 48.0))


# ------------------------------------------------------------------ helpers
func _clear_screen() -> void:
	# Cancelamento seguro: zoom/hit-stop nunca vazam para a proxima tela.
	Engine.time_scale = 1.0
	if _camera_tween != null and _camera_tween.is_valid():
		_camera_tween.kill()
	if vfx != null:
		vfx.scale = Vector2.ONE
		vfx.position = Vector2.ZERO
		vfx.set_camera_counter(1.0, Vector2.ZERO, get_viewport_rect().size * 0.5)
	_cam_zoom = 1.0
	_cam_pos = Vector2.ZERO
	screen_root.position = Vector2.ZERO
	screen_root.scale = Vector2.ONE
	_ult_active = false
	_ult_skip = false
	_arena_layer = null
	_battle_hud = []
	_cinematic_hidden = {}
	_action_panel = null
	_top_bar = null
	_log_panel = null
	_letterbox = null
	_action_signature = ""
	_queue_signature = ""
	for child in screen_root.get_children():
		screen_root.remove_child(child)
		child.queue_free()
	_battle_root = null
	_finish_overlay = null
	_dialogue_overlay = null
	card_nodes.clear()


func _new_screen(variant: String, music_track: String = "menu",
		scenario: String = "", scenario_floor: int = 0,
		scenario_boss: String = "") -> Control:
	_clear_screen()
	_play_music(music_track)
	var root: Control = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_root.add_child(root)
	var bg: Control = ArenaBackground.new()
	bg.set_variant(variant)
	# Cenario pixel da batalha (v1.7); telas de menu nao passam cenario.
	if scenario != "":
		bg.set_scenario(scenario, scenario_floor, scenario_boss)
	root.add_child(bg)
	# Transicao pixel wipe (v1.4): blocos varrem, conteudo entra em
	# degraus curtos. Nao bloqueia toque nem atrasa regra.
	root.modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.tween_property(root, "modulate:a", 1.0, 0.18) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if _wipe != null and is_instance_valid(_wipe):
		_wipe.play()
	return root


func _place(node: Control, x: float, y: float, w: float, h: float) -> Control:
	node.position = Vector2(x, y)
	node.size = Vector2(w, h)
	return node


func _title(text: String, font_size: int = 44, color: Color = Color.WHITE) -> Label:
	return UiKit.label(text, font_size, color, 8, true)


## Sprite parado fora da batalha: SEMPRE fit_to_box (v1.6) -- o idle
## inteiro cabe na caixa com margem, nada cortado em card/preview/
## miniatura. display_scale vira so referencia de sombra/aura.
func _hero_view(hero_id: String, w: float, h: float, flip: bool = false,
		display_scale: float = 1.0, silhouette: bool = false) -> Control:
	var node: Control = PlaceholderScene.instantiate()
	node.display_scale = display_scale
	node.fit_to_box = true
	node.fit_margin = 5.0
	node.set_anchors_preset(Control.PRESET_TOP_LEFT)
	node.custom_minimum_size = Vector2(w, h)
	node.size = Vector2(w, h)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.set_hero(GameData.get_hero(hero_id), flip, silhouette)
	return node


func _crystals_pill() -> PanelContainer:
	var pill: PanelContainer = UiKit.panel(Color(0.16, 0.12, 0.04, 0.92),
		UiKit.GOLD, 2, 999, 16, 7)
	var pill_label: Label = UiKit.label("◆ %d cristais" % int(save.data["crystals"]),
		21, Color.html("#ffd98a"), 4, true)
	pill_label.custom_minimum_size.x = 0.0 # nao forca a pilula alem do layout
	pill_label.clip_text = true
	pill_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pill.add_child(pill_label)
	return pill


func _roster_count() -> int:
	return (save.data["roster"] as Array).size()


func _summonable_total() -> int:
	var total: int = 0
	for rarity in GameData.RARITY_ORDER:
		total += GameData.summon_pool(String(rarity)).size()
	return total


func _persist() -> void:
	save.save_to_file()


func _fragments_of(hero_id: String) -> int:
	return int((save.data["fragments"] as Dictionary).get(hero_id, 0))


func _stars_of(hero_id: String) -> int:
	return GameData.stars_for_fragments(_fragments_of(hero_id))


func _cleared() -> Dictionary:
	return save.data["cleared_nodes"]


# --------------------------------------------------------------- nível / XP
func _xp_of(hero_id: String) -> int:
	return int((save.data.get("hero_xp", {}) as Dictionary).get(hero_id, 0))


func _level_of(hero_id: String) -> int:
	return GameData.level_for_xp(_xp_of(hero_id))


## Concede XP da batalha (+ objetivo de primeira vez) para a equipe; quem
## ficou no banco recebe metade, para trocar de equipe nao punir.
## Devolve {lines: [texto por heroi da equipe], level_ups: int}.
func _grant_xp(team_ids: Array, battle_xp: int, objective_xp: int) -> Dictionary:
	var hero_xp: Dictionary = (save.data.get("hero_xp", {}) as Dictionary).duplicate()
	var lines: Array = []
	var level_ups: int = 0
	var full_gain: int = battle_xp + objective_xp
	for hero_id in team_ids:
		var id: String = String(hero_id)
		var before: int = GameData.level_for_xp(int(hero_xp.get(id, 0)))
		hero_xp[id] = int(hero_xp.get(id, 0)) + full_gain
		var after: int = GameData.level_for_xp(int(hero_xp[id]))
		if after > before:
			level_ups += 1
		var progress: Dictionary = GameData.xp_progress(int(hero_xp[id]))
		var line: String = "%s +%d XP → Nv %d" % [
			String(GameData.get_hero(id)["name"]), full_gain, after]
		if after > before:
			line += "  ★ SUBIU DE NÍVEL!"
		elif int(progress["need"]) > 0:
			line += " (%d/%d)" % [int(progress["into"]), int(progress["need"])]
		else:
			line += " (máximo)"
		lines.append(line)
	var bench_gain: int = int(round(float(full_gain) * GameData.BENCH_XP_FACTOR))
	if bench_gain > 0:
		for hero_id in save.data["roster"]:
			var id: String = String(hero_id)
			if not team_ids.has(id):
				hero_xp[id] = int(hero_xp.get(id, 0)) + bench_gain
	save.data["hero_xp"] = hero_xp
	return {"lines": lines, "level_ups": level_ups, "bench_gain": bench_gain}


func _team_padded() -> Array:
	var team: Array = (save.data["team"] as Array).duplicate()
	var roster: Array = save.data["roster"]
	for hero_id in roster:
		if team.size() >= 3:
			break
		if not team.has(String(hero_id)):
			team.append(String(hero_id))
	while team.size() < 3:
		team.append(String(GameData.STARTING_COMPANION_IDS[
			team.size() % GameData.STARTING_COMPANION_IDS.size()]))
	return team.slice(0, 3)


func _short_name(hero_id: String) -> String:
	return GameData.short_name(hero_id)


func _back_button(root: Control, x: float, y: float, w: float = 220.0) -> TextureButton:
	# Placa VOLTAR do kit (v1.7), centrada no slot, sem esticar.
	var back: TextureButton = UiKit.kit_button("botao-voltar", 56, "Voltar")
	back.pressed.connect(func() -> void:
		_play_sound("nav", -8.0)
		show_hub())
	var kit_w: float = UiKit.kit_width("botao-voltar", 56)
	root.add_child(_place(back, x + maxf(0.0, (w - kit_w) * 0.5), y, kit_w, 56))
	return back


func _screen_header(root: Control, title_text: String, subtitle: String,
		title_color: Color = Color.WHITE) -> void:
	# Margem segura (reauditoria v1.6): titulo fora do ornamento de
	# canto (x >= 64), selo ARENA na linha da barra de destaque (nunca
	# sobre titulo/subtitulo) e subtitulo com faixa propria ate y=102.
	# Conteudo das telas com header comeca em y >= 108.
	var view: Vector2 = get_viewport_rect().size
	root.add_child(_place(_title(title_text, 46, title_color), 88, 6, 760, 50))
	root.add_child(_place(UiKit.accent_bar(UiKit.GOLD, 170.0), 92, 60, 170, 6))
	root.add_child(_place(UiKit.chevron("◆ ARENA", UiKit.NEO_BLUE, true, 14),
		286, 50, 140, 26))
	var sub: Label = UiKit.label(subtitle, 19, Color(1, 1, 1, 0.95), 5)
	sub.clip_text = true
	root.add_child(_place(sub, 90, 78, view.x - 478, 26))
	var crystals: PanelContainer = _crystals_pill()
	root.add_child(_place(crystals, view.x - 368, 16, 270, 46))


# -------------------------------------------------------------------- áudio
## Audio chiptune completo (v1.6) via AudioDirector: trilha por tela com
## crossfade (menu/select/explore/battle/boss + stingers victory/defeat),
## pool de 8 vozes com prioridade (sem sobreposicao excessiva), volumes
## independentes + mudo persistidos no save, identidade por heroi em
## basic/special/ultimate. Sintese sob demanda: NUNCA make_all() de uma
## vez no celular -- preload em fila, 1 item por quadro, nas transicoes.
func _setup_audio() -> void:
	audio = AudioDirector.new()
	add_child(audio)
	audio.apply_settings(save.data) # aceita legado 70/90 e novo 0..1
	# Normaliza o save para o formato novo (0..1 + muted) sem perder valor.
	save.data.merge(audio.get_settings(), true)


func _apply_fx_settings() -> void:
	reduce_fx = bool(save.data.get("reduce_shake", false)) \
		and bool(save.data.get("reduce_flash", false)) \
		and bool(save.data.get("reduce_particles", false))
	if vfx != null:
		vfx.reduce_fx = false
		vfx.reduce_shake = bool(save.data.get("reduce_shake", false))
		vfx.reduce_flash = bool(save.data.get("reduce_flash", false))
		vfx.reduce_particles = bool(save.data.get("reduce_particles", false))


## Fila de preload: 1 sintese por quadro, fora do caminho do toque.
func _queue_preload(task: Array) -> void:
	_preload_queue.append(task)


func _process_preload_queue() -> void:
	if _preload_queue.is_empty() or audio == null:
		return
	var task: Array = _preload_queue.pop_front()
	match String(task[0]):
		"track":
			audio.preload_track(String(task[1]))
		"sfx":
			audio.preload_sfx(task[1])
		"hero_skill":
			audio.preload_hero_skill(String(task[1]), String(task[2]),
				String(task[3]))
		"play_track":
			# So toca se a tela ainda quer esta trilha (troca rapida).
			if _music_wanted == String(task[1]):
				audio.play_music(String(task[1]))


## Troca a trilha da tela. Antes do 1o toque o diretor so guarda a
## desejada; a sintese da trilha entra na fila (quadro livre) e o play
## vem no quadro seguinte, sem travar a troca de tela.
func _play_music(track: String) -> void:
	var wanted: String = "menu" if track == "hub" else track
	_music_wanted = wanted
	if audio == null:
		return
	if not audio.is_unlocked():
		audio.play_music(wanted) # registra; unlock toca
		_queue_preload(["track", wanted])
		return
	_queue_preload(["track", wanted])
	_queue_preload(["play_track", wanted])


func _stop_music() -> void:
	_music_wanted = ""
	if audio != null:
		audio.stop_music()


## Primeiro toque/tecla em qualquer tela destrava o audio (autoplay web)
## e pre-gera os sons de interface mais usados.
func _unlock_audio() -> void:
	if audio == null or audio.is_unlocked():
		return
	audio.unlock()
	_queue_preload(["sfx", ["nav", "select", "confirm", "cancel", "card"]])
	if _music_wanted != "":
		_queue_preload(["track", _music_wanted])
		_queue_preload(["play_track", _music_wanted])


## SFX generico do catalogo (interface/combate). volume_db mantido da
## assinatura antiga para os call sites nao mudarem.
func _play_sound(sound_name: String, volume_db: float = 0.0) -> void:
	if audio != null:
		audio.play_sfx(sound_name, -1, volume_db)


## Som com identidade do personagem (basic/special/ultimate proprios).
func _play_hero_skill(hero_id: String, kind: String,
		volume_db: float = 0.0) -> void:
	if audio != null:
		audio.play_hero_skill(hero_id, kind, GameData.element_of(hero_id),
			volume_db)


## Configuracoes de audio -> save (persistido na hora).
func _persist_audio_settings() -> void:
	if audio != null:
		save.data.merge(audio.get_settings(), true)
	_persist()


# ------------------------------------------------------------------ diálogos
## Diálogo curto e pulável (história básica de arena). Mostra 1 fala por vez
## com retrato; tocar avança, botão PULAR fecha tudo. Chama done no fim.
func show_dialogue(dialogue_id: String, done: Callable = Callable()) -> void:
	var lines: Array = GameData.DIALOGUES.get(dialogue_id, [])
	if lines.is_empty():
		if done.is_valid():
			done.call()
		return
	_dialogue_queue = lines.duplicate()
	_dialogue_done = done
	_next_dialogue_line()


func _next_dialogue_line() -> void:
	if _dialogue_overlay != null and is_instance_valid(_dialogue_overlay):
		_dialogue_overlay.queue_free()
		_dialogue_overlay = null
	if _dialogue_queue.is_empty():
		var done: Callable = _dialogue_done
		_dialogue_done = Callable()
		if done.is_valid():
			done.call()
		return
	var line: Dictionary = _dialogue_queue.pop_front()
	var view: Vector2 = get_viewport_rect().size
	var overlay: Control = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	screen_root.add_child(overlay)
	_dialogue_overlay = overlay
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.08, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var panel: PanelContainer = UiKit.panel(Color(0.05, 0.06, 0.16, 0.96),
		UiKit.GOLD, 2, 18, 18, 12)
	overlay.add_child(_place(panel, view.x * 0.5 - 470, view.y - 196, 940, 150))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	var speaker: String = String(line.get("speaker", ""))
	if speaker != "":
		var portrait: TextureRect = UiKit.portrait(speaker, 112,
			speaker.begins_with("boss_"))
		row.add_child(portrait)
	var text_box: VBoxContainer = VBoxContainer.new()
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_box.add_theme_constant_override("separation", 4)
	row.add_child(text_box)
	text_box.add_child(UiKit.label(String(line.get("name", "")), 24, UiKit.GOLD, 4, true))
	var body: Label = UiKit.label(String(line.get("text", "")), 22, Color.WHITE, 3)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_box.add_child(body)
	# v1.5: fala digitando; 1o toque completa, 2o avanca.
	_dialogue_body = body
	_dialogue_full_text = body.text
	body.visible_ratio = 0.0
	if _dialogue_tween != null and _dialogue_tween.is_valid():
		_dialogue_tween.kill()
	_dialogue_tween = create_tween()
	_dialogue_tween.tween_property(body, "visible_ratio", 1.0,
		maxf(0.35, float(_dialogue_full_text.length()) * 0.018))
	var hint: Label = UiKit.label("toque para continuar ▶", 18, UiKit.MUTED, 3)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	text_box.add_child(hint)
	var skip: TextureButton = UiKit.kit_button("botao-pular", 56, "Pular diálogo")
	overlay.add_child(_place(skip, view.x - 24 - UiKit.kit_width("botao-pular", 56),
		24, UiKit.kit_width("botao-pular", 56), 56))
	skip.pressed.connect(func() -> void:
		_dialogue_queue.clear()
		_next_dialogue_line())
	# v1.5 (bug do Felipe): o toque ficava preso nos filhos do overlay
	# (dim/painel consomem o gui_input antes do pai). Agora dim e painel
	# nao consomem, e um botao invisivel de tela cheia por cima de tudo
	# (menos o PULAR) recebe o toque em qualquer lugar da caixa/tela.
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tap: Button = Button.new()
	tap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tap.flat = true
	tap.focus_mode = Control.FOCUS_NONE
	for style_name in ["normal", "hover", "pressed", "focus"]:
		tap.add_theme_stylebox_override(style_name, StyleBoxEmpty.new())
	overlay.add_child(tap)
	overlay.move_child(skip, overlay.get_child_count() - 1)
	tap.pressed.connect(_dialogue_tap)


## Toque no dialogo: digitando -> completa a fala; completa -> avanca.
func _dialogue_tap() -> void:
	if _dialogue_body != null and is_instance_valid(_dialogue_body) \
			and _dialogue_body.visible_ratio < 1.0:
		if _dialogue_tween != null and _dialogue_tween.is_valid():
			_dialogue_tween.kill()
		_dialogue_body.visible_ratio = 1.0
		return
	_next_dialogue_line()


func _maybe_dialogue(dialogue_id: String, done: Callable) -> void:
	var seen: Dictionary = save.data["seen_dialogues"]
	if bool(seen.get(dialogue_id, false)):
		done.call()
		return
	seen[dialogue_id] = true
	save.data["seen_dialogues"] = seen
	_persist()
	show_dialogue(dialogue_id, done)


# ------------------------------------------------------------ escolha 1 de 3
func show_choice() -> void:
	_current_screen = "choice"
	battle_generation += 1
	var root: Control = _new_screen("escolha", "select")
	var view: Vector2 = get_viewport_rect().size
	var title: Label = _title("RPG ANIME — Lendas em Turnos", 48)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_place(title, 0, 12, view.x, 60))
	var sub: Label = UiKit.label(
		"Heróis de vários mundos reunidos numa arena contra chefões cada vez mais fortes.\nEscolha seu primeiro herói — os outros dois podem vir depois na invocação.",
		20, Color(1, 1, 1, 0.96), 5)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_place(sub, view.x * 0.5 - 560, 74, 1120, 56))
	var card_w: float = 378.0
	var card_h: float = 492.0
	var gap: float = 22.0
	var x0: float = (view.x - (card_w * 3.0 + gap * 2.0)) * 0.5
	var styles: Dictionary = {
		"hero_gokun": ["EQUILIBRADO", "Fácil de aprender. Dano em área\npara limpar o campo."],
		"hero_naruko": ["VELOCIDADE", "A mais rápida da arena.\nAge primeiro e prepara o campo."],
		"hero_ichiro": ["CRÍTICO", "Espadachim de dano altíssimo\nnum alvo só. Defesa baixa."],
	}
	for i in GameData.STARTER_IDS.size():
		var hero_id: String = String(GameData.STARTER_IDS[i])
		var hero: Dictionary = GameData.get_hero(hero_id)
		var hero_color: Color = HeroSprites.energy_color(hero_id)
		var card: PanelContainer = UiKit.panel(Color(0.05, 0.07, 0.18, 0.92),
			hero_color, 3, 22, 16, 12)
		root.add_child(_place(card, x0 + float(i) * (card_w + gap), 138, card_w, card_h))
		UiKit.animate_in(card, float(i) * 0.09)
		var box: VBoxContainer = VBoxContainer.new()
		box.add_theme_constant_override("separation", 5)
		card.add_child(box)
		var name_row: HBoxContainer = HBoxContainer.new()
		name_row.alignment = BoxContainer.ALIGNMENT_CENTER
		name_row.add_theme_constant_override("separation", 10)
		box.add_child(name_row)
		name_row.add_child(UiKit.label(String(hero["name"]), 36, Color.WHITE, 6, true))
		name_row.add_child(UiKit.rarity_pill(String(hero["rarity"]), 16))
		var role: Label = UiKit.label(String(styles[hero_id][0]), 17, hero_color, 4, true)
		role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(role)
		# Palco com halo na cor do herói atrás do sprite.
		var stage: Control = Control.new()
		stage.custom_minimum_size = Vector2(card_w - 32, 138)
		stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.clip_contents = false # sprite fit: nada p/ cortar
		box.add_child(stage)
		var halo: Panel = Panel.new()
		var halo_style: StyleBoxFlat = StyleBoxFlat.new()
		halo_style.bg_color = Color(hero_color.r, hero_color.g, hero_color.b, 0.20)
		halo_style.set_corner_radius_all(999)
		halo_style.border_color = Color(hero_color.r, hero_color.g, hero_color.b, 0.55)
		halo_style.set_border_width_all(2)
		halo.add_theme_stylebox_override("panel", halo_style)
		halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(_place(halo, (card_w - 32) * 0.5 - 69, 0, 138, 138))
		var sprite: Control = _hero_view(hero_id, card_w - 32, 138, false, 0.72)
		stage.add_child(_place(sprite, 0, 0, card_w - 32, 138))
		var style: Label = UiKit.label(String(styles[hero_id][1]), 17, UiKit.MUTED, 3)
		style.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(style)
		for stat in [["HP", int(hero["hp"]), 440], ["ATK", int(hero["atk"]), 95],
				["DEF", int(hero["def"]), 42], ["VEL", int(hero["speed"]), 130]]:
			var stat_row: HBoxContainer = HBoxContainer.new()
			stat_row.add_theme_constant_override("separation", 8)
			box.add_child(stat_row)
			var stat_name: Label = UiKit.label(String(stat[0]), 14, Color.WHITE, 3, true)
			stat_name.custom_minimum_size = Vector2(44, 0)
			stat_row.add_child(stat_name)
			var bar: Control = UiKit.progress_bar(
				float(stat[1]) / float(stat[2]), hero_color, 11.0)
			bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bar.custom_minimum_size = Vector2(0, 11)
			bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			stat_row.add_child(bar)
			var stat_value: Label = UiKit.label(str(int(stat[1])), 14, Color.WHITE, 3, true)
			stat_value.custom_minimum_size = Vector2(48, 0)
			stat_row.add_child(stat_value)
		var tech: Label = UiKit.label("%s %s • status: %s\nEspecial: %s  •  Ultimate: %s" % [
			GameData.element_icon(String(hero["element"])),
			GameData.element_name(String(hero["element"])),
			String(GameData.STATUS_DEFS[String(hero["status"])]["name"]),
			GameData.technique_name(hero_id, "special"),
			GameData.technique_name(hero_id, "ultimate")], 16, Color.html("#ffd98a"), 3)
		tech.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(tech)
		var choose: TextureButton = UiKit.kit_button("botao-escolher", 56,
			"Escolher " + String(hero["name"]))
		choose.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var picked: String = hero_id
		choose.pressed.connect(func() -> void: _on_choose_starter(picked))
		box.add_child(choose)
	var credits: Label = UiKit.label(
		"Jogo de fã gratuito, sem monetização. Sprites de packs MUGEN de fã (autores nos créditos do hub).",
		15, Color(1, 1, 1, 0.88), 4)
	credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_place(credits, 0, view.y - 32, view.x, 24))


func _on_choose_starter(hero_id: String) -> void:
	save.data["chosen_hero_id"] = hero_id
	var roster: Array = [hero_id]
	for companion in GameData.STARTING_COMPANION_IDS:
		roster.append(String(companion))
	save.data["roster"] = roster
	save.data["team"] = roster.duplicate()
	_persist()
	_play_sound("summon")
	show_hub()
	_maybe_dialogue("intro", func() -> void: pass)


# ----------------------------------------------------------------------- hub
func show_hub() -> void:
	_current_screen = "hub"
	battle_generation += 1
	battle = null
	var root: Control = _new_screen("hub")
	var view: Vector2 = get_viewport_rect().size
	var inset: Vector4 = _safe_insets()
	var content_h: float = view.y - TAB_BAR_H - 14
	# ---- Logo (previa): RPG ANIME / LENDAS EM TURNOS, ouro + ciano.
	var logo_x: float = 88 + inset.x # margem segura (glifo comeca ~12px antes do x)
	var logo_w: float = view.x * 0.52
	var logo: Label = _title("RPG ANIME", 44) # cabe ao lado das pilulas de recurso
	root.add_child(_place(logo, logo_x, 18, logo_w, 56))
	root.add_child(_place(UiKit.accent_bar(UiKit.GOLD, 250.0), logo_x + 4, 80, 250, 6))
	var logo_sub: Label = UiKit.label("◆  LENDAS EM TURNOS  ◆", 24, UiKit.GOLD, 5, true)
	root.add_child(_place(logo_sub, logo_x + 2, 92, logo_w, 32))
	# ---- Recursos no topo a direita (sem cara de compra: sem "+").
	var status: HBoxContainer = HBoxContainer.new()
	status.add_theme_constant_override("separation", 10)
	status.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(_place(status, view.x - 812 - inset.z, 18, 728, 46))
	# Pilulas no tamanho do conteudo (sem esticar ate o logo/botao fs).
	var crystals_pill: PanelContainer = _crystals_pill()
	crystals_pill.size_flags_horizontal = Control.SIZE_SHRINK_END
	crystals_pill.custom_minimum_size = Vector2(270, 46)
	crystals_pill.clip_contents = true
	status.add_child(crystals_pill)
	var record: PanelContainer = UiKit.panel(UiKit.PANEL_BG, Color(1, 1, 1, 0.25), 2, 999, 16, 7)
	var record_label: Label = UiKit.label("V%d • D%d" % [
		int(save.data["wins"]), int(save.data["losses"])], 19, Color.WHITE, 3, true)
	record_label.custom_minimum_size.x = 0.0
	record_label.clip_text = true
	record_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	record.add_child(record_label)
	record.size_flags_horizontal = Control.SIZE_SHRINK_END
	record.custom_minimum_size = Vector2(202, 46)
	record.clip_contents = true
	status.add_child(record)
	var roster_pill: PanelContainer = UiKit.panel(UiKit.PANEL_BG,
		Color.html("#3fa7ff"), 2, 999, 16, 7)
	var roster_label: Label = UiKit.label("Heróis %d/%d" % [
		_roster_count(), _summonable_total()], 19, Color.WHITE, 3, true)
	roster_label.custom_minimum_size.x = 0.0
	roster_label.clip_text = true
	roster_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	roster_pill.add_child(roster_label)
	roster_pill.size_flags_horizontal = Control.SIZE_SHRINK_END
	roster_pill.custom_minimum_size = Vector2(236, 46)
	roster_pill.clip_contents = true
	status.add_child(roster_pill)
	# ---- Herói do jogador em destaque a direita, inteiro na area segura.
	var chosen_id: String = String(save.data.get("chosen_hero_id", ""))
	if chosen_id == "" or GameData.get_hero(chosen_id).is_empty():
		chosen_id = String(_team_padded()[0])
	var chosen: Dictionary = GameData.get_hero(chosen_id)
	var hero_cx: float = view.x * 0.795
	var feet_y: float = content_h - 78 # placa de 68px inteira acima das abas
	# Halo atras do heroi na cor da energia dele.
	var halo_color: Color = HeroSprites.energy_color(chosen_id)
	var halo: Control = PixelKit.PixelRing.new()
	halo.setup(Color(halo_color.r, halo_color.g, halo_color.b, 0.85), 7.0, 1.0)
	var halo_r: float = minf(215.0, content_h * 0.36)
	root.add_child(_place(halo, hero_cx - halo_r, feet_y - halo_r * 1.72,
		halo_r * 2.0, halo_r * 2.0))
	var hero_sprite: Control = _hero_view(chosen_id, 380, 430, false, 1.85)
	root.add_child(_place(hero_sprite, hero_cx - 190, feet_y - 424, 380, 430))
	# Placa do heroi: nome, estrelas, raridade, nivel.
	var plate: PanelContainer = UiKit.panel(Color(0.016, 0.035, 0.075, 0.94),
		UiKit.GOLD, 2, 14, 14, 6)
	root.add_child(_place(plate, hero_cx - 150, feet_y + 4, 300, 68))
	var plate_box: VBoxContainer = VBoxContainer.new()
	plate_box.add_theme_constant_override("separation", 0)
	plate_box.alignment = BoxContainer.ALIGNMENT_CENTER
	plate.add_child(plate_box)
	var plate_name: Label = UiKit.label(String(chosen["name"]), 23, Color.WHITE, 5, true)
	plate_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plate_box.add_child(plate_name)
	var plate_sub: Label = UiKit.label("%s %s · Nv %d %s" % [
		UiKit.stars_text(_stars_of(chosen_id)),
		GameData.rarity_name(String(chosen["rarity"])).to_upper(),
		_level_of(chosen_id), GameData.element_icon(String(chosen["element"]))],
		15, UiKit.GOLD, 3, true)
	plate_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plate_box.add_child(plate_sub)
	var team: Array = _team_padded()
	# ---- Coluna esquerda: BATALHAR gigante + cards (previa).
	var col_x: float = logo_x
	var col_w: float = view.x * 0.50
	var next_node: String = _next_uncleared_node()
	var battle_btn: TextureButton = UiKit.kit_button(
		"botao-principal-batalhar", 92, "Batalhar")
	root.add_child(_place(battle_btn,
		col_x + maxf(0.0, (col_w - UiKit.kit_width("botao-principal-batalhar", 92)) * 0.5),
		158, UiKit.kit_width("botao-principal-batalhar", 92), 92))
	UiKit.animate_in(battle_btn, 0.02)
	battle_btn.pressed.connect(func() -> void:
		_play_sound("nav", -8.0)
		if next_node != "":
			_start_chapter_battle(next_node)
		else:
			show_battle())
	var next_label: String = "Batalha rápida 3x3"
	if next_node != "":
		next_label = "Próxima fase: " + String(GameData.chapter_node(next_node)["name"])
	var next_hint: Label = UiKit.label(next_label, 17, Color(1, 1, 1, 0.94), 4, true)
	next_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_place(next_hint, col_x, 266, col_w, 26))
	var cards: HBoxContainer = HBoxContainer.new()
	cards.add_theme_constant_override("separation", 14)
	root.add_child(_place(cards, col_x, 300, col_w, 112))
	var cleared_count: int = _cleared().size()
	var chapters_card: Control = _mode_card("card-modo-capitulos",
		"%d/12 fases vencidas" % cleared_count,
		func() -> void: show_chapters())
	chapters_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.add_child(chapters_card)
	var tower_card: Control = _mode_card("card-modo-torre",
		"Andar %d • rec. %d" % [int(save.data["tower_floor"]),
			int(save.data["tower_best"])],
		func() -> void: show_tower())
	tower_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.add_child(tower_card)
	UiKit.animate_in(cards, 0.10)
	# Progresso + atalhos secundarios (como jogar/creditos/config).
	var team_levels: Array = []
	for hero_id in team:
		team_levels.append(_level_of(String(hero_id)))
	var progress: Label = UiKit.label(
		"Equipe Nv %s — monte e suba!" % "/".join(
			team_levels.map(func(v: Variant) -> String: return str(v))),
		17, Color.html("#ffd98a"), 4, true)
	root.add_child(_place(progress, col_x + 2, 424, col_w, 26))
	var links: HBoxContainer = HBoxContainer.new()
	links.add_theme_constant_override("separation", 10)
	root.add_child(_place(links, col_x, 452, col_w, 54))
	var how_btn: TextureButton = UiKit.kit_button("botao-como-jogar", 54,
		"Como jogar")
	how_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	how_btn.pressed.connect(func() -> void:
		_play_sound("nav", -8.0)
		show_help())
	links.add_child(how_btn)
	var credits_btn: Button = _menu_button("Créditos", "",
		Color.html("#3c445e"), 54, func() -> void: show_credits())
	credits_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	links.add_child(credits_btn)
	var settings_btn: TextureButton = UiKit.kit_button(
		"icone-configuracoes", 54, "Ajustes")
	settings_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_btn.pressed.connect(func() -> void:
		_play_sound("nav", -8.0)
		show_settings())
	links.add_child(settings_btn)
	UiKit.animate_in(links, 0.16)
	# Faixa da equipe: 3 cards com retrato/nome/nivel (toque abre Equipe).
	var strip: HBoxContainer = HBoxContainer.new()
	strip.add_theme_constant_override("separation", 10)
	root.add_child(_place(strip, col_x, 520, col_w, 84))
	for hero_id in team:
		var member: Dictionary = GameData.get_hero(String(hero_id))
		var card: Button = UiKit.big_button("", UiKit.rarity_color(
			String(member["rarity"])), 16, 84)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var card_row: HBoxContainer = HBoxContainer.new()
		card_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card_row.offset_left = 10
		card_row.offset_right = -8
		card_row.alignment = BoxContainer.ALIGNMENT_CENTER
		card_row.add_theme_constant_override("separation", 8)
		card_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(card_row)
		var frame: Control = _hero_view(String(hero_id), 72, 80, false, 0.55)
		frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		card_row.add_child(frame)
		var card_texts: VBoxContainer = VBoxContainer.new()
		card_texts.alignment = BoxContainer.ALIGNMENT_CENTER
		card_texts.add_theme_constant_override("separation", 0)
		card_row.add_child(card_texts)
		card_texts.add_child(UiKit.label(_short_name(String(hero_id)), 17,
			Color.WHITE, 4, true))
		card_texts.add_child(UiKit.label("Nv %d" % _level_of(String(hero_id)),
			15, UiKit.GOLD, 3, false))
		card.pressed.connect(func() -> void:
			_play_sound("nav", -8.0)
			show_collection())
		strip.add_child(card)
	UiKit.animate_in(strip, 0.22)
	var version: Label = UiKit.label(VERSION_TEXT, 14, Color(1, 1, 1, 0.8), 4)
	root.add_child(_place(version, col_x + 2, content_h - 26, 560, 22))
	_bottom_tabs(root, "hub")


func _next_uncleared_node() -> String:
	for node_id in GameData.all_node_ids():
		if not bool(_cleared().get(String(node_id), false)):
			return String(node_id)
	return ""


func _menu_button(title_text: String, subtitle_text: String, color: Color,
		height: float, action: Callable) -> Button:
	var button: Button = UiKit.big_button("", color, 28, height)
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 1)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title_font: int = 27 if height >= 80 else 18
	if height >= 80 and title_text.length() > 12:
		title_font = 22
	var title_label: Label = UiKit.label(title_text, title_font,
		Color.WHITE, 6, true)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title_label)
	var sub_label: Label = UiKit.label(subtitle_text, 16 if height >= 80 else 12,
		Color(1, 1, 1, 0.92), 4)
	sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if subtitle_text != "":
		box.add_child(sub_label)
	button.add_child(box)
	button.pressed.connect(func() -> void:
		_play_sound("nav", -8.0)
		action.call())
	return button


# ------------------------------------------------- abas fixas (v1.3)
## Barra inferior fixa da previa aprovada: Início/Batalha/Invocação/
## Equipe/Torre, ativa em ouro solido. Fica em todas as telas de menu
## (nunca na batalha). Reconstruida junto com a tela no resize (v1.2).
func _bottom_tabs(root: Control, active: String) -> void:
	var view: Vector2 = get_viewport_rect().size
	var inset: Vector4 = _safe_insets()
	var bar: PanelContainer = UiKit.panel(Color(0.008, 0.020, 0.055, 0.97),
		Color(0.25, 0.80, 1.0, 0.45), 2, 12, 10, 5)
	root.add_child(_place(bar, 8 + inset.x, view.y - TAB_BAR_H - 4 - inset.w,
		view.x - 16 - inset.x - inset.z, TAB_BAR_H))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	bar.add_child(row)
	# Abas do kit placa-lamina (v1.7): ativa dourada, inativa marinho.
	var tabs: Array = [
		["hub", "aba-inicio", func() -> void: show_hub()],
		["battle", "aba-batalha", func() -> void: show_battle()],
		["summon", "aba-invocacao", func() -> void: show_summon()],
		["collection", "aba-equipe", func() -> void: show_collection()],
		["tower", "aba-torre", func() -> void: show_tower()],
	]
	for tab in tabs:
		var btn: TextureButton = UiKit.kit_button(String(tab[1]) +
			("-ativa" if String(tab[0]) == active else "-inativa"), 56)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var action: Callable = tab[2]
		btn.pressed.connect(func() -> void:
			_play_sound("nav", -8.0)
			action.call())
		row.add_child(btn)


## Card de modo do kit (v1.7): placa CAPITULOS/TORRE aprovada com o
## progresso dinamico embaixo, sem esticar a arte.
func _mode_card(kit_name: String, subtitle_text: String,
		action: Callable) -> Control:
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	var button: TextureButton = UiKit.kit_button(kit_name, 80)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(func() -> void:
		_play_sound("nav", -8.0)
		action.call())
	column.add_child(button)
	var sub: Label = UiKit.label(subtitle_text, 15,
		Color(1, 1, 1, 0.95), 4)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.clip_text = true
	column.add_child(sub)
	return column


func _on_best_team() -> void:
	var roster: Array = (save.data["roster"] as Array).duplicate()
	roster.sort_custom(func(a: Variant, b: Variant) -> bool:
		var ra: int = GameData.rarity_index(String(GameData.get_hero(String(a))["rarity"]))
		var rb: int = GameData.rarity_index(String(GameData.get_hero(String(b))["rarity"]))
		if ra != rb:
			return ra > rb
		return _stars_of(String(a)) > _stars_of(String(b)))
	save.data["team"] = roster.slice(0, mini(3, roster.size()))
	_persist()
	collection_message = "Equipe montada com os 3 mais fortes."
	show_collection()


# ------------------------------------------------------------- configurações
## Som chiptune (v1.6): sliders de musica/SFX + mudo, persistidos no
## save via AudioDirector; acessibilidade separada (shake/flash/
## particulas), velocidade de batalha e reativar tutorial. Salvo na hora.
func show_settings() -> void:
	_current_screen = "settings"
	battle_generation += 1
	var root: Control = _new_screen("hub")
	var view: Vector2 = get_viewport_rect().size
	var panel: PanelContainer = UiKit.panel(Color(0.05, 0.06, 0.15, 0.96),
		UiKit.GOLD, 2, 20)
	# Painel inteiro na tela com o VOLTAR DENTRO dele (v1.7, divida do
	# Silva: o VOLTAR flutuante sobrepunha a borda do painel de audio
	# porque o conteudo estourava a altura colocada).
	var panel_w: float = minf(880.0, view.x - 32.0)
	var panel_h: float = minf(648.0, view.y - 16.0)
	root.add_child(_place(panel, view.x * 0.5 - panel_w * 0.5,
		maxf(8.0, (view.y - panel_h) * 0.5), panel_w, panel_h))
	panel.set_meta("settings_panel", true)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	panel.add_child(box)
	box.add_child(_title("Configurações", 32))
	box.add_child(UiKit.label("◆ SOM CHIPTUNE", 20, UiKit.GOLD, 4, true))
	box.add_child(_volume_row("Música", "music_volume"))
	box.add_child(_volume_row("Efeitos sonoros", "sfx_volume"))
	var mute_btn: TextureButton = UiKit.kit_button(
		"botao-som-mudo" if audio != null and audio.is_muted()
		else "botao-som-ligado", 52)
	mute_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mute_btn.set_meta("mute_button", true)
	mute_btn.pressed.connect(func() -> void:
		if audio != null:
			audio.toggle_mute()
			_persist_audio_settings()
			_play_sound("confirm" if not audio.is_muted() else "cancel", -6.0)
		show_settings())
	box.add_child(mute_btn)
	var fx_title: Label = UiKit.label("Acessibilidade visual (reduzir):", 20,
		UiKit.GOLD, 4, true)
	box.add_child(fx_title)
	var fx_row: HBoxContainer = HBoxContainer.new()
	fx_row.add_theme_constant_override("separation", 10)
	box.add_child(fx_row)
	for entry in [["Shake", "reduce_shake"], ["Flash", "reduce_flash"],
			["Partic", "reduce_particles"]]:
		var toggle: Control = _settings_toggle(String(entry[0]), String(entry[1]))
		toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fx_row.add_child(toggle)
	var speed_row: HBoxContainer = HBoxContainer.new()
	speed_row.add_theme_constant_override("separation", 10)
	box.add_child(speed_row)
	var speed_label: Label = UiKit.label("Velocidade da batalha:", 20, Color.WHITE, 4, true)
	speed_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speed_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	speed_row.add_child(speed_label)
	for speed_value in [1, 2]:
		var speed_btn: TextureButton = UiKit.kit_button(
			"botao-velocidade-%dx" % speed_value, 52)
		if int(save.data.get("battle_speed", 1)) != speed_value:
			speed_btn.modulate = Color(0.55, 0.58, 0.70) # nao selecionado
		var picked_speed: int = speed_value
		speed_btn.pressed.connect(func() -> void:
			save.data["battle_speed"] = picked_speed
			_persist()
			_play_sound("nav", -8.0)
			show_settings())
		speed_row.add_child(speed_btn)
	var help_row: HBoxContainer = HBoxContainer.new()
	help_row.add_theme_constant_override("separation", 10)
	box.add_child(help_row)
	var help_btn: TextureButton = UiKit.kit_button("botao-como-jogar", 52)
	help_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	help_btn.pressed.connect(func() -> void:
		_play_sound("nav", -8.0)
		show_help())
	help_row.add_child(help_btn)
	var tutorial_btn: TextureButton = UiKit.kit_button("botao-tutorial", 52)
	tutorial_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tutorial_btn.pressed.connect(func() -> void:
		save.data["tutorial_done"] = false
		_persist()
		_play_sound("nav", -8.0)
		tutorial_btn.modulate = Color(1.3, 1.3, 1.1)
		tutorial_btn.tooltip_text = "Tutorial reativado!")
	help_row.add_child(tutorial_btn)
	var hint: Label = UiKit.label(
		"Elementos: ▲ Fogo > » Vento > ■ Terra > ▼ Água > ▲ Fogo\nVantagem x2 • desvantagem x0,5.",
		17, UiKit.MUTED, 3)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(0, 0)
	box.add_child(hint)
	# VOLTAR dentro do painel, ultimo item do fluxo (nunca sobrepoe).
	var back_btn: TextureButton = UiKit.kit_button("botao-voltar", 52, "Voltar")
	back_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back_btn.set_meta("settings_back", true)
	back_btn.pressed.connect(func() -> void:
		_play_sound("nav", -8.0)
		show_hub())
	box.add_child(back_btn)


## Linha de volume com slider pixel (v1.6): arrastar ajusta na hora,
## sem reconstruir a tela; valor persiste no save (0..1) via diretor.
func _volume_row(label_text: String, save_key: String) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var label_node: Label = UiKit.label(label_text, 21, Color.WHITE, 4, true)
	label_node.custom_minimum_size = Vector2(230, 0)
	label_node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label_node)
	var current: float = 0.7
	if audio != null:
		current = audio.music_volume() if save_key == "music_volume" \
			else audio.sfx_volume()
	var slider: HSlider = HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 5.0
	slider.value = round(current * 100.0)
	slider.custom_minimum_size = Vector2(0, 44) # alvo de toque grosso
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.set_meta("volume_key", save_key)
	# Visual pixel: trilho escuro, preenchimento ouro, pegador quadrado.
	var track: StyleBoxFlat = StyleBoxFlat.new()
	track.bg_color = Color(0.03, 0.03, 0.09, 0.95)
	track.border_color = Color(1, 1, 1, 0.35)
	track.set_border_width_all(2)
	track.set_corner_radius_all(0)
	track.anti_aliasing = false
	track.content_margin_top = 9
	track.content_margin_bottom = 9
	slider.add_theme_stylebox_override("slider", track)
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = UiKit.GOLD
	fill.set_corner_radius_all(0)
	fill.anti_aliasing = false
	fill.content_margin_top = 9
	fill.content_margin_bottom = 9
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)
	var grabber_img: Image = Image.create(26, 40, false, Image.FORMAT_RGBA8)
	grabber_img.fill(Color.html("#f4f6ff"))
	var grabber_tex: ImageTexture = ImageTexture.create_from_image(grabber_img)
	slider.add_theme_icon_override("grabber", grabber_tex)
	slider.add_theme_icon_override("grabber_highlight", grabber_tex)
	row.add_child(slider)
	var value_label: Label = UiKit.label("%d%%" % int(slider.value), 21,
		Color.WHITE, 4, true)
	value_label.custom_minimum_size = Vector2(76, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(value_label)
	slider.value_changed.connect(func(value: float) -> void:
		_set_volume(save_key, value / 100.0)
		value_label.text = "%d%%" % int(value))
	slider.drag_ended.connect(func(_changed: bool) -> void:
		_play_sound("select", -8.0))
	return row


## Ajusta volume pelo diretor e persiste (0..1 + muted) no save.
func _set_volume(save_key: String, value: float) -> void:
	if audio == null:
		return
	if save_key == "music_volume":
		audio.set_music_volume(value)
	else:
		audio.set_sfx_volume(value)
	_persist_audio_settings()


## Compatibilidade (smoke test antigo): passo de volume em %.
func _change_volume(save_key: String, delta: int) -> void:
	if audio == null:
		return
	var current: float = audio.music_volume() \
		if save_key == "music_volume" else audio.sfx_volume()
	_set_volume(save_key, clampf(current + float(delta) / 100.0, 0.0, 1.0))
	_play_sound("nav", -6.0)
	show_settings()


func _settings_toggle(label_text: String, save_key: String) -> Control:
	# Rotulo + placa ON/OFF do kit (v1.7), alvo de toque grosso.
	var on: bool = bool(save.data.get(save_key, false))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var label_node: Label = UiKit.label(label_text, 18, Color.WHITE, 4, true)
	label_node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label_node)
	var toggle: TextureButton = UiKit.kit_button(
		"botao-toggle-on" if on else "botao-toggle-off", 48,
		"%s: %s" % [label_text, "ON" if on else "OFF"])
	toggle.pressed.connect(func() -> void:
		save.data[save_key] = not bool(save.data.get(save_key, false))
		save.data["reduce_fx"] = bool(save.data["reduce_shake"]) \
			and bool(save.data["reduce_flash"]) and bool(save.data["reduce_particles"])
		_persist()
		_apply_fx_settings()
		_play_sound("nav", -8.0)
		show_settings())
	row.add_child(toggle)
	return row


# --------------------------------------------------------------- como jogar
## Regras em uma tela (v0.5): tudo que o tutorial ensina, consultavel a
## qualquer hora — energia, elementos, status, itens, sorte e Torre.
func show_help() -> void:
	_current_screen = "help"
	battle_generation += 1
	var root: Control = _new_screen("colecao")
	var view: Vector2 = get_viewport_rect().size
	var panel: PanelContainer = UiKit.panel(Color(0.05, 0.06, 0.15, 0.96),
		UiKit.GOLD, 2, 20)
	root.add_child(_place(panel, view.x * 0.5 - 560, 64, 1120, 496))
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	panel.add_child(box)
	box.add_child(_title("Como jogar", 40))
	var columns: HBoxContainer = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 28)
	box.add_child(columns)
	var left: VBoxContainer = VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 9)
	columns.add_child(left)
	var right: VBoxContainer = VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 9)
	columns.add_child(right)
	var topics_left: Array = [
		["A BATALHA", "Equipe de 3 contra 3. A fila no topo mostra a ordem dos turnos (quem é mais rápido age antes). Toque num inimigo para mirar nele."],
		["ENERGIA", "Ataque básico +25 • Defender +20 e metade do dano • Especial custa 30/35 • Ultimate custa 100 (toque para pular a animação)."],
		["ELEMENTOS", "▲ Fogo > » Vento > ■ Terra > ▼ Água > ▲ Fogo. Vantagem bate x2, desvantagem x0,5 — o botão avisa VANTAGEM x2! Acertar a fraqueza ainda rende VANTAGEM: +6 de energia pro atacante."],
	]
	var topics_right: Array = [
		["TÉCNICA EM DUPLA", "Usou Especial com um aliado vivo cheio de energia (80+)? Ele entra junto num golpe combinado e gasta 25 de energia. Equipe unida bate mais forte!"],
		["COMBOS", "Cada golpe que acerta soma COMBO do seu time: +2% de dano por stack (até +30%). Nos marcos x10/x20/x30 vem BREAK! e +10 de energia pra equipe. Se um inimigo acertar vocês, o combo QUEBRA e zera — defender e item não somam nem quebram."],
		["STATUS", "Queimadura e Veneno tiram HP por turno, Atordoamento faz perder o turno e Escudo absorve dano. Especial/ultimate aplicam o status do herói."],
		["ITENS E NÍVEL", "Cura, Energia e Revive têm estoque por batalha e gastam o turno. Vencer dá XP (nível até 20) e cristais."],
		["INVOCAÇÃO E TORRE", "Cristal só jogando: Comum 55% • Incomum 27% • Raro 12% • Mítico 5% • Lendário 1%, com garantia (pity). Duplicata vira fragmentos → estrelas. A Torre sobe sem fim, chefão a cada 10 andares."],
	]
	for pair in [[left, topics_left], [right, topics_right]]:
		var column: VBoxContainer = pair[0]
		for topic in pair[1]:
			column.add_child(UiKit.label(String(topic[0]), 19, UiKit.GOLD, 4, true))
			var body: Label = UiKit.label(String(topic[1]), 17, Color.WHITE, 3)
			body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			column.add_child(body)
	_back_button(root, view.x * 0.5 - 170, view.y - 92, 340)


# ------------------------------------------------------------------- créditos
func show_credits() -> void:
	_current_screen = "credits"
	battle_generation += 1
	var root: Control = _new_screen("colecao")
	var view: Vector2 = get_viewport_rect().size
	var panel: PanelContainer = UiKit.panel(Color(0.05, 0.06, 0.15, 0.95),
		Color(1, 1, 1, 0.28), 2, 20)
	root.add_child(_place(panel, view.x * 0.5 - 560, 54, 1120, 520))
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	box.add_child(_title("Créditos", 38))
	var intro: Label = UiKit.label("RPG ANIME — Lendas em Turnos é um jogo de fã, gratuito e sem monetização. Os nomes dos heróis são fictícios. Sprites de packs MUGEN de fã, animações aprovadas pelo Felipe e padronizadas (altura/âncora nos pés):", 17, Color.WHITE, 3)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(intro)
	var columns: HBoxContainer = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 36)
	box.add_child(columns)
	var left_lines: Array = [
		"•  Gokun — Griever80",
		"•  Naruko — InSeph",
		"•  Ichirō — AkashiMugen e equipe",
		"•  Shinora — Soulfire",
		"•  Sanjuro — Shadow Mercer",
		"•  Yamaro — Planeptune, ed. Shiruzato/Mythos",
		"•  Byakuro das Pétalas — InSeph",
		"•  Caçador Novato — Soulfire",
		"•  Feiticeiro Aprendiz — Soulfire",
		"•  Gonn — TPHD (Thanh Phe)",
		"•  Renjiro das Chamas — Teixeira's Mugen",
		"•  Zoron das Três Espadas — Wenchu",
		"•  Edu, o Alquimista — BlackJudai",
		"•  Tetsu, o Ferreiro — InSeph, ed. Dark Night",
		"•  Zara das Chamas — Lemonstream",
		"•  Niko do Vento — Soulfire",
	]
	var right_lines: Array = [
		"•  Rúfio — Mikel8888, ed. TrafalgarLawzz",
		"•  Jin das Sombras — RyoumenS",
		"•  Tōran — InSeph",
		"•  Goji — RyoumenS",
		"•  Vejiro, o Príncipe — Mikel8888",
		"•  Gokun Instinto Superior — Mikel8888",
		"•  Saito, o Careca de Um Soco — Stardust Style",
		"•  Celus (chefão) — Mikel8888, ed. Shiruzato/MYTHOS",
		"•  Gokun Negro (chefão) — Knightmare",
		"•  Sukun (chefão) — RyoumenS",
		"•  Friezon (inimigo) — Mikel8888/Inseph, ed. Shiruzato/MYTHOS",
		"•  Brolin (inimigo) — InSeph",
		"•  Veloz Sombrio — SaxCreed",
		"•  Renzo das Brasas — AceDBZMUGEN",
		"•  Mira do Espelho — El Kang/Mikel8888",
		"•  Luna da Maré — Mikel8888, ed. Faceshield Ninja",
		"•  Gaaro da Areia — CobraG6",
	]
	for lines in [left_lines, right_lines]:
		var column: VBoxContainer = VBoxContainer.new()
		column.add_theme_constant_override("separation", 3)
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for line in lines:
			var label: Label = UiKit.label(String(line), 16, Color.WHITE, 3)
			label.clip_text = true
			column.add_child(label)
		columns.add_child(column)
	var outro: Label = UiKit.label("Cenário, efeitos, sons e música: próprios/procedurais, gerados por código (nenhuma música oficial de anime). Fontes pixel: Press Start 2P e VT323 (+ simbolos Noto), licenca SIL Open Font License 1.1. Todos os sprites sao MUGEN de fa, creditados acima e no README. Feito com Godot Engine 4.3 (licença MIT).", 16, Color(1, 1, 1, 0.85), 3)
	outro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(outro)
	_back_button(root, view.x * 0.5 - 170, view.y - 92, 340)


# ----------------------------------------------------------------- capítulos
func show_chapters() -> void:
	_current_screen = "chapters"
	battle_generation += 1
	battle = null
	var chapter: Dictionary = GameData.CHAPTERS[clampi(chapter_tab, 0, 2)]
	var root: Control = _new_screen(String(chapter["variant"]), "explore")
	var view: Vector2 = get_viewport_rect().size
	_screen_header(root, "CAPÍTULOS", String(chapter["name"]))
	# Abas dos capítulos.
	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	root.add_child(_place(tabs, 36, 112, 640, 52))
	for i in GameData.CHAPTERS.size():
		var ch: Dictionary = GameData.CHAPTERS[i]
		var first_node: String = String(ch["nodes"][0]["id"])
		var unlocked: bool = GameData.node_unlocked(first_node, _cleared())
		var done_count: int = 0
		for node in ch["nodes"]:
			if bool(_cleared().get(String(node["id"]), false)):
				done_count += 1
		var tab: Button = UiKit.big_button(
			"Cap. %d  %d/4%s" % [i + 1, done_count, "" if unlocked else "  (bloq.)"],
			Color.html("#d96a1e") if i == chapter_tab else Color.html("#3c445e"), 21, 52)
		tab.custom_minimum_size = Vector2(196, 52)
		tab.disabled = not unlocked
		var idx: int = i
		tab.pressed.connect(func() -> void:
			chapter_tab = idx
			chapter_selected_node = ""
			show_chapters())
		tabs.add_child(tab)
	# Caminho de nós em zigue-zague sobre a arena.
	var nodes: Array = chapter["nodes"]
	if chapter_selected_node == "" or GameData.chapter_node(chapter_selected_node).is_empty() \
			or String(GameData.chapter_node(chapter_selected_node)["chapter_id"]) != String(chapter["id"]):
		chapter_selected_node = String(nodes[0]["id"])
		for node in nodes:
			if GameData.node_unlocked(String(node["id"]), _cleared()) \
					and not bool(_cleared().get(String(node["id"]), false)):
				chapter_selected_node = String(node["id"])
				break
	var spots: Array = [[0.11, 0.72], [0.27, 0.50], [0.43, 0.70], [0.59, 0.46]]
	# Linha do caminho (painéis finos ligando os nós).
	for i in spots.size() - 1:
		var a: Vector2 = Vector2(float(spots[i][0]) * view.x, float(spots[i][1]) * view.y)
		var b: Vector2 = Vector2(float(spots[i + 1][0]) * view.x, float(spots[i + 1][1]) * view.y)
		var steps: int = 14
		for s in steps:
			var pos: Vector2 = a.lerp(b, float(s) / float(steps - 1))
			var dot: Panel = Panel.new()
			var dot_style: StyleBoxFlat = StyleBoxFlat.new()
			dot_style.bg_color = Color(1, 1, 1, 0.55)
			dot_style.set_corner_radius_all(999)
			dot.add_theme_stylebox_override("panel", dot_style)
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			root.add_child(_place(dot, pos.x - 5, pos.y - 5, 10, 10))
	for i in nodes.size():
		var node: Dictionary = nodes[i]
		var node_id: String = String(node["id"])
		var unlocked: bool = GameData.node_unlocked(node_id, _cleared())
		var cleared: bool = bool(_cleared().get(node_id, false))
		var is_boss: bool = bool(node.get("boss", false))
		var center: Vector2 = Vector2(float(spots[i][0]) * view.x, float(spots[i][1]) * view.y)
		var size_px: float = 128.0 if is_boss else 104.0
		var color: Color = Color.html("#5a5a6a")
		if cleared:
			color = Color.html("#2e9e5b")
		elif unlocked:
			color = Color.html("#c93a3a") if is_boss else Color.html("#d96a1e")
		if node_id == chapter_selected_node:
			var halo: Panel = Panel.new()
			var halo_style: StyleBoxFlat = StyleBoxFlat.new()
			halo_style.bg_color = Color(0, 0, 0, 0)
			halo_style.set_corner_radius_all(999)
			halo_style.border_color = UiKit.GOLD
			halo_style.set_border_width_all(5)
			halo.add_theme_stylebox_override("panel", halo_style)
			halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
			root.add_child(_place(halo, center.x - size_px * 0.62, center.y - size_px * 0.62,
				size_px * 1.24, size_px * 1.24))
		var btn: Button = UiKit.big_button("", color, 30, size_px)
		btn.custom_minimum_size = Vector2(size_px, size_px)
		for state in ["normal", "hover", "pressed", "disabled"]:
			var st: StyleBoxFlat = btn.get_theme_stylebox(state).duplicate()
			st.set_corner_radius_all(999)
			btn.add_theme_stylebox_override(state, st)
		btn.disabled = not unlocked
		var btn_box: VBoxContainer = VBoxContainer.new()
		btn_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		btn_box.alignment = BoxContainer.ALIGNMENT_CENTER
		btn_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(btn_box)
		var icon: Label = UiKit.label("★" if is_boss else str(i + 1), 40, Color.WHITE, 6, true)
		icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn_box.add_child(icon)
		var state_label: Label = UiKit.label(
			"VENCIDA ✓" if cleared else ("CHEFÃO" if is_boss else ("JOGAR" if unlocked else "BLOQUEADA")),
			15, Color.WHITE, 4, true)
		state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn_box.add_child(state_label)
		var picked: String = node_id
		btn.pressed.connect(func() -> void:
			chapter_selected_node = picked
			show_chapters())
		root.add_child(_place(btn, center.x - size_px * 0.5, center.y - size_px * 0.5,
			size_px, size_px))
		var node_name: Label = UiKit.label(String(node["name"]), 17, Color.WHITE, 5, true)
		node_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		node_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		root.add_child(_place(node_name, center.x - 130, center.y + size_px * 0.5 + 8, 260, 44))
	# Painel de detalhe do nó selecionado.
	var sel: Dictionary = GameData.chapter_node(chapter_selected_node)
	var panel: PanelContainer = UiKit.panel(Color(0.05, 0.06, 0.16, 0.95),
		Color.html("#ff4a4a") if bool(sel.get("boss", false)) else UiKit.GOLD, 2, 18)
	root.add_child(_place(panel, view.x - 384, 150, 352, 486))
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	panel.add_child(box)
	var sel_title: Label = UiKit.label(String(sel["name"]), 24, Color.WHITE, 5, true)
	sel_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(sel_title)
	box.add_child(UiKit.label("Inimigos:", 16, UiKit.MUTED, 3, true))
	var enemy_row: HBoxContainer = HBoxContainer.new()
	enemy_row.alignment = BoxContainer.ALIGNMENT_CENTER
	enemy_row.add_theme_constant_override("separation", 6)
	box.add_child(enemy_row)
	for enemy_id in sel["enemies"]:
		var enemy_view: Control = _hero_view(String(enemy_id), 84, 86, true, 0.46)
		enemy_row.add_child(enemy_view)
	var enemy_names: Array = []
	for enemy_id in sel["enemies"]:
		var enemy_hero: Dictionary = GameData.get_hero(String(enemy_id))
		enemy_names.append("%s %s" % [GameData.element_icon(String(enemy_hero["element"])),
			String(enemy_hero["name"])])
	var names_label: Label = UiKit.label(" • ".join(enemy_names), 15, Color.WHITE, 3)
	names_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	names_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(names_label)
	var first_clear: bool = not bool(_cleared().get(chapter_selected_node, false))
	var reward_label: Label = UiKit.label("Recompensa: ◆ %d cristais%s • +%d XP%s • inimigos Nv %d" % [
		int(sel["crystals"]) + (int(sel["first_bonus"]) if first_clear else 0),
		" (bônus de 1ª vez)" if first_clear else "",
		int(sel.get("xp", 0)) + (int(sel.get("objective_xp", 0)) if first_clear else 0),
		" (com objetivo)" if first_clear else "",
		int(sel.get("level", 1))], 17, Color.html("#ffd98a"), 4, true)
	reward_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(reward_label)
	if bool(sel.get("boss", false)):
		box.add_child(UiKit.label("Chefão muda de fase na metade da vida (+ATK). Guarde ultimate e itens!",
			15, Color.html("#ff9a9a"), 3))
	box.add_child(UiKit.label("Força dos inimigos: x%.2f" % float(sel["mult"]),
		16, UiKit.MUTED, 3, true))
	box.add_child(UiKit.label("Sua equipe:", 15, UiKit.MUTED, 3, true))
	var chapter_team_row: HBoxContainer = HBoxContainer.new()
	chapter_team_row.alignment = BoxContainer.ALIGNMENT_CENTER
	chapter_team_row.add_theme_constant_override("separation", 8)
	box.add_child(chapter_team_row)
	for hero_id in _team_padded():
		chapter_team_row.add_child(_hero_view(String(hero_id), 76, 72, false, 0.40))
	var fight: TextureButton = UiKit.kit_button("botao-principal-lutar", 58, "Lutar")
	fight.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	fight.pressed.connect(func() -> void: _start_chapter_battle(chapter_selected_node))
	box.add_child(fight)
	_back_button(root, 36, view.y - TAB_BAR_H - 72)
	var hint: Label = UiKit.label("Vença uma fase para liberar a próxima. Cristais só jogando.",
		17, Color(1, 1, 1, 0.92), 4)
	root.add_child(_place(hint, 280, view.y - TAB_BAR_H - 58, 700, 28))
	_bottom_tabs(root, "battle")


func _start_chapter_battle(node_id: String) -> void:
	var node: Dictionary = GameData.chapter_node(node_id)
	if node.is_empty():
		return
	var context: Dictionary = {
		"mode": "chapter", "node_id": node_id,
		"chapter_id": String(node.get("chapter_id", "")),
		"enemies": (node["enemies"] as Array).duplicate(),
		"mult": float(node["mult"]), "crystals": int(node["crystals"]),
		"first_bonus": int(node["first_bonus"]),
		"variant": String(node["variant"]), "title": String(node["name"]),
		"boss": bool(node.get("boss", false)),
		"xp": int(node.get("xp", 40)), "objective_xp": int(node.get("objective_xp", 0)),
		"enemy_level": int(node.get("level", 1)),
	}
	if bool(node.get("boss", false)):
		_maybe_dialogue(node_id + "_pre", func() -> void: show_battle(context))
	else:
		show_battle(context)


# --------------------------------------------------------------------- Torre
## Torre Infinita (v1.6): dificuldade sobe sem teto (faixa nomeada a
## cada 10 andares), mini-elite a cada 5, chefao a cada 10, marco maior
## em 10/25/50... com bonus de cristais UMA vez so. A UI so consome
## GameData.tower_floor/tower_reward -- regra mora no nucleo de dados.
func _tower_unlocked() -> bool:
	return int(save.data["tower_best"]) > 0 \
		or bool(_cleared().get("cap1_boss", false))


## Retroativo: save antigo ja passou de marcos sem tower_milestones.
## Paga cada marco uma vez, marca no save e avisa. Retorna o aviso.
func _claim_tower_retroactive() -> String:
	var claimed: Dictionary = (save.data.get("tower_milestones", {}) as Dictionary).duplicate()
	var unclaimed: Array = GameData.tower_unclaimed_milestones(
		int(save.data["tower_best"]), claimed)
	if unclaimed.is_empty():
		return ""
	var total: int = 0
	var floors: Array = []
	for entry in unclaimed:
		total += int(entry["crystals"])
		floors.append(str(int(entry["floor"])))
		claimed[str(int(entry["floor"]))] = true
	save.data["tower_milestones"] = claimed
	save.data["crystals"] = int(save.data["crystals"]) + total
	_persist()
	_play_sound("reward", -2.0)
	return "MARCO RETROATIVO! Andares %s já vencidos pagaram ◆ +%d cristais (uma vez só)." % [
		", ".join(floors), total]


func show_tower() -> void:
	_current_screen = "tower"
	battle_generation += 1
	battle = null
	var root: Control = _new_screen("torre", "explore")
	var view: Vector2 = get_viewport_rect().size
	var floor_number: int = int(save.data["tower_floor"])
	var info: Dictionary = GameData.tower_floor(floor_number)
	_screen_header(root, "TORRE INFINITA",
		"Andares sem fim • elite a cada 5 • chefão a cada 10 • marcos pagam bônus")
	if not _tower_unlocked():
		var locked: PanelContainer = UiKit.panel(Color(0.05, 0.06, 0.16, 0.95),
			UiKit.GOLD, 2, 20)
		root.add_child(_place(locked, view.x * 0.5 - 380, 220, 760, 240))
		var lock_box: VBoxContainer = VBoxContainer.new()
		lock_box.alignment = BoxContainer.ALIGNMENT_CENTER
		lock_box.add_theme_constant_override("separation", 12)
		locked.add_child(lock_box)
		var lock_title: Label = UiKit.label("TORRE BLOQUEADA", 36, Color.WHITE, 6, true)
		lock_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lock_box.add_child(lock_title)
		var lock_text: Label = UiKit.label(
			"Derrote o chefão do Capítulo 1 (Celus Sombrio) para liberar a Torre.",
			21, Color.WHITE, 4)
		lock_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lock_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lock_box.add_child(lock_text)
		var go: TextureButton = UiKit.kit_button("botao-ir-capitulos", 58)
		go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		go.pressed.connect(func() -> void:
			_play_sound("confirm", -6.0)
			show_chapters())
		lock_box.add_child(go)
		_back_button(root, 36, view.y - TAB_BAR_H - 72)
		_bottom_tabs(root, "tower")
		return
	# Marcos antigos nao pagos entram uma vez, com aviso na tela.
	var retro_notice: String = _claim_tower_retroactive()
	if retro_notice != "":
		_tower_notice = retro_notice
	# ---- Visual: torre subindo SEM FIM (lajes encolhem e somem no alto,
	# setas + infinito no topo -- nao e uma pilha fechada de andares).
	var tower_cx: float = view.x * 0.205
	var base_y: float = view.y - TAB_BAR_H - 84
	# Lajes mais baixas (reauditoria v1.6): o rotulo SEM FIM fica
	# abaixo do subtitulo do header, sem sobrepor nenhum texto.
	var slab_h: float = 33.0
	var first_shown: int = maxi(1, floor_number - 3)
	for i in 11:
		var f: int = first_shown + i
		var is_current: bool = f == floor_number
		var f_info: Dictionary = GameData.tower_floor(f)
		var w_floor: float = 360.0 - float(i) * 17.0
		var y: float = base_y - float(i + 1) * (slab_h + 2.0)
		var color: Color = Color.html("#2a3560")
		if is_current:
			color = Color.html("#c93a3a") if bool(f_info["boss"]) else (
				Color.html("#c96a1e") if bool(f_info["elite"])
				else Color.html("#d96a1e"))
		elif f <= int(save.data["tower_best"]):
			color = Color.html("#2e7d5b")
		elif bool(f_info["boss"]):
			color = Color.html("#5e2a3a")
		elif bool(f_info["elite"]):
			color = Color.html("#5e4020")
		var fade: float = 1.0 - float(maxi(0, i - 7)) * 0.18
		var slab: PanelContainer = UiKit.panel(
			Color(color.r, color.g, color.b, 0.94 * fade),
			UiKit.GOLD if is_current else Color(1, 1, 1, 0.25 * fade),
			3 if is_current else 1, 8, 12, 3)
		root.add_child(_place(slab, tower_cx - w_floor * 0.5, y, w_floor, slab_h))
		var kind_tag: String = ""
		if bool(f_info["milestone"]):
			kind_tag = "  ▲ MARCO"
		elif bool(f_info["boss"]):
			kind_tag = "  ★ CHEFÃO"
		elif bool(f_info["elite"]):
			kind_tag = "  ◆ ELITE"
		var slab_label: Label = UiKit.label(
			"%s Andar %d%s" % ["▶" if is_current else (
				"✓" if f <= int(save.data["tower_best"]) else "•"), f, kind_tag],
			19 if is_current else 16, Color(1, 1, 1, fade), 4, true)
		slab_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slab_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		slab.add_child(slab_label)
	var infinity: Label = UiKit.label("▲ ▲ ▲  ∞  SEM FIM", 22, UiKit.GOLD, 5, true)
	infinity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_place(infinity, tower_cx - 190,
		base_y - 11.0 * (slab_h + 2.0) - 36.0, 380, 32))
	# ---- Painel do andar atual.
	var panel_x: float = view.x * 0.40
	var panel: PanelContainer = UiKit.panel(Color(0.05, 0.06, 0.16, 0.96),
		Color.html("#ff4a4a") if bool(info["boss"]) else (
			Color.html("#ff8a2e") if bool(info["elite"]) else UiKit.GOLD), 3, 18, 18, 12)
	root.add_child(_place(panel, panel_x, 112, view.x - panel_x - 24,
		view.y - TAB_BAR_H - 126))
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	if _tower_notice != "":
		var notice: Label = UiKit.label(_tower_notice, 17,
			Color.html("#5aff8a"), 4, true)
		notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(notice)
	box.add_child(UiKit.label(String(info["name"]).to_upper(), 26, Color.WHITE, 6, true))
	var tower_sub: Label = UiKit.label("%s  •  Recorde: andar %d  •  Inimigos Nv %d (força x%.2f)" % [
		String(info["difficulty_name"]), int(save.data["tower_best"]),
		int(info["level"]), float(info["mult"])], 15, UiKit.MUTED, 3, false)
	tower_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(tower_sub)
	var to_boss: int = int(info["next_boss_floor"]) - floor_number
	var milestone_bonus: int = GameData.tower_milestone_bonus(
		int(info["next_milestone"]))
	var tower_next: Label = UiKit.label("Próximo chefão: andar %d (%s)  •  Próximo marco: andar %d (faltam %d, bônus ◆ %d)" % [
		int(info["next_boss_floor"]),
		"É ESTE!" if to_boss == 0 else "faltam %d" % to_boss,
		int(info["next_milestone"]), int(info["floors_to_milestone"]),
		milestone_bonus], 15, Color.html("#ffd98a"), 3, false)
	tower_next.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(tower_next)
	var enemy_row: HBoxContainer = HBoxContainer.new()
	enemy_row.alignment = BoxContainer.ALIGNMENT_CENTER
	enemy_row.add_theme_constant_override("separation", 10)
	box.add_child(enemy_row)
	var elites: Array = info["enemy_elites"]
	for idx in (info["enemies"] as Array).size():
		var enemy_id: String = String(info["enemies"][idx])
		var cell: VBoxContainer = VBoxContainer.new()
		cell.alignment = BoxContainer.ALIGNMENT_CENTER
		cell.add_theme_constant_override("separation", 0)
		# Celula larga: nome + selo ELITE sem encostar no vizinho.
		cell.custom_minimum_size = Vector2(176, 0)
		var enemy_view: Control = _hero_view(enemy_id, 110, 56, true, 0.5)
		enemy_view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cell.add_child(enemy_view)
		var enemy_hero: Dictionary = GameData.get_hero(enemy_id)
		var cell_label: Label = UiKit.label("%s %s%s" % [
			GameData.element_icon(String(enemy_hero["element"])),
			_short_name(enemy_id),
			" ★ELITE" if idx < elites.size() and bool(elites[idx]) else ""],
			15, Color.html("#ffb02e") if idx < elites.size() and bool(elites[idx])
			else Color.WHITE, 3, true)
		cell_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(cell_label)
		enemy_row.add_child(cell)
	# Recompensas: o que sai se vencer AGORA + primeira vez vs repeticao.
	var reward_now: Dictionary = GameData.tower_reward(floor_number,
		int(save.data["tower_best"]),
		save.data.get("tower_milestones", {}))
	var rewards: Dictionary = info["rewards"]
	var reward_lines: Array = []
	reward_lines.append("Se vencer agora: ◆ %d cristais%s  •  +%d XP%s" % [
		int(reward_now["crystals"]),
		" (1ª vez!)" if bool(reward_now["first_clear"]) else " (repetição)",
		int(reward_now["xp_total"]),
		" (com objetivo)" if int(reward_now["objective_xp"]) > 0 else ""])
	var bonus_parts: Array = []
	if int(reward_now["milestone_bonus"]) > 0:
		bonus_parts.append("▲ BÔNUS DE MARCO: ◆ +%d (uma vez só!)" % \
			int(reward_now["milestone_bonus"]))
	if int(reward_now["fragments_per_hero"]) > 0:
		bonus_parts.append("Fragmentos: +%d p/ herói da equipe" % \
			int(reward_now["fragments_per_hero"]))
	if not bonus_parts.is_empty():
		reward_lines.append("  •  ".join(bonus_parts))
	reward_lines.append("1ª vez: ◆ %d + %d XP  •  Repetição: ◆ %d + %d XP" % [
		int(rewards["crystals_first_clear"]), int(rewards["xp_first_clear"]),
		int(rewards["crystals_repeat"]), int(rewards["xp"])])
	var item_bonus: Dictionary = info["item_bonus"]
	if not item_bonus.is_empty():
		var item_names: Array = []
		for item_id in item_bonus.keys():
			item_names.append("+%d %s na batalha" % [int(item_bonus[item_id]),
				String(GameData.ITEMS[String(item_id)]["name"])])
		reward_lines.append("Itens extras: " + ", ".join(item_names))
	for line in reward_lines:
		var reward_label: Label = UiKit.label(String(line), 15,
			Color.html("#ffd98a"), 3, false)
		reward_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(reward_label)
	var fight: TextureButton = UiKit.kit_button("botao-principal-lutar", 58,
		"Lutar no andar %d" % floor_number)
	fight.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	fight.size_flags_vertical = Control.SIZE_SHRINK_END
	fight.pressed.connect(func() -> void:
		_tower_notice = ""
		_play_sound("confirm", -4.0)
		_start_tower_battle())
	box.add_child(fight)
	_back_button(root, 36, view.y - TAB_BAR_H - 72)
	_bottom_tabs(root, "tower")


func _start_tower_battle() -> void:
	var floor_number: int = int(save.data["tower_floor"])
	var info: Dictionary = GameData.tower_floor(floor_number)
	var context: Dictionary = {
		"mode": "tower", "floor": floor_number,
		"enemies": (info["enemies"] as Array).duplicate(),
		"mult": float(info["mult"]),
		"enemy_mults": (info["enemy_mults"] as Array).duplicate(),
		"enemy_elites": (info["enemy_elites"] as Array).duplicate(),
		"item_bonus": (info["item_bonus"] as Dictionary).duplicate(),
		"crystals": 0, "first_bonus": 0, # vitoria paga via tower_reward
		"variant": "torre", "title": String(info["name"]),
		"boss": bool(info["boss"]), "elite": bool(info["elite"]),
		"milestone": bool(info["milestone"]),
		"xp": int(info["xp"]), "objective_xp": int(info["objective_xp"]),
		"enemy_level": int(info["level"]),
	}
	_maybe_dialogue("torre_intro", func() -> void: show_battle(context))


# ------------------------------------------------------------------ invocação
func show_summon() -> void:
	_current_screen = "summon"
	battle_generation += 1
	var root: Control = _new_screen("invocacao", "select")
	var view: Vector2 = get_viewport_rect().size
	_screen_header(root, "INVOCAÇÃO", "O elenco vem na sorte — cristal só jogando, sem dinheiro real.")
	var stage_cx: float = view.x * 0.265
	# Palco de cartas (v1.4, sistema de cartas do gerente): carta grande
	# no centro, anel pixel da raridade atras. Sem portal generico.
	var stage_color: Color = Color.html("#b45cff")
	if not last_summon_result.is_empty():
		stage_color = UiKit.rarity_color(String(last_summon_result["rarity"]))
	var stage_ring: Control = PixelKit.PixelRing.new()
	stage_ring.setup(Color(stage_color.r, stage_color.g, stage_color.b, 0.75), 7.0, 0.92)
	root.add_child(_place(stage_ring, stage_cx - 205, 128, 410, 446))
	if last_summon_batch.size() > 1:
		var grid_title: Label = UiKit.label("10 CARTAS!", 34, UiKit.GOLD, 6, true)
		grid_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		root.add_child(_place(grid_title, stage_cx - 300, 112, 600, 46))
		for i in last_summon_batch.size():
			var result: Dictionary = last_summon_batch[i]
			var hero_id: String = String(result["hero_id"])
			var col: int = i % 5
			var row_i: int = i / 5
			var card: Control = _summon_card(result, 118, 188)
			root.add_child(_place(card, stage_cx - 308 + float(col) * 126.0,
				166 + float(row_i) * 196.0, 118, 188))
			UiKit.animate_in(card, float(i) * 0.05)
		var summary: Label = UiKit.label(_summon_summary(last_summon_batch),
			17, Color.html("#ffd98a"), 4, true)
		summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		root.add_child(_place(summary, stage_cx - 310, 566, 620, 30))
	elif last_summon_result.is_empty():
		var back_card: Control = UiKit.HeroCard.new()
		back_card.setup("hero_gokun", true, false,
			_hero_view("hero_gokun", 220, 300, false, 1.0, true),
			"", "", "")
		back_card.set_face_down(true)
		root.add_child(_place(back_card, stage_cx - 115, 150, 230, 330))
		var waiting: Label = UiKit.label(
			"A carta espera virar...\nO brilho entrega a classe antes da revelacao.",
			20, Color.WHITE, 5)
		waiting.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		root.add_child(_place(waiting, stage_cx - 280, 500, 560, 58))
	else:
		var hero_id: String = String(last_summon_result["hero_id"])
		var hero: Dictionary = GameData.get_hero(hero_id)
		var rarity: String = String(last_summon_result["rarity"])
		var banner: PanelContainer = UiKit.panel(
			Color(UiKit.rarity_color(rarity).r, UiKit.rarity_color(rarity).g,
				UiKit.rarity_color(rarity).b, 0.95), Color(1, 1, 1, 0.7), 3, 0, 18, 6)
		root.add_child(_place(banner, stage_cx - 230, 110, 460, 52))
		var banner_label: Label = UiKit.label(
			"%s  -  %s" % [GameData.rarity_name(rarity).to_upper(),
				"DUPLICATA" if bool(last_summon_result.get("duplicate", false)) else "NOVO HEROI!"],
			26, Color(0.05, 0.05, 0.10) if rarity in ["comum", "lendario"] else Color.WHITE, 4, true)
		banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		banner.add_child(banner_label)
		var big_card: Control = _summon_card(last_summon_result, 250, 356)
		root.add_child(_place(big_card, stage_cx - 125, 172, 250, 356))
		UiKit.animate_in(big_card, 0.05)
		var note: String
		if bool(last_summon_result.get("duplicate", false)):
			note = "Duplicata: +%d fragmentos (total %d). %s" % [
				int(last_summon_result.get("fragments_gained", 0)),
				int(last_summon_result.get("fragments_total", 0)),
				UiKit.stars_text(_stars_of(hero_id))]
			if bool(last_summon_result.get("star_up", false)):
				note += "\nSUBIU DE ESTRELA! +6%% HP e ATK"
		else:
			note = "Entrou no elenco! %s - status %s." % [
				GameData.element_name(String(hero["element"])),
				String(GameData.STATUS_DEFS[String(hero["status"])]["name"])]
		if String(last_summon_result.get("pity_triggered", "")) != "":
			note += "\nGarantia acionada: " + GameData.rarity_name(
				String(last_summon_result["pity_triggered"])) + " ou melhor."
		var note_label: Label = UiKit.label(note, 18, Color.html("#ffd98a"), 5)
		note_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		root.add_child(_place(note_label, stage_cx - 290, 536, 580, 56))
	# Painel de chances + garantias.
	var panel: PanelContainer = UiKit.panel(Color(0.05, 0.05, 0.14, 0.94),
		Color.html("#b45cff"), 2, 20)
	var panel_x: float = view.x * 0.545
	var panel_w: float = view.x - panel_x - 30
	# Painel ate acima das abas e botoes DENTRO do fluxo (v1.7): o
	# conteudo estourava os 442px e o painel crescia sobre os botoes
	# de invocacao e as garantias.
	root.add_child(_place(panel, panel_x, 108, panel_w,
		view.y - TAB_BAR_H - 108 - 12))
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	panel.add_child(box)
	box.add_child(UiKit.label("CHANCES DA SORTE", 22, UiKit.GOLD, 5, true))
	for rarity in GameData.RARITY_ORDER:
		var rarity_id: String = String(rarity)
		var names: Array = []
		for hero_id in GameData.summon_pool(rarity_id):
			names.append(_short_name(String(hero_id)))
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		box.add_child(row)
		var pill_holder: Control = Control.new()
		pill_holder.custom_minimum_size = Vector2(112, 26)
		pill_holder.add_child(UiKit.rarity_pill(rarity_id, 15))
		row.add_child(pill_holder)
		row.add_child(UiKit.label("%d%%" % int(GameData.RARITIES[rarity_id]["chance"]),
			25, Color.WHITE, 5, true))
		var chance_bar: Control = UiKit.progress_bar(
			float(GameData.RARITIES[rarity_id]["chance"]) / 100.0,
			UiKit.rarity_color(rarity_id), 14.0)
		chance_bar.custom_minimum_size = Vector2(42, 14)
		chance_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(chance_bar)
		var names_label: Label = UiKit.label(", ".join(names), 13, UiKit.MUTED, 3)
		names_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		names_label.add_theme_constant_override("line_spacing", -7)
		names_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(names_label)
	var pity: Dictionary = save.data["pity"]
	box.add_child(UiKit.label("GARANTIAS • %d invoc." % int(pity.get("total_summons", 0)),
		18, UiKit.GOLD, 4, true))
	for pity_rarity in ["raro", "mitico", "lendario"]:
		var limit: int = int(GameData.PITY_LIMITS[pity_rarity])
		var remaining: int = SummonCore.pity_remaining(pity, pity_rarity)
		var pity_row: HBoxContainer = HBoxContainer.new()
		pity_row.add_theme_constant_override("separation", 10)
		box.add_child(pity_row)
		var pity_name: Label = UiKit.label(GameData.rarity_name(pity_rarity) + "+",
			16, Color.WHITE, 3, true)
		pity_name.custom_minimum_size = Vector2(118, 0)
		pity_row.add_child(pity_name)
		var pity_bar: Control = UiKit.progress_bar(
			float(limit - remaining) / float(limit),
			UiKit.rarity_color(pity_rarity), 14.0)
		pity_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pity_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pity_row.add_child(pity_bar)
		pity_row.add_child(UiKit.label("em %d" % remaining, 16,
			Color.html("#ffd98a"), 3, true))
	# Botões x1 / x10.
	var crystals: int = int(save.data["crystals"])
	var summon_spacer: Control = Control.new()
	summon_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	summon_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(summon_spacer)
	var summon_row: HBoxContainer = HBoxContainer.new()
	summon_row.add_theme_constant_override("separation", 12)
	box.add_child(summon_row)
	# Placa do kit + custo visivel embaixo (toque nao tem hover).
	for summon_def in [[1, "botao-invocar-x1", GameData.SUMMON_COST_CRYSTALS],
			[10, "botao-invocar-x10", GameData.SUMMON_COST_CRYSTALS * 10]]:
		var summon_col: VBoxContainer = VBoxContainer.new()
		summon_col.add_theme_constant_override("separation", 1)
		summon_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var summon_btn: TextureButton = UiKit.kit_button(
			String(summon_def[1]), 44)
		summon_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		summon_btn.disabled = crystals < int(summon_def[2])
		var summon_count: int = int(summon_def[0])
		summon_btn.pressed.connect(func() -> void: _on_summon(summon_count))
		summon_col.add_child(summon_btn)
		var cost_label: Label = UiKit.label(
			"◆ %d cristais" % int(summon_def[2]), 15, UiKit.GOLD, 4, true)
		cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		summon_col.add_child(cost_label)
		summon_row.add_child(summon_col)
	if crystals < GameData.SUMMON_COST_CRYSTALS:
		var no_crystals: Label = UiKit.label("Sem cristais — vença batalhas para ganhar mais.",
			17, Color.html("#ff9a9a"), 4, true)
		no_crystals.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(no_crystals)
	_back_button(root, 36, view.y - TAB_BAR_H - 72)
	_bottom_tabs(root, "summon")


func _on_summon(count: int) -> void:
	var cost: int = GameData.SUMMON_COST_CRYSTALS * count
	if int(save.data["crystals"]) < cost:
		return
	save.data["crystals"] = int(save.data["crystals"]) - cost
	last_summon_batch = []
	var best_rarity: String = "comum"
	for i in count:
		var result: Dictionary = summon_core.summon(save.data["pity"])
		save.data["pity"] = result["state"]
		var hero_id: String = String(result["hero_id"])
		var roster: Array = save.data["roster"]
		var duplicate: bool = roster.has(hero_id)
		result["duplicate"] = duplicate
		if GameData.rarity_index(String(result["rarity"])) > GameData.rarity_index(best_rarity):
			best_rarity = String(result["rarity"])
		if duplicate:
			var gained: int = int(GameData.DUPLICATE_FRAGMENTS[String(result["rarity"])])
			var fragments: Dictionary = save.data["fragments"]
			var before_stars: int = _stars_of(hero_id)
			fragments[hero_id] = int(fragments.get(hero_id, 0)) + gained
			save.data["fragments"] = fragments
			result["fragments_gained"] = gained
			result["fragments_total"] = int(fragments[hero_id])
			result["star_up"] = _stars_of(hero_id) > before_stars
		else:
			roster.append(hero_id)
			save.data["roster"] = roster
		last_summon_batch.append(result)
	last_summon_result = last_summon_batch[last_summon_batch.size() - 1]
	_persist()
	show_summon()
	_play_sound("card", -4.0)
	_play_summon_cards(last_summon_batch.duplicate(), best_rarity)

## Carta de invocacao (v1.4): HeroCard com nome/raridade/fragmentos.
func _summon_card(result: Dictionary, w: float, h: float) -> Control:
	var hero_id: String = String(result["hero_id"])
	var hero: Dictionary = GameData.get_hero(hero_id)
	var card: Control = UiKit.HeroCard.new()
	var scale_guess: float = clampf(h / 330.0, 0.35, 1.6)
	var tag: String = "NOVO!" if not bool(result.get("duplicate", false)) \
		else "+%d frag." % int(result.get("fragments_gained", 0))
	card.setup(hero_id, true, false,
		_hero_view(hero_id, w - 12, h * 0.62, false, scale_guess),
		_short_name(hero_id),
		"%s %s" % [GameData.rarity_name(String(result["rarity"])).to_upper(),
			UiKit.stars_text(_stars_of(hero_id))],
		tag)
	return card


func _summon_summary(batch: Array) -> String:
	var novos: int = 0
	var frags: int = 0
	var best: String = "comum"
	for result in batch:
		if bool(result.get("duplicate", false)):
			frags += int(result.get("fragments_gained", 0))
		else:
			novos += 1
		if GameData.rarity_index(String(result["rarity"])) > GameData.rarity_index(best):
			best = String(result["rarity"])
	return "Resumo: %d novo(s) - +%d fragmentos - melhor: %s" % [
		novos, frags, GameData.rarity_name(best)]


## Cerimonia de cartas: verso com brilho da raridade crescendo (suspense
## proporcional a raridade), virada em escadinha, resumo e PULAR.
func _play_summon_cards(batch: Array, best_rarity: String) -> void:
	if _summon_animating or batch.is_empty():
		return
	_summon_animating = true
	var view: Vector2 = get_viewport_rect().size
	var overlay: Control = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.06, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var title: Label = UiKit.label(
		"UMA CARTA..." if batch.size() == 1 else "DEZ CARTAS!",
		34, UiKit.GOLD, 6, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay.add_child(_place(title, view.x * 0.5 - 300, 36, 600, 48))
	var cards: Array = []
	var card_w: float = 240.0 if batch.size() == 1 else 150.0
	var card_h: float = 342.0 if batch.size() == 1 else 214.0
	for i in batch.size():
		var result: Dictionary = batch[i]
		var card: Control = _summon_card(result, card_w, card_h)
		var cx: float
		var cy: float
		if batch.size() == 1:
			cx = view.x * 0.5 - card_w * 0.5
			cy = view.y * 0.5 - card_h * 0.5
		else:
			cx = view.x * 0.5 + (float(i % 5) - 2.0) * (card_w + 14.0) - card_w * 0.5
			cy = view.y * 0.5 + (float(i / 5) - 0.5) * (card_h + 16.0) - card_h * 0.5
		overlay.add_child(_place(card, cx, cy, card_w, card_h))
		card.pivot_offset = Vector2(card_w, card_h) * 0.5
		card.set_face_down(true)
		cards.append(card)
	var skip: TextureButton = UiKit.kit_button("botao-pular", 54, "Pular invocação")
	overlay.add_child(_place(skip, view.x - 24 - UiKit.kit_width("botao-pular", 54),
		view.y - 78, UiKit.kit_width("botao-pular", 54), 54))
	var state: Dictionary = {"done": false}
	var finish: Callable = func() -> void:
		if bool(state["done"]):
			return
		state["done"] = true
		_summon_animating = false
		if is_instance_valid(overlay):
			overlay.queue_free()
	skip.pressed.connect(finish)
	overlay.gui_input.connect(func(event: InputEvent) -> void:
		if (event is InputEventMouseButton and event.pressed) \
				or (event is InputEventScreenTouch and event.pressed):
			finish.call())
	# Suspense: brilho cresce; lendario/mitico demora mais e treme leve.
	var rarity_idx: int = GameData.rarity_index(best_rarity)
	var suspense: float = 0.55 + float(rarity_idx) * 0.28
	var glow_tween: Tween = create_tween()
	glow_tween.tween_method(func(v: float) -> void:
		for card in cards:
			if is_instance_valid(card):
				card.glow = v
				card.queue_redraw(), 0.0, 1.0, suspense)
	glow_tween.tween_callback(func() -> void:
		if bool(state["done"]):
			return
		_play_sound("summon", -4.0)
		_play_sound("card", -8.0)
		vfx.burst(Vector2(view.x * 0.5, view.y * 0.5),
			UiKit.rarity_color(best_rarity), 34, 360.0, 7.0, 0.6)
		for i in cards.size():
			var card: Control = cards[i]
			if not is_instance_valid(card):
				continue
			var flip: Tween = create_tween()
			flip.tween_interval(float(i) * 0.09)
			flip.tween_property(card, "scale:x", 0.0, 0.14)
			flip.tween_callback(func() -> void:
				if is_instance_valid(card):
					card.set_face_down(false)
					card.glow = 0.0
					card.queue_redraw())
			flip.tween_property(card, "scale:x", 1.0, 0.16) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	var total_wait: float = suspense + 0.35 + float(cards.size()) * 0.09 + 1.15
	var auto: Tween = create_tween()
	auto.tween_interval(total_wait)
	auto.tween_callback(finish)


# ------------------------------------------------------- selecao de personagens
## Character Selection Screen (v1.6, pedido do Felipe): roster VERTICAL
## rolavel de um lado + painel GRANDE de preview do outro. Sprite sempre
## fit_to_box (idle inteiro com margem -- nada cortado no card nem no
## preview, queixa da v1.5). Toque no roster = ver no preview (SFX
## select + trilha select); botao do preview entra/sai da equipe.
const SELECTION_THUMB_BOX: Vector2 = Vector2(118, 84)
const SELECTION_PREVIEW_MIN_BOX: Vector2 = Vector2(340, 320)
var _collection_scroll: float = 0.0
# Direct Drag Scrolling do roster (pedido do Felipe): arrastar a area
# dos personagens (dedo/mouse), nao a scrollbar. Toque curto seleciona;
# arrasto alem do limiar rola com inercia leve e NAO seleciona.
const ROSTER_DRAG_THRESHOLD: float = 14.0 # px p/ virar arrasto (nao clique)
const ROSTER_INERTIA_DECAY: float = 3.2 # desaceleracao exponencial/s
var _roster_scroll_ref: ScrollContainer = null
var _drag_active: bool = false
var _drag_moved: bool = false
var _drag_start_y: float = 0.0
var _drag_last_y: float = 0.0
var _drag_last_msec: int = 0
var _drag_velocity: float = 0.0 # px/s da rolagem (scroll_vertical)
var _inertia_velocity: float = 0.0
var _suppress_next_tap: bool = false


func _ordered_heroes() -> Array:
	var ordered: Array = []
	var order: Array = GameData.RARITY_ORDER.duplicate()
	order.reverse() # lendario primeiro
	for rarity in order:
		for hero_id in GameData.summon_pool(String(rarity)):
			ordered.append(String(hero_id))
	return ordered


func show_collection() -> void:
	_current_screen = "collection"
	battle_generation += 1
	var root: Control = _new_screen("colecao", "select")
	var view: Vector2 = get_viewport_rect().size
	_screen_header(root, "ELENCO  %d/%d" % [_roster_count(), _summonable_total()],
		collection_message if collection_message != ""
		else "Role a lista, toque num herói p/ ver grande e monte a equipe (máx. 3).")
	var roster: Array = save.data["roster"]
	var team: Array = save.data["team"]
	var ordered: Array = _ordered_heroes()
	if collection_selected == "" or not ordered.has(collection_selected):
		collection_selected = String(team[0]) if not team.is_empty() \
			else String(ordered[0])
	# Sessao de equipe (pedido do Felipe): faixa da equipe principal
	# logo abaixo do header, mesmos cards/paleta da tela atual.
	_build_team_section(root, 24, 108, view.x - 48, 92)
	var content_top: float = 208.0 # abaixo do header + faixa da equipe
	var content_h: float = view.y - TAB_BAR_H - 10.0 - content_top
	var roster_w: float = clampf(view.x * 0.325, 380.0, 440.0)
	# ---- Roster vertical rolavel (esquerda).
	var roster_panel: PanelContainer = UiKit.panel(Color(0.04, 0.05, 0.14, 0.94),
		Color(0.35, 0.80, 1.0, 0.55), 2, 14, 10, 10)
	root.add_child(_place(roster_panel, 24, content_top, roster_w, content_h))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS # reserva a faixa, nao cobre a linha
	scroll.set_meta("roster_scroll", true)
	_roster_scroll_ref = scroll # alvo do Direct Drag Scrolling
	_inertia_velocity = 0.0
	roster_panel.add_child(scroll)
	var vbar: VScrollBar = scroll.get_v_scroll_bar()
	vbar.custom_minimum_size = Vector2(16, 0)
	var list: VBoxContainer = VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	list.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	# Faixa da barra de rolagem reservada: ela nao cobre a linha.
	list.custom_minimum_size.x = roster_w - 54.0
	scroll.add_child(list)
	# Altura da linha calculada p/ caber um numero inteiro de linhas
	# na viewport (reauditoria v1.6): nenhuma linha cortada em repouso.
	var scroll_h: float = content_h - 20.0 # margens do painel
	var visible_rows: int = maxi(3, int(round(scroll_h / 124.0)))
	var row_h: float = (scroll_h - float(visible_rows - 1) * 8.0) \
		/ float(visible_rows)
	for hero_id in ordered:
		list.add_child(_roster_row(String(hero_id),
			roster.has(String(hero_id)), team.find(String(hero_id)), row_h))
	# Restaura a rolagem (selecionar nao joga a lista pro topo).
	var saved_scroll: float = _collection_scroll
	scroll.scroll_vertical = int(saved_scroll)
	scroll.get_v_scroll_bar().value_changed.connect(
		func(value: float) -> void: _collection_scroll = value)
	# ---- Preview grande (direita).
	var preview_x: float = 24.0 + roster_w + 16.0
	var preview_w: float = view.x - preview_x - 24.0
	_build_selection_preview(root, preview_x, content_top, preview_w, content_h)
	_bottom_tabs(root, "collection")


## Sessao de equipe: os 3 da equipe principal em cards (retrato fit,
## nome, nivel, posicao), toque abre o heroi no preview. Mesma
## identidade visual da selecao -- nada de design novo.
func _build_team_section(root: Control, x: float, y: float,
		w: float, h: float) -> void:
	var team: Array = save.data["team"]
	var panel: PanelContainer = UiKit.panel(Color(0.04, 0.05, 0.14, 0.94),
		UiKit.GOLD, 2, 14, 12, 6)
	panel.set_meta("team_section", true)
	root.add_child(_place(panel, x, y, w, h))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	var title: Label = UiKit.label("EQUIPE\nPRINCIPAL", 16, UiKit.GOLD, 3, true)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(title)
	for i in 3:
		if i < team.size():
			var hero_id: String = String(team[i])
			var card: Button = Button.new()
			card.add_to_group("team_section_card")
			card.set_meta("hero_id", hero_id)
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var selected: bool = hero_id == collection_selected
			for state in ["normal", "hover", "pressed", "disabled"]:
				card.add_theme_stylebox_override(state, UiKit.panel_style(
					Color(0.13, 0.11, 0.04, 0.97) if selected
					else Color(0.07, 0.08, 0.19, 0.94),
					UiKit.GOLD, 3 if selected else 2, 12, 8, 4))
			card.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
			card.clip_contents = true
			UiKit.add_press_feedback(card)
			var inner: HBoxContainer = HBoxContainer.new()
			inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			inner.offset_left = 8
			inner.offset_right = -8
			inner.offset_top = 8
			inner.offset_bottom = -8
			inner.add_theme_constant_override("separation", 8)
			inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(inner)
			var thumb: Control = _hero_view(hero_id, 72, 64, false, 0.3)
			thumb.custom_minimum_size = Vector2(72, 64)
			thumb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			inner.add_child(thumb)
			var texts: VBoxContainer = VBoxContainer.new()
			texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			texts.alignment = BoxContainer.ALIGNMENT_CENTER
			texts.add_theme_constant_override("separation", 1)
			inner.add_child(texts)
			var pos: Label = UiKit.label("%dº · %s" % [i + 1,
				_short_name(hero_id)], 17, Color.WHITE, 3, true)
			pos.clip_text = true
			pos.custom_minimum_size = Vector2(0, 32)
			pos.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			texts.add_child(pos)
			texts.add_child(UiKit.label("Nv %d · %s" % [_level_of(hero_id),
				UiKit.stars_text(_stars_of(hero_id))], 14, UiKit.GOLD, 3, false))
			card.pressed.connect(func() -> void: _on_collection_tap(hero_id))
			row.add_child(card)
		else:
			var empty: PanelContainer = UiKit.panel(
				Color(0.04, 0.04, 0.10, 0.85), Color(1, 1, 1, 0.16), 2, 12, 8, 4)
			empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var empty_label: Label = UiKit.label("vazio", 16, UiKit.MUTED, 3, true)
			empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			empty.add_child(empty_label)
			row.add_child(empty)


## Direct Drag Scrolling: gesto comecou dentro da area do roster
## (fora da faixa da scrollbar, que continua funcionando sozinha)?
func _roster_drag_begin(pos: Vector2) -> void:
	if _current_screen != "collection" or _roster_scroll_ref == null \
			or not is_instance_valid(_roster_scroll_ref):
		return
	var rect: Rect2 = _roster_scroll_ref.get_global_rect()
	rect.size.x -= 20.0 # faixa da scrollbar: arrastar ela e dela
	if not rect.has_point(pos):
		return
	_drag_active = true
	_suppress_next_tap = false
	_drag_moved = false
	_drag_start_y = pos.y
	_drag_last_y = pos.y
	_drag_last_msec = Time.get_ticks_msec()
	_drag_velocity = 0.0
	_inertia_velocity = 0.0 # segurar a lista para a inercia


func _roster_drag_move(pos: Vector2) -> void:
	if not _drag_active or _roster_scroll_ref == null \
			or not is_instance_valid(_roster_scroll_ref):
		return
	if absf(pos.y - _drag_start_y) > ROSTER_DRAG_THRESHOLD:
		_drag_moved = true
	if not _drag_moved:
		return
	var now: int = Time.get_ticks_msec()
	var dt: float = maxf(1.0, float(now - _drag_last_msec)) / 1000.0
	var dy: float = pos.y - _drag_last_y
	# Arrastar p/ cima (dy<0) rola a lista p/ baixo no conteudo.
	_roster_scroll_ref.scroll_vertical = int(clampf(
		float(_roster_scroll_ref.scroll_vertical) - dy,
		0.0, _roster_scroll_max()))
	_drag_velocity = lerpf(_drag_velocity, -dy / dt, 0.55)
	_drag_last_y = pos.y
	_drag_last_msec = now


func _roster_drag_end() -> void:
	if not _drag_active:
		return
	_drag_active = false
	if _drag_moved:
		# Soltou arrastando: inercia leve + o clique do soltar NAO
		# seleciona o personagem embaixo do dedo/mouse.
		_inertia_velocity = clampf(_drag_velocity, -2400.0, 2400.0)
		_suppress_next_tap = true
	_drag_moved = false
	_drag_velocity = 0.0


func _roster_scroll_max() -> float:
	if _roster_scroll_ref == null or not is_instance_valid(_roster_scroll_ref):
		return 0.0
	var bar: VScrollBar = _roster_scroll_ref.get_v_scroll_bar()
	return maxf(0.0, bar.max_value - bar.page)


## Inercia: desacelera suave e para nos limites da lista.
func _process_roster_inertia(delta: float) -> void:
	if _drag_active or is_zero_approx(_inertia_velocity) \
			or _current_screen != "collection" \
			or _roster_scroll_ref == null \
			or not is_instance_valid(_roster_scroll_ref):
		return
	var next: float = float(_roster_scroll_ref.scroll_vertical) \
		+ _inertia_velocity * delta
	var clamped: float = clampf(next, 0.0, _roster_scroll_max())
	_roster_scroll_ref.scroll_vertical = int(clamped)
	if clamped != next:
		_inertia_velocity = 0.0 # bateu no limite: para
		return
	_inertia_velocity *= exp(-ROSTER_INERTIA_DECAY * delta)
	if absf(_inertia_velocity) < 24.0:
		_inertia_velocity = 0.0


## Linha do roster: miniatura fit (sem corte) + nome/raridade/nivel.
func _roster_row(hero_id: String, owned: bool, team_index: int,
		row_h: float = 116.0) -> Button:
	var hero: Dictionary = GameData.get_hero(hero_id)
	var rarity: String = String(hero["rarity"])
	var in_team: bool = team_index >= 0
	var selected: bool = hero_id == collection_selected
	var row_btn: Button = Button.new()
	row_btn.add_to_group("collection_card")
	row_btn.set_meta("hero_id", hero_id)
	row_btn.custom_minimum_size = Vector2(0, row_h)
	var bg: Color = Color(0.13, 0.11, 0.04, 0.97) if selected else (
		Color(0.07, 0.08, 0.19, 0.94) if owned else Color(0.04, 0.04, 0.10, 0.85))
	var border: Color = UiKit.GOLD if (selected or in_team) else (
		UiKit.rarity_color(rarity) if owned else Color(1, 1, 1, 0.16))
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style: StyleBoxFlat = UiKit.panel_style(bg, border,
			3 if (selected or in_team) else 2, 12,
			UiKit.BTN_PAD_X * 0.6, UiKit.BTN_PAD_Y * 0.6)
		if state == "hover" and owned:
			style.bg_color = bg.lightened(0.12)
		row_btn.add_theme_stylebox_override(state, style)
	row_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	row_btn.clip_contents = true
	UiKit.add_press_feedback(row_btn)
	var row: HBoxContainer = HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 10
	row.offset_right = -10
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row_btn.add_child(row)
	# Miniatura: caixa fixa, sprite fit inteiro dentro dela.
	var thumb: Control = _hero_view(hero_id, SELECTION_THUMB_BOX.x,
		SELECTION_THUMB_BOX.y, false, 0.34, not owned)
	thumb.custom_minimum_size = SELECTION_THUMB_BOX
	thumb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(thumb)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 1)
	row.add_child(texts)
	var row_name: Label = UiKit.label(
		_short_name(hero_id) if owned else "???", 18, Color.WHITE, 4, true)
	row_name.custom_minimum_size = Vector2(0, 32)
	row_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	texts.add_child(row_name)
	var sub_text: String = "%s %s" % [
		GameData.rarity_name(rarity).to_upper(),
		UiKit.stars_text(_stars_of(hero_id))] if owned else \
		"%s — NÃO TEM" % GameData.rarity_name(rarity).to_upper()
	texts.add_child(UiKit.label(sub_text, 14,
		UiKit.rarity_color(rarity), 3, false))
	var tag_text: String = "EQUIPE %d" % (team_index + 1) if in_team else (
		"Nv %d · %s %s" % [_level_of(hero_id),
			GameData.element_icon(String(hero["element"])),
			GameData.element_name(String(hero["element"]))] if owned
		else "invoque p/ tentar a sorte")
	texts.add_child(UiKit.label(tag_text, 14,
		UiKit.GOLD if in_team else UiKit.MUTED, 3, false))
	if selected:
		var mark: Label = UiKit.label("▶", 24, UiKit.GOLD, 4, true)
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(mark)
	row_btn.pressed.connect(func() -> void: _on_collection_tap(hero_id))
	return row_btn


## Painel grande de preview: sprite MUGEN grande sem corte + ficha
## completa + slots da equipe + confirmar (entrar/sair) + TOP 3.
func _build_selection_preview(root: Control, x: float, y: float,
		w: float, h: float) -> void:
	var hero_id: String = collection_selected
	var hero: Dictionary = GameData.get_hero(hero_id)
	var roster: Array = save.data["roster"]
	var team: Array = save.data["team"]
	var owned: bool = roster.has(hero_id)
	var in_team: bool = team.has(hero_id)
	var rarity: String = String(hero["rarity"])
	var hero_color: Color = HeroSprites.energy_color(hero_id)
	var panel: PanelContainer = UiKit.panel(Color(0.04, 0.05, 0.14, 0.96),
		UiKit.rarity_color(rarity) if owned else Color(1, 1, 1, 0.25), 3, 16, 16, 12)
	panel.set_meta("selection_preview", true)
	root.add_child(_place(panel, x, y, w, h))
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	var main_row: HBoxContainer = HBoxContainer.new()
	main_row.add_theme_constant_override("separation", 14)
	main_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(main_row)
	# Palco do preview: halo + sprite grande fit (nada cortado).
	var stage_w: float = clampf(w * 0.37, 272.0, 360.0)
	var stage: Control = Control.new()
	# Minimo menor que a caixa de teste: a ficha nao empurra o
	# rodape para fora do painel em 16:9 (reauditoria v1.6).
	stage.custom_minimum_size = Vector2(stage_w, 190.0)
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.set_meta("preview_stage", true)
	main_row.add_child(stage)
	var halo: Control = PixelKit.PixelRing.new()
	halo.setup(Color(hero_color.r, hero_color.g, hero_color.b, 0.8), 7.0, 1.0)
	halo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	halo.offset_left = 26
	halo.offset_right = -26
	halo.offset_top = 6
	halo.offset_bottom = -88 # acima da faixa de descricao
	stage.add_child(halo)
	var big_sprite: Control = _hero_view(hero_id, stage_w,
		SELECTION_PREVIEW_MIN_BOX.y, false, 1.4, not owned)
	big_sprite.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Sprite termina acima da descricao (reauditoria v1.6): texto
	# nunca sobreposto aos pes/corpo do preview.
	big_sprite.offset_bottom = -62
	big_sprite.custom_minimum_size = Vector2.ZERO # nao estoura o palco
	big_sprite.set_meta("preview_sprite", true)
	stage.add_child(big_sprite)
	# Ficha: nome, raridade, elemento, nivel/estrelas, stats, tecnicas.
	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.custom_minimum_size = Vector2(maxf(300.0, w - stage_w - 64.0), 0)
	info.clip_contents = true
	info.add_theme_constant_override("separation", 2)
	main_row.add_child(info)
	var name_label: Label = UiKit.label(
		String(hero["name"]) if owned else "???", 28, Color.WHITE, 6, true)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(name_label)
	var pills: HBoxContainer = HBoxContainer.new()
	pills.add_theme_constant_override("separation", 8)
	info.add_child(pills)
	var rarity_pill: PanelContainer = UiKit.rarity_pill(rarity, 14)
	rarity_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pills.add_child(rarity_pill)
	var element_pill: PanelContainer = UiKit.element_pill(
		String(hero["element"]), 13)
	element_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pills.add_child(element_pill)
	if owned:
		var progress: Dictionary = GameData.xp_progress(_xp_of(hero_id))
		var xp_text: String = "Nv %d MÁXIMO" % int(progress["level"]) \
			if int(progress["need"]) <= 0 else "Nv %d (%d/%d XP)" % [
				int(progress["level"]), int(progress["into"]),
				int(progress["need"])]
		var xp_label: Label = UiKit.label("%s %s frag. %d" % [
			xp_text, UiKit.stars_text(_stars_of(hero_id)),
			_fragments_of(hero_id)], 14, UiKit.GOLD, 3, false)
		xp_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		xp_label.custom_minimum_size = Vector2(0, 0)
		xp_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(xp_label)
	else:
		info.add_child(UiKit.label("Ainda não veio — invoque p/ tentar (%d%%)." % \
			int(GameData.RARITIES[rarity]["chance"]), 17,
			Color.html("#ff9a9a"), 3, false))
	# Descricao em faixa propria com fundo, abaixo do sprite.
	var desc_panel: PanelContainer = UiKit.panel(
		Color(0.02, 0.04, 0.10, 0.92), Color(1, 1, 1, 0.22), 1, 8, 10, 4)
	desc_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	desc_panel.offset_left = 4
	desc_panel.offset_right = -4
	desc_panel.offset_top = -56
	desc_panel.offset_bottom = -2
	desc_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(desc_panel)
	var desc: Label = UiKit.label(String(hero["description"]) if owned
		else "Um herói misterioso espera na sorte da invocação.",
		14, UiKit.MUTED, 3)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	desc_panel.add_child(desc)
	var stats_grid: GridContainer = GridContainer.new()
	stats_grid.columns = 2
	stats_grid.add_theme_constant_override("h_separation", 14)
	stats_grid.add_theme_constant_override("v_separation", 2)
	info.add_child(stats_grid)
	for stat in [["HP", int(hero["hp"]), 440], ["ATK", int(hero["atk"]), 95],
			["DEF", int(hero["def"]), 42], ["VEL", int(hero["speed"]), 130]]:
		var stat_row: HBoxContainer = HBoxContainer.new()
		stat_row.add_theme_constant_override("separation", 6)
		stat_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stats_grid.add_child(stat_row)
		var stat_name: Label = UiKit.label(String(stat[0]), 14, Color.WHITE, 3, true)
		stat_name.custom_minimum_size = Vector2(44, 0)
		stat_row.add_child(stat_name)
		var bar: Control = UiKit.progress_bar(
			float(stat[1]) / float(stat[2]), hero_color, 11.0)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		stat_row.add_child(bar)
		var stat_value: Label = UiKit.label(str(int(stat[1])), 14, Color.WHITE, 3, true)
		stat_value.custom_minimum_size = Vector2(40, 0)
		stat_row.add_child(stat_value)
	var status_name: String = String(
		GameData.STATUS_DEFS[String(hero["status"])]["name"])
	# Status na linha das pilulas: ficha cabe com o rodape em 16:9.
	var status_label: Label = UiKit.label("Status: %s" % status_name, 14,
		Color.html("#ffd98a"), 3, false)
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.custom_minimum_size.x = 0.0
	status_label.clip_text = true
	pills.add_child(status_label)
	for kind in ["basic", "special", "ultimate"]:
		var ability: Dictionary = GameData.ability_for_kind(hero_id, kind)
		var kind_name: String = {"basic": "Básico", "special": "Especial",
			"ultimate": "ULTIMATE"}[kind]
		var cost_text: String = "+%d energia" % int(ability["energy_gain"]) \
			if kind == "basic" else "custa %d" % int(ability["energy_cost"])
		var scope_text: String = "todos os inimigos" \
			if String(ability["target"]) == "all_enemies" else "1 alvo"
		var tech: Label = UiKit.label("%s: %s (%s, %s)" % [kind_name,
			GameData.technique_name(hero_id, kind), cost_text, scope_text],
			14, Color.WHITE, 3, false)
		tech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(tech)
	_shrink_label_mins(info)
	# Rodape em duas linhas (reauditoria v1.6): slots da equipe numa
	# linha, confirmar + TOP 3 na outra -- nenhum rotulo truncado,
	# qualquer que seja o nome do heroi no slot.
	var footer: VBoxContainer = VBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	footer.size_flags_vertical = Control.SIZE_SHRINK_END
	col.add_child(footer)
	# Slots da equipe sairam do rodape: a sessao de equipe no topo
	# ja mostra a equipe principal (pedido do Felipe).
	var footer_actions: HBoxContainer = HBoxContainer.new()
	footer_actions.add_theme_constant_override("separation", 8)
	footer_actions.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	footer.add_child(footer_actions)
	var confirm_text: String = "SAIR" if in_team else (
		"ENTRAR" if owned else "NÃO TEM")
	var confirm: Button = UiKit.gold_button(confirm_text, 23, 52) \
		if owned and not in_team else UiKit.big_button(confirm_text,
			Color.html("#c93a3a") if in_team else Color.html("#3c445e"), 22, 52)
	confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Largura p/ ENTRAR/NÃO TEM inteiros na fonte 24 + padding padrao
	# (reauditoria v1.6: era "ENTR" truncado em 148px).
	confirm.custom_minimum_size = Vector2(204, 52)
	confirm.clip_text = false
	confirm.disabled = not owned
	confirm.set_meta("team_confirm", true)
	confirm.pressed.connect(func() -> void: _on_collection_team_toggle(hero_id))
	footer_actions.add_child(confirm)
	var auto_button: Button = UiKit.big_button("TOP 3", Color.html("#2563c9"), 22, 52)
	auto_button.custom_minimum_size = Vector2(128, 52)
	auto_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	auto_button.clip_text = false
	auto_button.pressed.connect(func() -> void:
		_play_sound("confirm", -6.0)
		_on_best_team())
	footer_actions.add_child(auto_button)
	_shrink_label_mins(footer)


func _shrink_label_mins(node: Node) -> void:
	if node is Label:
		(node as Label).custom_minimum_size.x = 0.0
		(node as Label).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for child in node.get_children():
		_shrink_label_mins(child)


## Toque no roster: so seleciona p/ preview (som select). Equipe muda
## no botao de confirmar do preview.
func _on_collection_tap(hero_id: String) -> void:
	if _suppress_next_tap:
		# Clique gerado ao soltar um arrasto: nao e selecao.
		_suppress_next_tap = false
		return
	collection_selected = hero_id
	collection_message = ""
	_play_sound("select", -4.0)
	show_collection()


## Confirmar no preview: entra/sai da equipe (fluxo atual preservado).
func _on_collection_team_toggle(hero_id: String) -> void:
	var roster: Array = save.data["roster"]
	var hero: Dictionary = GameData.get_hero(hero_id)
	collection_selected = hero_id
	if not roster.has(hero_id):
		collection_message = "Esse %s ainda não veio. Invoque para tentar a sorte (%d%%)!" % [
			GameData.rarity_name(String(hero["rarity"])),
			int(GameData.RARITIES[String(hero["rarity"])]["chance"])]
		_play_sound("error", -4.0)
		show_collection()
		return
	var team: Array = (save.data["team"] as Array).duplicate()
	if team.has(hero_id):
		if team.size() <= 1:
			collection_message = "A equipe precisa de pelo menos 1 herói."
			_play_sound("error", -4.0)
		else:
			team.erase(hero_id)
			collection_message = "%s saiu da equipe (%d/3)." % [String(hero["name"]), team.size()]
			_play_sound("cancel", -4.0)
	else:
		if team.size() >= 3:
			collection_message = "Equipe cheia (3/3). Tire um herói da equipe antes."
			_play_sound("error", -4.0)
		else:
			team.append(hero_id)
			collection_message = "%s entrou na equipe (%d/3)." % [String(hero["name"]), team.size()]
			_play_sound("confirm", -4.0)
	save.data["team"] = team
	_persist()
	show_collection()


# ------------------------------------------------------------------- batalha
func show_battle(context: Dictionary = {}) -> void:
	_current_screen = "battle"
	battle_generation += 1
	if context.is_empty():
		context = {
			"mode": "quick", "enemies": GameData.ARENA_ENEMY_IDS.duplicate(),
			"mult": 1.22, "crystals": GameData.VICTORY_CRYSTALS, "first_bonus": 0,
			"variant": "batalha", "title": "Batalha Rápida", "boss": false,
			"xp": GameData.QUICK_BATTLE_XP, "objective_xp": 0, "enemy_level": 0,
		}
	battle_context = context
	battle = BattleCore.new()
	var team: Array = _team_padded()
	var stars: Dictionary = {}
	var levels: Dictionary = {}
	var level_sum: int = 0
	for hero_id in team:
		stars[String(hero_id)] = _stars_of(String(hero_id))
		levels[String(hero_id)] = _level_of(String(hero_id))
		level_sum += int(levels[String(hero_id)])
	var enemy_level: int = int(context.get("enemy_level", 0))
	if enemy_level <= 0: # batalha rapida: inimigos no nivel medio da equipe
		enemy_level = maxi(1, int(round(float(level_sum) / float(maxi(1, team.size())))))
	battle.setup(team, (context["enemies"] as Array).duplicate(),
		int(Time.get_unix_time_from_system()) % 100000000,
		{"enemy_mult": float(context.get("mult", 1.0)), "player_stars": stars,
			"player_levels": levels, "enemy_level": enemy_level,
			# Torre Infinita: elite mais forte que o andar + itens extras.
			"enemy_mults": (context.get("enemy_mults", []) as Array).duplicate(),
			"enemy_elites": (context.get("enemy_elites", []) as Array).duplicate(),
			"item_bonus": (context.get("item_bonus", {}) as Dictionary).duplicate()})
	# Preload sob demanda (1/quadro): sons de habilidade do grupo inteiro
	# p/ especial/ultimate nao pagarem sintese no meio da animacao.
	for hero_id in team + (context["enemies"] as Array):
		for kind in ["basic", "special", "ultimate"]:
			_queue_preload(["hero_skill", String(hero_id), kind,
				GameData.element_of(String(hero_id))])
	_queue_preload(["sfx", ["impact", "hurt", "heal", "buff", "debuff",
		"explosion", "defend", "turn", "reward"]])
	battle_log = ["%s — a ordem é por velocidade. Toque num inimigo para mirar." % String(context.get("title", "Batalha"))]
	selected_target_uid = ""
	reward_given = false
	battle_busy = false
	_ult_active = false
	_ult_skip = false
	_last_turn_uid = ""
	_items_open = false
	_last_rewards = {}
	_build_battle_screen()
	if not bool(save.data.get("tutorial_done", false)):
		_tutorial_step = 0
	else:
		_tutorial_step = -1
	_refresh_tutorial()
	_refresh_battle()
	var current: Dictionary = battle.current()
	if not current.is_empty() and String(current["team"]) == "enemy":
		_run_enemy_turns()


func _battle_speed() -> float:
	return 2.0 if int(save.data.get("battle_speed", 1)) >= 2 else 1.0


func _build_battle_screen() -> void:
	# Cenario por contexto (v1.7): capitulo/Torre/chefao, sem tocar
	# em regra de batalha -- so o fundo pixel atras dos sprites.
	var scenario_enemies: Array = battle_context.get("enemies", [])
	var root: Control = _new_screen(String(battle_context.get("variant", "batalha")),
		"boss" if bool(battle_context.get("boss", false)) else "battle",
		BattleScenarios.for_context(battle_context),
		int(battle_context.get("floor", 0)),
		String(scenario_enemies[0]) if not scenario_enemies.is_empty() else "")
	_battle_root = root
	var view: Vector2 = get_viewport_rect().size
	var inset: Vector4 = _safe_insets()
	# Camada da arena (v1.6): combatentes moram aqui p/ a camera da
	# ultimate (zoom/pan) nao escalar o HUD junto (corte da v1.1).
	_arena_layer = Control.new()
	_arena_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_arena_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_arena_layer)
	# Chao da formacao ancorado acima do painel de acoes (v1.7).
	var panel_top: float = view.y - BATTLE_ACTION_H - inset.w
	var front_feet_y: float = panel_top - 14.0
	var back_feet_y: float = front_feet_y - clampf(
		(panel_top - 120.0) * 0.26, 112.0, 180.0)
	var ordered: Array = battle.combatants.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["slot"]) > int(b["slot"]))
	for c in ordered:
		var slot: int = int(c["slot"])
		var formation: Array = PLAYER_FORMATION if String(c["team"]) == "player" \
			else ENEMY_FORMATION
		var spot: Array = formation[mini(slot, 2)]
		var feet: Vector2 = Vector2(float(spot[0]) * view.x,
			front_feet_y if int(spot[1]) == 0 else back_feet_y)
		var view_node: Control = CombatantView.new()
		view_node.setup(c, float(spot[2]) * float(c.get("scale", 1.0)))
		view_node.position = feet - Vector2(CombatantView.VIEW_W * 0.5,
			view_node.size.y - 14.0)
		view_node.position.x = clampf(view_node.position.x, 4.0,
			view.x - CombatantView.VIEW_W - 4.0)
		view_node.tapped.connect(_on_enemy_tapped)
		_arena_layer.add_child(view_node)
		card_nodes[String(c["uid"])] = view_node
	# ---- Barra superior neo-fantasy (referencia): chevrons de fase a
	# esquerda, timeline de turnos no centro, velocidade/fugir a direita
	# (espaco reservado pro botao de tela cheia persistente).
	var top_bar: PanelContainer = UiKit.panel(UiKit.PANEL_BG_DEEP,
		Color(0.35, 0.80, 1.0, 0.55), 2, 10, 12, 6)
	_top_bar = top_bar
	root.add_child(_place(top_bar, 8 + inset.x, 6 + inset.y,
		view.x - 16 - inset.x - inset.z, 66))
	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	top_bar.add_child(top_row)
	var phase_box: VBoxContainer = VBoxContainer.new()
	phase_box.add_theme_constant_override("separation", 4)
	phase_box.alignment = BoxContainer.ALIGNMENT_CENTER
	top_row.add_child(phase_box)
	var chevron_row: HBoxContainer = HBoxContainer.new()
	chevron_row.add_theme_constant_override("separation", 4)
	phase_box.add_child(chevron_row)
	_phase_chevrons.clear()
	for def in [["player", "SUA VEZ", UiKit.NEO_BLUE, 138],
			["enemy", "INIMIGO", UiKit.NEO_RED, 138]]:
		var chev: Control = UiKit.chevron(String(def[1]), def[2], false, 13)
		chev.custom_minimum_size = Vector2(float(def[3]), 30)
		chevron_row.add_child(chev)
		_phase_chevrons[String(def[0])] = chev
	_round_label = UiKit.label("RODADA 1", 14, UiKit.MUTED, 3, true)
	phase_box.add_child(_round_label)
	# Timeline de ordem dos turnos (retratos + setas, atual destacado).
	var timeline_box: VBoxContainer = VBoxContainer.new()
	timeline_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	timeline_box.alignment = BoxContainer.ALIGNMENT_CENTER
	timeline_box.add_theme_constant_override("separation", 0)
	top_row.add_child(timeline_box)
	_queue_box = HBoxContainer.new()
	_queue_box.add_theme_constant_override("separation", 3)
	_queue_box.alignment = BoxContainer.ALIGNMENT_CENTER
	timeline_box.add_child(_queue_box)
	var top_buttons: HBoxContainer = HBoxContainer.new()
	top_buttons.add_theme_constant_override("separation", 8)
	top_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	top_row.add_child(top_buttons)
	_speed_button = UiKit.kit_button(
		"botao-velocidade-%dx" % int(_battle_speed()), 52,
		"Velocidade da batalha")
	_speed_button.pressed.connect(func() -> void:
		save.data["battle_speed"] = 1 if _battle_speed() >= 2.0 else 2
		_persist()
		UiKit.kit_set(_speed_button,
			"botao-velocidade-%dx" % int(_battle_speed()), 52))
	top_buttons.add_child(_speed_button)
	var flee: TextureButton = UiKit.kit_button("botao-fugir", 52, "Fugir da batalha")
	flee.pressed.connect(func() -> void:
		battle_generation += 1
		show_hub())
	top_buttons.add_child(flee)
	var fs_spacer: Control = Control.new()
	fs_spacer.custom_minimum_size = Vector2(48, 48)
	fs_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_buttons.add_child(fs_spacer)
	# Legenda de elementos em icones quadrados (quem bate em quem).
	var legend: HBoxContainer = HBoxContainer.new()
	legend.add_theme_constant_override("separation", 5)
	# Largura real do conteudo (reauditoria v1.6): antes 360px
	# comprimiam os nomes e o "x2/x0,5" caia sobre "Agua".
	# Faixa fina logo abaixo da barra superior, ACIMA das placas da
	# fileira de tras (v1.7: HUD nao cobre personagem).
	root.add_child(_place(legend, 14 + inset.x, 72 + inset.y, 560, 26))
	_battle_hud.append(legend)
	for i in GameData.ELEMENT_ORDER.size():
		var element: String = String(GameData.ELEMENT_ORDER[i])
		legend.add_child(UiKit.icon_chip(GameData.element_icon(element),
			UiKit.element_color(element), 24, 15))
		var el_name: Label = UiKit.label(GameData.element_name(element),
			13, UiKit.element_color(element), 3, true)
		el_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		legend.add_child(el_name)
		legend.add_child(UiKit.label("›", 16, Color.WHITE, 3, true))
	var legend_hint: Label = UiKit.label("x2/x0,5", 13, UiKit.GOLD, 3, true)
	legend_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	legend.add_child(legend_hint)
	# (v1.7: painel "TOQUE P/ MIRAR" removido -- cobria a placa do
	# inimigo de tras; a dica vive no registro e no painel de acoes.)
	# Barra do chefao numa faixa fina so, ao lado da legenda e acima
	# das placas (nome a esquerda, barra a direita).
	_boss_label = UiKit.label("", 15, Color.html("#ff9a9a"), 5, true)
	_boss_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# Integracao v1.7: rotulo comecava em view.x-760 (520 em 1280) e
	# caia sobre o fim da legenda ("x2/x0,5", termina ~600); comeca
	# apos a legenda. Barra 22px: fonte pixel minima 16 nao cabe em 18.
	root.add_child(_place(_boss_label, view.x - 665 - inset.z, 72 + inset.y, 155, 26))
	_boss_bar = UiKit.stat_bar(1, 1, Color.html("#ff4a4a"), 22.0, "", 13)
	root.add_child(_place(_boss_bar, view.x - 500 - inset.z, 74 + inset.y, 360, 22))
	_battle_hud.append(_boss_label)
	_battle_hud.append(_boss_bar)
	_boss_bar.visible = false
	_boss_label.visible = false
	# ---- Combo (v1.2): contador grande dourado a direita, inimigo menor
	# a esquerda, estilo "COMBO x24 / BREAK!" da referencia.
	_combo_panel = UiKit.panel(Color(0.10, 0.07, 0.02, 0.88),
		UiKit.NEO_GOLD, 2, 10, 14, 8)
	# Combo na faixa central livre entre as equipes, logo acima do
	# painel de acoes: nao cobre corpo nem placa (v1.7).
	root.add_child(_place(_combo_panel, view.x * 0.5 - 150,
		panel_top - 68, 300, 62))
	_battle_hud.append(_combo_panel)
	var combo_box: VBoxContainer = VBoxContainer.new()
	combo_box.alignment = BoxContainer.ALIGNMENT_CENTER
	combo_box.add_theme_constant_override("separation", 0)
	_combo_panel.add_child(combo_box)
	_combo_label = UiKit.label("COMBO x0", 26, UiKit.GOLD, 7, true)
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	combo_box.add_child(_combo_label)
	_combo_bonus_label = UiKit.label("acerte para somar dano", 13,
		Color.html("#ffd98a"), 3, false)
	_combo_bonus_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo_bonus_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	combo_box.add_child(_combo_bonus_label)
	_combo_panel.visible = false
	_enemy_combo_label = UiKit.label("", 22, Color.html("#ff8a8a"), 6, true)
	_enemy_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_place(_enemy_combo_label, view.x * 0.5 - 150,
		panel_top - 100, 300, 28))
	_battle_hud.append(_enemy_combo_label)
	# Tutorial guiado da primeira batalha (curto, pulável, nao bloqueia).
	_tutorial_panel = UiKit.panel(Color(0.06, 0.10, 0.20, 0.97),
		UiKit.GOLD, 3, 16, 16, 10)
	root.add_child(_place(_tutorial_panel, view.x * 0.5 - 320,
		panel_top - 176, 640, 64))
	_battle_hud.append(_tutorial_panel)
	var tutorial_row: HBoxContainer = HBoxContainer.new()
	tutorial_row.add_theme_constant_override("separation", 12)
	_tutorial_panel.add_child(tutorial_row)
	_tutorial_label = UiKit.label("", 18, Color.WHITE, 4)
	_tutorial_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tutorial_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tutorial_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tutorial_row.add_child(_tutorial_label)
	var tutorial_next: TextureButton = UiKit.kit_button("botao-entendi", 48)
	tutorial_next.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tutorial_next.pressed.connect(func() -> void:
		_play_sound("nav", -8.0)
		_tutorial_advance())
	tutorial_row.add_child(tutorial_next)
	var tutorial_skip: TextureButton = UiKit.kit_button("botao-pular", 48)
	tutorial_skip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tutorial_skip.pressed.connect(func() -> void: _tutorial_finish())
	tutorial_row.add_child(tutorial_skip)
	_tutorial_panel.visible = false
	# Registro (1 linha) DENTRO do painel de acoes (v1.7): a faixa
	# flutuante antiga passava sobre os pes/cabeca da fileira da frente.
	var log_panel: PanelContainer = UiKit.panel(Color(0.02, 0.04, 0.09, 0.88),
		Color(0.35, 0.80, 1.0, 0.40), 1, 8, 14, 2)
	_log_panel = log_panel
	log_panel.custom_minimum_size = Vector2(0, 26)
	_log_label = UiKit.label("", 14, Color(1, 1, 1, 0.97), 3)
	_log_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_log_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_log_label.clip_text = true
	log_panel.add_child(_log_label)
	# ---- Paleta de acoes: placas do kit aprovado (tamanho normal).
	var action_panel: PanelContainer = PanelContainer.new()
	var action_style: StyleBoxFlat = StyleBoxFlat.new()
	action_style.bg_color = Color(0.016, 0.035, 0.075, 0.96)
	action_style.border_color = Color(0.35, 0.80, 1.0, 0.65)
	action_style.border_width_top = 2
	action_style.content_margin_left = 8.0 + inset.x
	action_style.content_margin_right = 8.0 + inset.z
	action_style.content_margin_top = 6
	action_style.content_margin_bottom = 6.0 + inset.w
	action_panel.add_theme_stylebox_override("panel", action_style)
	_action_panel = action_panel
	root.add_child(_place(action_panel, 0, panel_top, view.x,
		BATTLE_ACTION_H + inset.w))
	var action_col: VBoxContainer = VBoxContainer.new()
	action_col.add_theme_constant_override("separation", 4)
	action_panel.add_child(action_col)
	action_col.add_child(log_panel)
	var action_row: HBoxContainer = HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 8)
	action_col.add_child(action_row)
	var info_frame: PanelContainer = UiKit.portrait_frame("hero_gokun", 60)
	info_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_info_portrait = info_frame.get_meta("portrait_rect")
	action_row.add_child(info_frame)
	var info_box: VBoxContainer = VBoxContainer.new()
	info_box.custom_minimum_size = Vector2(136, 0)
	info_box.alignment = BoxContainer.ALIGNMENT_CENTER
	info_box.add_theme_constant_override("separation", 0)
	action_row.add_child(info_box)
	_info_title = UiKit.label("VEZ DE", 15, UiKit.GOLD, 4, true)
	info_box.add_child(_info_title)
	_info_name = UiKit.label("", 27, Color.WHITE, 5, true)
	_info_name.clip_text = true
	info_box.add_child(_info_name)
	_info_hint = UiKit.label("", 13, UiKit.MUTED, 3)
	_info_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_hint.add_theme_constant_override("line_spacing", -7)
	info_box.add_child(_info_hint)
	_actions_box = HBoxContainer.new()
	_actions_box.add_theme_constant_override("separation", 6)
	_actions_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_row.add_child(_actions_box)
	_battle_hud.append_array([_top_bar, _log_panel, _action_panel])


# ------------------------------------------------------------------ tutorial
const TUTORIAL_STEPS: Array = [
	"TUTORIAL 1/6 — Toque num inimigo para mirar. A linha no topo mostra a ordem dos turnos.",
	"TUTORIAL 2/6 — ATACAR gera +25 de energia. É a vez do seu herói: ataque!",
	"TUTORIAL 3/6 — ESPECIAL gasta energia e pode aplicar status: queimadura, veneno, atordoamento ou escudo.",
	"TUTORIAL 4/6 — Com 100 de energia vem o ULTIMATE temático de cada herói. DEFENDER corta o dano pela metade.",
	"TUTORIAL 5/6 — COMBO: cada golpe que acerta soma +2% de dano (até +30%). No x10 vem BREAK! e energia pra equipe. Se um inimigo acertar vocês, o combo quebra!",
	"TUTORIAL 6/6 — Elementos: Fogo > Vento > Terra > Água > Fogo. ITENS curam e revivem, mas gastam o turno. Boa luta!",
]
const TUTORIAL_HIGHLIGHT: Array = ["", "basic", "special", "ultimate", "", "items"]


func _refresh_tutorial() -> void:
	if _tutorial_panel == null or not is_instance_valid(_tutorial_panel):
		return
	if _tutorial_step < 0 or _tutorial_step >= TUTORIAL_STEPS.size():
		_tutorial_panel.visible = false
		return
	_tutorial_panel.visible = true
	_tutorial_label.text = String(TUTORIAL_STEPS[_tutorial_step])


func _tutorial_advance() -> void:
	if _tutorial_step < 0:
		return
	_tutorial_step += 1
	if _tutorial_step >= TUTORIAL_STEPS.size():
		_tutorial_finish()
		return
	_refresh_tutorial()
	_refresh_battle()


func _tutorial_finish() -> void:
	_tutorial_step = -1
	save.data["tutorial_done"] = true
	_persist()
	_refresh_tutorial()
	if battle != null and not battle.is_finished():
		_refresh_battle()


func _ensure_target() -> void:
	var target: Dictionary = battle.get_combatant(selected_target_uid)
	if not target.is_empty() and bool(target["alive"]) \
			and String(target["team"]) == "enemy":
		return
	selected_target_uid = ""
	# Mira padrão: chefão primeiro, senão o primeiro inimigo vivo.
	for c in battle.combatants:
		if String(c["team"]) == "enemy" and bool(c["alive"]) and bool(c.get("boss", false)):
			selected_target_uid = String(c["uid"])
			return
	for c in battle.combatants:
		if String(c["team"]) == "enemy" and bool(c["alive"]):
			selected_target_uid = String(c["uid"])
			return


func _on_enemy_tapped(uid: String) -> void:
	if battle == null or battle_busy or battle.is_finished():
		return
	var target: Dictionary = battle.get_combatant(uid)
	if target.is_empty() or not bool(target["alive"]):
		return
	selected_target_uid = uid
	_play_sound("select", -10.0)
	if _tutorial_step == 0:
		_tutorial_step = 1
		_refresh_tutorial()
	_refresh_battle()


func _refresh_battle() -> void:
	if battle == null:
		return
	# Som de turno: so quando a vez PASSA p/ um heroi do jogador.
	var turn_now: Dictionary = battle.current()
	var turn_uid: String = String(turn_now.get("uid", ""))
	if turn_uid != "" and turn_uid != _last_turn_uid and not battle_busy \
			and String(turn_now.get("team", "")) == "player" \
			and not battle.is_finished():
		_play_sound("turn", -10.0)
	_last_turn_uid = turn_uid
	if _battle_root == null:
		_build_battle_screen()
	_ensure_target()
	var current: Dictionary = battle.current()
	var finished: bool = battle.is_finished()
	_round_label.text = "RODADA %d" % int(battle.round_number)
	for child in _queue_box.get_children():
		_queue_box.remove_child(child)
		child.queue_free()
	var queue_uids: Array = battle.peek_queue(6)
	var queue_sig: String = ",".join(queue_uids.map(
		func(u: Variant) -> String: return String(u)))
	var queue_changed: bool = queue_sig != _queue_signature
	_queue_signature = queue_sig
	for i in queue_uids.size():
		var c: Dictionary = battle.get_combatant(String(queue_uids[i]))
		var is_now: bool = i == 0 and not finished and not battle_busy
		var border: Color = UiKit.GOLD if is_now else (
			Color.html("#3fa7ff") if String(c["team"]) == "player" else Color.html("#ff4a4a"))
		var chip: PanelContainer = UiKit.panel(
			Color(0.16, 0.11, 0.02, 0.96) if is_now else Color(0.03, 0.06, 0.12, 0.92),
			border, 3 if is_now else 2, 8, 3, 2)
		chip.custom_minimum_size = Vector2(58, 52)
		var chip_box: VBoxContainer = VBoxContainer.new()
		chip_box.alignment = BoxContainer.ALIGNMENT_CENTER
		chip_box.add_theme_constant_override("separation", 0)
		chip.add_child(chip_box)
		var portrait: PanelContainer = UiKit.portrait_frame(
			String(c["hero_id"]), 34, String(c["team"]) == "enemy")
		portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		chip_box.add_child(portrait)
		if is_now:
			var chip_mark: Label = UiKit.label("▶", 13, UiKit.GOLD, 3, true)
			chip_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			chip_box.add_child(chip_mark)
		_queue_box.add_child(chip)
		if i < queue_uids.size() - 1:
			var arrow: Label = UiKit.label("›", 22,
				Color(0.35, 0.80, 1.0, 0.9), 3, true)
			arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_queue_box.add_child(arrow)
		if queue_changed:
			UiKit.animate_in(chip, float(i) * 0.035)
	# Chevrons de fase + combo (v1.2).
	var shown_team: String = String(current.get("team", ""))
	if battle_busy and _acting_uid != "":
		shown_team = String(battle.get_combatant(_acting_uid).get("team", shown_team))
	var any_ult_ready: bool = false
	for c2 in battle.combatants:
		if String(c2["team"]) == "player" and bool(c2["alive"]) \
				and int(c2["energy"]) >= 100:
			any_ult_ready = true
	if _phase_chevrons.has("player"):
		(_phase_chevrons["player"] as Control).set_active(
			not finished and shown_team == "player")
		(_phase_chevrons["enemy"] as Control).set_active(
			not finished and shown_team == "enemy")
		if _phase_chevrons.has("ready"):
			(_phase_chevrons["ready"] as Control).set_active(
				not finished and any_ult_ready)
	_update_combo_hud(false)
	for c in battle.combatants:
		var view_node: Control = card_nodes.get(String(c["uid"]))
		if view_node != null and is_instance_valid(view_node):
			view_node.update_state(c,
				String(c["uid"]) == (_acting_uid if battle_busy else String(battle.current_uid)),
				String(c["uid"]) == selected_target_uid,
				finished, String(battle.winner))
			view_node.set_tappable(String(c["team"]) == "enemy" and bool(c["alive"])
				and not finished and not battle_busy)
	# Barra do chefão.
	var boss: Dictionary = {}
	for c in battle.combatants:
		if bool(c.get("boss", false)) and String(c["team"]) == "enemy":
			boss = c
	if not boss.is_empty():
		_boss_bar.visible = not _ult_active
		_boss_label.visible = not _ult_active
		_boss_label.text = "★ %s%s" % [String(boss["name"]),
			" — FASE 2!" if bool(boss.get("phase2", false)) else ""]
		UiKit.set_stat_bar(_boss_bar, int(boss["hp"]), int(boss["max_hp"]),
			Color.html("#ff4a4a"), "HP %d/%d" % [int(boss["hp"]), int(boss["max_hp"])])
	_log_label.text = String(battle_log[battle_log.size() - 1]) if not battle_log.is_empty() else ""
	_refresh_action_panel(current, finished)
	if finished and reward_given and _finish_overlay == null:
		_show_finish_overlay()


## Atualiza contador de combo (pop=true anima o crescimento a cada golpe).
func _update_combo_hud(pop: bool) -> void:
	if battle == null or _combo_panel == null \
			or not is_instance_valid(_combo_panel):
		return
	var count: int = int(battle.combo_player)
	_combo_panel.visible = count > 0 and not _ult_active
	if count > 0:
		_combo_label.text = "COMBO x%d" % count
		var bonus: int = int(round(battle.combo_bonus("player") * 100.0))
		_combo_bonus_label.text = "+%d%% de dano%s" % [bonus,
			"  •  BREAK no x%d!" % (10 if count < 10 else (20 if count < 20 else 30))
			if count < 30 else "  •  MÁXIMO!"]
		if pop:
			_combo_panel.pivot_offset = _combo_panel.size * 0.5
			_combo_panel.scale = Vector2(1.08, 1.08)
			var tw: Tween = _combo_panel.create_tween()
			tw.tween_property(_combo_panel, "scale", Vector2.ONE, 0.22) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var enemy_count: int = int(battle.combo_enemy)
	_enemy_combo_label.text = "COMBO INIMIGO x%d" % enemy_count \
		if enemy_count > 0 else ""


func _refresh_action_panel(current: Dictionary, finished: bool) -> void:
	for child in _actions_box.get_children():
		_actions_box.remove_child(child)
		child.queue_free()
	if finished or current.is_empty():
		_info_title.text = "BATALHA ENCERRADA"
		_info_name.text = "Vitória!" if String(battle.winner) == "player" else "Derrota"
		_info_hint.text = ""
		return
	var shown: Dictionary = current
	if battle_busy and _acting_uid != "":
		var actor: Dictionary = battle.get_combatant(_acting_uid)
		if not actor.is_empty():
			shown = actor
	var hero_id: String = String(shown["hero_id"])
	var is_player_turn: bool = String(shown["team"]) == "player"
	_info_portrait.texture = UiKit.portrait_texture(hero_id)
	_info_portrait.flip_h = not is_player_turn
	_info_portrait.modulate = HeroSprites.tint_for(hero_id)
	_info_title.text = "AGINDO" if battle_busy else ("VEZ DE" if is_player_turn else "TURNO INIMIGO")
	_info_title.add_theme_color_override("font_color",
		UiKit.GOLD if is_player_turn else Color.html("#ff8a8a"))
	_info_name.text = _short_name(hero_id)
	var target: Dictionary = battle.get_combatant(selected_target_uid)
	if battle_busy:
		_info_hint.text = "Ação acontecendo..."
	elif is_player_turn:
		var matchup: String = ""
		if not target.is_empty():
			var mult_hint: float = GameData.element_multiplier(
				String(shown.get("element", "terra")),
				String(target.get("element", "terra")))
			matchup = " x2!" if mult_hint > 1.0 else (
				" x0,5" if mult_hint < 1.0 else "")
		_info_hint.text = "Alvo: %s (%s)%s" % [
			_short_name(String(target.get("hero_id", ""))),
			GameData.element_name(String(target.get("element", "terra"))), matchup]
	else:
		_info_hint.text = "Ele está agindo. Prepare-se!"
	var action_sig: String = "%s|%s|%s|%s" % [String(shown["uid"]),
		str(_items_open), str(battle_busy), str(is_player_turn)]
	var action_changed: bool = action_sig != _action_signature
	_action_signature = action_sig
	if _items_open and is_player_turn and not battle_busy:
		_build_item_buttons(shown)
		if action_changed:
			_animate_action_buttons()
		return
	# Paleta por cor da referencia: atacar vermelho, defender azul,
	# especial ciano, ultimate dourado.
	# Placas do kit aprovado, tamanho normal (v1.7).
	var defs: Array = [
		["basic", "botao-batalha-atacar"],
		["defend", "botao-batalha-defender"],
		["special", "botao-batalha-especial"],
		["ultimate", "botao-batalha-ultimate"],
	]
	for def in defs:
		var kind: String = String(def[0])
		var ability: Dictionary = GameData.ability_for_kind(hero_id, kind)
		var cost: int = int(ability["energy_cost"])
		var energy: int = int(shown["energy"])
		var can_use: bool = is_player_turn and not battle_busy \
			and bool(battle.can_use(String(shown["uid"]), kind)["ok"])
		var desc: String
		var signature: String = GameData.status_of(hero_id)
		var status_chip: String = String(GameData.STATUS_DEFS[signature]["chip"])
		match kind:
			"basic":
				desc = "1 alvo • +%d energia" % int(ability["energy_gain"])
				var mult_basic: float = GameData.element_multiplier(
					GameData.element_of(hero_id),
					String(target.get("element", "terra"))) if not target.is_empty() else 1.0
				if mult_basic > 1.0:
					desc += " • x2!"
				elif mult_basic < 1.0:
					desc += " • x0,5"
			"special", "ultimate":
				var scope: String = "TODOS os inimigos" if String(ability["target"]) == "all_enemies" else "1 alvo"
				desc = "%s • custa %d • %s" % [scope, cost,
					"ESCUDO em si" if signature == "escudo" else status_chip]
				if energy < cost:
					desc = "Faltam %d de energia" % (cost - energy)
			_:
				desc = "½ dano • +%d energia" % int(ability["energy_gain"])
		var button: Control = _action_button(String(def[1]),
			GameData.technique_name(hero_id, kind), desc,
			kind == "ultimate" and energy >= 100)
		button.set_meta("action_kind", kind)
		_set_action_disabled(button, not can_use)
		if _tutorial_step >= 0 and TUTORIAL_HIGHLIGHT[_tutorial_step] == kind:
			_highlight_tutorial_button(button)
		(button.get_meta("kit_button") as TextureButton).pressed.connect(
			func() -> void: _on_player_action(kind))
		_actions_box.add_child(button)
	# Botão de itens (estoque limitado).
	var items_left: int = 0
	for item_id in GameData.ITEM_ORDER:
		items_left += int(battle.items.get(String(item_id), 0))
	var item_button: Control = _action_button("botao-batalha-itens",
		"Cura/Energia/Revive", "%d restantes" % items_left, false)
	item_button.set_meta("action_kind", "items")
	if _tutorial_step >= 0 and TUTORIAL_HIGHLIGHT[_tutorial_step] == "items":
		_highlight_tutorial_button(item_button)
	_set_action_disabled(item_button,
		not is_player_turn or battle_busy or items_left <= 0)
	(item_button.get_meta("kit_button") as TextureButton).pressed.connect(
		func() -> void:
			_items_open = true
			_refresh_battle())
	_actions_box.add_child(item_button)
	if action_changed:
		_animate_action_buttons()


func _animate_action_buttons() -> void:
	var index: int = 0
	for child in _actions_box.get_children():
		if child is Control:
			UiKit.animate_in(child, float(index) * 0.045)
			index += 1


func _highlight_tutorial_button(column: Control) -> void:
	# Moldura dourada pulsante atras da coluna de acao do tutorial.
	var frame: Panel = Panel.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.96, 0.72, 0.13, 0.16)
	style.border_color = UiKit.GOLD
	style.set_border_width_all(3)
	style.anti_aliasing = false
	frame.add_theme_stylebox_override("panel", style)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.show_behind_parent = true
	column.add_child(frame)


## Coluna de acao da batalha (v1.7): placa do kit aprovado um pouco
## maior que o normal (62, pedido do Felipe 28/12; proporcional ao
## kit, nada largo/gigante) com a tecnica e a descricao dinamicas
## embaixo, legiveis sem esticar a arte.
func _action_button(kit_name: String, tech_text: String, desc: String,
		highlight: bool) -> Control:
	var column: Control = Control.new()
	column.custom_minimum_size = Vector2(0, UiKit.BTN_ACTION_H)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 1)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(box)
	var kit_btn: TextureButton = UiKit.kit_button(kit_name, UiKit.BATTLE_BTN_H)
	kit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kit_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	if highlight:
		kit_btn.modulate = Color(1.25, 1.15, 0.85) # ultimate pronta brilha
	box.add_child(kit_btn)
	# Tecnica + descricao num rotulo so, linhas apertadas: cabe no
	# painel sem a descricao sair pela base (captura v1.7).
	var tech_label: Label = UiKit.label(
		tech_text if desc == "" else tech_text + "\n" + desc, 14,
		UiKit.GOLD if highlight else Color.WHITE, 4, false)
	tech_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tech_label.clip_text = true
	# Nome de tecnica longo ("Esfera Gigante dos Clones") inteiro na
	# coluna, sem cortar as pontas.
	tech_label.add_theme_font_size_override("font_size", 17)
	tech_label.add_theme_constant_override("line_spacing", -7)
	box.add_child(tech_label)
	column.set_meta("kit_button", kit_btn)
	column.set_meta("action_labels", [tech_label])
	return column


func _set_action_disabled(column: Control, disabled: bool) -> void:
	(column.get_meta("kit_button") as TextureButton).disabled = disabled
	for label_node in column.get_meta("action_labels", []):
		(label_node as Label).modulate.a = 0.45 if disabled else 1.0


## Botao de acao com texto dinamico (itens: nome/estoque mudam, sem
## placa do kit equivalente) na mesma altura da coluna do kit.
func _dynamic_action_button(title_text: String, tech_text: String,
		desc: String, color: Color) -> Button:
	var button: Button = UiKit.big_button("", color, 22, UiKit.BTN_ACTION_H)
	button.custom_minimum_size = Vector2(0, UiKit.BTN_ACTION_H)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = UiKit.BTN_PAD_X
	box.offset_right = -UiKit.BTN_PAD_X
	box.offset_top = 4
	box.offset_bottom = -4
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title_label: Label = UiKit.label(title_text, 15,
		Color(1, 1, 1, 0.95), 4, true)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title_label)
	var tech_label: Label = UiKit.label(tech_text, 15, Color.WHITE, 4, false)
	tech_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tech_label.clip_text = true
	box.add_child(tech_label)
	var desc_label: Label = UiKit.label(desc, 13, Color(1, 1, 1, 0.94), 4)
	desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(desc_label)
	button.add_child(box)
	return button


func _build_item_buttons(shown: Dictionary) -> void:
	for item_id in GameData.ITEM_ORDER:
		var item: Dictionary = GameData.ITEMS[item_id]
		var stock: int = int(battle.items.get(String(item_id), 0))
		var check: Dictionary = battle.can_use_item(String(shown["uid"]), String(item_id))
		var desc: String = String(item["description"])
		if stock <= 0:
			desc = "Acabou nesta batalha"
		elif not bool(check["ok"]):
			desc = "Ninguém caído agora" if String(check["error"]) == "ninguem_caido" \
				else "Equipe com HP cheio"
		var button: Button = _dynamic_action_button("%s %s  x%d" % [
			String(item["icon"]), String(item["name"]).to_upper(), stock],
			"Usar (gasta o turno)", desc, Color.html("#2e9e5b"))
		button.disabled = not bool(check["ok"])
		var picked: String = String(item_id)
		button.pressed.connect(func() -> void: _on_player_item(picked))
		_actions_box.add_child(button)
	var back: Control = _action_button("botao-batalha-voltar",
		"Ações de batalha", "", false)
	(back.get_meta("kit_button") as TextureButton).pressed.connect(
		func() -> void:
			_items_open = false
			_refresh_battle())
	_actions_box.add_child(back)


func _show_finish_overlay() -> void:
	var view: Vector2 = get_viewport_rect().size
	var won: bool = String(battle.winner) == "player"
	_finish_overlay = ColorRect.new()
	(_finish_overlay as ColorRect).color = Color(0.02, 0.02, 0.08, 0.55)
	_finish_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_battle_root.add_child(_finish_overlay)
	var panel: PanelContainer = UiKit.panel(Color(0.06, 0.07, 0.17, 0.97),
		UiKit.GOLD if won else Color.html("#ff4a4a"), 3, 24)
	_finish_overlay.add_child(_place(panel, view.x * 0.5 - 380, view.y * 0.13, 760, 430))
	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var result: Label = UiKit.label("★ VITÓRIA! ★" if won else "DERROTA", 56,
		UiKit.GOLD if won else Color.html("#ff8a8a"), 10, true)
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(result)
	var detail_text: String
	if won:
		detail_text = "+◆ %d cristais!" % int(_last_rewards.get("crystals", 0))
		if int(_last_rewards.get("first_bonus", 0)) > 0:
			detail_text += "  (inclui bônus de 1ª vez +%d)" % int(_last_rewards["first_bonus"])
		if int(_last_rewards.get("objective_xp", 0)) > 0:
			detail_text += "\nObjetivo de 1ª vez: +%d XP para a equipe" % int(_last_rewards["objective_xp"])
		if int(_last_rewards.get("milestone_bonus", 0)) > 0:
			detail_text += "\n▲ MARCO DO ANDAR %d: bônus ◆ +%d (uma vez só!)" % [
				int(_last_rewards.get("tower_floor", 0)),
				int(_last_rewards["milestone_bonus"])]
		if int(_last_rewards.get("fragments_per_hero", 0)) > 0:
			detail_text += "\nFragmentos: +%d p/ cada herói da equipe" % 				int(_last_rewards["fragments_per_hero"])
		if String(_last_rewards.get("unlocked", "")) != "":
			detail_text += "\nLiberou: " + String(_last_rewards["unlocked"])
	else:
		detail_text = "A arena continua aí. Dica: use itens, defenda antes do ultimate inimigo e invoque heróis novos."
	var xp_lines: Array = _last_rewards.get("xp_lines", [])
	if not xp_lines.is_empty():
		detail_text += "\n" + "\n".join(xp_lines)
	var detail: Label = UiKit.label(detail_text, 20, Color.WHITE, 4)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(detail)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(buttons)
	var mode: String = String(battle_context.get("mode", "quick"))
	if won and mode == "chapter":
		var next_id: String = GameData.next_node_id(String(battle_context["node_id"]))
		if next_id != "":
			var next_btn: TextureButton = UiKit.kit_button("botao-proxima-fase", 58)
			next_btn.pressed.connect(func() -> void:
				chapter_tab = clampi(GameData.all_node_ids().find(next_id) / 4, 0, 2)
				chapter_selected_node = next_id
				_start_chapter_battle(next_id))
			buttons.add_child(next_btn)
	if won and mode == "tower":
		var next_btn2: TextureButton = UiKit.kit_button("botao-proximo-andar", 58)
		next_btn2.pressed.connect(func() -> void: _start_tower_battle())
		buttons.add_child(next_btn2)
	var again: TextureButton = UiKit.kit_button("botao-lutar-de-novo", 58)
	var ctx: Dictionary = battle_context.duplicate(true)
	again.pressed.connect(func() -> void: show_battle(ctx))
	buttons.add_child(again)
	var back: TextureButton = UiKit.kit_button("botao-voltar-arena", 58)
	back.pressed.connect(show_hub)
	buttons.add_child(back)


func _log_events(events: Array) -> void:
	for event in events:
		match String(event.get("type", "")):
			"damage":
				var mult_log: float = float(event.get("element_mult", 1.0))
				battle_log.append("%s usou %s em %s: %d de dano%s%s%s" % [
					String(event["actor_name"]), String(event["technique"]),
					String(event["target_name"]), int(event["amount"]),
					" CRÍTICO!" if bool(event["crit"]) else "",
					" VANTAGEM x2!" if mult_log > 1.0 else (
						" (desvantagem x0,5)" if mult_log < 1.0 else ""),
					" (escudo absorveu %d)" % int(event.get("absorbed", 0))
						if int(event.get("absorbed", 0)) > 0 else ""])
			"status_applied":
				var status_name: String = String(
					GameData.STATUS_DEFS[String(event["status"])]["name"])
				if String(event["status"]) == "escudo":
					battle_log.append("%s levantou Escudo (+%d)!" % [
						String(event["target_name"]), int(event.get("amount", 0))])
				else:
					battle_log.append("%s aplicou %s em %s!" % [
						String(event["actor_name"]), status_name,
						String(event["target_name"])])
			"status_tick":
				battle_log.append("%s sofreu %d de %s." % [
					String(event["target_name"]), int(event["amount"]),
					String(GameData.STATUS_DEFS[String(event["status"])]["name"]).to_lower()])
			"stunned":
				battle_log.append("%s está atordoado e perdeu o turno!" % String(event["target_name"]))
			"status_resisted":
				battle_log.append("%s resistiu ao atordoamento!" % String(event["target_name"]))
			"status_expired":
				battle_log.append("O escudo de %s acabou." % String(event["target_name"]))
			"defend":
				battle_log.append("%s defendeu (+energia, dano pela metade)." % String(event["actor_name"]))
			"defeated":
				battle_log.append("%s caiu!" % String(event["target_name"]))
			"combo_milestone":
				battle_log.append("BREAK! Combo x%d do %s: +10 de energia pra equipe!" % [
					int(event["count"]),
					"seu time" if String(event["team"]) == "player" else "time inimigo"])
			"combo_broken":
				battle_log.append("O combo x%d do %s QUEBROU!" % [
					int(event["lost"]),
					"seu time" if String(event["team"]) == "player" else "time inimigo"])
			"advantage":
				battle_log.append("VANTAGEM! %s acertou a fraqueza: +%d de energia!" % [
					String(event["actor_name"]), int(event["energy_gain"])])
			"duo":
				battle_log.append("TÉCNICA EM DUPLA! %s + %s em %s: %d de dano!" % [
					String(event["actor_name"]), String(event["partner_name"]),
					String(event["target_name"]), int(event["amount"])])
			"boss_phase":
				battle_log.append("%s entrou na FASE 2: ATK maior e energia cheia!" % String(event["target_name"]))
			"heal":
				battle_log.append("%s usou %s em %s: +%d HP" % [
					String(event["actor_name"]), String(event["technique"]),
					String(event["target_name"]), int(event["amount"])])
			"energy":
				battle_log.append("%s usou %s: +%d energia" % [
					String(event["actor_name"]), String(event["technique"]), int(event["amount"])])
			"revive":
				battle_log.append("%s levantou %s de volta!" % [
					String(event["actor_name"]), String(event["target_name"])])


## Retorna true se a acao foi aceita. Segunda ativacao durante a
## ultimate cinematografica e recusada (trava de reentrada, v1.6).
func _on_player_action(kind: String) -> bool:
	if battle == null or battle_busy or _ult_active or battle.is_finished():
		return false
	var current: Dictionary = battle.current()
	if current.is_empty() or String(current["team"]) != "player":
		return false
	_ensure_target()
	var check: Dictionary = battle.can_use(String(current["uid"]), kind)
	if not bool(check["ok"]):
		battle_log.append("Energia insuficiente para essa técnica."
			if String(check["error"]) == "energia_insuficiente"
			else "Não deu para fazer isso agora.")
		_play_sound("error", -6.0)
		_refresh_battle()
		return false
	if (kind == "basic" and _tutorial_step == 1) \
			or (kind == "special" and _tutorial_step == 2) \
			or (kind in ["ultimate", "defend"] and _tutorial_step == 3):
		_tutorial_step += 1
		_refresh_tutorial()
	battle_busy = true
	_acting_uid = String(current["uid"])
	_refresh_battle()
	_run_player_action(String(current["uid"]), kind, selected_target_uid,
		battle_generation)
	return true


## Parte async da acao do jogador (a validacao/trava e sincrona acima,
## p/ botao e teste saberem na hora se a acao foi aceita).
func _run_player_action(actor_uid: String, kind: String,
		target_uid: String, generation: int) -> void:
	var result: Dictionary = await _execute_action(
		actor_uid, kind, target_uid, generation)
	if battle == null or generation != battle_generation:
		return # fugiu/trocou de tela no meio: nada de turno fantasma
	battle_busy = false
	_acting_uid = ""
	if not bool(result.get("ok", false)):
		_refresh_battle()
		return
	_after_action()


## Executa uma acao (jogador ou inimigo). Basic/special/defend resolvem
## e animam como sempre; ULTIMATE vira cinematografica: o nucleo so
## aplica o dano no frame de impacto (ver _play_ultimate_cinematic).
func _execute_action(actor_uid: String, kind: String, target_uid: String,
		generation: int) -> Dictionary:
	if kind == "ultimate":
		return await _play_ultimate_cinematic(actor_uid, target_uid, generation)
	var result: Dictionary = battle.apply_action(actor_uid, kind, target_uid)
	if bool(result["ok"]):
		_log_events(result["events"])
		_refresh_battle()
		await _play_events_fx(result["events"], kind, generation)
	return result


## Espera da cinematografica: toque comprime (4x) sem mudar a ordem.
func _wait_ult(seconds: float, generation: int) -> bool:
	var total: float = seconds / _battle_speed()
	var elapsed: float = 0.0
	while elapsed < total:
		var step: float = minf(0.04, total - elapsed)
		await get_tree().create_timer(step).timeout
		if battle == null or generation != battle_generation:
			return false
		elapsed += step * (4.0 if _ult_skip else 1.0)
	return battle != null and generation == battle_generation


## ULTIMATE CINEMATOGRAFICA COMPLETA (v1.6, pedido do Felipe):
## activation interrompe a UI (letterbox + HUD some) -> cut-in close-up
## do sprite MUGEN com nome da habilidade -> camera zoom no atacante e
## pan pro alvo -> carga/assinatura exclusiva do personagem (VFX pixel)
## -> DANO APLICADO SO NO FRAME DE IMPACTO (apply_action aqui) ->
## flash/hit-stop/explosao -> finisher -> retorno suave a batalha.
## Trava de reentrada: _ult_active recusa segunda sequencia simultanea.
## Duracao ~2,5s a 1x, pulavel com toque (comprime, nao quebra sync).
## Vale p/ heroi e inimigo/chefao. Mecanica intacta: mesmo apply_action.
func _play_ultimate_cinematic(actor_uid: String, target_uid: String,
		generation: int) -> Dictionary:
	if _ult_active:
		return {"ok": false, "error": "ultimate_em_andamento", "events": []}
	var actor: Dictionary = battle.get_combatant(actor_uid)
	var actor_node: Control = card_nodes.get(actor_uid)
	if actor.is_empty() or actor_node == null or not is_instance_valid(actor_node):
		return {"ok": false, "error": "ator_invalido", "events": []}
	var check: Dictionary = battle.can_use(actor_uid, "ultimate")
	if not bool(check["ok"]):
		return {"ok": false, "error": String(check["error"]), "events": []}
	var hero_id: String = String(actor["hero_id"])
	var direction: float = 1.0 if String(actor["team"]) == "player" else -1.0
	var color: Color = HeroSprites.energy_color(hero_id)
	var element: String = GameData.element_of(hero_id)
	var ability: Dictionary = GameData.ability_for_kind(hero_id, "ultimate")
	var is_area: bool = String(ability.get("target", "")) == "all_enemies"
	var sig_mode: String = VfxScript.signature_mode(hero_id, "ultimate")
	var ranged: bool = sig_mode == "ranged"
	# Alvos previstos (antes do dano): area = inimigos vivos do atacante.
	var foe_team: String = "enemy" if String(actor["team"]) == "player" else "player"
	var target_nodes: Array = []
	if is_area:
		for c in battle.combatants:
			if String(c["team"]) == foe_team and bool(c["alive"]):
				var node: Control = card_nodes.get(String(c["uid"]))
				if node != null and is_instance_valid(node):
					target_nodes.append(node)
	else:
		var node2: Control = card_nodes.get(target_uid)
		if node2 != null and is_instance_valid(node2):
			target_nodes.append(node2)
	if target_nodes.is_empty():
		return {"ok": false, "error": "sem_alvo", "events": []}
	_ult_active = true
	_ult_skip = false
	_ult_impact_done = false
	_ult_actor_uid = actor_uid
	# --- Activation: UI normal interrompida. SEM zoom durante o
	# cut-in (v1.7, divida do Silva): o zoom 1.16 no atacante cortava
	# o inimigo da borda oposta fora da tela. Camera fecha so depois.
	_set_cinematic_ui(true, 0.26 / _battle_speed())
	actor_node.set_body_visible(false) # sem duplicar no splash
	_play_hero_skill(hero_id, "ultimate") # identidade + duck na musica
	_play_sound("charge", -6.0)
	vfx.aura_burst(actor_node.feet_global(), color, 36)
	vfx.ring(actor_node.feet_global(), color, 120.0, 7.0, 0.5)
	# --- Cut-in close-up/splash com nome da habilidade.
	if actor_node.is_shadow():
		vfx.show_cutin_shadow(GameData.get_hero(hero_id), actor_node.is_flipped(),
			GameData.technique_name(hero_id, "ultimate"), color,
			0.92 / _battle_speed())
	else:
		vfx.show_cutin(actor_node.sprite_frames(), actor_node.axis(),
			actor_node.sprite_scale(), actor_node.is_flipped(),
			String(actor.get("name", "")),
			GameData.technique_name(hero_id, "ultimate"), color,
			0.92 / _battle_speed())
	while vfx.cutin_active():
		if _ult_skip:
			vfx.skip_cutin()
			break
		if not await _wait_ult(0.05, generation):
			return await _abort_ultimate(actor_node, generation)
	actor_node.set_body_visible(true)
	_camera_frame(actor_node.center_global(), 1.10, 0.30 / _battle_speed())
	# --- Preparacao/carga exclusiva (assinatura do personagem).
	actor_node.anticipation(true, 0.15 / _battle_speed())
	vfx.aura_burst(actor_node.feet_global(), color, 32)
	vfx.shockwave(actor_node.feet_global(), color, 130.0, 6.0, 0.45)
	var charge_wait: float = 0.42 if ranged else 0.26
	if ranged:
		vfx.charge_signature(hero_id, "ultimate",
			actor_node.center_global() + Vector2(direction * 54.0, -16.0),
			direction, charge_wait / _battle_speed())
	# Camera panoramica: do atacante para o alvo/grupo.
	var focus: Vector2 = Vector2.ZERO
	for node3 in target_nodes:
		focus += node3.center_global()
	focus /= float(target_nodes.size())
	_camera_frame(focus, 1.08, (charge_wait + 0.30) / _battle_speed())
	if not await _wait_ult(charge_wait, generation):
		return await _abort_ultimate(actor_node, generation)
	# --- Avanco corpo a corpo (melee) ou plantado disparando (ranged).
	var dash_duration: float = 0.05 if ranged else 0.26
	if not ranged:
		if is_area:
			var center_feet: Vector2 = Vector2.ZERO
			for node4 in target_nodes:
				center_feet += node4.hero_home_feet_global()
			center_feet /= float(target_nodes.size())
			actor_node.approach_to_point(Vector2(
				center_feet.x - direction * 235.0, center_feet.y + 26.0),
				dash_duration / _battle_speed())
		else:
			actor_node.approach_to(target_nodes[0].hero_home_feet_global(),
				132.0, dash_duration / _battle_speed())
		if not await _dash_trail(actor_node, color, element, dash_duration,
				generation):
			return await _abort_ultimate(actor_node, generation)
	# --- Animacao exclusiva do personagem + assinatura disparada.
	var raw_duration: float = HeroSprites.animation_duration(
		HeroSprites.base_for(hero_id), "ultimate")
	var speed_scale: float = clampf(raw_duration / 1.05, 0.85, 2.4) \
		if raw_duration > 0.0 else 1.0
	var anim_duration: float = actor_node.play_anim("ultimate",
		speed_scale * _battle_speed())
	actor_node.anticipation(false, 0.12 / _battle_speed())
	var target_centers: Array = []
	for node5 in target_nodes:
		target_centers.append(node5.center_global())
	var hands_pos: Vector2 = actor_node.center_global() \
		+ Vector2(direction * 54.0, -16.0)
	if not await _wait_ult(clampf(anim_duration * 0.42, 0.16, 0.45),
			generation):
		return await _abort_ultimate(actor_node, generation)
	vfx.unleash_signature(hero_id, "ultimate", hands_pos, target_centers,
		direction)
	vfx.shake(9.0)
	vfx.flash(color, 0.20, true)
	if not await _wait_ult(0.30 if ranged else 0.20, generation):
		return await _abort_ultimate(actor_node, generation)
	# === FRAME DE IMPACTO: so agora o nucleo aplica o dano real. ===
	var result: Dictionary = battle.apply_action(actor_uid, "ultimate",
		target_uid)
	_ult_impact_done = true
	if not bool(result["ok"]):
		_set_cinematic_ui(false, 0.2)
		_camera_reset(0.25)
		_ult_active = false
		_ult_actor_uid = ""
		return result
	_log_events(result["events"])
	_refresh_battle()
	# Impacto + finisher + retorno (combo/defeats/status inclusos).
	await _play_events_fx(result["events"], "ultimate", generation, true)
	# --- Retorno suave: camera abre, letterbox sai, HUD volta.
	_camera_reset(0.34 / _battle_speed())
	_set_cinematic_ui(false, 0.30 / _battle_speed())
	if is_instance_valid(actor_node) and bool(actor.get("alive", true)):
		actor_node.play_anim("idle")
	_ult_active = false
	_ult_skip = false
	_ult_actor_uid = ""
	return result


## Cancelamento (fugiu/trocou de tela) no meio da cinematografica:
## dano NAO foi aplicado ainda, UI/camera voltam, turno nao avanca.
func _abort_ultimate(actor_node: Variant, generation: int) -> Dictionary:
	vfx.skip_cutin()
	Engine.time_scale = 1.0
	_camera_reset(0.12)
	_set_cinematic_ui(false, 0.12)
	if actor_node != null and is_instance_valid(actor_node):
		actor_node.set_body_visible(true)
		actor_node.snap_home()
	_ult_active = false
	_ult_skip = false
	_ult_actor_uid = ""
	return {"ok": false, "error": "cancelada", "events": []}


func _on_player_item(item_id: String) -> void:
	if battle == null or battle_busy or battle.is_finished():
		return
	var current: Dictionary = battle.current()
	if current.is_empty() or String(current["team"]) != "player":
		return
	var result: Dictionary = battle.apply_item(String(current["uid"]), item_id)
	if not bool(result["ok"]):
		battle_log.append("Não deu para usar o item agora.")
		_refresh_battle()
		return
	_items_open = false
	if _tutorial_step == 5:
		_tutorial_finish()
	_log_events(result["events"])
	battle_busy = true
	_acting_uid = String(current["uid"])
	_refresh_battle()
	var generation: int = battle_generation
	await _play_item_fx(result["events"], generation)
	if battle == null or generation != battle_generation:
		return
	battle_busy = false
	_acting_uid = ""
	_after_action()


func _play_item_fx(events: Array, generation: int) -> void:
	for event in events:
		var target_node: Control = card_nodes.get(String(event.get("target_uid", "")))
		if target_node == null or not is_instance_valid(target_node):
			continue
		match String(event.get("type", "")):
			"heal":
				vfx.heal_fx(target_node.center_global(), int(event["amount"]))
				_play_sound("heal", -4.0)
			"energy":
				vfx.aura_burst(target_node.feet_global(), Color.html("#3fa7ff"), 26)
				vfx.ring(target_node.feet_global(), Color.html("#3fa7ff"), 90.0, 5.0, 0.4)
				_play_sound("buff", -6.0)
			"revive":
				vfx.revive_fx(target_node.feet_global())
				target_node.play_anim("idle")
				_play_sound("reward", -6.0)
	if not await _wait_fx(0.65, generation):
		return
	_refresh_battle()
	await _play_status_events(events, generation)


func _after_action() -> void:
	if battle == null:
		return
	if battle.is_finished():
		_finish_battle()
		_refresh_battle()
		return
	_refresh_battle()
	_run_enemy_turns()


func _run_enemy_turns() -> void:
	if battle_busy:
		return
	battle_busy = true
	var generation: int = battle_generation
	while battle != null and not battle.is_finished() and generation == battle_generation:
		var current: Dictionary = battle.current()
		if current.is_empty() or String(current["team"]) != "enemy":
			break
		_refresh_battle()
		await get_tree().create_timer(0.55 / _battle_speed()).timeout
		if battle == null or generation != battle_generation or battle.is_finished():
			break
		current = battle.current()
		if current.is_empty() or String(current["team"]) != "enemy":
			break
		var choice: Dictionary = battle.choose_ai_action(String(current["uid"]))
		_acting_uid = String(current["uid"])
		_refresh_battle()
		# Ultimate inimiga/chefao usa a mesma cinematografica (v1.6).
		var result: Dictionary = await _execute_action(
			String(current["uid"]), String(choice["kind"]),
			String(choice["target_uid"]), generation)
		if bool(result.get("ok", false)):
			_acting_uid = ""
			if battle == null or generation != battle_generation:
				break
		if battle.is_finished():
			_finish_battle()
		_refresh_battle()
	battle_busy = false
	if battle != null and generation == battle_generation and not battle.is_finished():
		_refresh_battle()


func _wait_fx(seconds: float, generation: int) -> bool:
	await get_tree().create_timer(seconds / _battle_speed()).timeout
	return battle != null and generation == battle_generation


## FX dos eventos de status (aplicado, tick de inicio de turno, atordoado,
## resistido, escudo expirado) com som proprio por status.
func _play_status_events(events: Array, generation: int) -> void:
	var played: bool = false
	for event in events:
		var event_type: String = String(event.get("type", ""))
		if event_type not in ["status_applied", "status_tick", "stunned",
				"status_resisted", "status_expired"]:
			continue
		var target_node: Control = card_nodes.get(String(event.get("target_uid", "")))
		if target_node == null or not is_instance_valid(target_node):
			continue
		played = true
		match event_type:
			"status_applied":
				vfx.status_fx(target_node.center_global(), String(event["status"]),
					int(event.get("amount", 0)))
				_play_sound({"queimadura": "burn", "veneno": "poison",
					"atordoamento": "stun", "escudo": "shield"}.get(
						String(event["status"]), "debuff"), -4.0)
				_play_sound("buff" if String(event["status"]) == "escudo" else "debuff", -10.0)
			"status_tick":
				vfx.status_fx(target_node.center_global(), String(event["status"]),
					int(event.get("amount", 0)))
				_play_sound("burn" if String(event["status"]) == "queimadura"
					else "poison", -6.0)
				target_node.flash_hit(0.0)
			"stunned":
				vfx.status_fx(target_node.center_global(), "atordoamento")
				_play_sound("stun", -4.0)
			"status_resisted":
				vfx.float_text(target_node.center_global() + Vector2(0, -40),
					"RESISTIU!", Color.html("#ffd23f"), 27)
			"status_expired":
				vfx.float_text(target_node.center_global() + Vector2(0, -40),
					"ESCUDO ACABOU", Color.html("#8ad8ff"), 23)
	if played:
		await _wait_fx(0.55, generation)
		_refresh_battle()


## Camera cinematografica (v1.6): zoom/pan so na camada da arena + VFX
## (HUD nunca escala nem corta -- queixa da v1.1). Pivo fixo no centro
## da tela; enquadrar um foco = escala + deslocamento compensado, entao
## o pan entre atacante e alvo e suave sem salto de pivo. Posicoes de
## VFX sao coordenadas da arena (ver combatant_view), alinhadas sempre.
var _cam_zoom: float = 1.0
var _cam_pos: Vector2 = Vector2.ZERO


func _apply_camera(zoom: float, pos: Vector2) -> void:
	_cam_zoom = zoom
	_cam_pos = pos
	var center: Vector2 = get_viewport_rect().size * 0.5
	if _arena_layer != null and is_instance_valid(_arena_layer):
		_arena_layer.pivot_offset = center
		_arena_layer.scale = Vector2.ONE * zoom
		_arena_layer.position = pos
	if vfx != null:
		vfx.pivot_offset = center
		vfx.scale = Vector2.ONE * zoom
		vfx.position = pos
		vfx.set_camera_counter(zoom, pos, center)


func _camera_frame(focus: Vector2, zoom: float, duration: float) -> void:
	if _arena_layer == null or not is_instance_valid(_arena_layer):
		return
	var view: Vector2 = get_viewport_rect().size
	var center: Vector2 = view * 0.5
	# Zoom/foco limitados (v1.7): ninguem da formacao sai do quadro
	# no impacto -- foco perto das bordas cortava o combatente oposto.
	zoom = minf(zoom, 1.04)
	focus = Vector2(clampf(focus.x, view.x * 0.48, view.x * 0.52),
		clampf(focus.y, view.y * 0.40, view.y * 0.60))
	# Foco cai no centro da tela: pos = -(foco-centro)*zoom.
	var target_pos: Vector2 = -(focus - center) * zoom
	var from_zoom: float = _cam_zoom
	var from_pos: Vector2 = _cam_pos
	if _camera_tween != null and _camera_tween.is_valid():
		_camera_tween.kill()
	_camera_tween = create_tween()
	_camera_tween.tween_method(func(t: float) -> void:
		_apply_camera(lerpf(from_zoom, zoom, t), from_pos.lerp(target_pos, t)),
		0.0, 1.0, maxf(duration, 0.01)) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


func _camera_zoom(focus: Vector2, zoom: float, duration: float) -> void:
	_camera_frame(focus, zoom, duration)


func _camera_reset(duration: float = 0.30) -> void:
	if _arena_layer == null or not is_instance_valid(_arena_layer):
		_apply_camera(1.0, Vector2.ZERO)
		return
	_camera_frame(get_viewport_rect().size * 0.5, 1.0, duration)


## Letterbox cinematografico + HUD recua: a ultimate INTERROMPE a UI
## normal (barras pretas entram, botoes somem) e devolve no fim.
func _set_cinematic_ui(on: bool, duration: float = 0.28) -> void:
	var view: Vector2 = get_viewport_rect().size
	if on and (_letterbox == null or not is_instance_valid(_letterbox)):
		_letterbox = Control.new()
		_letterbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_letterbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_battle_root.add_child(_letterbox)
		for edge in ["top", "bottom"]:
			var bar: ColorRect = ColorRect.new()
			bar.color = Color(0, 0, 0, 0.92)
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bar.set_meta("edge", edge)
			_letterbox.add_child(bar)
	if _letterbox != null and is_instance_valid(_letterbox):
		var bar_h: float = 62.0 if on else 0.0
		for bar in _letterbox.get_children():
			var is_top: bool = String(bar.get_meta("edge")) == "top"
			bar.size = Vector2(view.x, bar.size.y)
			bar.position = Vector2(0, 0 if is_top else view.y - bar.size.y)
			var tw: Tween = create_tween()
			tw.tween_property(bar, "size:y", bar_h, duration) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			if not is_top:
				tw.parallel().tween_property(bar, "position:y",
					view.y - bar_h, duration) \
					.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# HUD normal inteiro some (reauditoria v1.6): barra superior,
	# legenda de elementos, dica de mira, chefao, combo, tutorial,
	# registro, acoes, botao de tela cheia E as placas dos
	# combatentes. Antes so 3 paineis esmaeciam e o resto ficava
	# visivel/sobreposto no cut-in e no impacto. A visibilidade
	# anterior de cada no e restaurada no fim (combo/chefao/tutorial
	# nao sao forcados a aparecer).
	if on:
		_cinematic_hidden.clear()
		for hud in _battle_hud:
			if hud != null and is_instance_valid(hud):
				_cinematic_hidden[hud] = (hud as Control).visible
				(hud as Control).visible = false
		if _fs_button != null and is_instance_valid(_fs_button):
			_cinematic_hidden[_fs_button] = _fs_button.visible
			_fs_button.visible = false
		for node in card_nodes.values():
			if node != null and is_instance_valid(node) \
					and node.has_method("set_plate_visible"):
				node.set_plate_visible(false)
	else:
		for hud in _cinematic_hidden.keys():
			if hud != null and is_instance_valid(hud):
				(hud as Control).visible = bool(_cinematic_hidden[hud])
				(hud as Control).modulate.a = 1.0
		_cinematic_hidden.clear()
		for node in card_nodes.values():
			if node != null and is_instance_valid(node) \
					and node.has_method("set_plate_visible"):
				node.set_plate_visible(true)


## Dash com motion trail: enquanto o corpo se move, solta afterimages do
## frame atual + rastro de energia. Retorna false se a batalha foi
## cancelada (fugir/nova batalha) no meio do caminho.
func _dash_trail(actor_node: Control, color: Color, element: String,
		duration: float, generation: int) -> bool:
	var steps: int = maxi(2, int(duration / 0.045))
	var last_feet: Vector2 = actor_node.feet_global()
	for i in steps:
		if not await _wait_fx(duration / float(steps), generation):
			return false
		if not is_instance_valid(actor_node):
			return false
		vfx.afterimage(actor_node.current_frame_texture(),
			actor_node.axis_global(), actor_node.sprite_scale(),
			actor_node.is_flipped(), color, actor_node.axis())
		var feet_now: Vector2 = actor_node.feet_global()
		vfx.energy_trail(last_feet + Vector2(0, -70), feet_now + Vector2(0, -70),
			color, element, 5)
		last_feet = feet_now
	return true


## Coreografia visual de uma acao ja resolvida pelo nucleo (v1.1).
## Fluxo corpo a corpo obrigatorio: registra a posicao original ->
## preparacao -> avanca ate perto do alvo (sem sobrepor) -> animacao de
## ataque aprovada -> VFX sincronizado no impacto -> dano do inimigo ->
## retorno suave -> so entao a proxima acao e liberada (battle_busy).
## Area: avanca ate a frente do grupo e o VFX acerta cada alvo em
## sequencia. Cancelamento (fugir/trocar de tela) aborta sem travar turno.
## cinematic_impact=true: a ultimate cinematografica ja fez cut-in/
## carga/dash/animacao/assinatura e aplicou o dano no frame de impacto;
## aqui so entra impacto + aftermath (combo/derrota/retorno/status).
func _play_events_fx(events: Array, kind: String, generation: int,
		cinematic_impact: bool = false) -> void:
	if events.is_empty():
		return
	var actor_uid: String = String(events[0].get("actor_uid", ""))
	var actor_node: Control = card_nodes.get(actor_uid)
	if actor_node == null or not is_instance_valid(actor_node):
		return
	var actor: Dictionary = battle.get_combatant(actor_uid)
	var hero_id: String = String(actor.get("hero_id", ""))
	var direction: float = 1.0 if String(actor.get("team", "player")) == "player" else -1.0
	var color: Color = HeroSprites.energy_color(hero_id)
	var element: String = GameData.element_of(hero_id)
	if kind == "defend":
		actor_node.anticipation(true, 0.16 / _battle_speed())
		vfx.aura_burst(actor_node.feet_global(), Color.html("#7fd4ff"), 22)
		vfx.ring(actor_node.feet_global(), Color.html("#7fd4ff"), 95.0, 6.0, 0.45)
		vfx.shockwave(actor_node.feet_global(), Color.html("#7fd4ff"), 110.0, 6.0, 0.4)
		_play_sound("defend")
		await _wait_fx(0.45, generation)
		await _play_status_events(events, generation)
		return
	var damage_events: Array = []
	var defeated_uids: Array = []
	var phase_events: Array = []
	for event in events:
		match String(event.get("type", "")):
			"damage":
				damage_events.append(event)
			"defeated":
				defeated_uids.append(String(event["target_uid"]))
			"combo_milestone":
				battle_log.append("BREAK! Combo x%d do %s: +10 de energia pra equipe!" % [
					int(event["count"]),
					"seu time" if String(event["team"]) == "player" else "time inimigo"])
			"combo_broken":
				battle_log.append("O combo x%d do %s QUEBROU!" % [
					int(event["lost"]),
					"seu time" if String(event["team"]) == "player" else "time inimigo"])
			"boss_phase":
				phase_events.append(event)
	if damage_events.is_empty():
		await _play_status_events(events, generation)
		return
	var power: int = 1 if kind == "basic" else (2 if kind == "special" else 3)
	var anim_name: String = "attack" if kind == "basic" else kind
	var ability: Dictionary = GameData.ability_for_kind(hero_id, kind)
	var is_area: bool = String(ability.get("target", "")) == "all_enemies" \
		or damage_events.size() > 1
	# Posicao original registrada (a placa nunca sai da formacao).
	var home_feet: Vector2 = actor_node.hero_home_feet_global()
	# Assinatura tematica (v1.2): feixe/esfera/chuva planta e dispara;
	# soco/espada avanca corpo a corpo como na v1.1 aprovada.
	var sig_mode: String = VfxScript.signature_mode(hero_id, kind)
	var ranged: bool = sig_mode == "ranged" and power >= 2
	if not cinematic_impact:
		# --- Ultimate: cut-in curto (arte aprovada) + camera aproximando.
		if kind == "ultimate":
			_play_sound("charge", -8.0)
			actor_node.set_body_visible(false) # sem duplicar (v1.7)
			if actor_node.is_shadow():
				vfx.show_cutin_shadow(GameData.get_hero(hero_id), actor_node.is_flipped(),
					GameData.technique_name(hero_id, "ultimate"), color, 1.05 / _battle_speed())
			else:
				vfx.show_cutin(actor_node.sprite_frames(), actor_node.axis(),
					actor_node.sprite_scale(), actor_node.is_flipped(),
					String(actor.get("name", "")), GameData.technique_name(hero_id, "ultimate"),
					color, 1.05 / _battle_speed())
			while vfx.cutin_active():
				if not await _wait_fx(0.05, generation):
					vfx.skip_cutin()
					actor_node.set_body_visible(true)
					_camera_reset(0.1)
					return
			actor_node.set_body_visible(true)
		elif kind == "special":
			_play_hero_skill(hero_id, "special")
		# --- Preparacao: agacha, aura sobe, anel nos pes.
		actor_node.anticipation(true, 0.15 / _battle_speed())
		if power >= 2:
			vfx.aura_burst(actor_node.feet_global(), color, 32 if power == 3 else 22)
			vfx.ring(actor_node.feet_global(), color, 110.0, 6.0, 0.45)
			vfx.shockwave(actor_node.feet_global(), color, 120.0, 6.0, 0.4)
		else:
			vfx.aura_burst(actor_node.feet_global(), color, 10)
		var prep_wait: float = 0.16 if power == 1 else 0.24
		if ranged:
			# Carga visivel nas maos (esfera azul do Gokun e equivalentes).
			prep_wait = 0.52 if power == 3 else 0.36
			vfx.charge_signature(hero_id, kind,
				actor_node.center_global() + Vector2(direction * 54.0, -16.0),
				direction, prep_wait / _battle_speed())
		if not await _wait_fx(prep_wait, generation):
			_camera_reset(0.1)
			return
		if not is_instance_valid(actor_node):
			return
		# --- Avanco ate perto do alvo (ou a frente do grupo, se area).
		var primary_node: Control = card_nodes.get(
			String(damage_events[0]["target_uid"]))
		var dash_duration: float = 0.24 if power == 1 else 0.28
		if ranged:
			dash_duration = 0.05 # plantado: so a camera aproxima
		elif is_area:
			var center_feet: Vector2 = Vector2.ZERO
			var counted: int = 0
			for event in damage_events:
				var node: Control = card_nodes.get(String(event["target_uid"]))
				if node != null and is_instance_valid(node):
					center_feet += node.hero_home_feet_global()
					counted += 1
			if counted > 0:
				center_feet /= float(counted)
				var stand: Vector2 = Vector2(
					center_feet.x - direction * 235.0, center_feet.y + 26.0)
				actor_node.approach_to_point(stand, dash_duration / _battle_speed())
		elif primary_node != null and is_instance_valid(primary_node):
			var gap: float = 118.0 if power == 1 else (150.0 if power == 2 else 132.0)
			actor_node.approach_to(primary_node.hero_home_feet_global(), gap,
				dash_duration / _battle_speed())
		# Sem zoom de camera escalando a tela: cortava o HUD nas bordas
		# (queixa do Felipe na v1.1). Impacto vem de flash/hit-stop/shake.
		if not await _dash_trail(actor_node, color, element, dash_duration, generation):
			_camera_reset(0.1)
			return
		# --- Animacao de ataque aprovada; impacto sincronizado no meio dela.
		var raw_duration: float = HeroSprites.animation_duration(
			HeroSprites.base_for(hero_id), anim_name)
		var target_duration: float = 0.5 if power == 1 else (0.8 if power == 2 else 1.05)
		var speed_scale: float = clampf(raw_duration / target_duration, 0.85, 2.4) \
			if raw_duration > 0.0 else 1.0
		var anim_duration: float = actor_node.play_anim(anim_name, speed_scale * _battle_speed())
		if kind == "basic":
			_play_hero_skill(hero_id, "basic", -2.0)
		actor_node.anticipation(false, 0.12 / _battle_speed())
		var impact_wait: float = clampf(anim_duration * 0.48, 0.16, 0.55)
		var target_centers: Array = []
		for event in damage_events:
			var node_c: Control = card_nodes.get(String(event["target_uid"]))
			if node_c != null and is_instance_valid(node_c):
				target_centers.append(node_c.center_global())
		var hands_pos: Vector2 = actor_node.center_global() \
			+ Vector2(direction * 54.0, -16.0)
		if power >= 2:
			# Assinatura tematica do personagem sincronizada com o golpe:
			# ranged dispara da posicao plantada, melee solta no impacto.
			if not await _wait_fx(impact_wait * (0.45 if ranged else 0.72), generation):
				_abort_choreography(actor_node)
				return
			vfx.unleash_signature(hero_id, kind, hands_pos, target_centers, direction)
			if kind == "ultimate":
				vfx.shake(9.0)
				vfx.flash(color, 0.20, true)
			if not await _wait_fx(0.34 if ranged else impact_wait * 0.28 + 0.08,
					generation):
				_abort_choreography(actor_node)
				return
		else:
			if not await _wait_fx(impact_wait, generation):
				_abort_choreography(actor_node)
				return
	# --- Impacto(s): VFX por elemento + dano + animacao de dano do alvo.
	var impact_index: int = 0
	for event in damage_events:
		var target_node: Control = card_nodes.get(String(event["target_uid"]))
		if target_node == null or not is_instance_valid(target_node):
			continue
		if impact_index > 0:
			if not await _wait_fx(0.32, generation):
				_abort_choreography(actor_node)
				return
		impact_index += 1
		# Impacto na assinatura do personagem + pop-up neo-fantasy
		# (CRITICO / FRAQUEZA / RESISTENCIA sobre o numero).
		var mult_fx: float = float(event.get("element_mult", 1.0))
		var tag: String = ""
		var tag_color: Color = Color.WHITE
		if bool(event["crit"]):
			tag = "CRÍTICO!"
			tag_color = Color.html("#ffd23f")
		elif mult_fx > 1.0:
			tag = "FRAQUEZA x2"
			tag_color = Color.html("#ffb02e")
		elif mult_fx < 1.0:
			tag = "RESISTÊNCIA x0,5"
			tag_color = Color(0.75, 0.82, 0.95)
		if kind == "basic":
			vfx.basic_signature(hero_id,
				target_node.center_global() + Vector2(0, -8), direction)
		else:
			vfx.burst(target_node.center_global(), color,
				14 + 6 * power, 320.0, 5.5, 0.5)
			vfx.ring(target_node.center_global(), color,
				84.0 + 22.0 * float(power), 6.0, 0.4)
		vfx.damage_number(target_node.center_global() + Vector2(0, -26),
			int(event["amount"]), bool(event["crit"]), tag, tag_color)
		vfx.shake(4.0 + 4.0 * float(power - 1) + (4.0 if bool(event["crit"]) else 0.0))
		vfx.hit_stop(0.045 + 0.03 * float(power - 1)
			+ (0.03 if bool(event["crit"]) else 0.0))
		# Som sincronizado no frame de impacto (pool limita empilhamento).
		_play_sound("explosion" if kind == "ultimate" else "impact",
			-2.0 if kind == "ultimate" else -4.0)
		_play_sound("hurt", -8.0)
		if bool(event["crit"]):
			_play_sound("crit", -4.0)
		if int(event.get("absorbed", 0)) > 0:
			vfx.float_text(target_node.center_global() + Vector2(0, 18),
				"ESCUDO -%d" % int(event["absorbed"]),
				Color.html("#8ad8ff"), 24)
		target_node.flash_hit(direction)
		if not defeated_uids.has(String(event["target_uid"])):
			target_node.play_anim("hurt", _battle_speed())
	if not await _wait_fx(0.30, generation):
		_abort_choreography(actor_node)
		return
	# Finisher da ultimate (v1.6): explosao/onda na cor do heroi +
	# nome da tecnica, antes de devolver a batalha. Identidade por
	# elemento: fogo explode, vento corta, terra treme, agua espirala.
	if kind == "ultimate" and not damage_events.is_empty():
		var finisher_node: Control = card_nodes.get(
			String(damage_events[0]["target_uid"]))
		if finisher_node != null and is_instance_valid(finisher_node):
			var fpos: Vector2 = finisher_node.center_global()
			vfx.explosion(fpos, color, 3)
			vfx.shockwave(finisher_node.feet_global(), color, 190.0, 8.0, 0.5)
			vfx.ring(fpos, color, 150.0, 7.0, 0.45)
			match element:
				"fogo":
					vfx.burst(fpos, Color.html("#ff8a2e"), 30, 420.0, 6.0, 0.6)
				"vento":
					vfx.slash(fpos, direction, Color.html("#a8ffd8"), 3, element)
					vfx.sparks(fpos, color, 18, 640.0)
				"terra":
					vfx.shake(12.0)
					vfx.burst(finisher_node.feet_global(),
						Color.html("#c98a4b"), 26, 300.0, 7.0, 0.6)
				"agua":
					vfx.ring(fpos, Color.html("#57c8ff"), 190.0, 6.0, 0.55)
					vfx.burst(fpos, Color.html("#57c8ff"), 24, 360.0, 5.5, 0.6)
			vfx.flash(color, 0.22, true)
			vfx.hit_stop(0.09)
			vfx.float_text(fpos + Vector2(0, -120),
				GameData.technique_name(hero_id, "ultimate").to_upper(),
				color.lightened(0.35), 34)
			_play_sound("explosion", -4.0)
			if not await _wait_fx(0.34, generation):
				_abort_choreography(actor_node)
				return
	# Feedback de combo (v1.2): contador cresce com pop, BREAK! no marco,
	# QUEBROU! quando apanhar zera o combo.
	for event in events:
		match String(event.get("type", "")):
			"combo":
				_update_combo_hud(true)
			"combo_milestone":
				var view_c: Vector2 = get_viewport_rect().size
				var break_pos: Vector2 = Vector2(view_c.x * 0.5, view_c.y - 250.0)
				vfx.float_text(break_pos, "BREAK! x%d" % int(event["count"]),
					Color.html("#ff2e3e") if String(event["team"]) == "player"
					else Color.html("#ff8a8a"), 46)
				vfx.flash(UiKit.GOLD, 0.16, true)
				_play_sound("break", -4.0)
				if not await _wait_fx(0.30, generation):
					_abort_choreography(actor_node)
					return
			"advantage":
				var view_a: Vector2 = get_viewport_rect().size
				vfx.float_text(Vector2(view_a.x * 0.5, view_a.y - 300.0),
					"VANTAGEM! +%d energia" % int(event["energy_gain"]),
					UiKit.GOLD, 34)
				_play_sound("crit", -10.0)
			"duo":
				var view_d: Vector2 = get_viewport_rect().size
				vfx.float_text(Vector2(view_d.x * 0.5, view_d.y - 300.0),
					"TÉCNICA EM DUPLA! %s + %s" % [String(event["actor_name"]),
						String(event["partner_name"])],
					Color.html("#5ee7ff"), 36)
				vfx.flash(Color.html("#5ee7ff"), 0.14, true)
				_play_sound("buff", -6.0)
				if not await _wait_fx(0.30, generation):
					_abort_choreography(actor_node)
					return
			"combo_broken":
				var view_b: Vector2 = get_viewport_rect().size
				var broken_pos: Vector2 = Vector2(view_b.x * 0.5, view_b.y - 250.0)
				vfx.float_text(broken_pos,
					"QUEBROU! x%d" % int(event["lost"]),
					Color.html("#ff5a5a"), 36)
				_update_combo_hud(false)
				if not await _wait_fx(0.26, generation):
					_abort_choreography(actor_node)
					return
	for uid in defeated_uids:
		var target_node: Control = card_nodes.get(String(uid))
		if target_node != null and is_instance_valid(target_node):
			target_node.play_anim("defeat", _battle_speed())
			target_node.set_ult_ready(false)
	for event in phase_events:
		var boss_node: Control = card_nodes.get(String(event["target_uid"]))
		if boss_node != null and is_instance_valid(boss_node):
			vfx.boss_phase_fx(boss_node.center_global(),
				HeroSprites.energy_color(String(battle.get_combatant(
					String(event["target_uid"])).get("hero_id", ""))))
			_play_sound("explosion", -6.0)
			boss_node.play_anim("special", _battle_speed())
	if not phase_events.is_empty():
		if not await _wait_fx(0.55, generation):
			_abort_choreography(actor_node)
			return
		_refresh_battle()
	# --- Retorno suave a posicao original registrada.
	_camera_reset(0.34 / _battle_speed())
	if is_instance_valid(actor_node) and not ranged:
		var return_duration: float = 0.30
		actor_node.return_home(return_duration / _battle_speed())
		if not await _dash_trail(actor_node, color, element, return_duration, generation):
			return
		if is_instance_valid(actor_node) and bool(actor.get("alive", true)):
			actor_node.play_anim("idle")
	for event in damage_events:
		var target_node: Control = card_nodes.get(String(event["target_uid"]))
		if target_node != null and is_instance_valid(target_node) \
				and not defeated_uids.has(String(event["target_uid"])):
			target_node.play_anim("idle")
	# Status aplicado nesta acao + ticks/atordoamento do proximo turno.
	var applied_events: Array = []
	var turn_start_events: Array = []
	for event in events:
		if String(event.get("type", "")) == "status_applied":
			applied_events.append(event)
		elif String(event.get("type", "")) in ["status_tick", "stunned",
				"status_resisted", "status_expired"]:
			turn_start_events.append(event)
	await _play_status_events(applied_events, generation)
	_refresh_battle()
	await _play_status_events(turn_start_events, generation)


## Cancelamento/interrupcao no meio da coreografia: corpo volta na hora,
## camera reseta e o relogio do jogo nunca fica preso no hit-stop.
func _abort_choreography(actor_node: Control) -> void:
	Engine.time_scale = 1.0
	_camera_reset(0.12)
	if actor_node != null and is_instance_valid(actor_node):
		actor_node.snap_home()


func _battle_team_ids() -> Array:
	var ids: Array = []
	for c in battle.combatants:
		if String(c["team"]) == "player" and not ids.has(String(c["hero_id"])):
			ids.append(String(c["hero_id"]))
	return ids


func _finish_battle() -> void:
	if reward_given:
		return
	reward_given = true
	var won: bool = String(battle.winner) == "player"
	# Stinger de vitoria/derrota (trilha chiptune) + SFX de recompensa.
	_play_music("victory" if won else "defeat")
	if won:
		_play_sound("reward", -4.0)
	_last_rewards = {"crystals": 0, "first_bonus": 0, "unlocked": "",
		"xp_lines": [], "level_ups": 0, "milestone_bonus": 0,
		"fragments_per_hero": 0, "tower_floor": 0}
	if won:
		save.data["wins"] = int(save.data["wins"]) + 1
		var crystals: int = int(battle_context.get("crystals", GameData.VICTORY_CRYSTALS))
		var mode: String = String(battle_context.get("mode", "quick"))
		var battle_xp: int = int(battle_context.get("xp", GameData.QUICK_BATTLE_XP))
		var objective_xp: int = 0
		if mode == "chapter":
			var node_id: String = String(battle_context["node_id"])
			if not bool(_cleared().get(node_id, false)):
				var bonus: int = int(battle_context.get("first_bonus", 0))
				crystals += bonus
				_last_rewards["first_bonus"] = bonus
				objective_xp = int(battle_context.get("objective_xp", 0))
				var cleared: Dictionary = _cleared()
				cleared[node_id] = true
				save.data["cleared_nodes"] = cleared
				var next_id: String = GameData.next_node_id(node_id)
				if next_id != "":
					_last_rewards["unlocked"] = String(GameData.chapter_node(next_id)["name"])
				if node_id == "cap1_boss":
					_last_rewards["unlocked"] = "TORRE liberada!"
		elif mode == "tower":
			# Torre Infinita (v1.6): tower_reward e o TOTAL (nao somar
			# info.crystals por cima). Marco paga uma vez e fica marcado.
			var floor_number: int = int(battle_context["floor"])
			var claimed: Dictionary = (save.data.get(
				"tower_milestones", {}) as Dictionary).duplicate()
			var reward: Dictionary = GameData.tower_reward(floor_number,
				int(save.data["tower_best"]), claimed)
			crystals = int(reward["crystals"])
			battle_xp = int(reward["xp"])
			objective_xp = int(reward["objective_xp"])
			_last_rewards["first_bonus"] = int(reward["first_bonus"])
			_last_rewards["milestone_bonus"] = int(reward["milestone_bonus"])
			_last_rewards["fragments_per_hero"] = int(reward["fragments_per_hero"])
			_last_rewards["tower_floor"] = floor_number
			if int(reward["milestone_to_claim"]) > 0:
				claimed[str(int(reward["milestone_to_claim"]))] = true
				save.data["tower_milestones"] = claimed
			# Fragmentos p/ cada heroi da equipe (alimenta estrelas).
			var frags_each: int = int(reward["fragments_per_hero"])
			if frags_each > 0:
				var fragments: Dictionary = (save.data["fragments"] as Dictionary).duplicate()
				for hero_id in _battle_team_ids():
					fragments[String(hero_id)] = int(fragments.get(
						String(hero_id), 0)) + frags_each
				save.data["fragments"] = fragments
			if floor_number > int(save.data["tower_best"]):
				save.data["tower_best"] = floor_number
			save.data["tower_floor"] = floor_number + 1
			_last_rewards["unlocked"] = "Andar %d da Torre" % (floor_number + 1)
		_last_rewards["crystals"] = crystals
		save.data["crystals"] = int(save.data["crystals"]) + crystals
		var xp_result: Dictionary = _grant_xp(_battle_team_ids(),
			battle_xp, objective_xp)
		_last_rewards["xp_lines"] = xp_result["lines"]
		_last_rewards["level_ups"] = int(xp_result["level_ups"])
		_last_rewards["objective_xp"] = objective_xp
	else:
		save.data["losses"] = int(save.data["losses"]) + 1
		var defeat_xp: int = maxi(1, int(round(
			float(battle_context.get("xp", GameData.QUICK_BATTLE_XP))
			* GameData.DEFEAT_XP_FACTOR)))
		var xp_result2: Dictionary = _grant_xp(_battle_team_ids(), defeat_xp, 0)
		_last_rewards["xp_lines"] = xp_result2["lines"]
		_last_rewards["level_ups"] = int(xp_result2["level_ups"])
	_persist()
	if int(_last_rewards.get("level_ups", 0)) > 0:
		_play_sound("levelup", -2.0)
	# Diálogo pós-chefão (uma vez) antes do painel de vitória.
	if won and String(battle_context.get("mode", "")) == "chapter" \
			and bool(battle_context.get("boss", false)):
		var node_id2: String = String(battle_context["node_id"])
		var seen: Dictionary = save.data["seen_dialogues"]
		if not bool(seen.get(node_id2 + "_pos", false)):
			seen[node_id2 + "_pos"] = true
			save.data["seen_dialogues"] = seen
			_persist()
			show_dialogue(node_id2 + "_pos", func() -> void: _refresh_battle())
