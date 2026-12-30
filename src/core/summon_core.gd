extends RefCounted
## Nucleo de invocação (sorteio ponderado + pity), separado da tela.
## Chances exibidas ao jogador sao as mesmas daqui (GameData.RARITIES).
## Estado de pity e Dictionary serializável, pronto para save/servidor.

const GameData = preload("res://src/data/game_data.gd")

var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func setup(summon_seed: int) -> void:
	rng.seed = summon_seed


static func default_pity_state() -> Dictionary:
	return {"pity_raro": 0, "pity_mitico": 0, "pity_lendario": 0,
		"pity_novo": 0, "total_summons": 0}


## Quantas invocações faltam, no pior caso, para a garantia da classe.
## "novo" = garantia de heroi faltante (pity de colecao, 135 invocaveis).
static func pity_remaining(state: Dictionary, rarity: String) -> int:
	var key: String = "pity_" + rarity
	var limit: int = GameData.PITY_NOVO_LIMIT if rarity == "novo" \
		else int(GameData.PITY_LIMITS.get(rarity, 0))
	return maxi(1, limit - int(state.get(key, 0)))


func _roll_rarity(min_rarity: String) -> String:
	var min_index: int = GameData.rarity_index(min_rarity)
	var total: float = 0.0
	for rarity in GameData.RARITY_ORDER:
		if GameData.rarity_index(String(rarity)) >= min_index:
			total += float(GameData.RARITIES[rarity]["chance"])
	var roll: float = rng.randf() * total
	var acc: float = 0.0
	for rarity in GameData.RARITY_ORDER:
		if GameData.rarity_index(String(rarity)) >= min_index:
			acc += float(GameData.RARITIES[rarity]["chance"])
			if roll < acc:
				return String(rarity)
	return String(GameData.RARITY_ORDER[GameData.RARITY_ORDER.size() - 1])


## Uma invocação. Nao muta o estado recebido; devolve o novo estado.
## roster (opcional): ids ja no elenco -- habilita o pity de colecao
## (heroi novo garantido em no maximo PITY_NOVO_LIMIT invocacoes sem
## novo; sem roster, so o pity de raridade, como antes).
## Retorna {hero_id, rarity,
##   pity_triggered: ""|"raro"|"mitico"|"lendario"|"novo", state}
func summon(state: Dictionary, roster: Array = []) -> Dictionary:
	var new_state: Dictionary = default_pity_state()
	for key in new_state.keys():
		new_state[key] = int(state.get(key, 0))
	var owned: Dictionary = {}
	for hero_id in roster:
		owned[String(hero_id)] = true
	var missing_by_rarity: Dictionary = {}
	if not roster.is_empty():
		for rarity in GameData.RARITY_ORDER:
			var missing: Array = []
			for hero_id in GameData.summon_pool(String(rarity)):
				if not owned.has(String(hero_id)):
					missing.append(String(hero_id))
			if not missing.is_empty():
				missing_by_rarity[String(rarity)] = missing

	# Garantia na invocação de numero limite (10/30/80 no pior caso).
	var forced_min: String = "comum"
	var pity_triggered: String = ""
	if int(new_state["pity_lendario"]) >= int(GameData.PITY_LIMITS["lendario"]) - 1:
		forced_min = "lendario"
		pity_triggered = "lendario"
	elif int(new_state["pity_mitico"]) >= int(GameData.PITY_LIMITS["mitico"]) - 1:
		forced_min = "mitico"
		pity_triggered = "mitico"
	elif int(new_state["pity_raro"]) >= int(GameData.PITY_LIMITS["raro"]) - 1:
		forced_min = "raro"
		pity_triggered = "raro"

	var rarity: String = ""
	var hero_id: String = ""
	# Pity de colecao tem precedencia sobre o de raridade quando os
	# dois vencem juntos: o faltante sorteado entre as raridades com
	# faltante (ponderado pelas chances base, respeitando o piso do
	# pity de raridade se houver classe >= piso com faltante).
	if not missing_by_rarity.is_empty() \
			and int(new_state["pity_novo"]) >= GameData.PITY_NOVO_LIMIT - 1:
		var candidates: Array = []
		for r in missing_by_rarity.keys():
			if GameData.rarity_index(String(r)) >= GameData.rarity_index(forced_min):
				candidates.append(String(r))
		if candidates.is_empty():
			candidates = missing_by_rarity.keys()
		var total: float = 0.0
		for r in candidates:
			total += float(GameData.RARITIES[r]["chance"])
		var roll: float = rng.randf() * total
		var acc: float = 0.0
		rarity = String(candidates[candidates.size() - 1])
		for r in candidates:
			acc += float(GameData.RARITIES[r]["chance"])
			if roll < acc:
				rarity = String(r)
				break
		var missing: Array = missing_by_rarity[rarity]
		hero_id = String(missing[rng.randi_range(0, missing.size() - 1)])
		pity_triggered = "novo"
	else:
		rarity = _roll_rarity(forced_min)
		var pool: Array = GameData.summon_pool(rarity)
		hero_id = String(pool[rng.randi_range(0, pool.size() - 1)])

	var idx: int = GameData.rarity_index(rarity)
	new_state["pity_raro"] = 0 if idx >= GameData.rarity_index("raro") else int(new_state["pity_raro"]) + 1
	new_state["pity_mitico"] = 0 if idx >= GameData.rarity_index("mitico") else int(new_state["pity_mitico"]) + 1
	new_state["pity_lendario"] = 0 if idx >= GameData.rarity_index("lendario") else int(new_state["pity_lendario"]) + 1
	if roster.is_empty() or missing_by_rarity.is_empty():
		# Sem elenco conhecido (testes de distribuicao) ou colecao
		# completa: contador nao anda (nada a garantir).
		new_state["pity_novo"] = 0 if not roster.is_empty() \
			else int(new_state["pity_novo"])
	else:
		new_state["pity_novo"] = 0 if not owned.has(hero_id) \
			else int(new_state["pity_novo"]) + 1
	new_state["total_summons"] = int(new_state["total_summons"]) + 1

	return {
		"hero_id": hero_id,
		"rarity": rarity,
		"pity_triggered": pity_triggered,
		"state": new_state,
	}
