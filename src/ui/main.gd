extends Control
## Telas da v0.2: escolha 1 de 3 -> hub -> batalha 3x3 / invocação /
## elenco+equipe / créditos. Reconstrução visual completa após o Felipe
## rejeitar a v0.1 ("muito feio, nem tem cenário, layout não dá para
## entender nada"): cenário de arena desenhado por código em todas as
## telas (arena_background.gd), batalha em formação sobre o chão com
## placa/barras/seta de turno/mira tocável, elenco inteiro visível.
##
## A tela só DESENHA o estado e manda intenção para o núcleo
## (battle_core/summon_core). Regra de jogo não mora aqui.
## Orientação (web fora do Muse, regra do Felipe): retrato mostra aviso
## para virar o celular; paisagem joga em tela cheia. SEM rotação de 90°.
## Sprites dos 3 iniciais aprovados pelo Felipe em 26/12/2026; herói sem
## pack próprio reusa conjunto aprovado com recolor (prévia de sprite novo
## continua exigindo aprovação dele antes de integrar).

const GameData = preload("res://src/data/game_data.gd")
const BattleCore = preload("res://src/core/battle_core.gd")
const SummonCore = preload("res://src/core/summon_core.gd")
const SaveData = preload("res://src/core/save_data.gd")
const PlaceholderScene: PackedScene = preload("res://scenes/hero_placeholder.tscn")
const HeroSprites = preload("res://src/ui/hero_sprites.gd")
const VfxScript = preload("res://src/ui/vfx.gd")
const SoundSynth = preload("res://src/ui/sound_synth.gd")
const ArenaBackground = preload("res://src/ui/arena_background.gd")
const UiKit = preload("res://src/ui/ui_kit.gd")
const CombatantView = preload("res://src/ui/combatant_view.gd")

# Formação na arena (fração da tela): [x dos pés, y dos pés, escala].
# Slot 0 na frente (maior, mais baixo), slots 1/2 atrás (menores, altos).
const PLAYER_FORMATION: Array = [
	[0.235, 0.800, 1.03], [0.135, 0.670, 0.87], [0.338, 0.655, 0.87],
]
const ENEMY_FORMATION: Array = [
	[0.765, 0.800, 1.03], [0.865, 0.670, 0.87], [0.662, 0.655, 0.87],
]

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
var vfx: Control
var card_nodes: Dictionary = {} # uid -> CombatantView na batalha atual
var audio_players: Array = []
var audio_streams: Dictionary = {}
var reduce_fx: bool = false
var collection_message: String = ""
var _acting_uid: String = ""

# Referências da tela de batalha (atualizadas sem reconstruir a tela,
# para a animação idle não reiniciar a cada ação).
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


func _ready() -> void:
	summon_core.setup(int(Time.get_unix_time_from_system()) % 100000000)
	save.load_from_file()
	screen_root = Control.new()
	screen_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(screen_root)
	reduce_fx = bool(save.data.get("reduce_fx", false))
	vfx = VfxScript.new()
	vfx.reduce_fx = reduce_fx
	vfx.shake_target = screen_root
	add_child(vfx)
	_setup_audio()
	orientation_overlay = _make_orientation_overlay()
	add_child(orientation_overlay)
	if String(save.data.get("chosen_hero_id", "")) == "":
		show_choice()
	else:
		show_hub()


func _process(_delta: float) -> void:
	var view_size: Vector2 = get_viewport_rect().size
	orientation_overlay.visible = view_size.y > view_size.x


func _input(event: InputEvent) -> void:
	# Cut-in de ultimate é pulável: clique/toque/tecla pula sem travar.
	if vfx != null and vfx.cutin_active():
		if (event is InputEventMouseButton and event.pressed) \
				or (event is InputEventKey and event.pressed) \
				or (event is InputEventScreenTouch and event.pressed):
			vfx.skip_cutin()
	# Web: tela cheia no primeiro toque (navegador exige gesto do usuário).
	if fullscreen_tried or not OS.has_feature("web"):
		return
	if (event is InputEventMouseButton and event.pressed) \
			or (event is InputEventScreenTouch and event.pressed):
		fullscreen_tried = true
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _make_orientation_overlay() -> Control:
	var overlay: ColorRect = ColorRect.new()
	overlay.color = Color.html("#141c4a")
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(box)
	var phone: PanelContainer = UiKit.panel(Color(0.10, 0.12, 0.28),
		Color(1, 1, 1, 0.7), 3, 18)
	phone.custom_minimum_size = Vector2(190, 104)
	phone.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var phone_label: Label = UiKit.label("ARENA", 24, UiKit.GOLD, 4)
	phone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	phone_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	phone.add_child(phone_label)
	box.add_child(phone)
	var title: Label = UiKit.label("VIRE O CELULAR", 46, Color.WHITE, 8)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var sub: Label = UiKit.label("O jogo é jogado deitado, em tela cheia.", 24, UiKit.MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	overlay.visible = false
	return overlay


# ------------------------------------------------------------------ helpers
func _clear_screen() -> void:
	for child in screen_root.get_children():
		screen_root.remove_child(child)
		child.queue_free()
	_battle_root = null
	_finish_overlay = null
	card_nodes.clear()


## Nova tela: cenário de arena na variante pedida + raiz para o conteúdo.
func _new_screen(variant: String) -> Control:
	_clear_screen()
	var root: Control = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_root.add_child(root)
	var bg: Control = ArenaBackground.new()
	bg.set_variant(variant)
	root.add_child(bg)
	return root


func _place(node: Control, x: float, y: float, w: float, h: float) -> Control:
	node.position = Vector2(x, y)
	node.size = Vector2(w, h)
	return node


func _title(text: String, font_size: int = 44) -> Label:
	return UiKit.label(text, font_size, Color.WHITE, 10)


func _hero_view(hero_id: String, w: float, h: float, flip: bool = false,
		display_scale: float = 1.0, silhouette: bool = false) -> Control:
	var node: Control = PlaceholderScene.instantiate()
	node.display_scale = display_scale
	node.set_anchors_preset(Control.PRESET_TOP_LEFT)
	node.custom_minimum_size = Vector2(w, h)
	node.size = Vector2(w, h)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.set_hero(GameData.get_hero(hero_id), flip, silhouette)
	return node


func _crystals_pill() -> PanelContainer:
	var pill: PanelContainer = UiKit.panel(Color(0.16, 0.12, 0.04, 0.92),
		UiKit.GOLD, 2, 999, 16, 7)
	var text: Label = UiKit.label("◆ %d cristais" % int(save.data["crystals"]),
		21, Color.html("#ffd98a"), 4)
	pill.add_child(text)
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


# ---------------------------------------------------------------------- áudio
func _setup_audio() -> void:
	audio_streams = SoundSynth.make_all()
	for i in 8:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(player)
		audio_players.append(player)


func _play_sound(sound_name: String, volume_db: float = 0.0) -> void:
	var stream: AudioStream = audio_streams.get(sound_name)
	if stream == null:
		return
	for player in audio_players:
		if not player.playing:
			player.stream = stream
			player.volume_db = volume_db
			player.play()
			return


# ------------------------------------------------------------ escolha 1 de 3
func show_choice() -> void:
	battle_generation += 1
	var root: Control = _new_screen("escolha")
	var view: Vector2 = get_viewport_rect().size
	var title: Label = _title("RPG ANIME — Lendas em Turnos", 46)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_place(title, 0, 14, view.x, 58))
	var sub: Label = UiKit.label(
		"Heróis de vários mundos reunidos numa arena contra chefões cada vez mais fortes.\nEscolha seu primeiro herói — os outros dois podem vir depois na invocação.",
		20, Color(1, 1, 1, 0.94), 5)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_place(sub, view.x * 0.5 - 520, 76, 1040, 56))
	var card_w: float = 372.0
	var card_h: float = 474.0
	var gap: float = 24.0
	var x0: float = (view.x - (card_w * 3.0 + gap * 2.0)) * 0.5
	var styles: Dictionary = {
		"hero_gokun": "Equilibrado e fácil de aprender.\nDano em área para limpar o campo.",
		"hero_naruko": "A mais rápida da arena.\nAge primeiro e prepara o campo.",
		"hero_ichiro": "Espadachim de crítico.\nDano altíssimo num alvo só.",
	}
	for i in GameData.STARTER_IDS.size():
		var hero_id: String = String(GameData.STARTER_IDS[i])
		var hero: Dictionary = GameData.get_hero(hero_id)
		var card: PanelContainer = UiKit.panel(Color(0.06, 0.08, 0.18, 0.90),
			UiKit.rarity_color(String(hero["rarity"])), 3, 20)
		root.add_child(_place(card, x0 + float(i) * (card_w + gap), 136, card_w, card_h))
		var box: VBoxContainer = VBoxContainer.new()
		box.add_theme_constant_override("separation", 6)
		card.add_child(box)
		var name_row: HBoxContainer = HBoxContainer.new()
		name_row.alignment = BoxContainer.ALIGNMENT_CENTER
		name_row.add_theme_constant_override("separation", 10)
		box.add_child(name_row)
		name_row.add_child(UiKit.label(String(hero["name"]), 34, Color.WHITE, 6))
		name_row.add_child(UiKit.rarity_pill(String(hero["rarity"]), 16))
		var style: Label = UiKit.label(String(styles[hero_id]), 18, UiKit.MUTED)
		style.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		style.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(style)
		var sprite: Control = _hero_view(hero_id, card_w - 60, 198, false, 1.08)
		sprite.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(sprite)
		var stats: HBoxContainer = HBoxContainer.new()
		stats.alignment = BoxContainer.ALIGNMENT_CENTER
		stats.add_theme_constant_override("separation", 8)
		box.add_child(stats)
		for stat in [["HP", hero["hp"]], ["ATK", hero["atk"]],
				["DEF", hero["def"]], ["VEL", hero["speed"]]]:
			var chip: PanelContainer = UiKit.panel(Color(1, 1, 1, 0.10),
				Color(1, 1, 1, 0.22), 1, 10, 10, 5)
			var chip_text: Label = UiKit.label("%s %d" % [String(stat[0]), int(stat[1])],
				16, Color.WHITE, 3)
			chip.add_child(chip_text)
			stats.add_child(chip)
		var tech: Label = UiKit.label("Especial: %s   •   Ultimate: %s" % [
			GameData.technique_name(hero_id, "special"),
			GameData.technique_name(hero_id, "ultimate")], 16, Color.html("#ffd98a"), 3)
		tech.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(tech)
		var choose: Button = UiKit.big_button("ESCOLHER " + String(hero["name"]).to_upper(),
			Color.html(String(hero["color"])).darkened(0.08), 24, 58)
		var picked: String = hero_id
		choose.pressed.connect(func() -> void: _on_choose_starter(picked))
		box.add_child(choose)
	var credits: Label = UiKit.label(
		"Jogo de fã gratuito, sem monetização. Sprites: Griever80, YOUKAI e ikaruga (créditos no hub).",
		15, Color(1, 1, 1, 0.85), 4)
	credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_place(credits, 0, view.y - 34, view.x, 24))


func _on_choose_starter(hero_id: String) -> void:
	save.data["chosen_hero_id"] = hero_id
	var roster: Array = [hero_id]
	for companion in GameData.STARTING_COMPANION_IDS:
		roster.append(String(companion))
	save.data["roster"] = roster
	save.data["team"] = roster.duplicate()
	_persist()
	show_hub()


# ----------------------------------------------------------------------- hub
func show_hub() -> void:
	battle_generation += 1
	battle = null
	var root: Control = _new_screen("hub")
	var view: Vector2 = get_viewport_rect().size
	var title: Label = _title("ARENA", 52)
	root.add_child(_place(title, 36, 18, 420, 64))
	var sub: Label = UiKit.label("Monte sua equipe, fique forte e suba.",
		21, Color(1, 1, 1, 0.94), 5)
	root.add_child(_place(sub, 38, 84, 560, 30))
	# Placas de status no topo direito.
	var status: HBoxContainer = HBoxContainer.new()
	status.add_theme_constant_override("separation", 10)
	status.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(_place(status, view.x - 660, 24, 624, 46))
	status.add_child(_crystals_pill())
	var record: PanelContainer = UiKit.panel(UiKit.PANEL_BG, Color(1, 1, 1, 0.25), 2, 999, 16, 7)
	record.add_child(UiKit.label("Vitórias %d  •  Derrotas %d" % [
		int(save.data["wins"]), int(save.data["losses"])], 19, Color.WHITE, 3))
	status.add_child(record)
	var roster_pill: PanelContainer = UiKit.panel(UiKit.PANEL_BG,
		Color.html("#3fa7ff"), 2, 999, 16, 7)
	roster_pill.add_child(UiKit.label("Heróis %d/%d" % [
		_roster_count(), _summonable_total()], 19, Color.WHITE, 3))
	status.add_child(roster_pill)
	# Equipe em destaque sobre o chão da arena.
	var team: Array = save.data["team"]
	var spots: Array = [[0.175, 0.775, 0.95], [0.355, 0.825, 1.14], [0.535, 0.775, 0.95]]
	for i in mini(3, team.size()):
		var hero_id: String = String(team[i])
		var hero: Dictionary = GameData.get_hero(hero_id)
		var spot: Array = spots[i]
		var feet: Vector2 = Vector2(float(spot[0]) * view.x, float(spot[1]) * view.y)
		var sprite: Control = _hero_view(hero_id, 300, 262, false, float(spot[2]))
		root.add_child(_place(sprite, feet.x - 150, feet.y - 248, 300, 262))
		var plate: VBoxContainer = VBoxContainer.new()
		plate.add_theme_constant_override("separation", 2)
		plate.alignment = BoxContainer.ALIGNMENT_CENTER
		root.add_child(_place(plate, feet.x - 130, feet.y + 6, 260, 58))
		var name_label: Label = UiKit.label(String(hero["name"]), 23, Color.WHITE, 6)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		plate.add_child(name_label)
		var pill_row: HBoxContainer = HBoxContainer.new()
		pill_row.alignment = BoxContainer.ALIGNMENT_CENTER
		pill_row.add_child(UiKit.rarity_pill(String(hero["rarity"]), 14))
		plate.add_child(pill_row)
	# Menu grande à direita.
	var menu_x: float = view.x - 392
	var menu_w: float = 356.0
	var menu: VBoxContainer = VBoxContainer.new()
	menu.add_theme_constant_override("separation", 14)
	root.add_child(_place(menu, menu_x, 128, menu_w, 520))
	menu.add_child(_menu_button("BATALHA 3x3", "Vença e ganhe %d cristais" % GameData.VICTORY_CRYSTALS,
		Color.html("#d96a1e"), 96, show_battle))
	menu.add_child(_menu_button("INVOCAÇÃO", "Elenco na sorte • %d cristais" % GameData.SUMMON_COST_CRYSTALS,
		Color.html("#7a3ffc"), 84, show_summon))
	menu.add_child(_menu_button("ELENCO E EQUIPE",
		"Veja os %d heróis e monte a equipe" % _summonable_total(),
		Color.html("#2563c9"), 84, show_collection))
	menu.add_child(_menu_button("Créditos dos sprites", "Autores dos packs de fã",
		Color.html("#3c445e"), 66, show_credits))
	var reduce_toggle: CheckBox = CheckBox.new()
	reduce_toggle.text = "Reduzir shake, flash e partículas"
	reduce_toggle.button_pressed = reduce_fx
	reduce_toggle.add_theme_font_size_override("font_size", 18)
	reduce_toggle.add_theme_color_override("font_color", Color.WHITE)
	reduce_toggle.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	reduce_toggle.add_theme_constant_override("outline_size", 5)
	reduce_toggle.toggled.connect(func(pressed: bool) -> void:
		reduce_fx = pressed
		vfx.reduce_fx = pressed
		save.data["reduce_fx"] = pressed
		_persist())
	menu.add_child(reduce_toggle)
	var version: Label = UiKit.label("v0.2 — arena nova, elenco visível, equipe montável",
		15, Color(1, 1, 1, 0.8), 4)
	root.add_child(_place(version, 36, view.y - 34, 640, 24))


func _menu_button(title_text: String, subtitle_text: String, color: Color,
		height: float, action: Callable) -> Button:
	var button: Button = UiKit.big_button("", color, 28, height)
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 1)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title_label: Label = UiKit.label(title_text, 29 if height >= 80 else 23, Color.WHITE, 6)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title_label)
	var sub_label: Label = UiKit.label(subtitle_text, 17 if height >= 80 else 15, Color(1, 1, 1, 0.88), 4)
	sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub_label)
	button.add_child(box)
	button.pressed.connect(action)
	return button


func _on_best_team() -> void:
	var roster: Array = (save.data["roster"] as Array).duplicate()
	roster.sort_custom(func(a: Variant, b: Variant) -> bool:
		var ra: int = GameData.rarity_index(String(GameData.get_hero(String(a))["rarity"]))
		var rb: int = GameData.rarity_index(String(GameData.get_hero(String(b))["rarity"]))
		return ra > rb)
	save.data["team"] = roster.slice(0, mini(3, roster.size()))
	_persist()
	collection_message = "Equipe montada com os 3 mais raros."
	show_collection()


# ------------------------------------------------------------------- créditos
func show_credits() -> void:
	battle_generation += 1
	var root: Control = _new_screen("colecao")
	var view: Vector2 = get_viewport_rect().size
	var panel: PanelContainer = UiKit.panel(Color(0.05, 0.06, 0.15, 0.94),
		Color(1, 1, 1, 0.28), 2, 20)
	root.add_child(_place(panel, view.x * 0.5 - 450, 74, 900, 500))
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(_title("Créditos", 40))
	var lines: Array = [
		"RPG ANIME — Lendas em Turnos é um jogo de fã, gratuito e sem monetização. Os nomes dos heróis são fictícios.",
		"Sprites dos heróis iniciais (packs MUGEN de fã, animações aprovadas pelo Felipe e padronizadas em altura/âncora):",
		"•  Gokun — sprite de Griever80 (pack JUS/chibi, 2006).",
		"•  Naruko — sprite de YOUKAI (pack naruto-kun).",
		"•  Ichirō — sprite de ikaruga (pack de espadachim, 2018).",
		"Heróis genéricos, demais invocáveis e inimigos da arena reusam esses conjuntos com recolor/paleta sombria, até cada um ganhar sprite próprio aprovado. Cenário, efeitos visuais e sons são próprios/procedurais do projeto.",
	]
	for line in lines:
		var label: Label = UiKit.label(String(line), 20, Color.WHITE)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(label)
	var back: Button = UiKit.big_button("VOLTAR", Color.html("#2563c9"), 24, 60)
	back.pressed.connect(show_hub)
	root.add_child(_place(back, view.x * 0.5 - 170, view.y - 96, 340, 60))


# ------------------------------------------------------------------ invocação
func show_summon() -> void:
	battle_generation += 1
	var root: Control = _new_screen("invocacao")
	var view: Vector2 = get_viewport_rect().size
	var title: Label = _title("INVOCAÇÃO", 48)
	root.add_child(_place(title, 36, 16, 520, 60))
	var sub: Label = UiKit.label("O elenco vem na sorte — cristal só jogando, sem dinheiro real.",
		20, Color(1, 1, 1, 0.94), 5)
	root.add_child(_place(sub, 38, 80, 640, 28))
	var crystals: PanelContainer = _crystals_pill()
	root.add_child(_place(crystals, view.x - 252, 22, 216, 46))
	# Palco do portal/revelação à esquerda.
	var stage_cx: float = view.x * 0.275
	if last_summon_result.is_empty():
		var question: Label = UiKit.label("?", 150, Color(1, 1, 1, 0.35), 10)
		question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		root.add_child(_place(question, stage_cx - 150, 210, 300, 190))
		var waiting: Label = UiKit.label("O portal espera...\nA cor dele entrega a classe antes da revelação.",
			20, Color.WHITE, 5)
		waiting.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		root.add_child(_place(waiting, stage_cx - 260, 430, 520, 58))
	else:
		var hero_id: String = String(last_summon_result["hero_id"])
		var hero: Dictionary = GameData.get_hero(hero_id)
		var rarity: String = String(last_summon_result["rarity"])
		var name_label: Label = UiKit.label(String(hero["name"]), 38, Color.WHITE, 8)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		root.add_child(_place(name_label, stage_cx - 300, 128, 600, 50))
		var pill_row: HBoxContainer = HBoxContainer.new()
		pill_row.alignment = BoxContainer.ALIGNMENT_CENTER
		pill_row.add_child(UiKit.rarity_pill(rarity, 19))
		root.add_child(_place(pill_row, stage_cx - 150, 182, 300, 34))
		var sprite: Control = _hero_view(hero_id, 380, 330, false, 1.38)
		root.add_child(_place(sprite, stage_cx - 190, 238, 380, 330))
		var note: String
		if bool(last_summon_result.get("duplicate", false)):
			note = "Duplicata: virou fragmento dele (total %d). 10 fragmentos = 1 estrela." % int(
				last_summon_result.get("fragments_total", 0))
		else:
			note = "NOVO HERÓI no seu elenco! Monte a equipe na tela Elenco."
		if String(last_summon_result.get("pity_triggered", "")) != "":
			note += "\nGarantia acionada: " + GameData.rarity_name(
				String(last_summon_result["pity_triggered"])) + " ou melhor."
		var note_label: Label = UiKit.label(note, 19, Color.html("#ffd98a"), 5)
		note_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		root.add_child(_place(note_label, stage_cx - 300, 578, 600, 58))
	# Cartões de chances + garantias à direita.
	var panel: PanelContainer = UiKit.panel(Color(0.05, 0.05, 0.14, 0.92),
		Color.html("#b45cff"), 2, 20)
	var panel_x: float = view.x * 0.545
	var panel_w: float = view.x - panel_x - 32
	root.add_child(_place(panel, panel_x, 108, panel_w, 452))
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	box.add_child(UiKit.label("CHANCES DA SORTE", 24, UiKit.GOLD, 5))
	for rarity in GameData.RARITY_ORDER:
		var rarity_id: String = String(rarity)
		var names: Array = []
		for hero_id in GameData.summon_pool(rarity_id):
			names.append(String(GameData.get_hero(String(hero_id))["name"]))
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		box.add_child(row)
		var pill_holder: Control = Control.new()
		pill_holder.custom_minimum_size = Vector2(128, 30)
		var pill: PanelContainer = UiKit.rarity_pill(rarity_id, 16)
		pill_holder.add_child(pill)
		row.add_child(pill_holder)
		row.add_child(UiKit.label("%d%%" % int(GameData.RARITIES[rarity_id]["chance"]),
			26, Color.WHITE, 5))
		var names_label: Label = UiKit.label(", ".join(names), 16, UiKit.MUTED)
		names_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		names_label.custom_minimum_size = Vector2(180, 0)
		names_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(names_label)
	var pity: Dictionary = save.data["pity"]
	var pity_label: Label = UiKit.label(
		"GARANTIAS: Raro+ em até %d  •  Mítico+ em até %d  •  Lendário em até %d\nInvocações feitas: %d" % [
			SummonCore.pity_remaining(pity, "raro"),
			SummonCore.pity_remaining(pity, "mitico"),
			SummonCore.pity_remaining(pity, "lendario"),
			int(pity.get("total_summons", 0))], 18, Color.html("#ffd98a"), 4)
	pity_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(pity_label)
	var summon_button: Button = UiKit.big_button(
		"INVOCAR  •  %d cristais" % GameData.SUMMON_COST_CRYSTALS,
		Color.html("#7a3ffc"), 30, 74)
	summon_button.disabled = int(save.data["crystals"]) < GameData.SUMMON_COST_CRYSTALS
	if summon_button.disabled:
		summon_button.text = "SEM CRISTAIS — vença batalhas (+%d)" % GameData.VICTORY_CRYSTALS
	summon_button.pressed.connect(_on_summon)
	root.add_child(_place(summon_button, panel_x, view.y - 128, panel_w, 74))
	var back: Button = UiKit.big_button("VOLTAR", Color.html("#3c445e"), 22, 56)
	back.pressed.connect(show_hub)
	root.add_child(_place(back, 36, view.y - 92, 220, 56))


func _on_summon() -> void:
	if int(save.data["crystals"]) < GameData.SUMMON_COST_CRYSTALS:
		return
	save.data["crystals"] = int(save.data["crystals"]) - GameData.SUMMON_COST_CRYSTALS
	var result: Dictionary = summon_core.summon(save.data["pity"])
	save.data["pity"] = result["state"]
	var hero_id: String = String(result["hero_id"])
	var roster: Array = save.data["roster"]
	var duplicate: bool = roster.has(hero_id)
	result["duplicate"] = duplicate
	if duplicate:
		var fragments: Dictionary = save.data["fragments"]
		fragments[hero_id] = int(fragments.get(hero_id, 0)) + 1
		save.data["fragments"] = fragments
		result["fragments_total"] = int(fragments[hero_id])
	else:
		roster.append(hero_id)
		save.data["roster"] = roster
	last_summon_result = result
	_persist()
	show_summon()
	# Portal na cor da classe sobre o palco da revelação.
	var rarity: String = String(result["rarity"])
	var portal_color: Color = UiKit.rarity_color(rarity)
	var view: Vector2 = get_viewport_rect().size
	_play_sound("summon")
	vfx.portal(Vector2(view.x * 0.275, view.y * 0.79), portal_color, rarity == "lendario")


# ------------------------------------------------------- elenco + montar equipe
func show_collection() -> void:
	battle_generation += 1
	var root: Control = _new_screen("colecao")
	var view: Vector2 = get_viewport_rect().size
	var title: Label = _title("ELENCO  %d/%d" % [_roster_count(), _summonable_total()], 42)
	root.add_child(_place(title, 32, 12, 520, 54))
	var hint: Label = UiKit.label(collection_message if collection_message != "" else
		"Toque num herói seu p/ montar a equipe (máx. 3). Silhueta = não veio ainda.",
		19, Color(1, 1, 1, 0.95), 5)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_place(hint, 34, 68, 760, 30))
	# Slots da equipe no topo direito.
	var slots: HBoxContainer = HBoxContainer.new()
	slots.add_theme_constant_override("separation", 8)
	slots.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(_place(slots, view.x - 472, 14, 440, 76))
	var team: Array = save.data["team"]
	for i in 3:
		var slot: PanelContainer = UiKit.panel(Color(0.14, 0.11, 0.04, 0.92),
			UiKit.GOLD, 2, 14)
		slot.custom_minimum_size = Vector2(138, 76)
		var slot_box: VBoxContainer = VBoxContainer.new()
		slot_box.alignment = BoxContainer.ALIGNMENT_CENTER
		slot_box.add_theme_constant_override("separation", 0)
		slot.add_child(slot_box)
		if i < team.size():
			var portrait: TextureRect = UiKit.portrait(String(team[i]), 42)
			portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			slot_box.add_child(portrait)
			var slot_name: Label = UiKit.label(
				String(GameData.get_hero(String(team[i]))["name"]), 15, Color.WHITE, 4)
			slot_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			slot_box.add_child(slot_name)
		else:
			var empty: Label = UiKit.label("vazio", 18, UiKit.MUTED)
			empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			slot_box.add_child(empty)
		slots.add_child(slot)
	# Faixas por classe, do Lendário ao Comum.
	var roster: Array = save.data["roster"]
	var fragments: Dictionary = save.data["fragments"]
	var band_y: float = 100.0
	var band_h: float = 102.0
	var label_w: float = 122.0
	var order: Array = GameData.RARITY_ORDER.duplicate()
	order.reverse()
	for rarity in order:
		var rarity_id: String = String(rarity)
		var pool: Array = GameData.summon_pool(rarity_id)
		var owned_here: int = 0
		for hero_id in pool:
			if roster.has(String(hero_id)):
				owned_here += 1
		var band_label: PanelContainer = UiKit.panel(
			Color(UiKit.rarity_color(rarity_id).r, UiKit.rarity_color(rarity_id).g,
				UiKit.rarity_color(rarity_id).b, 0.88),
			Color(1, 1, 1, 0.5), 1, 14)
		root.add_child(_place(band_label, 24, band_y, label_w, band_h))
		var band_box: VBoxContainer = VBoxContainer.new()
		band_box.alignment = BoxContainer.ALIGNMENT_CENTER
		band_box.add_theme_constant_override("separation", 1)
		band_label.add_child(band_box)
		var dark_text: bool = rarity_id in ["comum", "lendario"]
		var band_name: Label = UiKit.label(GameData.rarity_name(rarity_id).to_upper(),
			19, Color(0.05, 0.05, 0.10) if dark_text else Color.WHITE, 3)
		band_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		band_box.add_child(band_name)
		var band_chance: Label = UiKit.label("%d%% na sorte" % int(
			GameData.RARITIES[rarity_id]["chance"]), 15,
			Color(0.05, 0.05, 0.10) if dark_text else Color(1, 1, 1, 0.92), 3)
		band_chance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		band_box.add_child(band_chance)
		var band_count: Label = UiKit.label("%d/%d seus" % [owned_here, pool.size()],
			15, Color(0.05, 0.05, 0.10) if dark_text else Color(1, 1, 1, 0.92), 3)
		band_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		band_box.add_child(band_count)
		var card_gap: float = 8.0
		var cards_x: float = 24 + label_w + 12
		var card_w: float = (view.x - cards_x - 24 - card_gap * 5.0) / 6.0
		for i in pool.size():
			var hero_id: String = String(pool[i])
			var card: Button = _collection_card(hero_id, roster.has(hero_id),
				team.find(hero_id), int(fragments.get(hero_id, 0)))
			root.add_child(_place(card, cards_x + float(i) * (card_w + card_gap),
				band_y, card_w, band_h))
		band_y += band_h + 5.0
	var auto_button: Button = UiKit.big_button("MONTAR COM OS 3 MAIS RAROS",
		Color.html("#2563c9"), 20, 52)
	auto_button.pressed.connect(_on_best_team)
	root.add_child(_place(auto_button, view.x - 700, view.y - 70, 380, 52))
	var back: Button = UiKit.big_button("VOLTAR", Color.html("#3c445e"), 22, 52)
	back.pressed.connect(show_hub)
	root.add_child(_place(back, view.x - 300, view.y - 70, 268, 52))


func _collection_card(hero_id: String, owned: bool, team_index: int,
		fragment_count: int) -> Button:
	var hero: Dictionary = GameData.get_hero(hero_id)
	var rarity: String = String(hero["rarity"])
	var in_team: bool = team_index >= 0
	var card: Button = Button.new()
	card.add_to_group("collection_card")
	card.set_meta("hero_id", hero_id)
	var bg: Color = Color(0.07, 0.08, 0.18, 0.92) if owned else Color(0.05, 0.05, 0.11, 0.82)
	var border: Color = UiKit.GOLD if in_team else (
		UiKit.rarity_color(rarity) if owned else Color(1, 1, 1, 0.18))
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style: StyleBoxFlat = UiKit.panel_style(bg, border, 3 if in_team else 2, 14)
		style.content_margin_left = 6
		style.content_margin_right = 6
		style.content_margin_top = 4
		style.content_margin_bottom = 4
		if state == "hover" and owned:
			style.bg_color = bg.lightened(0.12)
		card.add_theme_stylebox_override(state, style)
	card.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(box)
	var sprite: Control = _hero_view(hero_id, 150, 58, false, 0.30, not owned)
	sprite.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(sprite)
	var name_label: Label = UiKit.label(
		String(hero["name"]) if owned else "???", 15,
		Color.WHITE if owned else UiKit.MUTED, 4)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(name_label)
	var detail: String = ""
	if in_team:
		detail = "★ NA EQUIPE %d" % (team_index + 1)
	elif owned and fragment_count > 0:
		detail = "fragmentos: %d/10" % fragment_count
	elif owned:
		detail = "toque p/ equipe"
	else:
		detail = GameData.rarity_name(rarity)
	var detail_label: Label = UiKit.label(detail, 13,
		UiKit.GOLD if in_team else UiKit.MUTED, 3)
	detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(detail_label)
	card.pressed.connect(func() -> void: _on_collection_tap(hero_id))
	return card


func _on_collection_tap(hero_id: String) -> void:
	var roster: Array = save.data["roster"]
	var hero: Dictionary = GameData.get_hero(hero_id)
	if not roster.has(hero_id):
		collection_message = "Esse %s ainda não veio. Invoque para tentar a sorte (%d%%)!" % [
			GameData.rarity_name(String(hero["rarity"])),
			int(GameData.RARITIES[String(hero["rarity"])]["chance"])]
		show_collection()
		return
	var team: Array = (save.data["team"] as Array).duplicate()
	if team.has(hero_id):
		if team.size() <= 1:
			collection_message = "A equipe precisa de pelo menos 1 herói."
		else:
			team.erase(hero_id)
			collection_message = "%s saiu da equipe (%d/3)." % [String(hero["name"]), team.size()]
	else:
		if team.size() >= 3:
			collection_message = "Equipe cheia (3/3). Toque num herói da equipe para tirar antes."
		else:
			team.append(hero_id)
			collection_message = "%s entrou na equipe (%d/3)." % [String(hero["name"]), team.size()]
	save.data["team"] = team
	_persist()
	show_collection()


# ------------------------------------------------------------------- batalha
func show_battle() -> void:
	battle_generation += 1
	battle = BattleCore.new()
	var team: Array = (save.data["team"] as Array).duplicate()
	while team.size() < 3:
		team.append(String(GameData.STARTING_COMPANION_IDS[
			team.size() % GameData.STARTING_COMPANION_IDS.size()]))
	battle.setup(team.slice(0, 3), GameData.ARENA_ENEMY_IDS.duplicate(),
		int(Time.get_unix_time_from_system()) % 100000000)
	battle_log = ["A batalha começou! A ordem é por velocidade — a seta dourada mostra de quem é a vez."]
	selected_target_uid = ""
	reward_given = false
	battle_busy = false
	_build_battle_screen()
	_refresh_battle()
	var current: Dictionary = battle.current()
	if not current.is_empty() and String(current["team"]) == "enemy":
		_run_enemy_turns()


func _build_battle_screen() -> void:
	var root: Control = _new_screen("batalha")
	_battle_root = root
	var view: Vector2 = get_viewport_rect().size
	# Combatentes em formação sobre o chão (atrás primeiro, frente por cima).
	var ordered: Array = battle.combatants.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["slot"]) > int(b["slot"]))
	for c in ordered:
		var slot: int = int(c["slot"])
		var formation: Array = PLAYER_FORMATION if String(c["team"]) == "player" \
			else ENEMY_FORMATION
		var spot: Array = formation[mini(slot, 2)]
		var feet: Vector2 = Vector2(float(spot[0]) * view.x, float(spot[1]) * view.y)
		var view_node: Control = CombatantView.new()
		view_node.setup(c, float(spot[2]))
		view_node.position = feet - Vector2(CombatantView.VIEW_W * 0.5,
			CombatantView.VIEW_H - 14.0)
		view_node.tapped.connect(_on_enemy_tapped)
		root.add_child(view_node)
		card_nodes[String(c["uid"])] = view_node
	# Fila de turnos no topo, com retratos.
	var queue_panel: PanelContainer = UiKit.panel(Color(0.05, 0.05, 0.13, 0.88),
		Color(1, 1, 1, 0.30), 2, 16, 12, 7)
	root.add_child(_place(queue_panel, view.x * 0.5 - 415, 10, 830, 76))
	var queue_row: HBoxContainer = HBoxContainer.new()
	queue_row.add_theme_constant_override("separation", 8)
	queue_row.alignment = BoxContainer.ALIGNMENT_CENTER
	queue_panel.add_child(queue_row)
	var queue_title: Label = UiKit.label("ORDEM\nDOS TURNOS", 14, UiKit.GOLD, 4)
	queue_row.add_child(queue_title)
	_queue_box = HBoxContainer.new()
	_queue_box.add_theme_constant_override("separation", 6)
	queue_row.add_child(_queue_box)
	_round_label = UiKit.label("RODADA 1", 20, Color.WHITE, 6)
	var round_panel: PanelContainer = UiKit.panel(UiKit.PANEL_BG,
		Color(1, 1, 1, 0.30), 2, 999, 16, 8)
	round_panel.add_child(_round_label)
	root.add_child(_place(round_panel, 18, 16, 168, 46))
	var hint_panel: PanelContainer = UiKit.panel(UiKit.PANEL_BG,
		Color.html("#ff4a4a"), 2, 999, 16, 8)
	hint_panel.add_child(UiKit.label("◎ Toque num inimigo para mirar", 18, Color.WHITE, 4))
	root.add_child(_place(hint_panel, view.x - 348, 96, 330, 44))
	# Registro da batalha (1-2 linhas legíveis).
	var log_panel: PanelContainer = UiKit.panel(Color(0.04, 0.04, 0.10, 0.82),
		Color(1, 1, 1, 0.22), 1, 12, 14, 5)
	root.add_child(_place(log_panel, view.x * 0.5 - 330, view.y - 184, 660, 54))
	_log_label = UiKit.label("", 15, Color(1, 1, 1, 0.96), 3)
	_log_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_log_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_panel.add_child(_log_label)
	# Painel de ações embaixo.
	var action_panel: PanelContainer = PanelContainer.new()
	var action_style: StyleBoxFlat = StyleBoxFlat.new()
	action_style.bg_color = Color(0.05, 0.05, 0.13, 0.94)
	action_style.border_color = UiKit.GOLD
	action_style.border_width_top = 3
	action_style.content_margin_left = 16
	action_style.content_margin_right = 16
	action_style.content_margin_top = 10
	action_style.content_margin_bottom = 10
	action_panel.add_theme_stylebox_override("panel", action_style)
	root.add_child(_place(action_panel, 0, view.y - 124, view.x, 124))
	var action_row: HBoxContainer = HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 14)
	action_panel.add_child(action_row)
	_info_portrait = UiKit.portrait("hero_gokun", 78)
	action_row.add_child(_info_portrait)
	var info_box: VBoxContainer = VBoxContainer.new()
	info_box.custom_minimum_size = Vector2(216, 0)
	info_box.alignment = BoxContainer.ALIGNMENT_CENTER
	info_box.add_theme_constant_override("separation", 0)
	action_row.add_child(info_box)
	_info_title = UiKit.label("VEZ DE", 16, UiKit.GOLD, 4)
	info_box.add_child(_info_title)
	_info_name = UiKit.label("", 29, Color.WHITE, 6)
	info_box.add_child(_info_name)
	_info_hint = UiKit.label("", 15, UiKit.MUTED, 3)
	_info_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_box.add_child(_info_hint)
	_actions_box = HBoxContainer.new()
	_actions_box.add_theme_constant_override("separation", 12)
	_actions_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_row.add_child(_actions_box)


func _ensure_target() -> void:
	var target: Dictionary = battle.get_combatant(selected_target_uid)
	if not target.is_empty() and bool(target["alive"]) \
			and String(target["team"]) == "enemy":
		return
	selected_target_uid = ""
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
	_play_sound("defend", -14.0)
	_refresh_battle()


func _refresh_battle() -> void:
	if battle == null:
		return
	if _battle_root == null:
		_build_battle_screen()
	_ensure_target()
	var current: Dictionary = battle.current()
	var finished: bool = battle.is_finished()
	_round_label.text = "RODADA %d" % int(battle.round_number)
	# Fila de turnos com retratos (primeiro = agora).
	for child in _queue_box.get_children():
		_queue_box.remove_child(child)
		child.queue_free()
	var queue_uids: Array = battle.peek_queue(7)
	for i in queue_uids.size():
		var c: Dictionary = battle.get_combatant(String(queue_uids[i]))
		var is_now: bool = i == 0 and not finished and not battle_busy
		var border: Color = UiKit.GOLD if is_now else (
			Color.html("#3fa7ff") if String(c["team"]) == "player" else Color.html("#ff4a4a"))
		var chip: PanelContainer = UiKit.panel(
			Color(0.18, 0.14, 0.04, 0.95) if is_now else Color(0.08, 0.08, 0.16, 0.9),
			border, 3 if is_now else 2, 12, 5, 4)
		chip.custom_minimum_size = Vector2(98 if is_now else 94, 56)
		var chip_box: VBoxContainer = VBoxContainer.new()
		chip_box.alignment = BoxContainer.ALIGNMENT_CENTER
		chip_box.add_theme_constant_override("separation", 0)
		chip.add_child(chip_box)
		var portrait: TextureRect = UiKit.portrait(String(c["hero_id"]),
			24 if is_now else 26, String(c["team"]) == "enemy")
		portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		chip_box.add_child(portrait)
		var chip_font: int = 12 if is_now else (10 if String(c["name"]).length() > 11 else 11)
		var chip_name: Label = UiKit.label(
			("AGORA\n" if is_now else "") + String(c["name"]),
			chip_font, UiKit.GOLD if is_now else Color.WHITE, 3)
		chip_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		chip_name.clip_text = true
		chip_box.add_child(chip_name)
		_queue_box.add_child(chip)
	# Combatentes: placa, barras, seta de turno, mira.
	for c in battle.combatants:
		var view_node: Control = card_nodes.get(String(c["uid"]))
		if view_node != null and is_instance_valid(view_node):
			view_node.update_state(c,
				String(c["uid"]) == (_acting_uid if battle_busy else String(battle.current_uid)),
				String(c["uid"]) == selected_target_uid,
				finished, String(battle.winner))
			view_node.set_tappable(String(c["team"]) == "enemy" and bool(c["alive"])
				and not finished and not battle_busy)
	# Registro (últimas 2 linhas).
	_log_label.text = "\n".join(battle_log.slice(maxi(0, battle_log.size() - 2)))
	_refresh_action_panel(current, finished)
	if finished and _finish_overlay == null:
		_show_finish_overlay()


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
	_info_name.text = String(shown["name"])
	var target: Dictionary = battle.get_combatant(selected_target_uid)
	if battle_busy:
		_info_hint.text = "Ação acontecendo..."
	elif is_player_turn:
		_info_hint.text = "Alvo: %s\nEscolha uma ação →" % String(target.get("name", "—"))
	else:
		_info_hint.text = "Ele está agindo. Prepare-se!"
	var defs: Array = [
		["basic", "ATAQUE", Color.html("#d96a1e")],
		["special", "ESPECIAL", Color.html("#2563c9")],
		["ultimate", "ULTIMATE", Color.html("#8a3ffc")],
		["defend", "DEFENDER", Color.html("#1e8a7a")],
	]
	for def in defs:
		var kind: String = String(def[0])
		var ability: Dictionary = GameData.ability_for_kind(hero_id, kind)
		var cost: int = int(ability["energy_cost"])
		var energy: int = int(shown["energy"])
		var can_use: bool = is_player_turn and not battle_busy \
			and bool(battle.can_use(String(shown["uid"]), kind)["ok"])
		var desc: String
		match kind:
			"basic":
				desc = "1 alvo • +%d energia" % int(ability["energy_gain"])
			"special", "ultimate":
				var scope: String = "TODOS os inimigos" if String(ability["target"]) == "all_enemies" else "1 alvo"
				desc = "%s • custa %d" % [scope, cost]
				if energy < cost:
					desc = "Faltam %d de energia" % (cost - energy)
			_:
				desc = "Metade do dano • +%d energia" % int(ability["energy_gain"])
		var button: Button = UiKit.big_button("", def[2], 22, 96)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.disabled = not can_use
		var box: VBoxContainer = VBoxContainer.new()
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 0)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var kind_label: Label = UiKit.label(String(def[1]), 15,
			UiKit.GOLD if kind == "ultimate" and energy >= 100 else Color(1, 1, 1, 0.85), 4)
		kind_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(kind_label)
		var tech_label: Label = UiKit.label(
			GameData.technique_name(hero_id, kind), 21, Color.WHITE, 5)
		tech_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tech_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(tech_label)
		var desc_label: Label = UiKit.label(desc, 14, Color(1, 1, 1, 0.92), 4)
		desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(desc_label)
		button.add_child(box)
		button.pressed.connect(func() -> void: _on_player_action(kind))
		_actions_box.add_child(button)


func _show_finish_overlay() -> void:
	var view: Vector2 = get_viewport_rect().size
	var won: bool = String(battle.winner) == "player"
	_finish_overlay = ColorRect.new()
	(_finish_overlay as ColorRect).color = Color(0.02, 0.02, 0.08, 0.55)
	_finish_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_battle_root.add_child(_finish_overlay)
	var panel: PanelContainer = UiKit.panel(Color(0.06, 0.07, 0.17, 0.97),
		UiKit.GOLD if won else Color.html("#ff4a4a"), 3, 24)
	_finish_overlay.add_child(_place(panel, view.x * 0.5 - 300, view.y * 0.30, 600, 270))
	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var result: Label = UiKit.label("VITÓRIA!" if won else "DERROTA", 56,
		UiKit.GOLD if won else Color.html("#ff8a8a"), 10)
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(result)
	var detail: Label = UiKit.label(
		"+%d cristais! Invoque heróis novos ou lute de novo." % GameData.VICTORY_CRYSTALS
		if won else "A arena continua aí. Monte outra equipe e tente de novo.",
		20, Color.WHITE, 4)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(detail)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 14)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(buttons)
	var again: Button = UiKit.big_button("LUTAR DE NOVO", Color.html("#d96a1e"), 23, 62)
	again.custom_minimum_size = Vector2(240, 62)
	again.pressed.connect(show_battle)
	buttons.add_child(again)
	var back: Button = UiKit.big_button("VOLTAR À ARENA", Color.html("#2563c9"), 23, 62)
	back.custom_minimum_size = Vector2(240, 62)
	back.pressed.connect(show_hub)
	buttons.add_child(back)


func _log_events(events: Array) -> void:
	for event in events:
		match String(event.get("type", "")):
			"damage":
				battle_log.append("%s usou %s em %s: %d de dano%s" % [
					String(event["actor_name"]), String(event["technique"]),
					String(event["target_name"]), int(event["amount"]),
					" CRÍTICO!" if bool(event["crit"]) else ""])
			"defend":
				battle_log.append("%s defendeu (+energia, dano pela metade)." % String(event["actor_name"]))
			"defeated":
				battle_log.append("%s caiu!" % String(event["target_name"]))


func _on_player_action(kind: String) -> void:
	if battle == null or battle_busy or battle.is_finished():
		return
	var current: Dictionary = battle.current()
	if current.is_empty() or String(current["team"]) != "player":
		return
	_ensure_target()
	var result: Dictionary = battle.apply_action(String(current["uid"]), kind, selected_target_uid)
	if not bool(result["ok"]):
		battle_log.append("Não deu: " + String(result["error"]))
		_refresh_battle()
		return
	_log_events(result["events"])
	battle_busy = true
	_acting_uid = String(current["uid"])
	_refresh_battle()
	await _play_events_fx(result["events"], kind, battle_generation)
	battle_busy = false
	_acting_uid = ""
	_after_action()


func _after_action() -> void:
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
		await get_tree().create_timer(0.75).timeout
		if battle == null or generation != battle_generation or battle.is_finished():
			break
		current = battle.current()
		if current.is_empty() or String(current["team"]) != "enemy":
			break
		var choice: Dictionary = battle.choose_ai_action(String(current["uid"]))
		var result: Dictionary = battle.apply_action(
			String(current["uid"]), String(choice["kind"]), String(choice["target_uid"]))
		if bool(result["ok"]):
			_log_events(result["events"])
			_acting_uid = String(current["uid"])
			_refresh_battle()
			await _play_events_fx(result["events"], String(choice["kind"]), generation)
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
	await get_tree().create_timer(seconds).timeout
	return battle != null and generation == battle_generation


## Coreografia visual de uma ação já resolvida pelo núcleo: animação do
## ator, projétil/raio, impacto com número de dano, dano/derrota no alvo.
## Só desenha; a regra já foi aplicada por battle_core.
func _play_events_fx(events: Array, kind: String, generation: int) -> void:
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
	if kind == "defend":
		vfx.aura_burst(actor_node.feet_global(), Color.html("#7fd4ff"), 20)
		vfx.ring(actor_node.feet_global(), Color.html("#7fd4ff"), 90.0, 5.0, 0.4)
		_play_sound("defend")
		await _wait_fx(0.45, generation)
		return
	var damage_events: Array = []
	var defeated_uids: Array = []
	for event in events:
		if String(event.get("type", "")) == "damage":
			damage_events.append(event)
		elif String(event.get("type", "")) == "defeated":
			defeated_uids.append(String(event["target_uid"]))
	if damage_events.is_empty():
		return
	var power: int = 1 if kind == "basic" else (2 if kind == "special" else 3)
	var anim_name: String = "attack" if kind == "basic" else kind
	if kind == "ultimate":
		_play_sound("special", -8.0)
		vfx.show_cutin(actor_node.sprite_frames(), actor_node.axis(),
			actor_node.sprite_scale(), actor_node.is_flipped(),
			String(actor.get("name", "")), GameData.technique_name(hero_id, "ultimate"),
			color, 1.05)
		while vfx.cutin_active():
			if not await _wait_fx(0.05, generation):
				vfx.skip_cutin()
				return
		_play_sound("ultimate")
	elif kind == "special":
		_play_sound("special")
	if power >= 2:
		vfx.aura_burst(actor_node.feet_global(), color, 30 if power == 3 else 20)
		vfx.ring(actor_node.feet_global(), color, 105.0, 6.0, 0.45)
	var raw_duration: float = HeroSprites.animation_duration(
		HeroSprites.base_for(hero_id), anim_name)
	var target_duration: float = 0.55 if power == 1 else (0.85 if power == 2 else 1.15)
	var speed_scale: float = clampf(raw_duration / target_duration, 0.85, 2.4)
	var anim_duration: float = actor_node.play_anim(anim_name, speed_scale)
	if kind == "basic":
		actor_node.lunge(direction, 72.0, clampf(anim_duration, 0.3, 0.6))
		if not await _wait_fx(anim_duration * 0.55, generation):
			return
	else:
		if not await _wait_fx(anim_duration * 0.45, generation):
			return
		var from_pos: Vector2 = actor_node.center_global() + Vector2(direction * 52.0, -18.0)
		for event in damage_events:
			var target_node: Control = card_nodes.get(String(event["target_uid"]))
			if target_node != null and is_instance_valid(target_node):
				var to_pos: Vector2 = target_node.center_global()
				if kind == "ultimate":
					vfx.beam(from_pos, to_pos, color, 50.0, 0.5)
				vfx.projectile(from_pos, to_pos, color, 0.3)
		if not await _wait_fx(0.32, generation):
			return
	for event in damage_events:
		var target_node: Control = card_nodes.get(String(event["target_uid"]))
		if target_node == null or not is_instance_valid(target_node):
			continue
		vfx.impact(target_node.center_global() + Vector2(0, -8), color, power,
			int(event["amount"]), bool(event["crit"]))
		target_node.flash_hit(direction)
		if not defeated_uids.has(String(event["target_uid"])):
			target_node.play_anim("hurt")
	if kind == "basic":
		_play_sound("impact")
	if not await _wait_fx(0.3, generation):
		return
	for uid in defeated_uids:
		var target_node: Control = card_nodes.get(String(uid))
		if target_node != null and is_instance_valid(target_node):
			target_node.play_anim("defeat")
			target_node.set_ult_ready(false)
	if not await _wait_fx(0.32, generation):
		return
	if is_instance_valid(actor_node) and bool(actor.get("alive", true)):
		actor_node.play_anim("idle")
	for event in damage_events:
		var target_node: Control = card_nodes.get(String(event["target_uid"]))
		if target_node != null and is_instance_valid(target_node) \
				and not defeated_uids.has(String(event["target_uid"])):
			target_node.play_anim("idle")


func _finish_battle() -> void:
	if reward_given:
		return
	reward_given = true
	_play_sound("victory" if String(battle.winner) == "player" else "defeat")
	if String(battle.winner) == "player":
		save.data["wins"] = int(save.data["wins"]) + 1
		save.data["crystals"] = int(save.data["crystals"]) + GameData.VICTORY_CRYSTALS
	else:
		save.data["losses"] = int(save.data["losses"]) + 1
	_persist()
