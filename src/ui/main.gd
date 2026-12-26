extends Control
## Telas da v0.1: escolha 1 de 3 -> hub -> batalha 3x3 / invocação / créditos.
## A tela so DESENHA o estado e manda intencao para o nucleo
## (battle_core/summon_core). Regra de jogo não mora aqui.
##
## Orientacao (web fora do Muse, regra do Felipe): retrato mostra aviso
## para virar o celular; paisagem joga em tela cheia. SEM rotacao de 90 graus.
## Sprites dos 3 iniciais aprovados pelo Felipe em 26/12/2026 ("Padroniza"):
## altura-alvo 180 px, ancora nos pes (hero_sprites.gd). VFX exagerado com
## pooling/teto (vfx.gd, isentado de aprovacao previa) e sons procedurais.

const GameData = preload("res://src/data/game_data.gd")
const BattleCore = preload("res://src/core/battle_core.gd")
const SummonCore = preload("res://src/core/summon_core.gd")
const SaveData = preload("res://src/core/save_data.gd")
const PlaceholderScene: PackedScene = preload("res://scenes/hero_placeholder.tscn")
const HeroSprites = preload("res://src/ui/hero_sprites.gd")
const VfxScript = preload("res://src/ui/vfx.gd")
const SoundSynth = preload("res://src/ui/sound_synth.gd")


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
var card_nodes: Dictionary = {} # uid -> visual do combatente na batalha atual
var audio_players: Array = []
var audio_streams: Dictionary = {}
var reduce_fx: bool = false


func _ready() -> void:
	summon_core.setup(int(Time.get_unix_time_from_system()) % 100000000)
	save.load_from_file()
	var bg: ColorRect = ColorRect.new()
	bg.color = Color.html("#10101e")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	screen_root = Control.new()
	screen_root.set_anchors_preset(Control.PRESET_FULL_RECT)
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
	# Retrato: aviso para virar o celular. Paisagem: jogo normal.
	var size: Vector2 = get_viewport_rect().size
	orientation_overlay.visible = size.y > size.x


func _input(event: InputEvent) -> void:
	# Cut-in de ultimate e pulavel: clique/toque/tecla pula sem travar.
	if vfx != null and vfx.cutin_active():
		if (event is InputEventMouseButton and event.pressed) \
				or (event is InputEventKey and event.pressed) \
				or (event is InputEventScreenTouch and event.pressed):
			vfx.skip_cutin()
	# Web: tela cheia no primeiro toque (navegador exige gesto do usuario).
	if fullscreen_tried or not OS.has_feature("web"):
		return
	if event is InputEventMouseButton and event.pressed:
		fullscreen_tried = true
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _make_orientation_overlay() -> Control:
	var overlay: ColorRect = ColorRect.new()
	overlay.color = Color.html("#10101e")
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var label: Label = _label("Vire o celular\n\nO jogo e jogado deitado (paisagem).", 36)
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	overlay.add_child(label)
	overlay.visible = false
	return overlay


# ------------------------------------------------------------------ helpers
func _clear_screen() -> void:
	for child in screen_root.get_children():
		screen_root.remove_child(child)
		child.queue_free()


func _label(text: String, font_size: int = 20) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color.html("#f2f2f7"))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _button(text: String, font_size: int = 22) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 56)
	button.add_theme_font_size_override("font_size", font_size)
	return button


func _placeholder(hero_id: String, min_size: Vector2 = Vector2(170, 215),
		flip: bool = false, display_scale: float = 1.0) -> Control:
	var node: Control = PlaceholderScene.instantiate()
	node.display_scale = display_scale
	node.custom_minimum_size = min_size
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.set_hero(GameData.get_hero(hero_id), flip)
	return node


# ---------------------------------------------------------------------- audio
## Sons 100% procedurais gerados em runtime (sound_synth.gd, porte de
## v0.1/gerar-sons.py), sem arquivos .wav nem fonte externa.
## Pool pequeno de players reutilizados.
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


func _screen_box() -> VBoxContainer:
	_clear_screen()
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	screen_root.add_child(margin)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)
	return box


func _persist() -> void:
	save.save_to_file()


# ------------------------------------------------------------ escolha 1 de 3
func show_choice() -> void:
	battle_generation += 1
	var box: VBoxContainer = _screen_box()
	var title: Label = _label("RPG ANIME - Lendas em Turnos", 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var sub: Label = _label("Heróis de varios mundos reunidos numa arena contra chefões cada vez mais fortes. Escolha seu primeiro herói (os outros dois podem vir depois na invocação):", 20)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(row)
	for hero_id in GameData.STARTER_IDS:
		var hero: Dictionary = GameData.get_hero(String(hero_id))
		var card: VBoxContainer = VBoxContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_constant_override("separation", 8)
		row.add_child(card)
		card.add_child(_placeholder(String(hero_id), Vector2(200, 248)))
		var info: Label = _label("%s - %s\nHP %d  ATK %d  DEF %d  VEL %d\n%s" % [
			String(hero["name"]), GameData.rarity_name(String(hero["rarity"])),
			int(hero["hp"]), int(hero["atk"]), int(hero["def"]), int(hero["speed"]),
			String(hero["description"])], 18)
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(info)
		var choose: Button = _button("Escolher " + String(hero["name"]))
		var picked: String = String(hero_id)
		choose.pressed.connect(func() -> void: _on_choose_starter(picked))
		card.add_child(choose)
	var credits_line: Label = _label("Jogo de fa gratuito. Sprites creditados: Griever80, YOUKAI e ikaruga (detalhes na tela de créditos do hub).", 15)
	credits_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(credits_line)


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
	var box: VBoxContainer = _screen_box()
	box.add_child(_label("Arena - monte sua equipe, fique forte e suba", 34))
	box.add_child(_label("Cristais: %d    Vitórias: %d    Derrotas: %d    Heróis: %d" % [
		int(save.data["crystals"]), int(save.data["wins"]), int(save.data["losses"]),
		(save.data["roster"] as Array).size()], 22))
	box.add_child(_label("Sua equipe:", 22))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	for hero_id in save.data["team"]:
		var hero: Dictionary = GameData.get_hero(String(hero_id))
		var card: VBoxContainer = VBoxContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(card)
		card.add_child(_placeholder(String(hero_id), Vector2(170, 188)))
		var info: Label = _label("%s (%s)" % [String(hero["name"]), GameData.rarity_name(String(hero["rarity"]))], 18)
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(info)
	var battle_button: Button = _button("Batalha 3x3 na arena", 26)
	battle_button.pressed.connect(show_battle)
	box.add_child(battle_button)
	var summon_button: Button = _button("Invocação (elenco na sorte)", 26)
	summon_button.pressed.connect(show_summon)
	box.add_child(summon_button)
	var team_button: Button = _button("Montar equipe com os 3 mais raros", 20)
	team_button.custom_minimum_size = Vector2(0, 44)
	team_button.pressed.connect(_on_best_team)
	box.add_child(team_button)
	var credits_button: Button = _button("Créditos dos sprites", 20)
	credits_button.custom_minimum_size = Vector2(0, 44)
	credits_button.pressed.connect(show_credits)
	box.add_child(credits_button)
	var reduce_toggle: CheckBox = CheckBox.new()
	reduce_toggle.text = "Reduzir shake, flash e partículas"
	reduce_toggle.button_pressed = reduce_fx
	reduce_toggle.add_theme_font_size_override("font_size", 19)
	reduce_toggle.toggled.connect(func(pressed: bool) -> void:
		reduce_fx = pressed
		vfx.reduce_fx = pressed
		save.data["reduce_fx"] = pressed
		_persist())
	box.add_child(reduce_toggle)
	box.add_child(_label("v0.1: sprites aprovados e padronizados (180 px, ancora nos pes), VFX exagerado e sons procedurais.", 15))


func _on_best_team() -> void:
	var roster: Array = (save.data["roster"] as Array).duplicate()
	roster.sort_custom(func(a: Variant, b: Variant) -> bool:
		var ra: int = GameData.rarity_index(String(GameData.get_hero(String(a))["rarity"]))
		var rb: int = GameData.rarity_index(String(GameData.get_hero(String(b))["rarity"]))
		return ra > rb)
	save.data["team"] = roster.slice(0, mini(3, roster.size()))
	_persist()
	show_hub()


# ------------------------------------------------------------------- créditos
func show_credits() -> void:
	battle_generation += 1
	var box: VBoxContainer = _screen_box()
	box.add_child(_label("Créditos", 36))
	box.add_child(_label("RPG ANIME - Lendas em Turnos é um jogo de fã, gratuito e sem monetização. Os nomes dos heróis no jogo são fictícios.", 20))
	box.add_child(_label("Sprites dos heróis iniciais (packs MUGEN de fã, animações aprovadas e padronizadas em altura/âncora):", 20))
	box.add_child(_label("- Gokun: sprite de Griever80 (pack JUS/chibi, 2006).", 20))
	box.add_child(_label("- Naruko: sprite de YOUKAI (pack naruto-kun).", 20))
	box.add_child(_label("- Ichirō: sprite de ikaruga (pack de espadachim, 2018).", 20))
	box.add_child(_label("Heróis genéricos e inimigos da arena reusam esses conjuntos com recolor/paleta sombria. Efeitos visuais e sons são próprios/procedurais do projeto. Detalhes e fontes em v0.1/CREDITOS-SPRITES.md.", 18))
	var back: Button = _button("Voltar", 20)
	back.pressed.connect(show_hub)
	box.add_child(back)


# ------------------------------------------------------------------ invocação
func show_summon() -> void:
	battle_generation += 1
	var box: VBoxContainer = _screen_box()
	box.add_child(_label("Invocação - elenco na sorte", 34))
	box.add_child(_label("Cristais: %d    Custo: %d por invocação (cristal so jogando, sem dinheiro real)" % [
		int(save.data["crystals"]), GameData.SUMMON_COST_CRYSTALS], 20))
	var chances: String = "Chances:  "
	for rarity in GameData.RARITY_ORDER:
		chances += "%s %s%%   " % [GameData.rarity_name(String(rarity)),
			str(int(GameData.RARITIES[rarity]["chance"]))]
	box.add_child(_label(chances, 20))
	var pity: Dictionary = save.data["pity"]
	box.add_child(_label("Garantias (pity): Raro+ em no maximo %d  |  Mítico+ em no maximo %d  |  Lendário em no maximo %d   (invocações feitas: %d)" % [
		SummonCore.pity_remaining(pity, "raro"),
		SummonCore.pity_remaining(pity, "mitico"),
		SummonCore.pity_remaining(pity, "lendario"),
		int(pity.get("total_summons", 0))], 20))
	if not last_summon_result.is_empty():
		var hero: Dictionary = GameData.get_hero(String(last_summon_result["hero_id"]))
		var row: HBoxContainer = HBoxContainer.new()
		box.add_child(row)
		var summon_ph: Control = _placeholder(String(last_summon_result["hero_id"]), Vector2(220, 230))
		summon_ph.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		summon_ph.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(summon_ph)
		var note: String = "Veio: %s (%s)" % [String(hero["name"]), GameData.rarity_name(String(last_summon_result["rarity"]))]
		if bool(last_summon_result.get("duplicate", false)):
			note += "\nDuplicata: virou fragmento dele (total %d). 10 fragmentos = 1 estrela (futuro)." % int(last_summon_result.get("fragments_total", 0))
		if String(last_summon_result.get("pity_triggered", "")) != "":
			note += "\nGarantia de pity acionada: " + GameData.rarity_name(String(last_summon_result["pity_triggered"])) + "+"
		note += "\nPortal na cor da classe: cinza, verde, azul, roxo ou dourado."
		var note_label: Label = _label(note, 22)
		note_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(note_label)
	var summon_button: Button = _button("Invocar (%d cristais)" % GameData.SUMMON_COST_CRYSTALS, 26)
	summon_button.disabled = int(save.data["crystals"]) < GameData.SUMMON_COST_CRYSTALS
	summon_button.pressed.connect(_on_summon)
	box.add_child(summon_button)
	var back: Button = _button("Voltar", 20)
	back.pressed.connect(show_hub)
	box.add_child(back)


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
	# Portal de invocação na cor da classe (suspense antes da revelacao).
	var rarity: String = String(result["rarity"])
	var portal_color: Color = Color.html(String(GameData.RARITIES[rarity]["color"]))
	var view: Vector2 = get_viewport_rect().size
	_play_sound("summon")
	vfx.portal(Vector2(view.x * 0.5, view.y * 0.72), portal_color, rarity == "lendario")


# ------------------------------------------------------------------- batalha
func show_battle() -> void:
	battle_generation += 1
	battle = BattleCore.new()
	var team: Array = (save.data["team"] as Array).duplicate()
	while team.size() < 3:
		team.append(String(GameData.STARTING_COMPANION_IDS[team.size() % GameData.STARTING_COMPANION_IDS.size()]))
	battle.setup(team.slice(0, 3), GameData.ARENA_ENEMY_IDS.duplicate(),
		int(Time.get_unix_time_from_system()) % 100000000)
	battle_log = ["A batalha começou! Ordem por velocidade."]
	selected_target_uid = ""
	reward_given = false
	battle_busy = false
	_refresh_battle()


func _style_bar(bar: ProgressBar, fill_color: Color) -> void:
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.08, 0.13)
	bg.corner_radius_top_left = 4
	bg.corner_radius_top_right = 4
	bg.corner_radius_bottom_left = 4
	bg.corner_radius_bottom_right = 4
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.corner_radius_top_left = 4
	fill.corner_radius_top_right = 4
	fill.corner_radius_bottom_left = 4
	fill.corner_radius_bottom_right = 4
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)


func _combatant_card(c: Dictionary, is_current: bool) -> VBoxContainer:
	var card: VBoxContainer = VBoxContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_constant_override("separation", 4)
	var marker: String = ">> " if is_current else ""
	var title: Label = _label(marker + String(c["name"]) + (" <<" if is_current else ""), 18)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(title)
	var is_enemy: bool = String(c["team"]) == "enemy"
	var ph: Control = _placeholder(String(c["hero_id"]), Vector2(150, 205), is_enemy, 0.85)
	card.add_child(ph)
	card_nodes[String(c["uid"])] = ph
	# Estado visual: caido = derrota; fim de batalha = vitoria dos vivos do
	# lado vencedor; ultimate pronto (100) = aura subindo.
	ph.set_ult_ready(bool(c["alive"]) and int(c["energy"]) >= 100
		and not battle.is_finished())
	if not bool(c["alive"]):
		ph.play_anim("defeat")
	elif battle.is_finished() and String(battle.winner) == String(c["team"]):
		ph.play_anim("victory")
	var hp_bar: ProgressBar = ProgressBar.new()
	hp_bar.min_value = 0
	hp_bar.max_value = int(c["max_hp"])
	hp_bar.value = int(c["hp"])
	hp_bar.custom_minimum_size = Vector2(0, 22)
	hp_bar.show_percentage = false
	_style_bar(hp_bar, Color.html("#43d17c"))
	card.add_child(hp_bar)
	card.add_child(_label("HP %d/%d%s" % [int(c["hp"]), int(c["max_hp"]),
		"  [DEFENDENDO]" if bool(c["defending"]) else ""], 15))
	var energy_bar: ProgressBar = ProgressBar.new()
	energy_bar.min_value = 0
	energy_bar.max_value = 100
	energy_bar.value = int(c["energy"])
	energy_bar.custom_minimum_size = Vector2(0, 16)
	energy_bar.show_percentage = false
	_style_bar(energy_bar, Color.html("#3fa7ff"))
	card.add_child(energy_bar)
	card.add_child(_label("Energia %d/100" % int(c["energy"]), 15))
	if String(c["team"]) == "enemy" and bool(c["alive"]) and not battle.is_finished():
		var target_button: Button = _button(
			"ALVO" if selected_target_uid == String(c["uid"]) else "Mirar neste", 16)
		target_button.custom_minimum_size = Vector2(0, 40)
		var uid: String = String(c["uid"])
		target_button.pressed.connect(func() -> void:
			if battle_busy:
				return
			selected_target_uid = uid
			_refresh_battle())
		card.add_child(target_button)
	return card


func _refresh_battle() -> void:
	if battle == null:
		return
	card_nodes.clear()
	var box: VBoxContainer = _screen_box()
	var queue_names: Array = []
	for uid in battle.peek_queue(8):
		queue_names.append(String(battle.get_combatant(String(uid))["name"]))
	box.add_child(_label("Rodada %d   Fila de turnos: %s" % [
		int(battle.round_number), " > ".join(queue_names)], 19))
	var arena: HBoxContainer = HBoxContainer.new()
	arena.add_theme_constant_override("separation", 10)
	arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(arena)
	for team in ["player", "enemy"]:
		var column: VBoxContainer = VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", 6)
		arena.add_child(column)
		column.add_child(_label("Sua equipe" if team == "player" else "Inimigos da arena", 20))
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		column.add_child(row)
		for c in battle.combatants:
			if String(c["team"]) == team:
				row.add_child(_combatant_card(c, String(c["uid"]) == String(battle.current_uid)))
	var log_label: Label = _label("\n".join(battle_log.slice(maxi(0, battle_log.size() - 3))), 17)
	box.add_child(log_label)
	if battle.is_finished():
		var won: bool = String(battle.winner) == "player"
		box.add_child(_label("VITÓRIA! +%d cristais" % GameData.VICTORY_CRYSTALS if won else "DERROTA. Tente de novo, a arena continua ai.", 30))
		var again: Button = _button("Lutar de novo", 24)
		again.pressed.connect(show_battle)
		box.add_child(again)
		var back: Button = _button("Voltar para a arena (hub)", 20)
		back.pressed.connect(show_hub)
		box.add_child(back)
		return
	var current: Dictionary = battle.current()
	var actions: HBoxContainer = HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	box.add_child(actions)
	if String(current.get("team", "")) == "player" and not battle_busy:
		var hero_id: String = String(current["hero_id"])
		var defs: Array = [
			["basic", "%s (+25)" % GameData.technique_name(hero_id, "basic")],
			["special", "%s (especial)" % GameData.technique_name(hero_id, "special")],
			["ultimate", "%s (ULTIMATE)" % GameData.technique_name(hero_id, "ultimate")],
			["defend", "Defender (+20)"],
		]
		for def in defs:
			var kind: String = String(def[0])
			var ability: Dictionary = GameData.ability_for_kind(hero_id, kind)
			var label_text: String = String(def[1])
			if int(ability["energy_cost"]) > 0:
				label_text += " [%d]" % int(ability["energy_cost"])
			var action_button: Button = _button(label_text, 18)
			action_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			action_button.disabled = not bool(battle.can_use(String(current["uid"]), kind)["ok"])
			action_button.pressed.connect(func() -> void: _on_player_action(kind))
			actions.add_child(action_button)
	else:
		var wait_label: Label = _label("Animando..." if battle_busy
			else "Turno do inimigo: %s..." % String(current.get("name", "")), 20)
		wait_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		wait_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		actions.add_child(wait_label)


func _log_events(events: Array) -> void:
	for event in events:
		match String(event.get("type", "")):
			"damage":
				battle_log.append("%s usou %s em %s: %d de dano%s (HP %d/%d)" % [
					String(event["actor_name"]), String(event["technique"]),
					String(event["target_name"]), int(event["amount"]),
					" CRÍTICO!" if bool(event["crit"]) else "",
					int(event["target_hp"]), int(event["target_max_hp"])])
			"defend":
				battle_log.append("%s defendeu (+energia, dano pela metade)." % String(event["actor_name"]))
			"defeated":
				battle_log.append("%s caiu!" % String(event["target_name"]))


func _on_player_action(kind: String) -> void:
	if battle == null or battle_busy or battle.is_finished():
		return
	var current: Dictionary = battle.current()
	var result: Dictionary = battle.apply_action(String(current["uid"]), kind, selected_target_uid)
	if not bool(result["ok"]):
		battle_log.append("Não deu: " + String(result["error"]))
		_refresh_battle()
		return
	_log_events(result["events"])
	battle_busy = true
	await _play_events_fx(result["events"], kind, battle_generation)
	battle_busy = false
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
		await get_tree().create_timer(0.7).timeout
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
			await _play_events_fx(result["events"], String(choice["kind"]), generation)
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


## Coreografia visual de uma acao ja resolvida pelo nucleo: animacao do
## ator, projetil/raio, impacto com numero de dano, dano/derrota no alvo.
## So desenha; a regra ja foi aplicada por battle_core.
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
		vfx.ring(actor_node.feet_global(), Color.html("#7fd4ff"), 80.0, 5.0, 0.4)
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
		vfx.ring(actor_node.feet_global(), color, 95.0, 6.0, 0.45)
	var raw_duration: float = HeroSprites.animation_duration(
		HeroSprites.base_for(hero_id), anim_name)
	var target_duration: float = 0.55 if power == 1 else (0.85 if power == 2 else 1.15)
	var speed_scale: float = clampf(raw_duration / target_duration, 0.85, 2.4)
	var anim_duration: float = actor_node.play_anim(anim_name, speed_scale)
	if kind == "basic":
		actor_node.lunge(direction, 58.0, clampf(anim_duration, 0.3, 0.6))
		if not await _wait_fx(anim_duration * 0.55, generation):
			return
	else:
		if not await _wait_fx(anim_duration * 0.45, generation):
			return
		var from_pos: Vector2 = actor_node.center_global() + Vector2(direction * 46.0, -18.0)
		for event in damage_events:
			var target_node: Control = card_nodes.get(String(event["target_uid"]))
			if target_node != null and is_instance_valid(target_node):
				var to_pos: Vector2 = target_node.center_global()
				if kind == "ultimate":
					vfx.beam(from_pos, to_pos, color, 46.0, 0.5)
				vfx.projectile(from_pos, to_pos, color, 0.3)
		if not await _wait_fx(0.32, generation):
			return
	# Impactos (simultaneos em area, como o nucleo resolveu).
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
