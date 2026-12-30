extends Control
## VFX exagerado estilo anime com orcamento de performance (moto g05):
## - Pooling de verdade: particulas/aneis/raios/projeteis/formas sao dados
##   em arrays com TETO (MAX_*), numeros de dano sao Labels reutilizados.
##   Nada de instanciar/liberar centenas de nos por segundo.
## - Efeito mora nesta camada visual separada: nunca mexe em posicao, turno
##   ou regra de batalha. A tela pede o efeito e segue o fluxo. O dano
##   continua aplicado pelo nucleo no frame de impacto (main.gd); aqui so
##   a apresentacao sincroniza com esse frame.
## - Acessibilidade: reduce_fx corta shake/flash/particulas (toggle no hub).
##   Flash forte no maximo ~3x/s (limite de fotossensibilidade).
## VFX foi isentado de aprovacao previa pelo Felipe (26/12/2026).
##
## v1.9 (expansao, frente BATALHA/VFX): identidade propria das ultimates
## dos 8 novos (antes reusavam estilos de outros personagens), impacto
## elemental legivel (um numero por alvo, placa pixel atras, tag menor
## que o numero, sem sobreposicao), formas de particula por elemento e
## API de apresentacao de mecanicas (mechanic_fx e amigos) para a frente
## de conteudo ligar eventos novos sem tocar nesta camada. Ganchos
## precisos p/ main.gd em ~/workspace/jogo-profissional/v1.9/NOTAS-VFX.md.

const ShadowFighter = preload("res://src/ui/shadow_fighter.gd")
const PixelFont = preload("res://src/ui/pixel_font_data.gd")
const PixelKit = preload("res://src/ui/pixel_kit.gd")
const GameData = preload("res://src/data/game_data.gd")

const MAX_PARTICLES: int = 220
const MAX_PARTICLES_REDUCED: int = 80
const MAX_RINGS: int = 24
const MAX_BEAMS: int = 12
const MAX_SHAPES: int = 28
const MAX_SLASHES: int = 18
const MAX_SHOCKWAVES: int = 10
const MAX_PROJECTILES: int = 12
const MAX_AFTERIMAGES: int = 12
const DAMAGE_LABEL_POOL: int = 14
## Cor canonica de cada elemento (mesma de GameData.ELEMENTS).
const ELEMENT_COLORS: Dictionary = {
	"fogo": "#ff5a2e", "vento": "#3ddc97",
	"terra": "#c98a4b", "agua": "#2e9bff",
}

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
var _shapes: Array = [] # v1.2 formas tematicas por personagem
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
var _cutin_band_line: ColorRect
var _cutin_plate: ColorRect
var _cutin_bar_top: ColorRect
var _cutin_bar_bottom: ColorRect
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
		if PixelFont.display() != null:
			label.add_theme_font_override("font", PixelFont.display())
		add_child(label)
		# Tag (CRITICO/FRAQUEZA/...) em label proprio MENOR que o numero
		# (v1.9): antes os dois dividiam o mesmo tamanho e a tag gritava
		# mais que o dano. Fonte pixel so em multiplos de 8.
		var tag_label: Label = Label.new()
		tag_label.visible = false
		tag_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		tag_label.add_theme_constant_override("outline_size", 6)
		tag_label.add_theme_font_size_override("font_size", 16)
		if PixelFont.display() != null:
			tag_label.add_theme_font_override("font", PixelFont.display())
		add_child(tag_label)
		_damage_labels.append({"label": label, "tag_label": tag_label,
			"pos": Vector2.ZERO, "vel": Vector2.ZERO,
			"life": 0.0, "max_life": 1.0, "kind": "float",
			"accent": Color.WHITE, "plate": false})
	_build_cutin()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _particle_cap() -> int:
	return MAX_PARTICLES_REDUCED if (reduce_fx or reduce_particles) else MAX_PARTICLES


## Modo reduzido emite metade (nao so baixa o teto): menos desenho por
## frame no moto g05, mesma silhueta do efeito.
func _emit_count(count: int) -> int:
	return maxi(1, count / 2) if (reduce_fx or reduce_particles) else count


static func element_color(element: String) -> Color:
	return Color.html(String(ELEMENT_COLORS.get(element, "#e8e8f2")))


## Forma de particula por elemento: 4=chama, 5=chevron de vento,
## 6=losango de pedra/cristal, 3=gota, 7=raio, 0=bloco pixel.
static func element_shape(element: String) -> int:
	match element:
		"fogo":
			return 4
		"vento":
			return 5
		"terra":
			return 6
		"agua":
			return 3
		_:
			return 0


func _emit(pos: Vector2, vel: Vector2, life: float, size: float,
		color: Color, gravity: float, shape: int) -> bool:
	if _particles.size() >= _particle_cap():
		return false
	_particles.append({"pos": pos, "vel": vel, "life": life,
		"max_life": life, "size": size, "color": color,
		"gravity": gravity, "shape": shape})
	return true


## Contadores vivos p/ teste/orcamento de performance (moto g05).
func stats() -> Dictionary:
	var labels_alive: int = 0
	for entry in _damage_labels:
		if float(entry["life"]) > 0.0:
			labels_alive += 1
	return {"particles": _particles.size(), "rings": _rings.size(),
		"beams": _beams.size(), "shapes": _shapes.size(),
		"slashes": _slashes.size(), "shockwaves": _shockwaves.size(),
		"projectiles": _projectiles.size(),
		"afterimages": _afterimages.size(), "labels": labels_alive,
		"particle_cap": _particle_cap()}


# ------------------------------------------------------------------ emissores
func burst(pos: Vector2, color: Color, count: int, speed: float = 260.0,
		size: float = 5.0, life: float = 0.5, gravity: float = 500.0) -> void:
	for i in _emit_count(count):
		if _particles.size() >= _particle_cap():
			return
		var angle: float = _rng.randf_range(0.0, TAU)
		var vel: Vector2 = Vector2(cos(angle), sin(angle)) * speed * _rng.randf_range(0.3, 1.0)
		_particles.append({"pos": pos, "vel": vel, "life": life * _rng.randf_range(0.6, 1.0),
			"max_life": life, "size": size * _rng.randf_range(0.6, 1.4),
			"color": color, "gravity": gravity, "shape": 0})


func sparks(pos: Vector2, color: Color, count: int, speed: float = 520.0) -> void:
	for i in _emit_count(count):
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
	for i in _emit_count(count):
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
	if _projectiles.size() >= MAX_PROJECTILES:
		_projectiles.pop_front()
	_projectiles.append({"from": from_pos, "to": to_pos, "color": color,
		"t": 0.0, "duration": maxf(duration, 0.05), "element": element})


## Corte em arco (slash) na direcao do golpe: 2-3 laminas de luz paralelas
## com nucleo branco. Vento ganha cortes horizontais longos; fisico, um
## corte diagonal pesado.
func slash(pos: Vector2, direction: float, color: Color, power: int = 1,
		element: String = "fisico") -> void:
	var count: int = 3 if element == "vento" else (2 if power >= 2 else 1)
	while _slashes.size() + count > MAX_SLASHES:
		_slashes.pop_front()
	for i in count:
		_slashes.append({"pos": pos + Vector2(0, float(i - 1) * 26.0),
			"dir": direction, "color": color, "t": 0.0,
			"life": 0.30, "max_life": 0.30,
			"radius": (120.0 if element == "vento" else 92.0) * (1.0 + 0.28 * float(power - 1)),
			"angle": -0.55 + float(i) * 0.38, "width": 13.0 + 5.0 * float(power - 1)})


## Onda de choque achatada no chao (terra/impacto pesado/ultimate).
func shockwave(pos: Vector2, color: Color, max_radius: float = 170.0,
		width: float = 9.0, life: float = 0.45) -> void:
	while _shockwaves.size() >= MAX_SHOCKWAVES:
		_shockwaves.pop_front()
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
	var shape: int = element_shape(element)
	for i in _emit_count(count):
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
		if _afterimages.size() >= MAX_AFTERIMAGES:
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


## Pega um slot de texto flutuante. Prioridade (v1.9): slot livre ->
## texto comum mais velho -> dano mais velho. Texto comum (ESCUDO,
## status, tecnica) NUNCA rouba um numero de dano recem-nascido, que
## era o bug de legibilidade: o dano sumia no frame em que nascia.
func _acquire_label(kind: String) -> Dictionary:
	for entry in _damage_labels:
		if float(entry["life"]) <= 0.0:
			entry["kind"] = kind
			return entry
	var oldest: Dictionary = {}
	var oldest_frac: float = 2.0
	for pass_kind in ["float", "damage"]:
		for entry in _damage_labels:
			if String(entry.get("kind", "float")) != pass_kind:
				continue
			var frac: float = float(entry["life"]) / maxf(float(entry["max_life"]), 0.01)
			if frac < oldest_frac:
				oldest_frac = frac
				oldest = entry
		if not oldest.is_empty():
			break
	if oldest.is_empty():
		oldest = _damage_labels[0]
	oldest["kind"] = kind
	return oldest


## Desloca o numero novo p/ cima se ja houver dano vivo no mesmo alvo:
## um numero legivel por vez, sem dois numeros um sobre o outro.
func _stack_offset(pos: Vector2) -> float:
	var lift: float = 0.0
	for entry in _damage_labels:
		if float(entry["life"]) <= 0.0 or String(entry.get("kind", "")) != "damage":
			continue
		var other: Vector2 = entry["pos"]
		if absf(other.x - pos.x) < 96.0 and absf(other.y - pos.y) < 120.0:
			lift = maxf(lift, 52.0)
	return lift


## Numero de dano: placa pixel escura atras (legivel sobre qualquer
## cenario/VFX), tag pequena acima, numero grande, pop curto que
## assenta, subida lenta no apice e clamp nas bordas da tela.
func damage_number(pos: Vector2, amount: int, crit: bool,
		tag: String = "", tag_color: Color = Color.WHITE) -> void:
	var slot: Dictionary = _acquire_label("damage")
	var label: Label = slot["label"]
	var tag_label: Label = slot["tag_label"]
	label.text = ("%d!" % amount) if crit else str(amount)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 32 if crit else 24)
	var accent: Color = Color.html("#ffd23f") if crit else \
		(tag_color if tag != "" else Color(1, 1, 1))
	label.add_theme_color_override("font_color",
		Color.html("#ffd23f") if crit else Color(1, 1, 1))
	tag_label.text = tag
	tag_label.add_theme_color_override("font_color", accent)
	tag_label.visible = tag != ""
	slot["accent"] = accent
	slot["plate"] = true
	slot["pos"] = pos + Vector2(_rng.randf_range(-10.0, 10.0),
		-14.0 - _stack_offset(pos))
	# Posiciona ja no spawn: sem isso o label aparece 1 frame no canto (0,0).
	label.size = label.get_minimum_size()
	tag_label.size = tag_label.get_minimum_size()
	label.position = (slot["pos"] as Vector2) - label.size * 0.5
	_clamp_label_x(label)
	tag_label.position = Vector2(label.position.x + label.size.x * 0.5
		- tag_label.size.x * 0.5, label.position.y - tag_label.size.y - 2.0)
	_clamp_label_x(tag_label)
	label.visible = true
	slot["vel"] = Vector2(_rng.randf_range(-22.0, 22.0), -128.0)
	slot["life"] = 0.98 if crit else 0.85
	slot["max_life"] = slot["life"]
	label.pivot_offset = label.size * 0.5
	label.scale = Vector2.ONE
	label.modulate.a = 1.0
	tag_label.modulate.a = 1.0
	queue_redraw()


func _clamp_label_x(label: Label) -> void:
	var view_w: float = get_viewport_rect().size.x
	if view_w > 0.0:
		label.position.x = clampf(label.position.x, 8.0,
			maxf(8.0, view_w - label.size.x - 8.0))


func flash(color: Color, alpha: float, strong: bool = false) -> void:
	if strong:
		var now: int = Time.get_ticks_msec()
		if now - _last_strong_flash_msec < 340: # no maximo ~3 flashes fortes/s
			return
		_last_strong_flash_msec = now
	_flash_color = color
	_flash_alpha = minf(0.34, maxf(_flash_alpha,
		alpha * (0.35 if (reduce_fx or reduce_flash) else 1.0)))


func shake(amount: float) -> void:
	_shake_amount = minf(14.0, maxf(_shake_amount,
		amount * (0.25 if (reduce_fx or reduce_shake) else 1.0)))


func hit_stop(seconds: float) -> void:
	var real_seconds: float = minf(seconds, 0.12) \
		* (0.5 if (reduce_fx or reduce_shake) else 1.0)
	Engine.time_scale = 0.05
	_hitstop_until_msec = Time.get_ticks_msec() + int(real_seconds * 1000.0)


## Estrela de impacto pixel: cruz/X curto que marca ONDE o golpe
## pegou (leitura instantanea) sem esconder o sprite atras de fumaca.
func impact_star(pos: Vector2, color: Color, power: int = 1,
		direction: float = 1.0) -> void:
	_add_shape("impact_star", pos, pos, direction, color,
		Color(1, 1, 1), 0.26, 0.8 + 0.35 * float(power - 1))


## Impacto completo: estrela + faisca + anel + flash + numero + shake
## + hit-stop, tudo proporcional ao power (1 basico, 2 especial,
## 3 ultimate) e sem poluir: o numero e o protagonista.
func impact(pos: Vector2, color: Color, power: int, amount: int, crit: bool) -> void:
	var scale_factor: float = 1.0 + 0.55 * float(power - 1)
	impact_star(pos, color, power)
	burst(pos, color, int(12 * scale_factor), 300.0 * scale_factor, 5.5, 0.45)
	sparks(pos, color, int(8 * scale_factor), 560.0 * scale_factor)
	ring(pos, color, 76.0 * scale_factor, 6.0 + 2.0 * float(power), 0.36)
	if power >= 2:
		ring(pos, Color(1, 1, 1, 0.8), 50.0 * scale_factor, 4.0, 0.28)
	damage_number(pos, amount, crit)
	flash(Color(1, 1, 1), 0.08 + 0.09 * float(power - 1), power >= 3)
	shake(3.5 + 4.5 * float(power - 1) + (3.5 if crit else 0.0))
	hit_stop(0.04 + 0.025 * float(power - 1) + (0.025 if crit else 0.0))


## Impacto com identidade por elemento -- nada de efeito generico:
## fogo=chamas/explosao, vento=cortes+chevrons, terra=pedras+onda no
## chao, agua=gotas+aneis. Um numero por alvo (tag opcional entra no
## mesmo numero). E o gancho que main.gd deve chamar no frame de
## impacto (ver NOTAS-VFX.md); basic_signature/unleash ja carregam o
## elemento mesmo sem esse gancho.
func impact_elemental(pos: Vector2, feet_pos: Vector2, color: Color,
		power: int, amount: int, crit: bool, element: String,
		direction: float, tag: String = "",
		tag_color: Color = Color.WHITE) -> void:
	var elem_color: Color = element_color(element)
	impact_star(pos, elem_color, power, direction)
	if power >= 2:
		# Nucleo elemental solido no ponto do golpe (Rodada 1: impacto
		# era so anel pontilhado de mira; fogo ganha o SOL, agua a
		# esfera, terra o cristal, vento a rajada em chevrons).
		_add_shape("impact_core_" + element, pos, pos, direction,
			elem_color, Color(1, 1, 1), 0.42,
			0.85 + 0.45 * float(power - 2))
	match element:
		"fogo":
			explosion(pos, Color.html("#ff5a2e"), power)
			for i in _emit_count(10 + 5 * power): # chamas subindo do alvo
				_emit(pos + Vector2(_rng.randf_range(-38.0, 38.0),
						_rng.randf_range(-6.0, 30.0)),
					Vector2(_rng.randf_range(-36.0, 36.0),
						_rng.randf_range(-260.0, -140.0)),
					_rng.randf_range(0.35, 0.6), _rng.randf_range(5.0, 9.0),
					Color.html("#ffb02e") if i % 3 else Color.html("#ff5a2e"),
					-220.0, 4)
			slash(pos, direction, Color.html("#ffb02e"), power, "fogo")
		"vento":
			slash(pos, direction, Color.html("#3ddc97"), power, "vento")
			sparks(pos, Color(1, 1, 1), 6 + 4 * power, 640.0)
			energy_trail(pos + Vector2(-direction * 150.0, 6), pos + Vector2(direction * 60.0, -6),
				Color.html("#3ddc97"), "vento", 12)
		"terra":
			shockwave(feet_pos, Color.html("#c98a4b"), 125.0 + 50.0 * float(power), 10.0)
			for i in _emit_count(11 + 6 * power): # pedras voando
				_emit(feet_pos + Vector2(_rng.randf_range(-30.0, 30.0), -4),
					Vector2(_rng.randf_range(-260.0, 260.0), _rng.randf_range(-430.0, -170.0)),
					0.65, _rng.randf_range(5.0, 11.0),
					Color.html("#c98a4b") if i % 3 else Color.html("#8a5a30"),
					900.0, 6)
			slash(pos, direction, Color.html("#e8b06a"), power, "terra")
		"agua":
			ring(pos, Color.html("#2e9bff"), 92.0 + 28.0 * float(power), 8.0, 0.45)
			ring(pos, Color(1, 1, 1, 0.85), 58.0 + 18.0 * float(power), 4.0, 0.36)
			for i in _emit_count(14 + 7 * power): # gotas em arco
				var ang: float = _rng.randf_range(-2.6, -0.5)
				_emit(pos, Vector2(cos(ang), sin(ang)) * _rng.randf_range(200.0, 430.0),
					0.6, _rng.randf_range(4.0, 8.0),
					Color.html("#57c8ff") if i % 3 else Color(1, 1, 1),
					760.0, 3)
			slash(pos, direction, Color.html("#57c8ff"), power, "agua")
		_: # fisico/energia: slash na cor do heroi + nucleo
			slash(pos, direction, color, power, "fisico")
			burst(pos, color, 10 + 6 * power, 320.0, 5.5, 0.45)
			sparks(pos, Color(1, 1, 1), 7 + 3 * power, 580.0)
	# Base comum proporcional (numero, flash, shake, hit-stop).
	damage_number(pos, amount, crit, tag, tag_color)
	flash(Color(1, 1, 1), 0.07 + 0.09 * float(power - 1), power >= 3)
	shake(3.5 + 4.5 * float(power - 1) + (3.5 if crit else 0.0))
	hit_stop(0.04 + 0.025 * float(power - 1) + (0.025 if crit else 0.0))
	if power >= 3:
		# Rodada 1: aneis menores e solidos -- o raio gigante antigo
		# lia como alvo de debug cobrindo meio cenario.
		shockwave(feet_pos, elem_color, 168.0, 11.0, 0.5)
		ring(pos, elem_color, 104.0, 9.0, 0.48)


# ------------------------------------------------- v1.2 VFX tematico
## Assinatura visual por personagem (pedido do Felipe: ultimate tematica,
## nao generica -- ex. o feixe azul carregado nas maos do Gokun). Os packs
## MUGEN locais so tinham os frames do corpo recortados (sem o efeito), e
## o mapeamento de helpers no SFF nao e confiavel sem inspecao pack a pack;
## entao cada assinatura e desenhada por codigo com silhueta, cor e
## coreografia proprias. Nomes exibidos seguem ficticios.
## mode: "ranged" planta e dispara; "melee" avanca corpo a corpo (v1.1).
const SIGNATURES: Dictionary = {
	"hero_gokun": {"special": "ki_orbs", "ultimate": "beam", "c1": "#57c8ff", "c2": "#eaf7ff", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_naruko": {"special": "spiral", "ultimate": "clones_orb", "c1": "#57c8ff", "c2": "#ffb02e", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_ichiro": {"special": "crescent", "ultimate": "crescent_big", "c1": "#16161f", "c2": "#ff2e3e", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_ninja_aprendiz": {"special": "dash_slash", "ultimate": "shuriken", "c1": "#c8d6e2", "c2": "#57c8ff", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_pirata_novato": {"special": "spin_slash", "ultimate": "captain_slash", "c1": "#e8b06a", "c2": "#fff3d6", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_guerreiro_ki": {"special": "ki_orbs", "ultimate": "beam_wide", "c1": "#ffd23f", "c2": "#fff7d6", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_shinigami_aprendiz": {"special": "dash_slash", "ultimate": "spirit_slash", "c1": "#9ad8ff", "c2": "#ffffff", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_cacador_novato": {"special": "charged_fist", "ultimate": "impact_ring", "c1": "#7dd87d", "c2": "#eaffea", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_feiticeiro_aprendiz": {"special": "rupture_small", "ultimate": "rupture", "c1": "#b45cff", "c2": "#57c8ff", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_gonn": {"special": "stone_fist", "ultimate": "stone_fist_big", "c1": "#3f9e4d", "c2": "#ffd23f", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_renjiro": {"special": "flame_wave", "ultimate": "dragon", "c1": "#ff5a2e", "c2": "#ffd23f", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_zoron": {"special": "tornado", "ultimate": "demon_tornado", "c1": "#3ddc97", "c2": "#8a2eff", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_edu": {"special": "spikes", "ultimate": "transmutation", "c1": "#57c8ff", "c2": "#e8b06a", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_rufio": {"special": "barrage", "ultimate": "giant_fist", "c1": "#ff8a5a", "c2": "#ffd9c2", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_jin": {"special": "shadow_dagger", "ultimate": "shadows", "c1": "#8a5cff", "c2": "#1a1030", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_toran": {"special": "ki_orbs", "ultimate": "sword_beam", "c1": "#7ab8ff", "c2": "#ffffff", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_goji": {"special": "fusion_small", "ultimate": "fusion", "c1": "#57c8ff", "c2": "#ff2e4a", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_vejiro": {"special": "ki_rain", "ultimate": "prince_cannon", "c1": "#ffd23f", "c2": "#8a3ffc", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_gokun_is": {"special": "silver_dash", "ultimate": "silver", "c1": "#e8e8f2", "c2": "#9ad8ff", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_saito": {"special": "air_cannon_small", "ultimate": "air_cannon", "c1": "#ffffff", "c2": "#ffd23f", "mode_special": "melee", "mode_ultimate": "melee"},
	"enemy_sombra": {"special": "shadow_dagger", "ultimate": "eclipse", "c1": "#5a4a8a", "c2": "#0a0a14", "mode_special": "melee", "mode_ultimate": "ranged"},
	"enemy_brutamontes": {"special": "quake_small", "ultimate": "quake", "c1": "#c98a4b", "c2": "#5a4632", "mode_special": "melee", "mode_ultimate": "melee"},
	"enemy_veloz": {"special": "blade_dance_small", "ultimate": "blade_dance", "c1": "#9ad8ff", "c2": "#2e4a5a", "mode_special": "melee", "mode_ultimate": "melee"},
	"boss_celus": {"special": "bio_wave", "ultimate": "bio_beam", "c1": "#7dff8a", "c2": "#eaffea", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"boss_gokun_negro": {"special": "black_orb", "ultimate": "black_beam", "c1": "#8a3ffc", "c2": "#ff2e7a", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"boss_sukun": {"special": "shrine_cuts_small", "ultimate": "shrine", "c1": "#ff2e3e", "c2": "#2a0a10", "mode_special": "ranged", "mode_ultimate": "ranged"},
	# v1.4 originais: so estilos existentes, cor/modo proprios.
	"hero_tetsu": {"special": "quake_small", "ultimate": "quake", "c1": "#e08a3c", "c2": "#8a5a30", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_mira": {"special": "crescent", "ultimate": "crescent_big", "c1": "#4ad8e8", "c2": "#ffffff", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_zara": {"special": "flame_wave", "ultimate": "dragon", "c1": "#ff4a6a", "c2": "#ffd23f", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_niko": {"special": "shuriken", "ultimate": "ki_rain", "c1": "#f2c14e", "c2": "#a8e84a", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_luna": {"special": "spiral", "ultimate": "eclipse", "c1": "#9a8aff", "c2": "#e8e2ff", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_renzo": {"special": "dash_slash", "ultimate": "crescent_big", "c1": "#ff6a1a", "c2": "#ffd9a8", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_kaito": {"special": "spikes", "ultimate": "sword_beam", "c1": "#2ee6a8", "c2": "#eafff4", "mode_special": "ranged", "mode_ultimate": "ranged"},
	# v1.9: os 8 novos ganham estilo PROPRIO (na v1.8 reusavam eclipse/
	# blade_dance/demon_tornado/rupture/dragon/captain_slash/shuriken/
	# stone_fist de outros personagens -- ultimate igual a de outro
	# heroi nao tem identidade). Modos ranged/melee inalterados.
	"hero_escanoro": {"special": "mini_sun", "ultimate": "cruel_sun", "c1": "#ff9a1f", "c2": "#ffe9a8", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_sasuken": {"special": "lightning_blade", "ultimate": "spectral_armor", "c1": "#6a5cff", "c2": "#b8e6ff", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_meliodo": {"special": "full_counter", "ultimate": "sin_fury", "c1": "#8a3ffc", "c2": "#3ddc97", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_aizeno": {"special": "light_prison", "ultimate": "absolute_hypnosis", "c1": "#7fd4ff", "c2": "#ffffff", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_acer": {"special": "flame_columns", "ultimate": "flame_emperor", "c1": "#ff5a2e", "c2": "#ffd23f", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_erzana": {"special": "requip_blades", "ultimate": "queen_armor", "c1": "#ff4a7a", "c2": "#ffd23f", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_killuo": {"special": "lightning_rush", "ultimate": "thunder_god", "c1": "#b8e6ff", "c2": "#ffffff", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_astaro": {"special": "anti_magic_cut", "ultimate": "inner_demon", "c1": "#8a8a9a", "c2": "#ff2e3e", "mode_special": "melee", "mode_ultimate": "melee"},
	# Vilões por arcos (catalogo aprovado): estilo existente, cor/modo
	# proprios de cada vilão (VFX nao precisa aprovacao previa).
	"boss_obiton": {"special": "spiral", "ultimate": "eclipse", "c1": "#b45cff", "c2": "#ff2e3e", "mode_special": "melee", "mode_ultimate": "ranged"},
	"enemy_orochin": {"special": "shadow_dagger", "ultimate": "dragon", "c1": "#d8d8c8", "c2": "#3f9e4d", "mode_special": "melee", "mode_ultimate": "ranged"},
	"boss_kaidon": {"special": "flame_wave", "ultimate": "dragon", "c1": "#35d6ff", "c2": "#ff5a2e", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"enemy_don_flamingo": {"special": "blade_dance_small", "ultimate": "blade_dance", "c1": "#ff7ab0", "c2": "#ffffff", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"boss_yhwax": {"special": "crescent", "ultimate": "eclipse", "c1": "#7ad8ff", "c2": "#2a2a3a", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"enemy_grinjo": {"special": "dash_slash", "ultimate": "crescent_big", "c1": "#3fa7ff", "c2": "#eaf7ff", "mode_special": "melee", "mode_ultimate": "melee"},
	"boss_estaroso": {"special": "flame_wave", "ultimate": "eclipse", "c1": "#ff4a7a", "c2": "#1a1030", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"enemy_zeldrin": {"special": "dash_slash", "ultimate": "spirit_slash", "c1": "#c93a3a", "c2": "#1a1030", "mode_special": "melee", "mode_ultimate": "melee"},
	"boss_akazon": {"special": "charged_fist", "ultimate": "impact_ring", "c1": "#ff5a3a", "c2": "#ffd23f", "mode_special": "melee", "mode_ultimate": "melee"},
	"enemy_susamara": {"special": "shuriken", "ultimate": "ki_rain", "c1": "#ffb02e", "c2": "#ff7ab0", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"enemy_tojin": {"special": "blade_dance_small", "ultimate": "blade_dance", "c1": "#8a8a9a", "c2": "#2a2a3a", "mode_special": "melee", "mode_ultimate": "melee"},
	"boss_zamasun": {"special": "ki_orbs", "ultimate": "bio_beam", "c1": "#7ad8c8", "c2": "#eaffea", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"enemy_jirenon": {"special": "charged_fist", "ultimate": "air_cannon", "c1": "#b8b8c8", "c2": "#ff2e3e", "mode_special": "melee", "mode_ultimate": "ranged"},
	# 100 do catalogo 20/raridade: estilo existente tematico por
	# inspiracao, cor/modo proprios (nada de fallback generico).
	"hero_alibaro": {"special": "flame_wave", "ultimate": "dragon", "c1": "#ff5a2e", "c2": "#ffd9a8", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_apuru": {"special": "rupture_small", "ultimate": "rupture", "c1": "#ffd23f", "c2": "#fff7d6", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_bartolo": {"special": "light_prison", "ultimate": "impact_ring", "c1": "#3ddc97", "c2": "#eafff4", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_blastuga": {"special": "bio_wave", "ultimate": "spiral", "c1": "#3a8aff", "c2": "#d6ecff", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_erisa": {"special": "crescent", "ultimate": "blade_dance", "c1": "#ff7ab0", "c2": "#ffe3f0", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_eujio": {"special": "crescent", "ultimate": "crescent_big", "c1": "#9ad8ff", "c2": "#ffffff", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_gengaro": {"special": "shadow_dagger", "ultimate": "shadows", "c1": "#8a5cff", "c2": "#e2d6ff", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_hinara": {"special": "barrage", "ultimate": "impact_ring", "c1": "#b8a8ff", "c2": "#ffffff", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_inumaro": {"special": "rupture_small", "ultimate": "impact_ring", "c1": "#d8d8e8", "c2": "#ffffff", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_jaburo": {"special": "charged_fist", "ultimate": "impact_ring", "c1": "#7ad8ff", "c2": "#eaf7ff", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_kurino": {"special": "shuriken", "ultimate": "ki_rain", "c1": "#ff8c2e", "c2": "#fff2cc", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_lenali": {"special": "charged_fist", "ultimate": "quake", "c1": "#2ee6a8", "c2": "#eafff4", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_mercuria": {"special": "spiral", "ultimate": "eclipse", "c1": "#57c8ff", "c2": "#eaf7ff", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_mistaro": {"special": "barrage", "ultimate": "ki_rain", "c1": "#c93a6a", "c2": "#ffd9e8", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_miwana": {"special": "dash_slash", "ultimate": "spirit_slash", "c1": "#4a7aff", "c2": "#d6e4ff", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_ranmaro": {"special": "barrage", "ultimate": "tornado", "c1": "#ff9a5a", "c2": "#ffe9d6", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_ringoro": {"special": "shuriken", "ultimate": "rupture", "c1": "#c98a4b", "c2": "#ffe9c9", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_rubina": {"special": "spin_slash", "ultimate": "tornado", "c1": "#ff2e4a", "c2": "#ffd9e0", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_videla": {"special": "dash_slash", "ultimate": "spin_slash", "c1": "#ff6a8a", "c2": "#ffe3ec", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_yamaro": {"special": "dash_slash", "ultimate": "blade_dance", "c1": "#e8a13c", "c2": "#fff2cc", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_aijis": {"special": "barrage", "ultimate": "ki_rain", "c1": "#ffd9a8", "c2": "#fff7e8", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_anina": {"special": "stone_fist", "ultimate": "quake", "c1": "#e8b06a", "c2": "#fff2d6", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_armostrong": {"special": "stone_fist", "ultimate": "transmutation", "c1": "#ffd9a8", "c2": "#fff7e8", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_ayatoro": {"special": "blade_dance_small", "ultimate": "ki_rain", "c1": "#6a5cff", "c2": "#d6d0ff", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_escaro": {"special": "rupture_small", "ultimate": "rupture", "c1": "#8a5a30", "c2": "#ffe9c9", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_hassano": {"special": "shadow_dagger", "ultimate": "blade_dance", "c1": "#6a6a8a", "c2": "#d8d8e8", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_jairo": {"special": "spiral", "ultimate": "rupture", "c1": "#c98a4b", "c2": "#ffe9c9", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_juzoro": {"special": "spin_slash", "ultimate": "blade_dance", "c1": "#e8e8f2", "c2": "#ff9ad8", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_kazukio": {"special": "flame_columns", "ultimate": "cruel_sun", "c1": "#ffb02e", "c2": "#fff2cc", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_kloe": {"special": "dash_slash", "ultimate": "requip_blades", "c1": "#ff7ab0", "c2": "#ffe3f0", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_krorio": {"special": "shadow_dagger", "ultimate": "spirit_slash", "c1": "#b45cff", "c2": "#f0e2ff", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_kulana": {"special": "crescent", "ultimate": "rupture", "c1": "#9ad8ff", "c2": "#ffffff", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_maia_das_chamas": {"special": "flame_wave", "ultimate": "flame_emperor", "c1": "#ff4a2e", "c2": "#ffd9a8", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_nomuro": {"special": "charged_fist", "ultimate": "impact_ring", "c1": "#5a5a72", "c2": "#c9c9d8", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_rafaelo": {"special": "spin_slash", "ultimate": "impact_ring", "c1": "#c93a3a", "c2": "#ffd9d9", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_rohano": {"special": "rupture_small", "ultimate": "absolute_hypnosis", "c1": "#3ddc97", "c2": "#eafff4", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_serpiko": {"special": "crescent", "ultimate": "tornado", "c1": "#7dd87d", "c2": "#eaffea", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_shuno": {"special": "spiral", "ultimate": "eclipse", "c1": "#ff9ad8", "c2": "#ffe3f4", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_tapiono": {"special": "crescent", "ultimate": "sword_beam", "c1": "#ff7a3c", "c2": "#ffe9d6", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_toruna": {"special": "flame_wave", "ultimate": "dragon", "c1": "#ff8a3c", "c2": "#ffe9d6", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_akamena": {"special": "dash_slash", "ultimate": "spirit_slash", "c1": "#c9183a", "c2": "#ffd9e0", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_bakio": {"special": "barrage", "ultimate": "giant_fist", "c1": "#d94f4f", "c2": "#ffd9d9", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_greninjo": {"special": "shuriken", "ultimate": "crescent_big", "c1": "#2e4a8a", "c2": "#9ad8ff", "mode_special": "ranged", "mode_ultimate": "melee"},
	"hero_gyomeio": {"special": "stone_fist", "ultimate": "quake", "c1": "#a08a6a", "c2": "#f0e6d6", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_hakuryo": {"special": "crescent", "ultimate": "dragon", "c1": "#b8d8e8", "c2": "#ffffff", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_hamana": {"special": "ki_rain", "ultimate": "rupture", "c1": "#ff9ad8", "c2": "#ffe3f4", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_kaitero": {"special": "spin_slash", "ultimate": "rupture", "c1": "#e8b06a", "c2": "#fff2d6", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_lukario": {"special": "spiral", "ultimate": "rupture", "c1": "#3a6aff", "c2": "#d6e4ff", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_maskaro": {"special": "rupture_small", "ultimate": "eclipse", "c1": "#b8a8ff", "c2": "#e8e2ff", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_metaro": {"special": "spin_slash", "ultimate": "impact_ring", "c1": "#c93a3a", "c2": "#ffd9d9", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_mitsura": {"special": "spin_slash", "ultimate": "tornado", "c1": "#ff9ad8", "c2": "#ffe3f4", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_muijiro": {"special": "dash_slash", "ultimate": "blade_dance", "c1": "#9ad8c8", "c2": "#eafff8", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_natsuro": {"special": "flame_columns", "ultimate": "dragon", "c1": "#ff6a1a", "c2": "#ffd9a8", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_renjio": {"special": "spin_slash", "ultimate": "dragon", "c1": "#ff5a3a", "c2": "#ffd9c9", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_shishiro": {"special": "flame_wave", "ultimate": "crescent_big", "c1": "#ff7a2e", "c2": "#ffd9a8", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_suiryo": {"special": "barrage", "ultimate": "silver", "c1": "#c9b8ff", "c2": "#ffffff", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_toumaro": {"special": "charged_fist", "ultimate": "rupture", "c1": "#d8d8e8", "c2": "#ffffff", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_ushiwaka": {"special": "dash_slash", "ultimate": "blade_dance", "c1": "#7ad8c8", "c2": "#eafff8", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_yujin": {"special": "charged_fist", "ultimate": "impact_ring", "c1": "#ff8a9a", "c2": "#ffe3e8", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_yusukio": {"special": "ki_orbs", "ultimate": "beam", "c1": "#57c8ff", "c2": "#eaf7ff", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_aiorio": {"special": "lightning_rush", "ultimate": "thunder_god", "c1": "#ffd23f", "c2": "#fff7d6", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_arimaro": {"special": "dash_slash", "ultimate": "blade_dance", "c1": "#e8e8f2", "c2": "#b8c8e8", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_artura": {"special": "crescent", "ultimate": "sword_beam", "c1": "#3a6aff", "c2": "#ffd23f", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_dezessete": {"special": "ki_orbs", "ultimate": "ki_rain", "c1": "#3ddc97", "c2": "#eafff4", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_emirio": {"special": "requip_blades", "ultimate": "ki_rain", "c1": "#c93a3a", "c2": "#ffd9a8", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_hiruzeno": {"special": "spin_slash", "ultimate": "ki_rain", "c1": "#ff8a3c", "c2": "#ffd9a8", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_inuyasho": {"special": "crescent", "ultimate": "crescent_big", "c1": "#ff4a2e", "c2": "#ffd9a8", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_joniro": {"special": "spiral", "ultimate": "rupture", "c1": "#57c8ff", "c2": "#ffd23f", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_kamuso": {"special": "crescent", "ultimate": "eclipse", "c1": "#9ad8ff", "c2": "#ffffff", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_kanekio": {"special": "blade_dance_small", "ultimate": "inner_demon", "c1": "#ff2e3e", "c2": "#ffd9d9", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_kujoro": {"special": "barrage", "ultimate": "impact_ring", "c1": "#8a5cff", "c2": "#d6c9ff", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_leviro": {"special": "spin_slash", "ultimate": "blade_dance", "c1": "#7dd8c8", "c2": "#eafff8", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_merlina": {"special": "spiral", "ultimate": "rupture", "c1": "#b45cff", "c2": "#e8d6ff", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_pikolo": {"special": "barrage", "ultimate": "beam", "c1": "#3f9e4d", "c2": "#d6ffd9", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_reilei": {"special": "dash_slash", "ultimate": "spirit_slash", "c1": "#d8d8c8", "c2": "#ffffff", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_riasa": {"special": "black_orb", "ultimate": "rupture", "c1": "#c9183a", "c2": "#ff9ad8", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_ryogina": {"special": "dash_slash", "ultimate": "spirit_slash", "c1": "#ff7ab0", "c2": "#ffe3f0", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_ryukona": {"special": "spin_slash", "ultimate": "blade_dance", "c1": "#ff2e4a", "c2": "#ffd9e0", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_shikiro": {"special": "quake_small", "ultimate": "quake", "c1": "#ffd23f", "c2": "#fff7d6", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_yatoro": {"special": "dash_slash", "ultimate": "sword_beam", "c1": "#57c8ff", "c2": "#eaf7ff", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_acelerato": {"special": "rupture_small", "ultimate": "silver", "c1": "#e8e8f2", "c2": "#ff2e3e", "mode_special": "ranged", "mode_ultimate": "melee"},
	"hero_adamo": {"special": "barrage", "ultimate": "impact_ring", "c1": "#e8b06a", "c2": "#fff2d6", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_baioneta": {"special": "barrage", "ultimate": "shadows", "c1": "#ff2e7a", "c2": "#ffd9ec", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_biruso": {"special": "black_orb", "ultimate": "rupture", "c1": "#b45cff", "c2": "#e8d6ff", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_champao": {"special": "black_orb", "ultimate": "quake", "c1": "#ff7ab0", "c2": "#ffe3f0", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_garoro": {"special": "barrage", "ultimate": "inner_demon", "c1": "#ff4a3a", "c2": "#ffd9a8", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_gogeto": {"special": "ki_orbs", "ultimate": "beam_wide", "c1": "#57c8ff", "c2": "#ffd23f", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_kino": {"special": "charged_fist", "ultimate": "queen_armor", "c1": "#ffd9a8", "c2": "#fff7e8", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_miutu": {"special": "spiral", "ultimate": "rupture", "c1": "#b8a8ff", "c2": "#e8e2ff", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_mobu": {"special": "rupture_small", "ultimate": "rupture", "c1": "#9ad8ff", "c2": "#ffffff", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_obitaro": {"special": "spiral", "ultimate": "eclipse", "c1": "#ff7a2e", "c2": "#b45cff", "mode_special": "melee", "mode_ultimate": "ranged"},
	"hero_palutina": {"special": "light_prison", "ultimate": "eclipse", "c1": "#ffd9a8", "c2": "#fff7e8", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_reimuna": {"special": "ki_orbs", "ultimate": "ki_rain", "c1": "#ff4a6a", "c2": "#ffd9e0", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_rimuro": {"special": "bio_wave", "ultimate": "eclipse", "c1": "#57c8ff", "c2": "#eaf7ff", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_sagaro": {"special": "rupture_small", "ultimate": "eclipse", "c1": "#ffd23f", "c2": "#b45cff", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_sebastiano": {"special": "shadow_dagger", "ultimate": "blade_dance", "c1": "#5a5a72", "c2": "#e8e8f2", "mode_special": "melee", "mode_ultimate": "melee"},
	"hero_tatsuyo": {"special": "ki_orbs", "ultimate": "rupture", "c1": "#2e4a8a", "c2": "#9ad8ff", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_vejito": {"special": "crescent", "ultimate": "beam", "c1": "#3a6aff", "c2": "#ffd23f", "mode_special": "ranged", "mode_ultimate": "ranged"},
	"hero_vergilo": {"special": "dash_slash", "ultimate": "blade_dance", "c1": "#57c8ff", "c2": "#d6ecff", "mode_special": "ranged", "mode_ultimate": "melee"},
	"hero_zenono": {"special": "spikes", "ultimate": "inner_demon", "c1": "#8a5cff", "c2": "#e2d6ff", "mode_special": "ranged", "mode_ultimate": "melee"},
}


static func signature_for(hero_id: String) -> Dictionary:
	return SIGNATURES.get(hero_id, {"special": "ki_orbs", "ultimate": "beam",
		"c1": "#57c8ff", "c2": "#ffffff",
		"mode_special": "ranged", "mode_ultimate": "ranged"})


static func signature_mode(hero_id: String, kind: String) -> String:
	if kind == "basic":
		return "melee"
	return String(signature_for(hero_id).get("mode_" + kind, "melee"))


func _add_shape(kind: String, from_pos: Vector2, to_pos: Vector2,
		dir: float, c1: Color, c2: Color, life: float,
		scale_factor: float = 1.0) -> void:
	while _shapes.size() >= MAX_SHAPES:
		_shapes.pop_front()
	_shapes.append({"kind": kind, "from": from_pos, "to": to_pos,
		"dir": dir, "c1": c1, "c2": c2, "t": 0.0, "life": life,
		"scale": scale_factor, "seed": _rng.randf_range(0.0, TAU)})


## Carga visivel nas maos/corpo antes de disparar (feixe, esfera, fusao).
func charge_signature(hero_id: String, kind: String, pos: Vector2,
		dir: float, duration: float) -> void:
	var sig: Dictionary = signature_for(hero_id)
	var c1: Color = Color.html(String(sig["c1"]))
	var c2: Color = Color.html(String(sig["c2"]))
	var element: String = GameData.element_of(hero_id)
	_add_shape("charge", pos, pos, dir, c1, c2, duration,
		1.35 if kind == "ultimate" else 0.9)
	aura_burst(pos + Vector2(0, 60), c1, 18 if kind == "ultimate" else 10)
	# Particulas do elemento convergindo p/ as maos: a carga ja anuncia
	# fogo/vento/terra/agua antes do disparo (leitura antecipada).
	for i in _emit_count(14 if kind == "ultimate" else 8):
		var ang: float = _rng.randf_range(0.0, TAU)
		var start_pos: Vector2 = pos + Vector2(cos(ang), sin(ang)) \
			* _rng.randf_range(90.0, 150.0)
		_emit(start_pos, (pos - start_pos) * 2.6,
			maxf(duration, 0.3), _rng.randf_range(4.0, 8.0),
			element_color(element), 0.0, element_shape(element))
	if kind == "ultimate":
		ring(pos + Vector2(0, 92), c1, 120.0, 6.0, 0.5)


## Dispara a assinatura do especial/ultimate do personagem.
## targets: posicoes (centro do corpo) de cada alvo atingido.
func unleash_signature(hero_id: String, kind: String, from_pos: Vector2,
		targets: Array, dir: float) -> void:
	var sig: Dictionary = signature_for(hero_id)
	var style: String = String(sig.get(kind, "beam"))
	var c1: Color = Color.html(String(sig["c1"]))
	var c2: Color = Color.html(String(sig["c2"]))
	var power_scale: float = 1.3 if kind == "ultimate" else 0.95
	var center: Vector2 = Vector2.ZERO
	for t in targets:
		center += t
	if targets.size() > 0:
		center /= float(targets.size())
	match style:
		"beam", "beam_wide", "prince_cannon", "bio_beam", "black_beam":
			var end: Vector2 = center + Vector2(dir * 420.0, 0)
			_add_shape("beam", from_pos, end, dir, c1, c2,
				0.62 if kind == "ultimate" else 0.45,
				power_scale * (1.35 if style == "beam_wide" else 1.0))
			for t in targets:
				ring(t, c1, 110.0 * power_scale, 8.0, 0.45)
		"sword_beam", "spirit_slash", "crescent", "crescent_big", "flame_wave":
			_add_shape("crescent", from_pos, center, dir, c1, c2,
				0.55, power_scale * (1.22 if style == "crescent_big" else 1.0))
		"spiral", "fusion", "fusion_small", "black_orb", "clones_orb":
			_add_shape(style, from_pos, center, dir, c1, c2,
				0.7 if kind == "ultimate" else 0.5, power_scale)
		"barrage", "giant_fist", "stone_fist", "stone_fist_big", \
				"charged_fist", "captain_slash", "dash_slash", "silver_dash", \
				"shadow_dagger", "blade_dance", "blade_dance_small", \
				"mini_sun", "lightning_blade", "full_counter", \
				"light_prison", "flame_columns", "requip_blades", \
				"lightning_rush", "anti_magic_cut":
			# Estilos por alvo (inclui especiais dos 8 novos, v1.9).
			for t in targets:
				_add_shape(style, from_pos, t, dir, c1, c2,
					0.68 if kind == "ultimate" else 0.52, power_scale)
		"cruel_sun", "spectral_armor", "sin_fury", "absolute_hypnosis", \
				"flame_emperor", "queen_armor", "thunder_god", "inner_demon":
			# Ultimates dos 8 novos (v1.9): uma forma cinematografica
			# grande no centro do grupo + eco menor em cada alvo extra.
			_add_shape(style, from_pos, center, dir, c1, c2, 0.85, power_scale)
			for t in targets:
				if t != center:
					_add_shape(style, from_pos, t, dir, c1, c2,
						0.7, power_scale * 0.62)
		"tornado", "demon_tornado", "dragon", "shadows", "shrine", \
				"shrine_cuts_small", "transmutation", "spikes", "rupture", \
				"rupture_small", "eclipse", "quake", "quake_small", \
				"air_cannon", "air_cannon_small", "impact_ring", "silver", \
				"shuriken", "ki_rain", "ki_orbs", "spin_slash", "bio_wave":
			_add_shape(style, from_pos, center, dir, c1, c2,
				0.75 if kind == "ultimate" else 0.55, power_scale)
			for t in targets:
				if t != center:
					_add_shape(style, from_pos, t, dir, c1, c2,
						0.6, power_scale * 0.8)
		_:
			_add_shape("beam", from_pos, center + Vector2(dir * 300, 0),
				dir, c1, c2, 0.5, power_scale)
	# Acento elemental em cada alvo (forma/cor do elemento do heroi):
	# mesmo com assinatura propria, o elemento se le no impacto.
	var element: String = GameData.element_of(hero_id)
	for t in targets:
		for i in _emit_count(7):
			var ang2: float = _rng.randf_range(0.0, TAU)
			_emit(t, Vector2(cos(ang2), sin(ang2)) * _rng.randf_range(120.0, 300.0),
				0.45, _rng.randf_range(4.0, 8.0), element_color(element),
				260.0 if element in ["terra", "agua"] else -120.0,
				element_shape(element))
	burst(center, c1, 12, 320.0, 5.5, 0.45)
	sparks(center, c2, 8, 580.0)

## Rastro do basico na assinatura do personagem (leve) + elemento:
## fogo deixa brasas, vento corta triplo, terra levanta pedra,
## agua respinga. O basico tambem tem identidade, nao so a ultimate.
func basic_signature(hero_id: String, pos: Vector2, dir: float) -> void:
	var sig: Dictionary = signature_for(hero_id)
	var c1: Color = Color.html(String(sig["c1"]))
	var element: String = GameData.element_of(hero_id)
	slash(pos, dir, c1, 1, element)
	impact_star(pos, element_color(element), 1, dir)
	for i in _emit_count(8):
		var ang: float = _rng.randf_range(0.0, TAU)
		_emit(pos, Vector2(cos(ang), sin(ang)) * _rng.randf_range(90.0, 260.0),
			0.4, _rng.randf_range(4.0, 7.0), element_color(element),
			420.0 if element in ["terra", "agua"] else -160.0,
			element_shape(element))
	sparks(pos, c1, 5, 520.0)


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
	_cutin_band_line = ColorRect.new()
	_cutin_band_line.color = Color(1, 1, 1, 0.85)
	_cutin_band_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cutin_root.add_child(_cutin_band_line)
	_cutin_plate = ColorRect.new()
	_cutin_plate.color = Color(0.02, 0.03, 0.10, 0.86)
	_cutin_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cutin_root.add_child(_cutin_plate)
	_cutin_sprite = AnimatedSprite2D.new()
	_cutin_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cutin_sprite.centered = false
	_cutin_root.add_child(_cutin_sprite)
	# Letterbox cinematografico (Rodada 1): barras pretas em cima/
	# embaixo enquadram o splash como cena, nao como popup.
	_cutin_bar_top = ColorRect.new()
	_cutin_bar_top.color = Color(0, 0, 0, 0.96)
	_cutin_bar_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cutin_root.add_child(_cutin_bar_top)
	_cutin_bar_bottom = ColorRect.new()
	_cutin_bar_bottom.color = Color(0, 0, 0, 0.96)
	_cutin_bar_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cutin_root.add_child(_cutin_bar_bottom)
	_cutin_title = Label.new()
	if PixelFont.display() != null:
		_cutin_title.add_theme_font_override("font", PixelFont.display())
	_cutin_title.add_theme_font_size_override("font_size", 32)
	_cutin_title.add_theme_color_override("font_color", Color(1, 1, 1))
	_cutin_title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_cutin_title.add_theme_constant_override("outline_size", 10)
	_cutin_root.add_child(_cutin_title)
	_cutin_subtitle = Label.new()
	if PixelFont.display() != null:
		_cutin_subtitle.add_theme_font_override("font", PixelFont.display())
	_cutin_subtitle.add_theme_font_size_override("font_size", 24)
	_cutin_subtitle.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_cutin_subtitle.add_theme_constant_override("outline_size", 8)
	_cutin_root.add_child(_cutin_subtitle)
	_cutin_hint = Label.new()
	if PixelFont.body() != null:
		_cutin_hint.add_theme_font_override("font", PixelFont.body())
	_cutin_hint.add_theme_font_size_override("font_size", 24)
	_cutin_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	_cutin_hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_cutin_hint.add_theme_constant_override("outline_size", 6)
	_cutin_hint.text = "toque para pular ▸▸"
	_cutin_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_cutin_root.add_child(_cutin_hint)


## Cut-in de ultimate: retrato grande + nome da tecnica, pulavel (clique/tecla
## tratados pela tela chamando skip_cutin). Nao trava a batalha.
## Titulo da tecnica sempre inteiro na tela: fonte desce 32->24->16
## medindo o texto real contra a largura livre ao lado do heroi.
func _fit_cutin_title(technique: String, flip: bool) -> void:
	_cutin_title.text = technique.to_upper()
	var view_w: float = size.x if size.x > 0.0 else get_viewport_rect().size.x
	var avail: float = view_w * (0.88 if flip else 0.54)
	var font: Font = _cutin_title.get_theme_font("font")
	var chosen: int = 16
	for px in [32, 24, 16]:
		if font == null or font.get_string_size(_cutin_title.text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= avail:
			chosen = px
			break
	_cutin_title.add_theme_font_size_override("font_size", chosen)


func show_cutin(frames: SpriteFrames, axis: Vector2, sprite_scale: float,
		flip: bool, hero_name: String, technique: String, color: Color,
		duration: float = 1.05) -> void:
	# axis/base_scale guardados: o _update_cutin recalcula a escala a
	# cada frame, entao resize no meio do splash nao corta o heroi.
	_cutin = {"t": 0.0, "duration": duration, "color": color, "flip": flip,
		"axis": axis, "base_scale": sprite_scale}
	_cutin_root.visible = true
	_cutin_band.color = Color(color.r, color.g, color.b, 0.85)
	if _cutin_shadow != null:
		_cutin_shadow.visible = false
	_cutin_sprite.visible = true
	_cutin_sprite.sprite_frames = frames
	_cutin_sprite.offset = -axis
	_cutin_sprite.scale = Vector2.ONE * _cutin_fit_scale(axis, sprite_scale)
	# Padrao pixel denso (v1.3): sprite grosso suaviza, denso fica nitido.
	_cutin_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST # v1.4: sem borrao
	_cutin_sprite.flip_h = flip
	_cutin_sprite.modulate = Color(1, 1, 1)
	if frames != null and frames.has_animation("ultimate"):
		_cutin_sprite.play("ultimate")
	_fit_cutin_title(technique, flip)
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
		# Sombra atras das barras/titulo, junto do sprite normal.
		_cutin_root.move_child(_cutin_shadow, 5)
	_cutin_shadow.visible = true
	_cutin_shadow.display_scale = 2.6
	_cutin_shadow.size = Vector2(560, 540)
	_cutin_shadow.set_hero(hero, flip)
	_cutin_shadow.play_anim("ultimate")
	_fit_cutin_title(technique, flip)
	_cutin_subtitle.text = String(hero.get("name", ""))
	_cutin_subtitle.add_theme_color_override("font_color", color)
	_update_cutin(0.0)


## Cura: cruzes verdes subindo + numero verde.
func heal_fx(pos: Vector2, amount: int) -> void:
	for i in _emit_count(12): # cruzes verdes subindo
		_emit(pos + Vector2(_rng.randf_range(-46.0, 46.0),
				_rng.randf_range(0.0, 44.0)),
			Vector2(_rng.randf_range(-18.0, 18.0),
				_rng.randf_range(-170.0, -100.0)),
			0.7, _rng.randf_range(3.0, 5.0), Color.html("#5aff8a"),
			-60.0, 8)
	aura_burst(pos + Vector2(0, 40), Color.html("#3ddc6e"), 14)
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


# ------------------------------------------- apresentacao de mecanicas
## v1.9 expansao: cada mecanica tem leitura visual propria (nao so texto
## flutuante generico). A frente de conteudo/integracao chama estas
## funcoes (ou mechanic_fx com o dicionario do evento) no frame em que
## a mecanica acontece; nenhuma mexe em regra/estado.

## Vantagem elemental: icone/cor do elemento + energia subindo.
func advantage_fx(pos: Vector2, element: String, energy_gain: int) -> void:
	var color: Color = element_color(element)
	impact_star(pos, color, 2)
	ring(pos, color, 104.0, 7.0, 0.45)
	for i in _emit_count(16):
		var ang: float = _rng.randf_range(0.0, TAU)
		_emit(pos, Vector2(cos(ang) * 150.0, -_rng.randf_range(120.0, 300.0)),
			0.55, _rng.randf_range(4.0, 8.0), color, -180.0,
			element_shape(element))
	_float_text(pos + Vector2(0, -46),
		"VANTAGEM! +%d ENERGIA" % energy_gain, Color.html("#ffd23f"), 24, true)


## Tecnica em Dupla: duas trilhas convergindo dos parceiros p/ o centro
## + estrela de fusao. Sem parceiro visivel, usa so o ponto central.
func duo_fx(pos_a: Vector2, pos_b: Vector2, color_a: Color,
		color_b: Color, text: String) -> void:
	var center: Vector2 = (pos_a + pos_b) * 0.5 + Vector2(0, -70)
	energy_trail(pos_a + Vector2(0, -70), center, color_a, "energia", 16)
	energy_trail(pos_b + Vector2(0, -70), center, color_b, "energia", 16)
	_add_shape("duo_star", center, center, 1.0, color_a, color_b, 0.7, 0.92)
	ring(center, Color.html("#5ee7ff"), 130.0, 7.0, 0.5)
	flash(Color.html("#5ee7ff"), 0.13, true)
	_float_text(center + Vector2(0, -30), text, Color.html("#5ee7ff"), 24, true)


## Combo: marco = estrela dourada + BREAK; quebra = estilhacos cinza
## caindo (perda se le sem precisar ler o texto).
func combo_fx(pos: Vector2, count: int, milestone: bool, broken: bool) -> void:
	if broken:
		for i in _emit_count(18):
			_emit(pos + Vector2(_rng.randf_range(-70.0, 70.0),
					_rng.randf_range(-40.0, 0.0)),
				Vector2(_rng.randf_range(-90.0, 90.0),
					_rng.randf_range(40.0, 160.0)),
				0.6, _rng.randf_range(4.0, 8.0),
				Color.html("#9aa0a6"), 620.0, 6)
		_float_text(pos, "QUEBROU! x%d" % count, Color.html("#ff5a5a"), 32, true)
	elif milestone:
		_add_shape("duo_star", pos, pos, 1.0, Color.html("#ffd23f"),
			Color.html("#ff5a2e"), 0.65, 0.9)
		ring(pos, Color.html("#ffd23f"), 140.0, 8.0, 0.5)
		sparks(pos, Color.html("#ffd23f"), 14, 620.0)
		flash(Color.html("#ffd23f"), 0.15, true)
		_float_text(pos + Vector2(0, -26), "BREAK! x%d" % count,
			Color.html("#ff2e3e"), 40, true)


## Escudo quebrou: bolha estilhacando em losangos azuis.
func shield_break_fx(pos: Vector2) -> void:
	ring(pos, Color.html("#57c8ff"), 104.0, 6.0, 0.4)
	for i in _emit_count(20):
		var ang: float = _rng.randf_range(0.0, TAU)
		_emit(pos + Vector2(cos(ang), sin(ang)) * 62.0,
			Vector2(cos(ang), sin(ang)) * _rng.randf_range(140.0, 320.0),
			0.55, _rng.randf_range(4.0, 8.0), Color.html("#8ad8ff"),
			380.0, 6)
	_float_text(pos + Vector2(0, -40), "ESCUDO QUEBROU!",
		Color.html("#8ad8ff"), 24, true)


## KO/derrota: anel escuro + alma subindo em blocos na cor do heroi.
func ko_fx(pos: Vector2, color: Color) -> void:
	ring(pos + Vector2(0, 60), Color(0.05, 0.04, 0.10, 0.9), 130.0, 10.0, 0.55)
	aura_burst(pos + Vector2(0, 70), color, 26)
	_float_text(pos + Vector2(0, -70), "K.O.!", Color.html("#ff2e3e"), 40, true)


## Energia cheia / ultimate pronta: pilar curto + anel dourado.
func ult_ready_fx(pos: Vector2, color: Color) -> void:
	aura_burst(pos + Vector2(0, 60), Color.html("#ffd23f"), 24)
	ring(pos + Vector2(0, 62), Color.html("#ffd23f"), 96.0, 6.0, 0.5)
	beam(pos + Vector2(0, -260), pos + Vector2(0, 40), color, 30.0, 0.45)
	_float_text(pos + Vector2(0, -80), "ULTIMATE PRONTA!",
		Color.html("#ffd23f"), 24, true)


## Despachante p/ eventos de mecanica da frente de conteudo: evento
## conhecido ganha apresentacao propria; desconhecido ganha estrela +
## texto (se houver) -- mecanica nova nunca fica invisivel nem quebra.
## event: {type, element?, energy_gain?, count?, amount?, text?, color?}
func mechanic_fx(event: Dictionary, pos: Vector2,
		color: Color = Color.WHITE) -> void:
	match String(event.get("type", "")):
		"advantage":
			advantage_fx(pos, String(event.get("element", "fogo")),
				int(event.get("energy_gain", 6)))
		"duo":
			duo_fx(pos + Vector2(-180, 60), pos + Vector2(180, 60),
				color, Color.html("#5ee7ff"),
				String(event.get("text", "TECNICA EM DUPLA!")))
		"combo_milestone":
			combo_fx(pos, int(event.get("count", 10)), true, false)
		"combo_broken":
			combo_fx(pos, int(event.get("lost", event.get("count", 0))), false, true)
		"shield_break":
			shield_break_fx(pos)
		"defeated", "ko":
			ko_fx(pos, color)
		"heal":
			heal_fx(pos, int(event.get("amount", 0)))
		"revive":
			revive_fx(pos)
		"boss_phase":
			boss_phase_fx(pos, color)
		"ult_ready":
			ult_ready_fx(pos, color)
		"status", "status_tick":
			status_fx(pos, String(event.get("status", "")),
				int(event.get("amount", 0)))
		_:
			impact_star(pos, color, 2)
			ring(pos, color, 100.0, 6.0, 0.45)
			var text: String = String(event.get("text", ""))
			if text != "":
				_float_text(pos + Vector2(0, -40), text, color, 28, true)


func _float_text(pos: Vector2, text: String, color: Color, font_size: int,
		plate: bool = false) -> void:
	var slot: Dictionary = _acquire_label("float")
	var label: Label = slot["label"]
	(slot["tag_label"] as Label).visible = false
	slot["accent"] = color
	slot["plate"] = plate
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var fitted_size: int = clampi(int(round(float(font_size) * 0.90 / 8.0)) * 8, 24, 40)
	label.add_theme_font_size_override("font_size", fitted_size)
	# Texto longo (dupla com dois nomes) encolhe p/ caber na tela.
	var view_w_fit: float = get_viewport_rect().size.x
	while fitted_size > 16 and view_w_fit > 0.0 \
			and label.get_minimum_size().x > view_w_fit * 0.92:
		fitted_size -= 8
		label.add_theme_font_size_override("font_size", fitted_size)
	label.add_theme_color_override("font_color", color)
	slot["pos"] = pos + Vector2(0, -60)
	label.size = label.get_minimum_size()
	label.position = (slot["pos"] as Vector2) - label.size * 0.5
	# Texto flutuante nunca sai da tela nas bordas (v1.7).
	_clamp_label_x(label)
	label.visible = true
	label.modulate.a = 1.0
	slot["vel"] = Vector2(0, -96.0)
	slot["life"] = 1.05
	slot["max_life"] = 1.05
	label.pivot_offset = label.size * 0.5
	label.scale = Vector2.ONE
	queue_redraw()


## Status aplicado/tick (v0.4): cada um com leitura propria.
## queimadura = chamas subindo; veneno = bolhas verdes; atordoamento =
## estrelas girando (arco de pontos); escudo = bolha translucida.
func status_fx(pos: Vector2, status_id: String, amount: int = 0) -> void:
	match status_id:
		"queimadura":
			for i in _emit_count(18): # chamas, nao blocos genericos
				_emit(pos + Vector2(_rng.randf_range(-42.0, 42.0), 44.0),
					Vector2(_rng.randf_range(-30.0, 30.0),
						_rng.randf_range(-280.0, -160.0)),
					_rng.randf_range(0.4, 0.65), _rng.randf_range(5.0, 9.0),
					Color.html("#ffb02e") if i % 3 else Color.html("#ff6a2e"),
					-200.0, 4)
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
					"color": Color.html("#58d13d"), "gravity": -70.0, "shape": 3})
			_float_text(pos + Vector2(0, -34),
				"VENENO" + (" -%d" % amount if amount > 0 else ""),
				Color.html("#7dff5a"), 27)
		"atordoamento":
			ring(pos + Vector2(0, -72), Color.html("#ffd23f"), 52.0, 5.0, 0.5)
			for i in 6: # estrelas-losango orbitando a cabeca
				var ang_s: float = float(i) * TAU / 6.0
				_emit(pos + Vector2(cos(ang_s) * 52.0, -72.0 + sin(ang_s) * 14.0),
					Vector2(-sin(ang_s) * 130.0, cos(ang_s) * 36.0),
					0.55, 6.0, Color.html("#ffd23f"), 0.0, 6)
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


## Camera da ultimate (v1.6) escala arena+VFX; o cut-in compensa a
## transformacao p/ continuar em coordenadas de tela (splash legivel).
func set_camera_counter(zoom: float, parent_pos: Vector2, center: Vector2) -> void:
	if _cutin_root == null:
		return
	_cutin_root.pivot_offset = center
	_cutin_root.scale = Vector2.ONE / maxf(zoom, 0.01)
	_cutin_root.position = -parent_pos / maxf(zoom, 0.01)


## Resize no meio do cut-in (Rodada 4): volta o splash p/ o ponto
## solido (fim da entrada, alpha 1) -- sem heroi fantasma/faixa
## lavada do fade capturado apos o resize (Game Tester Rodada 3).
func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and not _cutin.is_empty():
		_cutin["t"] = minf(float(_cutin["t"]), 0.18)
		_update_cutin(0.0)


func cutin_active() -> bool:
	return not _cutin.is_empty()


func skip_cutin() -> void:
	if not _cutin.is_empty():
		_cutin["t"] = float(_cutin["duration"])


## Escala do close-up cabendo na altura util entre as barras do
## letterbox (56+56): cabeca e pes inteiros em qualquer proporcao.
func _cutin_fit_scale(axis: Vector2, sprite_scale: float) -> float:
	var cut_scale: float = float(maxi(1, int(round(sprite_scale))) * 3)
	var view_h: float = size.y if size.y > 0.0 else get_viewport_rect().size.y
	var usable_h: float = maxf(240.0, view_h - 112.0)
	if axis.y * cut_scale > usable_h * 0.98 and axis.y > 0.0:
		cut_scale = usable_h * 0.98 / axis.y
	return cut_scale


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
	# Rodada 2: a saida deslizando de volta cortava o heroi na borda
	# (pior com resize no meio) e apagava a faixa. Entrada desliza;
	# saida e fade com tudo no lugar -- resize nunca corta o splash.
	var fade_out: float = clampf((duration - t) / 0.16, 0.0, 1.0)
	var k: float = 1.0 - (1.0 - slide_in) * (1.0 - slide_in) # ease-out
	var alpha: float = minf(k, fade_out)
	_cutin_dim.position = Vector2.ZERO
	_cutin_dim.size = view
	_cutin_dim.modulate.a = alpha
	var flip: bool = bool(_cutin["flip"])
	# Letterbox: barras de 56px entram com o splash.
	var bar_h: float = 56.0 * alpha
	_cutin_bar_top.position = Vector2.ZERO
	_cutin_bar_top.size = Vector2(view.x, bar_h)
	_cutin_bar_bottom.position = Vector2(0, view.y - bar_h)
	_cutin_bar_bottom.size = Vector2(view.x, bar_h)
	var feet_y: float = view.y - 56.0
	var sprite_x: float = lerpf(-340.0, view.x * 0.27, k)
	if flip:
		sprite_x = view.x - sprite_x
	_cutin_sprite.position = Vector2(sprite_x, feet_y)
	_cutin_sprite.modulate.a = alpha
	if _cutin.has("axis"):
		_cutin_sprite.scale = Vector2.ONE * _cutin_fit_scale(
			_cutin["axis"], float(_cutin.get("base_scale", 1.0)))
	if _cutin_shadow != null and _cutin_shadow.visible:
		_cutin_shadow.position = Vector2(sprite_x - 280.0, feet_y - 520.0)
		_cutin_shadow.modulate.a = alpha # fade da saida vale p/ sombra
	# Faixa da cor do heroi logo acima da barra inferior, com filete
	# branco no topo: o nome da tecnica mora dentro dela.
	var band_y: float = view.y - 56.0 - 122.0
	_cutin_band.position = Vector2(0, band_y)
	_cutin_band.size = Vector2(view.x * k, 122)
	_cutin_band.modulate.a = alpha
	_cutin_band_line.position = Vector2(0, band_y)
	_cutin_band_line.size = Vector2(view.x * k, 4)
	_cutin_band_line.modulate.a = alpha
	# Titulo do lado oposto ao sprite (inimigo entra pela direita).
	var title_x: float = view.x * 0.06 if flip else view.x * 0.42
	_cutin_title.position = Vector2(title_x, band_y + 16.0)
	_cutin_title.modulate.a = alpha
	_cutin_subtitle.position = Vector2(title_x + 4, band_y + 72.0)
	_cutin_subtitle.modulate.a = alpha
	# Placa escura atras do nome: legivel sobre faixa/sprite/cenario,
	# largura medida no texto real e clampada na tela (nunca cobre
	# metade da tela nem esconde o titulo -- Rodada 1).
	var title_font: Font = _cutin_title.get_theme_font("font")
	var sub_font: Font = _cutin_subtitle.get_theme_font("font")
	var title_w: float = _cutin_title.get_minimum_size().x
	var sub_w: float = _cutin_subtitle.get_minimum_size().x
	if title_font != null:
		title_w = title_font.get_string_size(_cutin_title.text,
			HORIZONTAL_ALIGNMENT_LEFT, -1,
			_cutin_title.get_theme_font_size("font_size")).x
	if sub_font != null:
		sub_w = sub_font.get_string_size(_cutin_subtitle.text,
			HORIZONTAL_ALIGNMENT_LEFT, -1,
			_cutin_subtitle.get_theme_font_size("font_size")).x
	var plate_w: float = minf(maxf(title_w, sub_w) + 36.0,
		view.x - title_x + 8.0)
	_cutin_plate.position = Vector2(title_x - 16.0, band_y + 8.0)
	_cutin_plate.size = Vector2(plate_w * k, 106.0)
	_cutin_plate.modulate.a = alpha
	# Dica dentro da barra inferior, inteira e legivel.
	_cutin_hint.position = Vector2(view.x - 262.0, view.y - 42.0)
	_cutin_hint.size = Vector2(238, 32)
	_cutin_hint.modulate.a = alpha * 0.95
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
	for i in range(_shapes.size() - 1, -1, -1):
		_shapes[i]["t"] = float(_shapes[i]["t"]) + delta
		if float(_shapes[i]["t"]) >= float(_shapes[i]["life"]):
			_shapes.remove_at(i)
		dirty = true
	for entry in _damage_labels:
		if float(entry["life"]) > 0.0:
			dirty = true # placa/tag acompanham o numero
			entry["life"] = float(entry["life"]) - delta
			var vel: Vector2 = entry["vel"]
			vel.y += 190.0 * delta # apice lento = tempo de ler o numero
			entry["vel"] = vel
			entry["pos"] = (entry["pos"] as Vector2) + vel * delta
			var label: Label = entry["label"]
			var tag_label: Label = entry["tag_label"]
			var frac: float = clampf(float(entry["life"]) / float(entry["max_life"]), 0.0, 1.0)
			label.modulate.a = minf(1.0, frac * 2.4)
			tag_label.modulate.a = label.modulate.a
			# Pop curto (1,22x) que assenta: impacto sem virar borrao.
			var age: float = float(entry["max_life"]) - float(entry["life"])
			var pop: float = 1.0 + 0.22 * sin(clampf(age / 0.16, 0.0, 1.0) * PI)
			label.scale = Vector2.ONE * pop
			label.position = (entry["pos"] as Vector2) - label.size * 0.5
			_clamp_label_x(label)
			if tag_label.visible:
				tag_label.position = Vector2(label.position.x
					+ label.size.x * 0.5 - tag_label.size.x * 0.5,
					label.position.y - tag_label.size.y - 2.0)
				_clamp_label_x(tag_label)
			if float(entry["life"]) <= 0.0:
				label.visible = false
				tag_label.visible = false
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
		for i in 4: # pilar pixel: faixas duras escalonadas
			var w: float = PixelKit.snap(pillar_w * (1.0 - 0.22 * float(i)))
			draw_rect(Rect2(PixelKit.snap(pos.x - w * 0.5),
				PixelKit.snap(pos.y - 430.0 * grow), w, PixelKit.snap(430.0 * grow)),
				Color(color.r, color.g, color.b, 0.10 * grow))
		draw_rect(Rect2(pos.x - pillar_w * 0.14, pos.y - 430.0 * grow, pillar_w * 0.28, 430.0 * grow),
			Color(1, 1, 1, 0.30 * grow))
		for i in 3:
			var rr: float = (46.0 + 38.0 * float(i)) * grow
			_px_ring(pos, rr, Color(color.r, color.g, color.b, 0.85 - 0.22 * float(i)), 5.0, 0.32, 0.0, TAU)
	for b in _beams:
		var frac: float = clampf(float(b["life"]) / float(b["max_life"]), 0.0, 1.0)
		var color: Color = b["color"]
		_px_line(b["from"], b["to"], Color(color.r, color.g, color.b, 0.55 * frac), float(b["width"]) * (0.5 + 0.5 * frac))
		_px_line(b["from"], b["to"], Color(1, 1, 1, 0.9 * frac), float(b["width"]) * 0.38 * (0.5 + 0.5 * frac))
	for pr in _projectiles:
		var pos: Vector2 = _projectile_pos(pr)
		var color: Color = pr["color"]
		_px_disc(pos, 26.0, Color(color.r, color.g, color.b, 0.35))
		_px_disc(pos, 15.0, color)
		_px_disc(pos, 7.0, Color(1, 1, 1))
	for sw2 in _shockwaves:
		var frac_sw: float = clampf(float(sw2["life"]) / float(sw2["max_life"]), 0.0, 1.0)
		var color_sw: Color = sw2["color"]
		_px_ring(sw2["pos"], float(sw2["radius"]), Color(color_sw.r, color_sw.g, color_sw.b, 0.9 * frac_sw), float(sw2["width"]) * frac_sw + 1.0, 0.26, 0.0, TAU)
		_px_ring(sw2["pos"], float(sw2["radius"]) * 0.72, Color(1, 1, 1, 0.55 * frac_sw), 4.0, 0.26, 0.0, TAU)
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
		_px_polyline(points, Color(color_sl.r, color_sl.g, color_sl.b, 0.75 * frac_sl), float(sl["width"]) * frac_sl + 2.0)
		_px_polyline(points, Color(1, 1, 1, 0.95 * frac_sl), float(sl["width"]) * 0.38 * frac_sl + 1.0)
	for r in _rings:
		var frac: float = clampf(float(r["life"]) / float(r["max_life"]), 0.0, 1.0)
		var color: Color = r["color"]
		_px_ring(r["pos"], float(r["radius"]), Color(color.r, color.g, color.b, color.a * frac), float(r["width"]) * frac + 1.0, 1.0, 0.0, TAU)
	for p in _particles:
		var frac: float = clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
		var color: Color = p["color"]
		color.a *= frac
		match int(p["shape"]):
			1: # faisca: linha na direcao da velocidade
				var dir: Vector2 = (p["vel"] as Vector2).normalized()
				_px_line(p["pos"], (p["pos"] as Vector2) - dir * float(p["size"]), color, 3.0)
			2: # pedra/terra: quadrado girando com a vida
				var half: float = float(p["size"]) * (0.4 + 0.6 * frac)
				var rot: float = float(p["life"]) * 9.0
				var corners: PackedVector2Array = PackedVector2Array()
				for k in 4:
					var a2: float = rot + float(k) * PI * 0.5
					corners.append((p["pos"] as Vector2) + Vector2(cos(a2), sin(a2)) * half)
				_px_polygon(corners, color)
			3: # gota: circulo alongado na direcao da velocidade
				var dir3: Vector2 = (p["vel"] as Vector2).normalized()
				var sz3: float = float(p["size"]) * (0.4 + 0.6 * frac)
				_px_line((p["pos"] as Vector2) - dir3 * sz3 * 1.6, (p["pos"] as Vector2) + dir3 * sz3 * 0.6, color, sz3)
				_px_disc(p["pos"], sz3 * 0.55, color)
			4: # chama: gota de fogo apontando p/ cima, tremulando
				var fh: float = float(p["size"]) * (1.6 + 1.6 * frac)
				var fw: float = fh * 0.42
				var sway: float = sin(float(p["life"]) * 26.0) * 3.0
				_px_polygon(PackedVector2Array([
					(p["pos"] as Vector2) + Vector2(-fw, fh * 0.4),
					(p["pos"] as Vector2) + Vector2(sway, -fh),
					(p["pos"] as Vector2) + Vector2(fw, fh * 0.4)]), color)
			5: # vento: chevron apontando na direcao do voo
				var dir5: Vector2 = (p["vel"] as Vector2).normalized()
				if dir5 == Vector2.ZERO:
					dir5 = Vector2.RIGHT
				var perp5: Vector2 = Vector2(-dir5.y, dir5.x)
				var sz5: float = float(p["size"]) * (0.7 + 0.9 * frac)
				_px_polyline(PackedVector2Array([
					(p["pos"] as Vector2) - dir5 * sz5 + perp5 * sz5 * 0.7,
					(p["pos"] as Vector2) + dir5 * sz5 * 0.6,
					(p["pos"] as Vector2) - dir5 * sz5 - perp5 * sz5 * 0.7]),
					color, 3.5)
			6: # terra/cristal: losango pixel (ornamento da casa)
				PixelKit.px_diamond(self, p["pos"],
					maxf(4.0, float(p["size"]) * (0.5 + 0.8 * frac)), color)
			7: # raio: zigzag curto e duro
				var dir7: Vector2 = (p["vel"] as Vector2).normalized()
				if dir7 == Vector2.ZERO:
					dir7 = Vector2.DOWN
				var perp7: Vector2 = Vector2(-dir7.y, dir7.x)
				var sz7: float = float(p["size"]) * (0.8 + 1.1 * frac)
				_px_polyline(PackedVector2Array([
					(p["pos"] as Vector2) - dir7 * sz7 + perp7 * sz7 * 0.35,
					(p["pos"] as Vector2) - perp7 * sz7 * 0.2,
					(p["pos"] as Vector2) + dir7 * sz7 * 0.4 + perp7 * sz7 * 0.3,
					(p["pos"] as Vector2) + dir7 * sz7]), color, 3.5)
			8: # cura: cruz pixel subindo
				var sz8: float = maxf(4.0, PixelKit.snap(float(p["size"]) * (0.6 + frac)))
				PixelKit.px_rect(self, Rect2((p["pos"] as Vector2)
					- Vector2(sz8 * 0.5, sz8 * 1.5), Vector2(sz8, sz8 * 3.0)), color)
				PixelKit.px_rect(self, Rect2((p["pos"] as Vector2)
					- Vector2(sz8 * 1.5, sz8 * 0.5), Vector2(sz8 * 3.0, sz8)), color)
			_: # bloco pixel (v1.4): particula quadrada na grade
				var bs: float = maxf(4.0, PixelKit.snap(float(p["size"]) * (0.8 + 1.2 * frac)))
				draw_rect(Rect2(PixelKit.snap2(p["pos"]) - Vector2(bs, bs) * 0.5,
					Vector2(bs, bs)), color)
	if not _cutin.is_empty():
		# linhas de velocidade atravessando a tela
		var offset: float = fmod(float(Time.get_ticks_msec()) * 1.6, 220.0)
		for i in 14:
			var y: float = fmod(float(i) * 97.0 + 30.0, view.y)
			var x: float = view.x - fmod(float(i) * 173.0 + offset * 3.0, view.x + 240.0)
			var cut_color: Color = _cutin.get("color", Color.WHITE)
			_px_line(Vector2(x, y), Vector2(x + 130.0, y),
				Color(cut_color.r, cut_color.g, cut_color.b, 0.40), 3.0)
	for shape in _shapes:
		_draw_shape(shape)
	# Placa pixel atras dos numeros/textos importantes: desenhada nesta
	# camada (atras dos Labels filhos, na frente do VFX) p/ o numero
	# nunca brigar com cenario, sprite ou explosao.
	for entry in _damage_labels:
		if float(entry["life"]) <= 0.0 or not bool(entry.get("plate", false)):
			continue
		var plate_label: Label = entry["label"]
		var plate_tag: Label = entry["tag_label"]
		var top_y: float = plate_label.position.y
		var left_x: float = plate_label.position.x
		var right_x: float = plate_label.position.x + plate_label.size.x
		if plate_tag.visible:
			top_y = minf(top_y, plate_tag.position.y)
			left_x = minf(left_x, plate_tag.position.x)
			right_x = maxf(right_x, plate_tag.position.x + plate_tag.size.x)
		var plate_alpha: float = 0.62 * plate_label.modulate.a
		var plate_rect: Rect2 = Rect2(left_x - 12.0, top_y - 6.0,
			right_x - left_x + 24.0,
			plate_label.position.y + plate_label.size.y - top_y + 12.0)
		PixelKit.px_rect(self, plate_rect, Color(0.02, 0.03, 0.10, plate_alpha))
		var accent: Color = entry["accent"]
		PixelKit.px_rect(self, Rect2(plate_rect.position.x,
			plate_rect.position.y, plate_rect.size.x, 4.0),
			Color(accent.r, accent.g, accent.b, 0.95 * plate_label.modulate.a))
	if _flash_alpha > 0.003:
		draw_rect(Rect2(Vector2.ZERO, view),
			Color(_flash_color.r, _flash_color.g, _flash_color.b, _flash_alpha))


# ------------------------------------------------ desenho das assinaturas
func _shape_alpha(p: float) -> float:
	return clampf(minf(p / 0.12, (1.0 - p) / 0.25), 0.0, 1.0)



# ------------------------------------- desenho: helpers das assinaturas
## Raio pixel em zigzag duro entre dois pontos.
func _draw_bolt(from_pos: Vector2, to_pos: Vector2, color: Color,
		thickness: float, seed_v: float, jitter: float = 26.0) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	var segs: int = 7
	var dir_v: Vector2 = (to_pos - from_pos).normalized()
	var perp: Vector2 = Vector2(-dir_v.y, dir_v.x)
	for i in segs + 1:
		var t: float = float(i) / float(segs)
		var off: float = 0.0 if i == 0 or i == segs else \
			sin(seed_v + float(i) * 2.9) * jitter * (1.0 - absf(t - 0.5))
		pts.append(from_pos.lerp(to_pos, t) + perp * off)
	_px_polyline(pts, color, thickness)
	_px_polyline(pts, Color(1, 1, 1, color.a * 0.9), maxf(2.0, thickness * 0.36))


## Espada pixel apontando p/ angle: lamina, guarda e cabo.
func _draw_sword(center: Vector2, angle: float, length: float,
		blade: Color, accent: Color) -> void:
	var dir_v: Vector2 = Vector2(cos(angle), sin(angle))
	var perp: Vector2 = Vector2(-dir_v.y, dir_v.x)
	var tip: Vector2 = center + dir_v * length * 0.62
	var base: Vector2 = center - dir_v * length * 0.30
	var half_w: float = maxf(5.0, length * 0.055)
	_px_polygon(PackedVector2Array([
		base + perp * half_w, center + dir_v * length * 0.30 + perp * half_w * 0.8,
		tip, center + dir_v * length * 0.30 - perp * half_w * 0.8,
		base - perp * half_w]), blade)
	_px_line(base, tip - dir_v * length * 0.08, accent, 3.0)
	_px_line(base + perp * length * 0.11, base - perp * length * 0.11, accent, 7.0)
	_px_line(base, center - dir_v * length * 0.52, accent, 8.0)


## Sol pixel com coroa de raios girando.
func _draw_sun(center: Vector2, radius: float, c1: Color, c2: Color,
		p: float, seed_v: float) -> void:
	for i in 12:
		var ang: float = seed_v + p * 1.6 + float(i) * TAU / 12.0
		var inner: Vector2 = center + Vector2(cos(ang), sin(ang)) * radius * 1.08
		var outer: Vector2 = center + Vector2(cos(ang), sin(ang)) \
			* radius * (1.42 if i % 2 == 0 else 1.24)
		_px_line(inner, outer, Color(c1.r, c1.g, c1.b, c1.a * 0.9), 9.0)
	_px_disc(center, radius, Color(c1.r, c1.g, c1.b, c1.a * 0.55))
	_px_disc(center, radius * 0.82, c1)
	_px_disc(center, radius * 0.55, c2)
	_px_disc(center, radius * 0.30, Color(1, 1, 1, c1.a))


## Coluna de chamas pixel subindo do chao.
func _draw_flame_pillar(base: Vector2, height: float, width: float,
		c1: Color, c2: Color, p: float, seed_v: float) -> void:
	var grow: float = ease(clampf(p / 0.35, 0.0, 1.0), -2.0)
	for layer in [[1.0, c1], [0.58, c2], [0.26, Color(1, 1, 1, c1.a)]]:
		var w: float = width * float(layer[0])
		var h: float = height * grow * (0.55 + 0.45 * float(layer[0]))
		var sway: float = sin(seed_v + p * 20.0 + w) * 10.0
		_px_polygon(PackedVector2Array([
			base + Vector2(-w, 0), base + Vector2(-w * 0.55, -h * 0.55),
			base + Vector2(sway, -h), base + Vector2(w * 0.55, -h * 0.55),
			base + Vector2(w, 0)]), layer[1])


func _draw_shape(shape: Dictionary) -> void:
	var kind: String = String(shape["kind"])
	var from_pos: Vector2 = shape["from"]
	var to_pos: Vector2 = shape["to"]
	var dir: float = float(shape["dir"])
	var c1: Color = shape["c1"]
	var c2: Color = shape["c2"]
	var p: float = clampf(float(shape["t"]) / float(shape["life"]), 0.0, 1.0)
	var a: float = _shape_alpha(p)
	var sc: float = float(shape["scale"])
	var seed_v: float = float(shape["seed"])
	c1.a = a
	c2.a = a
	match kind:
		"charge":
			var r: float = lerpf(10.0, 44.0 * sc, p)
			for i in 3:
				var rr: float = r * (1.0 - 0.24 * float(i))
				_px_disc(from_pos, rr, Color(c1.r, c1.g, c1.b, a * (0.30 + 0.22 * float(i))))
			_px_disc(from_pos, r * 0.34, Color(1, 1, 1, a))
			for i in 6: # bracos em espiral convergindo
				var ang: float = seed_v + float(i) * TAU / 6.0 + p * 7.0
				var outer: Vector2 = from_pos + Vector2(cos(ang), sin(ang)) * r * 2.1
				_px_line(outer, from_pos, Color(c1.r, c1.g, c1.b, a * 0.8), 3.5)
			_px_ring(from_pos, r * 1.5, Color(c2.r, c2.g, c2.b, a * 0.9), 4.0, 1.0, p * 5.0, p * 5.0 + TAU * 0.75)
		"beam":
			# Feixe sustentado em camadas: halo, corpo, nucleo branco,
			# aneis de choque viajando e boca de impacto.
			var grow: float = clampf(p / 0.10, 0.0, 1.0)
			var end: Vector2 = from_pos.lerp(to_pos, grow)
			var wobble: float = sin(p * 46.0 + seed_v) * 5.0
			var half: float = (34.0 + wobble) * sc
			var perp: Vector2 = Vector2(0, 1)
			# Corpo em BLOCOS segmentados (v1.4): nada de poligono liso.
			var seg_len: float = 28.0
			var total_len: float = from_pos.distance_to(end)
			var segs: int = maxi(1, int(total_len / seg_len))
			for si in segs:
				var t0: float = float(si) / float(segs)
				var t1: float = float(si + 1) / float(segs)
				var mid: Vector2 = from_pos.lerp(end, (t0 + t1) * 0.5)
				var taper: float = lerpf(0.45, 1.0, t0)
				var jitter: float = sin(seed_v + float(si) * 2.7 + p * 30.0) * 4.0
				for layer in [[1.9, 0.20], [1.25, 0.45], [0.72, 0.85]]:
					var hw: float = half * float(layer[0]) * taper + jitter
					var col: Color = Color(c1.r, c1.g, c1.b, a * float(layer[1]))
					PixelKit.px_rect(self, Rect2(mid.x - seg_len * 0.5,
						mid.y - hw, seg_len + 4.0, hw * 2.0), col)
				var core_hw: float = half * 0.31 * taper
				PixelKit.px_rect(self, Rect2(mid.x - seg_len * 0.5,
					mid.y - core_hw, seg_len + 4.0, core_hw * 2.0),
					Color(1, 1, 1, a * 0.95))
			_px_disc(from_pos, half * 1.05, Color(c1.r, c1.g, c1.b, a * 0.8))
			_px_disc(from_pos, half * 0.55, Color(1, 1, 1, a))
			for i in 4:
				var t_ring: float = fmod(p * 2.6 + float(i) * 0.25, 1.0)
				var ring_pos: Vector2 = from_pos.lerp(end, t_ring)
				var rr2: float = half * lerpf(0.7, 1.7, t_ring)
				_px_ring(ring_pos, rr2, Color(c2.r, c2.g, c2.b, a * 0.75), 4.5, 1.0, -PI * 0.5, PI * 0.5)
			_px_disc(end, half * 1.5, Color(c1.r, c1.g, c1.b, a * 0.55))
			_px_disc(end, half * 0.8, Color(1, 1, 1, a * 0.9))
		"crescent":
			# Onda crescente: lamina em lua viajando ate o alvo.
			var pos: Vector2 = from_pos.lerp(to_pos, ease(p, -1.6))
			var r3: float = 92.0 * sc
			var pts: PackedVector2Array = PackedVector2Array()
			for i in 25:
				var ang2: float = lerpf(-1.25, 1.25, float(i) / 24.0)
				pts.append(pos + Vector2(cos(ang2) * dir, sin(ang2)) * r3)
			for i in range(24, -1, -1):
				var ang3: float = lerpf(-1.25, 1.25, float(i) / 24.0)
				pts.append(pos + Vector2(cos(ang3) * dir, sin(ang3)) * r3 * 0.55
					- Vector2(dir * r3 * 0.30, 0))
			_px_polygon(pts, c1)
			var edge: PackedVector2Array = PackedVector2Array()
			for i in 25:
				var ang4: float = lerpf(-1.25, 1.25, float(i) / 24.0)
				edge.append(pos + Vector2(cos(ang4) * dir, sin(ang4)) * r3)
			_px_polyline(edge, c2, 7.0 * sc)
			_px_polyline(edge, Color(1, 1, 1, a * 0.85), 2.5)
		"spiral", "fusion", "fusion_small", "black_orb", "clones_orb":
			var pos2: Vector2 = from_pos.lerp(to_pos, ease(p, -1.4)) \
				if kind != "clones_orb" else to_pos
			var r4: float = (54.0 if kind in ["fusion", "clones_orb"] else 42.0) * sc
			if kind == "clones_orb":
				# Clones translucidos ao redor + esfera gigante no alvo.
				for i in 5:
					var ang5: float = float(i) * TAU / 5.0 + seed_v
					var clone_pos: Vector2 = to_pos + Vector2(cos(ang5) * 150.0,
						sin(ang5) * 46.0 + 66.0)
					_draw_silhouette(clone_pos, 1.0, dir,
						Color(1.0, 0.62, 0.18, a * 0.55))
			if kind in ["fusion", "fusion_small"]:
				var merge: float = clampf(p / 0.45, 0.0, 1.0)
				var off: Vector2 = Vector2(dir * 66.0 * (1.0 - merge), -34.0 * (1.0 - merge))
				_px_disc(pos2 - off, r4 * 0.62, Color(0.34, 0.78, 1.0, a * 0.9))
				_px_disc(pos2 + off, r4 * 0.62, Color(1.0, 0.18, 0.29, a * 0.9))
				if merge >= 1.0:
					_px_disc(pos2, r4, Color(0.62, 0.24, 1.0, a * 0.92))
					_px_disc(pos2, r4 * 0.55, Color(0.90, 0.75, 1.0, a))
					_px_disc(pos2, r4 * 0.28, Color(1, 1, 1, a))
			else:
				_px_disc(pos2, r4, Color(c1.r, c1.g, c1.b, a * 0.85))
				for i in 3: # bracos da espiral girando
					var base_ang: float = p * 16.0 + float(i) * TAU / 3.0
					var arm: PackedVector2Array = PackedVector2Array()
					for k in 13:
						var tt: float = float(k) / 12.0
						var ang6: float = base_ang + tt * 2.4
						arm.append(pos2 + Vector2(cos(ang6), sin(ang6)) * r4 * tt)
					_px_polyline(arm, Color(1, 1, 1, a * 0.9), 5.0)
				_px_disc(pos2, r4 * 0.30, Color(1, 1, 1, a))
			_px_ring(pos2, r4 * 1.35, Color(c2.r, c2.g, c2.b, a * 0.9), 5.0, 1.0, p * 9.0, p * 9.0 + TAU * 0.8)
		"barrage":
			# Metralhadora: punhos esticados em leque batendo no alvo.
			for i in 9:
				var phase: float = clampf(p * 1.6 - float(i) * 0.07, 0.0, 1.0)
				if phase <= 0.0:
					continue
				var spread: float = (float(i) - 4.0) * 26.0
				var fist: Vector2 = from_pos.lerp(
					to_pos + Vector2(0, spread), ease(phase, -2.0))
				_px_line(from_pos + Vector2(0, spread * 0.25), fist, Color(c1.r, c1.g, c1.b, a * 0.75), 13.0)
				_draw_fist(fist, dir, 1.0, c2)
		"giant_fist", "stone_fist", "stone_fist_big", "charged_fist":
			var fist2: Vector2 = from_pos.lerp(to_pos, ease(p, -2.2))
			var fist_scale: float = (2.6 if kind == "giant_fist"
				else (1.9 if kind == "stone_fist_big" else 1.35)) * sc
			_px_line(from_pos, fist2, Color(c1.r, c1.g, c1.b, a * 0.8), 16.0 * fist_scale * 0.55)
			_draw_fist(fist2, dir, fist_scale,
				Color(0.55, 0.48, 0.42, a) if kind.begins_with("stone") else c2)
			if p > 0.55:
				_px_ring(to_pos, 90.0 * sc * (p - 0.4), Color(c1.r, c1.g, c1.b, a * 0.8), 6.0, 1.0, 0, TAU)
		"tornado", "demon_tornado":
			var base: Vector2 = to_pos + Vector2(0, 92)
			for i in 7:
				var yy: float = base.y - float(i) * 34.0 * sc
				var width: float = lerpf(46.0, 150.0, float(i) / 6.0) * sc
				var sway: float = sin(p * 18.0 + float(i) * 1.1) * 26.0
				_px_ring(Vector2(base.x + sway, yy), width, Color(c1.r, c1.g, c1.b, a * 0.85), 9.0, 1.0, PI * 0.05, PI * 0.95)
				_px_ring(Vector2(base.x - sway, yy - 12), width * 0.8, Color(1, 1, 1, a * 0.7), 5.0, 1.0, PI * 1.05, PI * 1.95)
			if kind == "demon_tornado":
				# Aura demonica: chifres e olhos atras do tornado.
				var head: Vector2 = to_pos + Vector2(0, -150.0 * sc)
				_px_disc(head, 62.0 * sc, Color(0.10, 0.04, 0.20, a * 0.8))
				for side in [-1.0, 1.0]:
					_px_polygon(PackedVector2Array([
						head + Vector2(side * 34, -34) * sc,
						head + Vector2(side * 88, -104) * sc,
						head + Vector2(side * 58, -18) * sc]), Color(c2.r, c2.g, c2.b, a * 0.9))
					_px_disc(head + Vector2(side * 24, -6) * sc, 7.0, Color(1.0, 0.2, 0.3, a))
		"dragon":
			# Dragao de chamas serpenteando ate o alvo.
			var pts2: PackedVector2Array = PackedVector2Array()
			var head_t: float = ease(p, -1.5)
			for i in 33:
				var tt2: float = float(i) / 32.0 * head_t
				var pos3: Vector2 = from_pos.lerp(to_pos, tt2)
				pos3.y += sin(tt2 * 12.0 + seed_v) * 44.0 * (1.0 - tt2 * 0.5)
				pts2.append(pos3)
			_px_polyline(pts2, Color(c1.r, c1.g, c1.b, a * 0.75), 34.0 * sc)
			_px_polyline(pts2, Color(c2.r, c2.g, c2.b, a * 0.95), 17.0 * sc)
			_px_polyline(pts2, Color(1, 1, 1, a * 0.9), 6.0)
			if pts2.size() > 0:
				var head2: Vector2 = pts2[pts2.size() - 1]
				_px_disc(head2, 30.0 * sc, Color(c2.r, c2.g, c2.b, a))
				_px_polygon(PackedVector2Array([
					head2 + Vector2(dir * 18, -16) * sc,
					head2 + Vector2(dir * 74, 0) * sc,
					head2 + Vector2(dir * 18, 16) * sc]), Color(c1.r, c1.g, c1.b, a))
				_px_disc(head2 + Vector2(dir * 8, -8) * sc, 5.0, Color(0.1, 0.05, 0.05, a))
		"shadows":
			# Exercito de sombras com adagas convergindo.
			for i in 6:
				var ang7: float = float(i) * TAU / 6.0 + seed_v
				var start: Vector2 = to_pos + Vector2(cos(ang7) * 260.0,
					sin(ang7) * 60.0 + 80.0)
				var pos4: Vector2 = start.lerp(to_pos + Vector2(0, 66),
					ease(clampf(p * 1.25, 0.0, 1.0), -1.8))
				_draw_silhouette(pos4, 1.15, -signf(cos(ang7)) if cos(ang7) != 0.0 else dir,
					Color(0.08, 0.05, 0.18, a * 0.92))
				_px_line(pos4 + Vector2(0, -52), to_pos, Color(c1.r, c1.g, c1.b, a * 0.8), 4.0)
			_px_ring(to_pos + Vector2(0, 70), 150.0 * sc, Color(c1.r, c1.g, c1.b, a * 0.7), 5.0, 1.0, 0, TAU)
		"shrine", "shrine_cuts_small":
			# Santuario: torii sombrio atras + grade de cortes invisiveis.
			if kind == "shrine":
				var base2: Vector2 = to_pos + Vector2(0, 96)
				var dark: Color = Color(0.08, 0.03, 0.06, a * 0.92)
				draw_rect(Rect2(base2.x - 190 * sc, base2.y - 300 * sc,
					380 * sc, 26 * sc), dark)
				draw_rect(Rect2(base2.x - 150 * sc, base2.y - 252 * sc,
					300 * sc, 18 * sc), dark)
				for side2 in [-1.0, 1.0]:
					draw_rect(Rect2(base2.x + side2 * 140 * sc - 13 * sc,
						base2.y - 300 * sc, 26 * sc, 300 * sc), dark)
				_px_line(Vector2(base2.x - 190 * sc, base2.y - 300 * sc), Vector2(base2.x + 190 * sc, base2.y - 300 * sc), Color(c1.r, c1.g, c1.b, a), 4.0)
			var cut_p: float = clampf((p - 0.18) / 0.6, 0.0, 1.0)
			for i in 7:
				var off2: float = (float(i) - 3.0) * 44.0 * sc
				var len_cut: float = 300.0 * sc * cut_p
				_px_line(to_pos + Vector2(off2 - len_cut * 0.5, -130 * sc), to_pos + Vector2(off2 + len_cut * 0.5, 90 * sc), Color(1, 1, 1, a * 0.95), 3.5)
				_px_line(to_pos + Vector2(-170 * sc, off2 * 0.7 - 20), to_pos + Vector2(170 * sc, off2 * 0.7 - 20), Color(c1.r, c1.g, c1.b, a * 0.85), 3.0)
		"transmutation", "spikes":
			# Circulo de transmutacao no chao + espinhos de pedra.
			var ground: Vector2 = to_pos + Vector2(0, 92)
			_px_ring(ground, 150.0 * sc, Color(c1.r, c1.g, c1.b, a), 5.0, 0.30, 0, TAU)
			_px_ring(ground, 112.0 * sc, Color(c2.r, c2.g, c2.b, a * 0.9), 4.0, 0.30, p * 4.0, p * 4.0 + TAU)
			for i in 6:
				var ang8: float = float(i) * TAU / 6.0 + p * 2.0
				_px_line(ground + Vector2(cos(ang8), sin(ang8) * 0.30) * 112.0 * sc, ground + Vector2(cos(ang8 + 2.1), sin(ang8 + 2.1) * 0.30) * 112.0 * sc, Color(c1.r, c1.g, c1.b, a * 0.8), 4.0)
			var rise: float = ease(clampf(p / 0.4, 0.0, 1.0), -2.0)
			for i in 7:
				var x_off: float = (float(i) - 3.0) * 42.0 * sc
				var spike_h: float = (150.0 - absf(float(i) - 3.0) * 22.0) * sc * rise
				_px_polygon(PackedVector2Array([
					ground + Vector2(x_off - 20 * sc, 0),
					ground + Vector2(x_off, -spike_h),
					ground + Vector2(x_off + 20 * sc, 0)]), Color(0.62, 0.55, 0.48, a))
		"rupture", "rupture_small":
			for i in 9: # rachaduras + fragmentos
				var ang9: float = seed_v + float(i) * TAU / 9.0
				var len_r: float = 170.0 * sc * ease(p, -1.8)
				var mid: Vector2 = to_pos + Vector2(cos(ang9), sin(ang9)) * len_r * 0.55 \
					+ Vector2(sin(seed_v + float(i) * 3.0) * 22.0, 0)
				_px_polyline(PackedVector2Array([to_pos, mid,
					to_pos + Vector2(cos(ang9), sin(ang9)) * len_r]), Color(c1.r, c1.g, c1.b, a), 4.5)
			_px_disc(to_pos, 44.0 * sc * p, Color(c2.r, c2.g, c2.b, a * 0.8))
			_px_disc(to_pos, 20.0 * sc * p, Color(1, 1, 1, a))
		"eclipse":
			_px_disc(to_pos + Vector2(0, -60), 96.0 * sc, Color(0.03, 0.02, 0.08, a * 0.95))
			_px_ring(to_pos + Vector2(0, -60), 104.0 * sc, Color(c1.r, c1.g, c1.b, a), 7.0, 1.0, p * 3.0, p * 3.0 + TAU * 0.85)
			for i in 8:
				var ang10: float = float(i) * TAU / 8.0 + p * 2.0
				_px_line(to_pos + Vector2(cos(ang10), sin(ang10)) * 110.0 * sc
					+ Vector2(0, -60), to_pos + Vector2(cos(ang10), sin(ang10)) * 170.0 * sc
					+ Vector2(0, -60), Color(c1.r, c1.g, c1.b, a * 0.8), 5.0)
		"quake", "quake_small", "impact_ring":
			var ground2: Vector2 = to_pos + Vector2(0, 92)
			for i in 3:
				var rr3: float = (60.0 + float(i) * 70.0) * sc * ease(p, -1.6)
				_px_ring(ground2, rr3, Color(c1.r, c1.g, c1.b, a * (0.95 - 0.25 * float(i))), 8.0, 0.26, 0, TAU)
			for i in 8:
				var x_off2: float = (float(i) - 3.5) * 38.0 * sc
				var rock_h: float = 60.0 * sc * ease(p, -2.0) \
					* (1.0 - absf(float(i) - 3.5) * 0.12)
				_px_polygon(PackedVector2Array([
					ground2 + Vector2(x_off2 - 16, 0),
					ground2 + Vector2(x_off2, -rock_h),
					ground2 + Vector2(x_off2 + 16, 0)]), Color(c2.r, c2.g, c2.b, a * 0.9))
		"air_cannon", "air_cannon_small":
			# Um soco so: canhao de ar em aneis + rachadura de tela.
			for i in 5:
				var t_ring2: float = clampf(p * 1.5 - float(i) * 0.12, 0.0, 1.0)
				if t_ring2 <= 0.0:
					continue
				var ring_pos2: Vector2 = from_pos.lerp(to_pos, t_ring2)
				_px_ring(ring_pos2, lerpf(18.0, 120.0, t_ring2) * sc, Color(1, 1, 1, a * (1.0 - t_ring2 * 0.6)), 7.0, 1.0, -PI * 0.55, PI * 0.55)
			if p > 0.45:
				for i in 7:
					var ang11: float = seed_v + float(i) * TAU / 7.0
					_px_line(to_pos, to_pos + Vector2(cos(ang11), sin(ang11))
						* 210.0 * sc * (p - 0.4), Color(1, 1, 1, a * 0.85), 3.0)
		"silver", "silver_dash":
			# Aura prateada em chamas + rajada de golpes instintivos.
			var aura_base: Vector2 = from_pos + Vector2(0, 92)
			for i in 9:
				var x_off3: float = (float(i) - 4.0) * 17.0
				var flame_h: float = (170.0 - absf(float(i) - 4.0) * 20.0) * sc \
					* (0.85 + 0.3 * sin(p * 22.0 + float(i) * 1.7))
				_px_polygon(PackedVector2Array([
					aura_base + Vector2(x_off3 - 15, 0),
					aura_base + Vector2(x_off3 + sin(p * 18.0 + float(i)) * 12.0,
						-flame_h),
					aura_base + Vector2(x_off3 + 15, 0)]), Color(c1.r, c1.g, c1.b, a * 0.55))
			for i in 7:
				var phase2: float = clampf(p * 1.7 - float(i) * 0.09, 0.0, 1.0)
				if phase2 <= 0.0:
					continue
				var off3: Vector2 = Vector2(sin(seed_v + float(i) * 2.4) * 70.0,
					cos(seed_v + float(i) * 1.9) * 60.0)
				var hit_pos: Vector2 = to_pos + off3 * (1.0 - phase2)
				_px_line(hit_pos - Vector2(dir * 90.0, 30.0), hit_pos, Color(1, 1, 1, a), 6.0)
				_px_disc(hit_pos, 13.0, Color(c2.r, c2.g, c2.b, a))
		"shuriken", "ki_rain":
			for i in 14:
				var fall: float = clampf(p * 1.35 - float(i % 5) * 0.09, 0.0, 1.0)
				if fall <= 0.0:
					continue
				var x_off4: float = (float(i) - 6.5) * 34.0 * sc
				var start2: Vector2 = to_pos + Vector2(x_off4 - dir * 130.0, -330.0)
				var pos5: Vector2 = start2.lerp(to_pos + Vector2(x_off4 * 0.6, 30),
					ease(fall, -1.7))
				if kind == "shuriken":
					for k in 4:
						var ang12: float = p * 24.0 + float(k) * PI * 0.5
						_px_line(pos5, pos5 + Vector2(cos(ang12), sin(ang12)) * 20.0, Color(c1.r, c1.g, c1.b, a), 6.0)
					_px_disc(pos5, 5.0, Color(1, 1, 1, a))
				else:
					_px_line(pos5 - Vector2(dir * 36.0, -64.0), pos5, Color(c1.r, c1.g, c1.b, a * 0.8), 9.0)
					_px_disc(pos5, 11.0, Color(c2.r, c2.g, c2.b, a))
					_px_disc(pos5, 5.0, Color(1, 1, 1, a))
		"ki_orbs", "bio_wave":
			for i in 6:
				var phase3: float = clampf(p * 1.45 - float(i) * 0.08, 0.0, 1.0)
				if phase3 <= 0.0:
					continue
				var spread2: Vector2 = Vector2(0, (float(i) - 2.5) * 34.0)
				var pos6: Vector2 = from_pos.lerp(to_pos + spread2 * 0.7,
					ease(phase3, -1.6))
				pos6.y += sin(phase3 * PI) * (float(i) - 2.5) * 16.0
				_px_disc(pos6, 19.0 * sc, Color(c1.r, c1.g, c1.b, a * 0.85))
				_px_disc(pos6, 9.0 * sc, Color(1, 1, 1, a))
				_px_line(pos6 - Vector2(dir * 52.0, 0), pos6, Color(c1.r, c1.g, c1.b, a * 0.55), 8.0)
		"spin_slash", "blade_dance", "blade_dance_small", "dash_slash", \
				"shadow_dagger", "captain_slash":
			var center2: Vector2 = to_pos
			var count: int = 8 if kind.begins_with("blade") else 4
			for i in count:
				var phase4: float = clampf(p * 1.6 - float(i) * 0.08, 0.0, 1.0)
				if phase4 <= 0.0:
					continue
				var ang13: float = seed_v + float(i) * 1.35 + phase4 * 2.6
				var r5: float = 105.0 * sc
				var pts3: PackedVector2Array = PackedVector2Array()
				for k in 13:
					var aa: float = ang13 + (float(k) / 12.0 - 0.5) * 1.7
					pts3.append(center2 + Vector2(cos(aa) * dir, sin(aa)) * r5)
				_px_polyline(pts3, Color(c1.r, c1.g, c1.b, a * 0.9), 10.0)
				_px_polyline(pts3, Color(1, 1, 1, a * 0.9), 3.5)
		"impact_core_fogo", "impact_core_agua", "impact_core_terra", \
				"impact_core_vento":
			# Nucleo elemental solido do impacto (Rodada 1): forma
			# cheia que nasce grande e encolhe, nao anel de mira.
			var core_r: float = 58.0 * sc \
				* lerpf(0.55, 1.0, ease(clampf(p / 0.30, 0.0, 1.0), -2.0))
			match kind:
				"impact_core_fogo":
					_draw_sun(from_pos, core_r, c1,
						Color.html("#ffd23f"), p, seed_v)
				"impact_core_agua":
					_px_disc(from_pos, core_r,
						Color(c1.r, c1.g, c1.b, a * 0.55))
					_px_disc(from_pos, core_r * 0.72, c1)
					_px_disc(from_pos, core_r * 0.42,
						Color(1, 1, 1, a * 0.95))
					_px_ring(from_pos, core_r * 1.18,
						Color(1, 1, 1, a * 0.8), 6.0)
				"impact_core_terra":
					PixelKit.px_diamond(self, from_pos, core_r * 1.05,
						Color(c1.r, c1.g, c1.b, a * 0.85))
					PixelKit.px_diamond(self, from_pos, core_r * 0.62,
						Color.html("#e8b06a"))
					PixelKit.px_diamond(self, from_pos, core_r * 0.30,
						Color(1, 1, 1, a))
				"impact_core_vento":
					for i in 3:
						var chev_pos: Vector2 = from_pos \
							+ Vector2(dir * (float(i) - 1.0) * core_r * 0.55,
								(float(i) - 1.0) * core_r * 0.30)
						PixelKit.px_chevron(self, chev_pos, core_r * 0.85,
							core_r * 1.25,
							Color(c1.r, c1.g, c1.b,
								a * (0.95 - 0.22 * float(i))), dir)
		"impact_star", "duo_star":
			# Estrela de impacto/fusao: raios duros expandindo e sumindo.
			var star_r: float = (46.0 if kind == "impact_star" else 78.0) \
				* sc * ease(clampf(p / 0.45, 0.0, 1.0), -2.2)
			var rays: int = 8 if kind == "duo_star" else 6
			for i in rays:
				var ang_s: float = seed_v + float(i) * TAU / float(rays) \
					+ (p * 0.9 if kind == "duo_star" else 0.0)
				var len_s: float = star_r * (1.0 if i % 2 == 0 else 0.55)
				_px_line(from_pos, from_pos + Vector2(cos(ang_s), sin(ang_s)) * len_s,
					Color(c1.r, c1.g, c1.b, a * 0.95), 8.0 if i % 2 == 0 else 5.0)
			_px_disc(from_pos, star_r * 0.34, Color(1, 1, 1, a))
			PixelKit.px_diamond(self, from_pos, star_r * 0.42,
				Color(c2.r, c2.g, c2.b, a * 0.9))
		# ---------------- v1.9: assinaturas proprias dos 8 novos
		"mini_sun":
			# Escanoro especial: mini-sol arremessado que cresce no voo.
			var pos_sun: Vector2 = from_pos.lerp(to_pos, ease(p, -1.5))
			pos_sun.y -= sin(p * PI) * 60.0
			_draw_sun(pos_sun, lerpf(24.0, 52.0, p) * sc, c1, c2, p, seed_v)
			_px_line(from_pos, pos_sun, Color(c1.r, c1.g, c1.b, a * 0.4), 14.0)
		"cruel_sun":
			# Escanoro ultimate: o sol do meio-dia DESCE sobre o grupo.
			var sun_pos: Vector2 = Vector2(to_pos.x,
				lerpf(to_pos.y - 300.0 * sc, to_pos.y - 84.0 * sc,
					ease(clampf(p / 0.48, 0.0, 1.0), -1.7)))
			_draw_sun(sun_pos, 82.0 * sc, c1, c2, p, seed_v)
			_px_ring(to_pos + Vector2(0, 92), 190.0 * sc * clampf(p / 0.7, 0.0, 1.0),
				Color(c1.r, c1.g, c1.b, a * 0.9), 9.0, 0.26, 0, TAU)
			for i in 5:
				_draw_flame_pillar(to_pos + Vector2((float(i) - 2.0) * 66.0 * sc, 92),
					104.0 * sc, 26.0 * sc, c1,
					Color.html("#ff6a1a"), p, seed_v + float(i) * 1.7)
		"lightning_blade":
			# Sasuken especial: lamina eletrica + garra de raios no alvo.
			_draw_bolt(from_pos, to_pos, Color(c2.r, c2.g, c2.b, a), 11.0, seed_v)
			for i in 3:
				var off_b: Vector2 = Vector2(0, (float(i) - 1.0) * 44.0 * sc)
				_draw_bolt(to_pos + off_b - Vector2(dir * 110.0, 30.0),
					to_pos + off_b + Vector2(dir * 70.0, -18.0),
					Color(c1.r, c1.g, c1.b, a * 0.9), 7.0, seed_v + float(i) * 2.1, 18.0)
		"spectral_armor":
			# Sasuken ultimate: costelas da armadura espectral atras do
			# heroi + espada gigante cortando o alvo.
			var armor_c: Vector2 = from_pos + Vector2(-dir * 30.0, -40.0)
			for i in 4:
				_px_ring(armor_c, (58.0 + float(i) * 26.0) * sc,
					Color(c1.r, c1.g, c1.b, a * (0.9 - 0.15 * float(i))),
					9.0, 1.12, -PI * 0.55, PI * 0.55)
			_px_disc(armor_c + Vector2(0, -128.0 * sc), 32.0 * sc,
				Color(c1.r, c1.g, c1.b, a * 0.55))
			for side in [-1.0, 1.0]: # olhos da armadura
				_px_disc(armor_c + Vector2(side * 13.0, -132.0 * sc), 6.0,
					Color(1.0, 0.2, 0.3, a))
			var slash_p: float = ease(clampf((p - 0.18) / 0.42, 0.0, 1.0), -2.0)
			if slash_p > 0.0:
				var sword_ang: float = lerpf(-2.2, 0.7, slash_p) * dir
				_draw_sword(to_pos + Vector2(-dir * 40.0, -30.0), sword_ang,
					300.0 * sc, Color(c2.r, c2.g, c2.b, a),
					Color(c1.r, c1.g, c1.b, a))
				_px_line(to_pos + Vector2(-dir * 150.0, -130.0) * sc,
					to_pos + Vector2(dir * 130.0, 90.0) * sc,
					Color(1, 1, 1, a * slash_p), 6.0)
		"full_counter":
			# Meliodo especial: espelho demonico que devolve o golpe.
			var mirror_c: Vector2 = from_pos + Vector2(dir * 70.0, -10.0)
			_px_ring(mirror_c, 86.0 * sc, Color(c2.r, c2.g, c2.b, a), 9.0, 1.15, 0, TAU)
			_px_disc(mirror_c, 74.0 * sc, Color(0.06, 0.10, 0.08, a * 0.72), 1.15)
			PixelKit.px_diamond(self, mirror_c, 34.0 * sc,
				Color(c1.r, c1.g, c1.b, a))
			var counter_p: float = ease(clampf((p - 0.3) / 0.55, 0.0, 1.0), -1.8)
			if counter_p > 0.0:
				var orb_c: Vector2 = mirror_c.lerp(to_pos, counter_p)
				_px_disc(orb_c, 40.0 * sc, Color(c1.r, c1.g, c1.b, a * 0.9))
				_px_disc(orb_c, 18.0 * sc, Color(1, 1, 1, a))
				_px_line(mirror_c, orb_c, Color(c2.r, c2.g, c2.b, a * 0.7), 10.0)
		"sin_fury":
			# Meliodo ultimate: pilar negro-roxo + asas demonicas.
			var base_f: Vector2 = to_pos + Vector2(0, 92)
			for layer in [[104.0, Color(0.10, 0.04, 0.20, a * 0.8)],
					[66.0, Color(c1.r, c1.g, c1.b, a * 0.75)],
					[30.0, Color(c2.r, c2.g, c2.b, a * 0.8)]]:
				var w_f: float = float(layer[0]) * sc
				var h_f: float = 320.0 * sc * ease(clampf(p / 0.38, 0.0, 1.0), -2.0)
				var sway_f: float = sin(seed_v + p * 16.0 + w_f) * 12.0
				_px_polygon(PackedVector2Array([
					base_f + Vector2(-w_f * 0.5, 0),
					base_f + Vector2(-w_f * 0.34, -h_f * 0.6),
					base_f + Vector2(sway_f, -h_f),
					base_f + Vector2(w_f * 0.34, -h_f * 0.6),
					base_f + Vector2(w_f * 0.5, 0)]), layer[1])
			for side in [-1.0, 1.0]: # asas
				_px_polygon(PackedVector2Array([
					to_pos + Vector2(side * 30.0, -120.0) * sc,
					to_pos + Vector2(side * 195.0, -205.0) * sc,
					to_pos + Vector2(side * 165.0, -55.0) * sc,
					to_pos + Vector2(side * 90.0, -110.0) * sc]),
					Color(0.08, 0.03, 0.16, a * 0.9))
			_px_ring(base_f, 180.0 * sc * p, Color(c1.r, c1.g, c1.b, a), 9.0, 0.26, 0, TAU)
		"light_prison":
			# Aizeno especial: gaiola de pilares de luz prendendo o alvo.
			var base_p: Vector2 = to_pos + Vector2(0, 92)
			for i in 5:
				var x_p: float = (float(i) - 2.0) * 52.0 * sc
				var h_p: float = 280.0 * sc * ease(clampf(p / 0.4, 0.0, 1.0), -2.0)
				PixelKit.px_rect(self, Rect2(base_p.x + x_p - 9.0,
					base_p.y - h_p, 18.0, h_p),
					Color(c1.r, c1.g, c1.b, a * 0.75))
				PixelKit.px_rect(self, Rect2(base_p.x + x_p - 3.0,
					base_p.y - h_p, 6.0, h_p), Color(1, 1, 1, a * 0.9))
			_px_ring(base_p, 140.0 * sc, Color(c1.r, c1.g, c1.b, a), 7.0, 0.26, 0, TAU)
			_px_ring(base_p + Vector2(0, -280.0 * sc), 140.0 * sc,
				Color(1, 1, 1, a * 0.8), 6.0, 0.26, 0, TAU)
		"absolute_hypnosis":
			# Aizeno ultimate: espelho da hipnose estilhaca e o caixao
			# negro fecha sobre o grupo com lanças de luz.
			for i in 9: # estilhacos do espelho voando p/ fora
				var ang_m: float = seed_v + float(i) * TAU / 9.0
				var dist_m: float = lerpf(30.0, 230.0, ease(p, -1.6)) * sc
				var shard_c: Vector2 = to_pos + Vector2(cos(ang_m), sin(ang_m)) * dist_m
				_px_polygon(PackedVector2Array([
					shard_c, shard_c + Vector2(cos(ang_m + 0.5), sin(ang_m + 0.5)) * 44.0 * sc,
					shard_c + Vector2(cos(ang_m - 0.5), sin(ang_m - 0.5)) * 44.0 * sc]),
					Color(c1.r, c1.g, c1.b, a * 0.75))
			var close_p: float = ease(clampf((p - 0.15) / 0.42, 0.0, 1.0), -2.0)
			var box_w: float = lerpf(300.0, 196.0, close_p) * sc
			var box_h: float = 300.0 * sc
			var box_c: Vector2 = to_pos + Vector2(0, -40.0)
			PixelKit.px_rect(self, Rect2(box_c.x - box_w * 0.5,
				box_c.y - box_h * 0.5, box_w, box_h),
				Color(0.03, 0.02, 0.08, a * 0.62))
			var frame_c: Color = Color(0.62, 0.24, 1.0, a)
			_px_line(Vector2(box_c.x - box_w * 0.5, box_c.y - box_h * 0.5),
				Vector2(box_c.x + box_w * 0.5, box_c.y - box_h * 0.5), frame_c, 8.0)
			_px_line(Vector2(box_c.x - box_w * 0.5, box_c.y + box_h * 0.5),
				Vector2(box_c.x + box_w * 0.5, box_c.y + box_h * 0.5), frame_c, 8.0)
			_px_line(Vector2(box_c.x - box_w * 0.5, box_c.y - box_h * 0.5),
				Vector2(box_c.x - box_w * 0.5, box_c.y + box_h * 0.5), frame_c, 8.0)
			_px_line(Vector2(box_c.x + box_w * 0.5, box_c.y - box_h * 0.5),
				Vector2(box_c.x + box_w * 0.5, box_c.y + box_h * 0.5), frame_c, 8.0)
			for i in 5: # lanças atravessando o caixao
				var y_l: float = box_c.y + (float(i) - 2.0) * 58.0 * sc
				_px_line(Vector2(box_c.x - box_w * 0.72, y_l),
					Vector2(box_c.x + box_w * 0.72, y_l),
					Color(c2.r, c2.g, c2.b, a * close_p), 5.0)
		"flame_columns":
			# Acer especial: colunas de chamas erupindo no alvo.
			for i in 3:
				_draw_flame_pillar(to_pos + Vector2((float(i) - 1.0) * 78.0 * sc, 92),
					(240.0 - absf(float(i) - 1.0) * 60.0) * sc, 46.0 * sc,
					c1, c2, p, seed_v + float(i) * 2.3)
			_px_ring(to_pos + Vector2(0, 92), 150.0 * sc * p,
				Color(c1.r, c1.g, c1.b, a * 0.9), 8.0, 0.26, 0, TAU)
		"flame_emperor":
			# Acer ultimate: esfera de fogo colossal sobre a cabeca que
			# cai no grupo (diferente do sol radiante do Escanoro: aqui
			# e fogo bruto com coroa de chamas, sem raios retos).
			var grow_e: float = ease(clampf(p / 0.34, 0.0, 1.0), -1.8)
			var slam_e: float = ease(clampf((p - 0.36) / 0.34, 0.0, 1.0), -2.2)
			var emp_c: Vector2 = Vector2(from_pos.x, from_pos.y - 158.0 * sc) \
				.lerp(to_pos + Vector2(0, -60.0), slam_e)
			var emp_r: float = lerpf(26.0, 92.0, grow_e) * sc
			for i in 10:
				var ang_e: float = seed_v + p * 3.0 + float(i) * TAU / 10.0
				var tip_e: Vector2 = emp_c + Vector2(cos(ang_e), sin(ang_e)) * emp_r * 1.35
				_px_polygon(PackedVector2Array([
					emp_c + Vector2(cos(ang_e - 0.3), sin(ang_e - 0.3)) * emp_r * 0.9,
					tip_e,
					emp_c + Vector2(cos(ang_e + 0.3), sin(ang_e + 0.3)) * emp_r * 0.9]),
					Color(c1.r, c1.g, c1.b, a * 0.9))
			_px_disc(emp_c, emp_r, Color(c1.r, c1.g, c1.b, a * 0.9))
			_px_disc(emp_c, emp_r * 0.68, c2)
			_px_disc(emp_c, emp_r * 0.36, Color(1, 1, 1, a))
			if slam_e > 0.6:
				_px_ring(to_pos + Vector2(0, 92), 210.0 * sc * slam_e,
					Color(c1.r, c1.g, c1.b, a), 10.0, 0.26, 0, TAU)
		"requip_blades":
			# Erzana especial: espadas orbitam e convergem no alvo.
			for i in 6:
				var ang_r: float = seed_v + p * 5.0 + float(i) * TAU / 6.0
				var dist_r: float = lerpf(150.0, 36.0, ease(p, -1.7)) * sc
				var sword_c: Vector2 = to_pos + Vector2(cos(ang_r), sin(ang_r) * 0.72) * dist_r
				_draw_sword(sword_c, ang_r + PI, 104.0 * sc,
					Color(0.92, 0.95, 1.0, a), Color(c1.r, c1.g, c1.b, a))
		"queen_armor":
			# Erzana ultimate: roda de espadas da rainha + asas de luz.
			for side in [-1.0, 1.0]:
				_px_polygon(PackedVector2Array([
					to_pos + Vector2(side * 24.0, -110.0) * sc,
					to_pos + Vector2(side * 215.0, -220.0) * sc,
					to_pos + Vector2(side * 185.0, -65.0) * sc,
					to_pos + Vector2(side * 80.0, -120.0) * sc]),
					Color(c2.r, c2.g, c2.b, a * 0.55))
			for i in 12:
				var ang_q: float = seed_v + p * 2.2 + float(i) * TAU / 12.0
				var dist_q: float = lerpf(196.0, 112.0, ease(p, -1.6)) * sc
				var sword_q: Vector2 = to_pos + Vector2(cos(ang_q), sin(ang_q)) * dist_q
				_draw_sword(sword_q, ang_q + PI, 108.0 * sc,
					Color(0.92, 0.95, 1.0, a), Color(c1.r, c1.g, c1.b, a))
			_px_ring(to_pos, 150.0 * sc, Color(c1.r, c1.g, c1.b, a * 0.85),
				7.0, 1.0, p * 3.0, p * 3.0 + TAU * 0.85)
		"lightning_rush":
			# Killuo especial: avanco eletrico em zigzag + garras.
			for i in 3:
				var off_r: Vector2 = Vector2(0, (float(i) - 1.0) * 40.0 * sc)
				_draw_bolt(from_pos + off_r, to_pos + off_r * 0.6,
					Color(c1.r, c1.g, c1.b, a * (0.95 - 0.25 * float(i))),
					8.0, seed_v + float(i) * 1.9, 34.0)
			for i in 4:
				var y_c: float = (float(i) - 1.5) * 34.0 * sc
				_px_line(to_pos + Vector2(-dir * 90.0, y_c - 26.0),
					to_pos + Vector2(dir * 80.0, y_c + 20.0),
					Color(1, 1, 1, a), 6.0)
		"thunder_god":
			# Killuo ultimate: nuvem de tempestade + raios verticais
			# caindo em sequencia no alvo.
			var cloud_c: Vector2 = to_pos + Vector2(0, -262.0 * sc)
			for i in 5:
				_px_disc(cloud_c + Vector2((float(i) - 2.0) * 62.0 * sc,
					sin(seed_v + float(i)) * 14.0), 52.0 * sc,
					Color(0.10, 0.12, 0.24, a * 0.92), 0.62)
			for i in 3:
				var strike_p: float = clampf(p * 1.7 - float(i) * 0.28, 0.0, 1.0)
				if strike_p <= 0.0:
					continue
				var x_t: float = (float(i) - 1.0) * 76.0 * sc
				_draw_bolt(cloud_c + Vector2(x_t, 26.0),
					to_pos + Vector2(x_t * 0.5, 80.0),
					Color(c1.r, c1.g, c1.b, a * strike_p), 13.0,
					seed_v + float(i) * 3.1, 30.0)
			_px_ring(to_pos + Vector2(0, 92), 170.0 * sc * p,
				Color(c1.r, c1.g, c1.b, a * 0.9), 8.0, 0.26, 0, TAU)
		"anti_magic_cut":
			# Astaro especial: corte negro de borda vermelha que apaga
			# a magia (anel colorido encolhendo e quebrando em losangos).
			var null_r: float = lerpf(150.0, 30.0, ease(p, -1.6)) * sc
			_px_ring(to_pos, null_r, Color(0.62, 0.24, 1.0, a * 0.8),
				6.0, 1.0, p * 6.0, p * 6.0 + TAU * 0.8)
			var cut_pts: PackedVector2Array = PackedVector2Array()
			for i in 21:
				var ang_a: float = lerpf(-1.3, 1.3, float(i) / 20.0)
				cut_pts.append(to_pos + Vector2(cos(ang_a) * dir, sin(ang_a)) * 118.0 * sc)
			_px_polyline(cut_pts, Color(0.04, 0.03, 0.06, a), 30.0 * sc)
			_px_polyline(cut_pts, Color(c2.r, c2.g, c2.b, a), 7.0)
			for i in 6:
				var ang_d: float = seed_v + float(i) * TAU / 6.0
				PixelKit.px_diamond(self, to_pos + Vector2(cos(ang_d), sin(ang_d))
					* null_r, 13.0 * sc, Color(0.62, 0.24, 1.0, a * 0.85))
		"inner_demon":
			# Astaro ultimate: demonio interior -- asa negra, olho
			# vermelho e X de espada negra gigante no grupo.
			for side in [-1.0, 1.0]:
				_px_polygon(PackedVector2Array([
					from_pos + Vector2(side * 20.0, -90.0) * sc,
					from_pos + Vector2(side * 178.0, -215.0) * sc,
					from_pos + Vector2(side * 155.0, -36.0) * sc,
					from_pos + Vector2(side * 70.0, -100.0) * sc]),
					Color(0.04, 0.03, 0.07, a * 0.84))
			_px_disc(from_pos + Vector2(dir * 26.0, -118.0 * sc), 9.0,
				Color(1.0, 0.12, 0.2, a))
			var x_p: float = ease(clampf((p - 0.15) / 0.42, 0.0, 1.0), -2.0)
			if x_p > 0.0:
				for diag in [[Vector2(-118, -128), Vector2(118, 92)],
						[Vector2(118, -128), Vector2(-118, 92)]]:
					_px_line(to_pos + (diag[0] as Vector2) * sc,
						to_pos + (diag[1] as Vector2) * sc,
						Color(0.04, 0.03, 0.06, a * x_p), 34.0 * sc)
					_px_line(to_pos + (diag[0] as Vector2) * sc,
						to_pos + (diag[1] as Vector2) * sc,
						Color(c2.r, c2.g, c2.b, a * x_p), 7.0)
			_px_ring(to_pos + Vector2(0, 92), 190.0 * sc * p,
				Color(c2.r, c2.g, c2.b, a * 0.85), 8.0, 0.26, 0, TAU)
		_:
			_px_disc(to_pos, 60.0 * sc * p, Color(c1.r, c1.g, c1.b, a * 0.8))


func _draw_fist(pos: Vector2, dir: float, fist_scale: float, color: Color) -> void:
	var r: float = 26.0 * fist_scale
	_px_disc(pos, r, color)
	for i in 4: # dedos
		_px_disc(pos + Vector2(dir * r * 0.82,
			(float(i) - 1.5) * r * 0.48), r * 0.34, color)
	_px_ring(pos, r * 0.72, Color(0.25, 0.12, 0.08, color.a * 0.55), 3.5, 1.0, -1.1, 1.1)


func _draw_silhouette(feet: Vector2, sil_scale: float, dir: float,
		color: Color) -> void:
	# Figura humanoide simples (clone/sombra): cabeca, tronco, pernas.
	var h: float = 118.0 * sil_scale
	_px_disc(feet + Vector2(0, -h), 15.0 * sil_scale, color)
	_px_polygon(PackedVector2Array([
		feet + Vector2(-17, -h + 12) * sil_scale,
		feet + Vector2(17, -h + 12) * sil_scale,
		feet + Vector2(11, -h * 0.42) * sil_scale,
		feet + Vector2(-11, -h * 0.42) * sil_scale]), color)
	for side in [-1.0, 1.0]:
		_px_line(feet + Vector2(side * 8, -h * 0.42) * sil_scale, feet + Vector2(side * 15, 0) * sil_scale, color, 11.0 * sil_scale)
		_px_line(feet + Vector2(side * 14, -h + 22) * sil_scale, feet + Vector2(dir * 34, -h * 0.55) * sil_scale, color, 9.0 * sil_scale)
	_px_disc(feet + Vector2(dir * 6, -h - 2) * sil_scale, 3.2, Color(1.0, 0.25, 0.3, color.a))


# ---------------------------------------------------------- VFX pixel (v1.4)
## Toda forma do VFX cai na grade de 4px: disco/anel/linha/poligono
## escalonados, sem circulo liso brigando com o sprite pixelado.
func _px_disc(center: Vector2, radius: float, color: Color,
		squash_y: float = 1.0) -> void:
	PixelKit.px_disc(self, center, radius, color, squash_y)


func _px_ring(center: Vector2, radius: float, color: Color,
		thickness: float = 4.0, squash_y: float = 1.0,
		arc_from: float = 0.0, arc_to: float = TAU) -> void:
	PixelKit.px_ring(self, center, radius, color, thickness, squash_y,
		arc_from, arc_to)


func _px_line(from_pos: Vector2, to_pos: Vector2, color: Color,
		thickness: float = 4.0) -> void:
	PixelKit.px_line(self, from_pos, to_pos, color, thickness)


func _px_polyline(points: PackedVector2Array, color: Color,
		thickness: float = 4.0) -> void:
	PixelKit.px_polyline(self, points, color, thickness)


func _px_polygon(points: PackedVector2Array, color: Color) -> void:
	PixelKit.px_polygon(self, points, color)
