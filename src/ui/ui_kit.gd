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
const GameFont = preload("res://src/ui/game_font.gd")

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

static var _portrait_cache: Dictionary = {}


static func rarity_color(rarity: String) -> Color:
	return Color.html(String(GameData.RARITIES.get(rarity, {}).get("color", "#9aa0a6")))


## display=true usa a fonte Black (titulos/botoes); texto corrido usa Bold.
static func label(text: String, font_size: int = 20, color: Color = INK,
		outline: int = 0, display: bool = false) -> Label:
	var l: Label = Label.new()
	l.text = text
	var font: Font = GameFont.display() if display else GameFont.body()
	if font != null:
		l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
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
	# Assinatura neo-fantasy: cantos quase retos com chanfro discreto
	# (referencia: paineis tecnicos de borda fina). radius>=999 = pilula.
	if radius >= 999:
		style.set_corner_radius_all(999)
	else:
		var r: int = clampi(radius / 3, 2, 7)
		style.corner_radius_top_left = r + 5
		style.corner_radius_bottom_right = r + 5
		style.corner_radius_top_right = r
		style.corner_radius_bottom_left = r
	style.anti_aliasing = true
	style.content_margin_left = margin_x
	style.content_margin_right = margin_x
	style.content_margin_top = margin_y
	style.content_margin_bottom = margin_y
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 4
	style.shadow_offset = Vector2(0, 3)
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
	if GameFont.display() != null:
		button.add_theme_font_override("font", GameFont.display())
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.55))
	button.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	button.add_theme_constant_override("outline_size", 6)
	# Neo-fantasy: fundo escuro translucido tingido da cor da acao, borda
	# fina brilhante (na referencia o botao e escuro, a cor mora na borda).
	var dark_bg: Color = Color(0.020, 0.045, 0.090, 0.94).lerp(
		Color(base_color.r, base_color.g, base_color.b, 0.94), 0.38)
	var normal: StyleBoxFlat = panel_style(dark_bg,
		base_color.lightened(0.30), 2, 10)
	normal.content_margin_left = 18
	normal.content_margin_right = 18
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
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
	# Brilho de vidro na metade de cima + faixa de energia na base e
	# filete diagonal no canto (identidade v1.1, sem custo de textura).
	var gloss: ColorRect = ColorRect.new()
	gloss.color = Color(1, 1, 1, 0.07)
	gloss.set_anchors_preset(Control.PRESET_TOP_WIDE)
	gloss.offset_bottom = min_height * 0.40
	gloss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(gloss)
	# Barra de acento a esquerda na cor da acao (paleta da referencia).
	var stripe: ColorRect = ColorRect.new()
	stripe.color = base_color.lightened(0.25)
	stripe.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	stripe.offset_right = 6.0
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(stripe)
	var notch: ColorRect = ColorRect.new()
	notch.color = Color(base_color.r, base_color.g, base_color.b, 0.85)
	notch.set_anchors_preset(Control.PRESET_TOP_LEFT)
	notch.offset_right = 26.0
	notch.offset_bottom = 5.0
	notch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(notch)
	button.clip_contents = true
	add_press_feedback(button)
	return button


## Feedback de toque (v0.5): o botao afunda ao apertar e volta ao soltar
## com um leve overshoot — nenhum botao "morto" ao toque, em tela nenhuma.
static func add_press_feedback(button: Button) -> void:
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
		if GameFont.display() != null:
			l.add_theme_font_override("font", GameFont.display())
		l.add_theme_font_size_override("font_size", fs)
		l.add_theme_color_override("font_color", c)
		l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.08, 0.95))
		l.add_theme_constant_override("outline_size", 5)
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
		var slant: float = minf(7.0, h * 0.42)
		var usable: float = w - slant - 2.0
		# Fundo escuro com borda fina.
		draw_colored_polygon(_segment(0.0, w - slant, h, slant),
			Color(0.012, 0.030, 0.065, 0.95))
		var segments: int = 18
		var seg_w: float = usable / float(segments)
		var frac: float = clampf(value / max_value, 0.0, 1.0)
		var ghost_frac: float = clampf(ghost / max_value, 0.0, 1.0)
		for i in segments:
			var x0: float = 1.0 + float(i) * seg_w
			var x1: float = x0 + seg_w - 2.0
			var seg_center: float = (float(i) + 0.5) / float(segments)
			if seg_center <= ghost_frac and ghost_frac > frac:
				draw_colored_polygon(_segment(x0, x1, h, slant),
					Color(1.0, 0.92, 0.72, 0.85))
			if seg_center <= frac:
				# Degrade ao longo da barra (verde->amarelo->vermelho no HP
				# vem da cor passada; aqui clareia rumo a ponta).
				var c: Color = fill.lerp(Color(1, 1, 1), 0.22 * seg_center)
				draw_colored_polygon(_segment(x0, x1, h, slant), c)
				draw_line(Vector2(x0 + slant, 2.0), Vector2(x1 + slant, 2.0),
					Color(1, 1, 1, 0.45), 2.0)
			else:
				draw_colored_polygon(_segment(x0, x1, h, slant),
					Color(0.10, 0.16, 0.28, 0.55))
		draw_polyline(PackedVector2Array([
			Vector2(slant, 1.0), Vector2(w - 1.0, 1.0),
			Vector2(w - slant - 1.0, h - 1.0), Vector2(1.0, h - 1.0),
			Vector2(slant, 1.0)]), Color(0.55, 0.85, 1.0, 0.65), 1.5)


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
		if GameFont.display() != null:
			l.add_theme_font_override("font", GameFont.display())
		l.add_theme_font_size_override("font_size", fs)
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
		var notch: float = minf(16.0, h * 0.45)
		var points: PackedVector2Array = PackedVector2Array([
			Vector2(1, 1), Vector2(w - notch - 1, 1),
			Vector2(w - 1, h * 0.5), Vector2(w - notch - 1, h - 1),
			Vector2(1, h - 1), Vector2(notch + 1, h * 0.5)])
		var bg: Color = Color(0.020, 0.045, 0.090, 0.94).lerp(
			Color(color.r, color.g, color.b, 0.94), 0.55 if active else 0.16)
		draw_colored_polygon(points, bg)
		var border: Color = color.lightened(0.35) if active \
			else Color(color.r, color.g, color.b, 0.45)
		draw_polyline(points + PackedVector2Array([points[0]]), border, 2.0)
		if active:
			draw_line(Vector2(notch + 4, 3), Vector2(w - notch - 4, 3),
				Color(1, 1, 1, 0.55), 2.0)


static func chevron(text: String, color: Color, active: bool = true,
		font_size: int = 16) -> Control:
	var node: NeoChevron = NeoChevron.new()
	node.setup(text, color, active, font_size)
	return node


## Icone quadrado com brilho (referencia: skill/attribute icons).
static func icon_chip(symbol: String, color: Color,
		size_px: float = 34.0, font_size: int = 18) -> PanelContainer:
	var chip: PanelContainer = panel(
		Color(0.020, 0.045, 0.090, 0.94).lerp(
			Color(color.r, color.g, color.b, 0.94), 0.42),
		color.lightened(0.35), 2, 8, 2, 2)
	chip.custom_minimum_size = Vector2(size_px, size_px)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var text: Label = label(symbol, font_size, Color.WHITE, 4, true)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip.add_child(text)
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
	bg_style.set_corner_radius_all(3)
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
	fill_style.set_corner_radius_all(3)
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
	if GameFont.display() != null:
		button.add_theme_font_override("font", GameFont.display())
	button.add_theme_font_size_override("font_size", font_size)
	var ink: Color = Color(0.05, 0.07, 0.22)
	button.add_theme_color_override("font_color", ink)
	button.add_theme_color_override("font_hover_color", ink)
	button.add_theme_color_override("font_pressed_color", ink)
	button.add_theme_color_override("font_disabled_color", Color(0.05, 0.07, 0.22, 0.5))
	button.add_theme_color_override("font_outline_color", Color(1, 0.92, 0.62, 0.9))
	button.add_theme_constant_override("outline_size", 3)
	var normal: StyleBoxFlat = panel_style(Color.html("#f2b63c"),
		Color.html("#ffe9a8"), 3, 14, 18, 8)
	normal.shadow_color = Color(0.95, 0.62, 0.10, 0.55)
	normal.shadow_size = 10
	normal.shadow_offset = Vector2(0, 4)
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
	var gloss: ColorRect = ColorRect.new()
	gloss.color = Color(1, 1, 1, 0.28)
	gloss.set_anchors_preset(Control.PRESET_TOP_WIDE)
	gloss.offset_bottom = min_height * 0.42
	gloss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(gloss)
	var energy: ColorRect = ColorRect.new()
	energy.color = NEO_CYAN
	energy.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	energy.offset_top = -5.0
	energy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(energy)
	button.clip_contents = true
	add_press_feedback(button)
	return button


## Aba da barra inferior fixa (v1.3): ativa = ouro solido (previa),
## inativa = azul-marinho com icone+rotulo claros. Alvo de polegar alto.
static func tab_button(icon: String, text: String, active: bool) -> Button:
	var button: Button = Button.new()
	button.text = icon + "\n" + text
	button.custom_minimum_size = Vector2(0, 62)
	if GameFont.display() != null:
		button.add_theme_font_override("font", GameFont.display())
	button.add_theme_font_size_override("font_size", 17)
	var fg: Color = Color(0.05, 0.07, 0.22) if active else Color(0.82, 0.88, 1.0)
	button.add_theme_color_override("font_color", fg)
	button.add_theme_color_override("font_hover_color", fg)
	button.add_theme_color_override("font_pressed_color", fg)
	button.add_theme_color_override("font_outline_color",
		Color(1, 0.92, 0.62, 0.8) if active else Color(0.02, 0.02, 0.08, 0.9))
	button.add_theme_constant_override("outline_size", 3)
	var normal: StyleBoxFlat = panel_style(
		Color.html("#f2b63c") if active else Color(0.016, 0.035, 0.075, 0.96),
		Color.html("#ffe9a8") if active else Color(0.25, 0.80, 1.0, 0.35),
		2, 10, 6, 4)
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
		var c: Vector2 = size * 0.5
		var r: Vector2 = size * 0.5
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(0, -r.y), c + Vector2(r.x, 0),
			c + Vector2(0, r.y), c + Vector2(-r.x, 0)]), color)
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(0, -r.y * 0.45), c + Vector2(r.x * 0.45, 0),
			c + Vector2(0, r.y * 0.45), c + Vector2(-r.x * 0.45, 0)]),
			Color(0.02, 0.045, 0.090))


static func diamond(size_px: float = 16.0,
		color: Color = Color(0.961, 0.725, 0.129)) -> Control:
	var node: Diamond = Diamond.new(color)
	node.custom_minimum_size = Vector2(size_px, size_px)
	node.size = Vector2(size_px, size_px)
	return node


## Titulo de tela com barra de destaque diagonal (identidade v1.1).
static func accent_bar(color: Color = GOLD, width: float = 150.0) -> ColorRect:
	var bar: ColorRect = ColorRect.new()
	bar.color = color
	bar.custom_minimum_size = Vector2(width, 6)
	bar.size = Vector2(width, 6)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar
