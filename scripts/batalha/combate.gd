class_name Combate
extends RefCounted

# Lógica pura do combate (sem interface): ordem dos turnos, dano e IA inimiga.

const CHANCE_CRITICO := 0.12
const MULT_CRITICO := 1.6

static func ordem_dos_turnos(lutadores: Array) -> Array:
	var vivos: Array = lutadores.filter(func(l): return l["hp"] > 0)
	vivos.sort_custom(func(a, b): return a["velocidade"] > b["velocidade"])
	return vivos

# Retorna {"dano": int, "critico": bool}
static func calcular_dano(atacante: Dictionary, defensor: Dictionary, multiplicador: float) -> Dictionary:
	var bruto: float = atacante["ataque"] * multiplicador - defensor["defesa"] * 0.5
	bruto *= randf_range(0.85, 1.15)
	var critico := randf() < CHANCE_CRITICO
	if critico:
		bruto *= MULT_CRITICO
	if defensor.get("defendendo", false):
		bruto *= 0.45
	return {"dano": maxi(1, int(round(bruto))), "critico": critico}

# IA simples: escolhe ação e alvo. Retorna {"tipo": "ataque"|"habilidade"|"defender",
# "habilidade": int, "alvo": Dictionary}
static func decidir_ia(lutador: Dictionary, oponentes: Array) -> Dictionary:
	var alvos: Array = oponentes.filter(func(l): return l["hp"] > 0)
	if alvos.is_empty():
		return {"tipo": "defender", "habilidade": -1, "alvo": {}}
	# Mira mais em quem está com menos vida.
	alvos.sort_custom(func(a, b): return a["hp"] < b["hp"])
	var alvo: Dictionary = alvos[0] if randf() < 0.55 else alvos[randi() % alvos.size()]
	var rolagem := randf()
	if rolagem < 0.10:
		return {"tipo": "defender", "habilidade": -1, "alvo": {}}
	var habilidades: Array = lutador["habilidades"]
	var utilizaveis: Array = []
	for i in habilidades.size():
		if lutador["energia"] >= habilidades[i]["custo"]:
			utilizaveis.append(i)
	if rolagem < 0.45 and not utilizaveis.is_empty():
		return {"tipo": "habilidade", "habilidade": utilizaveis[randi() % utilizaveis.size()], "alvo": alvo}
	return {"tipo": "ataque", "habilidade": -1, "alvo": alvo}
