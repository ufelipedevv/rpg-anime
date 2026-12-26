# RPG ANIME — Lendas em Turnos (v0.2, reconstrução visual)

Jogo de fã **gratuito, sem monetização**, nomes fictícios. Godot **4.3.stable**
(as skills instaladas miram 4.7/4.8 — aqui não se usa sintaxe/API mais nova).

História básica, como o Felipe pediu: heróis de vários mundos reunidos numa
arena contra chefões cada vez mais fortes. Monte a equipe, fique forte e suba.
Sem lore complicada. O projeto nasce pronto para escalar depois (Torre, raid
assíncrona com amigos, co-op) sem refazer a base — online **não** entra agora.

> **Regra fixa do Felipe:** nenhuma animação de sprite entra no jogo antes de
> ele ver a prévia e aprovar. Os 3 iniciais foram aprovados em 26/12/2026
> ("Padroniza") e estão integrados. VFX foi isentado de aprovação prévia.
> A v0.1 foi publicada em https://ufelipedevv.github.io/rpg-anime/ e o Felipe
> rejeitou o visual ("muito feio, nem tem cenário, layout não dá para entender
> nada"). A v0.2 é a reconstrução visual completa — **publicada em 26/12/2026**.

## O que mudou na v0.2 (visual, núcleo intacto)

O núcleo que funcionava ficou: `battle_core`, `summon_core`, `save_data`,
`game_data` (20 heróis invocáveis em 5 classes 55/27/12/5/1 + pity 10/30/80),
VFX exagerado com teto de partículas e os sprites aprovados dos 3 iniciais.
Nenhum sprite/animação de personagem novo entrou — genéricos e inimigos
continuam recolor dos aprovados, mas agora apresentados como elenco de verdade.

- **Cenário de arena anime desenhado por código** (`src/ui/arena_background.gd`,
  `_draw` estático com geometria pré-computada, sem shader): céu em degradê com
  sol/lua, nuvens, estrelas, montanhas em camadas, pagodes, arquibancada em
  arco com torcida, bandeiras, pilares com braseiros, plataforma de pedra em
  perspectiva com círculo central e emblema, brilho central, vinheta e
  partículas ambiente leves. Aparece em todas as telas, com tom por tela
  (pôr do sol na batalha, entardecer no hub, amanhecer na escolha, noite roxa
  na invocação, azul profundo no elenco). Nada de fundo preto.
- **Batalha que se entende de olhar**: personagens grandes em formação sobre o
  chão (equipe à esquerda, inimigos à direita virados para a esquerda, fileira
  de trás menor/mais alta), sombra sob cada um, placa com nome + classe na cor
  da raridade, barras grossas de HP/energia com número dentro, seta dourada
  animada + anel no chão + "VEZ DE X" de quem age, fila de turnos com retratos
  no topo (primeiro marcado "AGORA"), mira vermelha clara no alvo — **tocar no
  inimigo mira nele** (sem botão "Mirar neste"), painel de ações com 4 botões
  grandes coloridos (tipo, técnica, alvo/custo; "Faltam X de energia" quando
  não dá) e registro em caixa legível de 2 linhas. Vitória/derrota em painel
  sobre a arena, com "Lutar de novo" / "Voltar à arena".
- **Escolha 1 de 3** em cartões grandes: sprite, classe, estilo, HP/ATK/DEF/VEL,
  especial/ultimate e botão de escolher na cor do herói.
- **Hub**: equipe em destaque sobre a arena com nome/classe, cristais,
  vitórias/derrotas, contador de heróis e botões grandes Batalha / Invocação /
  Elenco e Equipe / Créditos.
- **Invocação**: portal na cor da classe, revelação grande do herói (NOVO ou
  duplicata/fragmento) e cartões de chances por classe com os nomes de quem
  pode vir, mais contadores de garantia (pity) legíveis antes de gastar.
- **Elenco e equipe (novo)**: todos os **20 heróis** por classe, do Lendário ao
  Comum — quem o jogador tem aparece colorido (fragmentos indicados), quem
  falta é silhueta com "???". **Equipe montável tocando nos cartões**
  (colocar/tirar, máximo 3, slots no topo) ou pelo botão "3 mais raros".
  Responde o "só tem 3 personagem": dá para ver o elenco inteiro e a sorte.

Regras fixas mantidas: só horizontal com tela "vire o celular" em pé, tela
cheia no primeiro toque, nomes fictícios, VFX exagerado com teto de partículas,
leve para o moto g05 (cenário é `_draw` estático/cacheado; só as partículas
ambiente redesenham), Godot 4.3 sem sintaxe nova.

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
Herói sem pack próprio (genéricos e demais invocáveis) reusa um dos 3
conjuntos com recolor; inimigos da arena reusam com paleta sombria e olham
para a esquerda. Sprite **novo** continua exigindo prévia aprovada.
Créditos dentro do jogo: botão "Créditos dos sprites" no hub (+ linha na
tela de escolha). Fontes/detalhes em `../v0.1/CREDITOS-SPRITES.md`.

## VFX exagerado (com orçamento de performance)

`src/ui/vfx.gd`: camada visual separada da regra, pooling de verdade
(partículas/aneis/raios/projéteis em arrays com teto de 260 partículas,
90 no modo reduzido; números de dano são Labels reutilizados).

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
- **Hub da arena**: equipe sobre o cenário, cristais, vitórias/derrotas,
  contador de heróis, créditos e toggle de redução de FX.
- **Elenco e equipe**: 20 heróis por classe (colorido/silhueta), montar a
  equipe de até 3 tocando nos cartões ou com os 3 mais raros.
- **Batalha 3x3 por velocidade**, fila de turnos com retratos, placa/barras
  por combatente, mira tocável, registro das ações e coreografia completa
  (animação, VFX e som por ação; inimigo anima igual).
  - Ataque básico gera **25** de energia; especial gasta **30/35**;
    ultimate custa **100** (cut-in); defender **+20** e metade do dano.
  - Energia inicial 25, teto 100. Vitória rende **30 cristais**.
    IA inimiga simples: ultimate quando cheio, especial às vezes, básico
    no alvo mais fraco (com chance de mirar aleatório).
- **Invocação com elenco na sorte** e portal na cor da classe, chances
  exibidas antes de gastar: Comum **55%**, Incomum **27%**, Raro **12%**,
  Mítico **5%**, Lendário **1%**. Custo de 10 cristais (só jogando).
  **Pity** visível: Raro+ em no máximo 10, Mítico+ em 30, Lendário em 80.
  Duplicata vira fragmento (10 = 1 estrela, futuro).
- **Fórmula de dano**: `atk * power * 100 / (100 + defesa)`, variância
  ±10%, crítico de 5% com 1,5x, dano mínimo 1.
- **Save versionado** (JSON em `user://save_v1.json`): herói escolhido,
  elenco, equipe, fragmentos, cristais, pity, vitórias/derrotas e a opção
  de reduzir FX. Save de versão futura é recusado sem apagar.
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
│       ├── arena_background.gd    # cenário de arena por código (v0.2)
│       ├── combatant_view.gd      # placa/barras/seta/mira do combatente
│       ├── ui_kit.gd              # painéis/botões/barras/retratos
│       ├── hero_placeholder.gd    # sprite no AnimationSlot, âncora nos pés
│       ├── hero_sprites.gd        # manifest -> SpriteFrames, recolor/sombrio
│       ├── vfx.gd                 # VFX exagerado com pooling/teto
│       └── sound_synth.gd         # sons procedurais em runtime
└── tests/
    ├── test_runner.gd             # núcleo: fórmula, fila, batalha simulada, pity, save
    ├── test_ui_smoke.gd           # UI headless: telas, cenário, elenco, mira
    ├── test_assets.gd             # sprites padronizados, sons, teto de partículas, cut-in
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

# screenshots reais em ../v0.2/capturas/
xvfb-run -a $GODOT --path . --resolution 1280x720 \
  --script res://tests/capture_screens.gd

$GODOT --path .   # abrir o jogo
```

Os testes retornam código de saída diferente de zero se algo falhar.

## O que falta (próximas etapas)

1. **Felipe jogar e aprovar** o visual novo (portão da v0.2) e a
   **publicação** no link — etapa do coordenador, só quando o Felipe mandar.
2. **Sprites próprios** para os demais heróis/inimigos, um por vez, cada um
   só depois da prévia aprovada pelo Felipe (frente separada prepara prévias).
3. **Conteúdo**: fases/Torre com chefões, itens em batalha (IDs reservados),
   estrelas por fragmentos, balanceamento com tabela automática.
4. **Online** (raid assíncrona com amigos) depois da v1.0 offline provar
   diversão, com custo de servidor explicado antes.
