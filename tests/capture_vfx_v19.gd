extends SceneTree
## Capturas da frente BATALHA/VFX v1.9: ultimate dos 8 novos, impacto
## elemental (4 elementos), numero de dano legivel, mecanicas
## (vantagem/dupla/combo) e ultimate cinematografica real.
##   xvfb-run -a godot --path . --resolution 1280x720 \
##     --script res://tests/capture_vfx_v19.gd
const OUT_DIR: String = "/home/hatch/workspace/jogo-profissional/v1.9/capturas-vfx"
const GameData = preload("res://src/data/game_data.gd")
const NEW_HEROES: Array = ["escanoro", "sasuken", "meliodo", "aizeno",
	"acer", "erzana", "killuo", "astaro"]


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	root.size = Vector2i(1280, 720)
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Control = scene.instantiate()
	root.add_child(main)
	await _wait(0.4)
	main.save.data["chosen_hero_id"] = "hero_gokun"
	main.save.data["roster"] = []
	for hero_id in GameData.HEROES.keys():
		if bool(GameData.HEROES[hero_id].get("summonable", false)):
			main.save.data["roster"].append(String(hero_id))
	main.save.data["team"] = ["hero_escanoro", "hero_sasuken", "hero_killuo"]
	main.save.data["tutorial_done"] = true
	main.save.data["battle_speed"] = 1
	main.show_battle()
	await _wait(1.0)
	var enemy_center: Vector2 = Vector2(940, 330)
	var enemy_feet: Vector2 = Vector2(940, 440)
	var hero_hands: Vector2 = Vector2(360, 340)
	for c in main.battle.combatants:
		if String(c["team"]) == "enemy":
			var node: Control = main.card_nodes[String(c["uid"])]
			enemy_center = node.center_global()
			enemy_feet = node.feet_global()
			break
	for c in main.battle.combatants:
		if String(c["team"]) == "player":
			var node2: Control = main.card_nodes[String(c["uid"])]
			hero_hands = node2.center_global() + Vector2(54, -16)
			break

	# Ultimate dos 8 novos no pico da forma.
	for short_name in NEW_HEROES:
		main.vfx.unleash_signature("hero_" + String(short_name), "ultimate",
			hero_hands, [enemy_center], 1.0)
		await _wait(0.38)
		await _capture("ultimate-" + String(short_name) + ".png")
		await _wait(0.55)

	# Especial dos 8 novos.
	for short_name in NEW_HEROES:
		main.vfx.unleash_signature("hero_" + String(short_name), "special",
			hero_hands, [enemy_center], 1.0)
		await _wait(0.30)
		await _capture("especial-" + String(short_name) + ".png")
		await _wait(0.45)

	# Impacto elemental + numero (um por alvo, tag menor, placa).
	for element in ["fogo", "vento", "terra", "agua"]:
		main.vfx.impact_elemental(enemy_center, enemy_feet, Color.WHITE,
			2, 187, false, element, 1.0, "FRAQUEZA x1,6",
			Color.html("#ffb02e"))
		await _wait(0.16)
		await _capture("impacto-" + element + ".png")
		await _wait(0.6)

	# Dano empilhado legivel (critico + normal no mesmo alvo).
	main.vfx.damage_number(enemy_center, 412, true, "CRITICO!")
	await _wait(0.12)
	main.vfx.damage_number(enemy_center, 96, false, "RESISTENCIA x0,7",
		Color(0.75, 0.82, 0.95))
	await _wait(0.18)
	await _capture("dano-legivel-empilhado.png")
	await _wait(1.0)

	# Mecanicas: vantagem, dupla, combo BREAK.
	main.vfx.advantage_fx(enemy_center, "fogo", 6)
	await _wait(0.22)
	await _capture("mecanica-vantagem.png")
	await _wait(0.6)
	main.vfx.duo_fx(Vector2(300, 460), Vector2(560, 460),
		Color.html("#57c8ff"), Color.html("#ffd23f"),
		"TECNICA EM DUPLA! Gokun + Naruko")
	await _wait(0.30)
	await _capture("mecanica-dupla.png")
	await _wait(0.6)
	main.vfx.combo_fx(Vector2(640, 470), 10, true, false)
	await _wait(0.22)
	await _capture("mecanica-combo-break.png")
	await _wait(0.6)

	# Ultimate cinematografica real (Escanoro): cut-in + impacto.
	await _real_ultimate(main, "hero_escanoro",
		"cinematica-cutin-escanoro.png", "cinematica-impacto-escanoro.png")
	print("CAPTURAS VFX V1.9 OK em ", OUT_DIR)
	quit(0)


func _real_ultimate(main: Control, hero_id: String, cutin_file: String,
		impact_file: String) -> void:
	main.show_battle()
	await _wait(0.6)
	var actor_uid: String = ""
	for c in main.battle.combatants:
		c["hp"] = int(c["max_hp"]) * 4
		c["max_hp"] = int(c["max_hp"]) * 4
		if String(c["hero_id"]) == hero_id:
			actor_uid = String(c["uid"])
			main.battle.current_uid = actor_uid
			c["energy"] = 100
	main.battle_busy = false
	main._refresh_battle()
	await _wait(0.3)
	main._on_player_action("ultimate")
	var guard: int = 0
	while not main.vfx.cutin_active() and guard < 100:
		guard += 1
		await _wait(0.05)
	await _wait(0.42)
	await _capture(cutin_file)
	var g2: int = 0
	while not main._ult_impact_done and g2 < 160:
		g2 += 1
		await _wait(0.05)
	await _wait(0.14)
	await _capture(impact_file)
	var g3: int = 0
	while (main._ult_active or main.battle_busy) and g3 < 200:
		g3 += 1
		await _wait(0.05)
	await _wait(0.4)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _capture(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = OUT_DIR + "/" + file_name
	var err: Error = image.save_png(path)
	print("captura ", path, " ", image.get_size(), " err=", err)
