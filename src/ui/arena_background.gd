extends Control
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
var _stars: Array = [] # {pos:Vector2 (0..1), r, a}
var _crowd: Array = [] # {angle, tier, color, r}
var _clouds: Array = [] # {x, y, s} em frações da tela
var _motes: Control = null

static var _glow_texture: Texture2D = null
static var _vignette_texture: Texture2D = null


## Partículas ambiente leves (poeira de luz subindo). Redesenha só a si.
class Motes:
	extends Control
	var color: Color = Color(1, 0.85, 0.6)
	var points: Array = []
	var _t: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = 777
		for i in 26:
			points.append({
				"x": rng.randf(), "y": rng.randf(),
				"speed": rng.randf_range(0.008, 0.025),
				"drift": rng.randf_range(0.4, 1.4),
				"phase": rng.randf_range(0.0, TAU),
				"r": rng.randf_range(1.4, 3.2),
			})

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if size.x <= 0.0:
			return
		for p in points:
			var y: float = fmod(float(p["y"]) - _t * float(p["speed"]), 1.0)
			if y < 0.0:
				y += 1.0
			var x: float = float(p["x"]) + sin(_t * float(p["drift"]) + float(p["phase"])) * 0.012
			var twinkle: float = 0.35 + 0.4 * (0.5 + 0.5 * sin(_t * 2.0 + float(p["phase"]) * 3.0))
			var c: Color = color
			c.a = twinkle * clampf(1.0 - absf(y - 0.55) * 1.4, 0.15, 1.0)
			draw_circle(Vector2(x * size.x, y * size.y), float(p["r"]), c)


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
	if PALETTES.has(variant_name):
		_variant = variant_name
	_apply_mote_color()
	queue_redraw()


func _palette() -> Dictionary:
	return PALETTES[_variant]


func _apply_mote_color() -> void:
	if _motes != null:
		_motes.color = Color.html(String(_palette()["mote"]))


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
	var pal: Dictionary = _palette()
	if _glow_texture == null:
		_glow_texture = _radial_texture(1.0, 0.0)
		_vignette_texture = _radial_texture(0.0, 0.55)
	var horizon: float = h * 0.545
	var center: Vector2 = Vector2(w * 0.5, h * 0.795)
	var plat_rx: float = w * 0.465
	var plat_ry: float = h * 0.205

	_draw_sky(pal, w, h, horizon)
	_draw_sun(pal, w, h)
	_draw_clouds(pal, w, h)
	_draw_mountains(pal, w, h, horizon)
	_draw_stands(pal, center, plat_rx, plat_ry, h)
	_draw_platform(pal, center, plat_rx, plat_ry, w, h)
	# Brilho central sobre a plataforma + vinheta nas bordas.
	var glow_rect: Rect2 = Rect2(center - Vector2(w * 0.42, h * 0.34),
		Vector2(w * 0.84, h * 0.68))
	var accent: Color = Color.html(String(pal["accent"]))
	draw_texture_rect(_glow_texture, glow_rect, false,
		Color(accent.r, accent.g, accent.b, 0.16))
	draw_texture_rect(_vignette_texture, Rect2(Vector2.ZERO, size), false,
		Color(0.02, 0.01, 0.08, 0.85))


func _draw_sky(pal: Dictionary, w: float, h: float, horizon: float) -> void:
	var stops: Array = pal["sky"]
	var bands: int = 56
	for i in bands:
		var t: float = float(i) / float(bands - 1)
		var scaled: float = t * float(stops.size() - 1)
		var idx: int = mini(int(scaled), stops.size() - 2)
		var color: Color = Color.html(String(stops[idx])).lerp(
			Color.html(String(stops[idx + 1])), scaled - float(idx))
		var y0: float = t * horizon
		draw_rect(Rect2(0, y0, w, horizon / float(bands) + 1.5), color)
	# Abaixo do horizonte: base escura (atrás da arquibancada/plataforma).
	draw_rect(Rect2(0, horizon, w, h - horizon), Color.html(String(pal["wall"])))
	for star in _stars:
		var pos: Vector2 = star["pos"]
		draw_circle(Vector2(pos.x * w, pos.y * h), float(star["r"]),
			Color(1, 1, 1, float(star["a"]) * 0.8))


func _draw_sun(pal: Dictionary, w: float, h: float) -> void:
	var pos: Vector2 = Vector2(w * 0.5, h * float(pal["sun_y"]))
	var r: float = h * float(pal["sun_r"])
	var sun: Color = Color.html(String(pal["sun"]))
	# Halo em camadas.
	for i in 4:
		var gr: float = r * (2.6 - 0.45 * float(i))
		draw_texture_rect(_glow_texture, Rect2(pos - Vector2(gr, gr), Vector2(gr, gr) * 2.0),
			false, Color(sun.r, sun.g, sun.b, 0.16 + 0.05 * float(i)))
	draw_circle(pos, r, sun)
	draw_circle(pos, r * 0.86, Color.html(String(pal["sun_core"])))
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
		draw_set_transform(c, 0.0, Vector2(1.0, 0.42))
		draw_circle(Vector2.ZERO, float(puff[2]) * s, color)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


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
	draw_colored_polygon(far_pts, Color.html(String(pal["mount_far"])))
	for i in far_peaks.size() - 1:
		var a: Vector2 = Vector2(float(far_peaks[i][0]) * w, float(far_peaks[i][1]) * h)
		var b: Vector2 = Vector2(float(far_peaks[i + 1][0]) * w, float(far_peaks[i + 1][1]) * h)
		draw_line(a, b, Color(1, 0.85, 0.75, 0.35), 2.0)
	# Montanhas próximas emoldurando os lados.
	var near: Color = Color.html(String(pal["mount_near"]))
	var left: PackedVector2Array = PackedVector2Array([
		Vector2(0, h * 0.30), Vector2(w * 0.10, h * 0.42), Vector2(w * 0.17, h * 0.50),
		Vector2(w * 0.20, horizon + 6), Vector2(0, horizon + 6)])
	var right: PackedVector2Array = PackedVector2Array([
		Vector2(w, h * 0.28), Vector2(w * 0.90, h * 0.41), Vector2(w * 0.83, h * 0.50),
		Vector2(w * 0.80, horizon + 6), Vector2(w, horizon + 6)])
	draw_colored_polygon(left, near)
	draw_colored_polygon(right, near)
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
		draw_colored_polygon(roof, color)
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
		draw_set_transform(center, 0.0, Vector2(1.0, ry / rx))
		draw_arc(Vector2.ZERO, rx, PI * 0.98, TAU * 1.02, 72,
			Color.html(String(stand_colors[tier])), tier_h * (rx / ry) * 0.96)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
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
		draw_circle(pos, float(person["r"]), c)
	# Muro da arena entre arquibancada e plataforma, com faixa de luz.
	var wall_rx: float = plat_rx + 14.0
	var wall_ry: float = plat_ry + 10.0
	draw_set_transform(center, 0.0, Vector2(1.0, wall_ry / wall_rx))
	draw_arc(Vector2.ZERO, wall_rx, PI, TAU, 72, Color.html(String(pal["wall"])),
		20.0 * (wall_rx / wall_ry))
	var accent: Color = Color.html(String(pal["accent"]))
	draw_arc(Vector2.ZERO, wall_rx + 8.0, PI, TAU, 72,
		Color(accent.r, accent.g, accent.b, 0.75), 3.0 * (wall_rx / wall_ry))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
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
		draw_line(top + Vector2(-bw * 0.62, -6), top + Vector2(bw * 0.62, -6),
			Color(0.10, 0.08, 0.20, 0.9), 5.0)
		draw_colored_polygon(pts, Color(color.r, color.g, color.b, 0.92))
		draw_circle(top + Vector2(0, bh * 0.34), 8.0, Color(1, 1, 1, 0.9))
		draw_circle(top + Vector2(0, bh * 0.34), 4.5, color.darkened(0.25))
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
	draw_texture_rect(_glow_texture, Rect2(bowl - Vector2(85, 85), Vector2(170, 170)),
		false, Color(1.0, 0.55, 0.2, 0.5))
	var flame: PackedVector2Array = PackedVector2Array([
		bowl + Vector2(-15, 0), bowl + Vector2(-6, -30), bowl + Vector2(0, -48),
		bowl + Vector2(7, -28), bowl + Vector2(15, 0)])
	draw_colored_polygon(flame, Color(1.0, 0.5, 0.15, 0.95))
	var flame_core: PackedVector2Array = PackedVector2Array([
		bowl + Vector2(-8, 0), bowl + Vector2(0, -30), bowl + Vector2(8, 0)])
	draw_colored_polygon(flame_core, Color(1.0, 0.85, 0.4, 0.98))
	draw_colored_polygon(PackedVector2Array([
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
	draw_colored_polygon(_ellipse_points(center + Vector2(0, 16), rx + 26, ry + 15),
		stone_dark.darkened(0.35))
	draw_colored_polygon(_ellipse_points(center + Vector2(0, 8), rx + 14, ry + 8),
		stone_dark)
	# Chão de pedra: anéis concêntricos clareando para o centro (luz).
	var rings: int = 9
	for i in range(rings, 0, -1):
		var t: float = float(i) / float(rings)
		var color: Color = stone_dark.lerp(stone, 1.0 - t * 0.85)
		if i <= 3:
			color = color.lerp(stone_light, 0.35)
		draw_colored_polygon(_ellipse_points(center, rx * t, ry * t), color)
	# Juntas radiais das lajes (perspectiva).
	for i in 24:
		var a: float = float(i) / 24.0 * TAU
		var inner: Vector2 = center + Vector2(cos(a) * rx * 0.30, sin(a) * ry * 0.30)
		var outer: Vector2 = center + Vector2(cos(a) * rx * 0.985, sin(a) * ry * 0.985)
		draw_line(inner, outer, Color(stone_dark.r, stone_dark.g, stone_dark.b, 0.55), 2.5)
	# Linhas dos anéis.
	for t in [0.45, 0.62, 0.79, 0.92]:
		draw_polyline(_ellipse_points(center, rx * t, ry * t) + PackedVector2Array([
			center + Vector2(rx * t, 0)]),
			Color(stone_dark.r, stone_dark.g, stone_dark.b, 0.5), 2.5)
	# Círculo central com emblema.
	draw_set_transform(center, 0.0, Vector2(1.0, ry / rx))
	draw_arc(Vector2.ZERO, rx * 0.30, 0, TAU, 64,
		Color(accent.r, accent.g, accent.b, 0.9), 5.0 * (rx / ry) * 0.32)
	draw_arc(Vector2.ZERO, rx * 0.255, 0, TAU, 64,
		Color(1, 1, 1, 0.55), 3.0 * (rx / ry) * 0.32)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var emblem: PackedVector2Array = PackedVector2Array()
	for i in 8:
		var a: float = float(i) / 8.0 * TAU - PI * 0.5
		var rr: float = 1.0 if i % 2 == 0 else 0.42
		emblem.append(center + Vector2(cos(a) * rx * 0.105 * rr, sin(a) * ry * 0.36 * rr))
	draw_colored_polygon(emblem, Color(accent.r, accent.g, accent.b, 0.55))
	draw_circle(center, 9.0, Color(1, 1, 1, 0.9))
	# Borda iluminada da plataforma (frente) e rachaduras leves.
	draw_set_transform(center, 0.0, Vector2(1.0, ry / rx))
	draw_arc(Vector2.ZERO, rx, PI * 0.06, PI * 0.94, 64,
		Color(stone_light.r, stone_light.g, stone_light.b, 0.95),
		6.0 * (rx / ry) * 0.30)
	draw_arc(Vector2.ZERO, rx, PI * 1.04, PI * 1.96, 64,
		Color(1, 0.9, 0.8, 0.35), 4.0 * (rx / ry) * 0.30)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4242
	for i in 9:
		var start: Vector2 = center + Vector2(rng.randf_range(-0.8, 0.8) * rx,
			rng.randf_range(0.05, 0.8) * ry)
		var p: Vector2 = start
		for seg in 3:
			var next: Vector2 = p + Vector2(rng.randf_range(-34, 34), rng.randf_range(4, 16))
			draw_line(p, next, Color(stone_dark.r, stone_dark.g, stone_dark.b, 0.5), 2.0)
			p = next
	# Reflexo de luz quente no chão em frente ao sol.
	draw_texture_rect(_glow_texture,
		Rect2(center - Vector2(w * 0.30, h * 0.16), Vector2(w * 0.60, h * 0.32)),
		false, Color(1.0, 0.75, 0.45, 0.20))
