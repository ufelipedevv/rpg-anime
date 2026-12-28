extends Control
## VFX exagerado estilo anime com orcamento de performance (moto g05):
## - Pooling de verdade: particulas/aneis/raios/projeteis sao dados em arrays
##   com TETO (MAX_PARTICLES etc.), numeros de dano sao Labels reutilizados.
##   Nada de instanciar/liberar centenas de nos por segundo.
## - Efeito mora nesta camada visual separada: nunca mexe em posicao, turno
##   ou regra de batalha. A tela pede o efeito e segue o fluxo.
## - Acessibilidade: reduce_fx corta shake/flash/particulas (toggle no hub).
##   Flash forte no maximo ~3x/s (limite de fotossensibilidade).
## VFX foi isentado de aprovacao previa pelo Felipe (26/12/2026).

const ShadowFighter = preload("res://src/ui/shadow_fighter.gd")
const GameFont = preload("res://src/ui/game_font.gd")

const MAX_PARTICLES: int = 220
const MAX_PARTICLES_REDUCED: int = 80
const MAX_RINGS: int = 24
const MAX_BEAMS: int = 12
const DAMAGE_LABEL_POOL: int = 14

var reduce_fx: bool = false # legado: reduz tudo de uma vez
var reduce_shake: bool = false
var reduce_flash: bool = false
var reduce_particles: bool = false
var shake_target: Control = null

var _particles: Array = []
var _rings: Array = []
var _beams: Array = []
var _projectiles: Array = []
var _slashes: Array = [] # v1.1 cortes em arco
var _shockwaves: Array = [] # v1.1 ondas achatadas no chao
var _afterimages: Array = [] # v1.1 fantasmas do dash {node,life,max_life}
var _damage_labels: Array = [] # {label, pos, vel, life, max_life}
var _flash_alpha: float = 0.0
var _flash_color: Color = Color(1, 1, 1)
var _last_strong_flash_msec: int = 0
var _shake_amount: float = 0.0
var _hitstop_until_msec: int = 0
var _portal: Dictionary = {}
var _cutin: Dictionary = {}
var _cutin_root: Control
var _cutin_dim: ColorRect
var _cutin_sprite: AnimatedSprite2D
var _cutin_shadow: Control = null
var _cutin_band: ColorRect
var _cutin_title: Label
var _cutin_subtitle: Label
var _cutin_hint: Label
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rng.randomize()
	for i in DAMAGE_LABEL_POOL:
		var label: Label = Label.new()
		label.visible = false
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		label.add_theme_constant_override("outline_size", 8)
		if GameFont.display() != null:
			label.add_theme_font_override("font", GameFont.display())
		add_child(label)
		_damage_labels.append({"label": label, "pos": Vector2.ZERO,
			"vel": Vector2.ZERO, "life": 0.0, "max_life": 1.0})
	_build_cutin()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _particle_cap() -> int:
	return MAX_PARTICLES_REDUCED if (reduce_fx or reduce_particles) else MAX_PARTICLES


# ------------------------------------------------------------------ emissores
func burst(pos: Vector2, color: Color, count: int, speed: float = 260.0,
		size: float = 5.0, life: float = 0.5, gravity: float = 500.0) -> void:
	for i in count:
		if _particles.size() >= _particle_cap():
			return
		var angle: float = _rng.randf_range(0.0, TAU)
		var vel: Vector2 = Vector2(cos(angle), sin(angle)) * speed * _rng.randf_range(0.3, 1.0)
		_particles.append({"pos": pos, "vel": vel, "life": life * _rng.randf_range(0.6, 1.0),
			"max_life": life, "size": size * _rng.randf_range(0.6, 1.4),
			"color": color, "gravity": gravity, "shape": 0})


func sparks(pos: Vector2, color: Color, count: int, speed: float = 520.0) -> void:
	for i in count:
		if _particles.size() >= _particle_cap():
			return
		var angle: float = _rng.randf_range(0.0, TAU)
		var vel: Vector2 = Vector2(cos(angle), sin(angle)) * speed * _rng.randf_range(0.5, 1.0)
		_particles.append({"pos": pos, "vel": vel, "life": 0.28,
			"max_life": 0.28, "size": _rng.randf_range(14.0, 30.0),
			"color": color, "gravity": 0.0, "shape": 1})


func ring(pos: Vector2, color: Color, max_radius: float = 90.0,
		width: float = 6.0, life: float = 0.35) -> void:
	if _rings.size() >= MAX_RINGS:
		_rings.pop_front()
	_rings.append({"pos": pos, "radius": 8.0, "max_radius": max_radius,
		"width": width, "life": life, "max_life": life, "color": color})


func aura_burst(pos: Vector2, color: Color, count: int = 26) -> void:
	for i in count:
		if _particles.size() >= _particle_cap():
			return
		var offset: Vector2 = Vector2(_rng.randf_range(-46.0, 46.0), _rng.randf_range(-10.0, 6.0))
		_particles.append({"pos": pos + offset,
			"vel": Vector2(_rng.randf_range(-25.0, 25.0), _rng.randf_range(-320.0, -180.0)),
			"life": _rng.randf_range(0.4, 0.8), "max_life": 0.8,
			"size": _rng.randf_range(4.0, 9.0), "color": color,
			"gravity": -260.0, "shape": 0})


func beam(from_pos: Vector2, to_pos: Vector2, color: Color,
		width: float = 26.0, life: float = 0.4) -> void:
	if _beams.size() >= MAX_BEAMS:
		_beams.pop_front()
	_beams.append({"from": from_pos, "to": to_pos, "color": color,
		"width": width, "life": life, "max_life": life})
	var steps: int = 10
	for i in steps:
		burst(from_pos.lerp(to_pos, float(i) / float(steps)), color, 2, 90.0, 4.0, 0.35, 0.0)


func projectile(from_pos: Vector2, to_pos: Vector2, color: Color,
		duration: float = 0.32, element: String = "energia") -> void:
	_projectiles.append({"from": from_pos, "to": to_pos, "color": color,
		"t": 0.0, "duration": maxf(duration, 0.05), "element": element})


## Corte em arco (slash) na direcao do golpe: 2-3 laminas de luz paralelas
## com nucleo branco. Vento ganha cortes horizontais longos; fisico, um
## corte diagonal pesado.
func slash(pos: Vector2, direction: float, color: Color, power: int = 1,
		element: String = "fisico") -> void:
	var count: int = 3 if element == "vento" else (2 if power >= 2 else 1)
	for i in count:
		_slashes.append({"pos": pos + Vector2(0, float(i - 1) * 26.0),
			"dir": direction, "color": color, "t": 0.0,
			"life": 0.30, "max_life": 0.30,
			"radius": (120.0 if element == "vento" else 92.0) * (1.0 + 0.28 * float(power - 1)),
			"angle": -0.55 + float(i) * 0.38, "width": 13.0 + 5.0 * float(power - 1)})


## Onda de choque achatada no chao (terra/impacto pesado/ultimate).
func shockwave(pos: Vector2, color: Color, max_radius: float = 170.0,
		width: float = 9.0, life: float = 0.45) -> void:
	_shockwaves.append({"pos": pos, "radius": 16.0, "max_radius": max_radius,
		"width": width, "life": life, "max_life": life, "color": color})
	# Poeira/terra levantando nas bordas da onda.
	for i in 12:
		if _particles.size() >= _particle_cap():
			break
		var side: float = -1.0 if i % 2 == 0 else 1.0
		_particles.append({"pos": pos + Vector2(side * _rng.randf_range(20.0, 70.0), 0),
			"vel": Vector2(side * _rng.randf_range(140.0, 300.0),
				_rng.randf_range(-190.0, -70.0)),
			"life": 0.55, "max_life": 0.55, "size": _rng.randf_range(4.0, 9.0),
			"color": color, "gravity": 620.0, "shape": 2})


## Explosao: nucleo de fogo, fumaca subindo, anel e flash (fogo/ultimate).
func explosion(pos: Vector2, color: Color, power: int = 2) -> void:
	var scale_factor: float = 1.0 + 0.5 * float(power - 1)
	burst(pos, Color.html("#ffd23f"), int(18 * scale_factor), 380.0 * scale_factor, 7.0, 0.45, -120.0)
	burst(pos, color, int(20 * scale_factor), 300.0 * scale_factor, 8.0, 0.6, -60.0)
	for i in int(10 * scale_factor): # fumaca
		if _particles.size() >= _particle_cap():
			break
		_particles.append({"pos": pos + Vector2(_rng.randf_range(-34.0, 34.0),
				_rng.randf_range(-20.0, 10.0)),
			"vel": Vector2(_rng.randf_range(-40.0, 40.0), _rng.randf_range(-150.0, -70.0)),
			"life": _rng.randf_range(0.6, 1.0), "max_life": 1.0,
			"size": _rng.randf_range(13.0, 24.0),
			"color": Color(0.16, 0.14, 0.18, 0.55), "gravity": -90.0, "shape": 0})
	ring(pos, color, 120.0 * scale_factor, 9.0, 0.42)
	flash(color, 0.16 + 0.08 * float(power - 1), power >= 3)


## Rastro de energia entre dois pontos (dash/projétil): particulas ao longo
## da linha, forma conforme o elemento.
func energy_trail(from_pos: Vector2, to_pos: Vector2, color: Color,
		element: String = "energia", count: int = 14) -> void:
	var shape: int = 3 if element == "agua" else (2 if element == "terra" else 0)
	for i in count:
		if _particles.size() >= _particle_cap():
			return
		var t: float = float(i) / float(maxi(1, count - 1))
		_particles.append({"pos": from_pos.lerp(to_pos, t)
				+ Vector2(_rng.randf_range(-9.0, 9.0), _rng.randf_range(-16.0, 16.0)),
			"vel": Vector2(_rng.randf_range(-24.0, 24.0),
				_rng.randf_range(-70.0, -16.0) if element in ["fogo", "energia"] else _rng.randf_range(-24.0, 24.0)),
			"life": _rng.randf_range(0.28, 0.5), "max_life": 0.5,
			"size": _rng.randf_range(4.0, 9.0), "color": color,
			"gravity": -140.0 if element in ["fogo", "energia"] else 60.0,
			"shape": shape})


## Fantasma do dash (motion trail): copia translucida do frame atual do
## sprite aprovado, some em ~0,28s. Pool pequeno, sem instanciar em massa.
func afterimage(texture: Texture2D, pos: Vector2, draw_scale: float,
		flip: bool, color: Color, axis: Vector2) -> void:
	if texture == null:
		return
	var node: Sprite2D = null
	for entry in _afterimages:
		if float(entry["life"]) <= 0.0:
			node = entry["node"]
			entry["life"] = 0.28
			entry["max_life"] = 0.28
			break
	if node == null:
		if _afterimages.size() >= 14:
			return
		node = Sprite2D.new()
		node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		node.centered = false
		node.z_index = -1
		add_child(node)
		_afterimages.append({"node": node, "life": 0.28, "max_life": 0.28})
	node.texture = texture
	node.offset = -axis
	node.scale = Vector2.ONE * draw_scale
	node.flip_h = flip
	node.position = pos
	node.modulate = Color(color.r, color.g, color.b, 0.42)
	node.visible = true


func damage_number(pos: Vector2, amount: int, crit: bool) -> void:
	var slot: Dictionary = {}
	for entry in _damage_labels:
		if float(entry["life"]) <= 0.0:
			slot = entry
			break
	if slot.is_empty():
		slot = _damage_labels[0]
	var label: Label = slot["label"]
	label.text = ("%d!" % amount) if crit else str(amount)
	label.add_theme_font_size_override("font_size", 46 if crit else 30)
	label.add_theme_color_override("font_color",
		Color.html("#ffd23f") if crit else Color(1, 1, 1))
	slot["pos"] = pos + Vector2(_rng.randf_range(-14.0, 14.0), -10.0)
	# Posiciona ja no spawn: sem isso o label aparece 1 frame no canto (0,0).
	label.size = label.get_minimum_size()
	label.position = (slot["pos"] as Vector2) - label.size * 0.5
	label.visible = true
	slot["vel"] = Vector2(_rng.randf_range(-30.0, 30.0), -150.0)
	slot["life"] = 0.85
	slot["max_life"] = 0.85
	label.pivot_offset = label.size * 0.5
	label.scale = Vector2.ONE * (1.55 if crit else 1.3)


func flash(color: Color, alpha: float, strong: bool = false) -> void:
	if strong:
		var now: int = Time.get_ticks_msec()
		if now - _last_strong_flash_msec < 340: # no maximo ~3 flashes fortes/s
			return
		_last_strong_flash_msec = now
	_flash_color = color
	_flash_alpha = maxf(_flash_alpha, alpha * (0.35 if (reduce_fx or reduce_flash) else 1.0))


func shake(amount: float) -> void:
	_shake_amount = maxf(_shake_amount, amount * (0.25 if (reduce_fx or reduce_shake) else 1.0))


func hit_stop(seconds: float) -> void:
	var real_seconds: float = seconds * (0.5 if (reduce_fx or reduce_shake) else 1.0)
	Engine.time_scale = 0.05
	_hitstop_until_msec = Time.get_ticks_msec() + int(real_seconds * 1000.0)


## Impacto completo: faisca + anel + flash + numero + shake + hit-stop.
## power: 1 basico, 2 especial, 3 ultimate.
func impact(pos: Vector2, color: Color, power: int, amount: int, crit: bool) -> void:
	var scale_factor: float = 1.0 + 0.55 * float(power - 1)
	burst(pos, color, int(16 * scale_factor), 300.0 * scale_factor, 5.5, 0.5)
	burst(pos, Color(1, 1, 1), int(8 * scale_factor), 200.0, 4.0, 0.35, 200.0)
	sparks(pos, color, int(10 * scale_factor), 560.0 * scale_factor)
	ring(pos, color, 80.0 * scale_factor, 6.0 + 2.0 * float(power), 0.38)
	if power >= 2:
		ring(pos, Color(1, 1, 1, 0.8), 55.0 * scale_factor, 4.0, 0.3)
	damage_number(pos, amount, crit)
	flash(Color(1, 1, 1), 0.10 + 0.11 * float(power - 1), power >= 3)
	shake(4.0 + 5.0 * float(power - 1) + (4.0 if crit else 0.0))
	hit_stop(0.045 + 0.03 * float(power - 1) + (0.03 if crit else 0.0))


## Impacto com identidade por elemento (v1.1) -- nada de efeito generico:
## fisico=slash pesado, fogo=explosao/chamas, vento=cortes horizontais,
## terra=pedras+shockwave no chao, agua=gotas+anel, energia=raio/nucleo.
func impact_elemental(pos: Vector2, feet_pos: Vector2, color: Color,
		power: int, amount: int, crit: bool, element: String,
		direction: float) -> void:
	match element:
		"fogo":
			explosion(pos, Color.html("#ff5a2e"), power)
			aura_burst(feet_pos, Color.html("#ff6a2e"), 16 + 8 * power)
			slash(pos, direction, Color.html("#ffb02e"), power, "fogo")
		"vento":
			slash(pos, direction, Color.html("#3ddc97"), power, "vento")
			sparks(pos, Color(1, 1, 1), 8 + 5 * power, 640.0)
			energy_trail(pos + Vector2(-direction * 150.0, 6), pos + Vector2(direction * 60.0, -6),
				Color.html("#3ddc97"), "vento", 12)
		"terra":
			shockwave(feet_pos, Color.html("#c98a4b"), 130.0 + 55.0 * float(power), 10.0)
			for i in 12 + 7 * power: # pedras voando
				if _particles.size() >= _particle_cap():
					break
				_particles.append({"pos": feet_pos + Vector2(_rng.randf_range(-30.0, 30.0), -4),
					"vel": Vector2(_rng.randf_range(-260.0, 260.0), _rng.randf_range(-430.0, -170.0)),
					"life": 0.65, "max_life": 0.65, "size": _rng.randf_range(5.0, 11.0),
					"color": Color.html("#c98a4b") if i % 3 else Color.html("#8a5a30"),
					"gravity": 900.0, "shape": 2})
			slash(pos, direction, Color.html("#e8b06a"), power, "terra")
		"agua":
			ring(pos, Color.html("#2e9bff"), 95.0 + 30.0 * float(power), 8.0, 0.45)
			ring(pos, Color(1, 1, 1, 0.85), 62.0 + 20.0 * float(power), 4.0, 0.36)
			for i in 16 + 8 * power: # gotas em arco
				if _particles.size() >= _particle_cap():
					break
				var ang: float = _rng.randf_range(-2.6, -0.5)
				_particles.append({"pos": pos,
					"vel": Vector2(cos(ang), sin(ang)) * _rng.randf_range(200.0, 430.0),
					"life": 0.6, "max_life": 0.6, "size": _rng.randf_range(4.0, 8.0),
					"color": Color.html("#57c8ff") if i % 3 else Color(1, 1, 1),
					"gravity": 760.0, "shape": 3})
			slash(pos, direction, Color.html("#57c8ff"), power, "agua")
		_: # fisico / energia: slash na cor do heroi + nucleo
			slash(pos, direction, color, power, "fisico")
			burst(pos, color, 12 + 8 * power, 320.0, 5.5, 0.5)
			sparks(pos, Color(1, 1, 1), 8 + 4 * power, 580.0)
	# Base comum proporcional (numero, flash, shake, hit-stop).
	damage_number(pos, amount, crit)
	flash(Color(1, 1, 1), 0.08 + 0.10 * float(power - 1), power >= 3)
	shake(4.0 + 5.0 * float(power - 1) + (4.0 if crit else 0.0))
	hit_stop(0.045 + 0.03 * float(power - 1) + (0.03 if crit else 0.0))
	if power >= 3:
		shockwave(feet_pos, color, 220.0, 11.0, 0.55)
		ring(pos, color, 150.0, 9.0, 0.5)


# --------------------------------------------------------------------- portal
## Portal de invocacao na cor da classe (cinza/verde/azul/roxo/dourado).
## Lendario (dourado) ganha pilar de luz maior + shake.
func portal(pos: Vector2, color: Color, legendary: bool = false) -> void:
	_portal = {"pos": pos, "color": color, "t": 0.0,
		"duration": 1.5 if legendary else 1.1, "legendary": legendary}
	ring(pos, color, 150.0 if legendary else 115.0, 8.0, 0.6)
	if legendary:
		shake(9.0)
		flash(color, 0.30, true)


func portal_active() -> bool:
	return not _portal.is_empty()


# --------------------------------------------------------------------- cut-in
func _build_cutin() -> void:
	_cutin_root = Control.new()
	_cutin_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cutin_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cutin_root.visible = false
	add_child(_cutin_root)
	_cutin_dim = ColorRect.new()
	_cutin_dim.color = Color(0.02, 0.02, 0.06, 0.72)
	_cutin_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cutin_root.add_child(_cutin_dim)
	_cutin_band = ColorRect.new()
	_cutin_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cutin_root.add_child(_cutin_band)
	_cutin_sprite = AnimatedSprite2D.new()
	_cutin_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cutin_sprite.centered = false
	_cutin_root.add_child(_cutin_sprite)
	_cutin_title = Label.new()
	if GameFont.display() != null:
		_cutin_title.add_theme_font_override("font", GameFont.display())
	_cutin_title.add_theme_font_size_override("font_size", 54)
	_cutin_title.add_theme_color_override("font_color", Color(1, 1, 1))
	_cutin_title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_cutin_title.add_theme_constant_override("outline_size", 10)
	_cutin_root.add_child(_cutin_title)
	_cutin_subtitle = Label.new()
	if GameFont.display() != null:
		_cutin_subtitle.add_theme_font_override("font", GameFont.display())
	_cutin_subtitle.add_theme_font_size_override("font_size", 30)
	_cutin_subtitle.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_cutin_subtitle.add_theme_constant_override("outline_size", 8)
	_cutin_root.add_child(_cutin_subtitle)
	_cutin_hint = Label.new()
	if GameFont.body() != null:
		_cutin_hint.add_theme_font_override("font", GameFont.body())
	_cutin_hint.add_theme_font_size_override("font_size", 19)
	_cutin_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	_cutin_hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_cutin_hint.add_theme_constant_override("outline_size", 6)
	_cutin_hint.text = "toque para pular ▸▸"
	_cutin_root.add_child(_cutin_hint)


## Cut-in de ultimate: retrato grande + nome da tecnica, pulavel (clique/tecla
## tratados pela tela chamando skip_cutin). Nao trava a batalha.
func show_cutin(frames: SpriteFrames, axis: Vector2, sprite_scale: float,
		flip: bool, hero_name: String, technique: String, color: Color,
		duration: float = 1.05) -> void:
	_cutin = {"t": 0.0, "duration": duration, "color": color, "flip": flip}
	_cutin_root.visible = true
	_cutin_band.color = Color(color.r, color.g, color.b, 0.85)
	if _cutin_shadow != null:
		_cutin_shadow.visible = false
	_cutin_sprite.visible = true
	_cutin_sprite.sprite_frames = frames
	_cutin_sprite.offset = -axis
	_cutin_sprite.scale = Vector2.ONE * sprite_scale * 2.1
	_cutin_sprite.flip_h = flip
	_cutin_sprite.modulate = Color(1, 1, 1)
	if frames != null and frames.has_animation("ultimate"):
		_cutin_sprite.play("ultimate")
	_cutin_title.text = technique.to_upper()
	_cutin_subtitle.text = hero_name
	_cutin_subtitle.add_theme_color_override("font_color", color)
	_update_cutin(0.0)


## Cut-in de ultimate de heroi-sombra: silhueta gigante + nome da tecnica.
func show_cutin_shadow(hero: Dictionary, flip: bool, technique: String,
		color: Color, duration: float = 1.05) -> void:
	_cutin = {"t": 0.0, "duration": duration, "color": color, "flip": flip,
		"shadow": true}
	_cutin_root.visible = true
	_cutin_band.color = Color(color.r, color.g, color.b, 0.85)
	_cutin_sprite.visible = false
	if _cutin_shadow == null:
		_cutin_shadow = ShadowFighter.new()
		_cutin_root.add_child(_cutin_shadow)
	_cutin_shadow.visible = true
	_cutin_shadow.display_scale = 2.6
	_cutin_shadow.size = Vector2(560, 540)
	_cutin_shadow.set_hero(hero, flip)
	_cutin_shadow.play_anim("ultimate")
	_cutin_title.text = technique.to_upper()
	_cutin_subtitle.text = String(hero.get("name", ""))
	_cutin_subtitle.add_theme_color_override("font_color", color)
	_update_cutin(0.0)


## Cura: cruzes verdes subindo + numero verde.
func heal_fx(pos: Vector2, amount: int) -> void:
	aura_burst(pos + Vector2(0, 40), Color.html("#3ddc6e"), 22)
	ring(pos + Vector2(0, 30), Color.html("#3ddc6e"), 80.0, 5.0, 0.45)
	_float_text(pos, "+%d" % amount, Color.html("#5aff8a"), 34)


## Revive: pilar de luz dourado + anel grande.
func revive_fx(pos: Vector2) -> void:
	beam(pos + Vector2(0, -340), pos + Vector2(0, 30), Color.html("#ffd23f"), 46.0, 0.7)
	aura_burst(pos + Vector2(0, 40), Color.html("#ffd23f"), 34)
	ring(pos + Vector2(0, 30), Color.html("#ffd23f"), 120.0, 7.0, 0.6)
	flash(Color.html("#ffd23f"), 0.18, true)
	_float_text(pos, "VOLTOU!", Color.html("#ffd23f"), 36)


## Chefao muda de fase: explosao de aura + aviso.
func boss_phase_fx(pos: Vector2, color: Color) -> void:
	burst(pos, color, 40, 420.0, 7.0, 0.7)
	sparks(pos, color, 18, 640.0)
	ring(pos, color, 170.0, 9.0, 0.55)
	ring(pos, Color(1, 1, 1, 0.85), 110.0, 5.0, 0.45)
	flash(color, 0.22, true)
	shake(11.0)
	_float_text(pos + Vector2(0, -70), "FASE 2!", Color.html("#ff5a5a"), 44)


func _float_text(pos: Vector2, text: String, color: Color, font_size: int) -> void:
	var slot: Dictionary = {}
	for entry in _damage_labels:
		if float(entry["life"]) <= 0.0:
			slot = entry
			break
	if slot.is_empty():
		slot = _damage_labels[0]
	var label: Label = slot["label"]
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	slot["pos"] = pos + Vector2(0, -60)
	label.size = label.get_minimum_size()
	label.position = (slot["pos"] as Vector2) - label.size * 0.5
	label.visible = true
	slot["vel"] = Vector2(0, -110.0)
	slot["life"] = 1.0
	slot["max_life"] = 1.0
	label.pivot_offset = label.size * 0.5
	label.scale = Vector2.ONE * 1.25


## Status aplicado/tick (v0.4): cada um com leitura propria.
## queimadura = chamas subindo; veneno = bolhas verdes; atordoamento =
## estrelas girando (arco de pontos); escudo = bolha translucida.
func status_fx(pos: Vector2, status_id: String, amount: int = 0) -> void:
	match status_id:
		"queimadura":
			aura_burst(pos + Vector2(0, 46), Color.html("#ff6a2e"), 24)
			aura_burst(pos + Vector2(0, 46), Color.html("#ffd23f"), 10)
			_float_text(pos + Vector2(0, -34),
				"QUEIMADURA" + (" -%d" % amount if amount > 0 else ""),
				Color.html("#ff8a4a"), 27)
		"veneno":
			for i in 14:
				if _particles.size() >= _particle_cap():
					break
				_particles.append({
					"pos": pos + Vector2(_rng.randf_range(-42.0, 42.0),
						_rng.randf_range(-6.0, 44.0)),
					"vel": Vector2(_rng.randf_range(-16.0, 16.0),
						_rng.randf_range(-95.0, -55.0)),
					"life": 0.75, "max_life": 0.75,
					"size": _rng.randf_range(5.0, 10.0),
					"color": Color.html("#58d13d"), "gravity": -70.0, "shape": 0})
			_float_text(pos + Vector2(0, -34),
				"VENENO" + (" -%d" % amount if amount > 0 else ""),
				Color.html("#7dff5a"), 27)
		"atordoamento":
			ring(pos + Vector2(0, -72), Color.html("#ffd23f"), 52.0, 5.0, 0.5)
			sparks(pos + Vector2(0, -72), Color.html("#ffd23f"), 10, 190.0)
			_float_text(pos + Vector2(0, -34), "ATORDOADO!",
				Color.html("#ffd23f"), 29)
		"escudo":
			ring(pos + Vector2(0, -6), Color.html("#57c8ff"), 96.0, 7.0, 0.55)
			ring(pos + Vector2(0, -6), Color(1, 1, 1, 0.75), 74.0, 4.0, 0.45)
			aura_burst(pos + Vector2(0, 44), Color.html("#57c8ff"), 16)
			_float_text(pos + Vector2(0, -34),
				"ESCUDO" + (" +%d" % amount if amount > 0 else ""),
				Color.html("#8ad8ff"), 27)


func float_text(pos: Vector2, text: String, color: Color, font_size: int = 28) -> void:
	_float_text(pos, text, color, font_size)


func cutin_active() -> bool:
	return not _cutin.is_empty()


func skip_cutin() -> void:
	if not _cutin.is_empty():
		_cutin["t"] = float(_cutin["duration"])


func _update_cutin(delta: float) -> void:
	if _cutin.is_empty():
		return
	_cutin["t"] = float(_cutin["t"]) + delta
	var t: float = float(_cutin["t"])
	var duration: float = float(_cutin["duration"])
	var view: Vector2 = size
	if view.x <= 0.0:
		view = get_viewport_rect().size
	var slide_in: float = clampf(t / 0.18, 0.0, 1.0)
	var slide_out: float = clampf((duration - t) / 0.16, 0.0, 1.0)
	var k: float = minf(slide_in, slide_out)
	k = 1.0 - (1.0 - k) * (1.0 - k) # ease-out
	_cutin_dim.position = Vector2.ZERO
	_cutin_dim.size = view
	var flip: bool = bool(_cutin["flip"])
	var sprite_x: float = lerpf(-260.0, view.x * 0.30, k)
	if flip:
		sprite_x = view.x - sprite_x
	_cutin_sprite.position = Vector2(sprite_x, view.y * 0.86)
	if _cutin_shadow != null and _cutin_shadow.visible:
		_cutin_shadow.position = Vector2(sprite_x - 280.0, view.y * 0.86 - 520.0)
	_cutin_band.position = Vector2(0, view.y * 0.60)
	_cutin_band.size = Vector2(view.x * k, 128)
	_cutin_title.position = Vector2(view.x * 0.44, view.y * 0.615)
	_cutin_title.modulate.a = k
	_cutin_subtitle.position = Vector2(view.x * 0.44 + 4, view.y * 0.615 + 66)
	_cutin_subtitle.modulate.a = k
	_cutin_hint.position = Vector2(view.x - 230.0, view.y - 44.0)
	_cutin_hint.modulate.a = k * 0.9
	if t >= duration:
		_cutin = {}
		_cutin_root.visible = false
		_cutin_sprite.stop()


# --------------------------------------------------------------------- update
func _process(delta: float) -> void:
	if _hitstop_until_msec > 0 and Time.get_ticks_msec() >= _hitstop_until_msec:
		Engine.time_scale = 1.0
		_hitstop_until_msec = 0
	if shake_target != null:
		if _shake_amount > 0.25:
			shake_target.position = Vector2(
				_rng.randf_range(-_shake_amount, _shake_amount),
				_rng.randf_range(-_shake_amount, _shake_amount) * 0.7)
			_shake_amount = lerpf(_shake_amount, 0.0, clampf(delta * 9.0, 0.0, 1.0))
		elif shake_target.position != Vector2.ZERO:
			shake_target.position = Vector2.ZERO
			_shake_amount = 0.0
	_update_cutin(delta)
	_update_portal(delta)
	var dirty: bool = false
	for i in range(_particles.size() - 1, -1, -1):
		var p: Dictionary = _particles[i]
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) <= 0.0:
			_particles.remove_at(i)
		else:
			var vel: Vector2 = p["vel"]
			vel.y += float(p["gravity"]) * delta
			p["vel"] = vel
			p["pos"] = (p["pos"] as Vector2) + vel * delta
		dirty = true
	for i in range(_rings.size() - 1, -1, -1):
		var r: Dictionary = _rings[i]
		r["life"] = float(r["life"]) - delta
		r["radius"] = lerpf(float(r["radius"]), float(r["max_radius"]),
			clampf(delta * 10.0, 0.0, 1.0))
		if float(r["life"]) <= 0.0:
			_rings.remove_at(i)
		dirty = true
	for i in range(_beams.size() - 1, -1, -1):
		_beams[i]["life"] = float(_beams[i]["life"]) - delta
		if float(_beams[i]["life"]) <= 0.0:
			_beams.remove_at(i)
		dirty = true
	for i in range(_projectiles.size() - 1, -1, -1):
		var pr: Dictionary = _projectiles[i]
		pr["t"] = float(pr["t"]) + delta / float(pr["duration"])
		var pos: Vector2 = _projectile_pos(pr)
		energy_trail(pos, pos, pr["color"], String(pr.get("element", "energia")), 2)
		if float(pr["t"]) >= 1.0:
			_projectiles.remove_at(i)
		dirty = true
	for i in range(_slashes.size() - 1, -1, -1):
		_slashes[i]["t"] = float(_slashes[i]["t"]) + delta
		_slashes[i]["life"] = float(_slashes[i]["life"]) - delta
		if float(_slashes[i]["life"]) <= 0.0:
			_slashes.remove_at(i)
		dirty = true
	for i in range(_shockwaves.size() - 1, -1, -1):
		var sw: Dictionary = _shockwaves[i]
		sw["life"] = float(sw["life"]) - delta
		sw["radius"] = lerpf(float(sw["radius"]), float(sw["max_radius"]),
			clampf(delta * 9.0, 0.0, 1.0))
		if float(sw["life"]) <= 0.0:
			_shockwaves.remove_at(i)
		dirty = true
	for entry2 in _afterimages:
		if float(entry2["life"]) > 0.0:
			entry2["life"] = float(entry2["life"]) - delta
			var ghost_node: Sprite2D = entry2["node"]
			var frac2: float = clampf(float(entry2["life"]) / float(entry2["max_life"]), 0.0, 1.0)
			ghost_node.modulate.a = 0.42 * frac2
			if float(entry2["life"]) <= 0.0:
				ghost_node.visible = false
	for entry in _damage_labels:
		if float(entry["life"]) > 0.0:
			entry["life"] = float(entry["life"]) - delta
			var vel: Vector2 = entry["vel"]
			vel.y += 260.0 * delta
			entry["vel"] = vel
			entry["pos"] = (entry["pos"] as Vector2) + vel * delta
			var label: Label = entry["label"]
			var frac: float = clampf(float(entry["life"]) / float(entry["max_life"]), 0.0, 1.0)
			label.modulate.a = minf(1.0, frac * 2.0)
			var pop: float = 1.0 + 0.45 * clampf((float(entry["max_life"]) - float(entry["life"])) / 0.12, 0.0, 1.0) \
				* clampf(float(entry["life"]) / 0.5, 0.0, 1.0)
			label.scale = Vector2.ONE * pop
			label.position = (entry["pos"] as Vector2) - label.size * 0.5 * pop
			if float(entry["life"]) <= 0.0:
				label.visible = false
	if _flash_alpha > 0.003:
		_flash_alpha = lerpf(_flash_alpha, 0.0, clampf(delta * 7.0, 0.0, 1.0))
		dirty = true
	if dirty or not _portal.is_empty() or not _cutin.is_empty():
		queue_redraw()


func _projectile_pos(pr: Dictionary) -> Vector2:
	var t: float = clampf(float(pr["t"]), 0.0, 1.0)
	var pos: Vector2 = (pr["from"] as Vector2).lerp(pr["to"], t)
	pos.y -= sin(t * PI) * 46.0
	return pos


func _update_portal(delta: float) -> void:
	if _portal.is_empty():
		return
	_portal["t"] = float(_portal["t"]) + delta
	var pos: Vector2 = _portal["pos"]
	var color: Color = _portal["color"]
	# particulas em espiral subindo pelo portal
	for i in 3:
		if _particles.size() >= _particle_cap():
			break
		var angle: float = _rng.randf_range(0.0, TAU)
		var radius: float = _rng.randf_range(30.0, 95.0)
		_particles.append({
			"pos": pos + Vector2(cos(angle) * radius, sin(angle) * radius * 0.32),
			"vel": Vector2(-sin(angle) * 130.0, _rng.randf_range(-230.0, -140.0)),
			"life": 0.65, "max_life": 0.65, "size": _rng.randf_range(4.0, 8.0),
			"color": color, "gravity": -160.0, "shape": 0})
	if float(_portal["t"]) >= float(_portal["duration"]):
		burst(pos + Vector2(0, -70), color, 30, 320.0, 6.0, 0.6)
		ring(pos, color, 170.0, 7.0, 0.45)
		_portal = {}


# ----------------------------------------------------------------------- draw
func _draw() -> void:
	var view: Vector2 = size
	if view.x <= 0.0:
		view = get_viewport_rect().size
	if not _portal.is_empty():
		var pos: Vector2 = _portal["pos"]
		var color: Color = _portal["color"]
		var t: float = float(_portal["t"]) / float(_portal["duration"])
		var grow: float = sin(clampf(t, 0.0, 1.0) * PI)
		var pillar_w: float = (150.0 if bool(_portal["legendary"]) else 105.0) * grow
		for i in 4: # pilar com degradê falso (bordas suaves)
			var w: float = pillar_w * (1.0 - 0.22 * float(i))
			draw_rect(Rect2(pos.x - w * 0.5, pos.y - 430.0 * grow, w, 430.0 * grow),
				Color(color.r, color.g, color.b, 0.10 * grow))
		draw_rect(Rect2(pos.x - pillar_w * 0.14, pos.y - 430.0 * grow, pillar_w * 0.28, 430.0 * grow),
			Color(1, 1, 1, 0.30 * grow))
		for i in 3:
			var rr: float = (46.0 + 38.0 * float(i)) * grow
			draw_set_transform(pos, 0.0, Vector2(1.0, 0.32))
			draw_arc(Vector2.ZERO, rr, 0.0, TAU, 48,
				Color(color.r, color.g, color.b, 0.85 - 0.22 * float(i)), 5.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for b in _beams:
		var frac: float = clampf(float(b["life"]) / float(b["max_life"]), 0.0, 1.0)
		var color: Color = b["color"]
		draw_line(b["from"], b["to"], Color(color.r, color.g, color.b, 0.55 * frac),
			float(b["width"]) * (0.5 + 0.5 * frac))
		draw_line(b["from"], b["to"], Color(1, 1, 1, 0.9 * frac),
			float(b["width"]) * 0.38 * (0.5 + 0.5 * frac))
	for pr in _projectiles:
		var pos: Vector2 = _projectile_pos(pr)
		var color: Color = pr["color"]
		draw_circle(pos, 26.0, Color(color.r, color.g, color.b, 0.35))
		draw_circle(pos, 15.0, color)
		draw_circle(pos, 7.0, Color(1, 1, 1))
	for sw2 in _shockwaves:
		var frac_sw: float = clampf(float(sw2["life"]) / float(sw2["max_life"]), 0.0, 1.0)
		var color_sw: Color = sw2["color"]
		draw_set_transform(sw2["pos"], 0.0, Vector2(1.0, 0.26))
		draw_arc(Vector2.ZERO, float(sw2["radius"]), 0.0, TAU, 56,
			Color(color_sw.r, color_sw.g, color_sw.b, 0.9 * frac_sw),
			float(sw2["width"]) * frac_sw + 1.0)
		draw_arc(Vector2.ZERO, float(sw2["radius"]) * 0.72, 0.0, TAU, 48,
			Color(1, 1, 1, 0.55 * frac_sw), 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for sl in _slashes:
		var frac_sl: float = clampf(float(sl["life"]) / float(sl["max_life"]), 0.0, 1.0)
		var color_sl: Color = sl["color"]
		var dir_sl: float = float(sl["dir"])
		var center_sl: Vector2 = sl["pos"]
		var radius_sl: float = float(sl["radius"]) * (1.12 - 0.12 * frac_sl)
		var base_ang: float = float(sl["angle"]) + (1.0 - frac_sl) * 0.9
		var points: PackedVector2Array = PackedVector2Array()
		for step in 17:
			var a: float = base_ang + (float(step) / 16.0 - 0.5) * 1.9
			points.append(center_sl + Vector2(cos(a) * dir_sl, sin(a)) * radius_sl)
		draw_polyline(points, Color(color_sl.r, color_sl.g, color_sl.b, 0.75 * frac_sl),
			float(sl["width"]) * frac_sl + 2.0)
		draw_polyline(points, Color(1, 1, 1, 0.95 * frac_sl),
			float(sl["width"]) * 0.38 * frac_sl + 1.0)
	for r in _rings:
		var frac: float = clampf(float(r["life"]) / float(r["max_life"]), 0.0, 1.0)
		var color: Color = r["color"]
		draw_arc(r["pos"], float(r["radius"]), 0.0, TAU, 48,
			Color(color.r, color.g, color.b, color.a * frac), float(r["width"]) * frac + 1.0)
	for p in _particles:
		var frac: float = clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
		var color: Color = p["color"]
		color.a *= frac
		match int(p["shape"]):
			1: # faisca: linha na direcao da velocidade
				var dir: Vector2 = (p["vel"] as Vector2).normalized()
				draw_line(p["pos"], (p["pos"] as Vector2) - dir * float(p["size"]), color, 3.0)
			2: # pedra/terra: quadrado girando com a vida
				var half: float = float(p["size"]) * (0.4 + 0.6 * frac)
				var rot: float = float(p["life"]) * 9.0
				var corners: PackedVector2Array = PackedVector2Array()
				for k in 4:
					var a2: float = rot + float(k) * PI * 0.5
					corners.append((p["pos"] as Vector2) + Vector2(cos(a2), sin(a2)) * half)
				draw_colored_polygon(corners, color)
			3: # gota: circulo alongado na direcao da velocidade
				var dir3: Vector2 = (p["vel"] as Vector2).normalized()
				var sz3: float = float(p["size"]) * (0.4 + 0.6 * frac)
				draw_line((p["pos"] as Vector2) - dir3 * sz3 * 1.6,
					(p["pos"] as Vector2) + dir3 * sz3 * 0.6, color, sz3)
				draw_circle(p["pos"], sz3 * 0.55, color)
			_:
				draw_circle(p["pos"], float(p["size"]) * (0.4 + 0.6 * frac), color)
	if not _cutin.is_empty():
		# linhas de velocidade atravessando a tela
		var offset: float = fmod(float(Time.get_ticks_msec()) * 1.6, 220.0)
		for i in 14:
			var y: float = fmod(float(i) * 97.0 + 30.0, view.y)
			var x: float = view.x - fmod(float(i) * 173.0 + offset * 3.0, view.x + 240.0)
			draw_line(Vector2(x, y), Vector2(x + 130.0, y), Color(1, 1, 1, 0.35), 3.0)
	if _flash_alpha > 0.003:
		draw_rect(Rect2(Vector2.ZERO, view),
			Color(_flash_color.r, _flash_color.g, _flash_color.b, _flash_alpha))
