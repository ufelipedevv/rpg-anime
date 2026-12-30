extends Control
const PixelKit = preload("res://src/ui/pixel_kit.gd")
const BattleScenarios = preload("res://src/ui/battle_scenarios.gd")
## Cenário da arena anime desenhado por código (v0.2 — nada de fundo preto).
##
## Céu em degradê com sol/lua, nuvens, montanhas em camadas, arquibancada
## em arco com torcida, pilares com braseiros, plataforma de pedra em
## perspectiva com círculo central, brilho central e vinheta.
##
## Performance (moto g05): a geometria é pré-computada (arrays) e o _draw
## estático só roda em resize/troca de variante. As partículas ambiente são
## um filho minúsculo (~26 pontinhos) que redesenha sozinho. Sem shader.
##
## Variantes de tom por tela: "batalha" (pôr do sol), "hub" (entardecer
## azul), "escolha" (amanhecer), "invocacao" (noite roxa), "colecao"
## (azul profundo). Uso: var bg = ArenaBackground.new(); bg.set_variant("hub")

const PALETTES: Dictionary = {
	"batalha": {
		"sky": ["#1a2560", "#4a2c7d", "#a03d72", "#ff8a52"],
		"sun": "#ffd98a", "sun_core": "#fff3d6", "sun_y": 0.40, "sun_r": 0.155,
		"cloud": "#2c2158", "cloud_lit": "#ff9a7a",
		"mount_far": "#4a3577", "mount_near": "#2a2150",
		"stand": ["#3a2c66", "#463572", "#33265c", "#4f3c7d", "#2c2050"],
		"wall": "#241b45", "banner": ["#ff8c2e", "#3fa7ff", "#ff5a7a", "#43d17c"],
		"stone": "#6b5a7d", "stone_light": "#9a86ad", "stone_dark": "#463a5c",
		"accent": "#ffb02e", "mote": "#ffd9a0",
	},
	"hub": {
		"sky": ["#0e1a44", "#24356e", "#5a3a7d", "#e06a5a"],
		"sun": "#ffc98a", "sun_core": "#ffe9c9", "sun_y": 0.42, "sun_r": 0.13,
		"cloud": "#1f2a5c", "cloud_lit": "#f08a7a",
		"mount_far": "#3d3170", "mount_near": "#221c4a",
		"stand": ["#322a5e", "#3c3270", "#2c2454", "#443874", "#261e4a"],
		"wall": "#1e1840", "banner": ["#3fa7ff", "#ffb02e", "#43d17c", "#ff5a7a"],
		"stone": "#60547a", "stone_light": "#8d7fa8", "stone_dark": "#3e3558",
		"accent": "#3fa7ff", "mote": "#bcd8ff",
	},
	"escolha": {
		"sky": ["#123a5e", "#1f5a7d", "#3a8a8a", "#ffb36b"],
		"sun": "#ffe3a3", "sun_core": "#fff8e0", "sun_y": 0.38, "sun_r": 0.14,
		"cloud": "#1d4a66", "cloud_lit": "#ffd0a0",
		"mount_far": "#2e5a6e", "mount_near": "#1a3a52",
		"stand": ["#27506b", "#2f5c7a", "#22465f", "#37688a", "#1d3d54"],
		"wall": "#17334a", "banner": ["#ffb02e", "#ff5a7a", "#43d17c", "#3fa7ff"],
		"stone": "#5f7086", "stone_light": "#93a7ba", "stone_dark": "#3c4c61",
		"accent": "#ffb02e", "mote": "#ffe6bb",
	},
	"invocacao": {
		"sky": ["#0a0a2e", "#22104e", "#471a6e", "#8a2a6e"],
		"sun": "#e8dcff", "sun_core": "#ffffff", "sun_y": 0.30, "sun_r": 0.105,
		"cloud": "#1c1145", "cloud_lit": "#b45cff",
		"mount_far": "#33195e", "mount_near": "#1c0f3d",
		"stand": ["#2c1854", "#371f66", "#261448", "#3f2674", "#201040"],
		"wall": "#180c36", "banner": ["#b45cff", "#f5b921", "#3fa7ff", "#ff5a7a"],
		"stone": "#554a78", "stone_light": "#8478ab", "stone_dark": "#382f57",
		"accent": "#b45cff", "mote": "#d9c2ff",
	},
	"capitulo": {
		"sky": ["#0d2a3a", "#14505e", "#2e7d6e", "#ffb36b"],
		"sun": "#ffe3a3", "sun_core": "#fff8e0", "sun_y": 0.36, "sun_r": 0.135,
		"cloud": "#123a4a", "cloud_lit": "#ffd0a0",
		"mount_far": "#1e4a52", "mount_near": "#122e3a",
		"stand": ["#1d4450", "#245260", "#193a46", "#2c5e6c", "#152e3a"],
		"wall": "#10262e", "banner": ["#ffb02e", "#43d17c", "#ff5a7a", "#3fa7ff"],
		"stone": "#5a6e66", "stone_light": "#8ba396", "stone_dark": "#3a4a44",
		"accent": "#43d17c", "mote": "#d9ffd9",
	},
	"torre": {
		"sky": ["#05081f", "#101a44", "#24356e", "#4a3a7d"],
		"sun": "#dfe8ff", "sun_core": "#ffffff", "sun_y": 0.26, "sun_r": 0.095,
		"cloud": "#0e1638", "cloud_lit": "#8aa8e0",
		"mount_far": "#1c2a5e", "mount_near": "#101a3d",
		"stand": ["#1a2450", "#212c60", "#161e44", "#28346e", "#121838"],
		"wall": "#0d1330", "banner": ["#f5b921", "#b45cff", "#3fa7ff", "#ff5a7a"],
		"stone": "#4a5478", "stone_light": "#7787b0", "stone_dark": "#2e3654",
		"accent": "#f5b921", "mote": "#ffe9b0",
	},
	"chefao": {
		"sky": ["#160a1e", "#2e0f2e", "#5e1a3a", "#c94a3a"],
		"sun": "#ffb08a", "sun_core": "#ffe0c9", "sun_y": 0.38, "sun_r": 0.15,
		"cloud": "#200e2c", "cloud_lit": "#ff8a6a",
		"mount_far": "#3d1a3d", "mount_near": "#24102a",
		"stand": ["#33163d", "#3f1c4a", "#2a1233", "#4a2254", "#200e29"],
		"wall": "#1a0b21", "banner": ["#ff4a4a", "#f5b921", "#b45cff", "#ff8c2e"],
		"stone": "#5e4a5e", "stone_light": "#8d728d", "stone_dark": "#3d2e3d",
		"accent": "#ff4a4a", "mote": "#ffb0a0",
	},
	"colecao": {
		"sky": ["#0c1838", "#1a2c5e", "#2c447d", "#5a5a8a"],
		"sun": "#dfe8ff", "sun_core": "#ffffff", "sun_y": 0.32, "sun_r": 0.10,
		"cloud": "#16224c", "cloud_lit": "#8aa8e0",
		"mount_far": "#2c3a6e", "mount_near": "#1a244c",
		"stand": ["#26325e", "#2f3c70", "#212c54", "#36467d", "#1c264a"],
		"wall": "#161f40", "banner": ["#3fa7ff", "#43d17c", "#ffb02e", "#b45cff"],
		"stone": "#556284", "stone_light": "#8494b5", "stone_dark": "#38425e",
		"accent": "#3fa7ff", "mote": "#c2d4ff",
	},
}

var _variant: String = "batalha"
# Cenario de batalha (v1.7): "" = arena classica da variante de paleta.
var _scenario: String = ""
var _scenario_floor: int = 0 # andar da Torre (cor das runas)
var _scenario_boss: String = "" # chefao (cor do cristal do trono)
var _stars: Array = [] # {pos:Vector2 (0..1), r, a}
var _crowd: Array = [] # {angle, tier, color, r}
var _clouds: Array = [] # {x, y, s} em frações da tela
var _motes: Control = null
# Cenario externo MUGEN (v1.9): definicao validada + texturas
# carregadas. Vazio = cenario procedural de sempre.
var _external: Dictionary = {}
var _external_textures: Array = [] # Texture2D por camada (null=erro)
var _anim_layer: Control = null
static var _texture_cache: Dictionary = {}

static var _glow_texture: Texture2D = null
static var _vignette_texture: Texture2D = null


## Partículas ambiente leves com MODO por cenario (v1.9): poeira de
## luz, brasas, esporos, cinzas, petalas, neve, nevoa arrastando e
## runas piscando. Um filho so, redesenha a si mesmo a 20 Hz, no
## maximo 36 pontinhos -- custo baixo no moto g05 e zero redraw do
## cenario estatico. Fica atras dos sprites (filho do fundo).
class Motes:
	extends Control
	var color: Color = Color(1, 0.85, 0.6)
	var mode: String = "poeira"
	var points: Array = []
	var _t: float = 0.0
	var _redraw_acc: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_rebuild(26)

	func configure(new_color: Color, new_mode: String,
			count: int) -> void:
		color = new_color
		if new_mode != mode or count != points.size():
			mode = new_mode
			_rebuild(count)
		queue_redraw()

	func _rebuild(count: int) -> void:
		points.clear()
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = 777 + mode.hash() % 10000
		for i in clampi(count, 0, 36):
			points.append({
				"x": rng.randf(), "y": rng.randf(),
				"speed": rng.randf_range(0.008, 0.025),
				"drift": rng.randf_range(0.4, 1.4),
				"phase": rng.randf_range(0.0, TAU),
				"r": rng.randf_range(1.4, 3.2),
			})

	func _process(delta: float) -> void:
		_t += delta
		# Poeira ambiente a 20 Hz basta (menos redraw no moto g05).
		_redraw_acc += delta
		if _redraw_acc >= 0.05:
			_redraw_acc = 0.0
			queue_redraw()

	func _draw() -> void:
		if size.x <= 0.0:
			return
		for p in points:
			var phase: float = float(p["phase"])
			var speed: float = float(p["speed"])
			var x: float = float(p["x"])
			var y: float = float(p["y"])
			var sway: float = sin(_t * float(p["drift"]) + phase)
			var twinkle: float = 0.35 + 0.4 * (0.5 + 0.5
				* sin(_t * 2.0 + phase * 3.0))
			var w_px: float = 4.0
			var h_px: float = 4.0
			match mode:
				"brasa": # sobe rapido, pisca forte, encolhe no topo
					y = fmod(y - _t * speed * 2.6, 1.0)
					x += sway * 0.02
					twinkle = 0.45 + 0.55 * absf(sin(_t * 5.0 + phase))
				"esporo": # sobe devagar balancando (Celus)
					y = fmod(y - _t * speed * 0.7, 1.0)
					x += sway * 0.03
				"cinza": # cai devagar, cinza (Gokun Negro / guardiao)
					y = fmod(y + _t * speed * 0.9, 1.0)
					x += sway * 0.015
					twinkle *= 0.8
				"petala": # cai girando de lado (cidade suspensa/dojo)
					y = fmod(y + _t * speed * 1.1, 1.0)
					x += sway * 0.045
					w_px = 8.0 if sway > 0.0 else 4.0
				"neve": # cai reto e lento (noite profunda da Torre)
					y = fmod(y + _t * speed * 0.8, 1.0)
					x += sway * 0.008
					twinkle = 0.55 + 0.3 * sin(_t + phase)
				"nevoa": # faixas largas arrastando na horizontal
					x = fmod(x + _t * speed * 0.55, 1.15) - 0.07
					y = 0.52 + fmod(y, 0.30)
					w_px = 44.0
					h_px = 8.0
					twinkle = 0.10 + 0.06 * sin(_t * 0.7 + phase)
				"runa": # losanguinhos quase parados, piscando
					y = fmod(y - _t * speed * 0.25, 1.0)
					x += sway * 0.006
					twinkle = 0.25 + 0.65 * pow(0.5 + 0.5
						* sin(_t * 1.6 + phase * 2.0), 2.0)
				_: # poeira de luz subindo (classica/capitulos)
					y = fmod(y - _t * speed, 1.0)
					x += sway * 0.012
			if y < 0.0:
				y += 1.0
			if x < 0.0:
				x += 1.0
			var c: Color = color
			c.a = twinkle * clampf(1.0 - absf(y - 0.55) * 1.4,
				0.15, 1.0)
			if mode == "runa":
				PixelKit.px_diamond(self,
					Vector2(x * size.x, y * size.y), 6.0, c)
			else:
				draw_rect(Rect2(PixelKit.snap(x * size.x),
					PixelKit.snap(y * size.y), w_px, h_px), c)


## Elemento animado de cenario externo (cachoeira, portal, chama):
## spritesheet horizontal, redesenha SO o seu retangulo no fps da
## definicao (<= 10). Sem ele, cenario externo e 100% estatico.
class AnimLayer:
	extends Control
	var texture: Texture2D = null
	var frame_w: int = 64
	var frame_h: int = 64
	var frames: int = 1
	var fps: float = 8.0
	var pos_frac: Vector2 = Vector2(0.5, 0.45)
	var draw_scale: float = 2.0
	var _t: float = 0.0
	var _frame: int = -1

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _process(delta: float) -> void:
		_t += delta
		var current: int = int(_t * fps) % maxi(1, frames)
		if current != _frame:
			_frame = current
			queue_redraw()

	func _draw() -> void:
		if texture == null or size.x <= 0.0:
			return
		var dest: Rect2 = Rect2(
			Vector2(pos_frac.x * size.x, pos_frac.y * size.y)
			- Vector2(frame_w, frame_h) * draw_scale * 0.5,
			Vector2(frame_w, frame_h) * draw_scale)
		draw_texture_rect_region(texture, dest,
			Rect2(_frame * frame_w, 0, frame_w, frame_h))


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_to_group("arena_background")
	_build_scatter()
	_motes = Motes.new()
	add_child(_motes)
	_apply_mote_color()
	resized.connect(queue_redraw)


func set_variant(variant_name: String) -> void:
	# Alias historico: o capitulo 3 gravava "chefão" e a paleta nunca
	# aplicava (a chave e "chefao"). Aceita os dois, sempre.
	if variant_name == "chefão":
		variant_name = "chefao"
	if PALETTES.has(variant_name):
		_variant = variant_name
	_apply_mote_color()
	queue_redraw()


## Cenario pixel da batalha (catalogo em battle_scenarios.gd). Id fora
## do catalogo ou "arena_classica" = arena classica da variante.
## floor_number/boss_id so colorem Torre (runas/cristal do chefao).
func set_scenario(scenario_id: String, floor_number: int = 0,
		boss_id: String = "") -> void:
	# Cenario externo registrado (aprovado pelo gerente): entra pelo
	# mesmo caminho dos procedurais, sem a UI precisar saber.
	if BattleScenarios.EXTERNAL_STAGES.has(scenario_id):
		set_external_stage(BattleScenarios.EXTERNAL_STAGES[scenario_id])
		return
	clear_external_stage()
	var previous: String = _scenario
	_scenario = scenario_id if BattleScenarios.is_scenario(scenario_id) else ""
	_scenario_floor = floor_number
	_scenario_boss = boss_id
	_apply_mote_color()
	queue_redraw()
	# Transicao de cenario (v1.9): quando ja esta na arvore e o
	# cenario muda (ex.: subir de andar/faixa na Torre), o fundo
	# entra em fade curto em vez de trocar seco. Na criacao da tela
	# quem faz a transicao e o wipe/fade da UI (sem dobrar efeito).
	if is_inside_tree() and previous != "" and previous != _scenario:
		modulate.a = 0.25
		var tween: Tween = create_tween()
		tween.tween_property(self, "modulate:a", 1.0, 0.30) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func scenario() -> String:
	if not _external.is_empty():
		return String(_external.get("id", "externo"))
	return _scenario if _scenario != "" else BattleScenarios.CLASSIC


## Liga um cenario externo MUGEN como fundo de batalha (formato em
## battle_scenarios.gd). Valida, carrega texturas com cache e
## orcamento de tamanho; definicao invalida ou textura faltando
## devolve false e mantem o fundo atual (nunca quebra a batalha).
func set_external_stage(def: Dictionary) -> bool:
	var errors: Array = BattleScenarios.validate_external_stage(def)
	if not errors.is_empty():
		push_warning("cenario externo invalido: " + str(errors))
		return false
	var textures: Array = []
	for layer in def["layers"]:
		var path: String = String(layer["texture"])
		var tex: Texture2D = _load_stage_texture(path)
		if tex == null:
			push_warning("cenario externo sem textura: " + path)
			return false
		if tex.get_width() > BattleScenarios.EXTERNAL_MAX_TEXTURE \
				or tex.get_height() > BattleScenarios.EXTERNAL_MAX_TEXTURE:
			push_warning("textura acima do orcamento: " + path)
			return false
		textures.append(tex)
	clear_external_stage()
	_external = def.duplicate(true)
	_external_textures = textures
	_scenario = ""
	if def.has("animated"):
		var anim: Dictionary = def["animated"]
		var anim_tex: Texture2D = _load_stage_texture(
			String(anim["texture"]))
		if anim_tex != null:
			_anim_layer = AnimLayer.new()
			_anim_layer.texture = anim_tex
			_anim_layer.frame_w = int(anim["frame_w"])
			_anim_layer.frame_h = int(anim["frame_h"])
			_anim_layer.frames = int(anim["frames"])
			_anim_layer.fps = clampf(float(anim.get("fps", 8.0)),
				1.0, 10.0)
			var pos: Array = anim.get("pos", [0.5, 0.45])
			_anim_layer.pos_frac = Vector2(float(pos[0]), float(pos[1]))
			_anim_layer.draw_scale = float(anim.get("scale", 2.0))
			add_child(_anim_layer)
			# Particulas ambiente por cima do elemento animado.
			if _motes != null:
				move_child(_motes, get_child_count() - 1)
	_apply_mote_color()
	queue_redraw()
	return true


func clear_external_stage() -> void:
	_external = {}
	_external_textures = []
	if _anim_layer != null and is_instance_valid(_anim_layer):
		_anim_layer.queue_free()
	_anim_layer = null


func has_external_stage() -> bool:
	return not _external.is_empty()


static func _load_stage_texture(path: String) -> Texture2D:
	if _texture_cache.has(path):
		return _texture_cache[path]
	if not ResourceLoader.exists(path):
		return null
	var tex: Texture2D = load(path) as Texture2D
	if tex != null:
		_texture_cache[path] = tex
	return tex


func _palette() -> Dictionary:
	return PALETTES[_variant]


## Atmosfera animada por cenario: [cor, modo, quantidade].
## Na Torre o modo/cor vem do reino da faixa (battle_scenarios.gd).
const SCENARIO_ATMOSPHERE: Dictionary = {
	"cap1_portao": ["#ffe6bb", "poeira", 24],
	"chefao_celus": ["#b8ffc9", "esporo", 34],
	"cap2_eclipse": ["#d9c2ff", "runa", 30],
	"chefao_gokun_negro": ["#ffb02e", "brasa", 34],
	"cap3_santuario": ["#bfe8ff", "nevoa", 16],
	"chefao_sukun": ["#ffc9a0", "brasa", 26],
	"cap4_cidade_suspensa": ["#ffd9e8", "petala", 30],
	"chefao_guardiao_ceu": ["#c9d4e8", "cinza", 34],
	"raid_portal": ["#d9c2ff", "runa", 36],
	"dojo_amanhecer": ["#ffc9d9", "petala", 28],
}


func _apply_mote_color() -> void:
	if _motes == null:
		return
	if not _external.is_empty() and _external.has("mote"):
		var ext_mote: Array = _external["mote"]
		_motes.configure(Color.html(String(ext_mote[0])),
			String(ext_mote[1]), int(ext_mote[2]))
	elif _scenario.begins_with("torre_"):
		var realm: Dictionary = BattleScenarios.tower_realm(
			_scenario_floor)
		var col: Color = Color.html(
			BattleScenarios.tower_band_color(_scenario_floor))
		if _scenario == "torre_chefao":
			col = Color.html(BattleScenarios.boss_accent(_scenario_boss))
		_motes.configure(col.lightened(0.25),
			String(realm["mote"]), 30)
	elif SCENARIO_ATMOSPHERE.has(_scenario):
		var atmo: Array = SCENARIO_ATMOSPHERE[_scenario]
		_motes.configure(Color.html(String(atmo[0])),
			String(atmo[1]), int(atmo[2]))
	else:
		_motes.configure(
			Color.html(String(_palette()["mote"])), "poeira", 26)


## Geometria aleatória mas determinística (mesma arena toda vez).
func _build_scatter() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 20261226
	_stars.clear()
	for i in 130:
		var y: float = pow(rng.randf(), 1.6) * 0.42
		_stars.append({"pos": Vector2(rng.randf(), y),
			"r": rng.randf_range(0.8, 2.0), "a": clampf(1.0 - y * 2.0, 0.1, 0.9)})
	_clouds.clear()
	var cloud_defs: Array = [
		[0.16, 0.16, 1.15], [0.38, 0.09, 0.8], [0.66, 0.13, 1.0],
		[0.87, 0.20, 1.25], [0.08, 0.30, 0.75], [0.94, 0.34, 0.7],
		[0.55, 0.24, 0.55],
	]
	for def in cloud_defs:
		_clouds.append({"x": float(def[0]), "y": float(def[1]), "s": float(def[2])})
	_crowd.clear()
	var crowd_colors: Array = ["#ffd9a0", "#ff9a7a", "#8ac6ff", "#b8ffc9",
		"#ffb3d1", "#fff3d6", "#c2b3ff", "#ffe28a"]
	for tier in 5:
		var count: int = 90 + tier * 14
		for i in count:
			# Ângulos só no arco de trás da arquibancada (metade de cima).
			var angle: float = PI + (float(i) + rng.randf_range(0.15, 0.85)) / float(count) * PI
			_crowd.append({"angle": angle, "tier": tier,
				"jitter": rng.randf_range(-0.32, 0.32),
				"color": Color.html(String(crowd_colors[rng.randi_range(0, crowd_colors.size() - 1)])),
				"r": rng.randf_range(1.6, 2.6)})


static func _radial_texture(inner_alpha: float, outer_alpha: float) -> Texture2D:
	var img: Image = Image.create(256, 256, false, Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			var d: float = Vector2(x - 127.5, y - 127.5).length() / 127.5
			var a: float = lerpf(inner_alpha, outer_alpha, clampf(d, 0.0, 1.0))
			a = a * a * (3.0 - 2.0 * clampf(d, 0.0, 1.0)) if inner_alpha > outer_alpha else a
			img.set_pixel(x, y, Color(1, 1, 1, clampf(a, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


func _ellipse_points(center: Vector2, rx: float, ry: float, segments: int = 72) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i in segments:
		var a: float = float(i) / float(segments) * TAU
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 0.0 or h <= 0.0:
		return
	# Batalha com cenario proprio (v1.7): desenho dedicado por contexto.
	# Arena classica e telas de menu seguem no desenho de sempre abaixo.
	if not _external.is_empty():
		_draw_external_stage(w, h)
		return
	if _scenario != "" and _scenario != BattleScenarios.CLASSIC:
		_draw_scenario(w, h)
		return
	var pal: Dictionary = _palette()
	if _glow_texture == null:
		_glow_texture = _radial_texture(1.0, 0.0)
		_vignette_texture = _radial_texture(0.0, 0.55)
	var horizon: float = h * 0.545
	var center: Vector2 = Vector2(w * 0.5, h * 0.795)
	var plat_rx: float = w * 0.465
	var plat_ry: float = h * 0.205

	_draw_sky(pal, w, h, horizon)
	_draw_sun_rays(pal, w, h)
	_draw_sun(pal, w, h)
	_draw_birds(w, h)
	_draw_clouds(pal, w, h)
	_draw_mountains(pal, w, h, horizon)
	_draw_stands(pal, center, plat_rx, plat_ry, h)
	if _scenario == BattleScenarios.CLASSIC:
		# Batalha rapida: mesmo palco ancorado das outras batalhas
		# (menu/hub, sem cenario, nao ganham pads nem veu lateral).
		_sc_stage_contrast(w, h)
	_draw_platform(pal, center, plat_rx, plat_ry, w, h)
	if _scenario == BattleScenarios.CLASSIC:
		_sc_contact_pads(w, h,
			Color.html(String(pal["accent"])))
	# v1.4 pixel: sem glow/vinheta lisos; escurecimento em faixas duras
	# nas bordas (dither) mantem foco sem degradê.
	_draw_foreground(pal, w, h)
	for edge_i in 3:
		var inset_e: float = float(edge_i) * 10.0
		var a_e: float = 0.20 - float(edge_i) * 0.06
		draw_rect(Rect2(0, inset_e, w, 10), Color(0.01, 0.01, 0.05, a_e))
		draw_rect(Rect2(0, h - inset_e - 10, w, 10), Color(0.01, 0.01, 0.05, a_e))
		draw_rect(Rect2(inset_e, 0, 10, h), Color(0.01, 0.01, 0.05, a_e))
		draw_rect(Rect2(w - inset_e - 10, 0, 10, h), Color(0.01, 0.01, 0.05, a_e))
	_draw_neo_frame(w, h)


## Moldura neo-fantasy (v1.2, referencia do Felipe): veu azul-marinho,
## grade tecnica fina e ornamentos de canto ciano sobre a arena -- a
## identidade fica em todas as telas sem apagar o cenario.
func _draw_neo_frame(w: float, h: float, veil: float = 0.36) -> void:
	# Veu + moldura pixel da casa (v1.4): cantos em escadinha ouro/ciano
	# e losangos nos meios -- assinatura em todas as telas.
	draw_rect(Rect2(0, 0, w, h), Color(0.008, 0.030, 0.070, veil))
	var cyan: Color = Color(0.21, 0.84, 1.0, 0.80)
	var gold: Color = Color(0.96, 0.73, 0.13, 0.90)
	for corner in [Vector2(12, 12), Vector2(w - 12, 12),
			Vector2(12, h - 12), Vector2(w - 12, h - 12)]:
		var sx: float = 1.0 if corner.x < w * 0.5 else -1.0
		var sy: float = 1.0 if corner.y < h * 0.5 else -1.0
		for step_i in 3:
			var off: float = float(step_i) * 12.0
			# Ornamento curto (reauditoria v1.6): nao invade a margem
			# segura dos titulos (x >= 64) nem o botao de tela cheia.
			var len_s: float = 46.0 - off
			PixelKit.px_rect(self, Rect2(
				corner + Vector2(minf(0.0, sx * len_s) + sx * off * 0.0,
					sy * off - (4.0 if sy < 0 else 0.0)),
				Vector2(len_s, 4)), cyan if step_i == 0 else gold)
			PixelKit.px_rect(self, Rect2(
				corner + Vector2(sx * off - (4.0 if sx < 0 else 0.0),
					minf(0.0, sy * len_s)),
				Vector2(4, len_s)), cyan if step_i == 0 else gold)
	PixelKit.px_diamond(self, Vector2(w * 0.5, 14), 8.0, gold)
	PixelKit.px_diamond(self, Vector2(w * 0.5, h - 14), 8.0, gold)

func _draw_sky(pal: Dictionary, w: float, h: float, horizon: float) -> void:
	var stops: Array = pal["sky"]
	var bands: int = 14 # faixas duras pixel (v1.4)
	for i in bands:
		var t: float = float(i) / float(bands - 1)
		var scaled: float = t * float(stops.size() - 1)
		var idx: int = mini(int(scaled), stops.size() - 2)
		var color: Color = Color.html(String(stops[idx])).lerp(
			Color.html(String(stops[idx + 1])), scaled - float(idx))
		var y0: float = t * horizon
		draw_rect(Rect2(0, y0, w, horizon / float(bands) + 1.5), color)
		# Dither xadrez na fronteira entre faixas (transicao pixel).
		if i > 0:
			var dcol: Color = color
			dcol.a = 0.55
			var dx: float = 0.0
			var di: int = 0
			while dx < w:
				if di % 2 == 0:
					draw_rect(Rect2(dx, y0 - 4, 8, 4), dcol)
				dx += 8.0
				di += 1
	# Abaixo do horizonte: base escura (atrás da arquibancada/plataforma).
	draw_rect(Rect2(0, horizon, w, h - horizon), Color.html(String(pal["wall"])))
	for star in _stars:
		var pos: Vector2 = star["pos"]
		var star_s: float = 4.0 if float(star["r"]) > 1.4 else 2.0
		draw_rect(Rect2(PixelKit.snap(pos.x * w), PixelKit.snap(pos.y * h),
			star_s, star_s), Color(1, 1, 1, float(star["a"]) * 0.8))


func _draw_sun(pal: Dictionary, w: float, h: float) -> void:
	var pos: Vector2 = Vector2(w * 0.5, h * float(pal["sun_y"]))
	var r: float = h * float(pal["sun_r"])
	var sun: Color = Color.html(String(pal["sun"]))
	# Halo pixel: aneis escalonados translucidos (sem degradê).
	for i in 3:
		PixelKit.px_ring(self, pos, r * (1.35 + 0.35 * float(i)),
			Color(sun.r, sun.g, sun.b, 0.20 - 0.05 * float(i)), 8.0)
	PixelKit.px_disc(self, pos, r, sun)
	PixelKit.px_disc(self, pos, r * 0.86, Color.html(String(pal["sun_core"])))
	# Faixas horizontais no terço de baixo (sol de anime / lua velada).
	var sky_low: Color = Color.html(String((pal["sky"] as Array)[2]))
	for i in 4:
		var fy: float = 0.18 + 0.2 * float(i)
		var y: float = pos.y + r * fy
		var half: float = sqrt(maxf(0.0, r * r - pow(r * fy, 2.0)))
		draw_rect(Rect2(pos.x - half, y, half * 2.0, r * (0.035 + 0.03 * float(i))),
			Color(sky_low.r, sky_low.g, sky_low.b, 0.55))


func _draw_clouds(pal: Dictionary, w: float, h: float) -> void:
	var dark: Color = Color.html(String(pal["cloud"]))
	var lit: Color = Color.html(String(pal["cloud_lit"]))
	for cloud in _clouds:
		var base: Vector2 = Vector2(float(cloud["x"]) * w, float(cloud["y"]) * h)
		var s: float = float(cloud["s"]) * h / 720.0
		# Borda iluminada embaixo, corpo escuro por cima (deslocado p/ cima).
		_cloud_blob(base + Vector2(0, 7.0 * s), s, Color(lit.r, lit.g, lit.b, 0.8))
		_cloud_blob(base, s, Color(dark.r, dark.g, dark.b, 0.92))


func _cloud_blob(base: Vector2, s: float, color: Color) -> void:
	var puffs: Array = [[0, 0, 46], [-52, 6, 32], [54, 5, 34], [-24, -10, 30],
		[26, -12, 32], [92, 10, 22], [-90, 11, 20]]
	for puff in puffs:
		var c: Vector2 = base + Vector2(float(puff[0]) * s, float(puff[1]) * s)
		PixelKit.px_disc(self, c, float(puff[2]) * s, color, 0.42)


func _draw_mountains(pal: Dictionary, w: float, h: float, horizon: float) -> void:
	# Cordilheira distante com neve/luz no topo.
	var far_pts: PackedVector2Array = PackedVector2Array()
	var far_peaks: Array = [[0.0, 0.47], [0.07, 0.38], [0.14, 0.45], [0.22, 0.34],
		[0.30, 0.44], [0.38, 0.37], [0.46, 0.45], [0.55, 0.36], [0.63, 0.44],
		[0.71, 0.33], [0.79, 0.43], [0.87, 0.36], [0.94, 0.44], [1.0, 0.40]]
	for peak in far_peaks:
		far_pts.append(Vector2(float(peak[0]) * w, float(peak[1]) * h))
	far_pts.append(Vector2(w, horizon + 4))
	far_pts.append(Vector2(0, horizon + 4))
	PixelKit.px_polygon(self, far_pts, Color.html(String(pal["mount_far"])))
	for i in far_peaks.size() - 1:
		var a: Vector2 = Vector2(float(far_peaks[i][0]) * w, float(far_peaks[i][1]) * h)
		var b: Vector2 = Vector2(float(far_peaks[i + 1][0]) * w, float(far_peaks[i + 1][1]) * h)
		PixelKit.px_line(self, a, b, Color(1, 0.85, 0.75, 0.35), 2.0)
	# Montanhas próximas emoldurando os lados.
	var near: Color = Color.html(String(pal["mount_near"]))
	var left: PackedVector2Array = PackedVector2Array([
		Vector2(0, h * 0.30), Vector2(w * 0.10, h * 0.42), Vector2(w * 0.17, h * 0.50),
		Vector2(w * 0.20, horizon + 6), Vector2(0, horizon + 6)])
	var right: PackedVector2Array = PackedVector2Array([
		Vector2(w, h * 0.28), Vector2(w * 0.90, h * 0.41), Vector2(w * 0.83, h * 0.50),
		Vector2(w * 0.80, horizon + 6), Vector2(w, horizon + 6)])
	PixelKit.px_polygon(self, left, near)
	PixelKit.px_polygon(self, right, near)
	# Pagodes silhueta nos morros laterais.
	_draw_pagoda(Vector2(w * 0.055, h * 0.395), h * 0.11, near.darkened(0.25))
	_draw_pagoda(Vector2(w * 0.945, h * 0.375), h * 0.125, near.darkened(0.25))


func _draw_pagoda(base: Vector2, height: float, color: Color) -> void:
	var tiers: int = 3
	var tier_h: float = height / float(tiers)
	for i in tiers:
		var t: float = float(i) / float(tiers)
		var width: float = height * (0.62 - 0.16 * t)
		var y: float = base.y - tier_h * float(i)
		# Corpo + telhado curvo (trapézio largo).
		draw_rect(Rect2(base.x - width * 0.30, y - tier_h * 0.72, width * 0.60, tier_h * 0.72), color)
		var roof: PackedVector2Array = PackedVector2Array([
			Vector2(base.x - width * 0.58, y - tier_h * 0.66),
			Vector2(base.x - width * 0.34, y - tier_h * 1.0),
			Vector2(base.x + width * 0.34, y - tier_h * 1.0),
			Vector2(base.x + width * 0.58, y - tier_h * 0.66),
			Vector2(base.x + width * 0.40, y - tier_h * 0.58),
			Vector2(base.x - width * 0.40, y - tier_h * 0.58)])
		PixelKit.px_polygon(self, roof, color)
	draw_rect(Rect2(base.x - 1.5, base.y - height - height * 0.10, 3, height * 0.12), color)


func _draw_stands(pal: Dictionary, center: Vector2, plat_rx: float,
		plat_ry: float, h: float) -> void:
	var stand_colors: Array = pal["stand"]
	var tiers: int = stand_colors.size()
	var tier_h: float = h * 0.036
	# Arquibancada em arco atrás da plataforma (só metade de cima).
	for tier in range(tiers - 1, -1, -1):
		var rx: float = plat_rx + 26.0 + float(tier) * 34.0
		var ry: float = plat_ry + 18.0 + float(tier) * tier_h
		PixelKit.px_ring(self, center, rx, Color.html(String(stand_colors[tier])),
			tier_h * 1.15, ry / rx, PI * 0.98, TAU * 1.02)
	# Torcida: pontinhos coloridos nas fileiras.
	for person in _crowd:
		var tier: int = int(person["tier"])
		var rx: float = plat_rx + 26.0 + float(tier) * 34.0
		var ry: float = plat_ry + 18.0 + float(tier) * tier_h
		var angle: float = float(person["angle"])
		var pos: Vector2 = center + Vector2(cos(angle) * rx,
			sin(angle) * ry + float(person["jitter"]) * tier_h)
		var c: Color = person["color"]
		c.a = 0.75
		draw_rect(Rect2(PixelKit.snap(pos.x), PixelKit.snap(pos.y), 5, 5), c)
	# Muro da arena entre arquibancada e plataforma, com faixa de luz.
	var wall_rx: float = plat_rx + 14.0
	var wall_ry: float = plat_ry + 10.0
	PixelKit.px_ring(self, center, wall_rx, Color.html(String(pal["wall"])),
		20.0, wall_ry / wall_rx, PI, TAU)
	var accent: Color = Color.html(String(pal["accent"]))
	PixelKit.px_ring(self, center, wall_rx + 8.0,
		Color(accent.r, accent.g, accent.b, 0.75), 4.0, wall_ry / wall_rx, PI, TAU)
	# Bandeiras verticais penduradas no arco.
	var banner_colors: Array = pal["banner"]
	for i in 7:
		if i == 3:
			continue # centro livre: e onde os dois lados se encaram
		var angle: float = PI + (float(i) + 0.5) / 7.0 * PI
		var rx: float = plat_rx + 26.0 + 4.0 * 34.0
		var ry: float = plat_ry + 18.0 + 4.0 * tier_h
		var top: Vector2 = center + Vector2(cos(angle) * rx, sin(angle) * ry)
		var bw: float = 30.0
		var bh: float = h * 0.088
		var color: Color = Color.html(String(banner_colors[i % banner_colors.size()]))
		var pts: PackedVector2Array = PackedVector2Array([
			top + Vector2(-bw * 0.5, 0), top + Vector2(bw * 0.5, 0),
			top + Vector2(bw * 0.5, bh), top + Vector2(0, bh * 0.82),
			top + Vector2(-bw * 0.5, bh)])
		PixelKit.px_line(self, top + Vector2(-bw * 0.62, -6), top + Vector2(bw * 0.62, -6), Color(0.10, 0.08, 0.20, 0.9), 5.0)
		PixelKit.px_polygon(self, pts, Color(color.r, color.g, color.b, 0.92))
		PixelKit.px_disc(self, top + Vector2(0, bh * 0.34), 8.0, Color(1, 1, 1, 0.9))
		PixelKit.px_disc(self, top + Vector2(0, bh * 0.34), 4.5, color.darkened(0.25))
	# Pilares com braseiros nas pontas do arco.
	_draw_pillar(pal, Vector2(center.x - plat_rx * 0.985, center.y - plat_ry * 0.55), h)
	_draw_pillar(pal, Vector2(center.x + plat_rx * 0.985, center.y - plat_ry * 0.55), h)


func _draw_pillar(pal: Dictionary, base: Vector2, h: float) -> void:
	var stone_dark: Color = Color.html(String(pal["stone_dark"]))
	var stone: Color = Color.html(String(pal["stone"]))
	var pw: float = 34.0
	var ph: float = h * 0.34
	# Coluna com faixas + capitel.
	draw_rect(Rect2(base.x - pw * 0.5, base.y - ph, pw, ph), stone_dark)
	draw_rect(Rect2(base.x - pw * 0.5, base.y - ph, pw * 0.34, ph), stone)
	for i in 4:
		var y: float = base.y - ph * (0.22 + 0.2 * float(i))
		draw_rect(Rect2(base.x - pw * 0.56, y, pw * 1.12, 7.0), stone)
	draw_rect(Rect2(base.x - pw * 0.72, base.y - ph - 14.0, pw * 1.44, 16.0), stone)
	# Braseiro com chama e halo.
	var bowl: Vector2 = base + Vector2(0, -ph - 22.0)
	var accent: Color = Color.html(String(pal["accent"]))
	PixelKit.px_ring(self, bowl + Vector2(0, -18), 44.0, Color(1.0, 0.55, 0.2, 0.35), 8.0)
	PixelKit.px_ring(self, bowl + Vector2(0, -18), 62.0, Color(1.0, 0.55, 0.2, 0.18), 8.0)
	var flame: PackedVector2Array = PackedVector2Array([
		bowl + Vector2(-15, 0), bowl + Vector2(-6, -30), bowl + Vector2(0, -48),
		bowl + Vector2(7, -28), bowl + Vector2(15, 0)])
	PixelKit.px_polygon(self, flame, Color(1.0, 0.5, 0.15, 0.95))
	var flame_core: PackedVector2Array = PackedVector2Array([
		bowl + Vector2(-8, 0), bowl + Vector2(0, -30), bowl + Vector2(8, 0)])
	PixelKit.px_polygon(self, flame_core, Color(1.0, 0.85, 0.4, 0.98))
	PixelKit.px_polygon(self, PackedVector2Array([
		bowl + Vector2(-20, 0), bowl + Vector2(20, 0),
		bowl + Vector2(12, 12), bowl + Vector2(-12, 12)]), stone_dark)
	# Faixa de luz da cor de destaque na coluna.
	draw_rect(Rect2(base.x - 3.0, base.y - ph + 10.0, 6.0, ph - 24.0),
		Color(accent.r, accent.g, accent.b, 0.55))


func _draw_platform(pal: Dictionary, center: Vector2, rx: float, ry: float,
		w: float, h: float) -> void:
	var stone: Color = Color.html(String(pal["stone"]))
	var stone_light: Color = Color.html(String(pal["stone_light"]))
	var stone_dark: Color = Color.html(String(pal["stone_dark"]))
	var accent: Color = Color.html(String(pal["accent"]))
	# Base/degrau externo e sombra da plataforma.
	PixelKit.px_polygon(self, _ellipse_points(center + Vector2(0, 16), rx + 26, ry + 15), stone_dark.darkened(0.35))
	PixelKit.px_polygon(self, _ellipse_points(center + Vector2(0, 8), rx + 14, ry + 8), stone_dark)
	# Chão de pedra: anéis concêntricos clareando para o centro (luz).
	var rings: int = 9
	for i in range(rings, 0, -1):
		var t: float = float(i) / float(rings)
		var color: Color = stone_dark.lerp(stone, 1.0 - t * 0.85)
		if i <= 3:
			color = color.lerp(stone_light, 0.35)
		PixelKit.px_polygon(self, _ellipse_points(center, rx * t, ry * t), color)
	# Juntas radiais das lajes (perspectiva).
	for i in 24:
		var a: float = float(i) / 24.0 * TAU
		var inner: Vector2 = center + Vector2(cos(a) * rx * 0.30, sin(a) * ry * 0.30)
		var outer: Vector2 = center + Vector2(cos(a) * rx * 0.985, sin(a) * ry * 0.985)
		PixelKit.px_line(self, inner, outer, Color(stone_dark.r, stone_dark.g, stone_dark.b, 0.55), 2.5)
	# Linhas dos anéis.
	for t in [0.45, 0.62, 0.79, 0.92]:
		PixelKit.px_polyline(self, _ellipse_points(center, rx * t, ry * t) + PackedVector2Array([
			center + Vector2(rx * t, 0)]), Color(stone_dark.r, stone_dark.g, stone_dark.b, 0.5), 2.5)
	# Círculo central com emblema.
	PixelKit.px_ring(self, center, rx * 0.30,
		Color(accent.r, accent.g, accent.b, 0.9), 6.0, ry / rx)
	PixelKit.px_ring(self, center, rx * 0.255, Color(1, 1, 1, 0.55), 4.0, ry / rx)
	var emblem: PackedVector2Array = PackedVector2Array()
	for i in 8:
		var a: float = float(i) / 8.0 * TAU - PI * 0.5
		var rr: float = 1.0 if i % 2 == 0 else 0.42
		emblem.append(center + Vector2(cos(a) * rx * 0.105 * rr, sin(a) * ry * 0.36 * rr))
	PixelKit.px_polygon(self, emblem, Color(accent.r, accent.g, accent.b, 0.55))
	PixelKit.px_disc(self, center, 9.0, Color(1, 1, 1, 0.9))
	# Borda iluminada da plataforma (frente) e rachaduras leves.
	PixelKit.px_ring(self, center, rx,
		Color(stone_light.r, stone_light.g, stone_light.b, 0.95), 6.0, ry / rx,
		PI * 0.06, PI * 0.94)
	PixelKit.px_ring(self, center, rx, Color(1, 0.9, 0.8, 0.35), 4.0, ry / rx,
		PI * 1.04, PI * 1.96)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4242
	for i in 9:
		var start: Vector2 = center + Vector2(rng.randf_range(-0.8, 0.8) * rx,
			rng.randf_range(0.05, 0.8) * ry)
		var p: Vector2 = start
		for seg in 3:
			var next: Vector2 = p + Vector2(rng.randf_range(-34, 34), rng.randf_range(4, 16))
			PixelKit.px_line(self, p, next, Color(stone_dark.r, stone_dark.g, stone_dark.b, 0.5), 2.0)
			p = next
	# Reflexo pixel no chao: losangos translucidos em fileiras.
	for refl_i in 5:
		var refl_y: float = center.y + float(refl_i - 2) * 22.0
		var refl_w: float = w * (0.20 - 0.025 * absf(float(refl_i - 2)))
		PixelKit.px_diamond(self, Vector2(center.x, refl_y), refl_w * 0.5,
			Color(1.0, 0.75, 0.45, 0.10))


## Raios de luz saindo do sol/lua (profundidade de anime).
func _draw_sun_rays(pal: Dictionary, w: float, h: float) -> void:
	var pos: Vector2 = Vector2(w * 0.5, h * float(pal["sun_y"]))
	var sun: Color = Color.html(String(pal["sun"]))
	for i in 12:
		var a: float = float(i) / 12.0 * TAU + 0.13
		var spread: float = 0.045
		var len: float = h * (0.85 if i % 2 == 0 else 0.6)
		var pts: PackedVector2Array = PackedVector2Array([
			pos,
			pos + Vector2(cos(a - spread), sin(a - spread)) * len,
			pos + Vector2(cos(a + spread), sin(a + spread)) * len])
		PixelKit.px_polygon(self, pts, Color(sun.r, sun.g, sun.b, 0.05))


func _draw_birds(w: float, h: float) -> void:
	var bird: Color = Color(0.05, 0.05, 0.14, 0.75)
	var spots: Array = [[0.22, 0.18, 9.0], [0.28, 0.14, 7.0], [0.74, 0.16, 8.0],
		[0.80, 0.21, 6.0], [0.66, 0.11, 6.0]]
	for spot in spots:
		var c: Vector2 = Vector2(float(spot[0]) * w, float(spot[1]) * h)
		var s: float = float(spot[2])
		PixelKit.px_polyline(self, PackedVector2Array([c + Vector2(-s, 0), c + Vector2(-s * 0.3, -s * 0.45),
			c, c + Vector2(s * 0.3, -s * 0.45), c + Vector2(s, 0)]), bird, 2.4)


## Primeiro plano: pedras e capim silhueta nos cantos + lanternas penduradas.
func _draw_foreground(pal: Dictionary, w: float, h: float) -> void:
	var dark: Color = Color.html(String(pal["wall"])).darkened(0.35)
	dark.a = 0.92
	for side in [-1.0, 1.0]:
		var base_x: float = w * 0.5 + side * w * 0.5
		var rock: PackedVector2Array = PackedVector2Array([
			Vector2(base_x, h), Vector2(base_x - side * w * 0.10, h),
			Vector2(base_x - side * w * 0.075, h * 0.93),
			Vector2(base_x - side * w * 0.035, h * 0.905),
			Vector2(base_x, h * 0.94)])
		PixelKit.px_polygon(self, rock, dark)
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = 99 if side < 0.0 else 123
		for i in 26:
			var gx: float = base_x - side * rng.randf_range(0.0, w * 0.085)
			var gh: float = rng.randf_range(h * 0.03, h * 0.085)
			var lean: float = rng.randf_range(-9.0, 9.0)
			PixelKit.px_line(self, Vector2(gx, h + 2), Vector2(gx + lean, h - gh), dark, 3.2)
	# Cordao de lanternas no topo (festival da arena).
	var accent: Color = Color.html(String(pal["accent"]))
	for row in 2:
		var y0: float = h * (0.018 + 0.042 * float(row))
		var sag: float = h * 0.045
		var prev: Vector2 = Vector2(-10, y0)
		for i in range(1, 25):
			var frac: float = float(i) / 24.0
			var pos: Vector2 = Vector2(frac * w, y0 + sin(frac * PI) * sag)
			PixelKit.px_line(self, prev, pos, Color(0.05, 0.04, 0.12, 0.8), 2.0)
			prev = pos
			if i % 2 == 0 and i < 24:
				var warm: Color = Color(1.0, 0.72, 0.35) if (i / 2 + row) % 3 != 0 else accent
				PixelKit.px_ring(self, pos + Vector2(0, 9), 15.0,
					Color(warm.r, warm.g, warm.b, 0.30), 6.0)
				PixelKit.px_disc(self, pos + Vector2(0, 9), 7.0,
					Color(warm.r, warm.g, warm.b, 0.9), 1.25)
				draw_rect(Rect2(pos + Vector2(-4, -2), Vector2(8, 4)), dark)


# =====================================================================
# CENARIOS DE BATALHA (v1.7) -- arte pixel por contexto, identidade
# azul-marinho/ouro/ciano. Regras de leitura: foco no centro (entre as
# equipes), laterais em silhueta escura atras das placas, chao na
# mesma plataforma da arena classica (pes dos sprites alinhados),
# grade de 4px do PixelKit, sem degradê liso, sem personagem.
# =====================================================================

func _sc(hex: String, alpha: float = 1.0) -> Color:
	var c: Color = Color.html(hex)
	c.a = alpha
	return c


func _draw_scenario(w: float, h: float) -> void:
	match _scenario:
		"cap1_portao":
			_sc_cap1_portao(w, h)
		"chefao_celus":
			_sc_chefao_celus(w, h)
		"cap2_eclipse":
			_sc_cap2_eclipse(w, h)
		"chefao_gokun_negro":
			_sc_chefao_gokun_negro(w, h)
		"cap3_santuario":
			_sc_cap3_santuario(w, h)
		"chefao_sukun":
			_sc_chefao_sukun(w, h)
		"torre_topo", "torre_elite", "torre_chefao":
			_sc_torre(w, h, _scenario)
		"cap4_cidade_suspensa":
			_sc_cap4_cidade(w, h, false)
		"chefao_guardiao_ceu":
			_sc_cap4_cidade(w, h, true)
		"raid_portal":
			_sc_raid_portal(w, h)
		"dojo_amanhecer":
			_sc_dojo(w, h)
	# Primeiro plano em silhueta nos cantos extremos (profundidade
	# sem cobrir pes/HUD: so fora das formacoes, acima do painel).
	_sc_foreground(w, h)
	# Veu leve + moldura da casa por cima do cenario (identidade
	# sem apagar a arte: sprites e cenario legiveis juntos).
	_draw_neo_frame(w, h, 0.15)


## Anel pixel SOLIDO: blocos densos ao longo do circulo (o px_ring
## do PixelKit pontilha em raio grande; eclipse/anel elite precisam
## de banda continua).
func _sc_ring(pos: Vector2, r: float, color: Color, thick: float = 8.0,
		arc_from: float = 0.0, arc_to: float = TAU,
		squash_y: float = 1.0) -> void:
	var steps: int = maxi(24, int(absf(arc_to - arc_from) * r / 4.0))
	var block: float = maxf(4.0, PixelKit.snap(thick))
	var seen: Dictionary = {}
	for i in steps + 1:
		var a: float = lerpf(arc_from, arc_to, float(i) / float(steps))
		var pt: Vector2 = pos + Vector2(cos(a) * r, sin(a) * r * squash_y)
		var key: Vector2 = PixelKit.snap2(pt)
		if seen.has(key):
			continue
		seen[key] = true
		draw_rect(Rect2(key - Vector2(block, block) * 0.5,
			Vector2(block, block)), color)


## Ceu em faixas duras com dither + estrelas + base escura no horizonte.
func _sc_sky(stops: Array, w: float, h: float, horizon: float,
		star_alpha: float = 0.7) -> void:
	var bands: int = 16
	for i in bands:
		var t: float = float(i) / float(bands - 1)
		var scaled: float = t * float(stops.size() - 1)
		var idx: int = mini(int(scaled), stops.size() - 2)
		var color: Color = Color.html(String(stops[idx])).lerp(
			Color.html(String(stops[idx + 1])), scaled - float(idx))
		var y0: float = t * horizon
		draw_rect(Rect2(0, y0, w, horizon / float(bands) + 1.5), color)
		if i > 0:
			var dcol: Color = color
			dcol.a = 0.5
			var dx: float = 0.0
			var di: int = 0
			while dx < w:
				if di % 2 == 0:
					draw_rect(Rect2(dx, y0 - 4, 8, 4), dcol)
				dx += 8.0
				di += 1
	draw_rect(Rect2(0, horizon, w, h - horizon),
		Color.html(String(stops[0])).darkened(0.25))
	if star_alpha > 0.0:
		for star in _stars:
			var pos: Vector2 = star["pos"]
			var star_s: float = 4.0 if float(star["r"]) > 1.4 else 2.0
			draw_rect(Rect2(PixelKit.snap(pos.x * w),
				PixelKit.snap(pos.y * h), star_s, star_s),
				Color(1, 1, 1, float(star["a"]) * star_alpha))


## Sol/lua pixel com aneis escalonados (halo duro, sem degradê).
func _sc_disc(pos: Vector2, r: float, edge: Color, core: Color) -> void:
	for i in 3:
		PixelKit.px_ring(self, pos, r * (1.30 + 0.32 * float(i)),
			Color(edge.r, edge.g, edge.b, 0.22 - 0.05 * float(i)), 8.0)
	PixelKit.px_disc(self, pos, r, edge)
	PixelKit.px_disc(self, pos, r * 0.84, core)


## Eclipse: disco negro com anel de luz; partido = arcos com falhas
## e estilhacos de luz caindo (chefao Gokun Negro / trono da Torre).
func _sc_eclipse(pos: Vector2, r: float, ring: Color,
		broken: bool = false) -> void:
	for i in 3:
		_sc_ring(pos, r * (1.42 + 0.34 * float(i)),
			Color(ring.r, ring.g, ring.b, 0.18 - 0.04 * float(i)), 8.0)
	if broken:
		_sc_ring(pos, r * 1.10, ring, 14.0, -0.4, 1.9)
		_sc_ring(pos, r * 1.10,
			Color(ring.r, ring.g, ring.b, 0.85), 14.0, 2.6, 4.4)
		_sc_ring(pos, r * 1.10,
			Color(ring.r, ring.g, ring.b, 0.6), 14.0, 5.0, 5.9)
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = 31337
		for i in 14:
			var a: float = rng.randf_range(0.0, TAU)
			var dist: float = r * rng.randf_range(1.25, 1.85)
			PixelKit.px_diamond(self,
				pos + Vector2(cos(a), sin(a)) * dist,
				rng.randf_range(5.0, 11.0),
				Color(ring.r, ring.g, ring.b, rng.randf_range(0.4, 0.9)))
	else:
		_sc_ring(pos, r * 1.10, ring, 14.0)
		_sc_ring(pos, r * 1.26, Color(1, 1, 1, 0.4), 4.0)
	PixelKit.px_disc(self, pos, r, _sc("#04061a"))
	_sc_ring(pos, r * 0.98, Color(ring.r, ring.g, ring.b, 0.55), 4.0)


## Cordilheira em duas camadas (picos fixos, deslocavel por cenario).
func _sc_mountains(w: float, h: float, horizon: float, far: Color,
		near: Color, shift: float = 0.0) -> void:
	var peaks: Array = [[0.0, 0.47], [0.08, 0.37], [0.15, 0.45],
		[0.23, 0.33], [0.31, 0.44], [0.39, 0.37], [0.47, 0.45],
		[0.55, 0.35], [0.63, 0.44], [0.71, 0.32], [0.79, 0.43],
		[0.87, 0.36], [0.94, 0.44], [1.0, 0.39]]
	var pts: PackedVector2Array = PackedVector2Array()
	for peak in peaks:
		pts.append(Vector2(fmod(float(peak[0]) + shift, 1.0) * w,
			float(peak[1]) * h))
	pts.sort()
	pts.append(Vector2(w, horizon + 4))
	pts.append(Vector2(0, horizon + 4))
	PixelKit.px_polygon(self, pts, far)
	var left: PackedVector2Array = PackedVector2Array([
		Vector2(0, h * 0.30), Vector2(w * 0.10, h * 0.43),
		Vector2(w * 0.18, horizon + 6), Vector2(0, horizon + 6)])
	var right: PackedVector2Array = PackedVector2Array([
		Vector2(w, h * 0.28), Vector2(w * 0.90, h * 0.42),
		Vector2(w * 0.82, horizon + 6), Vector2(w, horizon + 6)])
	PixelKit.px_polygon(self, left, near)
	PixelKit.px_polygon(self, right, near)


## Geometria do PALCO da batalha (v1.9): os pes nao sao fracao da
## tela -- a UI ancora a fileira da frente acima do painel de acoes
## (172px) e a de tras um degrau acima. O chao do cenario usa a
## MESMA conta, entao plataforma/pads acompanham os pes em 16:9,
## 20:9 e 4:3 em vez de flutuar por fracao fixa da altura.
func _battle_geometry(w: float, h: float) -> Dictionary:
	var panel_top: float = h - 172.0
	var front_y: float = panel_top - 14.0
	var back_y: float = front_y - clampf(
		(panel_top - 120.0) * 0.26, 112.0, 180.0)
	return {"panel_top": panel_top, "front_y": front_y,
		"back_y": back_y,
		"center": Vector2(w * 0.5, front_y + 38.0),
		"rx": w * 0.465,
		"ry": front_y + 38.0 - (back_y - 20.0)}


## Veu de palco (v1.9): escurece em elipses suaves atras das duas
## equipes (sprite MUGEN colorido le melhor sobre fundo mais escuro
## e menos saturado) e clareia a coluna central entre elas, onde
## mora o astro/portao de cada cenario. Desenhado sobre os props do
## fundo e sob o chao -- nao apaga a arte, so hierarquiza.
func _sc_stage_contrast(w: float, h: float) -> void:
	var geo: Dictionary = _battle_geometry(w, h)
	var mid_y: float = (float(geo["front_y"])
		+ float(geo["back_y"])) * 0.5 - h * 0.10
	for cx_frac in [0.20, 0.80]:
		for i in 3:
			var r: float = w * (0.30 - 0.055 * float(i))
			PixelKit.px_disc(self, Vector2(w * cx_frac, mid_y), r,
				Color(0.01, 0.02, 0.07, 0.13), 0.78)
	# Coluna de luz central (foco entre as equipes).
	for i in 3:
		var half: float = w * (0.13 - 0.03 * float(i))
		draw_rect(Rect2(w * 0.5 - half, h * 0.10, half * 2.0,
			float(geo["front_y"]) - h * 0.10),
			Color(1.0, 0.95, 0.85, 0.045))


## Pads de contato (v1.9): sombra eliptica + filete de destaque sob
## cada posicao da formacao (mesmos X da UI), ancorando os pes no
## chao mesmo quando o anel de turno/alvo nao esta visivel.
func _sc_contact_pads(w: float, h: float, accent: Color) -> void:
	var geo: Dictionary = _battle_geometry(w, h)
	var spots: Array = [
		[0.210, "front_y", 96.0], [0.075, "back_y", 80.0],
		[0.370, "back_y", 80.0], [0.790, "front_y", 96.0],
		[0.925, "back_y", 80.0], [0.630, "back_y", 80.0]]
	for spot in spots:
		var pos: Vector2 = Vector2(float(spot[0]) * w,
			float(geo[String(spot[1])]) + 6.0)
		var r: float = float(spot[2])
		PixelKit.px_disc(self, pos, r,
			Color(0.0, 0.0, 0.05, 0.34), 0.22)
		PixelKit.px_disc(self, pos - Vector2(0, 3), r * 0.72,
			Color(0.0, 0.0, 0.05, 0.22), 0.22)
		PixelKit.px_ring(self, pos, r,
			Color(accent.r, accent.g, accent.b, 0.38), 4.0, 0.22,
			PI * 0.08, PI * 0.92)


## Primeiro plano por cenario: silhueta escura so nos cantos
## extremos (x < 6% / x > 94%), da base do painel para cima --
## profundidade de camera sem competir com sprite nem HUD.
func _sc_foreground(w: float, h: float) -> void:
	var geo: Dictionary = _battle_geometry(w, h)
	var base_y: float = float(geo["panel_top"]) + 6.0
	var kinds: Dictionary = {
		"cap1_portao": "capim", "chefao_celus": "raiz",
		"cap2_eclipse": "rocha", "chefao_gokun_negro": "rocha",
		"cap3_santuario": "bambu", "chefao_sukun": "bambu",
		"torre_topo": "nuvem", "torre_elite": "nuvem",
		"torre_chefao": "nuvem", "cap4_cidade_suspensa": "nuvem",
		"chefao_guardiao_ceu": "rocha", "raid_portal": "rocha",
		"dojo_amanhecer": "bambu"}
	var kind: String = String(kinds.get(_scenario, "rocha"))
	var dark: Color = Color(0.015, 0.025, 0.06, 0.92)
	for side in [-1.0, 1.0]:
		var edge_x: float = w * 0.5 + side * w * 0.5
		match kind:
			"bambu":
				var rng: RandomNumberGenerator = RandomNumberGenerator.new()
				rng.seed = 5150 if side < 0.0 else 5151
				for i in 5:
					var x: float = edge_x - side * (6.0 + float(i) * 13.0)
					var top: float = base_y - h * rng.randf_range(0.16, 0.30)
					draw_rect(Rect2(x - 4, top, 8, base_y - top), dark)
					var seg_y: float = top + 34.0
					while seg_y < base_y - 10.0:
						draw_rect(Rect2(x - 5, seg_y, 10, 4),
							Color(0.10, 0.22, 0.20, 0.9))
						seg_y += 42.0
					PixelKit.px_line(self, Vector2(x, top + 16),
						Vector2(x - side * 30.0, top - 8.0), dark, 5.0)
			"nuvem":
				if side < 0.0:
					_sc_cloud_band(w * 0.16, base_y - 14.0,
						_sc("#c2d4ff"), 0.20, 777, 40.0)
				else:
					for i in 4:
						PixelKit.px_disc(self,
							Vector2(w - 20.0 - float(i) * 34.0,
								base_y - 12.0 - float(i % 2) * 10.0),
							38.0, Color(0.76, 0.83, 1.0, 0.18), 0.42)
			"raiz", "capim":
				var rng2: RandomNumberGenerator = RandomNumberGenerator.new()
				rng2.seed = 99 if side < 0.0 else 123
				for i in 22:
					var gx: float = edge_x - side * rng2.randf_range(
						0.0, w * 0.055)
					var gh: float = rng2.randf_range(h * 0.05, h * 0.13)
					var lean: float = rng2.randf_range(-14.0, 14.0)
					PixelKit.px_line(self, Vector2(gx, base_y),
						Vector2(gx + lean, base_y - gh), dark,
						6.0 if kind == "raiz" else 3.5)
			_:
				var rock: PackedVector2Array = PackedVector2Array([
					Vector2(edge_x, base_y),
					Vector2(edge_x - side * w * 0.065, base_y),
					Vector2(edge_x - side * w * 0.05, base_y - h * 0.07),
					Vector2(edge_x - side * w * 0.02, base_y - h * 0.115),
					Vector2(edge_x, base_y - h * 0.08)])
				PixelKit.px_polygon(self, rock, dark)


## Chao da batalha: mesma plataforma eliptica da arena classica.
## style: "lajes" (pedra), "rachado" (fendas brilhantes) ou
## "runico" (anel de runas/losangos na cor de destaque).
func _sc_ground(w: float, h: float, stone: Color, light: Color,
		dark: Color, accent: Color, style: String = "lajes",
		rune_offset: float = 0.0) -> void:
	# Veu atras das equipes sobre os props, sob o chao (v1.9).
	_sc_stage_contrast(w, h)
	var geo: Dictionary = _battle_geometry(w, h)
	var center: Vector2 = geo["center"]
	var rx: float = float(geo["rx"])
	var ry: float = float(geo["ry"])
	# Degrau externo: frente da plataforma com espessura (o painel
	# cobre a parte de baixo; a borda visivel ganha volume).
	PixelKit.px_polygon(self, _ellipse_points(center + Vector2(0, 20),
		rx + 30, ry + 17), dark.darkened(0.45))
	PixelKit.px_polygon(self, _ellipse_points(center + Vector2(0, 10),
		rx + 16, ry + 9), dark.darkened(0.15))
	# Anel de luz do astro refletido na borda de tras (rim light do
	# chao na cor do cenario: verde Celus, vermelho Sukun etc.).
	PixelKit.px_ring(self, center, rx + 6.0,
		Color(accent.r, accent.g, accent.b, 0.55), 5.0, ry / rx,
		PI * 1.05, PI * 1.95)
	var rings: int = 9
	for i in range(rings, 0, -1):
		var t: float = float(i) / float(rings)
		var color: Color = dark.lerp(stone, 1.0 - t * 0.85)
		if i <= 3:
			color = color.lerp(light, 0.30)
		# Lado do chefao (direita) levemente tingido pelo destaque:
		# a luz do astro/chefao banha metade do palco.
		PixelKit.px_polygon(self, _ellipse_points(center,
			rx * t, ry * t), color)
	# Banho de luz do destaque no centro-direita do chao (discreto,
	# nao compete com os pads nem com o anel de turno).
	PixelKit.px_disc(self,
		Vector2(w * 0.58, float(geo["front_y"]) - 26.0), w * 0.20,
		Color(accent.r, accent.g, accent.b, 0.07), 0.30)
	if style == "madeira":
		# Tabuas do dojo: linhas horizontais em perspectiva + juntas.
		for i in 7:
			var t: float = float(i) / 6.0
			var y: float = lerpf(float(geo["back_y"]) - 14.0,
				float(geo["panel_top"]) + 8.0, t * t)
			var half: float = rx * sqrt(maxf(0.05,
				1.0 - pow((y - center.y) / ry, 2.0)))
			PixelKit.px_line(self, Vector2(center.x - half, y),
				Vector2(center.x + half, y),
				Color(dark.r, dark.g, dark.b, 0.65), 3.0)
		for i in 9:
			var x: float = center.x + (float(i) - 4.0) * rx * 0.20
			PixelKit.px_line(self,
				Vector2(center.x + (x - center.x) * 0.55,
					float(geo["back_y"]) - 8.0),
				Vector2(x, float(geo["panel_top"]) + 6.0),
				Color(dark.r, dark.g, dark.b, 0.45), 2.5)
	else:
		for i in 24:
			var a: float = float(i) / 24.0 * TAU
			PixelKit.px_line(self,
				center + Vector2(cos(a) * rx * 0.30,
					sin(a) * ry * 0.30),
				center + Vector2(cos(a) * rx * 0.985,
					sin(a) * ry * 0.985),
				Color(dark.r, dark.g, dark.b, 0.5), 2.5)
		for t in [0.45, 0.62, 0.79, 0.92]:
			PixelKit.px_polyline(self,
				_ellipse_points(center, rx * t, ry * t)
				+ PackedVector2Array([center + Vector2(rx * t, 0)]),
				Color(dark.r, dark.g, dark.b, 0.45), 2.5)
	# Emblema central ENTRE as fileiras (antes ficava atras do
	# painel de acoes e ninguem via): anel + losango no meio do palco.
	var emblem: Vector2 = Vector2(w * 0.5,
		(float(geo["front_y"]) + float(geo["back_y"])) * 0.5 + 12.0)
	PixelKit.px_ring(self, emblem, rx * 0.24,
		Color(accent.r, accent.g, accent.b, 0.85), 6.0, 0.30)
	PixelKit.px_ring(self, emblem, rx * 0.20,
		Color(1, 1, 1, 0.45), 4.0, 0.30)
	PixelKit.px_diamond(self, emblem, 20.0,
		Color(accent.r, accent.g, accent.b, 0.75))
	PixelKit.px_disc(self, emblem, 7.0, Color(1, 1, 1, 0.9), 0.6)
	PixelKit.px_ring(self, center, rx,
		Color(light.r, light.g, light.b, 0.9), 6.0, ry / rx,
		PI * 0.06, PI * 0.94)
	if style == "rachado":
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = 90210 + int(rune_offset * 1000.0)
		for i in 12:
			var p: Vector2 = Vector2(
				center.x + rng.randf_range(-0.85, 0.85) * rx,
				rng.randf_range(float(geo["back_y"]) - 6.0,
					float(geo["panel_top"]) - 4.0))
			for seg in 4:
				var next: Vector2 = p + Vector2(
					rng.randf_range(-52, 52), rng.randf_range(-6, 18))
				PixelKit.px_line(self, p, next,
					Color(accent.r, accent.g, accent.b, 0.9), 5.0)
				PixelKit.px_line(self, p, next,
					Color(1, 1, 1, 0.30), 2.0)
				p = next
	elif style == "runico" or style == "portal":
		# Anel de runas na borda visivel do palco; rune_offset gira
		# o anel por andar da Torre (microvariacao).
		var rune_center: Vector2 = Vector2(w * 0.5,
			(float(geo["front_y"]) + float(geo["back_y"])) * 0.5 + 10.0)
		var rune_rx: float = rx * 0.88
		var rune_ry: float = (float(geo["front_y"])
			- float(geo["back_y"])) * 0.62
		for i in 36:
			var a: float = float(i) / 36.0 * TAU + rune_offset
			var pos: Vector2 = rune_center + Vector2(
				cos(a) * rune_rx, sin(a) * rune_ry)
			if pos.y > float(geo["panel_top"]) - 6.0:
				continue
			if i % 3 == 0:
				PixelKit.px_diamond(self, pos, 10.0,
					Color(accent.r, accent.g, accent.b, 0.95))
			else:
				draw_rect(Rect2(PixelKit.snap(pos.x) - 3,
					PixelKit.snap(pos.y) - 3, 6, 6),
					Color(accent.r, accent.g, accent.b, 0.65))
		if style == "portal":
			for ring_i in 3:
				PixelKit.px_ring(self, emblem,
					rx * (0.34 + 0.10 * float(ring_i)),
					Color(accent.r, accent.g, accent.b,
						0.55 - 0.13 * float(ring_i)), 5.0, 0.30)
	# Pads por ultimo: sombra de contato sempre sobre o desenho.
	_sc_contact_pads(w, h, accent)


## Portao torii pixel: pilares, verga dupla com pontas levantadas e
## placa-losango central. Silhueta escura com filete de destaque.
func _sc_torii(cx: float, base_y: float, width: float, height: float,
		body: Color, accent: Color) -> void:
	var pw: float = width * 0.075
	var top_y: float = base_y - height
	for side in [-1.0, 1.0]:
		var x: float = cx + side * width * 0.36
		draw_rect(Rect2(x - pw * 0.5, top_y + height * 0.10, pw,
			height * 0.90), body)
		draw_rect(Rect2(x - pw * 0.5, top_y + height * 0.10, pw * 0.32,
			height * 0.90), body.lightened(0.22))
		draw_rect(Rect2(x - pw * 0.75, base_y - 14, pw * 1.5, 14),
			body.darkened(0.2))
	# Verga superior (kasagi) com pontas subindo em degraus.
	var kasagi: PackedVector2Array = PackedVector2Array([
		Vector2(cx - width * 0.56, top_y + height * 0.045),
		Vector2(cx - width * 0.50, top_y),
		Vector2(cx + width * 0.50, top_y),
		Vector2(cx + width * 0.56, top_y + height * 0.045),
		Vector2(cx + width * 0.50, top_y + height * 0.10),
		Vector2(cx - width * 0.50, top_y + height * 0.10)])
	PixelKit.px_polygon(self, kasagi, body)
	PixelKit.px_line(self, Vector2(cx - width * 0.50, top_y + 4),
		Vector2(cx + width * 0.50, top_y + 4),
		Color(accent.r, accent.g, accent.b, 0.85), 4.0)
	# Verga inferior (nuki) + pilar central curto com placa.
	draw_rect(Rect2(cx - width * 0.46, top_y + height * 0.24,
		width * 0.92, height * 0.055), body)
	draw_rect(Rect2(cx - pw * 0.32, top_y + height * 0.10, pw * 0.64,
		height * 0.20), body)
	PixelKit.px_diamond(self, Vector2(cx, top_y + height * 0.20),
		height * 0.055, accent, body.darkened(0.3))


## Pilar de pedra com capitel; broken = topo quebrado em degraus.
func _sc_pillar(x: float, base_y: float, height: float, stone: Color,
		dark: Color, accent: Color, broken: bool = false) -> void:
	var pw: float = 36.0
	var top_y: float = base_y - height
	draw_rect(Rect2(x - pw * 0.5, top_y, pw, height), dark)
	draw_rect(Rect2(x - pw * 0.5, top_y, pw * 0.34, height), stone)
	for i in 4:
		var y: float = base_y - height * (0.20 + 0.2 * float(i))
		if y > top_y + 10:
			draw_rect(Rect2(x - pw * 0.58, y, pw * 1.16, 7.0), stone)
	draw_rect(Rect2(x - 3.0, top_y + 12, 6.0, height - 26),
		Color(accent.r, accent.g, accent.b, 0.5))
	if broken:
		var jag: PackedVector2Array = PackedVector2Array([
			Vector2(x - pw * 0.5, top_y + 26), Vector2(x - pw * 0.18, top_y),
			Vector2(x + pw * 0.05, top_y + 18), Vector2(x + pw * 0.28, top_y + 4),
			Vector2(x + pw * 0.5, top_y + 30), Vector2(x + pw * 0.5, top_y + 40),
			Vector2(x - pw * 0.5, top_y + 40)])
		PixelKit.px_polygon(self, jag, stone)
	else:
		draw_rect(Rect2(x - pw * 0.74, top_y - 16, pw * 1.48, 18), stone)
		draw_rect(Rect2(x - pw * 0.74, top_y - 16, pw * 1.48, 5),
			Color(accent.r, accent.g, accent.b, 0.8))


## Estandarte vertical pendurado com losango (torn = ponta rasgada).
func _sc_banner(x: float, top_y: float, bw: float, bh: float,
		color: Color, torn: bool = false) -> void:
	PixelKit.px_line(self, Vector2(x - bw * 0.62, top_y - 6),
		Vector2(x + bw * 0.62, top_y - 6), _sc("#0a0c22", 0.9), 5.0)
	var pts: PackedVector2Array
	if torn:
		pts = PackedVector2Array([
			Vector2(x - bw * 0.5, top_y), Vector2(x + bw * 0.5, top_y),
			Vector2(x + bw * 0.5, top_y + bh * 0.62),
			Vector2(x + bw * 0.12, top_y + bh),
			Vector2(x - bw * 0.05, top_y + bh * 0.7),
			Vector2(x - bw * 0.5, top_y + bh * 0.88)])
	else:
		pts = PackedVector2Array([
			Vector2(x - bw * 0.5, top_y), Vector2(x + bw * 0.5, top_y),
			Vector2(x + bw * 0.5, top_y + bh),
			Vector2(x, top_y + bh * 0.82),
			Vector2(x - bw * 0.5, top_y + bh)])
	PixelKit.px_polygon(self, pts, Color(color.r, color.g, color.b, 0.94))
	PixelKit.px_diamond(self, Vector2(x, top_y + bh * 0.32), bw * 0.26,
		Color(1, 1, 1, 0.92), color.darkened(0.3))


## Lanterna de pedra acesa (santuario): base, poste, caixa de fogo
## brilhante, telhado e joia no topo.
func _sc_lantern(x: float, base_y: float, s: float, stone: Color,
		dark: Color, flame: Color) -> void:
	draw_rect(Rect2(x - 16 * s, base_y - 10 * s, 32 * s, 10 * s), dark)
	draw_rect(Rect2(x - 6 * s, base_y - 52 * s, 12 * s, 44 * s), stone)
	draw_rect(Rect2(x - 17 * s, base_y - 62 * s, 34 * s, 10 * s), dark)
	PixelKit.px_ring(self, Vector2(x, base_y - 78 * s), 34 * s,
		Color(flame.r, flame.g, flame.b, 0.30), 8.0)
	draw_rect(Rect2(x - 15 * s, base_y - 92 * s, 30 * s, 30 * s), dark)
	draw_rect(Rect2(x - 9 * s, base_y - 87 * s, 18 * s, 20 * s), flame)
	PixelKit.px_disc(self, Vector2(x, base_y - 77 * s), 6 * s,
		Color(1, 1, 1, 0.95))
	var roof: PackedVector2Array = PackedVector2Array([
		Vector2(x - 24 * s, base_y - 92 * s), Vector2(x - 12 * s, base_y - 108 * s),
		Vector2(x + 12 * s, base_y - 108 * s), Vector2(x + 24 * s, base_y - 92 * s)])
	PixelKit.px_polygon(self, roof, stone)
	PixelKit.px_diamond(self, Vector2(x, base_y - 116 * s), 7 * s, flame)


## Arvore morta em silhueta (galhos em escadinha).
func _sc_dead_tree(x: float, base_y: float, s: float, color: Color,
		flip: float = 1.0) -> void:
	# Tronco em segmentos retangulares afunilando (v1.9: o poligono
	# antigo falhava na triangulacao -- "Invalid polygon data" no
	# cap3/Sukun -- e a arvore desenhava sem tronco).
	for seg in 5:
		var t: float = float(seg) / 5.0
		var seg_h: float = 168.0 * s / 5.0
		var seg_w: float = lerpf(27.0, 9.0, t) * s
		var lean: float = flip * lerpf(0.0, 13.0, t) * s
		draw_rect(Rect2(x + lean - seg_w * 0.5,
			base_y - seg_h * float(seg + 1), seg_w, seg_h + 2), color)
	# Raizes na base.
	PixelKit.px_line(self, Vector2(x - 4 * s, base_y - 6 * s),
		Vector2(x - 26 * s, base_y), color, 7.0 * s)
	PixelKit.px_line(self, Vector2(x + 4 * s, base_y - 6 * s),
		Vector2(x + 26 * s, base_y), color, 7.0 * s)
	var branches: Array = [
		[0.0, -118, -64, -158], [2, -132, 58, -176], [-2, -96, -52, -118],
		[4, -104, 48, -128], [-58, -152, -84, -182], [52, -168, 82, -188],
		[-48, -114, -72, -128], [44, -124, 70, -138]]
	for b in branches:
		PixelKit.px_line(self,
			Vector2(x + flip * float(b[0]) * s, base_y + float(b[1]) * s),
			Vector2(x + flip * float(b[2]) * s, base_y + float(b[3]) * s),
			color, 6.0 * s)


## Ilha/rocha flutuante pixel: topo plano, ponta embaixo, estratos.
func _sc_floating_rock(cx: float, cy: float, rw: float, rh: float,
		body: Color, top: Color, accent: Color,
		tilt: float = 0.0) -> void:
	# tilt (rad) inclina a ilha inteira: mundo partido sem custo.
	var rot := func(pt: Vector2) -> Vector2:
		var d: Vector2 = pt - Vector2(cx, cy)
		return Vector2(cx, cy) + Vector2(
			d.x * cos(tilt) - d.y * sin(tilt),
			d.x * sin(tilt) + d.y * cos(tilt))
	var raw: Array = [
		Vector2(cx - rw * 0.5, cy), Vector2(cx - rw * 0.34, cy - rh * 0.16),
		Vector2(cx + rw * 0.36, cy - rh * 0.16), Vector2(cx + rw * 0.5, cy),
		Vector2(cx + rw * 0.26, cy + rh * 0.42),
		Vector2(cx + rw * 0.05, cy + rh), Vector2(cx - rw * 0.22, cy + rh * 0.5)]
	var pts: PackedVector2Array = PackedVector2Array()
	for pt in raw:
		pts.append(rot.call(pt))
	PixelKit.px_polygon(self, pts, body)
	var top_pts: PackedVector2Array = PackedVector2Array([
		rot.call(Vector2(cx - rw * 0.36, cy - rh * 0.16)),
		rot.call(Vector2(cx + rw * 0.36, cy - rh * 0.16)),
		rot.call(Vector2(cx + rw * 0.36, cy - rh * 0.02)),
		rot.call(Vector2(cx - rw * 0.36, cy - rh * 0.02))])
	PixelKit.px_polygon(self, top_pts, top)
	PixelKit.px_line(self, rot.call(Vector2(cx - rw * 0.36, cy - rh * 0.02)),
		rot.call(Vector2(cx + rw * 0.36, cy - rh * 0.02)),
		Color(accent.r, accent.g, accent.b, 0.8), 4.0)
	for i in 3:
		var y: float = cy + rh * (0.18 + 0.2 * float(i))
		var half: float = rw * (0.34 - 0.09 * float(i))
		PixelKit.px_line(self, rot.call(Vector2(cx - half, y)),
			rot.call(Vector2(cx + half, y)), body.darkened(0.35), 4.0)
	# Pedrinhas caindo embaixo da ilha.
	PixelKit.px_diamond(self, Vector2(cx - rw * 0.18, cy + rh * 1.22),
		6.0, body.lightened(0.15))
	PixelKit.px_diamond(self, Vector2(cx + rw * 0.14, cy + rh * 1.38),
		4.5, body.lightened(0.1))


## Cristal facetado pixel com brilho e halo escalonado.
func _sc_crystal(cx: float, base_y: float, height: float, color: Color) -> void:
	var cw: float = height * 0.30
	PixelKit.px_ring(self, Vector2(cx, base_y - height * 0.45),
		height * 0.52, Color(color.r, color.g, color.b, 0.22), 8.0)
	var pts: PackedVector2Array = PackedVector2Array([
		Vector2(cx - cw * 0.5, base_y), Vector2(cx - cw * 0.34, base_y - height * 0.62),
		Vector2(cx, base_y - height), Vector2(cx + cw * 0.34, base_y - height * 0.62),
		Vector2(cx + cw * 0.5, base_y)])
	PixelKit.px_polygon(self, pts, color.darkened(0.25))
	var facet: PackedVector2Array = PackedVector2Array([
		Vector2(cx - cw * 0.34, base_y - height * 0.62),
		Vector2(cx, base_y - height), Vector2(cx, base_y),
		Vector2(cx - cw * 0.5, base_y)])
	PixelKit.px_polygon(self, facet, color)
	PixelKit.px_line(self, Vector2(cx, base_y - height),
		Vector2(cx, base_y), Color(1, 1, 1, 0.75), 3.0)
	PixelKit.px_diamond(self, Vector2(cx, base_y - height * 0.55),
		height * 0.07, Color(1, 1, 1, 0.9))


## Faixa de nuvens/nevoa pixel (discos achatados deterministas).
func _sc_cloud_band(w: float, y: float, color: Color, alpha: float,
		seed_value: int, puff_r: float = 46.0) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var x: float = -30.0
	while x < w + 30.0:
		var r: float = puff_r * rng.randf_range(0.7, 1.35)
		PixelKit.px_disc(self,
			Vector2(x, y + rng.randf_range(-9, 9)), r,
			Color(color.r, color.g, color.b, alpha), 0.42)
		x += r * rng.randf_range(0.9, 1.3)


## Fileira de velas acesas (santuario do rei).
func _sc_candles(x0: float, x1: float, y: float, count: int,
		flame: Color, s: float = 1.0) -> void:
	for i in count:
		var t: float = float(i) / float(maxi(1, count - 1))
		var x: float = lerpf(x0, x1, t)
		draw_rect(Rect2(x - 5 * s, y - 20 * s, 10 * s, 20 * s),
			_sc("#e8dcc0"))
		_sc_ring(Vector2(x, y - 30 * s), 19.0 * s,
			Color(flame.r, flame.g, flame.b, 0.35), 6.0)
		var f: PackedVector2Array = PackedVector2Array([
			Vector2(x - 6 * s, y - 20 * s), Vector2(x, y - 42 * s),
			Vector2(x + 6 * s, y - 20 * s)])
		PixelKit.px_polygon(self, f, flame)
		PixelKit.px_disc(self, Vector2(x, y - 26 * s), 3.5 * s,
			Color(1, 1, 1, 0.95))



## Camada distante (v1.9, profundidade): silhuetas baixas e
## translucidas no horizonte -- pagodes/torres/pinaculos atras de
## tudo, com veu de atmosfera por cima. kind: pagode | torre | pinaculo.
func _sc_far_silhouette(w: float, h: float, color: Color,
		kind: String, seed_value: int) -> void:
	var horizon: float = h * 0.60
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var faint: Color = Color(color.r, color.g, color.b, 0.55)
	for i in 7:
		var x: float = w * (0.06 + 0.147 * float(i))
		if absf(x - w * 0.5) < w * 0.10:
			continue # centro livre p/ o astro/portao do cenario
		var tall: float = h * rng.randf_range(0.10, 0.20)
		match kind:
			"pagode":
				_draw_pagoda(Vector2(x, horizon), tall, faint)
			"torre":
				var tw: float = tall * 0.34
				draw_rect(Rect2(x - tw * 0.5, horizon - tall, tw, tall),
					faint)
				PixelKit.px_polygon(self, PackedVector2Array([
					Vector2(x - tw * 0.72, horizon - tall),
					Vector2(x, horizon - tall * 1.28),
					Vector2(x + tw * 0.72, horizon - tall)]), faint)
				draw_rect(Rect2(x - 3, horizon - tall * 0.78, 6, 10),
					Color(1.0, 0.85, 0.5, 0.7))
			_:
				PixelKit.px_polygon(self, PackedVector2Array([
					Vector2(x - tall * 0.30, horizon),
					Vector2(x - tall * 0.06, horizon - tall),
					Vector2(x + tall * 0.10, horizon - tall * 0.72),
					Vector2(x + tall * 0.32, horizon)]), faint)
	# Veu de atmosfera sobre a camada distante (separa os planos).
	draw_rect(Rect2(0, horizon - h * 0.22, w, h * 0.22),
		Color(0.55, 0.65, 0.95, 0.07))


## Arquibancada distante com torcida (cap. 1: a arena tem publico,
## nao so o portao). Arcos laterais atras das equipes, centro livre.
func _sc_distant_stands(w: float, h: float) -> void:
	var geo: Dictionary = _battle_geometry(w, h)
	var center: Vector2 = Vector2(w * 0.5, float(geo["front_y"]) + 30.0)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2027
	var crowd_colors: Array = ["#ffd9a0", "#ff9a7a", "#8ac6ff",
		"#b8ffc9", "#ffb3d1", "#fff3d6"]
	for tier in 4:
		var rx: float = w * (0.40 + 0.035 * float(tier))
		var ry: float = h * (0.16 + 0.028 * float(tier))
		PixelKit.px_ring(self, center, rx,
			_sc("#22355c", 0.85), h * 0.030, ry / rx, PI * 1.02,
			PI * 1.98)
		for i in 46:
			var a: float = PI + (float(i) + rng.randf()) / 46.0 * PI
			if absf(cos(a)) < 0.24:
				continue
			var pos: Vector2 = center + Vector2(cos(a) * rx,
				sin(a) * ry + rng.randf_range(-4, 4))
			var c: Color = Color.html(String(
				crowd_colors[rng.randi_range(0, crowd_colors.size() - 1)]))
			c.a = 0.65
			draw_rect(Rect2(PixelKit.snap(pos.x),
				PixelKit.snap(pos.y), 5, 5), c)


## Cipo/raiz pendurada do topo (Celus): curva em degraus com folhas.
func _sc_vine(x: float, length: float, color: Color,
		leaf: Color, seed_value: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var p: Vector2 = Vector2(x, -6)
	var sway: float = rng.randf_range(-16.0, 16.0)
	for seg in 6:
		var next: Vector2 = Vector2(
			x + sway * sin(float(seg + 1) / 6.0 * PI * 0.9),
			length * float(seg + 1) / 6.0)
		PixelKit.px_line(self, p, next, color, 7.0)
		if seg % 2 == 0:
			PixelKit.px_diamond(self,
				next + Vector2(12.0 if seg % 4 == 0 else -12.0, 4),
				9.0, Color(leaf.r, leaf.g, leaf.b, 0.85))
		p = next


## Anel de runas flutuantes ao redor do astro (eclipse/portal):
## losangos em circulo com tamanhos alternados, giro por offset.
func _sc_rune_ring(pos: Vector2, r: float, color: Color,
		offset: float = 0.0, count: int = 16) -> void:
	for i in count:
		var a: float = float(i) / float(count) * TAU + offset
		var pt: Vector2 = pos + Vector2(cos(a), sin(a)) * r
		PixelKit.px_diamond(self, pt, 11.0 if i % 4 == 0 else 7.0,
			Color(color.r, color.g, color.b,
				0.95 if i % 4 == 0 else 0.6))


## Raio pixel em zigue-zague (guardiao do ceu / tempestade).
func _sc_lightning(x: float, y0: float, y1: float, color: Color,
		seed_value: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var pts: PackedVector2Array = PackedVector2Array()
	var steps: int = 7
	for i in steps + 1:
		var t: float = float(i) / float(steps)
		pts.append(Vector2(x + (rng.randf_range(-26, 26)
			if i > 0 and i < steps else 0.0), lerpf(y0, y1, t)))
	PixelKit.px_polyline(self, pts,
		Color(color.r, color.g, color.b, 0.35), 9.0)
	PixelKit.px_polyline(self, pts, color, 4.0)


## Cachoeira caindo de ilha suspensa: filetes ciano tracejados.
func _sc_waterfall(x: float, y0: float, y1: float, width: float) -> void:
	var y: float = y0
	var row: int = 0
	while y < y1:
		var alpha: float = lerpf(0.75, 0.12, (y - y0) / maxf(1.0, y1 - y0))
		for col in 3:
			if (row + col) % 2 == 0:
				draw_rect(Rect2(x - width * 0.5
					+ float(col) * width / 3.0, y, width / 3.0 - 3, 12),
					_sc("#7de8ff", alpha))
		y += 16.0
		row += 1

# ---------------------------------------------------------- capitulo 1
func _sc_cap1_portao(w: float, h: float) -> void:
	var horizon: float = h * 0.60
	_sc_sky(["#10244d", "#1f4a7d", "#3d8a8a", "#ffb36b"], w, h, horizon, 0.3)
	_sc_disc(Vector2(w * 0.5, h * 0.375), h * 0.16,
		_sc("#ffd98a"), _sc("#fff3d6"))
	_draw_birds(w, h)
	_sc_mountains(w, h, horizon, _sc("#3d5e84"), _sc("#1e3652"))
	_sc_far_silhouette(w, h, _sc("#2c4a72"), "pagode", 11)
	_sc_cloud_band(w, h * 0.20, _sc("#1d3a5e"), 0.55, 41, 40.0)
	_sc_distant_stands(w, h)
	# Portao da arena no centro, sol nascendo atras dele.
	_sc_torii(w * 0.5, h * 0.635, w * 0.27, h * 0.47,
		_sc("#101c38"), _sc("#f5b921"))
	_sc_banner(w * 0.448, h * 0.335, 32, h * 0.15, _sc("#2563c9"))
	_sc_banner(w * 0.552, h * 0.335, 32, h * 0.15, _sc("#d96a1e"))
	# Pilares nas bordas extremas: emolduram sem ficar atras da
	# fileira de tras (x 0.075/0.925).
	_sc_pillar(w * 0.028, h * 0.66, h * 0.34, _sc("#5f7086"),
		_sc("#2c3a52"), _sc("#35d6ff"))
	_sc_pillar(w * 0.972, h * 0.66, h * 0.34, _sc("#5f7086"),
		_sc("#2c3a52"), _sc("#35d6ff"))
	_sc_ground(w, h, _sc("#70829c"), _sc("#a8bccf"), _sc("#3d4e6e"),
		_sc("#f5b921"), "lajes")


# ------------------------------------------------------- chefao Celus
func _sc_chefao_celus(w: float, h: float) -> void:
	var horizon: float = h * 0.60
	_sc_sky(["#081830", "#14334a", "#1e6e52", "#7d5e2e"], w, h, horizon, 0.5)
	_sc_mountains(w, h, horizon, _sc("#17352e"), _sc("#0a1f24"), 0.04)
	_sc_far_silhouette(w, h, _sc("#123528"), "pinaculo", 23)
	# Cipos pendurados emoldurando o nucleo (floresta viva).
	_sc_vine(w * 0.10, h * 0.30, _sc("#14301f"), _sc("#43d17c"), 31)
	_sc_vine(w * 0.22, h * 0.20, _sc("#14301f"), _sc("#43d17c"), 32)
	_sc_vine(w * 0.90, h * 0.34, _sc("#14301f"), _sc("#43d17c"), 33)
	_sc_vine(w * 0.78, h * 0.22, _sc("#14301f"), _sc("#43d17c"), 34)
	# Halo dourado fraco atras do nucleo (assinatura da casa).
	_sc_ring(Vector2(w * 0.5, h * 0.40), h * 0.27,
		_sc("#f5b921", 0.4), 7.0)
	_sc_ring(Vector2(w * 0.5, h * 0.40), h * 0.31,
		_sc("#35d6ff", 0.22), 5.0)
	# Casulo-nucleo rachado: ovo escuro, fendas brilhantes, coracao.
	var egg: Vector2 = Vector2(w * 0.5, h * 0.43)
	PixelKit.px_disc(self, egg, h * 0.155, _sc("#1e3a2a"), 1.28)
	PixelKit.px_disc(self, egg + Vector2(-h * 0.03, -h * 0.03),
		h * 0.125, _sc("#2e5e3a"), 1.28)
	PixelKit.px_disc(self, egg + Vector2(-h * 0.045, -h * 0.06),
		h * 0.07, _sc("#43d17c", 0.55), 1.2)
	_sc_ring(egg, h * 0.155, _sc("#7de8a0", 0.85), 6.0, 0.0, TAU, 1.28)
	var cracks: Array = [
		[0.0, -0.16, -0.035, -0.07, 0.01, 0.0, -0.03, 0.09, 0.015, 0.17],
		[-0.09, -0.08, -0.045, -0.03, -0.08, 0.03, -0.04, 0.10],
		[0.085, -0.06, 0.04, 0.0, 0.075, 0.07, 0.035, 0.13]]
	for crack in cracks:
		var pts: PackedVector2Array = PackedVector2Array()
		for i in range(0, crack.size(), 2):
			pts.append(egg + Vector2(float(crack[i]) * w,
				float(crack[i + 1]) * h))
		PixelKit.px_polyline(self, pts, _sc("#d9ffe2", 0.95), 6.0)
	PixelKit.px_diamond(self, egg, h * 0.058, _sc("#eaffea"),
		_sc("#43d17c"))
	# Raizes saindo da base do casulo e casulos menores dos lados.
	for side in [-1.0, 1.0]:
		for i in 3:
			var y0: float = h * (0.56 + 0.025 * float(i))
			PixelKit.px_polyline(self, PackedVector2Array([
				Vector2(w * 0.5 + side * w * 0.03, y0 - h * 0.04),
				Vector2(w * 0.5 + side * w * (0.10 + 0.03 * float(i)), y0),
				Vector2(w * 0.5 + side * w * (0.17 + 0.035 * float(i)),
					y0 + h * 0.035)]), _sc("#14301f"), 9.0 - 2.0 * float(i))
		var small: Vector2 = Vector2(w * (0.5 + side * 0.185), h * 0.575)
		PixelKit.px_disc(self, small, h * 0.045, _sc("#24503a"), 1.25)
		PixelKit.px_disc(self, small + Vector2(-4, -6), h * 0.026,
			_sc("#43d17c", 0.6), 1.2)
	_sc_pillar(w * 0.028, h * 0.66, h * 0.30, _sc("#4a6e5a"),
		_sc("#1c3328"), _sc("#43d17c"), true)
	_sc_pillar(w * 0.972, h * 0.66, h * 0.36, _sc("#4a6e5a"),
		_sc("#1c3328"), _sc("#43d17c"), true)
	# Esporos subindo (deterministas).
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 60606
	for i in 42:
		var p: Vector2 = Vector2(rng.randf() * w,
			h * rng.randf_range(0.16, 0.62))
		draw_rect(Rect2(PixelKit.snap(p.x), PixelKit.snap(p.y), 4, 4),
			_sc("#b8ffc9", rng.randf_range(0.25, 0.8)))
	_sc_ground(w, h, _sc("#4e7260"), _sc("#86b294"), _sc("#274435"),
		_sc("#43d17c"), "rachado")


# ---------------------------------------------------------- capitulo 2
func _sc_cap2_eclipse(w: float, h: float) -> void:
	var horizon: float = h * 0.60
	_sc_sky(["#0d1240", "#2a1e66", "#52288a", "#8a3a72"], w, h, horizon, 0.9)
	_sc_eclipse(Vector2(w * 0.5, h * 0.34), h * 0.118, _sc("#f5b921"))
	_sc_rune_ring(Vector2(w * 0.5, h * 0.34), h * 0.205,
		_sc("#35d6ff"), 0.20, 16)
	_sc_far_silhouette(w, h, _sc("#2c1e5e"), "pinaculo", 41)
	_sc_cloud_band(w, h * 0.17, _sc("#241254"), 0.6, 77, 42.0)
	_sc_floating_rock(w * 0.20, h * 0.30, w * 0.13, h * 0.13,
		_sc("#3d2c72"), _sc("#634a99"), _sc("#35d6ff"))
	_sc_floating_rock(w * 0.80, h * 0.27, w * 0.15, h * 0.15,
		_sc("#3d2c72"), _sc("#634a99"), _sc("#b45cff"))
	_sc_floating_rock(w * 0.365, h * 0.20, w * 0.075, h * 0.085,
		_sc("#33245e"), _sc("#523e84"), _sc("#35d6ff"))
	_sc_floating_rock(w * 0.635, h * 0.20, w * 0.075, h * 0.085,
		_sc("#33245e"), _sc("#523e84"), _sc("#f5b921"))
	_sc_floating_rock(w * 0.395, h * 0.52, w * 0.07, h * 0.08,
		_sc("#33245e"), _sc("#523e84"), _sc("#b45cff"))
	_sc_floating_rock(w * 0.605, h * 0.52, w * 0.07, h * 0.08,
		_sc("#33245e"), _sc("#523e84"), _sc("#35d6ff"))
	_sc_pillar(w * 0.028, h * 0.66, h * 0.38, _sc("#554a78"),
		_sc("#2a2150"), _sc("#b45cff"))
	_sc_pillar(w * 0.972, h * 0.66, h * 0.32, _sc("#554a78"),
		_sc("#2a2150"), _sc("#35d6ff"), true)
	_sc_banner(w * 0.13, h * 0.34, 32, h * 0.16, _sc("#471a6e"))
	_sc_banner(w * 0.87, h * 0.34, 32, h * 0.16, _sc("#2563c9"))
	_sc_ground(w, h, _sc("#5c548c"), _sc("#948cc2"), _sc("#342c5e"),
		_sc("#35d6ff"), "runico")


# -------------------------------------------------- chefao Gokun Negro
func _sc_chefao_gokun_negro(w: float, h: float) -> void:
	var horizon: float = h * 0.60
	_sc_sky(["#160a24", "#42163d", "#7d244a", "#a83a36"], w, h, horizon, 0.55)
	_sc_eclipse(Vector2(w * 0.5, h * 0.34), h * 0.125,
		_sc("#ff4a4a"), true)
	_sc_cloud_band(w, h * 0.16, _sc("#200e2c"), 0.65, 99, 44.0)
	_sc_cloud_band(w, h * 0.55, _sc("#2e1226"), 0.5, 55, 52.0)
	# Ilhas INCLINADAS: o mundo do heroi negro esta partido.
	_sc_floating_rock(w * 0.19, h * 0.32, w * 0.14, h * 0.16,
		_sc("#47204f"), _sc("#7d3a5e"), _sc("#ff4a4a"), -0.16)
	_sc_floating_rock(w * 0.81, h * 0.29, w * 0.12, h * 0.13,
		_sc("#47204f"), _sc("#7d3a5e"), _sc("#f5b921"), 0.13)
	_sc_floating_rock(w * 0.34, h * 0.47, w * 0.08, h * 0.09,
		_sc("#3a1a44"), _sc("#63306e"), _sc("#ff8c2e"), 0.22)
	_sc_floating_rock(w * 0.67, h * 0.18, w * 0.07, h * 0.08,
		_sc("#3a1a44"), _sc("#63306e"), _sc("#ff4a4a"), -0.20)
	_sc_pillar(w * 0.028, h * 0.66, h * 0.34, _sc("#5e4a5e"),
		_sc("#2e1a33"), _sc("#ff4a4a"), true)
	_sc_pillar(w * 0.972, h * 0.66, h * 0.40, _sc("#5e4a5e"),
		_sc("#2e1a33"), _sc("#ff4a4a"), true)
	_sc_banner(w * 0.13, h * 0.33, 32, h * 0.17, _sc("#7d1a1a"), true)
	_sc_banner(w * 0.87, h * 0.33, 32, h * 0.17, _sc("#3d1a5e"), true)
	# Brasas no ar.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 777001
	for i in 36:
		var p: Vector2 = Vector2(rng.randf() * w,
			h * rng.randf_range(0.18, 0.64))
		draw_rect(Rect2(PixelKit.snap(p.x), PixelKit.snap(p.y), 4, 4),
			_sc("#ffb02e", rng.randf_range(0.3, 0.9)))
	_sc_ground(w, h, _sc("#5e465c"), _sc("#99788c"), _sc("#332136"),
		_sc("#ff5a3a"), "rachado")


# ---------------------------------------------------------- capitulo 3
func _sc_cap3_santuario(w: float, h: float) -> void:
	var horizon: float = h * 0.60
	_sc_sky(["#0a1a36", "#183a5c", "#2a5e6e", "#527d6e"], w, h, horizon, 0.8)
	_sc_disc(Vector2(w * 0.5, h * 0.30), h * 0.095,
		_sc("#bfe8ff"), _sc("#ffffff"))
	_sc_mountains(w, h, horizon, _sc("#16303e"), _sc("#0a1c28"), 0.09)
	_sc_far_silhouette(w, h, _sc("#122c3a"), "pagode", 53)
	# Torii do santuario maldito: madeira escura, filete ciano frio.
	_sc_torii(w * 0.5, h * 0.63, w * 0.40, h * 0.46,
		_sc("#2e1c22"), _sc("#35d6ff"))
	_sc_banner(w * 0.43, h * 0.34, 32, h * 0.14, _sc("#7d2438"))
	_sc_banner(w * 0.57, h * 0.34, 32, h * 0.14, _sc("#7d2438"))
	_sc_dead_tree(w * 0.045, h * 0.66, h / 720.0, _sc("#0a1420"), 1.0)
	_sc_dead_tree(w * 0.955, h * 0.66, h / 720.0, _sc("#0a1420"), -1.0)
	# Lanternas ENTRE as posicoes da formacao (antes ficavam atras
	# dos sprites da frente) e um pouco maiores.
	_sc_lantern(w * 0.145, h * 0.665, h / 720.0 * 1.15, _sc("#4a5e66"),
		_sc("#24343e"), _sc("#ffb02e"))
	_sc_lantern(w * 0.855, h * 0.665, h / 720.0 * 1.15, _sc("#4a5e66"),
		_sc("#24343e"), _sc("#ffb02e"))
	_sc_lantern(w * 0.30, h * 0.645, h / 720.0 * 0.85, _sc("#3d5058"),
		_sc("#1c2c34"), _sc("#35d6ff"))
	_sc_lantern(w * 0.70, h * 0.645, h / 720.0 * 0.85, _sc("#3d5058"),
		_sc("#1c2c34"), _sc("#35d6ff"))
	_sc_ground(w, h, _sc("#50666e"), _sc("#7d9aa2"), _sc("#2a3e4a"),
		_sc("#35d6ff"), "lajes")
	# Nevoa baixa sobre as lajes (atras dos pes, na frente do chao).
	_sc_cloud_band(w, h * 0.635, _sc("#bfe8ff"), 0.13, 1234, 58.0)
	_sc_cloud_band(w, h * 0.71, _sc("#bfe8ff"), 0.09, 4321, 64.0)


# ------------------------------------------------------- chefao Sukun
func _sc_chefao_sukun(w: float, h: float) -> void:
	var horizon: float = h * 0.60
	_sc_sky(["#120a20", "#2e1236", "#5e1e3d", "#99303a"], w, h, horizon, 0.45)
	_sc_disc(Vector2(w * 0.5, h * 0.26), h * 0.115,
		_sc("#ff5a3a"), _sc("#ffb08a"))
	# Torii gigante atras do pavilhao.
	_sc_torii(w * 0.5, h * 0.635, w * 0.52, h * 0.45,
		_sc("#2e1626"), _sc("#f5b921"))
	# Pavilhao do trono: escadaria, pilares, telhado largo, trono vazio.
	var cx: float = w * 0.5
	var base_y: float = h * 0.635
	for i in 4:
		var step_w: float = w * (0.30 - 0.035 * float(i))
		var step_y: float = base_y - float(i) * h * 0.028
		draw_rect(Rect2(cx - step_w * 0.5, step_y - h * 0.028,
			step_w, h * 0.028), _sc("#4a2e42").lightened(0.05 * float(i)))
		draw_rect(Rect2(cx - step_w * 0.5, step_y - h * 0.028,
			step_w, 4), _sc("#f5b921", 0.55))
	var floor_y: float = base_y - 4.0 * h * 0.028
	for side in [-1.0, 1.0]:
		draw_rect(Rect2(cx + side * w * 0.085 - 11, floor_y - h * 0.17,
			22, h * 0.17), _sc("#2e1626"))
		draw_rect(Rect2(cx + side * w * 0.085 - 11, floor_y - h * 0.17,
			7, h * 0.17), _sc("#5e2438"))
	# Cortinas vermelhas do pavilhao (identidade do rei).
	for side in [-1.0, 1.0]:
		var curtain_x: float = cx + side * w * 0.062
		draw_rect(Rect2(curtain_x - w * 0.016, floor_y - h * 0.17,
			w * 0.032, h * 0.135), _sc("#7d1a2e"))
		draw_rect(Rect2(curtain_x - w * 0.016, floor_y - h * 0.045,
			w * 0.032, 6), _sc("#f5b921", 0.8))
	# Trono silhueta com encosto alto e losango dourado (sem personagem).
	var throne: PackedVector2Array = PackedVector2Array([
		Vector2(cx - w * 0.035, floor_y), Vector2(cx - w * 0.035, floor_y - h * 0.13),
		Vector2(cx - w * 0.018, floor_y - h * 0.185),
		Vector2(cx, floor_y - h * 0.155),
		Vector2(cx + w * 0.018, floor_y - h * 0.185),
		Vector2(cx + w * 0.035, floor_y - h * 0.13),
		Vector2(cx + w * 0.035, floor_y)])
	PixelKit.px_polygon(self, throne, _sc("#160a18"))
	PixelKit.px_diamond(self, Vector2(cx, floor_y - h * 0.115),
		h * 0.028, _sc("#f5b921"), _sc("#7d2430"))
	draw_rect(Rect2(cx - w * 0.045, floor_y - h * 0.045, w * 0.09, 8),
		_sc("#160a18"))
	# Telhado em duas aguas com cumeeira dourada.
	var roof_y: float = floor_y - h * 0.17
	var roof: PackedVector2Array = PackedVector2Array([
		Vector2(cx - w * 0.17, roof_y), Vector2(cx - w * 0.115, roof_y - h * 0.075),
		Vector2(cx - w * 0.045, roof_y - h * 0.105),
		Vector2(cx + w * 0.045, roof_y - h * 0.105),
		Vector2(cx + w * 0.115, roof_y - h * 0.075),
		Vector2(cx + w * 0.17, roof_y),
		Vector2(cx + w * 0.13, roof_y + h * 0.028),
		Vector2(cx - w * 0.13, roof_y + h * 0.028)])
	PixelKit.px_polygon(self, roof, _sc("#2e1832"))
	PixelKit.px_line(self, Vector2(cx - w * 0.045, roof_y - h * 0.105),
		Vector2(cx + w * 0.045, roof_y - h * 0.105), _sc("#f5b921"), 6.0)
	PixelKit.px_line(self, Vector2(cx - w * 0.17, roof_y),
		Vector2(cx + w * 0.17, roof_y), _sc("#ff5a3a", 0.8), 4.0)
	_sc_dead_tree(w * 0.04, h * 0.66, h / 720.0 * 1.1, _sc("#0d0714"), 1.0)
	_sc_dead_tree(w * 0.96, h * 0.66, h / 720.0 * 1.1, _sc("#0d0714"), -1.0)
	_sc_banner(w * 0.15, h * 0.32, 34, h * 0.18, _sc("#7d1a1a"))
	_sc_banner(w * 0.85, h * 0.32, 34, h * 0.18, _sc("#7d1a1a"))
	_sc_ground(w, h, _sc("#5c4252"), _sc("#8a687a"), _sc("#33202e"),
		_sc("#ff5a3a"), "lajes")
	# Velas enfileiradas na escadaria e nas bordas do chao.
	_sc_candles(cx - w * 0.145, cx - w * 0.10, base_y + 2, 4,
		_sc("#ffb02e"), 1.25)
	_sc_candles(cx + w * 0.10, cx + w * 0.145, base_y + 2, 4,
		_sc("#ffb02e"), 1.25)
	# Fileiras laterais entre as formacoes, maiores p/ ler de longe.
	_sc_candles(w * 0.135, w * 0.175, h * 0.715, 3, _sc("#ff8c2e"), 1.4)
	_sc_candles(w * 0.825, w * 0.865, h * 0.715, 3, _sc("#ff8c2e"), 1.4)
	_sc_candles(w * 0.30, w * 0.34, h * 0.695, 3, _sc("#ffb02e"), 1.15)
	_sc_candles(w * 0.66, w * 0.70, h * 0.695, 3, _sc("#ffb02e"), 1.15)


# ------------------------------------------------------------- Torre
## Topo da Torre acima das nuvens (v1.9: REINOS). Cada faixa de 10
## andares tem ceu/astro/chao/atmosfera proprios (8 reinos, ciclo de
## 80 andares) e cada andar tem microvariacao determinista (rochas,
## cristais, giro das runas, nuvens) -- subir centenas de andares
## nao e ver o mesmo cenario com outra cor de runa.
## kind: torre_topo | torre_elite (anel dourado) | torre_chefao
## (eclipse + cristal gigante na cor do chefao da rotacao). Elite e
## chefao HERDAM o reino da faixa: elite do andar 55 nao parece o
## elite do andar 5.
func _sc_torre(w: float, h: float, kind: String) -> void:
	var horizon: float = h * 0.60
	var realm: Dictionary = BattleScenarios.tower_realm(_scenario_floor)
	var band: Color = Color.html(
		BattleScenarios.tower_band_color(_scenario_floor))
	var boss_col: Color = Color.html(
		BattleScenarios.boss_accent(_scenario_boss))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = BattleScenarios.tower_seed(_scenario_floor)
	var sky: Array = realm["sky"]
	var star_alpha: float = 1.0
	if String(realm["celestial"]) == "sol":
		star_alpha = 0.35
	_sc_sky(sky, w, h, horizon, star_alpha)
	var astro: Vector2 = Vector2(w * 0.5, h * 0.325)
	if kind == "torre_chefao":
		_sc_eclipse(astro, h * 0.13, boss_col, true)
		_sc_rune_ring(astro, h * 0.21, boss_col,
			rng.randf_range(0.0, TAU), 12)
	elif kind == "torre_elite":
		_sc_ring(Vector2(w * 0.5, h * 0.385), h * 0.245,
			_sc("#f5b921", 0.95), 13.0)
		_sc_ring(Vector2(w * 0.5, h * 0.385), h * 0.28,
			_sc("#f5b921", 0.35), 7.0)
		PixelKit.px_diamond(self, Vector2(w * 0.5, h * 0.385 - h * 0.245),
			14.0, _sc("#ffe9a8"), _sc("#9a6a08"))
		_sc_disc(Vector2(w * 0.5, h * 0.385), h * 0.078,
			_sc("#ffd98a"), _sc("#fff3d6"))
	else:
		match String(realm["celestial"]):
			"sol":
				_sc_disc(astro, h * 0.105,
					_sc("#ffd98a"), _sc("#fff3d6"))
			"eclipse":
				_sc_eclipse(astro, h * 0.115, band)
				_sc_rune_ring(astro, h * 0.20, band,
					rng.randf_range(0.0, TAU), 16)
			"eclipse_partido":
				_sc_eclipse(astro, h * 0.12, _sc("#ff5a3a"), true)
			"crescente":
				_sc_disc(astro, h * 0.10,
					_sc("#dfe8ff"), _sc("#ffffff"))
				PixelKit.px_disc(self,
					astro + Vector2(h * 0.045, -h * 0.02), h * 0.085,
					Color.html(String(sky[1])))
			_:
				_sc_disc(astro, h * 0.09,
					_sc("#a8c8ff"), _sc("#ffffff"))
	# Rochas flutuantes: quantidade/posicao/inclinacao do andar.
	var rock: Color = Color.html(String(realm["rock"]))
	var rock_top: Color = Color.html(String(realm["rock_top"]))
	var rock_count: int = rng.randi_range(3, 5)
	for i in rock_count:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var rx_pos: float = w * (0.5 + side * rng.randf_range(0.20, 0.36))
		var ry_pos: float = h * rng.randf_range(0.18, 0.42)
		var rw: float = w * rng.randf_range(0.055, 0.125)
		_sc_floating_rock(rx_pos, ry_pos, rw, rw * rng.randf_range(0.7, 1.0),
			rock, rock_top, band, rng.randf_range(-0.10, 0.10))
	# Mar de nuvens na cor do reino (semente por andar).
	var cloud: Color = Color.html(String(realm["cloud"]))
	_sc_cloud_band(w, h * 0.565, cloud, 0.45, rng.randi(), 56.0)
	_sc_cloud_band(w, h * 0.62, cloud.lightened(0.25), 0.40,
		rng.randi(), 62.0)
	var broken: bool = kind == "torre_chefao"
	_sc_pillar(w * 0.028, h * 0.66, h * 0.38, _sc("#4a5478"),
		_sc("#232c4e"), band, broken)
	_sc_pillar(w * 0.972, h * 0.66, h * 0.38, _sc("#4a5478"),
		_sc("#232c4e"), band, broken)
	if kind == "torre_elite":
		_sc_banner(w * 0.13, h * 0.32, 34, h * 0.18, _sc("#9a6a08"))
		_sc_banner(w * 0.87, h * 0.32, 34, h * 0.18, _sc("#2563c9"))
		_sc_crystal(w * 0.42, h * 0.65, h * 0.13, _sc("#f5b921"))
		_sc_crystal(w * 0.58, h * 0.65, h * 0.13, _sc("#f5b921"))
	elif kind == "torre_chefao":
		_sc_banner(w * 0.13, h * 0.32, 34, h * 0.18, _sc("#5e1a2e"), true)
		_sc_banner(w * 0.87, h * 0.32, 34, h * 0.18, _sc("#5e1a2e"), true)
		_sc_crystal(w * 0.5, h * 0.65, h * 0.30, boss_col)
		_sc_crystal(w * 0.40, h * 0.65, h * 0.11, boss_col.darkened(0.15))
		_sc_crystal(w * 0.60, h * 0.65, h * 0.11, boss_col.darkened(0.15))
	else:
		# Cristais laterais do reino: 2-4, alturas do andar.
		var crystal_count: int = rng.randi_range(2, 4)
		for i in crystal_count:
			var side2: float = -1.0 if i % 2 == 0 else 1.0
			var cx_pos: float = w * (0.5 + side2
				* (0.075 + 0.045 * float(i / 2)))
			_sc_crystal(cx_pos, h * 0.65,
				h * rng.randf_range(0.08, 0.14), band)
	var ground_style: String = String(realm["ground"])
	if kind == "torre_chefao":
		ground_style = "rachado"
	_sc_ground(w, h, _sc("#4e5e8c"), _sc("#8698c2"), _sc("#28335c"),
		boss_col if kind == "torre_chefao" else band,
		ground_style, rng.randf_range(0.0, TAU))
	_sc_cloud_band(w, h * 0.70, cloud.lightened(0.3), 0.10,
		rng.randi(), 66.0)


# ------------------------------------------- expansao (v1.9, design)
## Cenarios prontos p/ conteudo novo (capitulo 4 / raid / treino).
## for_context ja roteia; a frente de conteudo so cria fases/modos.

## Capitulo 4 (proposta): cidade suspensa; boss=true vira o portao
## do guardiao (tempestade, anel partido, raios, cidade inclinada).
func _sc_cap4_cidade(w: float, h: float, boss: bool) -> void:
	var horizon: float = h * 0.60
	if boss:
		_sc_sky(["#0a1026", "#1c2c52", "#3d3a6e", "#7d4470"],
			w, h, horizon, 0.7)
		# Anel-portao partido atras do centro.
		_sc_ring(Vector2(w * 0.5, h * 0.36), h * 0.24,
			_sc("#35d6ff", 0.9), 12.0, -0.5, 2.2)
		_sc_ring(Vector2(w * 0.5, h * 0.36), h * 0.24,
			_sc("#35d6ff", 0.55), 12.0, 2.9, 5.6)
		_sc_rune_ring(Vector2(w * 0.5, h * 0.36), h * 0.295,
			_sc("#f5b921"), 0.4, 12)
		_sc_lightning(w * 0.16, h * 0.06, h * 0.42,
			_sc("#bfe8ff"), 881)
		_sc_lightning(w * 0.85, h * 0.04, h * 0.36,
			_sc("#bfe8ff"), 882)
	else:
		_sc_sky(["#0d2a4a", "#1f5a7d", "#3a9a8a", "#ffd9a0"],
			w, h, horizon, 0.3)
		_sc_disc(Vector2(w * 0.5, h * 0.34), h * 0.125,
			_sc("#ffe3a3"), _sc("#fff8e0"))
		_draw_birds(w, h)
	# Ilhas-cidade: rocha + torres/pagode + ponte + cachoeira.
	var tilt: float = 0.10 if boss else 0.0
	for def in [[0.18, 0.34, 0.16], [0.82, 0.30, 0.18],
			[0.33, 0.20, 0.09], [0.67, 0.18, 0.09]]:
		var ix: float = w * float(def[0])
		var iy: float = h * float(def[1])
		var iw: float = w * float(def[2])
		_sc_floating_rock(ix, iy, iw, iw * 0.75,
			_sc("#2c4468"), _sc("#4a6e94"), _sc("#35d6ff"),
			tilt if def[0] < 0.5 else -tilt)
		_draw_pagoda(Vector2(ix - iw * 0.18, iy - iw * 0.10),
			iw * 0.55, _sc("#16283f"))
		_draw_pagoda(Vector2(ix + iw * 0.20, iy - iw * 0.10),
			iw * 0.40, _sc("#1c3452"))
		draw_rect(Rect2(ix - 3, iy - iw * 0.34, 6, 8),
			_sc("#ffd98a", 0.9))
		_sc_waterfall(ix + iw * 0.30, iy + iw * 0.30, h * 0.62, 20.0)
	# Ponte de corda entre as ilhas grandes (atras do centro).
	var bridge_y: float = h * 0.315
	var prev: Vector2 = Vector2(w * 0.26, bridge_y)
	for i in range(1, 17):
		var t: float = float(i) / 16.0
		var pos: Vector2 = Vector2(lerpf(w * 0.26, w * 0.74, t),
			bridge_y + sin(t * PI) * h * 0.045)
		PixelKit.px_line(self, prev, pos, _sc("#101c38", 0.85), 4.0)
		if i % 2 == 0:
			PixelKit.px_line(self, pos, pos + Vector2(0, 14),
				_sc("#101c38", 0.7), 3.0)
		prev = pos
	_sc_cloud_band(w, h * 0.58, _sc("#c2e8ff"), 0.35, 3141, 58.0)
	_sc_pillar(w * 0.028, h * 0.66, h * 0.34, _sc("#5f7d94"),
		_sc("#2c4258"), _sc("#35d6ff"), boss)
	_sc_pillar(w * 0.972, h * 0.66, h * 0.34, _sc("#5f7d94"),
		_sc("#2c4258"), _sc("#f5b921"), boss)
	_sc_ground(w, h, _sc("#5e7d94"), _sc("#94b8cc"), _sc("#33485e"),
		_sc("#35d6ff") if boss else _sc("#f5b921"),
		"rachado" if boss else "runico")


## Modo raid/co-op (proposta): portal gigante entre as equipes --
## o chefe da raid "sai" dele; anéis no chão marcam a arena.
func _sc_raid_portal(w: float, h: float) -> void:
	var horizon: float = h * 0.60
	_sc_sky(["#07051f", "#1c0f4a", "#3d1a6e", "#6e2a5e"],
		w, h, horizon, 1.0)
	_sc_far_silhouette(w, h, _sc("#241254"), "pinaculo", 67)
	var portal: Vector2 = Vector2(w * 0.5, h * 0.36)
	# Halo + anel externo partido + anel interno + vortice.
	_sc_ring(portal, h * 0.30, _sc("#b45cff", 0.30), 10.0)
	_sc_ring(portal, h * 0.255, _sc("#b45cff"), 14.0, -0.3, 2.6)
	_sc_ring(portal, h * 0.255, _sc("#b45cff", 0.8), 14.0, 3.1, 5.9)
	_sc_ring(portal, h * 0.21, _sc("#35d6ff", 0.9), 8.0)
	PixelKit.px_disc(self, portal, h * 0.20, _sc("#12082e"))
	for i in 3:
		_sc_ring(portal, h * (0.07 + 0.045 * float(i)),
			_sc("#d9c2ff", 0.75 - 0.18 * float(i)), 6.0,
			float(i) * 1.1, float(i) * 1.1 + 4.2)
	PixelKit.px_diamond(self, portal, h * 0.045, _sc("#ffffff"),
		_sc("#b45cff"))
	_sc_rune_ring(portal, h * 0.34, _sc("#35d6ff"), 0.15, 16)
	# Estilhacos flutuantes dos lados.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 424242
	for i in 10:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var pos: Vector2 = Vector2(
			w * (0.5 + side * rng.randf_range(0.22, 0.42)),
			h * rng.randf_range(0.16, 0.50))
		PixelKit.px_diamond(self, pos, rng.randf_range(7.0, 16.0),
			_sc("#b45cff", rng.randf_range(0.45, 0.9)))
	_sc_cloud_band(w, h * 0.58, _sc("#5e4a99"), 0.4, 2718, 54.0)
	_sc_pillar(w * 0.028, h * 0.66, h * 0.36, _sc("#554a78"),
		_sc("#2a2150"), _sc("#b45cff"), true)
	_sc_pillar(w * 0.972, h * 0.66, h * 0.36, _sc("#554a78"),
		_sc("#2a2150"), _sc("#35d6ff"), true)
	_sc_ground(w, h, _sc("#4e4478"), _sc("#8478ab"), _sc("#2c2450"),
		_sc("#b45cff"), "portal")


## Modo treino (proposta): dojo do amanhecer, chao de tabuas.
func _sc_dojo(w: float, h: float) -> void:
	var horizon: float = h * 0.60
	_sc_sky(["#1c2c52", "#3d5a7d", "#c97d5e", "#ffd9a0"],
		w, h, horizon, 0.25)
	_sc_disc(Vector2(w * 0.5, h * 0.30), h * 0.11,
		_sc("#ffe3a3"), _sc("#fff8e0"))
	_draw_birds(w, h)
	_sc_mountains(w, h, horizon, _sc("#3d5e72"), _sc("#1e3644"), 0.06)
	_sc_far_silhouette(w, h, _sc("#2c4a5e"), "pagode", 71)
	# Dojo central: base, portas de correr acesas, telhado largo.
	var cx: float = w * 0.5
	var base_y: float = h * 0.635
	draw_rect(Rect2(cx - w * 0.16, base_y - h * 0.20, w * 0.32,
		h * 0.20), _sc("#2e2018"))
	for i in 5:
		var door_x: float = cx - w * 0.14 + float(i) * w * 0.056
		draw_rect(Rect2(door_x, base_y - h * 0.165, w * 0.046,
			h * 0.15), _sc("#ffd98a", 0.92))
		draw_rect(Rect2(door_x, base_y - h * 0.165, w * 0.046, 5),
			_sc("#2e2018"))
		draw_rect(Rect2(door_x + w * 0.021, base_y - h * 0.165, 4,
			h * 0.15), _sc("#2e2018", 0.8))
	var roof: PackedVector2Array = PackedVector2Array([
		Vector2(cx - w * 0.21, base_y - h * 0.20),
		Vector2(cx - w * 0.13, base_y - h * 0.285),
		Vector2(cx - w * 0.05, base_y - h * 0.315),
		Vector2(cx + w * 0.05, base_y - h * 0.315),
		Vector2(cx + w * 0.13, base_y - h * 0.285),
		Vector2(cx + w * 0.21, base_y - h * 0.20),
		Vector2(cx + w * 0.16, base_y - h * 0.175),
		Vector2(cx - w * 0.16, base_y - h * 0.175)])
	PixelKit.px_polygon(self, roof, _sc("#1c2c3d"))
	PixelKit.px_line(self, Vector2(cx - w * 0.05, base_y - h * 0.315),
		Vector2(cx + w * 0.05, base_y - h * 0.315), _sc("#f5b921"), 6.0)
	PixelKit.px_diamond(self, Vector2(cx, base_y - h * 0.235),
		13.0, _sc("#f5b921"), _sc("#7d4a08"))
	# Cerejeira silhueta num canto + lanternas de papel.
	_sc_dead_tree(w * 0.055, h * 0.66, h / 720.0 * 1.05,
		_sc("#241428"), 1.0)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 8888
	for i in 36:
		var pos: Vector2 = Vector2(w * 0.055
			+ rng.randf_range(-70, 95),
			h * 0.66 - rng.randf_range(105, 195) * h / 720.0)
		draw_rect(Rect2(PixelKit.snap(pos.x), PixelKit.snap(pos.y),
			6, 6), _sc("#ffb3d1", rng.randf_range(0.5, 0.95)))
	_sc_lantern(w * 0.145, h * 0.665, h / 720.0 * 1.1, _sc("#5e4a3a"),
		_sc("#33261c"), _sc("#ffb02e"))
	_sc_lantern(w * 0.855, h * 0.665, h / 720.0 * 1.1, _sc("#5e4a3a"),
		_sc("#33261c"), _sc("#ffb02e"))
	_sc_ground(w, h, _sc("#8a6a4a"), _sc("#b8946a"), _sc("#4a3626"),
		_sc("#f5b921"), "madeira")


# --------------------------------- cenario externo MUGEN (v1.9)
## Desenha um stage externo aprovado: camadas cover-fit ancoradas
## pela linha do chao da imagem (ground_y) nos pes da fileira de
## tras, parallax como escala/offset por camada (camera e fixa;
## zoom de ultimate e da camada de arena, fundo nao acompanha --
## igual aos cenarios procedurais), veu + contraste de palco p/
## legibilidade dos sprites, pads de contato e moldura da casa.
## Estatico: redesenha so em resize/troca (textura em cache).
func _draw_external_stage(w: float, h: float) -> void:
	var geo: Dictionary = _battle_geometry(w, h)
	var ground_y: float = clampf(
		float(_external.get("ground_y", 0.78)), 0.45, 0.95)
	var focus_x: float = clampf(
		float(_external.get("focus_x", 0.5)), 0.0, 1.0)
	var accent: Color = Color.html(
		String(_external.get("accent", "#35d6ff")))
	var layers: Array = _external.get("layers", [])
	# Base escura: se a imagem nao cobrir alguma borda, cai no
	# azul-marinho da casa, nunca em preto/faixa vazia.
	draw_rect(Rect2(0, 0, w, h), _sc("#0a1230"))
	for i in layers.size():
		if i >= _external_textures.size():
			break
		var tex: Texture2D = _external_textures[i]
		if tex == null:
			continue
		var layer: Dictionary = layers[i]
		var parallax: float = clampf(
			float(layer.get("parallax", 0.0)), 0.0, 1.0)
		var alpha: float = clampf(
			float(layer.get("alpha", 1.0)), 0.0, 1.0)
		# Camada perto e um pouco maior (profundidade); camada
		# longe, exata. Escala cover: cobre a largura e a altura
		# ate o painel, sem distorcer (pixel quadrado).
		var zoom: float = 1.0 + parallax * 0.07
		var scale_factor: float = maxf(
			w / float(tex.get_width()),
			h / float(tex.get_height())) * zoom
		var draw_w: float = float(tex.get_width()) * scale_factor
		var draw_h: float = float(tex.get_height()) * scale_factor
		# Ancora: a linha do chao da imagem cai nos pes da fileira
		# de tras (+ offset opcional da camada, em fracao da tela).
		var offset_y: float = float(layer.get("offset_y", 0.0)) * h
		var top_y: float = float(geo["back_y"]) + 8.0 + offset_y \
			- ground_y * draw_h
		# Se sobrar vazio em cima (imagem baixa), encosta no topo;
		# se sobrar embaixo do painel, nao importa (painel cobre).
		top_y = minf(top_y, 0.0)
		var left_x: float = clampf(
			w * 0.5 - focus_x * draw_w, w - draw_w, 0.0)
		draw_texture_rect(tex,
			Rect2(left_x, top_y, draw_w, draw_h), false,
			Color(1, 1, 1, alpha))
	# Veu de legibilidade + contraste atras das equipes + pads:
	# a mesma hierarquia dos cenarios procedurais.
	var veil: float = clampf(float(_external.get("veil", 0.22)),
		0.0, 0.6)
	if veil > 0.0:
		draw_rect(Rect2(0, 0, w, h), Color(0.01, 0.02, 0.07, veil))
	_sc_stage_contrast(w, h)
	# Sombra do chao sob as fileiras (ancora mesmo se o stage
	# tiver chao claro/detalhado demais).
	PixelKit.px_disc(self,
		Vector2(w * 0.5, float(geo["front_y"]) + 10.0), w * 0.44,
		Color(0.0, 0.0, 0.05, 0.20), 0.16)
	_sc_contact_pads(w, h, accent)
	_draw_neo_frame(w, h, 0.12)
