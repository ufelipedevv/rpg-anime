# MUGEN LENDAS (v2.2 publicada em 29/12/2026)

Nome do jogo escolhido pelo gerente Stanley em 29/12/2026:
**MUGEN LENDAS** (antes RPG ANIME — Lendas em Turnos). Repo e link
continuam os mesmos.

Publicada em 29/12/2026 por ordem do gerente Stanley:
https://ufelipedevv.github.io/rpg-anime/?v=2.2 — expansao completa
(135 invocaveis/154 personagens, viloes por arcos, capitulos 4-9,
Torre em 9 arcos, evolucao 50+50+50, 50 obrigatorios com forma
evoluida, busca/filtro no elenco, conta de teste dos donos e os
ajustes v2.2 abaixo).

## Pendencias v2.2 (29/12/2026 — publicado em 29/12/2026)

- **Yamaro duplicado resolvido**: o antigo (hero_guerreiro_ki, sprite
  Yamcha JUS) virou **Kairo, o Guerreiro de Ki**; o Yamaro do catalogo
  100 (hero_yamaro) fica. ID/slug/save intactos, sem migracao.
- **Grind**: pity mitico 30->25, lendario 80->60, colecao 40->30;
  **poeira de evolucao** por duplicata (1/2/3/5/10 por raridade,
  10 = 1 carta coringa p/ qualquer heroi; campo aditivo no save).
  Tier 3 de lendario especifico: mediana ~2.269 -> ~984 invocacoes
  (simulado no balance_table). Stats/poder nao mudaram.
- **Parede cap5**: chefao mult 1.56->1.47, fases 1/3 2.35/2.45 ->
  2.30/2.38 (trio inicial nv14 0/3 estrelas: 5,0/26,7% -> 10,8/37,5%).
- Publicacao: os 3 cenarios que eram fundo.jpg (escola-jujutsu,
  cidade-do-exame, ilha-da-baleia) viraram fundo.png (paleta 256)
  porque o workflow do Pages so decodifica assets/**/*.png.b64;
  JPG original guardado fora do projeto. Caminhos ajustados em
  battle_scenarios.gd.
- Formas de evolucao: 51/135 com design proprio; 84 so titulo/aura
  (auditoria e lista em ../v2.2-pendencias/RELATORIO-CODIGO.md).

## 50 obrigatorios com evolucao (aprovado por Felipe, 29/12/2026 — publicado na v2.2 em 29/12/2026)

Piramide 35/25/20/10/10 (18 comum, 12 incomum, 10 raro, 5 mitico,
5 lendario) dentro do elenco de 135 invocaveis. Todos os 50 tem
forma evoluida com mudanca de design (EVOLUTION_FORMS tier 1, sprite
MUGEN real da transformacao, 7 animacoes): 7 ja existiam (Gokun SSJ,
Vejiro SSJ, Ichiro Bankai, Sasuken Akatsuki, Meliodo Assalto, Killuo
Velocidade Divina, Toran SSJ Furia) e 43 entraram agora como
assets/heroes/<slug>-evo. Stats do catalogo aprovado; Ichiro
ajustado p/ faixa raro (355/63/27/107, forca 705). Autores das
formas creditados em EVOLUTION_FORMS e na tela de creditos; fontes
completas em catalogo-50-obrigatorios/INDICE.md. Fallbacks honestos
de animacao (forma so existe num sprite do pack) documentados em
v2.1-50/relatorio-extracao-*.json.

## Catalogo 20 por raridade (100 novos aprovados pelo Felipe, 29/12/2026 — publicado na v2.2 em 29/12/2026)

20 por raridade integrados aos dados/tecnicas/VFX: elenco **135
invocaveis / 154 personagens** (pools 27/28/30/27/23). Stats do
catalogo aprovado (forca = HP + ATK*3 + DEF*2 + VEL, na faixa da
raridade), elemento/status/papel do catalogo, tecnicas tematicas por
inspiracao com nome ficticio, VFX em estilo existente com cor/modo
proprios. **Obitaro PROVISORIO** (slot do Madaro ate a cota do Drive
resetar; marcado na descricao e nos creditos). Sprites/manifest sao
da frente sprites (base = slug do catalogo).

Economia com 135 (custo 20 e chances/pity de raridade inalterados):
campanha 5.040 cristais = 252 invocacoes, mediana 88/135 (medida, 40 contas). Completar
sem ajuste levaria ~4.300 invocacoes em media, entao entrou o **pity
de colecao**: heroi novo garantido em no maximo 40 invocacoes sem
novo (completar ~1.265 em media (mediana 1.324, 12 contas) em media, p90 ~1.390, simulado). Duplicata
reescalada pela diluicao do pool (fragmentos/cartas 12/18/24/46/112)
p/ evolucao 50+50+50 seguir no esperado da Rodada 2 (tier 3
~643-1.571 invocacoes).

Creditos dos 100 (packs MUGEN de fa, agrupados por autor; tambem na
tela de creditos do jogo, com rolagem):

- Stardust Style — Alibaro, Erisa, Ranmaro, Rubina, Anina, Hassano, Juzoro, Shuno, Tapiono, Akamena, Bakio, Metaro, Suiryo, Inuyasho, Leviro, Yatoro, Garoro, Rimuro, Tatsuyo, Zenono
- Planeptune — Jaburo, Lenali, Aijis, Kulana, Greninjo, Hamana, Maskaro, Aiorio, Kamuso, Merlina, Shikiro, Adamo, Palutina, Reimuna, Sagaro, Vergilo
- Ozaler27 — Inumaro, Armostrong, Escaro, Krorio, Hakuryo, Riasa
- Xyubo — Hinara, Mistaro, Rohano, Hiruzeno, Reilei
- Micheal22 — Biruso, Champao, Gogeto, Vejito
- Petamynx — Kazukio, Serpiko, Renjio, Toumaro
- Rivelio — Ayatoro, Nomuro, Kanekio, Pikolo
- Dry-Mugen — Ushiwaka, Emirio, Joniro
- Kimisei — Maia das Chamas, Miutu, Obitaro (provisório)
- Kennedy Mugen — Apuru, Bartolo
- Lucas — Dezessete, Mobu
- SILLY_DEV — Kurino, Yamaro
- TrafalgarLawzz — Ryukona, Sebastiano
- Xenodar123 — Blastuga, Yujin
- Arxhie_V3noct — Gengaro
- BloodBathAnim — Miwana
- Burako — Ryogina
- Burako, Edited By Kuro — Eujio
- ChargesCode — Kloe
- Dano — Jairo
- ElHuesos Locos — Lukario
- Entah99 — Toruna
- FISHY,繁,Ice-Bear — Ringoro
- Ismael005 Ortiz — Rafaelo
- JOAN QUIONES — Kaitero
- Justin kaiser — Baioneta
- Martix720 — Kujoro
- MisterJao (2015) — Natsuro
- mysh_2002 — Muijiro
- NmMugen(Z,S) — Mitsura
- PackManMUGEN — Shishiro
- RyoumenS — Kino
- sakuraka (2006) — Mercuria
- SILLYDEV — Videla
- Tyler — Yusukio
- VegettoMods — Gyomeio
- Viblank — Artura
- Yugen — Acelerato
- 刃下心 — Arimaro

## Expansao do catalogo aprovado (29/12/2026 — aguardando auditoria do Silva e aviso ao gerente Stanley)

Catalogo aprovado pelo Felipe e pelo gerente Stanley integrado na
atualizacao grande local (NAO publicada): elenco 35 invocaveis /
54 personagens (13 viloes novos por arcos), 9 capitulos (4-9 por
anime), Torre em 9 arcos em ciclo de 90 andares (tenente elite no
andar 5, chefao do arco no 10), evolucao por cartas 50+50+50 com
mudanca de design (11 formas MUGEN da transformacao em 8 herois;
nos demais, aura/titulo/carta ate haver pack aprovado — nunca
personagem desenhado por codigo) e 9 cenarios MUGEN proporcionais
com pes ancorados (incl. Jujutsu Kaisen e Hunter x Hunter).
Relatorio: `../v1.9/integracao-expansao/RELATORIO.md`.

## 8 novos herois (v1.8 — aguardando auditoria do Silva e aviso ao gerente)

Catalogo aprovado pelo Felipe em 29/12/2026 (ordem do gerente Stanley:
MUGEN amados e fortes, equipe balanceada). Elenco: 35 invocaveis /
41 personagens. Stats dentro da faixa da raridade.

- Escanoro, o Sol do Meio-Dia (Lendario) — Stardust Style
- Sasuken, o Vingador (Mitico) — Normandor, Sonikku, Roronoa
- Meliodo, o Pecado da Ira (Mitico) — Salah, TPHD
- Aizeno, o Capitao Traidor (Mitico) — Akashi Mugen
- Acer das Chamas (Raro) — Yugen
- Erzana, a Rainha das Fadas (Raro) — Stardust Style / PackManMUGEN
- Killuo, o Assassino Eletrico (Raro) — Petamynx
- Astaro, o Anti-Magia (Incomum) — Stardust Style

Fontes/acoes em `../v1.8/packs-src/INDICE.md`. Packs de fa gratuitos sem
licenca declarada; jogo de fa sem monetizacao, nomes ficticios, autores
creditados aqui e na tela de creditos.


Jogo de fã **gratuito, sem monetização**, nomes fictícios. Godot **4.3.stable**
(as skills instaladas miram 4.7/4.8 — aqui não se usa sintaxe/API mais nova).
Publicado (v1.6) em https://ufelipedevv.github.io/rpg-anime/?v=1.6 — publicado por ordem do Felipe em 28/12/2026, aguardando veredito dele jogando.

História básica, como o Felipe pediu: heróis de vários mundos reunidos numa
arena contra chefões cada vez mais fortes. Monte a equipe, fique forte e suba.
Sem lore complicada. O projeto nasce pronto para escalar depois (raid
assíncrona com amigos, co-op) sem refazer a base — online **não** entra agora.

> **Regra fixa do Felipe:** nenhuma animação de sprite entra no jogo antes de
> ele ver a prévia e aprovar. Os 3 iniciais foram aprovados em 26/12/2026
> ("Padroniza") e o lote com os outros 23 personagens no mesmo dia
> ("Integra tudo e tente fazer o melhor jogo de turnos"). VFX foi isentado
> de aprovação prévia.

## Padronização do elenco (v1.7 — NÃO publicado, aguardando auditoria)

Ordem do Felipe: "Eu quero tudo padronizado" (auditoria em
`../padronizacao/AUDITORIA-PADRONIZACAO.md`).

- **Escala normalizada**: altura de exibição por personagem
  (`target_height_px`/`idle_height_px` no manifest, 158–196 px por
  estatura/pose), âncora nos pés, NEAREST. Acabou a escala 3x fixa que
  fazia o idle variar de 117 a 204 px. Os 11 ajustes da auditoria
  (Gonn, Rúfio, Gokun IS, Celus, Veloz, Edu, Saito, Caçador, Feiticeiro,
  Tetsu, Zara) entram nessa normalização junto com o resto do elenco.
- **Shinora**: Ninja Aprendiz renomeada (mesmo sprite Soulfire aprovado,
  ID estável preservado).
- **Hana fora**: genérica (ordem do gerente Stanley). Saiu do elenco,
  da invocação e dos créditos; save de quem tinha ela ganha 30 cristais
  de compensação na migração.
- **11 trocas de sprite aprovadas pelo Felipe em 28/12/2026 ("Ok aprovado")
  e integradas** (prévias GIF em `../v1.7/previas-sprites/`): Naruko (Naruto JUS, InSeph),
  Ichirō (Ichigo JUS, AkashiMugen e equipe), Shinigami → Byakuro das
  Pétalas (Byakuya JUS, InSeph), Sombra → Friezon (Frieza JUS,
  Mikel8888/Inseph, ed. Shiruzato/MYTHOS), Brutamontes → Brolin (Broly,
  InSeph), Pirata Novato → Sanjuro (Sanji TS JUS, Shadow Mercer),
  Guerreiro de Ki → Yamaro (Yamcha JUS, Planeptune, ed.
  Shiruzato/Mythos), Kaito → Gaaro da Areia (Gaara JUS, CobraG6),
  Mira (Mirajane V.2, El Kang/Mikel8888, ed. renz26818126) e Luna
  (Juvia JUS, Mikel8888, ed. Faceshield Ninja) e Renzo das Brasas
  (Hiei JUS, AceDBZMUGEN — substitui Natsu/MisterJao, desproporcional).
  Fontes/autores/licença
  de fã em `../v1.7/packs-src/INDICE.md`. Juvina/Gajeiro/Usana fora
  (gerente); sem MUGEN reconhecível, não entra.

## O que mudou na v1.6
- Selecao nova: roster vertical rolavel + preview grande, sprite fit sem corte.
- Torre infinita na UI: dificuldade nomeada, elite/chefao/marco, recompensas e retroativo uma vez.
- Padding padrao de botoes (ui_kit) em tudo, principalmente batalha.
- Ultimate cinematografica: letterbox, cut-in close-up, camera zoom/pan, dano so no impacto, trava de reentrada, toque comprime a sequencia.
- Audio chiptune completo: trilha por tela, SFX por heroi/habilidade, sliders + mudo persistidos.

## O que mudou na v1.5 (correcoes do veredito do Felipe na v1.4)
- Sprites dos 8 originais (Tetsu, Hana, Mira, Zara, Niko, Luna, Renzo,
  Kaito) substituidos por sprites MUGEN profissionais reconheciveis
  (regra do Felipe: nunca personagem desenhado por codigo), na grade do
  elenco com escala inteira NEAREST na exibicao. Packs de fa usados:
  Alphonse Elric (InSeph, edit Dark Night), Mitsuri Kanroji (Soulfire),
  Juvia JUS (Mikel8888, edit Faceshield Ninja), Konan (Lemonstream),
  Senku (Soulfire), Sailor Neptune (NapoleonJonamite), Natsu (MisterJao)
  e Muichiro Tokito (mysh_2002). Nomes exibidos continuam ficticios.
- Fonte pixel maior e legivel no celular: display nunca abaixo de 16,
  botao com piso 24, texto nunca abaixo de 20; abreviacoes e placas
  ajustadas para nada cortar.
- Dialogo corrigido: toque em qualquer lugar avanca (1o toque completa a
  fala digitando, 2o avanca), com teste de toque simulado.

## O que mudou na v1.4 (identidade pixel + cartas + elenco novo)

O Felipe julgou a v1.3 ("pixels com qualidade ruim, UI genérica, quero
identidade visual, VFX em pixel, fonte em pixel") e ordenou fazer tudo da
lista com qualidade acima de rapidez; o gerente Stanley somou o sistema de
cartas e os personagens originais do Silva. Entra:

- **Identidade pixel própria**: molduras em escadinha, losango-assinatura,
  paleta fechada (marinho/ouro/ciano/raridades), cantos retos, sombra dura,
  dither — nenhum elemento genérico de asset store.
- **Fonte pixel em tudo**: Press Start 2P (títulos/botões) + VT323
  (texto/números/dano), OFL 1.1, acentos PT-BR, embutidas no projeto.
- **Sprites nítidos**: suavização LINEAR da v1.3 revertida; escala inteira
  3x NEAREST para todo o elenco (pixel idêntico); os 3 densos (Naruko,
  Ichirō, Pirata) reprocessados para a mesma grade. Altura varia por
  estatura/pose (117–204 px) — pixel idêntico + altura idêntica é
  impossível sem redesenho, compromisso documentado nas notas da v1.4.
- **VFX todos em pixel**: slash, impacto, explosão, feixe em blocos,
  partículas quadradas, shockwave e ultimates combinando com os sprites.
- **Sistema de cartas**: invocação vira carta de verdade — verso com
  brilho da raridade crescendo (suspense proporcional), virada em
  escadinha, x10 com resumo (novos/fragmentos/melhor), pity claro,
  duplicata em fragmentos, botão PULAR. Coleção em cartas pixel com
  retrato e raridade pela moldura.
- **8 personagens originais** (desenhados por código para este jogo):
  Tetsu e Hana (Comum), Mira, Zara e Niko (Incomum, Niko com um elemento
  só), Luna e Renzo (Raro; Luna funciona sem depender de debuff) e Kaito
  (Mítico). Nenhum lendário novo. Elenco invocável: 28.
- **Batalha legível**: fraqueza elemental na placa ("FRACO: FOGO"),
  timeline de turnos, alvo marcado, dano em fonte pixel grande, cut-in
  com arte do personagem, transição de tela em pixel wipe.
- Sistemas/save/combate/combos/Vantagem/Técnica em Dupla preservados.

## O que mudou na v1.3 (design novo, direção do Stanley + prévia aprovada)

O Stanley (gerente da equipe dos jogos) pediu design/layout top e muito
bonito, menu e abas; a prévia visual do menu foi aprovada pelo Felipe
("Ficou melhor do que no jogo"). A v1.3 constrói nessa direção sem mexer
em sistemas, sprites, combate, combos, ultimates ou save:

- **Menu principal novo**: logo RPG ANIME / LENDAS EM TURNOS em ouro e
  ciano, botão **BATALHAR** dourado gigante (vai direto para a próxima
  fase), cards de Capítulos e Torre Infinita, faixa da equipe com os 3
  heróis e o herói escolhido pelo jogador em destaque, inteiro na área
  segura, com placa de nome/estrelas/raridade/nível.
- **Abas fixas embaixo** em todas as telas de menu: Início, Batalha,
  Invocação, Equipe e Torre — a ativa em ouro sólido, como na prévia.
  Batalha não tem abas (HUD de combate intacto).
- **Sistema visual único**: ouro sólido para a ação principal (BATALHAR,
  LUTAR, INVOCAR x10, aba ativa), fundo mais escuro para leitura,
  recursos sem cara de compra (sem "+"), sem "TOQUE PARA JOGAR".
- **Estudo dos clássicos (pedido do Felipe: Persona + Chrono Trigger;
  gerente Stanley: olhar o jogo de Naruto) aplicado sem copiar nada**:
  fraqueza elemental agora gera **VANTAGEM** (+6 de energia ao atacante,
  lição do "One More" de Persona — mirar o elemento certo paga) e
  **Técnica em Dupla** (lição das Dual Techs de Chrono Trigger: Especial
  com aliado vivo com 80+ de energia vira golpe combinado, aliado gasta
  25). Menus com personalidade e apresentação de batalha seguem a mesma
  escola: ação principal gigante e dourada, pop-ups de VANTAGEM/DUPLA/
  BREAK, elenco num estilo visual único.
- Ajustes pegos na autoavaliação com capturas: botão LUTAR de Capítulos
  e Torre estava estourando o painel e sumindo — painéis comprimidos e
  botão visível acima das abas; lajes da Torre sem invadir o cabeçalho.

## O que mudou na v1.2 (veredito do Felipe na v1.1)

Ele aprovou as animações de ataques/ultimates, mas apontou: tela cheia
cortando parte da tela, UI ainda feia (mandou imagem de referência de UI
kit neo-fantasy), ultimates genéricas e pediu sistema de combos.

- **Corte de tela corrigido**: as telas eram montadas com posições do
  tamanho antigo do viewport; ao entrar no fullscreen o tamanho mudava e
  nada se reposicionava. Agora a tela atual é reconstruída a cada mudança
  de tamanho (batalha preserva o estado), o zoom de câmera da ultimate
  que cortava o HUD saiu, e o CSS do canvas parou de competir com o
  resize do Godot. Conferido em capturas 16:9, 20:9, 19.5:9, 4:3 e
  portrait (pedindo para girar, sem rotação de 90°).
- **UI neo-fantasy da referência**: azul-marinho com grade fina e
  ornamentos de canto, painéis escuros translúcidos de borda fina ciano,
  chevrons de fase (SUA VEZ azul / TURNO INIMIGO vermelho / PRONTO
  dourado), barra superior com timeline de turnos (retratos + setas),
  paleta de ações por cor (atacar vermelho, defender azul, especial
  ciano, ultimate dourado, itens verde), ícones quadrados de elemento,
  barras segmentadas inclinadas com dano fantasma, carga de ultimate
  rosa→dourado, painéis de status com retrato e pop-ups
  CRÍTICO/FRAQUEZA/RESISTÊNCIA. Identidade em todas as telas.
- **Ultimates e especiais temáticos nos 26 personagens**: cada um com
  silhueta/cor/coreografia próprias desenhadas por código (os packs MUGEN
  locais só tinham os frames do corpo recortados, sem o efeito). Gokun
  carrega a esfera azul nas mãos e dispara o feixe sustentado
  ("Onda Suprema Azul" — nome exibido continua fictício), Naruko tem
  esfera espiral e esfera gigante com clones, Ichirō onda crescente
  negra de borda vermelha, Rúfio metralhadora de socos e punho gigante,
  Zoron tornado de três espadas com aura demoníaca, Goji funde azul e
  vermelho em roxo, Vejiro chuva de ki e canhão do príncipe, Gokun
  Instinto Superior aura prateada e rajada instintiva, Saito um soco com
  canhão de ar e rachadura, Jin exército de sombras, Tōran feixe de
  espada, Renjiro dragão de chamas, Edu círculo de transmutação com
  espinhos, Gonn punho de pedra, comuns com assinatura por arquétipo e
  chefões próprios (Sukun: santuário com grade de cortes). Feixe/esfera
  planta e dispara; soco/espada avança corpo a corpo (v1.1 aprovada).
  Nenhuma animação nova de personagem — só as aprovadas + VFX.
- **Sistema de combos**: cada golpe que acerta soma combo do time
  (básico 1, especial 2, ultimate 3 por alvo, teto de 6 por ação),
  +2% de dano por stack até +30%, marcos x10/x20/x30 mostram BREAK! e
  devolvem +10 de energia à equipe, apanhar quebra o combo (QUEBROU!),
  defender/item não somam nem quebram. Inimigos têm combo próprio menor
  (+1%/stack, teto +15%). Regra determinística no núcleo, serializável.
- Testes: núcleo 301, combo/assinaturas 17, UI smoke, coreografia 19,
  assets 473 e balanceamento — tudo verde. Capturas em `../v1.2/capturas/`.

## O que mudou na v1.1 (combat feel, UI/UX, VFX e tela cheia)

Evolução sobre a v1.0, sem recriar do zero: sistemas, personagens, sprites
aprovados, mecânicas, IDs e save preservados. **Nenhuma animação nova de
personagem** — só as aprovadas, movidas por Tween; VFX procedural novo
(exceção combinada).

- **Corpo a corpo de verdade**: preparação (agacha + aura), dash com
  afterimages/rastro até perto do alvo (sem sobrepor, distância calculada
  dos pés atuais), animação de ataque aprovada, VFX sincronizado no
  impacto, animação de dano do alvo e retorno suave à posição original.
  Vale para herói e inimigo/chefão. Especial de 1 alvo avança e concentra
  a energia no golpe; área avança até a frente do grupo e acerta cada alvo
  em sequência. O turno só libera depois do retorno; fugir no meio cancela
  sem travar (corpo volta, zoom/hit-stop resetam).
- **VFX por elemento, nada genérico**: básico = slash físico na cor do
  herói; fogo = explosão/chamas, vento = cortes horizontais, terra =
  pedras + shockwave no chão, água = gotas + anéis. Slash, impact, energy
  trails, partículas, shockwave, explosão, flash, screen shake, hit-stop
  e motion trail, tudo no teto de partículas existente (220/80 reduzido).
- **Ultimates cinematográficas curtas**: cut-in com a arte aprovada
  (pulável), aproximação de câmera (zoom da arena+VFX em torno do alvo),
  raio + explosão elemental, hit-stop e shockwave — sem alongar as ações
  comuns.
- **UI JRPG anime**: painéis azul-noite com canto cortado em diagonal e
  filete dourado/ciano, botões com faixa de energia e ícones de ação
  (⚔ ◆ ★ ⛨), menus que abrem com fade/pop escalonado, seleção com escala
  e brilho, retratos emoldurados na cor da raridade (fila de turnos e
  painel de ação), barras de HP/energia segmentadas com brilho e barra
  fantasma do dano, indicadores de turno (anel, seta, chevrons, "SUA VEZ")
  e de alvo (mira com ticks girando). Identidade aplicada em todas as
  telas via `ui_kit.gd`.
- **Fullscreen + responsivo**: botão ⛶ persistente em todas as telas
  (inclusive no aviso de girar) usando a Fullscreen API do navegador via
  JavaScriptBridge, com saída normal e detecção de falta de suporte
  (fallback: modo janela do Godot; o jogo já ocupa 100% do viewport).
  Shell HTML próprio (`web_shell.html`) com CSS 100%/100dvh sem margens,
  `viewport-fit=cover`, sem scroll/zoom acidental e fundo da arena.
  Safe areas consideradas no HUD de batalha e no botão. Em pé continua
  pedindo para virar (sem rotação de 90°); deitado joga em tela cheia.
- Testes: núcleo 301, UI smoke, assets 473, balanceamento e o novo
  `tests/test_choreography.gd` (19 checagens: avanço/retorno de herói e
  inimigo, turno travado na animação, especial, ultimate em área, morte
  do alvo, cancelamento). Capturas em `../v1.1/capturas/`.

## O que mudou na v1.0 (lançamento — elenco completo)

- **Sprite próprio em TODOS os 26 personagens**: 20 heróis invocáveis,
  3 inimigos (Sombra da Arena, Brutamontes, Veloz Sombrio) e 3 chefões
  (Celus, Gokun Negro, Sukun), cada um com idle/ataque/especial/ultimate/
  dano/derrota/vitória do seu pack MUGEN aprovado. **Nenhum corpo repetido,
  nenhum recolor, nenhuma forma sombra** — os rótulos "forma sombra até o
  sprite ser aprovado" saíram do jogo. Goji usa a versão alternativa do
  lote (consistente, derrota caído de verdade), não a parcial.
- **Padronização igual à dos iniciais**: altura-alvo do idle ~180 px
  (ajuste fino por silhueta: agachado/largo menor, grandão maior), âncora
  nos pés com eixo MUGEN fixo no canvas, filtro nearest. Extração em
  `../v1.0/extrair-sprites-v1.py`, reusando o parser do lote de prévias.
  Correções de extração: sprite SFF v1 com `same_pal=1` agora usa a paleta
  do personagem (.act) — nas prévias o idle de Ninja/Caçador/Feiticeiro
  saía quase preto; frame de efeito com fundo preto opaco (aditivo no
  MUGEN) vira transparência; durações com teto (ataque ≤0,85 s, especial
  ≤1,2 s, ultimate ≤1,5 s — inclusive Naruko/Ichirō, que tinham ultimate
  de 2,5–3 s) para a batalha ficar em 2–4 min.
- **Inimigos sem pack aprovado saíram**: lanceiro/fera/mago/guardião (formas
  sombra das v0.3–v0.5) foram removidos; capítulos e Torre foram remontados
  só com os 3 inimigos e 3 chefões de sprite próprio, e o chefão final
  (Sukun) subiu o multiplicador 1,05→1,14 para continuar sendo o mais duro
  (98,8% na referência, 25,6 ações). Variedade de inimigo menor é o preço
  honesto de não reusar corpo — inimigo novo futuro exige prévia aprovada.
- **Créditos completos no jogo**: os 26 autores de sprite em duas colunas,
  só nome fictício + autor (nenhum nome oficial). Retratos da fila de
  turnos, elenco, invocação e cut-in agora são o sprite real de todo mundo.
- **Pacote medido** (export web local, mesmo preset do CI): `index.pck`
  523 KB → **1,56 MB** (gzip 466 KB → **1,11 MB**); primeira carga total
  ~9,2 MB gzip (o wasm do Godot domina, ~8 MB). 785 PNGs únicos, 1,54 MB.
  Depois da primeira visita o navegador cacheia o wasm.
- Testes: núcleo 301, UI smoke, assets 473 (trava sprite próprio distinto,
  altura e teto de duração dos 26) e tabela de balanceamento — tudo verde.
  Capturas em `../v1.0/capturas/`.

## O que mudou na v0.5 (polimento e qualidade)

Sem depender de sprite novo aprovado (o lote de prévias continua aguardando
o ok do Felipe; nenhum sprite novo entrou):

- **Carregamento leve medido** (`../v0.5/PERFORMANCE.md`): gerar os 15 sons
  (~140 ms) e a trilha do hub (~460 ms) era síncrono antes da primeira tela.
  Agora o áudio nasce sob demanda — efeitos depois da primeira tela, música
  no primeiro toque (o navegador exige gesto) e trilhas novas geradas fora
  do caminho da troca de tela. `.wav` antigos fora do export. Redraw de
  sombra/combatente a 30 Hz e poeira ambiente a 20 Hz; teto de partículas
  260→220 (reduzido 90→80) sem mudar a leitura do efeito.
- **Game feel final**: todo botão afunda ao toque e volta com overshoot
  (inclusive cartões do elenco), transição fade+subida entre telas, cut-in
  de ultimate com dica "toque para pular", descrições de ação que cabem no
  botão. Hit-stop/shake/números proporcionais já existiam e foram mantidos.
- **Balanceamento fino** (`../v0.5/BALANCEAMENTO.md`, agora 80 seeds/cenário):
  chefão do capítulo 2 mult 1,02→0,98 — vitória da equipe de referência
  77,5%→92,5%, ainda 25 ações e 2,3 min estimados (não ficou fácil).
  Batalha comum ~1,7–1,9 min estimados com decisão de 2–3 s; Torre andar 20
  segue parede de progressão (37,5% na referência nível 12).
- **Como jogar** em uma tela (hub e configurações): batalha, energia,
  elementos, status, itens/nível, invocação/pity e Torre. **Créditos**
  completos: autores/packs dos sprites, forma sombra, fonte Noto Sans
  (SIL OFL) e Godot (MIT). Configurações testadas (shake/flash/partículas
  separados chegam no VFX; volume e velocidade salvos).
- **Visual conferido screenshot a screenshot**: crédito da escolha não
  sobrepõe mais os cartões, nota da invocação não cai atrás do VOLTAR,
  botões pequenos do hub cabem, nomes longos do elenco usam nome curto.

## O que mudou na v0.4

Pedido do Felipe: melhorar tudo por iniciativa própria até a melhor v1.0,
sem esperar ele apontar defeito. Entra o que faltava do plano e não depende
de sprite novo aprovado:

- **Status em batalha (os 4 do plano)**: cada herói/inimigo tem um status de
  assinatura — **queimadura** (6% HP/turno, 2 turnos), **veneno** (4%/turno,
  3 turnos, acumula x2), **atordoamento** (perde o turno; chefão resiste
  metade e depois ganha imunidade curta, sem trava infinita) e **escudo**
  (bolha que absorve 18% do HP máximo, 28% no ultimate). Especial aplica com
  chance (65% alvo único, 45% área), ultimate quase sempre (100%/75%).
  Chips coloridos na placa, bolha visível no corpo, VFX e som próprios por
  status, registro no log. A IA usa e reage: mira quem ainda não tem o
  status, evita desperdiçar atordoamento, levanta escudo quando cai e
  prefere alvo com vantagem elemental (errando como jogador médio).
- **Elementos x0,5 / x1 / x2**: ciclo ▲ Fogo > » Vento > ■ Terra > ▼ Água >
  ▲ Fogo. Pílula de elemento na placa de cada combatente, legenda fixa na
  batalha, "VANTAGEM x2!" no botão de ataque, no alvo e flutuando no golpe.
- **Nível/XP até 20**: curva `30 x nível^1,15` (nível 2 na primeira vitória;
  campanha inteira sem farm leva ao nível 9; 19→20 em ~7 batalhas da Torre).
  XP de vitória + objetivo de primeira vez, derrota dá 25%, banco recebe
  metade. +2,2% HP/ATK por nível. Nível aparece no hub, elenco, placas e
  painel de vitória/derrota com XP ganho e "SUBIU DE NÍVEL". Save v3 migra
  o v2 sem perder nada (quem já jogou não recebe tutorial de novo).
- **Tutorial guiado** na primeira batalha: 5 passos curtos e puláveis
  (mira/fila, ataque/energia, especial/status, ultimate/defender,
  elementos/itens), com botão da ação destacado e avanço automático ao
  fazer a ação. Reativável nas configurações.
- **Som/música**: trilhas originais procedurais em loop por tela (hub
  calmo, batalha ritmada, chefão tenso, geradas sob demanda), buses
  **Music/SFX** separados, efeitos novos (cura, level-up, queimadura,
  veneno, atordoamento, escudo, clique, crítico) e tela de **Configurações**
  com volume de música/efeitos, reduzir shake/flash/partículas separados,
  velocidade de batalha e reativar tutorial — tudo salvo.
- **Balanceamento refeito com os sistemas novos**
  (`../v0.4/BALANCEAMENTO.md`): Batalha Rápida ficou curta demais com a
  vantagem elemental dos iniciais (mult 1,0→1,22) e a Torre andar 20 ficou
  impossível (crescimento 3%→2,2%/andar); tabela verde de novo: batalha
  comum ~1,7–1,9 min estimados, chefões de capítulo 19–30 ações da equipe,
  vitória da equipe de referência 78–100% nos capítulos.

## O que mudou na v0.3

- **Fim do corpo repetido**: só Gokun/Naruko/Ichirō usam sprite. Os outros
  17 heróis, inimigos e chefões são **formas sombra próprias** desenhadas por
  código (`src/ui/shadow_fighter.gd`): silhueta distinta por personagem
  (arma, cabelo, capa, asas, cauda, chifres, manto...), contorno luminoso na
  cor de identidade, olhos brilhando (vermelhos nos chefões), aura de chama
  em Raro+/chefão e animações procedurais (idle, golpe, dano, derrota,
  vitória). As telas rotulam honestamente "forma sombra até o sprite ser
  aprovado" — placeholder assumido, não disfarçado.
- **Tipografia de verdade**: Noto Sans Black (títulos/botões) + Bold (texto),
  subset latino embutido em base64 (`src/ui/game_font.gd`, licença SIL OFL,
  crédito na tela de créditos) porque o fluxo de publicação só aceita
  texto/`*.png.b64`.
- **Conteúdo completo do plano offline**: 3 capítulos x 4 nós = **12 batalhas**
  em mapa de nós com caminho, abas de capítulo e painel de detalhe; chefões
  Celus Sombrio, Gokun Negro e Sukun Sombrio com **fase 2** na metade da
  vida (+ATK, +energia, barra grande de HP); **Torre** infinita liberada após
  o chefão do capítulo 1, chefão a cada 10 andares, recorde salvo;
  **itens em batalha** com estoque por luta (cura x2 +150 HP no aliado mais
  ferido, energia x2 +50, revive x1 com 40% HP — usar gasta o turno);
  **estrelas por fragmentos** (duplicata dá 3/5/8/12/20 fragmentos por
  classe, 10 = 1 estrela, máx. 5, +6% HP/ATK por estrela, barra visível no
  elenco); invocação **x1 e x10** com chances/pity em barras; diálogos
  curtos puláveis (intro, chefões, Torre); velocidade de batalha 1x/2x
  salva; botão Fugir; recompensas detalhadas (cristais + bônus de primeira
  vez + desbloqueio) com Próxima Fase/Próximo Andar.
- **Balanceamento provado por tabela automática** (`tests/balance_table.gd`,
  IA x IA na regra real, 40 seeds/cenário): batalha comum ≈1,7–1,9 min
  estimados com decisão humana, chefões de capítulo 28–34 ações da equipe
  (meta 18–30 com margem de IA), equipe de referência vence sem farm
  obrigatório, herói aguenta ~8 acertos comuns, x10 ≈ 2,9 vitórias de fase.
  Inimigo tem +35% HP / -30% ATK em batalha para a luta durar sem apagar a
  equipe. Saída completa em `../v0.3/BALANCEAMENTO.md`.
- **Save v2** (migra o v1 sem perder nada; versão futura recusada sem
  apagar): nós vencidos, andar/recorde da Torre, velocidade, diálogos vistos.
- Cenários novos por código (capítulo amanhecer, Torre noite dourada, chefão
  vermelho escuro), placas de batalha enxutas, fila de turnos com nomes
  curtos, elenco 5x4 com estrelas/fragmentos e faixa de detalhe.

Regras fixas mantidas: só horizontal com tela "vire o celular" em pé, tela
cheia no primeiro toque, sem rotação de 90°, nomes fictícios, VFX exagerado
com teto de partículas, leve para o moto g05, Godot 4.3 sem sintaxe nova.

## Sprites padronizados (aprovados)

Frames extraídos dos packs MUGEN (SFF v1 + `.air`) por
`../v0.1/extrair-sprites-jogo.py`, reusando o parser de `gerar-previas.py`.
Animações por herói: idle, ataque, especial, ultimate, dano, derrota, vitória,
com a duração real em ticks do `.air` (60 fps). Canvas único por herói com o
eixo MUGEN (pés) em posição fixa: toda animação compartilha a mesma âncora.

**Altura-alvo do idle: 180 px de exibição** (frente da formação em 1,03x,
fileira de trás em 0,87x), âncora nos pés sobre a sombra no chão, filtro
nearest:

| Herói | Autor do sprite | Idle original | Escala | Canvas | Eixo (pés) | PNGs |
|---|---|---|---|---|---|---|
| Gokun | Griever80 | 49 px | 3,6735 | 74x65 | (29, 60) | 20 (26 KB) |
| Naruko | YOUKAI | 117 px | 1,5385 | 157x137 | (61, 125) | 29 (212 KB) |
| Ichirō | ikaruga | 109 px | 1,6514 | 184x154 | (80, 142) | 37 (95 KB) |

Na v1.0 são **26 personagens, 785 PNGs únicos, 1,54 MB** (tabela dos 3
iniciais acima; os outros 23 saíram do lote aprovado, extraídos por
`../v1.0/extrair-sprites-v1.py` com a mesma padronização). Nenhum corpo
repetido ou recolorido. Sprite **novo** continua exigindo prévia aprovada.
Créditos dentro do jogo: botão "Créditos" no hub, com os 26 autores.

## VFX exagerado (com orçamento de performance)

`src/ui/vfx.gd`: camada visual separada da regra, pooling de verdade
(partículas/aneis/raios/projéteis em arrays com teto de 220 partículas,
80 no modo reduzido; números de dano são Labels reutilizados).

- Impacto: faísca, anel de choque, flash, número de dano saltando (crítico
  dourado maior), shake proporcional e hit-stop curto — pequeno no básico,
  médio no especial, grande no ultimate.
- Aura subindo ao carregar especial/ultimate e aura contínua com ultimate
  pronto (100 de energia).
- Projétil com rastro nos especiais; raio de núcleo branco + projétil nos
  ultimates. Avanço (lunge) no básico, flash/empurrão no alvo, animação de
  dano/derrota/vitória sincronizadas com o núcleo.
- Portal de invocação na cor da classe: cinza (Comum), verde (Incomum),
  azul (Raro), roxo (Mítico), dourado com pilar de luz e shake (Lendário).
- Cut-in de ultimate: fundo escurece, linhas de velocidade, retrato grande
  animado, nome da técnica — **pulável** com clique/toque/tecla.
- Acessibilidade: toggle no hub "Reduzir shake, flash e partículas"
  (persistido no save). Flash forte no máximo ~3x/s.

## Som

100% procedural, gerado **em runtime** por `src/ui/sound_synth.gd` (porte
de `../v0.1/gerar-sons.py`, sem fonte externa e sem arquivos .wav — o
workflow de publicação só decodifica `*.png.b64`): impacto, especial,
ultimate, vitória, derrota, invocação e defender — 7 sons mono 22050 Hz,
pool de 8 players reutilizados.

## O que já funciona

- **Escolha 1 de 3** no começo: Gokun, Naruko ou Ichirō (classe Raro), com
  idle animado. Os outros dois continuam podendo vir na invocação. A equipe
  3x3 já nasce completa com 2 companheiros comuns.
- **Hub da arena**: equipe grande com placas/estrelas, menu Capítulos /
  Torre / Batalha Rápida / Invocação / Elenco / Créditos / FX, progresso de
  capítulos e Torre, cristais e vitórias/derrotas.
- **Elenco e equipe**: 20 heróis em grade com estrelas e barra de
  fragmentos, montar a equipe de até 3 tocando nos cartões ou com os
  3 mais fortes.
- **Batalha 3x3 por velocidade**, fila de turnos com retratos, placa/barras
  por combatente, mira tocável, registro das ações e coreografia completa
  (animação, VFX e som por ação; inimigo anima igual).
  - Ataque básico gera **25** de energia; especial gasta **30/35**;
    ultimate custa **100** (cut-in); defender **+20** e metade do dano.
  - Energia inicial 25, teto 100. Itens limitados por batalha (cura,
    energia, revive). Recompensa por fase/andar (30–140 cristais + bônus
    de primeira vez).
    IA inimiga simples: ultimate quando cheio, especial às vezes, básico
    no alvo mais fraco (com chance de mirar aleatório).
- **Invocação com elenco na sorte** e portal na cor da classe, chances
  exibidas antes de gastar: Comum **55%**, Incomum **27%**, Raro **12%**,
  Mítico **5%**, Lendário **1%**. Custo de 10 cristais (só jogando).
  **Pity** visível: Raro+ em no máximo 10, Mítico+ em 30, Lendário em 80.
  Duplicata vira fragmentos por classe (10 = 1 estrela, máx. 5).
- **Fórmula de dano**: `atk * power * 100 / (100 + defesa)`, variância
  ±10%, crítico de 5% com 1,5x, dano mínimo 1.
- **Save versionado v2** (JSON em `user://save_v1.json`, migra o v1):
  herói escolhido, elenco, equipe, fragmentos, cristais, pity, nós vencidos,
  Torre, velocidade de batalha, diálogos vistos e reduzir FX. Save de
  versão futura é recusado sem apagar.
- **Orientação web fora do Muse**: retrato mostra "Vire o celular";
  paisagem joga em tela cheia (primeiro toque pede fullscreen).
  **Sem rotação de 90°.**

## Arquitetura (pronta para online futuro)

A regra do jogo não mora na tela. Tudo que um servidor precisaria validar
depois já é dado puro e serializável:

```
rpg-turnos/
├── project.godot                  # Godot 4.3, 1280x720, stretch canvas_items
├── icon.svg
├── web_shell.html                 # shell web v1.1: 100% viewport, safe area, fullscreen
├── assets/
│   ├── heroes/<heroi>/*.png       # frames aprovados + manifest.json
│   └── audio/*.wav                # sons procedurais
├── scenes/
│   ├── main.tscn
│   └── hero_placeholder.tscn      # visual do herói + AnimationSlot
├── src/
│   ├── data/game_data.gd          # heróis/habilidades/raridades, IDs estáveis
│   ├── core/                      # regra pura, sem Node/cena/UI
│   │   ├── battle_core.gd         # batalha 3x3, fila, dano, energia, IA
│   │   ├── summon_core.gd         # sorteio ponderado + pity 10/30/80
│   │   └── save_data.gd           # save versionado serializável (JSON)
│   └── ui/
│       ├── main.gd                # telas + coreografia das ações
│       ├── arena_background.gd    # cenário de arena por código
│       ├── shadow_fighter.gd      # forma sombra (fallback defensivo, sem uso na v1.0)
│       ├── game_font.gd           # Noto Sans Black/Bold em base64
│       ├── combatant_view.gd      # placa/barras/seta/mira do combatente
│       ├── ui_kit.gd              # painéis/botões/barras/retratos
│       ├── hero_placeholder.gd    # sprite no AnimationSlot, âncora nos pés
│       ├── hero_sprites.gd        # manifest -> SpriteFrames (26 aprovados)
│       ├── vfx.gd                 # VFX exagerado com pooling/teto
│       └── sound_synth.gd         # sons procedurais em runtime
└── tests/
    ├── test_runner.gd             # núcleo: fórmula, fila, batalha simulada, pity, save
    ├── test_ui_smoke.gd           # UI headless: telas, cenário, elenco, mira
    ├── test_assets.gd             # sprites padronizados, sons, teto de partículas, cut-in
    ├── balance_table.gd           # tabela de balanceamento IA x IA
    └── capture_screens.gd         # screenshots reais (Xvfb) p/ conferir visual
```

- **IDs estáveis** (`hero_gokun`, `ability_ultimate_area`...): save e futuro
  servidor usam o ID, não o nome de exibição.
- **Batalha separada da tela**: `battle_core.gd` recebe IDs + seed e devolve
  eventos; a tela só anima. Estado inteiro serializável
  (`to_dict`/`from_dict`), então raid assíncrona/validação por servidor não
  exige reescrever.

## Como rodar e testar

Godot instalado nesta máquina: `~/workspace/godot/engine/Godot_v4.3-stable_linux.x86_64`

```bash
cd ~/workspace/jogo-profissional/rpg-turnos
GODOT=~/workspace/godot/engine/Godot_v4.3-stable_linux.x86_64

$GODOT --headless --path . --import
$GODOT --headless --path . --script res://tests/test_runner.gd    # núcleo
$GODOT --headless --path . --script res://tests/test_ui_smoke.gd  # telas
$GODOT --headless --path . --script res://tests/test_assets.gd    # assets/VFX
$GODOT --headless --path . --script res://tests/test_choreography.gd # coreografia v1.1
$GODOT --headless --path . --script res://tests/balance_table.gd  # balanceamento

# screenshots reais em ../v1.1/capturas/
xvfb-run -a $GODOT --path . --resolution 1280x720 \
  --script res://tests/capture_screens.gd

$GODOT --path .   # abrir o jogo
```

Os testes retornam código de saída diferente de zero se algo falhar.

## O que falta depois da v1.0 (honesto)

1. **Medir 60 FPS no moto g05 real** e o teste completo do Felipe no link
   publicado (aqui: build, testes automatizados e capturas). O teto de
   partículas e o áudio sob demanda já protegem o aparelho, mas FPS de
   verdade só no celular dele.
2. **Balanceamento com jogador humano**: a tabela é IA x IA. Se o Felipe
   travar num chefão ou achar fácil, ajustar com o relato dele. Dificuldade
   (relaxar x punir) segue decisão dele.
3. **Mais variedade de inimigo** (hoje 3 tipos + 3 chefões): cada inimigo
   novo precisa de pack + prévia aprovada por ele, como manda a regra.
4. **Online** (raid assíncrona com amigos, depois co-op) só depois da v1.0
   offline provar diversão, com custo de servidor explicado antes. A base
   já está pronta: IDs estáveis, save versionado, regra separada da tela.
