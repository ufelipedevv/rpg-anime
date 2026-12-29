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
const PixelFont = preload("res://src/ui/pixel_font_data.gd")
const PixelKit = preload("res://src/ui/pixel_kit.gd")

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
		# Tag + numero em duas linhas sem sobrepor (reauditoria v1.6).
		label.add_theme_constant_override("line_spacing", 8)
		if PixelFont.display() != null:
			label.add_theme_font_override("font", PixelFont.display())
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


func damage_number(pos: Vector2, amount: int, crit: bool,
		tag: String = "", tag_color: Color = Color.WHITE) -> void:
	var slot: Dictionary = {}
	for entry in _damage_labels:
		if float(entry["life"]) <= 0.0:
			slot = entry
			break
	if slot.is_empty():
		slot = _damage_labels[0]
	var label: Label = slot["label"]
	# Pop-up neo-fantasy: CRITICO/FRAQUEZA/RESISTENCIA sobre o numero.
	label.text = (tag + "\n" if tag != "" else "") \
		+ (("%d!" % amount) if crit else str(amount))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",
		32 if crit else (24 if tag != "" else 26))
	label.add_theme_color_override("font_color",
		Color.html("#ffd23f") if crit else (tag_color if tag != "" else Color(1, 1, 1)))
	slot["pos"] = pos + Vector2(_rng.randf_range(-14.0, 14.0), -10.0)
	# Posiciona ja no spawn: sem isso o label aparece 1 frame no canto (0,0).
	label.size = label.get_minimum_size()
	label.position = (slot["pos"] as Vector2) - label.size * 0.5
	label.visible = true
	slot["vel"] = Vector2(_rng.randf_range(-30.0, 30.0), -150.0)
	slot["life"] = 0.85
	slot["max_life"] = 0.85
	label.pivot_offset = label.size * 0.5
	label.scale = Vector2.ONE * (1.25 if crit else 1.0)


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
	if _shapes.size() > 40:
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
	_add_shape("charge", pos, pos, dir, c1, c2, duration,
		1.35 if kind == "ultimate" else 0.9)
	aura_burst(pos + Vector2(0, 60), c1, 18 if kind == "ultimate" else 10)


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
				"shadow_dagger", "blade_dance", "blade_dance_small":
			for t in targets:
				_add_shape(style, from_pos, t, dir, c1, c2,
					0.62 if kind == "ultimate" else 0.48, power_scale)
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
	burst(center, c1, 16, 320.0, 5.5, 0.5)
	sparks(center, c2, 10, 580.0)


## Rastro do basico na assinatura do personagem (leve).
func basic_signature(hero_id: String, pos: Vector2, dir: float) -> void:
	var sig: Dictionary = signature_for(hero_id)
	var c1: Color = Color.html(String(sig["c1"]))
	slash(pos, dir, c1, 1, "fisico")
	sparks(pos, c1, 7, 520.0)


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
	var cut_scale: float = float(maxi(1, int(round(sprite_scale))) * 3) # close-up (v1.6)
	# Personagem alto nao corta a cabeca no letterbox (v1.7): encolhe
	# o close-up so o necessario p/ caber na altura util da tela.
	var view_h: float = size.y if size.y > 0.0 else get_viewport_rect().size.y
	if axis.y * cut_scale > view_h * 0.84 and axis.y > 0.0:
		cut_scale = view_h * 0.84 / axis.y
	_cutin_sprite.scale = Vector2.ONE * cut_scale
	# Padrao pixel denso (v1.3): sprite grosso suaviza, denso fica nitido.
	_cutin_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST # v1.4: sem borrao
	_cutin_sprite.flip_h = flip
	_cutin_sprite.modulate = Color(1, 1, 1)
	if frames != null and frames.has_animation("ultimate"):
		_cutin_sprite.play("ultimate")
	_cutin_title.text = technique.to_upper()
	_cutin_title.add_theme_font_size_override("font_size",
		32 if technique.length() <= 18 else 24)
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
	label.add_theme_font_size_override("font_size", clampi(int(round(float(font_size) * 0.90 / 8.0)) * 8, 24, 40))
	label.add_theme_color_override("font_color", color)
	slot["pos"] = pos + Vector2(0, -60)
	label.size = label.get_minimum_size()
	label.position = (slot["pos"] as Vector2) - label.size * 0.5
	# Texto de dano nunca sai da tela nas bordas (v1.7).
	var view_w: float = get_viewport_rect().size.x
	label.position.x = clampf(label.position.x, 8.0,
		maxf(8.0, view_w - label.size.x - 8.0))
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


## Camera da ultimate (v1.6) escala arena+VFX; o cut-in compensa a
## transformacao p/ continuar em coordenadas de tela (splash legivel).
func set_camera_counter(zoom: float, parent_pos: Vector2, center: Vector2) -> void:
	if _cutin_root == null:
		return
	_cutin_root.pivot_offset = center
	_cutin_root.scale = Vector2.ONE / maxf(zoom, 0.01)
	_cutin_root.position = -parent_pos / maxf(zoom, 0.01)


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
	var sprite_x: float = lerpf(-340.0, view.x * 0.27, k)
	if flip:
		sprite_x = view.x - sprite_x
	_cutin_sprite.position = Vector2(sprite_x, view.y * 0.94)
	if _cutin_shadow != null and _cutin_shadow.visible:
		_cutin_shadow.position = Vector2(sprite_x - 280.0, view.y * 0.86 - 520.0)
	_cutin_band.position = Vector2(0, view.y * 0.68)
	_cutin_band.size = Vector2(view.x * k, 112)
	# Titulo do lado oposto ao sprite (inimigo entra pela direita).
	var title_x: float = view.x * 0.06 if flip else view.x * 0.42
	_cutin_title.position = Vector2(title_x, view.y * 0.695)
	_cutin_title.modulate.a = k
	_cutin_subtitle.position = Vector2(title_x + 4, view.y * 0.695 + 58)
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
	for i in range(_shapes.size() - 1, -1, -1):
		_shapes[i]["t"] = float(_shapes[i]["t"]) + delta
		if float(_shapes[i]["t"]) >= float(_shapes[i]["life"]):
			_shapes.remove_at(i)
		dirty = true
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
			_px_line(Vector2(x, y), Vector2(x + 130.0, y), Color(1, 1, 1, 0.35), 3.0)
	for shape in _shapes:
		_draw_shape(shape)
	if _flash_alpha > 0.003:
		draw_rect(Rect2(Vector2.ZERO, view),
			Color(_flash_color.r, _flash_color.g, _flash_color.b, _flash_alpha))


# ------------------------------------------------ desenho das assinaturas
func _shape_alpha(p: float) -> float:
	return clampf(minf(p / 0.12, (1.0 - p) / 0.25), 0.0, 1.0)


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
