extends RefCounted
## Contas do jogo: NORMAL (progresso real) e TESTE DOS DONOS (pedido
## do gerente Stanley) -- saves em arquivos separados, nada vaza de
## uma para a outra (colecao, progresso, Torre, economia, pity...).
##
## - Normal: user://save_v1.json (o de sempre, sem migracao forcada).
## - Teste:  user://save_teste_donos_v1.json, nasce com 999.999
##   cristais e tem reabastecer/resetar so nela.
## - Qual conta esta ativa fica em user://conta_ativa.json (ponteiro
##   pequeno); ponteiro ausente/corrompido = conta normal.
## Trocar de conta grava a atual no arquivo DELA antes de carregar a
## outra. Se o arquivo da conta NORMAL existe mas nao carrega (ex.:
## versao futura), a troca e RECUSADA e nada muda -- nunca apaga nem
## sobrescreve progresso real para "resolver". A conta de teste e
## descartavel por desenho: arquivo dela ilegivel renasce fresca com
## 999.999 (e para isso que ela existe).
## Caminhos injetaveis no construtor para o teste headless provar o
## isolamento em arquivos temporarios sem tocar no save real.

const SaveData = preload("res://src/core/save_data.gd")

# Ajustes que o reset da conta de teste preserva (conforto, nao
# progresso): som, acessibilidade e velocidade de batalha.
const RESET_KEPT_KEYS: Array = [
	"music_volume", "sfx_volume", "muted", "battle_speed",
	"reduce_fx", "reduce_shake", "reduce_flash", "reduce_particles",
]

var account_id: String = SaveData.ACCOUNT_NORMAL
var save: RefCounted = SaveData.new()

var _normal_path: String
var _test_path: String
var _active_path: String


func _init(normal_path: String = SaveData.SAVE_PATH,
		test_path: String = SaveData.SAVE_PATH_TEST,
		active_path: String = SaveData.ACTIVE_ACCOUNT_PATH) -> void:
	_normal_path = normal_path
	_test_path = test_path
	_active_path = active_path


func path_for(p_account_id: String) -> String:
	return _test_path if SaveData.normalize_account(p_account_id) \
		== SaveData.ACCOUNT_TEST else _normal_path


func is_test_account() -> bool:
	return account_id == SaveData.ACCOUNT_TEST


func account_label() -> String:
	return "CONTA DE TESTE DOS DONOS" if is_test_account() \
		else "CONTA NORMAL"


## Carrega a conta apontada pelo ponteiro (padrao: normal). Conta sem
## arquivo ainda nasce fresca (teste ja com 999.999) e e gravada na
## hora, para o arquivo existir desde o primeiro uso. Arquivo
## existente mas ilegivel: fica o padrao em memoria SEM sobrescrever
## o arquivo (mesma regra historica do save normal).
func load_active() -> String:
	var wanted: String = _read_pointer()
	var loaded: RefCounted = _load_account(wanted)
	if loaded == null:
		# Save NORMAL ilegivel: padrao em memoria, arquivo intacto
		# (proximo persist segue a regra historica do jogo).
		loaded = SaveData.new(wanted)
	account_id = wanted
	save = loaded
	return account_id


## Alterna de conta. Grava a atual no arquivo dela, carrega a destino
## (fresca se nunca existiu) e so entao move o ponteiro. Retorna
## false sem mudar nada se a destino existe mas nao carrega.
func switch_to(p_account_id: String) -> bool:
	var target: String = SaveData.normalize_account(p_account_id)
	if target == account_id:
		return true
	var loaded: RefCounted = _load_account(target)
	if loaded == null:
		return false
	persist()
	account_id = target
	save = loaded
	_write_pointer(target)
	return true


## Grava o save ativo no arquivo da propria conta. Unico caminho de
## escrita da UI -- nao existe persist que acerte a outra conta.
func persist() -> bool:
	return save.save_to_file(path_for(account_id))


## Reabastece os cristais da conta de teste (so nela). Nunca reduz:
## se ja houver mais que o teto de teste, fica como esta.
func refill_test_crystals() -> bool:
	if not is_test_account():
		return false
	save.data["crystals"] = maxi(int(save.data.get("crystals", 0)),
		SaveData.TEST_STARTING_CRYSTALS)
	return persist()


## Reseta a conta de teste para o nascimento (999.999 cristais,
## colecao/progresso/Torre zerados), preservando som/acessibilidade.
## Na conta normal nao faz nada -- reset nao existe para ela.
func reset_test_account() -> bool:
	if not is_test_account():
		return false
	var kept: Dictionary = {}
	for key in RESET_KEPT_KEYS:
		if save.data.has(key):
			kept[key] = save.data[key]
	save.data = SaveData.default_data_for_account(SaveData.ACCOUNT_TEST)
	for key in kept.keys():
		save.data[key] = kept[key]
	return persist()


# ---------------------------------------------------------------- interno
## SaveData carregado/fresco, ou null se o arquivo existe mas nao
## carrega (corrompido sem .bak bom, versao futura, outra conta).
func _load_account(p_account_id: String) -> RefCounted:
	var path: String = path_for(p_account_id)
	var candidate: RefCounted = SaveData.new(p_account_id)
	if candidate.load_from_file(path):
		return candidate
	if FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak"):
		if SaveData.normalize_account(p_account_id) \
				!= SaveData.ACCOUNT_TEST:
			return null
		# Teste descartavel: ilegivel renasce (normal nunca passa aqui).
		candidate.save_to_file(path)
		return candidate
	# Primeira vez nesta conta: nasce e ja grava o arquivo dela.
	candidate.save_to_file(path)
	return candidate


func _read_pointer() -> String:
	if not FileAccess.file_exists(_active_path):
		return SaveData.ACCOUNT_NORMAL
	var file: FileAccess = FileAccess.open(_active_path, FileAccess.READ)
	if file == null:
		return SaveData.ACCOUNT_NORMAL
	var json: JSON = JSON.new()
	var parsed: Variant = json.data if json.parse(file.get_as_text()) == OK \
		else null
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return SaveData.ACCOUNT_NORMAL
	return SaveData.normalize_account(parsed.get("account_id",
		SaveData.ACCOUNT_NORMAL))


func _write_pointer(p_account_id: String) -> bool:
	var tmp_path: String = _active_path + ".tmp"
	var file: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"account_id": p_account_id}))
	file.close()
	if DirAccess.rename_absolute(tmp_path, _active_path) != OK:
		DirAccess.remove_absolute(_active_path)
		return DirAccess.rename_absolute(tmp_path, _active_path) == OK
	return true
