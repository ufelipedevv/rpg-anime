# RPG ANIME — Lendas em Turnos (v0.5)

Jogo de fã **gratuito, sem monetização**, nomes fictícios. Godot **4.3.stable**
(as skills instaladas miram 4.7/4.8 — aqui não se usa sintaxe/API mais nova).
Publicado em https://ufelipedevv.github.io/rpg-anime/?v=0.5

História básica, como o Felipe pediu: heróis de vários mundos reunidos numa
arena contra chefões cada vez mais fortes. Monte a equipe, fique forte e suba.
Sem lore complicada. O projeto nasce pronto para escalar depois (raid
assíncrona com amigos, co-op) sem refazer a base — online **não** entra agora.

> **Regra fixa do Felipe:** nenhuma animação de sprite entra no jogo antes de
> ele ver a prévia e aprovar. Os 3 iniciais foram aprovados em 26/12/2026
> ("Padroniza"). VFX foi isentado de aprovação prévia. A v0.2 foi rejeitada
> ("layout melhorou mas continua feio, sprites repetidos") — a v0.3 é a
> reconstrução visual + conteúdo.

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

Total: 86 PNGs únicos (frames repetidos removidos/fundidos), 333 KB.
Herói sem sprite aprovado (17 invocáveis, inimigos e chefões) aparece como
**forma sombra própria** (ver v0.3 acima) — nunca mais corpo de herói
recolorido. Sprite **novo** continua exigindo prévia aprovada.
Créditos dentro do jogo: botão "Créditos dos sprites" no hub (+ linha na
tela de escolha). Fontes/detalhes em `../v0.1/CREDITOS-SPRITES.md`.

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
│       ├── shadow_fighter.gd      # forma sombra própria (sem sprite aprovado)
│       ├── game_font.gd           # Noto Sans Black/Bold em base64
│       ├── combatant_view.gd      # placa/barras/seta/mira do combatente
│       ├── ui_kit.gd              # painéis/botões/barras/retratos
│       ├── hero_placeholder.gd    # sprite no AnimationSlot, âncora nos pés
│       ├── hero_sprites.gd        # manifest -> SpriteFrames (só 3 aprovados)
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
$GODOT --headless --path . --script res://tests/balance_table.gd  # balanceamento

# screenshots reais em ../v0.5/capturas/
xvfb-run -a $GODOT --path . --resolution 1280x720 \
  --script res://tests/capture_screens.gd

$GODOT --path .   # abrir o jogo
```

Os testes retornam código de saída diferente de zero se algo falhar.

## O que falta pra v1.0 (honesto)

1. **Sprites próprios** dos 17 heróis + inimigos/chefões — hoje são formas
   sombra honestas. Cada sprite só entra depois da prévia aprovada pelo
   Felipe (frente separada prepara as prévias; Tōran/Rúfio/Goji/Vejiro já
   têm prévia pronta aguardando aprovação).
2. **Medir 60 FPS no moto g05 real** e teste completo do zero no link
   publicado (aqui só deu para verificar build/testes/capturas). O custo de
   abertura foi cortado na v0.5 (áudio sob demanda), mas FPS de verdade só
   no aparelho dele.
3. **Balanceamento fino com jogador humano**: a tabela é IA x IA; o chefão
   do capítulo 2 foi ajustado na v0.5 (92,5% na referência). Se o Felipe
   travar ou achar fácil, ajustar com o relato dele.
4. **Online** (raid assíncrona com amigos) depois da v1.0 offline provar
   diversão, com custo de servidor explicado antes.
