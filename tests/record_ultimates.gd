extends SceneTree
## Grava frames da ultimate cinematografica de cada personagem (jogo real).
##   xvfb-run -a godot --path . --resolution 960x540 --fixed-fps 30 \
##     --script res://tests/record_ultimates.gd -- hero_gokun hero_naruko
## Sem argumentos: todos (herois invocaveis + inimigos + chefões).
## Frames JPG em /tmp/ult_frames/<hero_id>/frame_%04d.jpg

const OUT_ROOT: String = "/home/hatch/workspace/jogo-profissional/v1.6/.frames-ult"
const GameData = preload("res://src/data/game_data.gd")

var _recording: bool = false
var _frame_index: int = 0
var _frame_dir: String = ""


func _initialize() -> void:
	RenderingServer.frame_post_draw.connect(_on_frame_post_draw)
	root.size = Vector2i(960, 540)
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Control = scene.instantiate()
	root.add_child(main)
	await _wait(0.4)
	main.save.data["chosen_hero_id"] = "hero_gokun"
	main.save.data["roster"] = []
	for hero_id in GameData.HEROES.keys():
		if bool(GameData.HEROES[hero_id].get("summonable", false)):
			main.save.data["roster"].append(String(hero_id))
	main.save.data["crystals"] = 260
	main.save.data["tutorial_done"] = true
	main.save.data["battle_speed"] = 1
	main.save.data["seen_dialogues"] = {"torre_intro": true}

	var ids: Array = []
	for arg in OS.get_cmdline_user_args():
		ids.append(String(arg))
	if ids.is_empty():
		for hero_id in GameData.HEROES.keys():
			ids.append(String(hero_id))
	for hero_id in ids:
		await _record_ultimate(main, String(hero_id))
	print("GRAVACAO ULTIMATES OK: ", ids.size(), " personagens")
	quit(0)


func _record_ultimate(main: Control, hero_id: String) -> void:
	var summonable: bool = bool(GameData.HEROES[hero_id].get("summonable", false))
	if summonable:
		var team: Array = [hero_id]
		for filler in ["hero_gokun", "hero_naruko", "hero_ichiro"]:
			if team.size() < 3 and not team.has(filler):
				team.append(filler)
		main.save.data["team"] = team
		main.show_battle()
	else:
		main.save.data["team"] = ["hero_gokun", "hero_naruko", "hero_ichiro"]
		var enemies: Array = [hero_id]
		for filler in ["enemy_sombra", "enemy_veloz", "enemy_brutamontes"]:
			if enemies.size() < 3 and not enemies.has(filler):
				enemies.append(filler)
		main.show_battle({
			"mode": "quick", "enemies": enemies, "mult": 1.0,
			"crystals": 0, "first_bonus": 0, "variant": "batalha",
			"title": "Batalha Rápida", "boss": hero_id.begins_with("boss_"),
			"xp": 0, "objective_xp": 0, "enemy_level": 10,
		})
	await _wait(0.9)
	# Ninguem morre no meio: HP gigante p/ todos, energia cheia no ator.
	var actor_uid: String = ""
	var target_uid: String = ""
	for c in main.battle.combatants:
		c["max_hp"] = int(c["max_hp"]) * 20
		c["hp"] = int(c["max_hp"])
		if String(c["hero_id"]) == hero_id:
			actor_uid = String(c["uid"])
			c["energy"] = 100
			main.battle.current_uid = actor_uid
	for c in main.battle.combatants:
		if String(c["team"]) != String(main.battle.get_combatant(actor_uid)["team"]):
			target_uid = String(c["uid"])
			break
	main.battle_busy = false
	main.selected_target_uid = target_uid
	main._refresh_battle()
	await _wait(0.3)

	_frame_dir = OUT_ROOT + "/" + hero_id
	DirAccess.make_dir_recursive_absolute(_frame_dir)
	_frame_index = 0
	_recording = true
	await _wait(0.5)
	if summonable:
		main._on_player_action("ultimate")
	else:
		main.battle_busy = true
		main._play_ultimate_cinematic(actor_uid, target_uid,
			main.battle_generation)
	# Espera a cinematografica terminar (+ respiro final).
	var guard: int = 0
	while guard < 40:
		guard += 1
		await _wait(0.1)
		if main._ult_active:
			break
	guard = 0
	while main._ult_active and guard < 200:
		guard += 1
		await _wait(0.1)
	await _wait(0.8)
	_recording = false
	print("gravado ", hero_id, " frames=", _frame_index)


func _on_frame_post_draw() -> void:
	if not _recording:
		return
	var image: Image = root.get_texture().get_image()
	var path: String = "%s/frame_%04d.jpg" % [_frame_dir, _frame_index]
	image.save_jpg(path, 0.88)
	_frame_index += 1


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout
