extends Control
## Visual do heroi/inimigo na tela: sprite animado proprio aprovado pelo
## Felipe (26/12/2026) no AnimationSlot, altura padronizada (~180 px) e
## ancora nos pes sobre a sombra no chao -- ninguem flutua. Inimigo olha
## para a esquerda (flip). Ver hero_sprites.gd.
## (Nome do arquivo/cena mantido da estrutura v0.1 para nao quebrar paths.)

const HeroSprites = preload("res://src/ui/hero_sprites.gd")
const GameData = preload("res://src/data/game_data.gd")
const ShadowFighter = preload("res://src/ui/shadow_fighter.gd")
const PixelKit = preload("res://src/ui/pixel_kit.gd")

const GROUND_MARGIN: float = 14.0

var _hero: Dictionary = {}
var _base: String = ""
var _tint: Color = Color(1, 1, 1)
var _flip: bool = false
var _info: Dictionary = {}
var display_scale: float = 1.0 # batalha: frente 1.0, fileira de tras 0.85
var silhouette: bool = false # colecao: heroi que o jogador ainda nao tem
## v1.6 (queixa do Felipe: personagem cortado no card): encaixa o idle
## INTEIRO na caixa do controle, com margem, em vez de escala fixa que
## estourava a caixa e o clip cortava cabeca/espada. Usado na selecao
## (roster + preview grande), cartas e miniaturas. Batalha nao usa:
## la o corpo pode passar da caixa (golpe) sem clip.
var fit_to_box: bool = false
var idle_only: bool = false # menu/card: so idle (VRAM 72,9->11 MiB, perf v1.9)
var static_idle: bool = false # Rodada 6: thumb de lista, 1 frame, sem aura/animacao
var fit_margin: float = 6.0
var _current_scale: float = 3.0 # escala real aplicada no slot
var _lunge_offset: float = 0.0:
	set(value):
		_lunge_offset = value
		_layout()

static var _aura_texture: Texture2D = null
var _shadow: Control = null # forma sombra (sem sprite aprovado)

@onready var body: ColorRect = $Body
@onready var initial_label: Label = $InitialLabel
@onready var name_label: Label = $NameLabel
@onready var note_label: Label = $NoteLabel
@onready var aura: CPUParticles2D = $Aura
@onready var animation_slot: AnimatedSprite2D = $AnimationSlot


func _ready() -> void:
	resized.connect(func() -> void:
		_layout()
		queue_redraw())
	_setup_aura()
	_apply()


func set_hero(hero: Dictionary, flip: bool = false, as_silhouette: bool = false) -> void:
	_hero = hero.duplicate(true)
	_flip = flip
	silhouette = as_silhouette
	if is_node_ready():
		_apply()


func _apply() -> void:
	if _hero.is_empty():
		return
	var hero_id: String = String(_hero.get("id", ""))
	# Forma evoluida (50+50+50 cartas): sprite_base troca o design.
	_base = String(_hero.get("sprite_base", ""))
	if _base == "":
		_base = HeroSprites.base_for(hero_id)
	_tint = HeroSprites.tint_for(hero_id)
	_info = HeroSprites.hero_info(_base)
	var frames: SpriteFrames = null
	if _base != "" and static_idle:
		var thumb_tex: Texture2D = HeroSprites.idle_first_texture(_base)
		if thumb_tex != null:
			frames = SpriteFrames.new()
			frames.remove_animation("default")
			frames.add_animation("idle")
			frames.add_frame("idle", thumb_tex)
	elif _base != "":
		frames = HeroSprites.idle_frames(_base) if idle_only \
			else HeroSprites.sprite_frames(_base)
	if frames == null:
		# Fallback defensivo (na v1.0 todos tem sprite): forma sombra
		# própria, nunca corpo repetido de outro herói.
		body.visible = false
		initial_label.visible = false
		name_label.visible = false
		note_label.visible = false
		animation_slot.visible = false
		if _shadow == null:
			_shadow = ShadowFighter.new()
			add_child(_shadow)
		_shadow.visible = true
		_shadow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_shadow.display_scale = display_scale
		_shadow.set_hero(_hero, _flip, silhouette)
		aura.color = HeroSprites.energy_color(hero_id)
		_layout()
		queue_redraw()
		return
	if _shadow != null:
		_shadow.visible = false
	body.visible = false
	initial_label.visible = false
	name_label.visible = false
	note_label.visible = false
	animation_slot.visible = true
	animation_slot.sprite_frames = frames
	animation_slot.texture_filter = HeroSprites.texture_filter_for(hero_id)
	animation_slot.centered = false # offset=-eixo: o eixo (pes) cai na posicao
	animation_slot.flip_h = _flip
	animation_slot.modulate = Color(0.04, 0.04, 0.10, 0.92) if silhouette else _tint
	var axis: Array = _info.get("axis", [0, 0])
	animation_slot.offset = -Vector2(float(axis[0]), float(axis[1]))
	aura.color = HeroSprites.energy_color(hero_id)
	if static_idle:
		aura.emitting = false
		aura.visible = false
	_layout()
	queue_redraw()
	if not static_idle:
		play_anim("idle")


func _layout() -> void:
	if not is_node_ready():
		return
	if _shadow != null and _shadow.visible:
		_shadow.display_scale = display_scale
		_shadow.position = Vector2(_lunge_offset, 0)
		_shadow.size = size
		var feet_y2: float = size.y - GROUND_MARGIN * display_scale
		aura.position = Vector2(size.x * _anchor_x(), feet_y2 - 4.0)
		return
	if _info.is_empty():
		return
	if fit_to_box:
		_layout_fit()
		return
	var scale_factor: float = HeroSprites.normalized_scale(_info, display_scale) # v1.7 altura padronizada
	_current_scale = scale_factor
	animation_slot.scale = Vector2.ONE * scale_factor
	# Posicao = ponto do eixo MUGEN; pes do idle ficam idle_base*escala
	# abaixo do eixo, entao o eixo sobe isso para os pes tocarem o chao.
	var feet_y: float = size.y - GROUND_MARGIN * display_scale
	animation_slot.position = Vector2(size.x * _anchor_x() + _lunge_offset,
		feet_y - float(_info.get("idle_base_px", 0)) * scale_factor)
	aura.position = Vector2(size.x * _anchor_x(), feet_y - 4.0)


## Encaixe sem corte (v1.6): escala = maior inteira que cabe (fração só
## se a caixa for menor que o corpo em 1x), corpo centrado e pés na
## margem de baixo. O eixo MUGEN dentro do retângulo do idle decide a
## posição do slot; espelhado, o eixo espelha junto.
func _layout_fit() -> void:
	var bounds: Rect2 = HeroSprites.idle_bounds_base(_base)
	if bounds.size.x <= 0.0:
		return
	var s: float = HeroSprites.fit_scale_base(_base, size, fit_margin)
	_current_scale = s
	animation_slot.scale = Vector2.ONE * s
	var rect: Rect2 = HeroSprites.fit_rect_base(_base, size, fit_margin)
	var axis_arr: Array = _info.get("axis", [0, 0])
	var axis_in_bounds: Vector2 = Vector2(float(axis_arr[0]),
		float(axis_arr[1])) - bounds.position
	if _flip:
		axis_in_bounds.x = bounds.size.x - axis_in_bounds.x
	animation_slot.position = rect.position + axis_in_bounds * s \
		+ Vector2(_lunge_offset, 0)
	aura.position = Vector2(size.x * 0.5, size.y - fit_margin - 2.0)


## Retângulo do idle desenhado (prova de não-corte para teste/captura).
func drawn_idle_rect() -> Rect2:
	if fit_to_box:
		return HeroSprites.fit_rect_base(_base, size, fit_margin)
	var bounds: Rect2 = HeroSprites.idle_bounds_base(_base)
	var axis_arr: Array = _info.get("axis", [0, 0])
	var axis_in_bounds: Vector2 = Vector2(float(axis_arr[0]),
		float(axis_arr[1])) - bounds.position
	if _flip:
		axis_in_bounds.x = bounds.size.x - axis_in_bounds.x
	return Rect2(animation_slot.position - axis_in_bounds * _current_scale,
		bounds.size * _current_scale)


func _draw() -> void:
	if _info.is_empty() or (_shadow != null and _shadow.visible):
		return # a sombra desenha o proprio chao/anel
	var ground_scale: float = _current_scale / 3.0 if fit_to_box \
		else display_scale
	var center: Vector2 = Vector2(size.x * (0.5 if fit_to_box else _anchor_x()),
		size.y - (fit_margin if fit_to_box else GROUND_MARGIN * display_scale) + 3.0)
	PixelKit.px_disc(self, center, 70.0 * ground_scale, Color(0, 0, 0, 0.42), 0.26)
	var rarity: String = String(_hero.get("rarity", "comum"))
	var ring_color: Color = Color.html(String(
		GameData.RARITIES.get(rarity, {}).get("color", "#9aa0a6")))
	ring_color.a = 0.55
	PixelKit.px_ring(self, center, 72.0 * ground_scale, ring_color, 5.0, 0.26)


func _setup_aura() -> void:
	if _aura_texture == null:
		# Particula da aura = bloco pixel duro (v1.4), sem degradê radial.
		var img: Image = Image.create(8, 8, false, Image.FORMAT_RGBA8)
		img.fill(Color(1, 1, 1, 1))
		_aura_texture = ImageTexture.create_from_image(img)
	aura.texture = _aura_texture
	aura.amount = 26 # teto por heroi; so emite com ultimate pronto
	aura.lifetime = 0.75
	aura.direction = Vector2(0, -1)
	aura.spread = 16.0
	aura.gravity = Vector2(0, -70)
	aura.initial_velocity_min = 75.0
	aura.initial_velocity_max = 140.0
	aura.scale_amount_min = 0.7
	aura.scale_amount_max = 1.5
	aura.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	aura.emission_rect_extents = Vector2(44, 4)
	aura.local_coords = true
	aura.emitting = false


## Aura subindo + particulas orbitando = ultimate pronto (100 de energia).
func set_ult_ready(ready: bool) -> void:
	if is_node_ready():
		aura.emitting = ready and (animation_slot.visible
			or (_shadow != null and _shadow.visible))


## Toca animacao do conjunto aprovado. Retorna a duracao real em segundos
## (ja dividida pelo speed_scale) para a tela sincronizar VFX/som.
func play_anim(anim_name: String, speed_scale: float = 1.0) -> float:
	if _shadow != null and _shadow.visible:
		return _shadow.play_anim(anim_name, speed_scale)
	if animation_slot == null or animation_slot.sprite_frames == null \
			or not animation_slot.sprite_frames.has_animation(anim_name):
		return 0.0
	animation_slot.speed_scale = speed_scale
	animation_slot.play(anim_name)
	return HeroSprites.animation_duration(_base, anim_name) / maxf(speed_scale, 0.01)


func current_anim() -> String:
	if _shadow != null and _shadow.visible:
		return _shadow.current_anim()
	if animation_slot == null:
		return ""
	return String(animation_slot.animation)


## Flash branco no alvo + empurrao curto (game feel do impacto).
func flash_hit(direction: float) -> void:
	if silhouette:
		return
	if _shadow != null and _shadow.visible:
		_shadow.flash_hit(direction)
		var base_off: float = _lunge_offset
		var knock2: Tween = create_tween()
		knock2.tween_property(self, "_lunge_offset", base_off + direction * 16.0, 0.06)
		knock2.tween_property(self, "_lunge_offset", base_off, 0.18)
		return
	if animation_slot == null or not animation_slot.visible:
		return
	animation_slot.modulate = Color(2.2, 2.2, 2.2)
	var tween: Tween = create_tween()
	tween.tween_property(animation_slot, "modulate", _tint, 0.22)
	var base_offset: float = _lunge_offset
	var knock: Tween = create_tween()
	knock.tween_property(self, "_lunge_offset", base_offset + direction * 16.0, 0.06)
	knock.tween_property(self, "_lunge_offset", base_offset, 0.18)


## Avanco em direcao ao alvo e volta (ataque basico/especial corpo a corpo).
func lunge(direction: float, distance: float = 54.0, duration: float = 0.34) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(self, "_lunge_offset", direction * distance, duration * 0.4) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "_lunge_offset", 0.0, duration * 0.6) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


## Pes em coordenadas do PAI (arena), sem transform de camera: e o
## sistema de coordenadas do VFX (v1.6, camera da ultimate escala
## arena+VFX juntos; posicao global contaria a camera duas vezes).
func feet_local() -> Vector2:
	if fit_to_box:
		return position + Vector2(size.x * 0.5 + _lunge_offset,
			size.y - fit_margin)
	return position + Vector2(size.x * _anchor_x() + _lunge_offset,
		size.y - GROUND_MARGIN * display_scale)


func axis_local() -> Vector2:
	if animation_slot == null:
		return feet_local()
	return position + animation_slot.position


func feet_global() -> Vector2:
	if fit_to_box:
		return global_position + Vector2(size.x * 0.5 + _lunge_offset,
			size.y - fit_margin)
	return global_position + Vector2(size.x * _anchor_x() + _lunge_offset,
		size.y - GROUND_MARGIN * display_scale)


## Frame atual do sprite aprovado (para afterimage/motion trail do dash).
func current_frame_texture() -> Texture2D:
	if animation_slot == null or animation_slot.sprite_frames == null:
		return null
	var anim: StringName = animation_slot.animation
	if not animation_slot.sprite_frames.has_animation(anim):
		return null
	return animation_slot.sprite_frames.get_frame_texture(anim, animation_slot.frame)


## Posicao do eixo (pes) em coordenadas globais, para o afterimage casar
## exatamente com o sprite na tela.
func axis_global() -> Vector2:
	if animation_slot == null:
		return feet_global()
	return animation_slot.global_position


## Preparacao do golpe (v1.1): agacha/estica o corpo inteiro a partir dos
## pes (squash & stretch de apresentacao; sprite aprovado nao muda).
func anticipation(crouch: bool, duration: float = 0.14) -> void:
	if animation_slot == null or not animation_slot.visible:
		return
	var tween: Tween = create_tween()
	var target: Vector2 = Vector2(1.06, 0.92) if crouch else Vector2(0.96, 1.05)
	# Escala relativa ao tamanho REAL atual do slot (inteira/fit).
	var base_scale: float = _current_scale
	tween.tween_property(animation_slot, "scale",
		Vector2(base_scale * target.x, base_scale * target.y), duration) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(animation_slot, "scale",
		Vector2.ONE * base_scale, duration * 1.4) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func center_global() -> Vector2:
	return feet_global() + Vector2(0, -95.0 * display_scale)


## Inimigo espelhado estende o corpo para a direita do eixo; ancora a
## esquerda do centro para nao cortar na borda da arena.
func _anchor_x() -> float:
	return 0.40 if _flip else 0.5


func sprite_frames() -> SpriteFrames:
	if _shadow != null and _shadow.visible:
		return null # cut-in de sombra usa o proprio lutador-sombra
	return animation_slot.sprite_frames if animation_slot != null else null


func is_shadow() -> bool:
	return _shadow != null and _shadow.visible


func shadow_fighter() -> Control:
	return _shadow


func axis() -> Vector2:
	var a: Array = _info.get("axis", [0, 0])
	return Vector2(float(a[0]), float(a[1]))


func sprite_scale() -> float:
	return _current_scale


func is_flipped() -> bool:
	return _flip
