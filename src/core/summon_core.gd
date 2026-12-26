extends RefCounted
## Nucleo de invocação (sorteio ponderado + pity), separado da tela.
## Chances exibidas ao jogador sao as mesmas daqui (GameData.RARITIES).
## Estado de pity e Dictionary serializável, pronto para save/servidor.

const GameData = preload("res://src/data/game_data.gd")

var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func setup(summon_seed: int) -> void:
	rng.seed = summon_seed


static func default_pity_state() -> Dictionary:
	return {"pity_raro": 0, "pity_mitico": 0, "pity_lendario": 0, "total_summons": 0}


## Quantas invocações faltam, no pior caso, para a garantia da classe.
static func pity_remaining(state: Dictionary, rarity: String) -> int:
	var key: String = "pity_" + rarity
	var limit: int = int(GameData.PITY_LIMITS.get(rarity, 0))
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
## Retorna {hero_id, rarity, pity_triggered: ""|"raro"|"mitico"|"lendario", state}
func summon(state: Dictionary) -> Dictionary:
	var new_state: Dictionary = default_pity_state()
	for key in new_state.keys():
		new_state[key] = int(state.get(key, 0))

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

	var rarity: String = _roll_rarity(forced_min)
	var pool: Array = GameData.summon_pool(rarity)
	var hero_id: String = String(pool[rng.randi_range(0, pool.size() - 1)])

	var idx: int = GameData.rarity_index(rarity)
	new_state["pity_raro"] = 0 if idx >= GameData.rarity_index("raro") else int(new_state["pity_raro"]) + 1
	new_state["pity_mitico"] = 0 if idx >= GameData.rarity_index("mitico") else int(new_state["pity_mitico"]) + 1
	new_state["pity_lendario"] = 0 if idx >= GameData.rarity_index("lendario") else int(new_state["pity_lendario"]) + 1
	new_state["total_summons"] = int(new_state["total_summons"]) + 1

	return {
		"hero_id": hero_id,
		"rarity": rarity,
		"pity_triggered": pity_triggered,
		"state": new_state,
	}
