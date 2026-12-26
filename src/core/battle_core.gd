extends RefCounted
## Nucleo de batalha 3x3 por turnos. REGRA SEPARADA DA TELA:
## não conhece Node, cena nem UI; recebe IDs + seed e devolve eventos.
## Testavel headless e, no futuro, validavel por servidor (online/raid)
## sem reescrever a regra: o estado inteiro e serializável (to_dict/from_dict).

const GameData = preload("res://src/data/game_data.gd")

const CRIT_CHANCE: float = 0.05
const CRIT_MULTIPLIER: float = 1.5
const VARIANCE_MIN: float = 0.9
const VARIANCE_MAX: float = 1.1
const DEFEND_DAMAGE_FACTOR: float = 0.5
const STARTING_ENERGY: int = 25
const MAX_ENERGY: int = 100

var combatants: Array = [] # Array de Dictionary (serializável)
var queue: Array = [] # uids que ainda agem nesta rodada, em ordem
var current_uid: String = ""
var round_number: int = 1
var winner: String = "" # "" | "player" | "enemy"
var action_count: int = 0
var seed_value: int = 0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var items: Dictionary = {} # item_id -> estoque restante (limitado por batalha)
var enemy_mult: float = 1.0


## Formula pura (testavel com numero exato):
## dano = atk * power * 100 / (100 + defesa), variancia, crítico, defesa ativa.
static func calculate_damage(atk: int, power: float, defense: int, variance: float, is_crit: bool, is_defending: bool) -> int:
	var raw: float = float(atk) * power * 100.0 / (100.0 + float(defense))
	raw *= variance
	if is_crit:
		raw *= CRIT_MULTIPLIER
	if is_defending:
		raw *= DEFEND_DAMAGE_FACTOR
	return maxi(1, int(round(raw)))


## options (v0.3): {"enemy_mult": float, "player_stars": {hero_id: estrelas}}
func setup(player_hero_ids: Array, enemy_hero_ids: Array, battle_seed: int,
		options: Dictionary = {}) -> void:
	seed_value = battle_seed
	rng.seed = battle_seed
	combatants.clear()
	winner = ""
	action_count = 0
	round_number = 1
	enemy_mult = float(options.get("enemy_mult", 1.0))
	var player_stars: Dictionary = options.get("player_stars", {})
	items.clear()
	for item_id in GameData.ITEM_ORDER:
		items[String(item_id)] = int(GameData.ITEMS[item_id]["stock"])
	for i in player_hero_ids.size():
		var hero_id: String = String(player_hero_ids[i])
		combatants.append(_make_combatant("player", i, hero_id,
			GameData.star_multiplier(int(player_stars.get(hero_id, 0)))))
	for i in enemy_hero_ids.size():
		combatants.append(_make_combatant("enemy", i, String(enemy_hero_ids[i]),
			enemy_mult))
	queue = _sorted_alive_uids()
	_advance_to_next()


func _make_combatant(team: String, slot: int, hero_id: String,
		stat_mult: float = 1.0) -> Dictionary:
	var hero: Dictionary = GameData.get_hero(hero_id)
	# Balanceamento v0.3 (tabela automatica): inimigo com +35% HP e -30% ATK
	# para a batalha durar 2-4 min sem apagar a equipe.
	var hp_factor: float = stat_mult * (1.35 if team == "enemy" else 1.0)
	var hp: int = int(round(float(hero.get("hp", 100)) * hp_factor))
	return {
		"uid": "%s_%d:%s" % [team, slot, hero_id],
		"hero_id": hero_id,
		"name": String(hero.get("name", hero_id)),
		"team": team,
		"slot": slot,
		"hp": hp,
		"max_hp": hp,
		"atk": int(round(float(hero.get("atk", 10)) * (1.0 + (stat_mult - 1.0) * 0.55)
			* (0.70 if team == "enemy" else 1.0))),
		"def": int(hero.get("def", 0)),
		"speed": int(hero.get("speed", 50)),
		"energy": STARTING_ENERGY,
		"defending": false,
		"alive": true,
		"boss": bool(hero.get("boss", false)),
		"scale": float(hero.get("scale", 1.0)),
		"phase2": false,
	}


func get_combatant(uid: String) -> Dictionary:
	for c in combatants:
		if String(c["uid"]) == uid:
			return c
	return {}


func current() -> Dictionary:
	return get_combatant(current_uid)


func is_finished() -> bool:
	return winner != ""


func _sorted_alive_uids() -> Array:
	var alive: Array = []
	for c in combatants:
		if bool(c["alive"]):
			alive.append(c)
	alive.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["speed"]) != int(b["speed"]):
			return int(a["speed"]) > int(b["speed"])
		if String(a["team"]) != String(b["team"]):
			return String(a["team"]) == "player"
		return int(a["slot"]) < int(b["slot"]))
	var uids: Array = []
	for c in alive:
		uids.append(String(c["uid"]))
	return uids


## Fila de turnos visivel: atual + próximos, atravessando rodadas.
func peek_queue(count: int) -> Array:
	var result: Array = []
	if current_uid != "" and not get_combatant(current_uid).is_empty() and bool(get_combatant(current_uid)["alive"]):
		result.append(current_uid)
	for uid in queue:
		if result.size() >= count:
			return result
		var c: Dictionary = get_combatant(String(uid))
		if not c.is_empty() and bool(c["alive"]):
			result.append(String(uid))
	var guard: int = 0
	while result.size() < count and guard < 10:
		guard += 1
		var round_uids: Array = _sorted_alive_uids()
		if round_uids.is_empty():
			break
		for uid in round_uids:
			if result.size() >= count:
				break
			result.append(String(uid))
	return result


func _advance_to_next() -> void:
	current_uid = ""
	while current_uid == "":
		if queue.is_empty():
			if _sorted_alive_uids().is_empty():
				return
			round_number += 1
			queue = _sorted_alive_uids()
		var uid: String = String(queue.pop_front())
		var c: Dictionary = get_combatant(uid)
		if not c.is_empty() and bool(c["alive"]):
			current_uid = uid
			# Defender dura ate o comeco do próximo turno do proprio herói.
			c["defending"] = false


func _check_winner() -> void:
	var player_alive: bool = false
	var enemy_alive: bool = false
	for c in combatants:
		if bool(c["alive"]):
			if String(c["team"]) == "player":
				player_alive = true
			else:
				enemy_alive = true
	if not enemy_alive and player_alive:
		winner = "player"
	elif not player_alive and enemy_alive:
		winner = "enemy"
	elif not player_alive and not enemy_alive:
		winner = "enemy" # empate conta como derrota (nao deve acontecer: sem dano em area aliado)


func can_use(actor_uid: String, kind: String) -> Dictionary:
	if is_finished():
		return {"ok": false, "error": "batalha_encerrada"}
	var actor: Dictionary = get_combatant(actor_uid)
	if actor.is_empty() or not bool(actor["alive"]):
		return {"ok": false, "error": "ator_invalido"}
	if actor_uid != current_uid:
		return {"ok": false, "error": "nao_e_o_turno"}
	var ability: Dictionary = GameData.ability_for_kind(String(actor["hero_id"]), kind)
	if ability.is_empty():
		return {"ok": false, "error": "habilidade_invalida"}
	if int(actor["energy"]) < int(ability["energy_cost"]):
		return {"ok": false, "error": "energia_insuficiente"}
	return {"ok": true, "error": ""}


## Aplica uma acao. kind: basic/special/ultimate/defend.
## Retorna {ok, error, events:[...], winner}. Eventos sao dados puros para a
## tela desenhar (numero de dano, flash etc. so depois de aprovacao de VFX).
func apply_action(actor_uid: String, kind: String, target_uid: String = "") -> Dictionary:
	var check: Dictionary = can_use(actor_uid, kind)
	if not bool(check["ok"]):
		return {"ok": false, "error": String(check["error"]), "events": [], "winner": winner}
	var actor: Dictionary = get_combatant(actor_uid)
	var hero_id: String = String(actor["hero_id"])
	var ability: Dictionary = GameData.ability_for_kind(hero_id, kind)
	var events: Array = []
	actor["energy"] = clampi(int(actor["energy"]) - int(ability["energy_cost"]) + int(ability["energy_gain"]), 0, MAX_ENERGY)
	action_count += 1

	if kind == "defend":
		actor["defending"] = true
		events.append({
			"type": "defend", "actor_uid": actor_uid, "actor_name": String(actor["name"]),
			"technique": GameData.technique_name(hero_id, kind),
		})
	else:
		var targets: Array = _resolve_targets(actor, ability, target_uid)
		if targets.is_empty():
			return {"ok": false, "error": "sem_alvo", "events": [], "winner": winner}
		for target in targets:
			var variance: float = rng.randf_range(VARIANCE_MIN, VARIANCE_MAX)
			var is_crit: bool = rng.randf() < CRIT_CHANCE
			var amount: int = calculate_damage(
				int(actor["atk"]), float(ability["power"]), int(target["def"]),
				variance, is_crit, bool(target["defending"]))
			target["hp"] = maxi(0, int(target["hp"]) - amount)
			if int(target["hp"]) <= 0:
				target["alive"] = false
			events.append({
				"type": "damage", "actor_uid": actor_uid, "actor_name": String(actor["name"]),
				"target_uid": String(target["uid"]), "target_name": String(target["name"]),
				"amount": amount, "crit": is_crit, "kind": kind,
				"technique": GameData.technique_name(hero_id, kind),
				"target_hp": int(target["hp"]), "target_max_hp": int(target["max_hp"]),
			})
			if not bool(target["alive"]):
				events.append({
					"type": "defeated", "target_uid": String(target["uid"]),
					"target_name": String(target["name"]),
				})
			elif bool(target.get("boss", false)) and not bool(target.get("phase2", false)) \
					and int(target["hp"]) * 2 <= int(target["max_hp"]):
				# Chefao muda na metade da vida (meta do plano): +25% ATK, aura nova.
				target["phase2"] = true
				target["atk"] = int(round(float(target["atk"]) * 1.25))
				target["energy"] = clampi(int(target["energy"]) + 40, 0, MAX_ENERGY)
				events.append({
					"type": "boss_phase", "target_uid": String(target["uid"]),
					"target_name": String(target["name"]),
				})

	_check_winner()
	if not is_finished():
		_advance_to_next()
	else:
		current_uid = ""
	return {"ok": true, "error": "", "events": events, "winner": winner}


func _resolve_targets(actor: Dictionary, ability: Dictionary, target_uid: String) -> Array:
	var opponents: Array = []
	for c in combatants:
		if bool(c["alive"]) and String(c["team"]) != String(actor["team"]):
			opponents.append(c)
	if String(ability["target"]) == "all_enemies":
		return opponents
	var chosen: Dictionary = get_combatant(target_uid)
	if not chosen.is_empty() and bool(chosen["alive"]) and String(chosen["team"]) != String(actor["team"]):
		return [chosen]
	if opponents.is_empty():
		return []
	return [opponents[0]]


## Itens de batalha (v0.3): estoque limitado, usar gasta o turno.
## Alvo automatico inteligente: cura = aliado vivo mais ferido;
## energia = quem usa; revive = primeiro aliado caido.
func can_use_item(actor_uid: String, item_id: String) -> Dictionary:
	if is_finished():
		return {"ok": false, "error": "batalha_encerrada"}
	var actor: Dictionary = get_combatant(actor_uid)
	if actor.is_empty() or not bool(actor["alive"]) or actor_uid != current_uid:
		return {"ok": false, "error": "nao_e_o_turno"}
	if not GameData.ITEMS.has(item_id) or int(items.get(item_id, 0)) <= 0:
		return {"ok": false, "error": "sem_item"}
	if item_id == "item_revive" and _first_fallen_ally(actor).is_empty():
		return {"ok": false, "error": "ninguem_caido"}
	if item_id == "item_cura" and _most_hurt_ally(actor).is_empty():
		return {"ok": false, "error": "ninguem_ferido"}
	return {"ok": true, "error": ""}


func _most_hurt_ally(actor: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var best_frac: float = 1.0
	for c in combatants:
		if String(c["team"]) == String(actor["team"]) and bool(c["alive"]):
			var frac: float = float(c["hp"]) / float(maxi(1, int(c["max_hp"])))
			if frac < best_frac:
				best_frac = frac
				best = c
	return best if best_frac < 0.999 else {}


func _first_fallen_ally(actor: Dictionary) -> Dictionary:
	for c in combatants:
		if String(c["team"]) == String(actor["team"]) and not bool(c["alive"]):
			return c
	return {}


func apply_item(actor_uid: String, item_id: String) -> Dictionary:
	var check: Dictionary = can_use_item(actor_uid, item_id)
	if not bool(check["ok"]):
		return {"ok": false, "error": String(check["error"]), "events": [], "winner": winner}
	var actor: Dictionary = get_combatant(actor_uid)
	var item: Dictionary = GameData.ITEMS[item_id]
	items[item_id] = int(items[item_id]) - 1
	action_count += 1
	var events: Array = []
	var target: Dictionary = actor
	match item_id:
		"item_cura":
			target = _most_hurt_ally(actor)
			var healed: int = mini(int(item["heal"]), int(target["max_hp"]) - int(target["hp"]))
			target["hp"] = int(target["hp"]) + healed
			events.append({"type": "heal", "actor_uid": actor_uid,
				"actor_name": String(actor["name"]), "target_uid": String(target["uid"]),
				"target_name": String(target["name"]), "amount": healed,
				"technique": String(item["name"])})
		"item_energia":
			actor["energy"] = clampi(int(actor["energy"]) + int(item["energy"]), 0, MAX_ENERGY)
			events.append({"type": "energy", "actor_uid": actor_uid,
				"actor_name": String(actor["name"]), "target_uid": actor_uid,
				"target_name": String(actor["name"]), "amount": int(item["energy"]),
				"technique": String(item["name"])})
		"item_revive":
			target = _first_fallen_ally(actor)
			target["alive"] = true
			target["hp"] = maxi(1, int(round(float(target["max_hp"]) *
				float(item["revive_hp_percent"]) / 100.0)))
			target["energy"] = STARTING_ENERGY
			events.append({"type": "revive", "actor_uid": actor_uid,
				"actor_name": String(actor["name"]), "target_uid": String(target["uid"]),
				"target_name": String(target["name"]), "amount": int(target["hp"]),
				"technique": String(item["name"])})
	_check_winner()
	if not is_finished():
		_advance_to_next()
	else:
		current_uid = ""
	return {"ok": true, "error": "", "events": events, "winner": winner}


## IA simples (inimigo comum): ultimate se cheio, especial as vezes, senao
## básico no alvo vivo mais fraco. Erra como jogador medio: 30% mira aleatorio.
func choose_ai_action(actor_uid: String) -> Dictionary:
	var actor: Dictionary = get_combatant(actor_uid)
	if actor.is_empty():
		return {"kind": "basic", "target_uid": ""}
	var kind: String = "basic"
	var energy: int = int(actor["energy"])
	if energy >= MAX_ENERGY:
		kind = "ultimate"
	elif energy >= 35 and rng.randf() < 0.40:
		kind = "special"
	var opponents: Array = []
	for c in combatants:
		if bool(c["alive"]) and String(c["team"]) != String(actor["team"]):
			opponents.append(c)
	if opponents.is_empty():
		return {"kind": kind, "target_uid": ""}
	var target: Dictionary = opponents[0]
	if rng.randf() < 0.3:
		target = opponents[rng.randi_range(0, opponents.size() - 1)]
	else:
		for c in opponents:
			if int(c["hp"]) < int(target["hp"]):
				target = c
	return {"kind": kind, "target_uid": String(target["uid"])}


# ------------------------------------------------------------- serialização
func to_dict() -> Dictionary:
	return {
		"version": 2,
		"items": items.duplicate(),
		"enemy_mult": enemy_mult,
		"seed": seed_value,
		"rng_state": str(rng.state), # string: int64 não cabe exato em JSON number
		"combatants": combatants.duplicate(true),
		"queue": queue.duplicate(),
		"current_uid": current_uid,
		"round_number": round_number,
		"winner": winner,
		"action_count": action_count,
	}


func from_dict(data: Dictionary) -> bool:
	if int(data.get("version", 0)) < 1 or int(data.get("version", 0)) > 2:
		return false
	items = (data.get("items", {}) as Dictionary).duplicate()
	enemy_mult = float(data.get("enemy_mult", 1.0))
	seed_value = int(data.get("seed", 0))
	rng.seed = seed_value
	rng.state = int(String(data.get("rng_state", "0")))
	combatants = (data.get("combatants", []) as Array).duplicate(true)
	queue = (data.get("queue", []) as Array).duplicate()
	current_uid = String(data.get("current_uid", ""))
	round_number = int(data.get("round_number", 1))
	winner = String(data.get("winner", ""))
	action_count = int(data.get("action_count", 0))
	return true
