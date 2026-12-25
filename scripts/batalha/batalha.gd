extends Control

# Controlador da batalha: monta a interface, roda os turnos e as animações.
# A lógica de dano/IA fica em combate.gd e os dados em dados/personagens.gd.

const Fundo := preload("res://scripts/ui/fundo.gd")
const LARGURA := 1280.0
const ALTURA := 720.0
const ENERGIA_MAX := 100

signal turno_jogador_concluido
signal alvo_escolhido(alvo)

var raiz: Control
var lutadores: Array = []
var log_linhas: Array[String] = []
var rotulo_log: Label
var rotulo_turno: Label
var rotulo_info: Label
var caixa_menu: VBoxContainer
var indicador: Label
var tween_indicador: Tween
var batalha_encerrada := false
var executando := false
var acao_pendente: Dictionary = {}
var botoes_alvo: Array = []
var tamanho_tela_anterior := Vector2.ZERO

func _ready() -> void:
	randomize()
	# Tudo vive dentro de "raiz" (1280x720). Com o celular em pé, a raiz gira
	# 90 graus e preenche a tela inteira, sem faixas pretas nem aviso pra girar.
	raiz = Control.new()
	raiz.size = Vector2(LARGURA, ALTURA)
	raiz.pivot_offset = Vector2(LARGURA, ALTURA) / 2.0
	add_child(raiz)
	_ajustar_tela(true)

	var fundo := Fundo.new()
	fundo.size = Vector2(LARGURA, ALTURA)
	raiz.add_child(fundo)
	_criar_titulo()
	_criar_lutadores()
	_criar_painel_inferior()
	indicador = _rotulo("▼", 40, Color(1.0, 0.85, 0.2))
	indicador.visible = false
	raiz.add_child(indicador)
	_registrar("As sombras surgiram! Derrote os três inimigos!")
	_iniciar_batalha()

func _process(_delta: float) -> void:
	_ajustar_tela(false)

func _ajustar_tela(forcar: bool) -> void:
	var tela := get_viewport_rect().size
	if not forcar and tela == tamanho_tela_anterior:
		return
	tamanho_tela_anterior = tela
	raiz.position = tela / 2.0 - raiz.pivot_offset
	if tela.y > tela.x:
		# Celular em pé: gira o jogo inteiro para deitado, tela toda.
		raiz.rotation = PI / 2.0
		var s := minf(tela.x / ALTURA, tela.y / LARGURA)
		raiz.scale = Vector2(s, s)
	else:
		raiz.rotation = 0.0
		var s := minf(tela.x / LARGURA, tela.y / ALTURA)
		raiz.scale = Vector2(s, s)

# ---------- construção da interface ----------

func _rotulo(texto: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = MOUSE_FILTER_IGNORE
	return l

func _criar_titulo() -> void:
	var titulo := _rotulo("⚔  BATALHA DAS SOMBRAS  ⚔", 34, Color(1.0, 0.9, 0.55))
	titulo.position = Vector2(0, 8)
	titulo.size = Vector2(LARGURA, 44)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	raiz.add_child(titulo)
	rotulo_turno = _rotulo("", 24, Color(0.85, 0.9, 1.0))
	rotulo_turno.position = Vector2(0, 52)
	rotulo_turno.size = Vector2(LARGURA, 32)
	rotulo_turno.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	raiz.add_child(rotulo_turno)

func _textura(id: String, pose: String) -> Texture2D:
	return load("res://assets/personagens/%s/%s_%s.png" % [id, id, pose])

func _criar_lutadores() -> void:
	var posicoes_aliados := [Vector2(255, 268), Vector2(150, 428), Vector2(360, 428)]
	var posicoes_inimigos := [Vector2(1025, 268), Vector2(920, 428), Vector2(1130, 428)]
	var dados_aliados := DadosPersonagens.aliados()
	var dados_inimigos := DadosPersonagens.inimigos()
	for i in 3:
		lutadores.append(_criar_lutador(dados_aliados[i], true, posicoes_aliados[i]))
	for i in 3:
		lutadores.append(_criar_lutador(dados_inimigos[i], false, posicoes_inimigos[i]))

func _criar_lutador(dados: Dictionary, aliado: bool, centro_base: Vector2) -> Dictionary:
	var lutador := dados.duplicate(true)
	lutador["hp_max"] = dados["hp"]
	lutador["aliado"] = aliado
	lutador["defendendo"] = false
	lutador["centro_base"] = centro_base

	var caixa := Control.new()
	caixa.position = centro_base - Vector2(130, 245)
	caixa.size = Vector2(260, 245)
	raiz.add_child(caixa)
	lutador["caixa"] = caixa

	var nome := _rotulo(dados["nome"], 23, Color.WHITE if aliado else Color(1.0, 0.62, 0.62))
	nome.size = Vector2(260, 30)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caixa.add_child(nome)

	lutador["barra_hp"] = _criar_barra(caixa, Vector2(30, 32), Color(0.25, 0.85, 0.35))
	lutador["barra_energia"] = _criar_barra(caixa, Vector2(30, 52), Color(0.30, 0.65, 1.0))
	var texto_hp := _rotulo("", 16, Color.WHITE)
	texto_hp.position = Vector2(30, 30)
	texto_hp.size = Vector2(200, 20)
	texto_hp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caixa.add_child(texto_hp)
	lutador["texto_hp"] = texto_hp

	var sprite := TextureRect.new()
	sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.mouse_filter = MOUSE_FILTER_IGNORE
	if not aliado:
		sprite.flip_h = true
		sprite.modulate = Color(0.62, 0.5, 0.95) # tons sombrios nos inimigos
	caixa.add_child(sprite)
	lutador["sprite"] = sprite
	_definir_pose(lutador, "idle")

	# Botão invisível sobre o sprite, usado na escolha de alvo.
	var botao_alvo := Button.new()
	botao_alvo.position = Vector2(15, 70)
	botao_alvo.size = Vector2(230, 175)
	botao_alvo.visible = false
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(1, 0.85, 0.2, 0.14)
	estilo.border_color = Color(1, 0.85, 0.2)
	estilo.set_border_width_all(3)
	estilo.set_corner_radius_all(14)
	botao_alvo.add_theme_stylebox_override("normal", estilo)
	botao_alvo.add_theme_stylebox_override("hover", estilo)
	botao_alvo.add_theme_stylebox_override("pressed", estilo)
	botao_alvo.pressed.connect(func() -> void: alvo_escolhido.emit(lutador))
	caixa.add_child(botao_alvo)
	lutador["botao_alvo"] = botao_alvo
	botoes_alvo.append(botao_alvo)

	_atualizar_barras(lutador, false)
	return lutador

func _criar_barra(pai: Control, posicao: Vector2, cor: Color) -> ProgressBar:
	var barra := ProgressBar.new()
	barra.position = posicao
	barra.size = Vector2(200, 17)
	barra.min_value = 0
	barra.max_value = 100
	barra.value = 100
	barra.show_percentage = false
	barra.mouse_filter = MOUSE_FILTER_IGNORE
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(0, 0, 0, 0.65)
	fundo.set_corner_radius_all(6)
	fundo.border_color = Color(1, 1, 1, 0.55)
	fundo.set_border_width_all(1)
	var frente := StyleBoxFlat.new()
	frente.bg_color = cor
	frente.set_corner_radius_all(6)
	barra.add_theme_stylebox_override("background", fundo)
	barra.add_theme_stylebox_override("fill", frente)
	pai.add_child(barra)
	return barra

func _definir_pose(lutador: Dictionary, pose: String) -> void:
	var sprite: TextureRect = lutador["sprite"]
	var textura := _textura(lutador["id"], pose)
	sprite.texture = textura
	# Ajusta o tamanho mantendo a base do sprite no mesmo ponto do chão.
	var escala := 172.0 / textura.get_height()
	var tamanho := Vector2(textura.get_width() * escala, 172)
	if tamanho.x > 250:
		tamanho *= 250.0 / tamanho.x
	sprite.size = tamanho
	sprite.position = Vector2(130 - tamanho.x / 2.0, 245 - tamanho.y)

func _criar_painel_inferior() -> void:
	var painel := PanelContainer.new()
	painel.position = Vector2(14, 578)
	painel.size = Vector2(LARGURA - 28, 130)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.07, 0.08, 0.20, 0.92)
	estilo.border_color = Color(0.55, 0.48, 0.95)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(16)
	painel.add_theme_stylebox_override("panel", estilo)
	raiz.add_child(painel)

	rotulo_log = _rotulo("", 21, Color(0.92, 0.94, 1.0))
	rotulo_log.position = Vector2(34, 590)
	rotulo_log.size = Vector2(760, 106)
	rotulo_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo_log.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	raiz.add_child(rotulo_log)

	rotulo_info = _rotulo("", 19, Color(1.0, 0.9, 0.6))
	rotulo_info.position = Vector2(820, 582)
	rotulo_info.size = Vector2(420, 28)
	rotulo_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	raiz.add_child(rotulo_info)

	caixa_menu = VBoxContainer.new()
	caixa_menu.position = Vector2(820, 618)
	caixa_menu.size = Vector2(420, 84)
	caixa_menu.add_theme_constant_override("separation", 6)
	raiz.add_child(caixa_menu)

func _botao_menu(texto: String, acao: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(420, 29)
	b.add_theme_font_size_override("font_size", 20)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.20, 0.18, 0.45)
	normal.border_color = Color(0.65, 0.58, 1.0)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(10)
	var hover := normal.duplicate()
	hover.bg_color = Color(0.34, 0.28, 0.68)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("disabled", normal)
	b.pressed.connect(acao)
	return b

func _limpar_menu() -> void:
	for filho in caixa_menu.get_children():
		filho.queue_free()
	rotulo_info.text = ""

func _registrar(texto: String) -> void:
	log_linhas.append(texto)
	while log_linhas.size() > 4:
		log_linhas.remove_at(0)
	rotulo_log.text = "\n".join(log_linhas)

# ---------- fluxo da batalha ----------

func _iniciar_batalha() -> void:
	await get_tree().create_timer(0.7).timeout
	while not batalha_encerrada:
		for lutador in Combate.ordem_dos_turnos(lutadores):
			if batalha_encerrada:
				return
			if lutador["hp"] <= 0:
				continue
			await _executar_turno(lutador)
			if _verificar_fim():
				return

func _executar_turno(lutador: Dictionary) -> void:
	lutador["defendendo"] = false
	lutador["energia"] = mini(ENERGIA_MAX, lutador["energia"] + 10)
	_atualizar_barras(lutador, true)
	_mostrar_indicador(lutador)
	rotulo_turno.text = "Turno de %s" % lutador["nome"]
	if lutador["aliado"]:
		_mostrar_menu_principal(lutador)
		await turno_jogador_concluido
	else:
		_limpar_menu()
		await get_tree().create_timer(0.75).timeout
		var oponentes := lutadores.filter(func(l): return l["aliado"])
		var decisao := Combate.decidir_ia(lutador, oponentes)
		await _executar_acao(lutador, decisao)
	indicador.visible = false

func _mostrar_indicador(lutador: Dictionary) -> void:
	if tween_indicador:
		tween_indicador.kill()
	indicador.visible = true
	var base: Vector2 = lutador["centro_base"] + Vector2(-16, -292)
	indicador.position = base
	tween_indicador = create_tween().set_loops()
	tween_indicador.tween_property(indicador, "position:y", base.y + 12, 0.35)
	tween_indicador.tween_property(indicador, "position:y", base.y, 0.35)

func _mostrar_menu_principal(lutador: Dictionary) -> void:
	_limpar_menu()
	rotulo_info.text = "%s — energia %d" % [lutador["nome"], lutador["energia"]]
	caixa_menu.add_child(_botao_menu("⚔  Ataque básico", func() -> void:
		_pedir_alvo(lutador, {"tipo": "ataque", "habilidade": -1})))
	caixa_menu.add_child(_botao_menu("✨  Habilidades", func() -> void:
		_mostrar_menu_habilidades(lutador)))
	# Defender fica ao lado no log para caber no painel: terceiro botão menor.
	var defender := _botao_menu("🛡  Defender (+energia)", func() -> void:
		_confirmar_acao(lutador, {"tipo": "defender", "habilidade": -1, "alvo": {}}))
	caixa_menu.add_child(defender)
	caixa_menu.position.y = 610
	caixa_menu.size.y = 110

func _mostrar_menu_habilidades(lutador: Dictionary) -> void:
	_limpar_menu()
	rotulo_info.text = "Escolha a habilidade"
	var habilidades: Array = lutador["habilidades"]
	for i in habilidades.size():
		var hab: Dictionary = habilidades[i]
		var b := _botao_menu("%s  (%d de energia)" % [hab["nome"], hab["custo"]], func() -> void:
			if hab["area"]:
				_confirmar_acao(lutador, {"tipo": "habilidade", "habilidade": i, "alvo": {}})
			else:
				_pedir_alvo(lutador, {"tipo": "habilidade", "habilidade": i}))
		b.disabled = lutador["energia"] < hab["custo"]
		b.tooltip_text = hab["descricao"]
		caixa_menu.add_child(b)
	caixa_menu.add_child(_botao_menu("↩  Voltar", func() -> void:
		_mostrar_menu_principal(lutador)))
	caixa_menu.position.y = 610
	caixa_menu.size.y = 110

func _pedir_alvo(lutador: Dictionary, acao: Dictionary) -> void:
	acao_pendente = acao
	_limpar_menu()
	rotulo_info.text = "Toque no inimigo alvo"
	caixa_menu.add_child(_botao_menu("↩  Voltar", func() -> void:
		_esconder_alvos()
		_mostrar_menu_principal(lutador)))
	for outro in lutadores:
		if not outro["aliado"] and outro["hp"] > 0:
			outro["botao_alvo"].visible = true
	var alvo: Dictionary = await alvo_escolhido
	_esconder_alvos()
	acao["alvo"] = alvo
	_confirmar_acao(lutador, acao)

func _esconder_alvos() -> void:
	for b in botoes_alvo:
		b.visible = false

func _confirmar_acao(lutador: Dictionary, acao: Dictionary) -> void:
	if executando:
		return
	executando = true
	_limpar_menu()
	await _executar_acao(lutador, acao)
	executando = false
	turno_jogador_concluido.emit()

func _executar_acao(lutador: Dictionary, acao: Dictionary) -> void:
	match acao["tipo"]:
		"defender":
			lutador["defendendo"] = true
			lutador["energia"] = mini(ENERGIA_MAX, lutador["energia"] + 20)
			_atualizar_barras(lutador, true)
			_registrar("%s assumiu postura defensiva e recuperou energia." % lutador["nome"])
			_texto_flutuante(lutador, "DEFESA", Color(0.6, 0.85, 1.0))
			await get_tree().create_timer(0.55).timeout
		"ataque":
			var alvo: Dictionary = acao["alvo"]
			_registrar("%s atacou %s!" % [lutador["nome"], alvo["nome"]])
			await _animar_golpe(lutador, alvo, 1.0, Color(1, 1, 1), false)
			lutador["energia"] = mini(ENERGIA_MAX, lutador["energia"] + 12)
			_atualizar_barras(lutador, true)
		"habilidade":
			var hab: Dictionary = lutador["habilidades"][acao["habilidade"]]
			lutador["energia"] = maxi(0, lutador["energia"] - hab["custo"])
			_atualizar_barras(lutador, true)
			_registrar("%s usou %s!" % [lutador["nome"], hab["nome"]])
			if hab["area"]:
				var alvos := lutadores.filter(func(l): return l["aliado"] != lutador["aliado"] and l["hp"] > 0)
				await _animar_especial(lutador)
				for alvo in alvos:
					await _aplicar_dano(lutador, alvo, hab["multiplicador"], hab["cor"])
			else:
				await _animar_golpe(lutador, acao["alvo"], hab["multiplicador"], hab["cor"], true)

func _animar_golpe(atacante: Dictionary, alvo: Dictionary, multiplicador: float, cor: Color, especial: bool) -> void:
	var caixa: Control = atacante["caixa"]
	var origem := caixa.position
	var direcao := 1.0 if atacante["aliado"] else -1.0
	_definir_pose(atacante, "especial" if especial else "ataque")
	var tween := create_tween()
	tween.tween_property(caixa, "position:x", origem.x + 85 * direcao, 0.18)
	await tween.finished
	if especial:
		await _projetil(atacante, alvo, cor)
	await _aplicar_dano(atacante, alvo, multiplicador, cor)
	tween = create_tween()
	tween.tween_property(caixa, "position", origem, 0.22)
	await tween.finished
	if atacante["hp"] > 0:
		_definir_pose(atacante, "idle")

func _animar_especial(lutador: Dictionary) -> void:
	_definir_pose(lutador, "especial")
	_particulas(lutador["centro_base"] + Vector2(0, -110), Color(1.0, 0.6, 0.25))
	await get_tree().create_timer(0.45).timeout
	if lutador["hp"] > 0:
		_definir_pose(lutador, "idle")

func _projetil(de: Dictionary, para: Dictionary, cor: Color) -> void:
	var bola := _rotulo("●", 58, cor)
	bola.position = de["centro_base"] + Vector2(-20, -150)
	raiz.add_child(bola)
	var destino: Vector2 = para["centro_base"] + Vector2(-20, -130)
	var tween := create_tween()
	tween.tween_property(bola, "position", destino, 0.32)
	await tween.finished
	bola.queue_free()
	_particulas(para["centro_base"] + Vector2(0, -110), cor)

func _aplicar_dano(atacante: Dictionary, alvo: Dictionary, multiplicador: float, _cor: Color) -> void:
	if alvo["hp"] <= 0:
		return
	var resultado := Combate.calcular_dano(atacante, alvo, multiplicador)
	alvo["hp"] = maxi(0, alvo["hp"] - resultado["dano"])
	alvo["energia"] = mini(ENERGIA_MAX, alvo["energia"] + 8)
	_atualizar_barras(alvo, true)
	var texto := "-%d" % resultado["dano"]
	if resultado["critico"]:
		texto += " CRÍTICO!"
	_texto_flutuante(alvo, texto, Color(1.0, 0.35, 0.3) if not resultado["critico"] else Color(1.0, 0.8, 0.15))
	# Flash vermelho e tremor de quem recebe o golpe.
	var sprite: TextureRect = alvo["sprite"]
	var caixa: Control = alvo["caixa"]
	var origem := caixa.position
	if alvo["hp"] > 0:
		_definir_pose(alvo, "dano")
	sprite.modulate = Color(2.2, 0.5, 0.5) if alvo["aliado"] else Color(1.6, 0.35, 0.6)
	var tween := create_tween()
	for i in 3:
		tween.tween_property(caixa, "position:x", origem.x + (10 if i % 2 == 0 else -10), 0.05)
	tween.tween_property(caixa, "position", origem, 0.06)
	await tween.finished
	sprite.modulate = Color.WHITE if alvo["aliado"] else Color(0.62, 0.5, 0.95)
	if alvo["hp"] <= 0:
		_definir_pose(alvo, "derrota")
		sprite.modulate = Color(0.45, 0.45, 0.5)
		_registrar("%s caiu em batalha!" % alvo["nome"])
	elif alvo["hp"] > 0:
		_definir_pose(alvo, "idle")
	await get_tree().create_timer(0.25).timeout

func _texto_flutuante(lutador: Dictionary, texto: String, cor: Color) -> void:
	var l := _rotulo(texto, 34, cor)
	l.position = lutador["centro_base"] + Vector2(-90, -270)
	l.size = Vector2(180, 42)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	raiz.add_child(l)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(l, "position:y", l.position.y - 62, 0.85)
	tween.tween_property(l, "modulate:a", 0.0, 0.85).set_delay(0.25)
	tween.chain().tween_callback(l.queue_free)

func _particulas(posicao: Vector2, cor: Color) -> void:
	var p := CPUParticles2D.new()
	p.position = posicao
	p.amount = 28
	p.one_shot = true
	p.explosiveness = 0.92
	p.lifetime = 0.65
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.gravity = Vector2(0, 260)
	p.initial_velocity_min = 140
	p.initial_velocity_max = 300
	p.scale_amount_min = 3
	p.scale_amount_max = 6
	p.color = cor
	raiz.add_child(p)
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)

func _atualizar_barras(lutador: Dictionary, animar: bool) -> void:
	var pct_hp: float = 100.0 * lutador["hp"] / lutador["hp_max"]
	var barra_hp: ProgressBar = lutador["barra_hp"]
	var barra_en: ProgressBar = lutador["barra_energia"]
	if animar:
		var tween := create_tween().set_parallel(true)
		tween.tween_property(barra_hp, "value", pct_hp, 0.4)
		tween.tween_property(barra_en, "value", float(lutador["energia"]), 0.4)
	else:
		barra_hp.value = pct_hp
		barra_en.value = lutador["energia"]
	lutador["texto_hp"].text = "%d / %d" % [lutador["hp"], lutador["hp_max"]]
	var frente: StyleBoxFlat = barra_hp.get_theme_stylebox("fill")
	frente.bg_color = Color(0.25, 0.85, 0.35) if pct_hp > 35 else Color(0.95, 0.3, 0.25)

func _verificar_fim() -> bool:
	var aliados_vivos := lutadores.any(func(l): return l["aliado"] and l["hp"] > 0)
	var inimigos_vivos := lutadores.any(func(l): return not l["aliado"] and l["hp"] > 0)
	if aliados_vivos and inimigos_vivos:
		return false
	batalha_encerrada = true
	indicador.visible = false
	_limpar_menu()
	_mostrar_fim(inimigos_vivos == false)
	return true

func _mostrar_fim(vitoria: bool) -> void:
	var veu := ColorRect.new()
	veu.color = Color(0, 0, 0, 0.62)
	veu.size = Vector2(LARGURA, ALTURA)
	raiz.add_child(veu)
	var titulo := _rotulo("🏆 VITÓRIA!" if vitoria else "💀 DERROTA...", 76,
		Color(1.0, 0.88, 0.3) if vitoria else Color(1.0, 0.45, 0.45))
	titulo.position = Vector2(0, 240)
	titulo.size = Vector2(LARGURA, 100)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	raiz.add_child(titulo)
	var sub := _rotulo("As sombras foram dissipadas. Os heróis vencem mais uma!" if vitoria
		else "Os heróis caíram... mas podem tentar de novo!", 28, Color.WHITE)
	sub.position = Vector2(0, 350)
	sub.size = Vector2(LARGURA, 44)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	raiz.add_child(sub)
	var botao := _botao_menu("▶  Jogar de novo", func() -> void:
		get_tree().reload_current_scene())
	botao.position = Vector2(LARGURA / 2 - 210, 430)
	botao.size = Vector2(420, 58)
	botao.custom_minimum_size = Vector2(420, 58)
	raiz.add_child(botao)
	_registrar("Vitória dos heróis!" if vitoria else "As sombras venceram desta vez...")
