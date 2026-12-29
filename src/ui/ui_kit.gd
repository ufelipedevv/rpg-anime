extends RefCounted
## Kit visual compartilhado das telas (v1.2: identidade NEO-FANTASY da
## imagem de referencia do Felipe -- azul-marinho quase preto, grade fina,
## paineis escuros translucidos com borda fina ciano e cantos chanfrados,
## chevrons coloridos por fase/acao, barras segmentadas inclinadas e
## icones quadrados com brilho). So apresentacao -- nenhuma regra.
## Tudo legivel deitado no moto g05: texto com contorno, botoes de polegar.

const GameData = preload("res://src/data/game_data.gd")
const HeroSprites = preload("res://src/ui/hero_sprites.gd")
const ShadowFighter = preload("res://src/ui/shadow_fighter.gd")
const PixelFont = preload("res://src/ui/pixel_font_data.gd") # v1.4 fonte pixel
const PixelKit = preload("res://src/ui/pixel_kit.gd")

const INK: Color = Color(0.98, 0.98, 1.0)
const MUTED: Color = Color(0.78, 0.80, 0.90)
const PANEL_BG: Color = Color(0.030, 0.065, 0.125, 0.90)
const PANEL_BG_DEEP: Color = Color(0.016, 0.035, 0.075, 0.95)
const NAVY: Color = Color(0.020, 0.045, 0.090)
const NEO_CYAN: Color = Color(0.25, 0.80, 1.0)
const NEO_RED: Color = Color(1.0, 0.28, 0.34)
const NEO_BLUE: Color = Color(0.22, 0.55, 1.0)
const NEO_GOLD: Color = Color(1.0, 0.72, 0.16)
const GOLD: Color = Color(0.961, 0.725, 0.129) # #f5b921
const CYAN: Color = Color(0.30, 0.85, 1.0)
const ENERGY_BLUE: Color = Color(0.247, 0.655, 1.0)

## PADDING PADRAO DE BOTAO (v1.6, pedido do Felipe: botoes
## desproporcionais, principalmente os de batalha). UM padrao para
## todos os botoes do jogo -- big/gold/tab e o conteudo interno dos
## botoes de acao: respiro horizontal maior que o vertical, texto
## nunca encosta na borda nem no acento segmentado da esquerda.
## Quem montar botao novo usa estas constantes, nao numero solto.
const BTN_PAD_X: float = 20.0 # respiro lateral do texto
const BTN_PAD_Y: float = 10.0 # respiro vertical do texto
const BTN_MIN_H: float = 56.0 # alvo de toque minimo (moto g05)
const BTN_ACTION_H: float = 120.0 # coluna de acao v1.7: placa de batalha um pouco maior (62, pedido do Felipe 28/12) + tecnica/descricao dinamicas embaixo


## Aplica o padding padrao num stylebox de botao (todos os estados).
static func apply_button_padding(style: StyleBoxFlat) -> StyleBoxFlat:
	style.content_margin_left = BTN_PAD_X
	style.content_margin_right = BTN_PAD_X
	style.content_margin_top = BTN_PAD_Y
	style.content_margin_bottom = BTN_PAD_Y
	return style

## ------------------------------------------------ UI KIT PLACA-LAMINA (v1.7)
## Kit aprovado pelo Felipe (ui-kit-botoes/, placa-lamina azul-marinho/
## dourado/ciano pixel, Press Start 2P com acento) integrado ao jogo:
## PNGs em assets/ui-kit/, estados normal/pressed/disabled. Botao de
## batalha em tamanho NORMAL, igual aos outros (nada largo/gigante).
## A textura NUNCA estica: TextureButton com aspecto preservado e
## centrado no slot -- rotulo assado na placa nao distorce.
const KIT_DIR: String = "res://assets/ui-kit/"
const KIT_BTN_H: float = 56.0 # altura normal de TODOS os botoes do kit
const BATTLE_BTN_H: float = 62.0 # batalha um pouco maior (Felipe 28/12): +11% sobre o normal, proporcional ao kit, sem virar largo/gigante
static var _kit_cache: Dictionary = {}


static func kit_texture(kit_name: String, state: String = "normal") -> Texture2D:
	var path: String = KIT_DIR + kit_name + "-" + state + ".png"
	if _kit_cache.has(path):
		return _kit_cache[path]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_kit_cache[path] = tex
	return tex


## Largura natural da placa numa altura dada (aspecto do PNG).
static func kit_width(kit_name: String, height: float = KIT_BTN_H) -> float:
	var tex: Texture2D = kit_texture(kit_name)
	if tex == null or tex.get_height() <= 0:
		return height * 3.0
	return height * float(tex.get_width()) / float(tex.get_height())


## Botao do kit placa-lamina (rotulo ja assado na arte aprovada).
static func kit_button(kit_name: String, height: float = KIT_BTN_H,
		tooltip: String = "") -> TextureButton:
	var button: TextureButton = TextureButton.new()
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	button.focus_mode = Control.FOCUS_NONE
	button.tooltip_text = tooltip
	kit_set(button, kit_name, height)
	add_press_feedback(button)
	return button


## Troca a placa de um botao do kit (velocidade 1x/2x, som ligado/mudo,
## aba ativa/inativa, tela cheia) mantendo a altura normal.
static func kit_set(button: TextureButton, kit_name: String,
		height: float = KIT_BTN_H) -> void:
	button.texture_normal = kit_texture(kit_name, "normal")
	button.texture_pressed = kit_texture(kit_name, "pressed")
	button.texture_hover = kit_texture(kit_name, "normal")
	var disabled_tex: Texture2D = kit_texture(kit_name, "disabled")
	button.texture_disabled = disabled_tex if disabled_tex != null \
		else kit_texture(kit_name, "normal")
	button.custom_minimum_size = Vector2(kit_width(kit_name, height), height)
	button.set_meta("kit_name", kit_name)
	button.set_meta("kit_height", height)


static var _portrait_cache: Dictionary = {}


static func rarity_color(rarity: String) -> Color:
	return Color.html(String(GameData.RARITIES.get(rarity, {}).get("color", "#9aa0a6")))


## Fonte pixel (v1.5, correcao do Felipe): a v1.4 encolhia o display
## (fator 0.58) e botao virava rotulo de 8-16px, ilegivel no moto g05.
## Agora display nunca abaixo de 16 (rotulo) e botao tem piso 24;
## texto VT323 nunca abaixo de 20.
static func pixel_size(font_size: int, display: bool) -> int:
	if display:
		return clampi(int(round(float(font_size) * 0.90 / 8.0)) * 8, 16, 48)
	return clampi(int(round(float(font_size) * 1.38)), 20, 34)


static func label(text: String, font_size: int = 20, color: Color = INK,
		outline: int = 0, display: bool = false) -> Label:
	var l: Label = Label.new()
	l.text = text
	var font: Font = PixelFont.display() if display else PixelFont.body()
	if font != null:
		l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", pixel_size(font_size, display))
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.08, 0.95))
		l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func panel_style(bg: Color = PANEL_BG, border: Color = Color(1, 1, 1, 0.18),
		border_width: int = 2, radius: int = 16, margin_x: float = 16.0,
		margin_y: float = 12.0) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(border_width)
	# Identidade pixel (v1.4): cantos RETOS sempre (pilula morreu),
	# sem anti-alias, borda dura. radius vira so compatibilidade.
	style.set_corner_radius_all(0)
	style.anti_aliasing = false
	style.content_margin_left = margin_x
	style.content_margin_right = margin_x
	style.content_margin_top = margin_y
	style.content_margin_bottom = margin_y
	style.shadow_color = Color(0, 0, 0, 0.60)
	style.shadow_size = 1
	style.shadow_offset = Vector2(4, 4) # sombra dura deslocada (casa)
	return style


static func panel(bg: Color = PANEL_BG, border: Color = Color(1, 1, 1, 0.18),
		border_width: int = 2, radius: int = 16, margin_x: float = 16.0,
		margin_y: float = 12.0) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel",
		panel_style(bg, border, border_width, radius, margin_x, margin_y))
	return p


## Botão grande colorido (normal/hover/pressionado/desabilitado legíveis).
static func big_button(text: String, base_color: Color, font_size: int = 24,
		min_height: float = 64.0) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, min_height)
	if PixelFont.display() != null:
		button.add_theme_font_override("font", PixelFont.display())
	button.add_theme_font_size_override("font_size", maxi(pixel_size(font_size, true), 24))
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.55))
	button.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	button.add_theme_constant_override("outline_size", 3)
	# Neo-fantasy: fundo escuro translucido tingido da cor da acao, borda
	# fina brilhante (na referencia o botao e escuro, a cor mora na borda).
	var dark_bg: Color = Color(0.020, 0.045, 0.090, 0.94).lerp(
		Color(base_color.r, base_color.g, base_color.b, 0.94), 0.38)
	var normal: StyleBoxFlat = apply_button_padding(panel_style(dark_bg,
		base_color.lightened(0.30), 2, 10))
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = dark_bg.lightened(0.22)
	hover.border_color = Color(1, 1, 1, 0.85)
	var pressed: StyleBoxFlat = normal.duplicate()
	pressed.bg_color = dark_bg.darkened(0.25)
	pressed.shadow_offset = Vector2(0, 1)
	var disabled: StyleBoxFlat = normal.duplicate()
	disabled.bg_color = Color(base_color.r, base_color.g, base_color.b, 0.32).lerp(
		Color(0.16, 0.16, 0.22), 0.55)
	disabled.border_color = Color(1, 1, 1, 0.16)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	# Identidade pixel (v1.4): sem brilho de vidro. Acento em blocos
	# segmentados a esquerda + base dura escura (botao "de arcade").
	for seg_i in 4:
		var seg: ColorRect = ColorRect.new()
		seg.color = base_color.lightened(0.25) if seg_i % 2 == 0 \
			else base_color.darkened(0.15)
		seg.set_anchors_preset(Control.PRESET_LEFT_WIDE)
		seg.anchor_top = float(seg_i) / 4.0
		seg.anchor_bottom = float(seg_i + 1) / 4.0
		seg.offset_right = 8.0
		seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(seg)
	var base_bar: ColorRect = ColorRect.new()
	base_bar.color = Color(0, 0, 0, 0.45)
	base_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	base_bar.offset_top = -6.0
	base_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(base_bar)
	button.clip_contents = true
	add_press_feedback(button)
	return button


## Feedback de toque (v0.5): o botao afunda ao apertar e volta ao soltar
## com um leve overshoot — nenhum botao "morto" ao toque, em tela nenhuma.
static func add_press_feedback(button: BaseButton) -> void:
	button.resized.connect(func() -> void:
		button.pivot_offset = button.size * 0.5)
	button.button_down.connect(func() -> void:
		if button.disabled:
			return
		button.pivot_offset = button.size * 0.5
		var tw: Tween = button.create_tween()
		tw.tween_property(button, "scale", Vector2(0.96, 0.94), 0.07) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT))
	button.button_up.connect(func() -> void:
		var tw: Tween = button.create_tween()
		tw.tween_property(button, "scale", Vector2.ONE, 0.16) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	button.mouse_entered.connect(func() -> void:
		if button.disabled:
			return
		button.pivot_offset = button.size * 0.5
		var tw: Tween = button.create_tween()
		tw.tween_property(button, "scale", Vector2(1.025, 1.03), 0.12) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT))
	button.mouse_exited.connect(func() -> void:
		if button.scale != Vector2.ONE:
			var tw: Tween = button.create_tween()
			tw.tween_property(button, "scale", Vector2.ONE, 0.12))


## Pílula de classe/raridade: "RARO" na cor da classe.
static func rarity_pill(rarity: String, font_size: int = 15) -> PanelContainer:
	var color: Color = rarity_color(rarity)
	var pill: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = panel_style(
		Color(color.r, color.g, color.b, 0.92), Color(1, 1, 1, 0.65), 1, 999)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 2
	style.content_margin_bottom = 3
	style.shadow_size = 0
	pill.add_theme_stylebox_override("panel", style)
	var text: Label = label(GameData.rarity_name(rarity).to_upper(), font_size,
		Color(0.05, 0.05, 0.10) if rarity in ["comum", "lendario"] else Color.WHITE)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pill.add_child(text)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pill


static func element_color(element: String) -> Color:
	return Color.html(String(GameData.ELEMENTS.get(element, {}).get("color", "#9aa0a6")))


## Pilula de elemento: simbolo + nome na cor do elemento (v0.4).
static func element_pill(element: String, font_size: int = 13) -> PanelContainer:
	var color: Color = element_color(element)
	var pill: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = panel_style(
		Color(color.r, color.g, color.b, 0.94), Color(1, 1, 1, 0.65), 1, 999)
	style.content_margin_left = 9
	style.content_margin_right = 9
	style.content_margin_top = 1
	style.content_margin_bottom = 2
	style.shadow_size = 0
	pill.add_theme_stylebox_override("panel", style)
	var text: Label = label("%s %s" % [GameData.element_icon(element),
		GameData.element_name(element).to_upper()], font_size,
		Color(0.05, 0.05, 0.10) if element == "vento" else Color.WHITE, 3, true)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pill.add_child(text)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pill


## Chip de status ativo na placa do combatente (v0.4).
static func status_chip(text: String, status_id: String) -> PanelContainer:
	var color: Color = Color.html(String(
		GameData.STATUS_DEFS.get(status_id, {}).get("color", "#9aa0a6")))
	var chip: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = panel_style(
		Color(color.r, color.g, color.b, 0.94), Color(0.02, 0.02, 0.08, 0.8), 1, 999)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 1
	style.content_margin_bottom = 2
	style.shadow_size = 0
	chip.add_theme_stylebox_override("panel", style)
	var label_node: Label = label(text, 12,
		Color(0.05, 0.05, 0.10) if status_id in ["atordoamento", "veneno"] else Color.WHITE,
		2, true)
	label_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chip.add_child(label_node)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return chip


## Barra segmentada inclinada estilo neo-fantasy (referencia: gauges com
## segmentos em paralelogramo, HP verde->vermelho, carga de ultimate
## rosa->dourado). Desenhada por codigo: fundo escuro, segmentos com
## respiro, barra fantasma do dano descendo atras e numero por cima.
class NeoBar:
	extends Control
	var value: float = 0.0
	var ghost: float = 0.0
	var max_value: float = 1.0
	var fill: Color = Color(0.24, 0.86, 0.43)
	var bar_height: float = 17.0
	var _ghost_wait: float = 0.0
	var _number: Label = null

	func _make_label(t: String, fs: int, c: Color) -> Label:
		var l: Label = Label.new()
		l.text = t
		if PixelFont.display() != null:
			l.add_theme_font_override("font", PixelFont.display())
		l.add_theme_font_size_override("font_size", clampi(int(round(float(fs) * 0.90 / 8.0)) * 8, 16, 48))
		l.add_theme_color_override("font_color", c)
		l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.08, 0.95))
		l.add_theme_constant_override("outline_size", 3)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return l

	func setup(v: int, mv: int, f: Color, h: float, text: String,
			font_size: int) -> void:
		value = float(clampi(v, 0, mv))
		ghost = value
		max_value = float(maxi(1, mv))
		fill = f
		bar_height = h
		custom_minimum_size = Vector2(0, h)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true
		_number = _make_label(text, font_size, Color.WHITE)
		_number.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(_number)

	func set_values(v: int, mv: int, f: Color, text: String) -> void:
		max_value = float(maxi(1, mv))
		fill = f
		var target: float = float(clampi(v, 0, mv))
		if is_inside_tree() and absf(value - target) > 0.5:
			var tween: Tween = create_tween()
			tween.tween_property(self, "value", target, 0.22) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tween.tween_callback(queue_redraw)
			if target < ghost:
				_ghost_wait = 0.30
			else:
				ghost = target
		else:
			value = target
			ghost = target
		_number.text = text
		queue_redraw()

	func _process(delta: float) -> void:
		var dirty: bool = false
		if _ghost_wait > 0.0:
			_ghost_wait -= delta
		elif ghost > value:
			ghost = maxf(value, ghost - max_value * delta * 1.4)
			dirty = true
		if dirty:
			queue_redraw()

	func _segment(x0: float, x1: float, h: float, slant: float) -> PackedVector2Array:
		return PackedVector2Array([
			Vector2(x0 + slant, 1.0), Vector2(x1 + slant, 1.0),
			Vector2(x1, h - 1.0), Vector2(x0, h - 1.0)])

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w <= 4.0 or h <= 2.0:
			return
		# Barra pixel (v1.4): segmentos retos de bloco, moldura dura,
		# sem inclinacao nem degradê. Fantasma do dano em creme.
		draw_rect(Rect2(0, 0, w, h), Color(0.012, 0.030, 0.065, 0.97))
		var segments: int = 20
		var seg_w: float = (w - 4.0) / float(segments)
		var frac: float = clampf(value / max_value, 0.0, 1.0)
		var ghost_frac: float = clampf(ghost / max_value, 0.0, 1.0)
		for i in segments:
			var x0: float = 2.0 + float(i) * seg_w
			var seg_center: float = (float(i) + 0.5) / float(segments)
			var c: Color = Color(0.10, 0.16, 0.28, 0.65)
			if seg_center <= ghost_frac and ghost_frac > frac:
				c = Color(1.0, 0.92, 0.72, 0.90)
			if seg_center <= frac:
				c = fill
			draw_rect(Rect2(x0, 2.0, seg_w - 2.0, h - 4.0), c)
			if seg_center <= frac:
				draw_rect(Rect2(x0, 2.0, seg_w - 2.0, 3.0),
					Color(1, 1, 1, 0.40))
		draw_rect(Rect2(0, 0, w, 2), Color(0.55, 0.85, 1.0, 0.65))
		draw_rect(Rect2(0, h - 2, w, 2), Color(0, 0, 0, 0.65))

static func stat_bar(value: int, max_value: int, fill: Color, height: float,
		text: String, font_size: int = 15) -> Control:
	var bar: NeoBar = NeoBar.new()
	bar.setup(value, max_value, fill, height, text, font_size)
	return bar


static func set_stat_bar(holder: Control, value: int, max_value: int,
		fill: Color, text: String) -> void:
	if holder is NeoBar:
		(holder as NeoBar).set_values(value, max_value, fill, text)


## Chevron de fase/acao (referencia: PLAYER TURN azul, ENEMY TURN
## vermelho, BREAK/READY dourado) -- seta larga com texto dentro.
class NeoChevron:
	extends Control
	var text: String = ""
	var color: Color = Color(0.22, 0.55, 1.0)
	var active: bool = true
	var font_size: int = 16
	var _label: Label = null

	func _make_label(t: String, fs: int, c: Color) -> Label:
		var l: Label = Label.new()
		l.text = t
		if PixelFont.display() != null:
			l.add_theme_font_override("font", PixelFont.display())
		l.add_theme_font_size_override("font_size", clampi(int(round(float(fs) * 0.90 / 8.0)) * 8, 16, 48))
		l.add_theme_color_override("font_color", c)
		l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.08, 0.95))
		l.add_theme_constant_override("outline_size", 5)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return l

	func setup(t: String, c: Color, is_active: bool, fs: int = 16) -> void:
		text = t
		color = c
		active = is_active
		font_size = fs
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_label = _make_label(t, fs, Color.WHITE if is_active
			else Color(1, 1, 1, 0.55))
		_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(_label)

	func set_active(is_active: bool, t: String = "") -> void:
		active = is_active
		if t != "":
			text = t
			_label.text = t
		_label.add_theme_color_override("font_color",
			Color.WHITE if is_active else Color(1, 1, 1, 0.55))
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w <= 8.0 or h <= 4.0:
			return
		# Chevron pixel: ponta e recorte em escadinha de blocos.
		var notch: float = minf(16.0, h * 0.45)
		var bg: Color = Color(0.020, 0.045, 0.090, 0.97).lerp(
			Color(color.r, color.g, color.b, 0.97), 0.55 if active else 0.16)
		var border: Color = color.lightened(0.35) if active \
			else Color(color.r, color.g, color.b, 0.45)
		var rows: int = maxi(2, int(h / 4.0))
		for i in rows:
			var t: float = absf((float(i) + 0.5) / float(rows) * 2.0 - 1.0)
			var x0: float = notch * t
			var x1: float = w - notch * t
			var y: float = float(i) * 4.0
			draw_rect(Rect2(x0, y, x1 - x0, 4.0), border)
			draw_rect(Rect2(x0 + 3.0, y + 2.0, x1 - x0 - 6.0, 4.0), bg)
		if active:
			draw_rect(Rect2(notch + 4, 3, w - notch * 2.0 - 8, 3),
				Color(1, 1, 1, 0.55))

static func chevron(text: String, color: Color, active: bool = true,
		font_size: int = 16) -> Control:
	var node: NeoChevron = NeoChevron.new()
	node.setup(text, color, active, font_size)
	return node


## Icone quadrado com brilho (referencia: skill/attribute icons).
static func icon_for_symbol(symbol: String) -> String:
	match symbol:
		"\u2694", "x": return "sword"
		"\u265c": return "tower"
		"\u2726", "\u2605": return "star"
		"\u25c6": return "diamond"
		"\u2302": return "home"
		"\u25a4": return "book"
		"\u25b2": return "flame"
		"\u00bb": return "leaf"
		"\u25a0": return "rock"
		"\u25bc": return "drop"
		"\u26e8", "\u26e9": return "shield"
		_: return "diamond"


## Chip quadrado pixel com icone desenhado em blocos (v1.4).
static func icon_chip(symbol: String, color: Color,
		size_px: float = 34.0, font_size: int = 18) -> PanelContainer:
	var chip: PanelContainer = panel(
		Color(0.020, 0.045, 0.090, 0.97).lerp(
			Color(color.r, color.g, color.b, 0.97), 0.42),
		color.lightened(0.35), 2, 0, 2, 2)
	chip.custom_minimum_size = Vector2(size_px, size_px)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon: Control = PixelKit.PixelIcon.new()
	icon.setup(icon_for_symbol(symbol), Color.WHITE, size_px * 0.72)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.add_child(icon)
	return chip

static func hp_color(fraction: float) -> Color:
	if fraction > 0.5:
		return Color.html("#3ddc6e")
	if fraction > 0.25:
		return Color.html("#ffb02e")
	return Color.html("#ff4a4a")


## Retrato recortado do idle aprovado (fila de turnos, chips de equipe).
static func portrait_texture(hero_id: String) -> Texture2D:
	if _portrait_cache.has(hero_id):
		return _portrait_cache[hero_id]
	if not HeroSprites.has_approved_sprite(hero_id):
		var shadow_tex: Texture2D = ShadowFighter.portrait_texture(hero_id,
			HeroSprites.energy_color(hero_id))
		_portrait_cache[hero_id] = shadow_tex
		return shadow_tex
	var base: String = HeroSprites.base_for(hero_id)
	var frames: SpriteFrames = HeroSprites.sprite_frames(base) if base != "" else null
	if frames == null or not frames.has_animation("idle"):
		return null
	var texture: Texture2D = frames.get_frame_texture("idle", 0)
	var image: Image = texture.get_image()
	var used: Rect2i = image.get_used_rect()
	# Recorte um pouco mais fechado no rosto/tronco (metade de cima do corpo).
	used.size.y = int(float(used.size.y) * 0.62)
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = Rect2(used)
	_portrait_cache[hero_id] = atlas
	return atlas


static func portrait(hero_id: String, size_px: float, flip: bool = false,
		silhouette: bool = false) -> TextureRect:
	var rect: TextureRect = TextureRect.new()
	rect.texture = portrait_texture(hero_id)
	rect.custom_minimum_size = Vector2(size_px, size_px)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.texture_filter = HeroSprites.texture_filter_for(hero_id)
	rect.flip_h = flip
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if silhouette:
		rect.modulate = Color(0.05, 0.05, 0.12, 0.9)
	else:
		rect.modulate = HeroSprites.tint_for(hero_id)
	return rect


## Estrelas do heroi: "★★★☆☆" (fragmentos viram estrela, v0.3).
static func stars_text(stars: int) -> String:
	var out: String = ""
	for i in GameData.MAX_STARS:
		out += "★" if i < stars else "☆"
	return out


## Barra de progresso fina com rotulo (pity, fragmentos).
static func progress_bar(fraction: float, fill: Color, height: float = 12.0) -> Control:
	var holder: Control = Control.new()
	holder.custom_minimum_size = Vector2(0, height)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg: Panel = Panel.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg_style: StyleBoxFlat = StyleBoxFlat.new()
	bg_style.bg_color = Color(0.03, 0.03, 0.09, 0.9)
	bg_style.set_corner_radius_all(0)
	bg_style.anti_aliasing = false
	bg_style.border_color = Color(1, 1, 1, 0.28)
	bg_style.set_border_width_all(1)
	bg.add_theme_stylebox_override("panel", bg_style)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(bg)
	var fill_panel: Panel = Panel.new()
	fill_panel.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	fill_panel.anchor_right = clampf(fraction, 0.0, 1.0)
	fill_panel.offset_top = -height * 0.5
	fill_panel.offset_bottom = height * 0.5
	var fill_style: StyleBoxFlat = StyleBoxFlat.new()
	fill_style.bg_color = fill
	fill_style.set_corner_radius_all(0)
	fill_style.anti_aliasing = false
	fill_panel.add_theme_stylebox_override("panel", fill_style)
	fill_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(fill_panel)
	return holder

## Retrato emoldurado (v1.1): moldura na cor da raridade + fundo azul-noite
## + filete dourado. Usado na fila de turnos, painel de acao e hub.
static func portrait_frame(hero_id: String, size_px: float,
		flip: bool = false) -> PanelContainer:
	var hero: Dictionary = GameData.get_hero(hero_id)
	var frame: PanelContainer = panel(PANEL_BG_DEEP,
		rarity_color(String(hero.get("rarity", "comum"))), 3, 10, 3, 3)
	frame.custom_minimum_size = Vector2(size_px, size_px)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.clip_contents = true
	var rect: TextureRect = portrait(hero_id, size_px - 6.0, flip)
	frame.add_child(rect)
	frame.set_meta("portrait_rect", rect)
	return frame


## Entrada animada de menu/botao (v1.1): sobe + fade + pop leve, com
## atraso escalonado. Nao bloqueia toque nem atrasa regra.
static func animate_in(node: Control, delay: float = 0.0) -> void:
	if not node.is_inside_tree():
		return
	node.modulate.a = 0.0
	node.scale = Vector2(0.90, 0.90)
	node.resized.connect(func() -> void:
		node.pivot_offset = node.size * 0.5)
	var in_container: bool = node.get_parent() is Container
	var base_y: float = node.position.y
	if not in_container:
		node.position.y = base_y + 16.0
	var tween: Tween = node.create_tween()
	if delay > 0.0:
		tween.tween_interval(delay)
	tween.set_parallel(true)
	tween.tween_property(node, "modulate:a", 1.0, 0.22) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "scale", Vector2.ONE, 0.28) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not in_container:
		tween.tween_property(node, "position:y", base_y, 0.26) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Botao dourado SOLIDO (v1.3, previa aprovada pelo Felipe): o BATALHAR
## gigante e a aba ativa sao ouro macico com texto azul-marinho, filete
## ciano por baixo e brilho de vidro -- o resto da UI continua escuro.
static func gold_button(text: String, font_size: int = 40,
		min_height: float = 96.0) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, min_height)
	if PixelFont.display() != null:
		button.add_theme_font_override("font", PixelFont.display())
	button.add_theme_font_size_override("font_size", maxi(pixel_size(font_size, true), 24))
	var ink: Color = Color(0.05, 0.07, 0.22)
	button.add_theme_color_override("font_color", ink)
	button.add_theme_color_override("font_hover_color", ink)
	button.add_theme_color_override("font_pressed_color", ink)
	button.add_theme_color_override("font_disabled_color", Color(0.05, 0.07, 0.22, 0.5))
	button.add_theme_color_override("font_outline_color", Color(1, 0.92, 0.62, 0.9))
	button.add_theme_constant_override("outline_size", 3)
	var normal: StyleBoxFlat = apply_button_padding(panel_style(
		Color.html("#f2b63c"), Color.html("#ffe9a8"), 3, 14))
	normal.shadow_color = Color(0, 0, 0, 0.60)
	normal.shadow_size = 1
	normal.shadow_offset = Vector2(5, 5)
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = Color.html("#ffc94f")
	var pressed: StyleBoxFlat = normal.duplicate()
	pressed.bg_color = Color.html("#d99a26")
	pressed.shadow_offset = Vector2(0, 1)
	var disabled: StyleBoxFlat = normal.duplicate()
	disabled.bg_color = Color(0.55, 0.48, 0.30, 0.8)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	# Ouro pixel: filete claro duro no topo, base escura, sem vidro.
	var top_line: ColorRect = ColorRect.new()
	top_line.color = Color.html("#fff3c4")
	top_line.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_line.offset_bottom = 5.0
	top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(top_line)
	var energy: ColorRect = ColorRect.new()
	energy.color = Color.html("#9a6a08")
	energy.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	energy.offset_top = -7.0
	energy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(energy)
	button.clip_contents = true
	add_press_feedback(button)
	return button


## Aba da barra inferior fixa (v1.3): ativa = ouro solido (previa),
## inativa = azul-marinho com icone+rotulo claros. Alvo de polegar alto.
static func tab_button(icon: String, text: String, active: bool) -> Button:
	var button: Button = Button.new()
	button.text = "\n" + text # icone pixel desenhado por cima (v1.4)
	button.custom_minimum_size = Vector2(0, 62)
	if PixelFont.display() != null:
		button.add_theme_font_override("font", PixelFont.display())
	button.add_theme_font_size_override("font_size", 16)
	var fg: Color = Color(0.05, 0.07, 0.22) if active else Color(0.82, 0.88, 1.0)
	button.add_theme_color_override("font_color", fg)
	button.add_theme_color_override("font_hover_color", fg)
	button.add_theme_color_override("font_pressed_color", fg)
	button.add_theme_color_override("font_outline_color",
		Color(1, 0.92, 0.62, 0.8) if active else Color(0.02, 0.02, 0.08, 0.9))
	button.add_theme_constant_override("outline_size", 3)
	var normal: StyleBoxFlat = apply_button_padding(panel_style(
		Color.html("#f2b63c") if active else Color(0.016, 0.035, 0.075, 0.97),
		Color.html("#ffe9a8") if active else Color(0.21, 0.84, 1.0, 0.45),
		3 if active else 2, 0))
	normal.content_margin_top = 4.0 # aba: icone desenhado ocupa o topo
	normal.content_margin_bottom = 4.0
	normal.shadow_size = 0
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = hover.bg_color.lightened(0.14)
	var pressed: StyleBoxFlat = normal.duplicate()
	pressed.bg_color = pressed.bg_color.darkened(0.18)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", normal.duplicate())
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var icon_node: Control = PixelKit.PixelIcon.new()
	icon_node.setup(icon_for_symbol(icon), fg, 26.0)
	icon_node.set_anchors_preset(Control.PRESET_CENTER_TOP)
	icon_node.position = Vector2(-13, 5)
	icon_node.size = Vector2(26, 26)
	button.add_child(icon_node)
	add_press_feedback(button)
	return button


## Losango ornamental dourado (v1.3): assinatura da previa nos cantos e
## divisores. Desenhado, sem textura.
class Diamond:
	extends Control
	var color: Color = Color(0.961, 0.725, 0.129)

	func _init(c: Color = Color(0.961, 0.725, 0.129)) -> void:
		color = c
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var kit: GDScript = load("res://src/ui/pixel_kit.gd")
		kit.px_diamond(self, size * 0.5, size.x * 0.5, color,
			Color(0.02, 0.045, 0.090))

static func diamond(size_px: float = 16.0,
		color: Color = Color(0.961, 0.725, 0.129)) -> Control:
	var node: Diamond = Diamond.new(color)
	node.custom_minimum_size = Vector2(size_px, size_px)
	node.size = Vector2(size_px, size_px)
	return node


## Titulo de tela com barra de destaque diagonal (identidade v1.1).
class AccentBar:
	extends Control
	var color: Color = Color(0.961, 0.725, 0.129)

	func _draw() -> void:
		var kit: GDScript = load("res://src/ui/pixel_kit.gd")
		var x: float = 0.0
		var i: int = 0
		while x < size.x:
			kit.px_rect(self, Rect2(x, 0, 16, size.y),
				color if i % 2 == 0 else color.darkened(0.35))
			x += 20.0
			i += 1
		kit.px_diamond(self, Vector2(size.x + 10, size.y * 0.5), 7.0, color)


static func accent_bar(color: Color = GOLD, width: float = 150.0) -> Control:
	var bar: AccentBar = AccentBar.new()
	bar.color = color
	bar.custom_minimum_size = Vector2(width, 6)
	bar.size = Vector2(width, 6)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar


# ------------------------------------------------------------- cartas (v1.4)
## Carta de personagem: moldura pixel em escadinha na cor da raridade,
## retrato grande sobre dither, placa de nome, estrelas e elemento.
## Usada na colecao e na invocacao (sistema de cartas do gerente).
class HeroCard:
	extends Control
	var hero_id: String = ""
	var rarity: String = "comum"
	var owned: bool = true
	var in_team: bool = false
	var face_down: bool = false
	var glow: float = 0.0 # 0..1 suspense da invocacao
	var _sprite: Control = null
	var _name_label: Label = null
	var _sub_label: Label = null
	var _tag_label: Label = null

	func setup(p_hero_id: String, p_owned: bool, p_in_team: bool,
			sprite: Control, name_text: String, sub_text: String,
			tag_text: String) -> void:
		hero_id = p_hero_id
		owned = p_owned
		in_team = p_in_team
		rarity = String(GameData.get_hero(hero_id).get("rarity", "comum"))
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true
		_sprite = sprite
		add_child(_sprite)
		_name_label = _mk_label(name_text, 16, Color.WHITE)
		_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_name_label.clip_text = true
		add_child(_name_label)
		_sub_label = _mk_label(sub_text, 20, Color.html("#f5b921"), true)
		_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_sub_label.clip_text = true
		add_child(_sub_label)
		_tag_label = _mk_label(tag_text, 20, Color.html("#aebadd"), true)
		_tag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(_tag_label)
		resized.connect(_layout)
		_layout()
		call_deferred("_layout")

	func _ready() -> void:
		_layout()

	func _mk_label(text: String, font_size: int, color: Color, body: bool = false) -> Label:
		var l: Label = Label.new()
		l.text = text
		var pf: GDScript = load("res://src/ui/pixel_font_data.gd")
		var fnt: Font = pf.body() if body else pf.display()
		if fnt != null:
			l.add_theme_font_override("font", fnt)
		l.add_theme_font_size_override("font_size", font_size) # ja em px pixel
		l.add_theme_color_override("font_color", color)
		l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.08, 0.95))
		l.add_theme_constant_override("outline_size", 2)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return l

	## Altura unica da placa (layout e desenho concordam -- na v1.5
	## divergiam e o sprite invadia/cortava na placa).
	func _plate_h() -> float:
		return clampf(size.y * 0.34, 62.0, 92.0)

	func _layout() -> void:
		if _sprite == null:
			return
		var w: float = size.x
		var h: float = size.y
		var plate_h: float = _plate_h()
		_sprite.custom_minimum_size = Vector2.ZERO
		# v1.6: sprite encaixa inteiro na area da carta (fit_to_box),
		# sem clip cortando cabeca/espada (queixa do Felipe).
		if "fit_to_box" in _sprite:
			_sprite.fit_to_box = true
			_sprite.fit_margin = 5.0
		_sprite.clip_contents = false
		_sprite.position = Vector2(6, 4)
		_sprite.size = Vector2(w - 12, h - plate_h - 8)
		_name_label.position = Vector2(4, h - plate_h + 4)
		_name_label.size = Vector2(w - 8, 22)
		_sub_label.position = Vector2(4, h - plate_h + 27)
		_sub_label.size = Vector2(w - 8, 20)
		_tag_label.position = Vector2(4, h - 24)
		_tag_label.size = Vector2(w - 8, 20)
		queue_redraw()

	func set_face_down(down: bool) -> void:
		face_down = down
		if _sprite != null:
			_sprite.visible = not down
		if _name_label != null:
			_name_label.visible = not down
			_sub_label.visible = not down
			_tag_label.visible = not down
		queue_redraw()

	func _draw() -> void:
		var kit: GDScript = load("res://src/ui/pixel_kit.gd")
		var rc: Color = Color.html(String(GameData.RARITIES.get(rarity, {}).get("color", "#9aa0a6")))
		var border: Color = Color.html("#f5b921") if in_team else (rc if owned
			else Color(1, 1, 1, 0.22))
		if glow > 0.0:
			# Suspense: brilho da raridade crescendo em aneis pixel.
			for i in 3:
				kit.px_ring(self, size * 0.5,
					size.x * (0.42 + 0.10 * float(i)) * glow,
					Color(rc.r, rc.g, rc.b, 0.55 * glow - 0.14 * float(i)),
					6.0, size.y / maxf(1.0, size.x))
		var bg: Color = Color.html("#101a3a") if owned else Color.html("#0a0f24")
		if face_down:
			bg = Color.html("#141c42")
		kit.px_frame(self, Rect2(Vector2.ZERO, size), bg, border,
			4.0 if in_team or glow > 0.5 else 3.0, 12.0)
		if face_down:
			# Verso da carta: dither + losango-assinatura + moldura interna.
			kit.px_dither(self, Rect2(Vector2(10, 10), size - Vector2(20, 20)),
				Color(rc.r, rc.g, rc.b, 0.20), 8.0)
			kit.px_frame(self, Rect2(Vector2(12, 12), size - Vector2(24, 24)),
				Color.html("#141c42"), Color(rc.r, rc.g, rc.b, 0.65), 2.0, 8.0,
				false)
			kit.px_diamond(self, size * 0.5, size.x * 0.20, rc,
				Color.html("#0d1430"))
			kit.px_diamond(self, Vector2(size.x * 0.5, 26), 8.0, Color.html("#f5b921"))
			kit.px_diamond(self, Vector2(size.x * 0.5, size.y - 26), 8.0, Color.html("#f5b921"))
			return
		# Fundo do retrato: dither na cor da raridade + placa inferior.
		var plate_h: float = _plate_h()
		kit.px_dither(self, Rect2(Vector2(6, 6),
			Vector2(size.x - 12, size.y - plate_h - 8)),
			Color(rc.r, rc.g, rc.b, 0.16), 8.0)
		kit.px_rect(self, Rect2(4, size.y - plate_h - 4, size.x - 8, 4), rc)
		draw_rect(Rect2(4, size.y - plate_h, size.x - 8, plate_h - 4),
			Color(0.02, 0.04, 0.10, 0.92))
		# Cantos de raridade (losangos) -- raridade pela moldura, nao so texto.
		kit.px_diamond(self, Vector2(14, 14), 7.0, rc)
		kit.px_diamond(self, Vector2(size.x - 14, 14), 7.0, rc)
