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
# Combo (v1.2): cada golpe que acerta soma para o time do atacante
# (basico 1, especial 2, ultimate 3 por alvo; teto por acao), bonus de
# dano por stack com teto, marcos devolvem energia e apanhar quebra o
# combo do time atingido. Deterministico e serializavel (online futuro).
const COMBO_MAX_PER_ACTION: int = 6
const ADVANTAGE_ENERGY: int = 6 # v1.3 (licao Persona): fraqueza gera vantagem
const DUO_ALLY_ENERGY: int = 80 # v1.3 (licao Chrono Trigger): tecnica em dupla
const DUO_COST: int = 25
const DUO_POWER: float = 0.35
const COMBO_BONUS_PER_STACK: float = 0.02
const COMBO_BONUS_CAP: float = 0.30
const COMBO_ENEMY_BONUS_PER_STACK: float = 0.01
const COMBO_ENEMY_BONUS_CAP: float = 0.15
const COMBO_MILESTONES: Array = [10, 20, 30]
const COMBO_MILESTONE_ENERGY: int = 10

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
var enemy_mults: Array = [] # mult individual por slot inimigo (elite da Torre)
var combo_player: int = 0
var combo_enemy: int = 0
var combo_best_player: int = 0
var combo_best_enemy: int = 0


## Formula pura (testavel com numero exato):
## dano = atk * power * 100 / (100 + defesa), variancia, crítico, defesa
## ativa e vantagem elemental (0,5 / 1 / 2, v0.4).
static func calculate_damage(atk: int, power: float, defense: int, variance: float,
		is_crit: bool, is_defending: bool, element_mult: float = 1.0,
		combo_mult: float = 1.0) -> int:
	var raw: float = float(atk) * power * 100.0 / (100.0 + float(defense))
	raw *= variance * element_mult * combo_mult
	if is_crit:
		raw *= CRIT_MULTIPLIER
	if is_defending:
		raw *= DEFEND_DAMAGE_FACTOR
	return maxi(1, int(round(raw)))


func combo_of(team: String) -> int:
	return combo_player if team == "player" else combo_enemy


func combo_bonus(team: String) -> float:
	if team == "player":
		return minf(COMBO_BONUS_CAP, float(combo_player) * COMBO_BONUS_PER_STACK)
	return minf(COMBO_ENEMY_BONUS_CAP,
		float(combo_enemy) * COMBO_ENEMY_BONUS_PER_STACK)


func _set_combo(team: String, value: int) -> void:
	if team == "player":
		combo_player = value
		combo_best_player = maxi(combo_best_player, value)
	else:
		combo_enemy = value
		combo_best_enemy = maxi(combo_best_enemy, value)


## options: {"enemy_mult": float, "player_stars": {hero_id: estrelas},
##           "player_levels": {hero_id: nivel}, "enemy_level": int,
##           "enemy_mults": [float por slot inimigo] (Torre Infinita:
##           elite/chefão de marco mais forte que o andar; sem a opção,
##           todos usam enemy_mult, como sempre),
##           "enemy_elites": [bool por slot] (marca p/ UI destacar),
##           "item_bonus": {item_id: estoque extra nesta batalha}}
func setup(player_hero_ids: Array, enemy_hero_ids: Array, battle_seed: int,
		options: Dictionary = {}) -> void:
	seed_value = battle_seed
	rng.seed = battle_seed
	combatants.clear()
	winner = ""
	action_count = 0
	combo_player = 0
	combo_enemy = 0
	combo_best_player = 0
	combo_best_enemy = 0
	round_number = 1
	enemy_mult = float(options.get("enemy_mult", 1.0))
	enemy_mults = (options.get("enemy_mults", []) as Array).duplicate()
	var enemy_elites: Array = options.get("enemy_elites", [])
	var player_stars: Dictionary = options.get("player_stars", {})
	var player_levels: Dictionary = options.get("player_levels", {})
	var enemy_level: int = int(options.get("enemy_level", 1))
	items.clear()
	for item_id in GameData.ITEM_ORDER:
		items[String(item_id)] = int(GameData.ITEMS[item_id]["stock"])
	var item_bonus: Dictionary = options.get("item_bonus", {})
	for item_id in item_bonus.keys():
		if items.has(String(item_id)):
			items[String(item_id)] = int(items[String(item_id)]) \
				+ maxi(0, int(item_bonus[item_id]))
	for i in player_hero_ids.size():
		var hero_id: String = String(player_hero_ids[i])
		combatants.append(_make_combatant("player", i, hero_id,
			GameData.star_multiplier(int(player_stars.get(hero_id, 0))),
			int(player_levels.get(hero_id, 1))))
	for i in enemy_hero_ids.size():
		var slot_mult: float = enemy_mult
		if i < enemy_mults.size():
			slot_mult = float(enemy_mults[i])
		var enemy: Dictionary = _make_combatant("enemy", i,
			String(enemy_hero_ids[i]), slot_mult, enemy_level)
		enemy["elite"] = i < enemy_elites.size() and bool(enemy_elites[i])
		combatants.append(enemy)
	queue = _sorted_alive_uids()
	_advance_to_next()


func _make_combatant(team: String, slot: int, hero_id: String,
		stat_mult: float = 1.0, level: int = 1) -> Dictionary:
	var hero: Dictionary = GameData.get_hero(hero_id)
	var lvl: int = clampi(level, 1, GameData.MAX_LEVEL)
	var level_mult: float = GameData.level_multiplier(lvl)
	# Balanceamento v0.3 (tabela automatica): inimigo com +35% HP e -30% ATK
	# para a batalha durar 2-4 min sem apagar a equipe. Nivel (v0.4) escala
	# HP/ATK dos dois lados pela mesma curva.
	var hp_factor: float = stat_mult * level_mult * (1.35 if team == "enemy" else 1.0)
	var hp: int = int(round(float(hero.get("hp", 100)) * hp_factor))
	return {
		"uid": "%s_%d:%s" % [team, slot, hero_id],
		"hero_id": hero_id,
		"name": String(hero.get("name", hero_id)),
		"team": team,
		"slot": slot,
		"level": lvl,
		"element": String(hero.get("element", "terra")),
		"status_signature": String(hero.get("status", "veneno")),
		"statuses": {}, # status_id -> {"turns": int, "stacks": int, "shield_hp": int}
		"stun_immune": 0,
		"hp": hp,
		"max_hp": hp,
		"atk": int(round(float(hero.get("atk", 10))
			* (1.0 + (stat_mult * level_mult - 1.0) * 0.55)
			* (0.70 if team == "enemy" else 1.0))),
		"def": int(hero.get("def", 0)),
		"speed": int(hero.get("speed", 50)),
		"energy": STARTING_ENERGY,
		"defending": false,
		"alive": true,
		"boss": bool(hero.get("boss", false)),
		"elite": false, # Torre Infinita: mini-elite/chefão de marco
		"scale": float(hero.get("scale", 1.0)),
		"phase2": false,
	}


static func has_status(combatant: Dictionary, status_id: String) -> bool:
	var statuses: Dictionary = combatant.get("statuses", {})
	return statuses.has(status_id) and int(statuses[status_id].get("turns", 0)) > 0


static func shield_hp_of(combatant: Dictionary) -> int:
	var statuses: Dictionary = combatant.get("statuses", {})
	if not statuses.has("escudo"):
		return 0
	return int(statuses["escudo"].get("shield_hp", 0))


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


## Avanca ate o proximo combatente que pode agir, resolvendo o inicio do
## turno de cada um (v0.4): escudo expira, queimadura/veneno dao dano,
## atordoamento pula o turno. Devolve os eventos para a tela animar.
func _advance_to_next() -> Array:
	var events: Array = []
	current_uid = ""
	var guard: int = 0
	while current_uid == "" and guard < 200:
		guard += 1
		if queue.is_empty():
			if _sorted_alive_uids().is_empty():
				_check_winner()
				return events
			round_number += 1
			queue = _sorted_alive_uids()
		var uid: String = String(queue.pop_front())
		var c: Dictionary = get_combatant(uid)
		if c.is_empty() or not bool(c["alive"]):
			continue
		# Defender dura ate o comeco do próximo turno do proprio herói.
		c["defending"] = false
		if int(c.get("stun_immune", 0)) > 0:
			c["stun_immune"] = int(c["stun_immune"]) - 1
		_expire_shield(c, events)
		_tick_damage_over_time(c, events)
		if not bool(c["alive"]):
			_check_winner()
			if is_finished():
				return events
			continue
		if has_status(c, "atordoamento"):
			(c["statuses"] as Dictionary).erase("atordoamento")
			c["stun_immune"] = 2 # imunidade curta: sem trava infinita
			events.append({"type": "stunned", "target_uid": uid,
				"target_name": String(c["name"])})
			continue
		current_uid = uid
	return events


func _expire_shield(c: Dictionary, events: Array) -> void:
	if not has_status(c, "escudo"):
		return
	var entry: Dictionary = c["statuses"]["escudo"]
	entry["turns"] = int(entry["turns"]) - 1
	if int(entry["turns"]) <= 0 or int(entry.get("shield_hp", 0)) <= 0:
		(c["statuses"] as Dictionary).erase("escudo")
		events.append({"type": "status_expired", "status": "escudo",
			"target_uid": String(c["uid"]), "target_name": String(c["name"])})


## Queimadura/veneno: dano no inicio do turno da vitima (ignora escudo e
## defesa — e o contra-jogo do escudo). Pode derrubar.
func _tick_damage_over_time(c: Dictionary, events: Array) -> void:
	for status_id in ["queimadura", "veneno"]:
		if not bool(c["alive"]) or not has_status(c, status_id):
			continue
		var entry: Dictionary = c["statuses"][status_id]
		var def: Dictionary = GameData.STATUS_DEFS[status_id]
		var amount: int = maxi(1, int(round(float(c["max_hp"])
			* float(def["tick_percent"]) / 100.0 * float(int(entry.get("stacks", 1))))))
		c["hp"] = maxi(0, int(c["hp"]) - amount)
		entry["turns"] = int(entry["turns"]) - 1
		if int(entry["turns"]) <= 0:
			(c["statuses"] as Dictionary).erase(status_id)
		events.append({"type": "status_tick", "status": status_id,
			"target_uid": String(c["uid"]), "target_name": String(c["name"]),
			"amount": amount, "target_hp": int(c["hp"]),
			"target_max_hp": int(c["max_hp"])})
		if int(c["hp"]) <= 0:
			c["alive"] = false
			events.append({"type": "defeated", "target_uid": String(c["uid"]),
				"target_name": String(c["name"])})


## Aplica o status de assinatura do ator num alvo (ou escudo em si mesmo).
## Devolve evento ou {} se nao aplicou (chance/resistencia ja resolvidas).
func _apply_status(actor: Dictionary, target: Dictionary, kind: String,
		is_area: bool) -> Dictionary:
	var status_id: String = String(actor.get("status_signature", "veneno"))
	var def: Dictionary = GameData.STATUS_DEFS[status_id]
	if status_id == "escudo":
		var percent: float = 28.0 if kind == "ultimate" else GameData.SHIELD_PERCENT
		var shield_hp: int = int(round(float(actor["max_hp"]) * percent / 100.0))
		actor["statuses"]["escudo"] = {"turns": int(def["turns"]) + 1,
			"stacks": 1, "shield_hp": shield_hp}
		return {"type": "status_applied", "status": "escudo",
			"actor_uid": String(actor["uid"]), "actor_name": String(actor["name"]),
			"target_uid": String(actor["uid"]), "target_name": String(actor["name"]),
			"amount": shield_hp}
	var chance_key: String = kind + ("_area" if is_area else "")
	var chance: float = float(GameData.STATUS_CHANCE.get(chance_key, 0.0))
	if chance <= 0.0 or rng.randf() >= chance:
		return {}
	if status_id == "atordoamento":
		if int(target.get("stun_immune", 0)) > 0 or has_status(target, "atordoamento"):
			return {"type": "status_resisted", "status": status_id,
				"target_uid": String(target["uid"]),
				"target_name": String(target["name"])}
		if bool(target.get("boss", false)) and rng.randf() < GameData.BOSS_STUN_RESIST:
			return {"type": "status_resisted", "status": status_id,
				"target_uid": String(target["uid"]),
				"target_name": String(target["name"])}
	var statuses: Dictionary = target["statuses"]
	var entry: Dictionary = statuses.get(status_id, {"turns": 0, "stacks": 0})
	entry["turns"] = maxi(int(entry["turns"]), int(def["turns"]))
	entry["stacks"] = mini(int(def["max_stacks"]), int(entry["stacks"]) + 1)
	statuses[status_id] = entry
	target["statuses"] = statuses
	return {"type": "status_applied", "status": status_id,
		"actor_uid": String(actor["uid"]), "actor_name": String(actor["name"]),
		"target_uid": String(target["uid"]), "target_name": String(target["name"]),
		"amount": 0}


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
		var is_area: bool = String(ability["target"]) == "all_enemies"
		var actor_team: String = String(actor["team"])
		var foe_team: String = "enemy" if actor_team == "player" else "player"
		var hits_per_target: int = 1 if kind == "basic" else (2 if kind == "special" else 3)
		var combo_added: int = 0
		var combo_broken_done: bool = false
		var advantage_done: bool = false
		for target in targets:
			var variance: float = rng.randf_range(VARIANCE_MIN, VARIANCE_MAX)
			var is_crit: bool = rng.randf() < CRIT_CHANCE
			var element_mult: float = GameData.element_multiplier(
				String(actor.get("element", "terra")),
				String(target.get("element", "terra")))
			var combo_mult: float = 1.0 + combo_bonus(actor_team)
			var raw_amount: int = calculate_damage(
				int(actor["atk"]), float(ability["power"]), int(target["def"]),
				variance, is_crit, bool(target["defending"]), element_mult,
				combo_mult)
			# Escudo absorve primeiro (v0.4).
			var absorbed: int = mini(shield_hp_of(target), raw_amount)
			if absorbed > 0:
				var shield_entry: Dictionary = target["statuses"]["escudo"]
				shield_entry["shield_hp"] = int(shield_entry["shield_hp"]) - absorbed
				if int(shield_entry["shield_hp"]) <= 0:
					(target["statuses"] as Dictionary).erase("escudo")
			var amount: int = raw_amount - absorbed
			target["hp"] = maxi(0, int(target["hp"]) - amount)
			if int(target["hp"]) <= 0:
				target["alive"] = false
			events.append({
				"type": "damage", "actor_uid": actor_uid, "actor_name": String(actor["name"]),
				"target_uid": String(target["uid"]), "target_name": String(target["name"]),
				"amount": amount, "absorbed": absorbed, "crit": is_crit, "kind": kind,
				"element_mult": element_mult,
				"combo": combo_of(actor_team),
				"combo_bonus_percent": int(round((combo_mult - 1.0) * 100.0)),
				"technique": GameData.technique_name(hero_id, kind),
				"target_hp": int(target["hp"]), "target_max_hp": int(target["max_hp"]),
			})
			# Combo (v1.2): acertou = soma pro time e quebra o do outro.
			if raw_amount > 0:
				if not combo_broken_done and combo_of(foe_team) > 0:
					events.append({"type": "combo_broken", "team": foe_team,
						"lost": combo_of(foe_team),
						"actor_uid": actor_uid,
						"target_uid": String(target["uid"])})
					_set_combo(foe_team, 0)
				combo_broken_done = true
				var add: int = mini(hits_per_target,
					COMBO_MAX_PER_ACTION - combo_added)
				if add > 0:
					var before_combo: int = combo_of(actor_team)
					_set_combo(actor_team, before_combo + add)
					combo_added += add
					events.append({"type": "combo", "team": actor_team,
						"count": combo_of(actor_team),
						"bonus_percent": int(round(combo_bonus(actor_team) * 100.0)),
						"actor_uid": actor_uid,
						"target_uid": String(target["uid"])})
					for milestone in COMBO_MILESTONES:
						if before_combo < int(milestone) \
								and combo_of(actor_team) >= int(milestone):
							for ally in combatants:
								if String(ally["team"]) == actor_team \
										and bool(ally["alive"]):
									ally["energy"] = clampi(
										int(ally["energy"]) + COMBO_MILESTONE_ENERGY,
										0, MAX_ENERGY)
							events.append({"type": "combo_milestone",
								"team": actor_team, "count": int(milestone),
								"energy_gain": COMBO_MILESTONE_ENERGY,
								"actor_uid": actor_uid,
								"target_uid": String(target["uid"])})
			# Vantagem (v1.3): acertar a fraqueza elemental rende energia
			# extra ao atacante, 1x por acao -- mirar o elemento certo paga.
			if element_mult > 1.0 and raw_amount > 0 and not advantage_done:
				advantage_done = true
				actor["energy"] = clampi(int(actor["energy"]) + ADVANTAGE_ENERGY, 0, MAX_ENERGY)
				events.append({"type": "advantage", "team": actor_team,
					"actor_uid": actor_uid, "actor_name": String(actor["name"]),
					"target_uid": String(target["uid"]),
					"energy_gain": ADVANTAGE_ENERGY})
			if not bool(target["alive"]):
				events.append({
					"type": "defeated", "target_uid": String(target["uid"]),
					"target_name": String(target["name"]),
				})
			else:
				if String(actor.get("status_signature", "")) != "escudo":
					var status_event: Dictionary = _apply_status(actor, target, kind, is_area)
					if not status_event.is_empty():
						events.append(status_event)
				if bool(target.get("boss", false)) and not bool(target.get("phase2", false)) \
						and int(target["hp"]) * 2 <= int(target["max_hp"]):
					# Chefao muda na metade da vida (meta do plano): +25% ATK, aura nova.
					target["phase2"] = true
					target["atk"] = int(round(float(target["atk"]) * 1.25))
					target["energy"] = clampi(int(target["energy"]) + 40, 0, MAX_ENERGY)
					events.append({
						"type": "boss_phase", "target_uid": String(target["uid"]),
						"target_name": String(target["name"]),
					})
		# Assinatura escudo: especial/ultimate levantam a bolha em si mesmo.
		if kind in ["special", "ultimate"] \
				and String(actor.get("status_signature", "")) == "escudo" \
				and bool(actor["alive"]):
			events.append(_apply_status(actor, actor, kind, is_area))

	# Tecnica em dupla (v1.3): especial com aliado vivo com energia de
	# sobra vira golpe combinado -- o aliado entra junto e gasta energia.
	if kind == "special" and bool(actor["alive"]) and String(actor["team"]) == "player":
		var partner: Dictionary = {}
		for ally in combatants:
			if String(ally["team"]) == String(actor["team"]) \
					and String(ally["uid"]) != actor_uid and bool(ally["alive"]) \
					and int(ally["energy"]) >= DUO_ALLY_ENERGY:
				if partner.is_empty() or int(ally["energy"]) > int(partner["energy"]):
					partner = ally
		var duo_targets: Array = _resolve_targets(actor, ability, target_uid)
		if not partner.is_empty() and not duo_targets.is_empty():
			var duo_target: Dictionary = duo_targets[0]
			partner["energy"] = clampi(int(partner["energy"]) - DUO_COST, 0, MAX_ENERGY)
			var duo_mult: float = GameData.element_multiplier(
				String(partner.get("element", "terra")),
				String(duo_target.get("element", "terra")))
			var duo_amount: int = calculate_damage(int(partner["atk"]),
				float(ability["power"]) * DUO_POWER, int(duo_target["def"]),
				rng.randf_range(VARIANCE_MIN, VARIANCE_MAX), false,
				bool(duo_target["defending"]), duo_mult,
				1.0 + combo_bonus(String(actor["team"])))
			duo_target["hp"] = maxi(0, int(duo_target["hp"]) - duo_amount)
			if int(duo_target["hp"]) <= 0:
				duo_target["alive"] = false
			events.append({"type": "duo", "team": String(actor["team"]),
				"actor_uid": actor_uid, "actor_name": String(actor["name"]),
				"partner_uid": String(partner["uid"]),
				"partner_name": String(partner["name"]),
				"target_uid": String(duo_target["uid"]),
				"target_name": String(duo_target["name"]),
				"amount": duo_amount, "element_mult": duo_mult,
				"technique": "Técnica em Dupla"})
			if not bool(duo_target["alive"]):
				events.append({"type": "defeated",
					"target_uid": String(duo_target["uid"]),
					"target_name": String(duo_target["name"])})
	_check_winner()
	if not is_finished():
		events.append_array(_advance_to_next())
		_check_winner()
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
			target["statuses"] = {}
			target["stun_immune"] = 0
			events.append({"type": "revive", "actor_uid": actor_uid,
				"actor_name": String(actor["name"]), "target_uid": String(target["uid"]),
				"target_name": String(target["name"]), "amount": int(target["hp"]),
				"technique": String(item["name"])})
	_check_winner()
	if not is_finished():
		events.append_array(_advance_to_next())
		_check_winner()
	else:
		current_uid = ""
	return {"ok": true, "error": "", "events": events, "winner": winner}


## IA (inimigo comum e referencia): ultimate se cheio; especial quando vale
## (status ainda nao aplicado, escudo caido, vantagem elemental); defende
## as vezes com HP baixo. Mira ponderando HP baixo + vantagem elemental e
## evita desperdicar atordoamento em quem ja esta atordoado/imune.
## Erra como jogador medio: 25% mira aleatorio.
func choose_ai_action(actor_uid: String) -> Dictionary:
	var actor: Dictionary = get_combatant(actor_uid)
	if actor.is_empty():
		return {"kind": "basic", "target_uid": ""}
	var opponents: Array = []
	for c in combatants:
		if bool(c["alive"]) and String(c["team"]) != String(actor["team"]):
			opponents.append(c)
	if opponents.is_empty():
		return {"kind": "basic", "target_uid": ""}
	var target: Dictionary = _ai_pick_target(actor, opponents)
	var kind: String = "basic"
	var energy: int = int(actor["energy"])
	var signature: String = String(actor.get("status_signature", ""))
	var hp_frac: float = float(actor["hp"]) / float(maxi(1, int(actor["max_hp"])))
	if energy >= MAX_ENERGY:
		kind = "ultimate"
	elif energy >= 35:
		var special_chance: float = 0.40
		if signature == "escudo" and shield_hp_of(actor) <= 0:
			special_chance = 0.75
		elif signature in ["queimadura", "veneno"] \
				and not has_status(target, signature):
			special_chance = 0.70
		elif signature == "atordoamento" \
				and not has_status(target, "atordoamento") \
				and int(target.get("stun_immune", 0)) <= 0:
			special_chance = 0.65
		if GameData.element_multiplier(String(actor.get("element", "terra")),
				String(target.get("element", "terra"))) > 1.0:
			special_chance += 0.15
		if rng.randf() < special_chance:
			kind = "special"
	if kind == "basic" and hp_frac < 0.30 and rng.randf() < 0.30:
		kind = "defend"
	return {"kind": kind, "target_uid": String(target["uid"])}


func _ai_pick_target(actor: Dictionary, opponents: Array) -> Dictionary:
	if rng.randf() < 0.25:
		return opponents[rng.randi_range(0, opponents.size() - 1)]
	var signature: String = String(actor.get("status_signature", ""))
	var best: Dictionary = opponents[0]
	var best_score: float = -1.0
	for c in opponents:
		var hp_frac: float = float(c["hp"]) / float(maxi(1, int(c["max_hp"])))
		var score: float = (1.0 - hp_frac) * 2.0
		var mult: float = GameData.element_multiplier(
			String(actor.get("element", "terra")), String(c.get("element", "terra")))
		if mult > 1.0:
			score += 0.9
		elif mult < 1.0:
			score -= 0.7
		if signature in ["queimadura", "veneno"] and not has_status(c, signature):
			score += 0.35
		if signature == "atordoamento" and (has_status(c, "atordoamento")
				or int(c.get("stun_immune", 0)) > 0):
			score -= 0.8
		if shield_hp_of(c) > 0 and signature in ["queimadura", "veneno"]:
			score += 0.2 # DoT ignora escudo: bom alvo
		if score > best_score:
			best_score = score
			best = c
	return best


# ------------------------------------------------------------- serialização
func to_dict() -> Dictionary:
	return {
		"version": 4,
		"items": items.duplicate(),
		"enemy_mult": enemy_mult,
		"enemy_mults": enemy_mults.duplicate(),
		"seed": seed_value,
		"rng_state": str(rng.state), # string: int64 não cabe exato em JSON number
		"combatants": combatants.duplicate(true),
		"queue": queue.duplicate(),
		"current_uid": current_uid,
		"round_number": round_number,
		"winner": winner,
		"action_count": action_count,
		"combo_player": combo_player,
		"combo_enemy": combo_enemy,
		"combo_best_player": combo_best_player,
		"combo_best_enemy": combo_best_enemy,
	}


func from_dict(data: Dictionary) -> bool:
	if int(data.get("version", 0)) < 1 or int(data.get("version", 0)) > 4:
		return false
	items = (data.get("items", {}) as Dictionary).duplicate()
	enemy_mult = float(data.get("enemy_mult", 1.0))
	enemy_mults = (data.get("enemy_mults", []) as Array).duplicate()
	seed_value = int(data.get("seed", 0))
	rng.seed = seed_value
	rng.state = int(String(data.get("rng_state", "0")))
	combatants = (data.get("combatants", []) as Array).duplicate(true)
	for c in combatants: # estado antigo (v2) ganha campos novos com padrao
		if not c.has("statuses"):
			c["statuses"] = {}
		if not c.has("stun_immune"):
			c["stun_immune"] = 0
		if not c.has("level"):
			c["level"] = 1
		if not c.has("element"):
			c["element"] = GameData.element_of(String(c.get("hero_id", "")))
		if not c.has("status_signature"):
			c["status_signature"] = GameData.status_of(String(c.get("hero_id", "")))
		if not c.has("elite"):
			c["elite"] = false
	queue = (data.get("queue", []) as Array).duplicate()
	current_uid = String(data.get("current_uid", ""))
	round_number = int(data.get("round_number", 1))
	winner = String(data.get("winner", ""))
	action_count = int(data.get("action_count", 0))
	combo_player = int(data.get("combo_player", 0))
	combo_enemy = int(data.get("combo_enemy", 0))
	combo_best_player = int(data.get("combo_best_player", combo_player))
	combo_best_enemy = int(data.get("combo_best_enemy", combo_enemy))
	return true
