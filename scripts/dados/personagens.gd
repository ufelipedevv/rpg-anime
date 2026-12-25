class_name DadosPersonagens
extends RefCounted

# Dados dos personagens e habilidades do protótipo.
# Para adicionar um personagem: copie um bloco, troque id/nome/atributos,
# coloque os sprites em assets/personagens/<id>/ e inclua na lista desejada.

static func aliados() -> Array:
	return [
		{
			"id": "gokun", "nome": "Gokun",
			"descricao": "Lutador alegre que domina a energia do corpo e nunca recua de um desafio.",
			"hp": 300, "energia": 60, "ataque": 58, "defesa": 18, "velocidade": 26,
			"habilidades": [
				{"nome": "Onda de Ki", "custo": 25, "multiplicador": 1.5, "area": false, "cor": Color(0.4, 0.8, 1.0),
					"descricao": "Dispara uma onda de energia concentrada em um inimigo."},
				{"nome": "Punho Meteoro", "custo": 45, "multiplicador": 2.1, "area": false, "cor": Color(1.0, 0.75, 0.25),
					"descricao": "Um soco carregado com toda a força, capaz de rachar montanhas."},
			],
		},
		{
			"id": "naruko", "nome": "Naruko",
			"descricao": "Ninja hiperativo de coração enorme, mestre em clones e ataques surpresa.",
			"hp": 270, "energia": 70, "ataque": 52, "defesa": 15, "velocidade": 32,
			"habilidades": [
				{"nome": "Esfera Espiral", "custo": 30, "multiplicador": 1.6, "area": false, "cor": Color(0.55, 0.85, 1.0),
					"descricao": "Uma esfera de energia giratória que explode ao acertar."},
				{"nome": "Chuva de Clones", "custo": 40, "multiplicador": 1.15, "area": true, "cor": Color(1.0, 0.55, 0.2),
					"descricao": "Dezenas de clones atacam todos os inimigos ao mesmo tempo."},
			],
		},
		{
			"id": "ichiro", "nome": "Ichirō",
			"descricao": "Espadachim de manto negro que protege os amigos com sua lâmina gigante.",
			"hp": 320, "energia": 55, "ataque": 62, "defesa": 20, "velocidade": 22,
			"habilidades": [
				{"nome": "Corte Lunar", "custo": 25, "multiplicador": 1.55, "area": false, "cor": Color(0.6, 0.95, 1.0),
					"descricao": "Um arco de energia em forma de lua crescente."},
				{"nome": "Lâmina do Eclipse", "custo": 50, "multiplicador": 2.2, "area": false, "cor": Color(0.75, 0.5, 1.0),
					"descricao": "A lâmina fica negra e corta até a própria luz."},
			],
		},
	]

static func inimigos() -> Array:
	# Versões sombrias dos heróis, reaproveitando os sprites com tons alterados.
	var lista: Array = []
	var nomes := {"gokun": "Gokun Sombrio", "naruko": "Naruko Sombrio", "ichiro": "Ichirō Sombrio"}
	for base in aliados():
		var copia: Dictionary = base.duplicate(true)
		copia["nome"] = nomes[base["id"]]
		copia["descricao"] = "Uma sombra viva nascida do medo, com os mesmos poderes do original."
		copia["hp"] = int(base["hp"] * 0.9)
		copia["ataque"] = int(base["ataque"] * 0.92)
		lista.append(copia)
	return lista
