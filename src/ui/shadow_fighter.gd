extends Control
## Lutador-sombra (v0.3): silhueta estilizada PROPRIA por personagem,
## desenhada por codigo, para quem ainda nao tem sprite aprovado pelo
## Felipe (regra fixa: animacao nova so entra depois da previa aprovada).
## Nada de reusar corpo de heroi como se fosse outro: cada um tem forma,
## arma, cabelo/chapeu e cor de contorno proprios, e a tela diz honestamente
## "forma sombra". Inimigos e chefoes tambem sao sombras da arena.
##
## Espaco unitario: origem nos pes, altura ~1.0, olhando para +x.
## As mesmas formas geram o retrato (rasterizado) da fila/equipe.

const GameData = preload("res://src/data/game_data.gd")

# hero_id -> [bulk, cabelo/chapeu, arma, extras]  extras: c=capa a=asas
# t=cauda h=chifres r=manto e=orelhas de fera 4=quatro bracos s=cachecol
const ARCHETYPES: Dictionary = {
	"hero_ninja_aprendiz": [0.9, "hood", "katana", "s"],
	"hero_pirata_novato": [1.0, "pirate_hat", "cutlass", ""],
	"hero_guerreiro_ki": [1.05, "spiky", "fist", ""],
	"hero_shinigami_aprendiz": [0.92, "messy", "big_sword", "r"],
	"hero_cacador_novato": [0.95, "cap", "fist", ""],
	"hero_feiticeiro_aprendiz": [0.9, "hood", "staff", "r"],
	"hero_gonn": [0.88, "tall_spiky", "fist", ""],
	"hero_renjiro": [0.98, "flame", "katana", "c"],
	"hero_zoron": [1.02, "messy", "three_swords", "s"],
	"hero_edu": [0.92, "long", "spear", "c"],
	"hero_rufio": [0.95, "straw_hat", "fist", ""],
	"hero_jin": [0.95, "messy", "daggers", "c"],
	"hero_toran": [1.0, "long", "sword", "sc"],
	"hero_goji": [1.0, "blindfold", "fist", ""],
	"hero_vejiro": [1.05, "flame", "fist", ""],
	"hero_gokun_is": [1.05, "spiky", "fist", ""],
	"hero_saito": [1.0, "bald", "fist", "c"],
	"enemy_sombra": [0.98, "hood", "claws", "ht"],
	"enemy_brutamontes": [1.45, "messy", "fist", ""],
	"enemy_veloz": [0.85, "hood", "daggers", "s"],
	"enemy_lanca": [0.95, "helmet", "spear", "c"],
	"enemy_fera": [1.05, "wolf", "claws", "et"],
	"enemy_mago": [0.92, "hood", "staff", "rc"],
	"enemy_guardiao": [1.5, "helmet", "fist", ""],
	"boss_celus": [1.1, "insect", "claws", "at"],
	"boss_gokun_negro": [1.08, "spiky", "fist", "c"],
	"boss_sukun": [1.12, "messy", "claws", "4s"],
}

var display_scale: float = 1.0
var _hero: Dictionary = {}
var _flip: bool = false
var _silhouette: bool = false # colecao: ainda nao obtido (sem cor/olho)
var _anim: String = "idle"
var _t: float = 0.0
var _lean: float = 0.0 # avanco do golpe (unidades)
var _fall: float = 0.0 # 0 em pe, 1 caido
var _flash: float = 0.0
var _bounce: float = 0.0
var _parts_cache: Array = []


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func set_hero(hero: Dictionary, flip: bool = false, as_silhouette: bool = false) -> void:
	_hero = hero.duplicate(true)
	_flip = flip
	_silhouette = as_silhouette
	_parts_cache = build_parts(String(_hero.get("id", "")))
	_anim = "idle"
	_fall = 0.0
	queue_redraw()


func current_anim() -> String:
	return _anim


var _redraw_acc: float = 0.0


func _process(delta: float) -> void:
	_t += delta
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 4.0)
	# v0.5: idle de sombra a 30 Hz (a colecao tem 20 sombras na tela);
	# flash de dano redesenha na hora para nao perder o impacto.
	_redraw_acc += delta
	if _redraw_acc >= 0.033 or _flash > 0.0:
		_redraw_acc = 0.0
		queue_redraw()


## Animacoes procedurais curtas (sombra nao tem sprite): golpe avanca e
## volta, dano treme, derrota cai, vitoria pula. Retorna duracao.
func play_anim(anim_name: String, speed_scale: float = 1.0) -> float:
	_anim = anim_name
	var dur: float = 0.55
	match anim_name:
		"attack":
			dur = 0.5
			_tween_lean(0.16, dur)
		"special":
			dur = 0.8
			_tween_lean(0.10, dur)
		"ultimate":
			dur = 1.1
			_tween_lean(0.20, dur)
		"hurt":
			dur = 0.4
			_flash = 1.0
			_tween_lean(-0.08, dur)
		"defeat":
			dur = 0.7
			var tw: Tween = create_tween()
			tw.tween_property(self, "_fall", 1.0, dur).set_trans(Tween.TRANS_QUAD) \
				.set_ease(Tween.EASE_IN)
		"victory":
			dur = 0.8
			var tw2: Tween = create_tween()
			tw2.tween_property(self, "_bounce", 0.09, 0.22)
			tw2.tween_property(self, "_bounce", 0.0, 0.22)
			tw2.tween_property(self, "_bounce", 0.07, 0.18)
			tw2.tween_property(self, "_bounce", 0.0, 0.18)
		_:
			_anim = "idle"
			dur = 0.3
	return dur / maxf(speed_scale, 0.01)


func _tween_lean(amount: float, dur: float) -> void:
	var tw: Tween = create_tween()
	tw.tween_property(self, "_lean", amount, dur * 0.38) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_lean", 0.0, dur * 0.62) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


func flash_hit(_direction: float) -> void:
	_flash = 1.0


func accent_color() -> Color:
	var c: Color = Color.html(String(_hero.get("color", "#8a8aff")))
	# Cor muito escura (Ichiro/sombras) vira contorno visivel.
	if c.get_luminance() < 0.22:
		c = c.lightened(0.45)
	return c


func _draw() -> void:
	if _hero.is_empty() or size.y <= 4.0:
		return
	var height_px: float = 182.0 * display_scale
	var feet: Vector2 = Vector2(size.x * 0.5, size.y - 14.0 * display_scale)
	var bob: float = sin(_t * 3.2 + float(hash(String(_hero.get("id", ""))) % 10)) * 0.008
	if _anim == "idle":
		feet.y -= (bob + _bounce) * height_px
	var rarity: String = String(_hero.get("rarity", "comum"))
	var accent: Color = accent_color()
	var body: Color = Color(0.055, 0.055, 0.13, 0.97)
	if _silhouette:
		body = Color(0.03, 0.03, 0.07, 0.92)
		accent = Color(0.35, 0.38, 0.55)
	# Sombra no chao + anel da classe.
	draw_set_transform(feet + Vector2(0, 3), 0.0, Vector2(1.0, 0.26))
	draw_circle(Vector2.ZERO, 68.0 * display_scale, Color(0, 0, 0, 0.42))
	var ring: Color = Color.html(String(GameData.RARITIES.get(rarity, {}).get("color", "#9aa0a6")))
	ring.a = 0.5 if not _silhouette else 0.25
	draw_arc(Vector2.ZERO, 70.0 * display_scale, 0, TAU, 48, ring, 4.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Aura de chama (Raro+ e chefoes): camadas tremulando atras do corpo.
	if not _silhouette and (GameData.rarity_index(rarity) >= 2 or bool(_hero.get("boss", false))):
		_draw_aura(feet, height_px, accent)
	# Corpo: primeiro o contorno luminoso (mesma forma, levemente maior e
	# deslocada para tras), depois a forma escura por cima.
	var dir_sign: float = -1.0 if _flip else 1.0
	var fall_rot: float = -_fall * 1.35 * dir_sign
	for pass_idx in 2:
		var grow: float = 1.045 if pass_idx == 0 else 1.0
		var shift: Vector2 = Vector2(-dir_sign * 4.5 * display_scale, -2.5) if pass_idx == 0 else Vector2.ZERO
		for part in _parts_cache:
			var kind: String = String(part["kind"])
			var pts: PackedVector2Array = PackedVector2Array()
			for p in part["points"]:
				var v: Vector2 = p
				v.x = (v.x + _lean * clampf(-v.y, 0.0, 1.0)) * dir_sign * grow
				v.y = v.y * grow
				if _fall > 0.0:
					v = v.rotated(fall_rot)
				pts.append(feet + shift + v * height_px)
			var col: Color
			if pass_idx == 0:
				col = Color(accent.r, accent.g, accent.b, 0.85)
				if kind == "weapon":
					continue
			else:
				match kind:
					"weapon":
						col = Color(0.82, 0.86, 0.95) if not _silhouette else Color(0.2, 0.22, 0.32)
					"accent":
						col = Color(accent.r, accent.g, accent.b, 0.95) if not _silhouette \
							else Color(0.10, 0.11, 0.20)
					_:
						col = body
				if _flash > 0.0 and kind == "body":
					col = col.lerp(Color.WHITE, _flash * 0.85)
			if pts.size() >= 3:
				draw_colored_polygon(pts, col)
	# Olhos brilhando (sombra viva, nao boneco).
	if not _silhouette and _fall < 0.5:
		var head: Vector2 = feet + Vector2(dir_sign * (0.055 + _lean * 0.9) * height_px,
			-0.875 * height_px)
		var eye: Color = Color(1.0, 0.95, 0.75)
		if bool(_hero.get("boss", false)):
			eye = Color.html("#ff4a4a")
		var r: float = maxf(1.8, 4.2 * display_scale)
		draw_circle(head + Vector2(dir_sign * r * 1.5, 0), r, eye)
		draw_circle(head - Vector2(dir_sign * r * 1.5, 0), r * 0.8, eye)


func _draw_aura(feet: Vector2, height_px: float, accent: Color) -> void:
	var flicker: float = 1.0 + 0.06 * sin(_t * 11.0) + 0.04 * sin(_t * 23.0)
	for layer in 3:
		var w: float = (0.27 - float(layer) * 0.055) * height_px
		var h: float = (1.18 - float(layer) * 0.16) * height_px * flicker
		var pts: PackedVector2Array = PackedVector2Array()
		var spikes: int = 9
		for i in spikes + 1:
			var frac: float = float(i) / float(spikes)
			var x: float = lerpf(-w, w, frac)
			var peak: float = sin(frac * PI)
			var y: float = -h * (0.35 + 0.65 * peak) * (1.0 - 0.18 * float(i % 2))
			pts.append(feet + Vector2(x, y))
		pts.append(feet + Vector2(w * 0.8, 0))
		pts.append(feet + Vector2(-w * 0.8, 0))
		var col: Color = Color(accent.r, accent.g, accent.b, 0.11 + float(layer) * 0.08)
		draw_colored_polygon(pts, col)


# ------------------------------------------------------------ formas (dados)
## Constroi as pecas da silhueta em espaco unitario. Estatico para o
## retrato rasterizado usar a MESMA forma do corpo.
static func build_parts(hero_id: String) -> Array:
	var arch: Array = ARCHETYPES.get(hero_id, [1.0, "messy", "fist", ""])
	var bulk: float = float(arch[0])
	var hair: String = String(arch[1])
	var weapon: String = String(arch[2])
	var extras: String = String(arch[3])
	var parts: Array = []
	var w: float = 0.148 * bulk # meia-largura do tronco
	# Capa / asas / cauda atras de tudo.
	if extras.contains("c"):
		parts.append(_part("body", [Vector2(-w * 0.6, -0.80), Vector2(-0.34 * bulk, -0.30),
			Vector2(-0.40 * bulk, -0.02), Vector2(-0.16, -0.06), Vector2(-w * 0.4, -0.55)]))
	if extras.contains("a"):
		parts.append(_part("body", [Vector2(-0.05, -0.72), Vector2(-0.42, -0.94),
			Vector2(-0.36, -0.62), Vector2(-0.45, -0.46), Vector2(-0.18, -0.50)]))
		parts.append(_part("body", [Vector2(0.02, -0.74), Vector2(0.28, -0.98),
			Vector2(0.30, -0.66), Vector2(0.38, -0.50), Vector2(0.13, -0.52)]))
	if extras.contains("t"):
		parts.append(_part("body", [Vector2(-0.08, -0.42), Vector2(-0.38, -0.30),
			Vector2(-0.52, -0.08), Vector2(-0.40, -0.04), Vector2(-0.24, -0.22),
			Vector2(-0.04, -0.34)]))
	# Pernas em base de luta (frente dobrada, tras esticada) ou manto.
	if extras.contains("r"):
		parts.append(_part("body", [Vector2(-w, -0.52), Vector2(w, -0.52),
			Vector2(0.20 * bulk, -0.01), Vector2(-0.22 * bulk, -0.01)]))
	else:
		parts.append(_part("body", [Vector2(-0.05, -0.52), Vector2(0.13 * bulk, -0.50),
			Vector2(0.23, -0.27), Vector2(0.27, -0.02), Vector2(0.12, -0.02),
			Vector2(0.07, -0.25), Vector2(-0.05, -0.40)])) # perna da frente
		parts.append(_part("body", [Vector2(-0.14 * bulk, -0.52), Vector2(0.01, -0.50),
			Vector2(-0.11, -0.27), Vector2(-0.20, -0.02), Vector2(-0.34, -0.02),
			Vector2(-0.23, -0.29), Vector2(-0.20 * bulk, -0.42)])) # perna de tras
	# Tronco inclinado para a frente.
	parts.append(_part("body", [Vector2(-w, -0.52), Vector2(w * 0.9, -0.54),
		Vector2(w * 1.05, -0.80), Vector2(0.02, -0.86), Vector2(-w * 1.05, -0.82)]))
	# Faixa/cinto na cor do heroi.
	parts.append(_part("accent", [Vector2(-w - 0.01, -0.56), Vector2(w + 0.01, -0.56),
		Vector2(w, -0.50), Vector2(-w, -0.50)]))
	if extras.contains("s"):
		parts.append(_part("accent", [Vector2(-0.02, -0.84), Vector2(-0.30, -0.78),
			Vector2(-0.36, -0.66), Vector2(-0.10, -0.72), Vector2(0.04, -0.78)]))
	# Braco de tras (guarda).
	parts.append(_part("body", [Vector2(-w * 0.7, -0.82), Vector2(-w * 1.7, -0.64),
		Vector2(-w * 1.25, -0.48), Vector2(-w * 0.2, -0.64)]))
	if extras.contains("4"):
		parts.append(_part("body", [Vector2(-w * 0.7, -0.68), Vector2(-w * 1.9, -0.52),
			Vector2(-w * 1.6, -0.42), Vector2(-w * 0.4, -0.56)]))
		parts.append(_part("body", [Vector2(w * 0.7, -0.66), Vector2(w * 2.0, -0.50),
			Vector2(w * 1.7, -0.40), Vector2(w * 0.4, -0.54)]))
	# Braco da frente + arma.
	var hand: Vector2 = Vector2(0.24 * bulk, -0.66)
	parts.append(_part("body", [Vector2(w * 0.5, -0.84), Vector2(hand.x + 0.03, hand.y - 0.07),
		Vector2(hand.x + 0.05, hand.y + 0.07), Vector2(w * 0.1, -0.68)]))
	_add_weapon(parts, weapon, hand, bulk)
	# Cabeca.
	var head_c: Vector2 = Vector2(0.03, -0.885)
	parts.append(_part("body", _blob(head_c, 0.098 * minf(bulk, 1.2), 0.105)))
	_add_hair(parts, hair, head_c, bulk, extras)
	return parts


static func _part(kind: String, points: Array) -> Dictionary:
	var pts: PackedVector2Array = PackedVector2Array()
	for p in points:
		pts.append(p)
	return {"kind": kind, "points": pts}


static func _blob(center: Vector2, rx: float, ry: float) -> Array:
	var pts: Array = []
	for i in 10:
		var a: float = TAU * float(i) / 10.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


static func _add_weapon(parts: Array, weapon: String, hand: Vector2, bulk: float) -> void:
	match weapon:
		"sword", "katana":
			var tip: Vector2 = hand + Vector2(0.34, -0.30)
			parts.append(_part("weapon", [hand + Vector2(-0.02, -0.03), tip,
				tip + Vector2(0.015, 0.05), hand + Vector2(0.03, 0.02)]))
			parts.append(_part("accent", _blob(hand, 0.035, 0.035)))
		"big_sword":
			var tip2: Vector2 = hand + Vector2(0.30, -0.44)
			parts.append(_part("weapon", [hand + Vector2(-0.05, 0.02), tip2,
				tip2 + Vector2(0.07, 0.06), hand + Vector2(0.05, -0.03)]))
		"cutlass":
			parts.append(_part("weapon", [hand, hand + Vector2(0.26, -0.18),
				hand + Vector2(0.34, -0.10), hand + Vector2(0.10, 0.03)]))
		"three_swords":
			parts.append(_part("weapon", [hand, hand + Vector2(0.32, -0.26),
				hand + Vector2(0.35, -0.20), hand + Vector2(0.05, 0.03)]))
			parts.append(_part("weapon", [Vector2(-0.16, -0.56), Vector2(-0.44, -0.78),
				Vector2(-0.40, -0.84), Vector2(-0.12, -0.62)]))
			parts.append(_part("weapon", [Vector2(0.02, -0.88), Vector2(0.30, -0.94),
				Vector2(0.30, -0.88), Vector2(0.04, -0.84)])) # terceira na boca
		"staff":
			parts.append(_part("weapon", [hand + Vector2(-0.02, 0.34), hand + Vector2(0.10, -0.42),
				hand + Vector2(0.15, -0.40), hand + Vector2(0.03, 0.34)]))
			parts.append(_part("accent", _blob(hand + Vector2(0.13, -0.46), 0.055, 0.055)))
		"spear":
			parts.append(_part("weapon", [hand + Vector2(-0.16, 0.26), hand + Vector2(0.34, -0.34),
				hand + Vector2(0.38, -0.30), hand + Vector2(-0.12, 0.28)]))
			parts.append(_part("weapon", [hand + Vector2(0.30, -0.38), hand + Vector2(0.44, -0.44),
				hand + Vector2(0.36, -0.28)]))
		"daggers":
			parts.append(_part("weapon", [hand, hand + Vector2(0.18, -0.14),
				hand + Vector2(0.20, -0.08), hand + Vector2(0.04, 0.03)]))
			parts.append(_part("weapon", [Vector2(-0.16, -0.54), Vector2(-0.32, -0.66),
				Vector2(-0.28, -0.70), Vector2(-0.12, -0.58)]))
		"claws":
			for i in 3:
				var off: float = float(i - 1) * 0.045
				parts.append(_part("weapon", [hand + Vector2(0.0, off),
					hand + Vector2(0.20, off * 1.8 - 0.06), hand + Vector2(0.05, off + 0.03)]))
		_: # fist: punho com brilho de energia
			parts.append(_part("accent", _blob(hand + Vector2(0.05, 0.0), 0.065, 0.065)))


static func _add_hair(parts: Array, hair: String, c: Vector2, bulk: float, extras: String) -> void:
	match hair:
		"spiky", "tall_spiky", "flame":
			var h: float = 0.16 if hair == "spiky" else (0.24 if hair == "tall_spiky" else 0.20)
			var lean: float = -0.05 if hair == "flame" else 0.02
			var pts: Array = [c + Vector2(-0.085, 0.02)]
			var spikes: int = 6
			for i in spikes:
				var frac: float = float(i) / float(spikes - 1)
				var x: float = lerpf(-0.085, 0.085, frac)
				var peak: float = sin(frac * PI) * 0.6 + 0.4
				pts.append(c + Vector2(x + lean, -h * peak))
				if i < spikes - 1:
					pts.append(c + Vector2(x + 0.017 + lean, -h * 0.35))
			pts.append(c + Vector2(0.085, 0.02))
			parts.append(_part("body", pts))
		"messy", "long":
			var drop: float = 0.30 if hair == "long" else 0.10
			parts.append(_part("body", [c + Vector2(-0.09, 0.04), c + Vector2(-0.10, -0.06),
				c + Vector2(-0.04, -0.12), c + Vector2(0.03, -0.13), c + Vector2(0.09, -0.07),
				c + Vector2(0.095, 0.03), c + Vector2(0.05, -0.01), c + Vector2(0.0, 0.03),
				c + Vector2(-0.05, -0.01)]))
			if hair == "long":
				parts.append(_part("body", [c + Vector2(-0.09, -0.02), c + Vector2(-0.13, drop),
					c + Vector2(-0.05, drop + 0.04), c + Vector2(-0.03, 0.02)]))
		"hood":
			parts.append(_part("body", [c + Vector2(-0.11, 0.10), c + Vector2(-0.12, -0.05),
				c + Vector2(-0.02, -0.14), c + Vector2(0.08, -0.11), c + Vector2(0.11, 0.02),
				c + Vector2(0.06, 0.05), c + Vector2(0.05, -0.05), c + Vector2(-0.04, -0.07),
				c + Vector2(-0.06, 0.06)]))
		"straw_hat":
			parts.append(_part("accent", [c + Vector2(-0.17, -0.045), c + Vector2(-0.07, -0.10),
				c + Vector2(0.07, -0.10), c + Vector2(0.17, -0.045), c + Vector2(0.08, -0.02),
				c + Vector2(-0.08, -0.02)]))
		"pirate_hat":
			parts.append(_part("body", [c + Vector2(-0.15, -0.03), c + Vector2(-0.10, -0.13),
				c + Vector2(0.02, -0.09), c + Vector2(0.12, -0.14), c + Vector2(0.15, -0.03),
				c + Vector2(0.05, -0.055), c + Vector2(-0.05, -0.055)]))
		"cap":
			parts.append(_part("accent", [c + Vector2(-0.09, -0.03), c + Vector2(-0.06, -0.11),
				c + Vector2(0.06, -0.11), c + Vector2(0.16, -0.05), c + Vector2(0.16, -0.015),
				c + Vector2(0.05, -0.03)]))
		"blindfold":
			_add_hair(parts, "spiky", c, bulk, extras)
			parts.append(_part("accent", [c + Vector2(-0.095, -0.035), c + Vector2(0.095, -0.035),
				c + Vector2(0.095, 0.015), c + Vector2(-0.095, 0.015)]))
		"helmet":
			parts.append(_part("body", [c + Vector2(-0.10, 0.05), c + Vector2(-0.10, -0.06),
				c + Vector2(0.0, -0.13), c + Vector2(0.10, -0.06), c + Vector2(0.10, 0.05),
				c + Vector2(0.04, 0.02), c + Vector2(-0.04, 0.02)]))
			parts.append(_part("accent", [c + Vector2(-0.02, -0.13), c + Vector2(0.02, -0.13),
				c + Vector2(0.03, -0.20), c + Vector2(-0.03, -0.20)]))
		"wolf":
			parts.append(_part("body", [c + Vector2(-0.08, -0.05), c + Vector2(-0.10, -0.18),
				c + Vector2(-0.02, -0.10), c + Vector2(0.03, -0.19), c + Vector2(0.08, -0.08),
				c + Vector2(0.09, 0.02), c + Vector2(-0.08, 0.02)]))
		"insect":
			parts.append(_part("body", [c + Vector2(-0.09, 0.03), c + Vector2(-0.11, -0.10),
				c + Vector2(-0.05, -0.20), c + Vector2(-0.01, -0.11), c + Vector2(0.03, -0.21),
				c + Vector2(0.07, -0.11), c + Vector2(0.10, -0.16), c + Vector2(0.10, 0.03)]))
		"bald":
			pass
	if extras.contains("h"):
		parts.append(_part("body", [c + Vector2(-0.08, -0.06), c + Vector2(-0.17, -0.16),
			c + Vector2(-0.06, -0.11)]))
		parts.append(_part("body", [c + Vector2(0.08, -0.06), c + Vector2(0.17, -0.16),
			c + Vector2(0.06, -0.11)]))


## Retrato rasterizado da silhueta (fila de turnos, slots, dialogo).
static func portrait_texture(hero_id: String, accent: Color) -> Texture2D:
	var size_px: int = 128
	var img: Image = Image.create(size_px, size_px, false, Image.FORMAT_RGBA8)
	var parts: Array = build_parts(hero_id)
	var height_px: float = 175.0
	var feet: Vector2 = Vector2(52.0, 170.0) # recorte no tronco/cabeca
	for y in size_px:
		for x in size_px:
			var unit: Vector2 = Vector2((float(x) - feet.x) / height_px,
				(float(y) - feet.y) / height_px)
			var col: Color = Color(0, 0, 0, 0)
			for part in parts:
				if Geometry2D.is_point_in_polygon(unit + Vector2(0.025, -0.012), part["points"]):
					col = Color(accent.r, accent.g, accent.b, 0.9)
			for part in parts:
				if Geometry2D.is_point_in_polygon(unit, part["points"]):
					match String(part["kind"]):
						"weapon":
							col = Color(0.82, 0.86, 0.95)
						"accent":
							col = accent
						_:
							col = Color(0.07, 0.07, 0.16)
			if col.a > 0.0:
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)
