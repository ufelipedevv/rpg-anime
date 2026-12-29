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
	# v0.3 -> v0.4: o toggle unico "reduce_fx" vira tres opcoes separadas,
	# herdando o valor antigo quando as novas ainda nao existem no save.
	if bool(raw.get("reduce_fx", false)):
		for key in ["reduce_shake", "reduce_flash", "reduce_particles"]:
			if not raw.has(key):
				merged[key] = true
	# Torre Infinita (v1.6): save antigo nao tem tower_milestones e ganha
	# {} (marcos ja passados viram retroativo via
	# GameData.tower_unclaimed_milestones, pagos uma vez so). Normaliza
	# chaves para string e andares para inteiros sãos, sem apagar nada.
	var milestones: Dictionary = {}
	var raw_milestones: Variant = merged.get("tower_milestones", {})
	if typeof(raw_milestones) == TYPE_DICTIONARY:
		for key in raw_milestones.keys():
			if bool(raw_milestones[key]):
				milestones[str(int(String(key)))] = true
	merged["tower_milestones"] = milestones
	# Audio v1.6: volumes antigos 0-100 viram 0..1; mudo preservado.
	for key in ["music_volume", "sfx_volume"]:
		var vol: float = float(merged.get(key, 0.7))
		if vol > 1.0:
			vol /= 100.0
		merged[key] = clampf(vol, 0.0, 1.0)
	# Padronizacao v1.7: personagem removido do elenco (Hana, generica)
	# sai do save sem quebrar nada; quem tinha ela ganha 30 cristais de
	# compensacao (3 invocacoes). IDs desconhecidos em geral sao limpos.
	var roster_limpo: Array = []
	for hero_id in merged.get("roster", []):
		if GameData.HEROES.has(String(hero_id)):
			roster_limpo.append(String(hero_id))
		elif String(hero_id) == "hero_hana":
			merged["crystals"] = int(merged.get("crystals", 0)) + 30
	merged["roster"] = roster_limpo
	var team_limpo: Array = []
	for hero_id in merged.get("team", []):
		if roster_limpo.has(String(hero_id)):
			team_limpo.append(String(hero_id))
	merged["team"] = team_limpo
	for campo in ["fragments", "hero_xp"]:
		var limpo: Dictionary = {}
		var bruto: Variant = merged.get(campo, {})
		if typeof(bruto) == TYPE_DICTIONARY:
			for hero_id in bruto.keys():
				if GameData.HEROES.has(String(hero_id)):
					limpo[String(hero_id)] = bruto[hero_id]
		merged[campo] = limpo
	merged["muted"] = bool(merged.get("muted", false))
	merged["tower_best"] = maxi(0, int(merged.get("tower_best", 0)))
	merged["tower_floor"] = maxi(1, int(merged.get("tower_floor", 1)))
	# Quem ja jogou (vitoria/derrota no save antigo) nao precisa de tutorial.
	if not raw.has("tutorial_done") and (int(merged.get("wins", 0)) > 0
			or int(merged.get("losses", 0)) > 0):
		merged["tutorial_done"] = true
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
