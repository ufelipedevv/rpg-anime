extends SceneTree
## Conta de teste dos donos (pedido do gerente Stanley): prova de
## isolamento entre conta normal e conta de teste em arquivos
## temporarios (nunca toca no save real):
## - normal legada (sem account_id) migra sem perder nada;
## - teste nasce com 999.999 cristais, colecao/progresso zerados;
## - gastar/invocar/subir Torre na teste nao altera a normal (nem o
##   arquivo dela muda um byte) e vice-versa;
## - reabastecer/resetar so existem na teste;
## - save de uma conta nao carrega na outra; ponteiro lembra a ativa.
## Rodar: godot --headless --path . --script res://tests/test_conta_teste.gd

const AccountManager = preload("res://src/core/account_manager.gd")
const GameData = preload("res://src/data/game_data.gd")
const SaveData = preload("res://src/core/save_data.gd")
const SummonCore = preload("res://src/core/summon_core.gd")

const NORMAL_PATH: String = "user://_test_conta_normal.json"
const TEST_PATH: String = "user://_test_conta_teste.json"
const ACTIVE_PATH: String = "user://_test_conta_ativa.json"
const FRESH_NORMAL: String = "user://_test_conta_fresh_normal.json"
const FRESH_TEST: String = "user://_test_conta_fresh_teste.json"
const FRESH_ACTIVE: String = "user://_test_conta_fresh_ativa.json"

var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	_cleanup()
	_test_isolation()
	_test_fresh_accounts_and_pointer()
	_cleanup()
	print("CONTA TESTE: %d passaram, %d falharam" % [passed, failed])
	quit(1 if failed > 0 else 0)


func check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
		print("  ok - ", label)
	else:
		failed += 1
		push_error("FAIL - " + label)
		print("  FALHOU - ", label)


func _cleanup() -> void:
	for path in [NORMAL_PATH, TEST_PATH, ACTIVE_PATH,
			FRESH_NORMAL, FRESH_TEST, FRESH_ACTIVE]:
		for suffix in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(path + suffix):
				DirAccess.remove_absolute(path + suffix)


func _read(path: String) -> String:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var text: String = file.get_as_text()
	file.close()
	return text


func _write(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


## Invocacao igual a da UI (custo + pity + elenco/fragmento), direto
## no save da conta ativa -- e o gasto que nao pode vazar de conta.
func _summon_batch(save: RefCounted, count: int, summon_seed: int) -> void:
	var core: RefCounted = SummonCore.new()
	core.setup(summon_seed)
	save.data["crystals"] = int(save.data["crystals"]) \
		- GameData.SUMMON_COST_CRYSTALS * count
	for i in count:
		var result: Dictionary = core.summon(save.data["pity"])
		save.data["pity"] = result["state"]
		var hero_id: String = String(result["hero_id"])
		var roster: Array = save.data["roster"]
		if roster.has(hero_id):
			var fragments: Dictionary = save.data["fragments"]
			fragments[hero_id] = int(fragments.get(hero_id, 0)) + 1
			save.data["fragments"] = fragments
		else:
			roster.append(hero_id)
		save.data["roster"] = roster


func _test_isolation() -> void:
	# Save normal LEGADO (formato de antes da conta de teste).
	_write(NORMAL_PATH, JSON.stringify({
		"version": 4, "chosen_hero_id": "hero_gokun",
		"roster": ["hero_gokun"], "team": ["hero_gokun"],
		"crystals": 260, "wins": 3, "tower_best": 7, "tower_floor": 8,
		"cleared_nodes": {"cap1_1": true},
	}))
	var accounts: RefCounted = AccountManager.new(
		NORMAL_PATH, TEST_PATH, ACTIVE_PATH)
	check(accounts.load_active() == SaveData.ACCOUNT_NORMAL,
		"sem ponteiro, abre na conta normal")
	check(int(accounts.save.data["crystals"]) == 260
		and accounts.save.data["roster"] == ["hero_gokun"]
		and int(accounts.save.data["tower_best"]) == 7,
		"save normal legado migra sem perder cristais/elenco/Torre")

	# Entra na conta de teste: nasce rica e zerada, normal intacta.
	check(accounts.switch_to(SaveData.ACCOUNT_TEST), "troca para a teste")
	check(accounts.is_test_account()
		and int(accounts.save.data["crystals"])
			== SaveData.TEST_STARTING_CRYSTALS,
		"conta de teste nasce com 999.999 cristais")
	check((accounts.save.data["roster"] as Array).is_empty()
		and int(accounts.save.data["tower_best"]) == 0
		and String(accounts.save.data["chosen_hero_id"]) == "",
		"conta de teste nasce sem colecao/progresso da normal")
	var normal_bytes: String = _read(NORMAL_PATH)
	check(JSON.parse_string(normal_bytes)["account_id"]
		== SaveData.ACCOUNT_NORMAL
		and JSON.parse_string(_read(TEST_PATH))["account_id"]
			== SaveData.ACCOUNT_TEST,
		"cada arquivo carrega a identidade da propria conta")

	# Gasta/invoca/progride NA TESTE: normal nao muda nem um byte.
	accounts.save.data["chosen_hero_id"] = "hero_naruko"
	accounts.save.data["roster"] = ["hero_naruko"]
	accounts.save.data["team"] = ["hero_naruko"]
	_summon_batch(accounts.save, 10, 777)
	accounts.save.data["tower_best"] = 25
	accounts.save.data["tower_floor"] = 26
	accounts.save.data["tower_milestones"] = {"10": true, "20": true}
	accounts.save.data["cleared_nodes"] = {"cap1_1": true, "cap1_boss": true}
	accounts.save.data["wins"] = 99
	accounts.persist()
	check(int(accounts.save.data["crystals"])
		== SaveData.TEST_STARTING_CRYSTALS - GameData.SUMMON_COST_CRYSTALS * 10,
		"invocar x10 na teste desconta so dela")
	check(_read(NORMAL_PATH) == normal_bytes,
		"arquivo da conta normal identico apos gastar/invocar na teste")

	# Volta para a normal: tudo como estava.
	check(accounts.switch_to(SaveData.ACCOUNT_NORMAL), "volta para a normal")
	check(int(accounts.save.data["crystals"]) == 260
		and accounts.save.data["roster"] == ["hero_gokun"]
		and int(accounts.save.data["tower_best"]) == 7
		and int(accounts.save.data["wins"]) == 3,
		"normal intacta: cristais/elenco/Torre/vitorias de antes")
	var test_bytes: String = _read(TEST_PATH)

	# Gasta/invoca NA NORMAL: teste nao muda nem um byte.
	_summon_batch(accounts.save, 1, 888)
	accounts.save.data["wins"] = 4
	accounts.persist()
	check(int(accounts.save.data["crystals"]) == 260 - GameData.SUMMON_COST_CRYSTALS,
		"invocar x1 na normal desconta so dela")
	check(_read(TEST_PATH) == test_bytes,
		"arquivo da conta de teste identico apos gastar na normal")
	check(accounts.switch_to(SaveData.ACCOUNT_TEST), "volta para a teste")
	check(int(accounts.save.data["crystals"])
			== SaveData.TEST_STARTING_CRYSTALS - GameData.SUMMON_COST_CRYSTALS * 10
		and int(accounts.save.data["tower_best"]) == 25
		and int(accounts.save.data["wins"]) == 99,
		"teste preserva o progresso dela entre trocas")

	# Reabastecer e resetar: so na teste.
	accounts.save.data["crystals"] = 5
	accounts.save.data["music_volume"] = 0.33
	accounts.persist()
	check(accounts.refill_test_crystals()
		and int(accounts.save.data["crystals"])
			== SaveData.TEST_STARTING_CRYSTALS,
		"reabastecer devolve 999.999 na teste")
	check(accounts.reset_test_account()
		and int(accounts.save.data["crystals"])
			== SaveData.TEST_STARTING_CRYSTALS
		and (accounts.save.data["roster"] as Array).is_empty()
		and int(accounts.save.data["tower_best"]) == 0
		and absf(float(accounts.save.data["music_volume"]) - 0.33) < 0.001,
		"reset zera a teste e preserva o volume")
	check(accounts.switch_to(SaveData.ACCOUNT_NORMAL)
		and int(accounts.save.data["crystals"]) == 260 - GameData.SUMMON_COST_CRYSTALS,
		"reset da teste nao tocou na normal")
	check(not accounts.refill_test_crystals()
		and not accounts.reset_test_account()
		and int(accounts.save.data["crystals"]) == 260 - GameData.SUMMON_COST_CRYSTALS
		and accounts.save.data["roster"].has("hero_gokun"),
		"reabastecer/resetar nao existem na conta normal")

	# Save de uma conta nao entra na outra, nem na mao.
	var test_dict: Dictionary = JSON.parse_string(_read(TEST_PATH))
	var normal_save: RefCounted = SaveData.new(SaveData.ACCOUNT_NORMAL)
	var before: Dictionary = normal_save.to_dict()
	check(not normal_save.from_dict(test_dict)
		and normal_save.to_dict() == before,
		"save da teste recusado na normal sem mutar nada")
	var test_save: RefCounted = SaveData.new(SaveData.ACCOUNT_TEST)
	check(not test_save.from_dict({"version": 4, "crystals": 260}),
		"save legado (normal) recusado na teste")


func _test_fresh_accounts_and_pointer() -> void:
	var accounts: RefCounted = AccountManager.new(
		FRESH_NORMAL, FRESH_TEST, FRESH_ACTIVE)
	accounts.load_active()
	check(int(accounts.save.data["crystals"]) == GameData.STARTING_CRYSTALS,
		"normal nova nasce com os cristais de sempre")
	accounts.switch_to(SaveData.ACCOUNT_TEST)
	check(FileAccess.file_exists(FRESH_TEST)
		and int(accounts.save.data["crystals"])
			== SaveData.TEST_STARTING_CRYSTALS,
		"primeira entrada cria o arquivo da teste com 999.999")
	# Reabrir o jogo lembra a conta ativa; ponteiro podre = normal.
	var reopened: RefCounted = AccountManager.new(
		FRESH_NORMAL, FRESH_TEST, FRESH_ACTIVE)
	check(reopened.load_active() == SaveData.ACCOUNT_TEST,
		"reabrir mantem a conta de teste ativa")
	_write(FRESH_ACTIVE, "lixo nao-json")
	var fallback: RefCounted = AccountManager.new(
		FRESH_NORMAL, FRESH_TEST, FRESH_ACTIVE)
	check(fallback.load_active() == SaveData.ACCOUNT_NORMAL,
		"ponteiro corrompido cai para a conta normal")
