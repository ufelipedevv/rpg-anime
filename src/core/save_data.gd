extends RefCounted
## Save versionado e serializável (JSON). Pronto para, no futuro, o mesmo
## formato ir para servidor sem mudar IDs nem campos.
## Versão atual: 2 (v0.3: capitulos, Torre, velocidade de batalha). Migracao: versão antiga ganha campos novos com padrao;
## versão mais nova que a conhecida e recusada (nao apaga progresso).

const GameData = preload("res://src/data/game_data.gd")
const SummonCore = preload("res://src/core/summon_core.gd")

const CURRENT_VERSION: int = 2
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
	}


func to_dict() -> Dictionary:
	return data.duplicate(true)


func from_dict(raw: Dictionary) -> bool:
	var version: int = int(raw.get("version", 0))
	if version > CURRENT_VERSION:
		return false
	var merged: Dictionary = default_data()
	for key in merged.keys():
		if raw.has(key):
			merged[key] = raw[key]
	merged["version"] = CURRENT_VERSION
	# Pity pode vir incompleto de save antigo: completa com padrao.
	var pity: Dictionary = SummonCore.default_pity_state()
	var raw_pity: Dictionary = merged.get("pity", {})
	for key in pity.keys():
		pity[key] = int(raw_pity.get(key, 0))
	merged["pity"] = pity
	data = merged
	return true


func save_to_file(path: String = SAVE_PATH) -> bool:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_dict()))
	file.close()
	return true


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
