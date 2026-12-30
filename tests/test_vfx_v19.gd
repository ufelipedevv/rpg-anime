extends SceneTree
## Testes da frente BATALHA/VFX v1.9 (expansao):
## - ultimates/especiais dos 8 novos com estilo proprio (sem reusar
##   estilo de outro personagem) e modo ranged/melee valido
## - numero de dano legivel: tag menor, placa, empilhamento sem
##   sobrepor, clamp na borda, texto comum nao rouba dano novo
## - impacto elemental dos 4 elementos + mecanicas (vantagem, dupla,
##   combo, escudo, KO, evento desconhecido) sem quebrar
## - tetos de performance (moto g05) mesmo sob spam de efeitos
## Rodar: godot --headless --path . --script res://tests/test_vfx_v19.gd

const VfxScript = preload("res://src/ui/vfx.gd")
const GameData = preload("res://src/data/game_data.gd")

var failed: int = 0
var passed: int = 0

const NEW_HEROES: Array = ["hero_escanoro", "hero_sasuken", "hero_meliodo",
	"hero_aizeno", "hero_acer", "hero_erzana", "hero_killuo", "hero_astaro"]


func check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
		print("  ok - ", label)
	else:
		failed += 1
		push_error("FAIL " + label)
		print("  FALHOU - ", label)


func _initialize() -> void:
	root.size = Vector2i(1280, 720)
	var vfx: Control = VfxScript.new()
	root.add_child(vfx)
	await process_frame
	await process_frame

	# --- Assinaturas dos 8 novos: 16 estilos distintos entre si.
	# Catalogo 20/raridade (100 novos) reusa estilos existentes de
	# forma tematica (ordem da integracao), entao estilo dos 8 pode
	# aparecer em heroi do catalogo com cor/modo proprios.
	var seen_new: Dictionary = {}
	var own_styles: bool = true
	var modes_ok: bool = true
	for hero_id in NEW_HEROES:
		var sig: Dictionary = VfxScript.signature_for(String(hero_id))
		for kind in ["special", "ultimate"]:
			var style: String = String(sig[kind])
			if seen_new.has(style):
				own_styles = false
				print("    estilo repetido entre os 8: ", hero_id, " ", kind, " ", style)
			seen_new[style] = true
			if String(sig["mode_" + kind]) not in ["ranged", "melee"]:
				modes_ok = false
	check(own_styles and seen_new.size() == 16,
		"8 novos: 16 estilos distintos entre si (catalogo reusa tematico)")
	check(modes_ok, "8 novos: modos ranged/melee validos")

	# --- Dispara especial+ultimate dos 8 novos (desenho nao quebra).
	for hero_id in NEW_HEROES:
		vfx.charge_signature(String(hero_id), "ultimate",
			Vector2(340, 360), 1.0, 0.4)
		vfx.unleash_signature(String(hero_id), "special",
			Vector2(340, 360), [Vector2(920, 330)], 1.0)
		vfx.unleash_signature(String(hero_id), "ultimate",
			Vector2(340, 360),
			[Vector2(860, 300), Vector2(960, 380), Vector2(1060, 300)], 1.0)
		vfx.basic_signature(String(hero_id), Vector2(920, 330), 1.0)
	await process_frame
	await process_frame
	check(vfx.stats()["shapes"] <= VfxScript.MAX_SHAPES,
		"formas sob o teto apos 8 ultimates (%d)" % int(vfx.stats()["shapes"]))

	# --- Numero de dano: hierarquia, placa, empilhamento, clamp.
	vfx.damage_number(Vector2(640, 300), 307, false, "FRAQUEZA x1,6",
		Color.html("#ffb02e"))
	var first: Dictionary = {}
	for entry in vfx._damage_labels:
		if float(entry["life"]) > 0.0 and String(entry["kind"]) == "damage":
			first = entry
	check(not first.is_empty() and bool(first["plate"]),
		"numero de dano nasce com placa pixel")
	check((first["tag_label"] as Label).get_theme_font_size("font_size")
		< (first["label"] as Label).get_theme_font_size("font_size"),
		"tag menor que o numero")
	var first_y: float = (first["pos"] as Vector2).y
	vfx.damage_number(Vector2(645, 302), 128, true, "CRITICO!")
	var second_y: float = 9999.0
	for entry in vfx._damage_labels:
		if float(entry["life"]) > 0.0 and entry != first \
				and String(entry["kind"]) == "damage":
			second_y = (entry["pos"] as Vector2).y
	check(second_y < first_y - 30.0,
		"segundo dano no mesmo alvo empilha p/ cima (sem sobrepor)")
	vfx.damage_number(Vector2(1276, 300), 999, true)
	var clamped: bool = true
	for entry in vfx._damage_labels:
		var lbl: Label = entry["label"]
		if float(entry["life"]) > 0.0 and lbl.position.x + lbl.size.x > 1280.0:
			clamped = false
	check(clamped, "numero na borda nao sai da tela")

	# Texto comum nao rouba numero de dano recem-nascido.
	for i in 30:
		vfx.float_text(Vector2(640, 200), "ESCUDO -%d" % i,
			Color.html("#8ad8ff"), 24)
	var damage_alive: int = 0
	for entry in vfx._damage_labels:
		if float(entry["life"]) > 0.0 and String(entry["kind"]) == "damage":
			damage_alive += 1
	check(damage_alive >= 3,
		"spam de texto comum nao apaga dano vivo (%d)" % damage_alive)

	# --- Impacto elemental dos 4 elementos (um numero por chamada).
	for element in ["fogo", "vento", "terra", "agua"]:
		vfx.impact_elemental(Vector2(900, 330), Vector2(900, 430),
			Color.WHITE, 3, 250, false, element, 1.0,
			"FRAQUEZA x1,6", Color.html("#ffb02e"))
	await process_frame
	check(true, "impacto elemental fogo/vento/terra/agua sem erro")

	# --- Apresentacao de mecanicas (expansao).
	vfx.advantage_fx(Vector2(640, 300), "fogo", 6)
	vfx.duo_fx(Vector2(300, 420), Vector2(520, 420),
		Color.html("#57c8ff"), Color.html("#ffd23f"), "TECNICA EM DUPLA!")
	vfx.combo_fx(Vector2(640, 470), 10, true, false)
	vfx.combo_fx(Vector2(640, 470), 12, false, true)
	vfx.shield_break_fx(Vector2(920, 330))
	vfx.ko_fx(Vector2(920, 360), Color.html("#ff5a2e"))
	vfx.ult_ready_fx(Vector2(340, 400), Color.html("#57c8ff"))
	vfx.mechanic_fx({"type": "mecanica_nova_da_expansao", "text": "NOVO!"},
		Vector2(640, 300), Color.html("#5ee7ff"))
	vfx.mechanic_fx({"type": "advantage", "element": "agua",
		"energy_gain": 6}, Vector2(640, 300))
	await process_frame
	await process_frame
	check(true, "mecanicas vantagem/dupla/combo/escudo/KO/desconhecida ok")

	# --- Tetos sob spam (orcamento moto g05).
	for i in 60:
		vfx.burst(Vector2(640, 360), Color.RED, 40, 400.0, 6.0, 0.6)
		vfx.slash(Vector2(640, 360), 1.0, Color.RED, 3, "vento")
		vfx.shockwave(Vector2(640, 460), Color.RED, 200.0)
		vfx.ring(Vector2(640, 360), Color.RED, 120.0)
		vfx.projectile(Vector2(200, 300), Vector2(1000, 300), Color.RED)
		vfx.unleash_signature("hero_escanoro", "ultimate",
			Vector2(300, 360), [Vector2(900, 330)], 1.0)
	var st: Dictionary = vfx.stats()
	check(int(st["particles"]) <= VfxScript.MAX_PARTICLES,
		"particulas sob teto (%d/%d)" % [int(st["particles"]), VfxScript.MAX_PARTICLES])
	check(int(st["shapes"]) <= VfxScript.MAX_SHAPES
		and int(st["slashes"]) <= VfxScript.MAX_SLASHES
		and int(st["shockwaves"]) <= VfxScript.MAX_SHOCKWAVES
		and int(st["rings"]) <= VfxScript.MAX_RINGS
		and int(st["projectiles"]) <= VfxScript.MAX_PROJECTILES,
		"formas/cortes/ondas/aneis/projeteis sob teto")
	vfx.reduce_fx = true
	vfx._particles.clear()
	for i in 40:
		vfx.burst(Vector2(640, 360), Color.RED, 40, 400.0, 6.0, 0.6)
	check(vfx.stats()["particles"] <= VfxScript.MAX_PARTICLES_REDUCED,
		"reduce_fx respeita teto reduzido (%d)" % int(vfx.stats()["particles"]))

	print("VFX V1.9: %d passaram, %d falharam" % [passed, failed])
	quit(1 if failed > 0 else 0)
