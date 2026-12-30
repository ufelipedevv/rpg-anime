extends Control
## Combatente na arena (v0.2): sprite GRANDE sobre o chão, placa com nome +
## classe, barras grossas de HP/energia com número dentro, seta animada +
## anel dourado de quem é o turno e mira vermelha clara no alvo.
## Tocar no inimigo mira nele (sem botão "Mirar neste").
## Só apresentação: quem decide turno/alvo/dano é o battle_core via main.gd.

signal tapped(uid: String)

const GameData = preload("res://src/data/game_data.gd")
const UiKit = preload("res://src/ui/ui_kit.gd")
const PixelKit = preload("res://src/ui/pixel_kit.gd")
const PlaceholderScene: PackedScene = preload("res://scenes/hero_placeholder.tscn")

const VIEW_W: float = 196.0
const VIEW_H: float = 352.0 # v1.8: placa compacta, fora do corpo dos vizinhos
const ARROW_ZONE: float = 28.0
# Rodada 1 (Game Tester): a placa antiga era montada em containers e
# a altura minima da VT323 inflava 184x88 p/ ~230x127 -- caixa preta
# enorme sobre a cabeca de todos. Agora o layout interno e absoluto
# (sem container), tamanho exato e deterministico: 188x78.
const PLATE_H: float = 84.0 # nome/nivel + HP + energia/FRACO
const PLATE_W: float = 188.0 # estreita: nao cai sobre o sprite do vizinho
const NAME_AVAIL_W: float = 124.0 # nome a esquerda, nivel a direita

var uid: String = ""
var hero_id: String = ""
var is_enemy: bool = false
var _is_current: bool = false
var _is_target: bool = false
var _alive: bool = true
var _t: float = 0.0

var _hero_node: Control
var _plate: PanelContainer
var _name_label: Label
var _hp_bar: Control
var _energy_bar: Control
var _tag_label: Label # "ALVO" / "DEFESA" / "CAÍDO"
var _status_row: HBoxContainer # chips de status ativo (v0.4)
var _shield_active: bool = false
var _is_elite: bool = false # Torre Infinita: mini-elite/chefao de marco
var _elite_label: Label = null
var _weak_chip: Panel = null # Panel (nao container): tamanho exato
var _plate_visible: bool = true
var _plate_z: int = 10
var _plate_h: float = PLATE_H
var _hero_home_pos: Vector2 = Vector2.ZERO # posicao original do corpo (v1.1)
var _approach_tween: Tween = null
var _moved: bool = false


func _init() -> void:
	custom_minimum_size = Vector2(VIEW_W, VIEW_H)
	size = Vector2(VIEW_W, VIEW_H)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(combatant: Dictionary, display_scale: float) -> void:
	uid = String(combatant["uid"])
	hero_id = String(combatant["hero_id"])
	# Ordem das placas: frente acima de tras (nome da frente nunca
	# atras do chip FRACO de tras), todas acima dos corpos.
	_plate_z = 12 if int(combatant.get("slot", 0)) == 0 else 10
	is_enemy = String(combatant["team"]) == "enemy"
	_is_elite = bool(combatant.get("elite", false))
	var hero: Dictionary = GameData.get_hero(hero_id)
	# Forma evoluida (50+50+50 cartas): sprite da transformação.
	var form_base: String = String(combatant.get("form_base", ""))
	if form_base != "":
		hero = hero.duplicate(true)
		hero["sprite_base"] = form_base
	# Sprite grande ancorado nos pés (placeholder aprovado).
	# Elite: faixa ELITE sobre a borda da placa, sem crescer a placa
	# (v1.7: placa mais alta cobria o FRACO dos vizinhos de tras).
	_plate_h = PLATE_H
	size = Vector2(VIEW_W, VIEW_H)
	custom_minimum_size = size
	_hero_node = PlaceholderScene.instantiate()
	_hero_node.display_scale = display_scale
	_hero_node.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_hero_node.position = Vector2(0, ARROW_ZONE + _plate_h)
	_hero_node.size = Vector2(VIEW_W, size.y - ARROW_ZONE - _plate_h)
	_hero_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_home_pos = _hero_node.position
	add_child(_hero_node)
	_hero_node.set_hero(hero, is_enemy)
	# Placa compacta (Rodada 1): layout ABSOLUTO dentro de um filho
	# de tamanho exato -- container + altura minima da VT323 inflava
	# a placa p/ ~127px e cobria cabeca/HP. 188x84 fixos:
	#   linha 1: nome (esq.) + nivel (dir., ouro)
	#   linha 2: barra de HP com numero sobre placa escura
	#   linha 3: energia (esq.) + chip FRACO (dir.)
	_plate = UiKit.panel(Color(0.02, 0.045, 0.09, 0.90),
		UiKit.rarity_color(String(hero["rarity"])), 2, 8, 6, 6)
	_plate.position = Vector2((VIEW_W - PLATE_W) * 0.5, ARROW_ZONE)
	_plate.size = Vector2(PLATE_W, _plate_h)
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.clip_contents = true
	# Placas sempre acima dos corpos (v1.7), frente acima de tras.
	_plate.z_as_relative = false
	_plate.z_index = _plate_z
	add_child(_plate)
	if _is_elite:
		_elite_label = UiKit.label("★ ELITE", 14, Color.html("#ffb02e"), 5, true)
		_elite_label.position = Vector2(VIEW_W * 0.5 - 45.0, ARROW_ZONE - 24.0)
		_elite_label.size = Vector2(90, 24)
		_elite_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_elite_label.z_as_relative = false
		_elite_label.z_index = _plate_z + 2
		add_child(_elite_label)
	var inner: Control = Control.new()
	inner.custom_minimum_size = Vector2(PLATE_W - 12.0, PLATE_H - 12.0)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(inner)
	var relic_icon: String = ""
	var relic_id: String = String(combatant.get("relic_id", ""))
	if GameData.RELICS.has(relic_id):
		relic_icon = " " + String(GameData.RELICS[relic_id]["icon"])
	var evo_tier: int = int(combatant.get("evolution_tier", 0))
	var form_name: String = String(combatant.get("form_name", ""))
	# Nome curto da forma p/ caber na placa sem truncar.
	for pair in [["Super Saiyajin Fúria", "SSJ Fúria"],
			["Super Saiyajin 3", "SSJ3"], ["Super Saiyajin", "SSJ"],
			["Azul Evoluído", "Azul Evo"], ["Hollow Supremo", "Hollow"],
			["Manto Akatsuki", "Akatsuki"], ["Modo Assalto", "Assalto"],
			["Velocidade Divina", "Vel. Divina"]]:
		form_name = form_name.replace(String(pair[0]), String(pair[1]))
	# Sufixo curto (Rodada 2: "Gokun SSJ3 Evo 3" truncava p/
	# "Gokun SSJ3 Evo :" na placa de 124px).
	_name_label = UiKit.label("%s%s%s" % [
		form_name if form_name != "" else GameData.short_name(hero_id),
		relic_icon, " ★%d" % evo_tier if evo_tier > 0 else ""],
		16, Color.WHITE, 3, false)
	_fit_name_label()
	_name_label.clip_text = true
	_name_label.position = Vector2(2, -8)
	_name_label.size = Vector2(NAME_AVAIL_W, 26)
	_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	inner.add_child(_name_label)
	var level_label: Label = UiKit.label("Nv %d" % int(combatant.get("level", 1)),
		15, UiKit.GOLD, 3, false)
	level_label.position = Vector2(PLATE_W - 64.0, -8)
	level_label.size = Vector2(50, 26)
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	level_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	inner.add_child(level_label)
	_hp_bar = UiKit.stat_bar(int(combatant["hp"]), int(combatant["max_hp"]),
		UiKit.hp_color(1.0), 20.0, "", 13)
	_hp_bar.position = Vector2(0, 24)
	_hp_bar.size = Vector2(PLATE_W - 12.0, 20)
	inner.add_child(_hp_bar)
	_energy_bar = UiKit.stat_bar(int(combatant["energy"]), 100,
		Color.html("#3fa7ff"), 16.0, "", 11)
	_energy_bar.position = Vector2(0, 48)
	_energy_bar.size = Vector2(78, 16)
	inner.add_child(_energy_bar)
	# Fraqueza legivel num relance: elemento que bate neste.
	var my_element: String = String(combatant.get("element",
		hero.get("element", "terra")))
	var weak_to: String = ""
	for element_id in GameData.ELEMENTS:
		if String(GameData.ELEMENTS[element_id].get("beats", "")) == my_element:
			weak_to = String(element_id)
	if weak_to != "":
		_weak_chip = Panel.new()
		_weak_chip.add_theme_stylebox_override("panel", UiKit.panel_style(
			Color(0.10, 0.03, 0.03, 0.92),
			UiKit.element_color(weak_to), 2, 0, 2, 1))
		_weak_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_weak_chip.clip_contents = true
		_weak_chip.position = Vector2(82, 46)
		_weak_chip.size = Vector2(94, 20)
		inner.add_child(_weak_chip)
		var weak_label: Label = UiKit.label(
			"FRACO: %s" % GameData.element_name(weak_to).to_upper(),
			11, Color.WHITE, 2, false)
		weak_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		weak_label.offset_top = -10.0
		weak_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		weak_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		weak_label.clip_text = true
		_weak_chip.add_child(weak_label)
	_status_row = HBoxContainer.new()
	_status_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_status_row.add_theme_constant_override("separation", 5)
	# Status junto aos pes, acima da tag (v1.9): no topo cobria
	# tronco/cabeca; no chao le-se sem esconder o personagem.
	_status_row.position = Vector2(0, size.y - 74.0)
	_status_row.size = Vector2(VIEW_W, 22)
	_status_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_row.z_as_relative = false
	_status_row.z_index = _plate_z + 1
	add_child(_status_row)
	_tag_label = UiKit.label("", 16, Color.html("#ff5a5a"), 6)
	# Tag junto aos pes (v1.7): no topo ela caia sobre o chip FRACO
	# da fileira de tras (ALVO sobre FRACO: VENTO na captura 16:9).
	_tag_label.position = Vector2(6, size.y - 46.0)
	_tag_label.size = Vector2(VIEW_W - 12, 24)
	_tag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tag_label.z_as_relative = false
	_tag_label.z_index = _plate_z + 2
	add_child(_tag_label)
	# (Faixa ELITE dentro da placa, ver setup acima; anel laranja no
	# chao e borda laranja completam o destaque do mini-elite.)
	mouse_filter = Control.MOUSE_FILTER_STOP if is_enemy else Control.MOUSE_FILTER_IGNORE
	update_state(combatant, false, false, false, "")


## Encolhe a fonte do nome (16 -> minimo 12) ate o texto caber
## inteiro em NAME_AVAIL_W; nome curto fica no tamanho maior.
func _fit_name_label() -> void:
	var font: Font = _name_label.get_theme_font("font")
	if font == null:
		return
	var req: int = 16
	while req > 12 and font.get_string_size(_name_label.text,
			HORIZONTAL_ALIGNMENT_LEFT, -1,
			UiKit.pixel_size(req, false)).x > NAME_AVAIL_W:
		req -= 1
	_name_label.add_theme_font_size_override("font_size",
		UiKit.pixel_size(req, false))


## Cinematografica da ultimate: placa/FRACO/status/tag somem junto
## com o HUD normal (reauditoria v1.6); corpo e aneis do chao ficam.
func set_plate_visible(shown: bool) -> void:
	_plate_visible = shown
	if _plate != null:
		_plate.visible = shown
	if _weak_chip != null:
		_weak_chip.visible = shown
	if _status_row != null:
		_status_row.visible = shown
	if _tag_label != null:
		_tag_label.visible = shown
	if _elite_label != null:
		_elite_label.visible = shown
	queue_redraw()


## Cut-in da ultimate (v1.7, divida do Silva): o corpo na arena some
## durante o splash -- senao o mesmo personagem aparece duplicado
## (close-up grande + corpo pequeno atras). Placa/anel ja somem no
## cinematografico; aqui some so o corpo, e volta no fim do cut-in.
func set_body_visible(shown: bool) -> void:
	if _hero_node != null:
		_hero_node.visible = shown


## Retangulo global da placa+chip FRACO (teste anti-sobreposicao).
func plate_global_rect() -> Rect2:
	var rect: Rect2 = _plate.get_global_rect()
	if _weak_chip != null:
		rect = rect.merge(_weak_chip.get_global_rect())
	return rect


func set_tappable(tappable: bool) -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP if tappable else Control.MOUSE_FILTER_IGNORE


func _gui_input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventMouseButton and event.pressed
		and event.button_index == MOUSE_BUTTON_LEFT) \
		or (event is InputEventScreenTouch and event.pressed)
	if pressed and _alive:
		tapped.emit(uid)
		accept_event()


func update_state(c: Dictionary, is_current: bool, is_target: bool,
		finished: bool, winner: String) -> void:
	_is_current = is_current and bool(c["alive"]) and not finished
	_is_target = is_target and bool(c["alive"]) and not finished
	_alive = bool(c["alive"])
	var hp: int = int(c["hp"])
	var max_hp: int = int(c["max_hp"])
	var energy: int = int(c["energy"])
	# HP de 4 digitos (elite/chefao) sem o prefixo p/ nao truncar.
	UiKit.set_stat_bar(_hp_bar, hp, max_hp,
		UiKit.hp_color(float(hp) / float(maxi(1, max_hp))),
		("%d/%d" if max_hp >= 1000 else "HP %d/%d") % [hp, max_hp])
	# Carga de ultimate rosa -> dourado (referencia), azul enquanto carrega.
	var energy_fill: Color = UiKit.GOLD if energy >= 100 else \
		Color.html("#ff4a9a").lerp(Color.html("#3fa7ff"), 1.0 - float(energy) / 100.0)
	UiKit.set_stat_bar(_energy_bar, energy, 100, energy_fill,
		"ULT!" if energy >= 100 else "%d" % energy)
	# Placa dourada e maior destaque em quem age agora.
	var hero: Dictionary = GameData.get_hero(hero_id)
	var border: Color = UiKit.GOLD if _is_current else (
		Color.html("#ff8a2e") if _is_elite
		else UiKit.rarity_color(String(hero["rarity"])))
	if _is_target:
		border = Color.html("#ff4a4a")
	_plate.add_theme_stylebox_override("panel", UiKit.panel_style(
		Color(0.16, 0.11, 0.02, 0.94) if _is_current else Color(0.02, 0.045, 0.09, 0.90),
		border, 3 if (_is_current or _is_target or _is_elite) else 2, 8, 6, 6))
	_name_label.add_theme_color_override("font_color",
		UiKit.GOLD if _is_current else (Color(0.65, 0.65, 0.72) if not _alive else Color.WHITE))
	if not _alive:
		_tag_label.text = "CAÍDO"
		_tag_label.add_theme_color_override("font_color", Color(0.75, 0.75, 0.82))
	elif _is_current:
		_tag_label.text = "SUA VEZ" if not is_enemy else "AGINDO"
		_tag_label.add_theme_color_override("font_color", UiKit.GOLD)
	elif _is_target:
		_tag_label.text = "ALVO"
		_tag_label.add_theme_color_override("font_color", Color.html("#ff5a5a"))
	elif bool(c["defending"]):
		_tag_label.text = "⛨ DEFESA"
		_tag_label.add_theme_color_override("font_color", Color.html("#7fd4ff"))
	else:
		_tag_label.text = ""
	_hero_node.set_ult_ready(_alive and energy >= 100 and not finished)
	if not _alive:
		if _hero_node.current_anim() != "defeat":
			_hero_node.play_anim("defeat")
	elif finished and winner == String(c["team"]):
		if _hero_node.current_anim() != "victory":
			_hero_node.play_anim("victory")
	_refresh_status_chips(c)
	modulate = Color(0.72, 0.72, 0.8) if not _alive else Color.WHITE
	set_process(_is_current or _is_target or _shield_active or _is_elite)
	queue_redraw()


func _refresh_status_chips(c: Dictionary) -> void:
	for child in _status_row.get_children():
		_status_row.remove_child(child)
		child.queue_free()
	_shield_active = false
	if not _alive:
		return
	var statuses: Dictionary = c.get("statuses", {})
	for status_id in ["queimadura", "veneno", "atordoamento", "escudo"]:
		if not statuses.has(status_id):
			continue
		var entry: Dictionary = statuses[status_id]
		var chip_text: String = String(GameData.STATUS_DEFS[status_id]["chip"])
		if status_id == "escudo":
			_shield_active = int(entry.get("shield_hp", 0)) > 0
			chip_text += " %d" % int(entry.get("shield_hp", 0))
		elif status_id == "veneno" and int(entry.get("stacks", 1)) > 1:
			chip_text += " x%d" % int(entry["stacks"])
		elif status_id in ["queimadura", "veneno"]:
			chip_text += " %dt" % int(entry.get("turns", 0))
		_status_row.add_child(UiKit.status_chip(chip_text, status_id))
	set_process(_is_current or _is_target or _shield_active)


var _redraw_acc: float = 0.0


func _process(delta: float) -> void:
	_t += delta
	_redraw_acc += delta
	if _redraw_acc >= 0.033:
		_redraw_acc = 0.0
		queue_redraw()


func _feet() -> Vector2:
	return Vector2(VIEW_W * (0.40 if is_enemy else 0.5), size.y - 14.0)


func _draw_turn_markers(feet: Vector2) -> void:
	# Seta grande quicando sobre a placa + chevrons laterais.
	var bounce: float = sin(_t * 5.0) * 5.0
	var cx: float = VIEW_W - 34.0 # fora da tag SUA VEZ/ALVO (esquerda)
	var top: float = 2.0 + bounce
	var arrow: PackedVector2Array = PackedVector2Array([
		Vector2(cx - 17, top), Vector2(cx + 17, top),
		Vector2(cx + 17, top + 13), Vector2(cx + 26, top + 13),
		Vector2(cx, top + 32), Vector2(cx - 26, top + 13),
		Vector2(cx - 17, top + 13)])
	PixelKit.px_polygon(self, arrow, UiKit.GOLD)
	PixelKit.px_polyline(self, arrow + PackedVector2Array([arrow[0]]),
		Color(0.25, 0.16, 0.0), 4.0)
	# Chevrons laterais apontando para o corpo (turno ativo).
	for side in [-1.0, 1.0]:
		var chev_x: float = feet.x + side * (92.0 + 6.0 * sin(_t * 5.0))
		var chev_y: float = feet.y - 96.0
		var chev: PackedVector2Array = PackedVector2Array([
			Vector2(chev_x, chev_y - 18.0),
			Vector2(chev_x - side * 16.0, chev_y),
			Vector2(chev_x, chev_y + 18.0)])
		PixelKit.px_polyline(self, chev, UiKit.GOLD, 8.0)


func _draw() -> void:
	var feet: Vector2 = _feet()
	if _is_elite and _alive:
		# Anel laranja de elite no chao, pulsante devagar.
		var elite_pulse: float = 1.0 + 0.04 * sin(_t * 3.2)
		PixelKit.px_ring(self, feet + Vector2(0, 3), 88.0 * elite_pulse,
			Color.html("#ff8a2e"), 6.0, 0.26)
		PixelKit.px_ring(self, feet + Vector2(0, 3), 100.0 * elite_pulse,
			Color(1.0, 0.54, 0.18, 0.45), 4.0, 0.26)
	if _is_current:
		# Anel dourado pulsante no chão.
		var pulse: float = 1.0 + 0.07 * sin(_t * 5.0)
		PixelKit.px_ring(self, feet + Vector2(0, 3), 84.0 * pulse,
			UiKit.GOLD, 6.0, 0.26)
		PixelKit.px_ring(self, feet + Vector2(0, 3), 96.0 * pulse,
			Color(UiKit.GOLD.r, UiKit.GOLD.g, UiKit.GOLD.b, 0.45), 4.0, 0.26)
		if not _plate_visible:
			pass # cinematografica: sem seta/chevrons sobre o corpo
		else:
			_draw_turn_markers(feet)
	if _shield_active and _alive:
		# Bolha do escudo ao redor do corpo (v0.4).
		var bubble_center: Vector2 = Vector2(feet.x, feet.y - 92.0)
		var pulse3: float = 1.0 + 0.03 * sin(_t * 4.0)
		PixelKit.px_disc(self, bubble_center, 88.0 * pulse3, Color(0.34, 0.78, 1.0, 0.16))
		PixelKit.px_ring(self, bubble_center, 88.0 * pulse3,
			Color(0.45, 0.85, 1.0, 0.9), 5.0)
		PixelKit.px_ring(self, bubble_center, 78.0 * pulse3,
			Color(1, 1, 1, 0.55), 4.0, 1.0, -2.4, -0.7)
	if _is_target:
		# Mira vermelha: anel no chão + cantos ao redor do corpo.
		var pulse2: float = 1.0 + 0.05 * sin(_t * 6.0)
		PixelKit.px_ring(self, feet + Vector2(0, 3), 78.0 * pulse2,
			Color.html("#ff4a4a"), 6.0, 0.26)
		if not _plate_visible:
			return # cinematografica: so o anel do chao fica
		var rect: Rect2 = Rect2(30, ARROW_ZONE + _plate_h + 16,
			VIEW_W - 60, size.y - ARROW_ZONE - _plate_h - 26)
		var grow: float = 3.0 * sin(_t * 6.0)
		rect = rect.grow(grow)
		var corner: float = 30.0
		var red: Color = Color.html("#ff4a4a")
		var corners: Array = [
			[rect.position, Vector2(1, 0), Vector2(0, 1)],
			[Vector2(rect.end.x, rect.position.y), Vector2(-1, 0), Vector2(0, 1)],
			[Vector2(rect.position.x, rect.end.y), Vector2(1, 0), Vector2(0, -1)],
			[rect.end, Vector2(-1, 0), Vector2(0, -1)],
		]
		for entry in corners:
			var origin: Vector2 = entry[0]
			PixelKit.px_line(self, origin, origin + (entry[1] as Vector2) * corner, red, 8.0)
			PixelKit.px_line(self, origin, origin + (entry[2] as Vector2) * corner, red, 8.0)
		# Ponto central da mira sobre o peito + ticks girando ao redor.
		var chest: Vector2 = Vector2(feet.x, feet.y - 105.0)
		PixelKit.px_ring(self, chest, 16.0 * pulse2, red, 5.0)
		PixelKit.px_disc(self, chest, 4.0, red)
		for k in 4:
			var ang: float = _t * 2.6 + float(k) * PI * 0.5
			var tick_dir: Vector2 = Vector2(cos(ang), sin(ang))
			PixelKit.px_line(self, chest + tick_dir * 21.0, chest + tick_dir * 30.0, red, 5.0)


# --------------------------------------- aproximacao corpo a corpo (v1.1)
## O CORPO avanca ate perto do alvo (a placa fica na formacao, legivel) e
## volta suavemente a posicao original registrada. Posicoes dinamicas:
## tudo calculado dos pes atuais de atacante e alvo, sem coordenada fixa.
## Coordenadas da ARENA (pai), nao da tela: com a camera da ultimate
## (v1.6) arena+VFX escalam juntos e tudo continua alinhado.
func hero_home_feet_global() -> Vector2:
	return position + _hero_home_pos + Vector2(
		_hero_node.size.x * (0.40 if is_enemy else 0.5),
		_hero_node.size.y - 14.0 * _hero_node.display_scale)


func is_moved() -> bool:
	return _moved


func approach_to(target_feet: Vector2, gap: float, duration: float) -> void:
	# Para a `gap` px dos pes do alvo, do lado de quem ataca (sem sobrepor).
	var home_feet: Vector2 = hero_home_feet_global()
	var side: float = -1.0 if home_feet.x <= target_feet.x else 1.0
	var desired_feet: Vector2 = Vector2(target_feet.x + side * gap,
		target_feet.y + 6.0)
	var delta: Vector2 = desired_feet - home_feet
	_move_hero(_hero_home_pos + delta, duration, true)


func approach_to_point(desired_feet: Vector2, duration: float) -> void:
	var delta: Vector2 = desired_feet - hero_home_feet_global()
	_move_hero(_hero_home_pos + delta, duration, true)


func return_home(duration: float) -> void:
	_move_hero(_hero_home_pos, duration, false)


func snap_home() -> void:
	if _approach_tween != null and _approach_tween.is_valid():
		_approach_tween.kill()
	_hero_node.position = _hero_home_pos
	_moved = false
	z_index = 0


func _move_hero(target_pos: Vector2, duration: float, forward: bool) -> void:
	if _approach_tween != null and _approach_tween.is_valid():
		_approach_tween.kill()
	_moved = forward
	z_as_relative = false
	z_index = 60 if forward else 55
	_approach_tween = create_tween()
	_approach_tween.tween_property(_hero_node, "position", target_pos,
		maxf(duration, 0.01)) \
		.set_trans(Tween.TRANS_QUAD).set_ease(
			Tween.EASE_OUT if forward else Tween.EASE_IN_OUT)
	_approach_tween.tween_callback(func() -> void:
		if not forward:
			z_index = 0)


func anticipation(crouch: bool, duration: float = 0.14) -> void:
	_hero_node.anticipation(crouch, duration)


func current_frame_texture() -> Texture2D:
	return _hero_node.current_frame_texture()


func axis_global() -> Vector2:
	return position + _hero_node.axis_local()


# ------------------------------------------------- delegação p/ coreografia
func play_anim(anim_name: String, speed_scale: float = 1.0) -> float:
	return _hero_node.play_anim(anim_name, speed_scale)


func current_anim() -> String:
	return _hero_node.current_anim()


func flash_hit(direction: float) -> void:
	_hero_node.flash_hit(direction)


func lunge(direction: float, distance: float, duration: float) -> void:
	_hero_node.lunge(direction, distance, duration)


func set_ult_ready(ready: bool) -> void:
	_hero_node.set_ult_ready(ready)


func feet_global() -> Vector2:
	return position + _hero_node.feet_local()


func center_global() -> Vector2:
	return feet_global() + Vector2(0, -95.0 * _hero_node.display_scale)


func sprite_frames() -> SpriteFrames:
	return _hero_node.sprite_frames()


func axis() -> Vector2:
	return _hero_node.axis()


func sprite_scale() -> float:
	return _hero_node.sprite_scale()


func is_flipped() -> bool:
	return _hero_node.is_flipped()


func is_shadow() -> bool:
	return _hero_node.is_shadow()


func hero_node() -> Control:
	return _hero_node
