extends Control

# Cenário da batalha desenhado por código: céu noturno, lua, montanhas e chão.

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE

func _draw() -> void:
	var w := size.x
	var h := size.y
	# Céu em degradê (faixas horizontais).
	var topo := Color(0.05, 0.06, 0.20)
	var horizonte := Color(0.35, 0.18, 0.38)
	var faixas := 24
	for i in faixas:
		var t := float(i) / faixas
		draw_rect(Rect2(0, h * 0.72 * t, w, h * 0.72 / faixas + 1), topo.lerp(horizonte, t))
	# Estrelas fixas (posições pseudoaleatórias estáveis).
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 90:
		var p := Vector2(rng.randf() * w, rng.randf() * h * 0.5)
		draw_circle(p, rng.randf_range(1.0, 2.4), Color(1, 1, 1, rng.randf_range(0.35, 0.95)))
	# Lua com brilho.
	draw_circle(Vector2(w * 0.5, 92), 58, Color(1, 0.95, 0.75, 0.18))
	draw_circle(Vector2(w * 0.5, 92), 42, Color(0.98, 0.94, 0.80))
	draw_circle(Vector2(w * 0.5 - 14, 80), 8, Color(0.88, 0.84, 0.70))
	draw_circle(Vector2(w * 0.5 + 12, 104), 6, Color(0.88, 0.84, 0.70))
	# Montanhas ao fundo.
	var montanha := Color(0.13, 0.10, 0.28)
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, h * 0.72), Vector2(w * 0.16, h * 0.42), Vector2(w * 0.34, h * 0.72)]), montanha)
	draw_colored_polygon(PackedVector2Array([
		Vector2(w * 0.28, h * 0.72), Vector2(w * 0.52, h * 0.36), Vector2(w * 0.76, h * 0.72)]), montanha.darkened(0.15))
	draw_colored_polygon(PackedVector2Array([
		Vector2(w * 0.66, h * 0.72), Vector2(w * 0.86, h * 0.44), Vector2(w, h * 0.72)]), montanha)
	# Chão da arena.
	draw_rect(Rect2(0, h * 0.72, w, h * 0.28), Color(0.16, 0.13, 0.30))
	draw_rect(Rect2(0, h * 0.72, w, 4), Color(0.45, 0.35, 0.65))
	# Elipses de luz sob os dois lados do campo.
	for cx in [w * 0.20, w * 0.80]:
		for r in range(5, 0, -1):
			draw_circle(Vector2(cx, h * 0.80), r * 34.0, Color(0.55, 0.45, 0.95, 0.045))
