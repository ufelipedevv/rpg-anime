extends RefCounted
## Kit visual compartilhado das telas (v0.2): painéis, botões grandes,
## placas, barras com número e retratos. Só apresentação — nenhuma regra.
## Tudo legível deitado no moto g05: texto com contorno, botões de polegar.

const GameData = preload("res://src/data/game_data.gd")
const HeroSprites = preload("res://src/ui/hero_sprites.gd")
const ShadowFighter = preload("res://src/ui/shadow_fighter.gd")
const GameFont = preload("res://src/ui/game_font.gd")

const INK: Color = Color(0.98, 0.98, 1.0)
const MUTED: Color = Color(0.78, 0.80, 0.90)
const PANEL_BG: Color = Color(0.07, 0.07, 0.16, 0.88)
const GOLD: Color = Color(0.961, 0.725, 0.129) # #f5b921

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
	style.set_corner_radius_all(radius)
	style.content_margin_left = margin_x
	style.content_margin_right = margin_x
	style.content_margin_top = margin_y
	style.content_margin_bottom = margin_y
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 6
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
	var normal: StyleBoxFlat = panel_style(base_color, base_color.lightened(0.35), 2, 14)
	normal.content_margin_left = 18
	normal.content_margin_right = 18
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = base_color.lightened(0.14)
	hover.border_color = Color(1, 1, 1, 0.85)
	var pressed: StyleBoxFlat = normal.duplicate()
	pressed.bg_color = base_color.darkened(0.18)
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
	# Brilho de vidro na metade de cima (visual mobile premium).
	var gloss: ColorRect = ColorRect.new()
	gloss.color = Color(1, 1, 1, 0.16)
	gloss.set_anchors_preset(Control.PRESET_TOP_WIDE)
	gloss.offset_bottom = min_height * 0.42
	gloss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(gloss)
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


## Barra grossa com número dentro (HP verde/vermelho, energia azul/dourada).
static func stat_bar(value: int, max_value: int, fill: Color, height: float,
		text: String, font_size: int = 15) -> Control:
	var holder: Control = Control.new()
	holder.custom_minimum_size = Vector2(0, height)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar: ProgressBar = ProgressBar.new()
	bar.min_value = 0
	bar.max_value = maxi(1, max_value)
	bar.value = clampi(value, 0, max_value)
	bar.show_percentage = false
	bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color(0.04, 0.04, 0.09, 0.92)
	bg.set_corner_radius_all(int(height * 0.42))
	bg.border_color = Color(1, 1, 1, 0.35)
	bg.set_border_width_all(1)
	var fill_style: StyleBoxFlat = StyleBoxFlat.new()
	fill_style.bg_color = fill
	fill_style.set_corner_radius_all(int(height * 0.42))
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill_style)
	holder.add_child(bar)
	var number: Label = label(text, font_size, Color.WHITE, 5)
	number.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	holder.add_child(number)
	holder.set_meta("bar", bar)
	holder.set_meta("number", number)
	return holder


static func set_stat_bar(holder: Control, value: int, max_value: int,
		fill: Color, text: String) -> void:
	var bar: ProgressBar = holder.get_meta("bar")
	var number: Label = holder.get_meta("number")
	bar.max_value = maxi(1, max_value)
	var target: float = float(clampi(value, 0, max_value))
	if bar.is_inside_tree() and absf(bar.value - target) > 0.5:
		var tween: Tween = bar.create_tween()
		tween.tween_property(bar, "value", target, 0.35).set_trans(Tween.TRANS_QUAD) \
			.set_ease(Tween.EASE_OUT)
	else:
		bar.value = target
	var fill_style: StyleBoxFlat = bar.get_theme_stylebox("fill").duplicate()
	fill_style.bg_color = fill
	bar.add_theme_stylebox_override("fill", fill_style)
	number.text = text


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
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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
	bg_style.set_corner_radius_all(int(height * 0.5))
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
	fill_style.set_corner_radius_all(int(height * 0.5))
	fill_panel.add_theme_stylebox_override("panel", fill_style)
	fill_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(fill_panel)
	return holder
