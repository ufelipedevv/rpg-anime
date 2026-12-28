extends RefCounted
## Save versionado e serializável (JSON). Pronto para, no futuro, o mesmo
## formato ir para servidor sem mudar IDs nem campos.
## Versão atual: 3 (v0.4: XP/nivel por heroi, tutorial, volumes e acessibilidade
## separada). Migracao: versão antiga ganha campos novos com padrao e nada se
## perde; versão mais nova que a conhecida e recusada (nao apaga progresso).

const GameData = preload("res://src/data/game_data.gd")
const SummonCore = preload("res://src/core/summon_core.gd")

const CURRENT_VERSION: int = 3
const SAVE_PATH: String = "user://save_v1.json"

var data: Dictionary = {}


func _init() -> void:
	data = default_data()


static func default_data() -> Dictionary:
	return {
		"version": CURRENT_VERSION,
		"chosen_hero_id": "",
		"roster": [], # hero_ids que o jogador tem (duplicata vira fragmento)
		"team": [], # ate 3 hero_ids
		"fragments": {}, # hero_id -> quantidade (10 fragmentos = 1 estrela, futuro)
		"crystals": GameData.STARTING_CRYSTALS,
		"pity": SummonCore.default_pity_state(),
		"wins": 0,
		"reduce_fx": false, # acessibilidade: reduzir shake/flash/particulas
		"losses": 0,
		"cleared_nodes": {}, # node_id -> true (mapa de capitulos v0.3)
		"tower_best": 0, # maior andar vencido na Torre
		"tower_floor": 1, # proximo andar a tentar
		"battle_speed": 1, # 1 ou 2 (animacoes da batalha)
		"seen_dialogues": {}, # dialogue_id -> true
		"hero_xp": {}, # hero_id -> XP total (nivel derivado pela curva, v0.4)
		"tutorial_done": false, # tutorial guiado da primeira batalha
		"music_volume": 70, # 0-100 (bus Music)
		"sfx_volume": 90, # 0-100 (bus SFX)
		"reduce_shake": false,
		"reduce_flash": false,
		"reduce_particles": false,
	}


func to_dict() -> Dictionary:
	return data.duplicate(true)


func from_dict(raw: Dictionary) -> bool:
	var raw_version: Variant = raw.get("version", 0)
	if typeof(raw_version) not in [TYPE_INT, TYPE_FLOAT] \
			or not is_finite(float(raw_version)) \
			or int(raw_version) != raw_version:
		return false
	var version: int = int(raw_version)
	if version < 0 or version > CURRENT_VERSION:
		return false
	var merged: Dictionary = default_data()
	for key in merged.keys():
		if not raw.has(key):
			continue
		var value: Variant = raw[key]
		var expected_type: int = typeof(merged[key])
		if typeof(value) == expected_type:
			merged[key] = value
		elif expected_type == TYPE_INT and typeof(value) == TYPE_FLOAT \
				and is_finite(float(value)):
			merged[key] = int(value)
	merged["version"] = CURRENT_VERSION

	# Save files are user-controlled input; normalize nested collections before
	# exposing them to the UI or battle setup.
	var roster: Array = _normalize_hero_ids(merged["roster"] as Array, true)
	merged["roster"] = roster
	var chosen_id: String = String(merged["chosen_hero_id"])
	if not _is_summonable_hero(chosen_id):
		merged["chosen_hero_id"] = ""
	elif roster.is_empty():
		roster.append(chosen_id)
	var team: Array = []
	for hero_id in _normalize_hero_ids(merged["team"] as Array, true):
		if roster.has(hero_id) and team.size() < 3:
			team.append(hero_id)
	merged["team"] = team

	var fragments: Dictionary = {}
	var raw_fragments: Dictionary = merged["fragments"]
	for hero_id in raw_fragments:
		var amount: Variant = raw_fragments[hero_id]
		if _is_summonable_hero(String(hero_id)) \
				and typeof(amount) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(amount)):
			fragments[String(hero_id)] = clampi(int(amount), 0, 1000000000)
	merged["fragments"] = fragments

	var hero_xp: Dictionary = {}
	var raw_xp: Dictionary = merged["hero_xp"]
	for hero_id in raw_xp:
		var amount: Variant = raw_xp[hero_id]
		if GameData.HEROES.has(hero_id) \
				and typeof(amount) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(amount)):
			hero_xp[String(hero_id)] = clampi(int(amount), 0, 1000000000)
	merged["hero_xp"] = hero_xp

	var cleared: Dictionary = {}
	var raw_cleared: Dictionary = merged["cleared_nodes"]
	for node_id in raw_cleared:
		if GameData.all_node_ids().has(String(node_id)) \
				and typeof(raw_cleared[node_id]) == TYPE_BOOL and raw_cleared[node_id]:
			cleared[String(node_id)] = true
	merged["cleared_nodes"] = cleared

	var seen: Dictionary = {}
	var raw_seen: Dictionary = merged["seen_dialogues"]
	for dialogue_id in raw_seen:
		if typeof(raw_seen[dialogue_id]) == TYPE_BOOL and raw_seen[dialogue_id]:
			seen[String(dialogue_id)] = true
	merged["seen_dialogues"] = seen

	for key in ["crystals", "wins", "losses", "tower_best", "tower_floor",
			"battle_speed", "music_volume", "sfx_volume"]:
		merged[key] = maxi(0, int(merged[key]))
	merged["tower_floor"] = maxi(1, int(merged["tower_floor"]))
	merged["battle_speed"] = clampi(int(merged["battle_speed"]), 1, 2)
	merged["music_volume"] = clampi(int(merged["music_volume"]), 0, 100)
	merged["sfx_volume"] = clampi(int(merged["sfx_volume"]), 0, 100)

	# Pity may be incomplete or out of range in older/corrupted saves.
	var pity: Dictionary = SummonCore.default_pity_state()
	var raw_pity: Dictionary = merged["pity"]
	for key in pity.keys():
		var count: Variant = raw_pity.get(key, 0)
		if typeof(count) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(count)):
			if key == "total_summons":
				pity[key] = clampi(int(count), 0, 1000000000)
			else:
				var rarity: String = String(key).trim_prefix("pity_")
				pity[key] = clampi(int(count), 0,
					int(GameData.PITY_LIMITS.get(rarity, 1)) - 1)
	merged["pity"] = pity
	# v0.3 -> v0.4: o toggle unico "reduce_fx" vira tres opcoes separadas,
	# herdando o valor antigo quando as novas ainda nao existem no save.
	if bool(raw.get("reduce_fx", false)):
		for key in ["reduce_shake", "reduce_flash", "reduce_particles"]:
			if not raw.has(key):
				merged[key] = true
	# Quem ja jogou (vitoria/derrota no save antigo) nao precisa de tutorial.
	if not raw.has("tutorial_done") and (int(merged.get("wins", 0)) > 0
			or int(merged.get("losses", 0)) > 0):
		merged["tutorial_done"] = true
	data = merged
	return true


static func _is_summonable_hero(hero_id: String) -> bool:
	if not GameData.HEROES.has(hero_id):
		return false
	var hero: Dictionary = GameData.HEROES[hero_id]
	return bool(hero.get("summonable", false))


static func _normalize_hero_ids(value: Array, summonable_only: bool) -> Array:
	var result: Array = []
	for raw_id in value:
		if typeof(raw_id) != TYPE_STRING:
			continue
		var hero_id: String = String(raw_id)
		if not GameData.HEROES.has(hero_id):
			continue
		if summonable_only and not _is_summonable_hero(hero_id):
			continue
		if not result.has(hero_id):
			result.append(hero_id)
	return result


func save_to_file(path: String = SAVE_PATH) -> bool:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_dict()))
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	return write_error == OK


func load_from_file(path: String = SAVE_PATH) -> bool:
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
