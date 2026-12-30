extends RefCounted
## Identidade PIXEL do MUGEN LENDAS (v1.4, ordem do Felipe: identidade
## visual propria, tudo em pixel). Assinatura da casa:
## - grade de 4 px: toda forma desenhada cai em blocos de 4x4;
## - cantos "escadinha" (stepped corners) em paineis/cartas/botoes;
## - sombra dura deslocada (sem blur, sem brilho de vidro);
## - losango pixel como ornamento recorrente;
## - paleta fechada: tinta azul-noite, ouro, ciano + raridades.
## Primitivas de desenho escalonadas usadas por UI, VFX, arena e cartas.

const PX: float = 4.0
const INK: Color = Color(0.027, 0.043, 0.118) # #070b1e
const INK_2: Color = Color(0.051, 0.078, 0.188) # #0d1430
const PANEL: Color = Color(0.063, 0.102, 0.227) # #101a3a
const PANEL_2: Color = Color(0.086, 0.133, 0.290) # #16224a
const GOLD: Color = Color(0.961, 0.725, 0.129) # #f5b921
const GOLD_LIGHT: Color = Color(1.000, 0.914, 0.659) # #ffe9a8
const GOLD_DARK: Color = Color(0.604, 0.416, 0.031) # #9a6a08
const CYAN: Color = Color(0.208, 0.839, 1.000) # #35d6ff
const PAPER: Color = Color(0.957, 0.965, 1.000) # #f4f6ff
const MUTED: Color = Color(0.682, 0.729, 0.867) # #aebadd


static func snap(v: float) -> float:
	return roundf(v / PX) * PX


static func snap2(p: Vector2) -> Vector2:
	return Vector2(snap(p.x), snap(p.y))


## Retangulo em blocos (posicao/tamanho na grade).
static func px_rect(ci: CanvasItem, rect: Rect2, color: Color) -> void:
	var r: Rect2 = Rect2(snap2(rect.position),
		Vector2(maxf(PX, snap(rect.size.x)), maxf(PX, snap(rect.size.y))))
	ci.draw_rect(r, color)


## Disco escalonado: fileiras de blocos, borda em escadinha.
static func px_disc(ci: CanvasItem, center: Vector2, radius: float,
		color: Color, squash_y: float = 1.0) -> void:
	if radius < PX * 0.5:
		px_rect(ci, Rect2(center - Vector2(PX, PX) * 0.5, Vector2(PX, PX)), color)
		return
	var rows: int = maxi(1, int(round(radius * 2.0 * squash_y / PX)))
	for i in rows:
		var t: float = (float(i) + 0.5) / float(rows) * 2.0 - 1.0
		var half: float = radius * sqrt(maxf(0.0, 1.0 - t * t))
		if half < PX * 0.5:
			continue
		var y: float = center.y + t * radius * squash_y
		px_rect(ci, Rect2(center.x - half, y - PX * 0.5, half * 2.0, PX), color)


## Anel escalonado (blocos ao longo do circulo, sem anti-alias).
## Rodada 1 (Game Tester): passo denso o bastante p/ o anel ser
## CONTINUO em qualquer raio -- antes o teto de 72 passos fazia
## circulo pontilhado de "alvo de debug" nas ultimates grandes.
static func px_ring(ci: CanvasItem, center: Vector2, radius: float,
		color: Color, thickness: float = PX, squash_y: float = 1.0,
		arc_from: float = 0.0, arc_to: float = TAU) -> void:
	var block: float = maxf(PX, snap(thickness))
	# Raio efetivo da elipse (squash achata o Y, nao o perimetro):
	# com squash 0,26 o perimetro real e ~73% do circulo, nao 35% --
	# subestimar reabriu o pontilhado nos aneis do chao/ultimate.
	var eff_radius: float = radius \
		* sqrt((1.0 + squash_y * squash_y) * 0.5)
	var arc_len: float = absf(arc_to - arc_from) * eff_radius
	var steps: int = clampi(int(arc_len / (block * 0.72)), 10, 320)
	# v1.9: sem Dictionary por chamada (alocacao a cada redraw de anel).
	# Os pontos avancam em ordem ao longo do arco, entao duplicata de
	# grade so aparece em sequencia; arco fechado nao repete o ponto
	# inicial no fim. Resultado visual identico ao dedup completo.
	var full_arc: bool = arc_to - arc_from >= TAU - 0.001
	var last_key: Vector2 = Vector2.INF
	for i in steps + (0 if full_arc else 1):
		var a: float = lerpf(arc_from, arc_to, float(i) / float(steps))
		var p: Vector2 = center + Vector2(cos(a) * radius,
			sin(a) * radius * squash_y)
		var key: Vector2 = snap2(p)
		if key == last_key:
			continue
		last_key = key
		ci.draw_rect(Rect2(key - Vector2(block, block) * 0.5,
			Vector2(block, block)), color)


## Linha grossa escalonada (segmentos de blocos).
static func px_line(ci: CanvasItem, from_pos: Vector2, to_pos: Vector2,
		color: Color, thickness: float = PX) -> void:
	var dist: float = from_pos.distance_to(to_pos)
	var steps: int = clampi(int(dist / (PX * 0.75)), 1, 160)
	var block: float = maxf(PX, snap(thickness))
	# v1.9: idem px_ring -- linha e monotona, duplicata so em
	# sequencia; sem Dictionary alocando a cada chamada.
	var last_key: Vector2 = Vector2.INF
	for i in steps + 1:
		var p: Vector2 = from_pos.lerp(to_pos, float(i) / float(steps))
		var key: Vector2 = snap2(p)
		if key == last_key:
			continue
		last_key = key
		ci.draw_rect(Rect2(key - Vector2(block, block) * 0.5,
			Vector2(block, block)), color)


static func px_polyline(ci: CanvasItem, points: PackedVector2Array,
		color: Color, thickness: float = PX) -> void:
	for i in points.size() - 1:
		px_line(ci, points[i], points[i + 1], color, thickness)


## Poligono com vertices na grade (forma continua, borda em escadinha).
static func px_polygon(ci: CanvasItem, points: PackedVector2Array,
		color: Color) -> void:
	var snapped: PackedVector2Array = PackedVector2Array()
	for p in points:
		snapped.append(snap2(p))
	if snapped.size() >= 3:
		ci.draw_colored_polygon(snapped, color)


## Losango pixel (ornamento-assinatura).
static func px_diamond(ci: CanvasItem, center: Vector2, radius: float,
		color: Color, inner: Color = Color(0, 0, 0, 0)) -> void:
	var rows: int = maxi(1, int(round(radius * 2.0 / PX)))
	for i in rows:
		var t: float = absf((float(i) + 0.5) / float(rows) * 2.0 - 1.0)
		var half: float = radius * (1.0 - t)
		if half < PX * 0.5:
			continue
		var y: float = center.y + (float(i) + 0.5) / float(rows) * radius * 2.0 - radius
		px_rect(ci, Rect2(center.x - half, y - PX * 0.5, half * 2.0, PX), color)
	if inner.a > 0.0:
		px_diamond(ci, center, radius * 0.45, inner)


## Chevron pixel (seta larga em escadinha) apontando para a direita.
static func px_chevron(ci: CanvasItem, center: Vector2, w: float, h: float,
		color: Color, dir: float = 1.0) -> void:
	var rows: int = maxi(2, int(round(h / PX)))
	for i in rows:
		var t: float = absf((float(i) + 0.5) / float(rows) * 2.0 - 1.0)
		var x: float = center.x + dir * (w * 0.5 - t * w)
		var y: float = center.y - h * 0.5 + (float(i) + 0.5) * PX
		px_rect(ci, Rect2(x - PX, y - PX * 0.5, PX * 2.0, PX), color)


## Moldura de painel/carta com cantos em escadinha + sombra dura.
## step = tamanho do degrau do canto (assinatura da casa).
static func px_frame(ci: CanvasItem, rect: Rect2, bg: Color, border: Color,
		border_w: float = 4.0, step: float = 12.0, shadow: bool = true) -> void:
	var r: Rect2 = Rect2(snap2(rect.position),
		Vector2(snap(rect.size.x), snap(rect.size.y)))
	if shadow:
		_draw_stepped(ci, Rect2(r.position + Vector2(PX, PX), r.size),
			Color(0, 0, 0, 0.55), step)
	_draw_stepped(ci, r, border, step)
	var inner: Rect2 = r.grow(-border_w)
	_draw_stepped(ci, inner, bg, maxf(PX, step - border_w))
	# Filete interno claro no topo (luz dura, sem degradê).
	px_rect(ci, Rect2(inner.position + Vector2(step, 0),
		Vector2(inner.size.x - step * 2.0, PX)),
		Color(1, 1, 1, 0.14))


static func _draw_stepped(ci: CanvasItem, r: Rect2, color: Color,
		step: float) -> void:
	var s: float = snap(step)
	var pts: PackedVector2Array = PackedVector2Array([
		r.position + Vector2(s, 0), r.position + Vector2(r.size.x - s, 0),
		r.position + Vector2(r.size.x - s, s * 0.5),
		r.position + Vector2(r.size.x, s * 0.5),
		r.position + Vector2(r.size.x, r.size.y - s),
		r.position + Vector2(r.size.x - s * 0.5, r.size.y - s),
		r.position + Vector2(r.size.x - s * 0.5, r.size.y),
		r.position + Vector2(s, r.size.y),
		r.position + Vector2(s, r.size.y - s * 0.5),
		r.position + Vector2(0, r.size.y - s * 0.5),
		r.position + Vector2(0, s),
		r.position + Vector2(s * 0.5, s),
		r.position + Vector2(s * 0.5, 0),
	])
	ci.draw_colored_polygon(pts, color)


## Dither xadrez pixel (fundo de retrato/carta, textura da casa).
static func px_dither(ci: CanvasItem, rect: Rect2, color: Color,
		cell: float = 8.0) -> void:
	var x0: float = snap(rect.position.x)
	var y0: float = snap(rect.position.y)
	var cols: int = int(rect.size.x / cell)
	var rows: int = int(rect.size.y / cell)
	# v1.9: visita so as celulas pintadas (passo 2 com offset por
	# linha) -- metade das iteracoes, mesmos retangulos desenhados.
	for cy in rows:
		var cx: int = cy % 2
		while cx < cols:
			ci.draw_rect(Rect2(x0 + cx * cell, y0 + cy * cell, cell, cell), color)
			cx += 2


## Estrela pixel 5 pontas simplificada em blocos (raridade/estrelas).
static func px_star(ci: CanvasItem, center: Vector2, radius: float,
		color: Color) -> void:
	px_diamond(ci, center, radius, color)
	px_rect(ci, Rect2(center.x - radius, center.y - PX * 0.5,
		radius * 2.0, PX), color)


## Icones pixel desenhados (sem emoji/simbolo de fonte): mapas 7x7.
const ICONS: Dictionary = {
	"home": ["...#...", "..###..", ".#####.", "#######", "##...##", "##.#.##", "##...##"],
	"sword": ["......#", ".....##", "....#.#", "...#...", "#.#....", ".##....", "#..#..."],
	"star": ["...#...", "...#...", ".#####.", "..###..", ".##.##.", "##...##", "#.....#"],
	"diamond": ["...#...", "..###..", ".#####.", "#######", ".#####.", "..###..", "...#..."],
	"tower": ["#.#.#.#", "#######", ".#####.", ".##.##.", ".#####.", ".##.##.", "#######"],
	"book": [".#####.", "#.....#", "#.###.#", "#.....#", "#.###.#", "#.....#", ".#####."],
	"gear": ["..#.#..", ".#####.", "##...##", "#..#..#", "##...##", ".#####.", "..#.#.."],
	"shield": [".#####.", "#######", "#######", ".#####.", ".#####.", "..###..", "...#..."],
	"flame": ["...#...", "..##...", "..#.#..", ".#...#.", "#..#..#", "#.....#", ".#####."],
	"drop": ["...#...", "...#...", "..#.#..", ".#...#.", "#.....#", "#..#..#", ".#####."],
	"leaf": ["....###", "..##..#", ".#..#.#", "#..#...", "#.#....", "##.....", "#......"],
	"rock": ["..###..", ".#...#.", "#..#..#", "#.....#", ".#...#.", "..###..", "......."],
	"bolt": ["....##.", "...##..", "..####.", ".#####.", "...##..", "..##...", ".##...."],
	"heart": [".##.##.", "#######", "#######", ".#####.", "..###..", "...#...", "......."],
	"skull": [".#####.", "#######", "#.###.#", "#######", ".#####.", ".#.#.#.", "......."],
	"crystal": ["...#...", "..###..", ".##.##.", "##.#.##", ".##.##.", "..###..", "...#..."],
	"cards": [".#####.", "#.....#", "#..#..#", "#.###.#", "#..#..#", "#.....#", ".#####."],
	"back": ["...#...", "..##...", ".###...", "#######", ".###...", "..##...", "...#..."],
	"play": ["#......", "##.....", "###....", "####...", "###....", "##.....", "#......"],
	"check": ["......#", ".....##", "#...##.", "##.##..", ".###...", "..#....", "......."],
	"lock": ["..###..", ".#...#.", ".#...#.", "#######", "#######", "###.###", "#######"],
	"potion": ["...##..", "...##..", "..###..", ".#####.", "#######", "#######", ".#####."],
}


static func px_icon(ci: CanvasItem, icon: String, center: Vector2,
		size_px: float, color: Color) -> void:
	var rows: Array = ICONS.get(icon, ICONS["diamond"])
	var cell: float = maxf(2.0, snap(size_px / 7.0))
	var origin: Vector2 = center - Vector2(cell * 7.0, cell * 7.0) * 0.5
	for y in rows.size():
		var row: String = String(rows[y])
		for x in row.length():
			if row[x] == "#":
				ci.draw_rect(Rect2(origin + Vector2(x * cell, y * cell),
					Vector2(cell, cell)), color)


## Control que desenha um icone pixel (abas, chips, botoes).
class PixelIcon:
	extends Control
	var icon: String = "diamond"
	var color: Color = Color.WHITE
	var icon_size: float = 28.0
	var _kit: GDScript = null # v1.9: load() uma vez por instancia

	func setup(icon_name: String, c: Color, size_px: float) -> void:
		icon = icon_name
		color = c
		icon_size = size_px
		custom_minimum_size = Vector2(size_px, size_px)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		queue_redraw()

	func _draw() -> void:
		# PixelKit e a classe externa (inner nao enxerga estatica dela).
		if _kit == null:
			_kit = load("res://src/ui/pixel_kit.gd")
		_kit.px_icon(self, icon, size * 0.5, icon_size, color)


## Transicao de tela pixel wipe (v1.4): colunas de blocos varrem a tela
## em escadinha. Nao bloqueia toque, dura ~0.35s, some sozinha.
class PixelWipe:
	extends Control
	var progress: float = 0.0 # 0..1 varredura de entrada/saida
	var _t: float = 0.0
	var _active: bool = false
	var _kit: GDScript = null

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		visible = false
		set_process(false) # v1.9: parado nao gasta _process por frame

	func play() -> void:
		_t = 0.0
		_active = true
		visible = true
		set_process(true)
		queue_redraw()

	func _process(delta: float) -> void:
		if not _active:
			set_process(false)
			return
		_t += delta / 0.38
		if _t >= 1.0:
			_active = false
			visible = false
			set_process(false)
			return
		progress = _t
		queue_redraw()

	func _draw() -> void:
		if not _active:
			return
		if _kit == null:
			_kit = load("res://src/ui/pixel_kit.gd")
		var kit: GDScript = _kit
		var cols: int = 24
		var col_w: float = size.x / float(cols)
		for i in cols:
			var local: float = clampf(progress * 1.6 - float(i) / float(cols) * 0.6,
				0.0, 1.0)
			# Entra cobrindo, sai descobrindo (triangulo no tempo).
			var cover: float = sin(local * PI)
			if cover <= 0.02:
				continue
			var h: float = size.y * cover
			var x: float = float(i) * col_w
			draw_rect(Rect2(x, 0, col_w + 1, h), Color(0.027, 0.043, 0.118, 0.96))
			kit.px_rect(self, Rect2(x, h - 8, col_w, 8),
				Color(0.961, 0.725, 0.129) if i % 2 == 0
				else Color(0.208, 0.839, 1.0))


## Anel pixel desenhado (halo do heroi, portal, marcadores).
class PixelRing:
	extends Control
	var color: Color = Color(0.961, 0.725, 0.129)
	var thickness: float = 6.0
	var squash_y: float = 1.0
	var fill_alpha: float = 0.10
	var _kit: GDScript = null

	func setup(c: Color, thick: float = 6.0, squash: float = 1.0) -> void:
		color = c
		thickness = thick
		squash_y = squash
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		queue_redraw()

	func _draw() -> void:
		if _kit == null:
			_kit = load("res://src/ui/pixel_kit.gd")
		var kit: GDScript = _kit
		var center: Vector2 = size * 0.5
		var radius: float = minf(size.x, size.y / maxf(0.1, squash_y)) * 0.48
		if fill_alpha > 0.0:
			kit.px_disc(self, center, radius,
				Color(color.r, color.g, color.b, fill_alpha), squash_y)
		kit.px_ring(self, center, radius, color, thickness, squash_y)
		kit.px_ring(self, center, radius * 0.82,
			Color(color.r, color.g, color.b, 0.45), 4.0, squash_y)
