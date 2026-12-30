extends SceneTree
## Capturas da conta de teste dos donos: hub/configuracoes nas duas
## contas, escolha de heroi da teste, invocacao x10 com o saldo de
## teste e volta para a normal com o saldo intacto. Contas em
## arquivos temporarios semeados -- o save real nao e tocado.
##   xvfb-run -a godot --path . --resolution 1280x720 \
##     --script res://tests/capture_conta_teste.gd

const OUT_DIR: String = "/home/hatch/workspace/jogo-profissional/conta-teste-donos/capturas"
const AccountManager = preload("res://src/core/account_manager.gd")
const SaveData = preload("res://src/core/save_data.gd")

const NORMAL_PATH: String = "user://_captura_conta_normal.json"
const TEST_PATH: String = "user://_captura_conta_teste.json"
const ACTIVE_PATH: String = "user://_captura_conta_ativa.json"

var failed: int = 0


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	_cleanup()
	root.size = Vector2i(1280, 720)
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Control = scene.instantiate()
	root.add_child(main)
	await _wait(0.4)
	# Contas temporarias: normal semeada como um jogador real.
	main.accounts = AccountManager.new(NORMAL_PATH, TEST_PATH, ACTIVE_PATH)
	main.accounts.load_active()
	main.save = main.accounts.save
	main.save.data["chosen_hero_id"] = "hero_gokun"
	main.save.data["roster"] = ["hero_gokun", "hero_naruko", "hero_ichiro"]
	main.save.data["team"] = ["hero_gokun", "hero_naruko", "hero_ichiro"]
	main.save.data["crystals"] = 260
	main.save.data["wins"] = 14
	main.save.data["losses"] = 2
	main.save.data["tutorial_done"] = true
	main.save.data["seen_dialogues"] = {"intro": true, "torre_intro": true}
	main._persist()
	main._after_account_change()

	main.show_hub()
	await _wait(0.8)
	await _capture("01-hub-conta-normal.png")
	main.show_settings()
	await _wait(0.8)
	await _capture("02-config-conta-normal.png")

	_press_meta(main, "account_switch_test")
	await _wait(0.8)
	_expect(int(main.save.data["crystals"])
		== SaveData.TEST_STARTING_CRYSTALS, "teste com 999.999 nas config")
	await _capture("03-config-conta-teste-999999.png")

	_press_meta(main, "settings_back") # sem heroi: cai na escolha
	await _wait(0.8)
	await _capture("04-escolha-heroi-conta-teste.png")
	main.save.data["seen_dialogues"] = {"intro": true, "torre_intro": true}
	main._on_choose_starter("hero_gokun")
	await _wait(0.8)
	await _capture("05-hub-conta-teste.png")

	main.show_summon()
	await _wait(0.8)
	await _capture("06-invocacao-conta-teste.png")
	main._on_summon(10)
	await _wait(6.0)
	_expect(int(main.save.data["crystals"])
		== SaveData.TEST_STARTING_CRYSTALS - 100, "x10 descontou 100 da teste")
	await _capture("07-invocacao-x10-saldo-teste.png")

	main.show_settings()
	await _wait(0.6)
	_press_meta(main, "account_switch_normal")
	await _wait(0.6)
	_press_meta(main, "settings_back")
	await _wait(0.8)
	_expect(int(main.save.data["crystals"]) == 260,
		"normal de volta com os 260 intactos")
	await _capture("08-hub-normal-saldo-intacto.png")

	_cleanup()
	print("CAPTURAS CONTA TESTE %s em %s" % [
		"OK" if failed == 0 else "COM %d FALHAS" % failed, OUT_DIR])
	quit(1 if failed > 0 else 0)


func _expect(condition: bool, label: String) -> void:
	if condition:
		print("  ok - ", label)
	else:
		failed += 1
		push_error("FAIL - " + label)


func _press_meta(main: Control, meta: String) -> void:
	var node: Node = _find_meta(main.screen_root, meta)
	if node == null or not (node is BaseButton):
		failed += 1
		push_error("FAIL botao nao encontrado: " + meta)
		return
	(node as BaseButton).pressed.emit()


func _find_meta(node: Node, meta: String) -> Node:
	if node.has_meta(meta):
		return node
	for child in node.get_children():
		var found: Node = _find_meta(child, meta)
		if found != null:
			return found
	return null


func _cleanup() -> void:
	for path in [NORMAL_PATH, TEST_PATH, ACTIVE_PATH]:
		for suffix in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(path + suffix):
				DirAccess.remove_absolute(path + suffix)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _capture(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = OUT_DIR + "/" + file_name
	var err: Error = image.save_png(path)
	print("captura ", path, " ", image.get_size(), " err=", err)
