extends RefCounted
## Save versionado e serializável (JSON). Pronto para, no futuro, o mesmo
## formato ir para servidor sem mudar IDs nem campos.
## Versão atual: 4 (v1.6: Torre Infinita — tower_milestones marca os
## bônus de marco já pagos, para o marco pagar uma vez só). Migracao:
## versão antiga ganha campos novos com padrao e nada se perde; versão
## mais nova que a conhecida e recusada (nao apaga progresso).

const GameData = preload("res://src/data/game_data.gd")
const SummonCore = preload("res://src/core/summon_core.gd")

const CURRENT_VERSION: int = 4
const SAVE_PATH: String = "user://save_v1.json"
## Conta de teste dos donos (pedido do gerente Stanley): perfil/save
## TOTALMENTE separado do normal, em arquivo proprio, com cristais de
## sobra para comprar cartas/invocar e testar tudo sem contaminar o
## progresso real. O save normal continua no caminho de sempre
## (SAVE_PATH) e o formato nao muda de versao: "account_id" e campo
## aditivo -- save antigo sem ele e a conta normal, e codigo antigo
## ignora o campo. Quem alterna as contas e o AccountManager
## (src/core/account_manager.gd); aqui mora a identidade do save.
const ACCOUNT_NORMAL: String = "normal"
const ACCOUNT_TEST: String = "teste_donos"
const SAVE_PATH_TEST: String = "user://save_teste_donos_v1.json"
const ACTIVE_ACCOUNT_PATH: String = "user://conta_ativa.json"
const TEST_STARTING_CRYSTALS: int = 999999
const GRANT_10000_ID: String = "stanley-10000-cristais-2026-12-29"
const GRANT_10000_AMOUNT: int = 10000

var account_id: String = ACCOUNT_NORMAL
var data: Dictionary = {}


func _init(p_account_id: String = ACCOUNT_NORMAL) -> void:
	account_id = normalize_account(p_account_id)
	data = default_data_for_account(account_id)


static func normalize_account(value: Variant) -> String:
	return ACCOUNT_TEST if String(value) == ACCOUNT_TEST else ACCOUNT_NORMAL


static func path_for_account(p_account_id: String) -> String:
	return SAVE_PATH_TEST if normalize_account(p_account_id) == ACCOUNT_TEST \
		else SAVE_PATH


func is_test_account() -> bool:
	return account_id == ACCOUNT_TEST


static func default_data() -> Dictionary:
	return default_data_for_account(ACCOUNT_NORMAL)


static func default_data_for_account(p_account_id: String) -> Dictionary:
	var account: String = normalize_account(p_account_id)
	return {
		"version": CURRENT_VERSION,
		"account_id": account,
		"chosen_hero_id": "",
		"roster": [], # hero_ids que o jogador tem (duplicata vira fragmento)
		"team": [], # ate 3 hero_ids
		"fragments": {}, # hero_id -> quantidade (10 fragmentos = 1 estrela, futuro)
		"crystals": TEST_STARTING_CRYSTALS if account == ACCOUNT_TEST \
			else GameData.STARTING_CRYSTALS + GRANT_10000_AMOUNT,
		"grants": {} if account == ACCOUNT_TEST else {GRANT_10000_ID: true},
		"pity": SummonCore.default_pity_state(),
		"wins": 0,
		"reduce_fx": false, # acessibilidade: reduzir shake/flash/particulas
		"losses": 0,
		"cleared_nodes": {}, # node_id -> true (mapa de capitulos v0.3)
		"tower_best": 0, # maior andar vencido na Torre
		"tower_floor": 1, # proximo andar a tentar
		"tower_milestones": {}, # "10" -> true (marco da Torre ja pago, v1.6)
		"battle_speed": 1, # 1 ou 2 (animacoes da batalha)
		"seen_dialogues": {}, # dialogue_id -> true
		"hero_xp": {}, # hero_id -> XP total (nivel derivado pela curva, v0.4)
		"tutorial_done": false, # tutorial guiado da primeira batalha
		"music_volume": 0.7, # 0..1 (AudioDirector v1.6)
		"sfx_volume": 0.9, # 0..1
		"muted": false, # mudo geral (v1.6)
		"reduce_shake": false,
		"reduce_flash": false,
		"reduce_particles": false,
		"relics_equipped": {}, # v1.9: hero_id -> relic_id (posse derivada)
		"survival_best": 0, # v1.9: recorde de ondas da Sobrevivência
		"hero_copies": {}, # v1.9: hero_id -> cartas duplicadas (evolução)
		"hero_evolution": {}, # v1.9: hero_id -> tier 0..3 (atrás de flag)
		"evolution_dust": 0, # v2.2: poeira de duplicata (10 = 1 carta coringa); campo aditivo, save antigo nasce 0
	}


func to_dict() -> Dictionary:
	return data.duplicate(true)


# ------------------------------------------------------- hardening v1.9
# Reimplementacao da sanitizacao do PR #2 sobre o from_dict atual
# (preserva milestones, compensacao hero_hana e volumes float 0..1 --
# merge direto do PR zeraria o volume). Regra: tipo errado nunca aborta
# com SCRIPT ERROR; campo invalido cai para o padrao e o resto do
# progresso sobrevive. Save invalido NAO muta o estado atual.
static func _is_num(value: Variant) -> bool:
	return typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT


static func _int_or(value: Variant, fallback: int) -> int:
	return int(value) if _is_num(value) else fallback


static func _float_or(value: Variant, fallback: float) -> float:
	return float(value) if _is_num(value) else fallback


static func _bool_or(value: Variant, fallback: bool) -> bool:
	return bool(value) if typeof(value) == TYPE_BOOL else fallback


func from_dict(raw: Dictionary) -> bool:
	# Versao: nao numerica, negativa ou futura = recusa sem mutar nada.
	if raw.has("version"):
		if not _is_num(raw["version"]):
			return false
		var version: int = int(raw["version"])
		if version < 0 or version > CURRENT_VERSION:
			return false
	# Identidade da conta: save da conta de teste NUNCA entra na normal
	# (nem o contrario) -- nem copiando o arquivo por cima. Save antigo
	# sem "account_id" e da conta normal (migracao sem quebrar nada).
	var raw_account: Variant = raw.get("account_id", ACCOUNT_NORMAL)
	if typeof(raw_account) != TYPE_STRING \
			or normalize_account(raw_account) != account_id \
			or (String(raw_account) != ACCOUNT_NORMAL
				and String(raw_account) != ACCOUNT_TEST):
		return false
	var merged: Dictionary = default_data_for_account(account_id)
	for key in merged.keys():
		if raw.has(key):
			merged[key] = raw[key]
	merged["version"] = CURRENT_VERSION
	merged["account_id"] = account_id
	# Numeros em faixa sa (tipo errado -> padrao do campo).
	merged["crystals"] = maxi(0, _int_or(merged.get("crystals"),
		int(default_data_for_account(account_id)["crystals"])))
	# Bonus unico +10000 cristais (Stanley, 2026-12-29): conta normal
	# existente ganha uma vez, flag impede duplicar em reload; conta
	# nova ja nasce com bonus e flag; teste mantem 999999.
	var grants: Dictionary = {}
	var raw_grants: Variant = merged.get("grants", {})
	if typeof(raw_grants) == TYPE_DICTIONARY:
		for gk in raw_grants.keys():
			if typeof(gk) == TYPE_STRING and _bool_or(raw_grants[gk], false):
				grants[String(gk)] = true
	if account_id == ACCOUNT_NORMAL and not grants.has(GRANT_10000_ID):
		merged["crystals"] = int(merged["crystals"]) + GRANT_10000_AMOUNT
		grants[GRANT_10000_ID] = true
	merged["grants"] = grants
	merged["wins"] = maxi(0, _int_or(merged.get("wins"), 0))
	merged["losses"] = maxi(0, _int_or(merged.get("losses"), 0))
	merged["battle_speed"] = clampi(_int_or(merged.get("battle_speed"), 1), 1, 2)
	merged["tower_best"] = maxi(0, _int_or(merged.get("tower_best"), 0))
	merged["tower_floor"] = maxi(1, _int_or(merged.get("tower_floor"), 1))
	merged["survival_best"] = maxi(0, _int_or(merged.get("survival_best"), 0))
	merged["evolution_dust"] = maxi(0, _int_or(merged.get("evolution_dust"), 0))
	for key in ["reduce_fx", "tutorial_done", "muted", "reduce_shake",
			"reduce_flash", "reduce_particles"]:
		merged[key] = _bool_or(merged.get(key), bool(default_data()[key]))
	# Pity: completa com padrao e trava abaixo da garantia (999 -> teto-1).
	var pity: Dictionary = SummonCore.default_pity_state()
	var raw_pity: Variant = merged.get("pity", {})
	if typeof(raw_pity) == TYPE_DICTIONARY:
		for key in pity.keys():
			pity[key] = maxi(0, _int_or(raw_pity.get(key), 0))
	for rarity in GameData.PITY_LIMITS.keys():
		var pity_key: String = "pity_" + String(rarity)
		pity[pity_key] = mini(int(pity[pity_key]),
			int(GameData.PITY_LIMITS[rarity]) - 1)
	merged["pity"] = pity
	# v0.3 -> v0.4: o toggle unico "reduce_fx" vira tres opcoes separadas.
	if bool(merged["reduce_fx"]):
		for key in ["reduce_shake", "reduce_flash", "reduce_particles"]:
			if not raw.has(key):
				merged[key] = true
	# Torre Infinita (v1.6): milestones normalizados, sem apagar nada.
	var milestones: Dictionary = {}
	var raw_milestones: Variant = merged.get("tower_milestones", {})
	if typeof(raw_milestones) == TYPE_DICTIONARY:
		for key in raw_milestones.keys():
			if typeof(key) == TYPE_STRING and String(key).is_valid_int() \
					and int(String(key)) > 0 \
					and _bool_or(raw_milestones[key], false):
				milestones[str(int(String(key)))] = true
	merged["tower_milestones"] = milestones
	# Audio: volumes antigos 0-100 viram 0..1 (150 -> 1.0, nunca zera).
	for key in ["music_volume", "sfx_volume"]:
		var vol: float = _float_or(merged.get(key),
			float(default_data()[key]))
		if vol > 1.0:
			vol /= 100.0
		merged[key] = clampf(vol, 0.0, 1.0)
	# Elenco: so string, so invocavel, sem duplicata. hero_hana (removida
	# na v1.7) compensa +30 cristais uma vez. Tipo errado nao aborta.
	var roster_limpo: Array = []
	var hana_compensada: bool = false
	var raw_roster: Variant = merged.get("roster", [])
	if typeof(raw_roster) == TYPE_ARRAY:
		for hero_id in raw_roster:
			if typeof(hero_id) != TYPE_STRING:
				continue
			var hid: String = String(hero_id)
			if hid == "hero_hana":
				if not hana_compensada:
					hana_compensada = true
					merged["crystals"] = int(merged["crystals"]) + 30
			elif GameData.HEROES.has(hid) \
					and bool(GameData.HEROES[hid].get("summonable", false)) \
					and not roster_limpo.has(hid):
				roster_limpo.append(hid)
	merged["roster"] = roster_limpo
	# Equipe: so heroi possuido, sem duplicata, ate 3.
	var team_limpo: Array = []
	var raw_team: Variant = merged.get("team", [])
	if typeof(raw_team) == TYPE_ARRAY:
		for hero_id in raw_team:
			if typeof(hero_id) == TYPE_STRING \
					and roster_limpo.has(String(hero_id)) \
					and not team_limpo.has(String(hero_id)) \
					and team_limpo.size() < 3:
				team_limpo.append(String(hero_id))
	merged["team"] = team_limpo
	var chosen: Variant = merged.get("chosen_hero_id", "")
	merged["chosen_hero_id"] = String(chosen) if typeof(chosen) == TYPE_STRING \
		and GameData.HEROES.has(String(chosen)) \
		and bool(GameData.HEROES[String(chosen)].get("summonable", false)) else ""
	# Mapas hero_id -> numero: tipo errado/negativo fora, sem abortar.
	for campo in ["fragments", "hero_xp", "hero_copies", "hero_evolution"]:
		var limpo: Dictionary = {}
		var bruto: Variant = merged.get(campo, {})
		if typeof(bruto) == TYPE_DICTIONARY:
			for hero_id in bruto.keys():
				if typeof(hero_id) == TYPE_STRING \
						and GameData.HEROES.has(String(hero_id)) \
						and _is_num(bruto[hero_id]):
					var valor: int = maxi(0, int(bruto[hero_id]))
					if campo == "hero_evolution":
						valor = mini(valor, GameData.EVOLUTION_MAX_TIER)
					if valor > 0:
						limpo[String(hero_id)] = valor
		merged[campo] = limpo
	# Nos vencidos/dialogos vistos: so chaves string com true.
	var cleared: Dictionary = {}
	var raw_cleared: Variant = merged.get("cleared_nodes", {})
	if typeof(raw_cleared) == TYPE_DICTIONARY:
		for key in raw_cleared.keys():
			if typeof(key) == TYPE_STRING \
					and GameData.all_node_ids().has(String(key)) \
					and _bool_or(raw_cleared[key], false):
				cleared[String(key)] = true
	merged["cleared_nodes"] = cleared
	var seen: Dictionary = {}
	var raw_seen: Variant = merged.get("seen_dialogues", {})
	if typeof(raw_seen) == TYPE_DICTIONARY:
		for key in raw_seen.keys():
			if typeof(key) == TYPE_STRING and _bool_or(raw_seen[key], false):
				seen[String(key)] = true
	merged["seen_dialogues"] = seen
	# Reliquias equipadas: heroi/reliquia validos, 1 por heroi e cada
	# reliquia em 1 heroi so. Posse derivada do progresso.
	var equipped: Dictionary = {}
	var raw_equipped: Variant = merged.get("relics_equipped", {})
	if typeof(raw_equipped) == TYPE_DICTIONARY:
		var used_relics: Array = []
		for hero_id in raw_equipped.keys():
			if typeof(hero_id) != TYPE_STRING \
					or typeof(raw_equipped[hero_id]) != TYPE_STRING:
				continue
			var relic_id: String = String(raw_equipped[hero_id])
			if GameData.HEROES.has(String(hero_id)) \
					and GameData.RELICS.has(relic_id) \
					and not used_relics.has(relic_id):
				equipped[String(hero_id)] = relic_id
				used_relics.append(relic_id)
	merged["relics_equipped"] = equipped
	# Quem ja jogou nao precisa de tutorial de novo.
	if not raw.has("tutorial_done") and (int(merged["wins"]) > 0
			or int(merged["losses"]) > 0):
		merged["tutorial_done"] = true
	data = merged
	return true


## Escrita atomica + backup: grava .tmp, guarda o save valido anterior
## em .bak e so entao substitui. Save corrompido nunca vira .bak (nao
## apaga o backup bom) e queda no meio da escrita nao perde o anterior.
func save_to_file(path: String = "") -> bool:
	# Sem caminho = arquivo DA PROPRIA CONTA (teste nunca grava no
	# arquivo normal por descuido de quem chama).
	if path == "":
		path = path_for_account(account_id)
	var tmp_path: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_dict()))
	file.close()
	if _file_is_valid_save(path):
		DirAccess.copy_absolute(path, path + ".bak")
	if DirAccess.rename_absolute(tmp_path, path) != OK:
		DirAccess.remove_absolute(path)
		if DirAccess.rename_absolute(tmp_path, path) != OK:
			return false
	return true


static func _file_is_valid_save(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var version: Variant = parsed.get("version", 0)
	return _is_num(version) and int(version) >= 0 \
		and int(version) <= CURRENT_VERSION


## Carrega o save; se o principal estiver corrompido, tenta o .bak.
## Falha total nao muta o estado atual (nada e sobrescrito aqui).
func load_from_file(path: String = "") -> bool:
	if path == "":
		path = path_for_account(account_id)
	if _load_one(path):
		return true
	return _load_one(path + ".bak")


func _load_one(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	return from_dict(parsed)
