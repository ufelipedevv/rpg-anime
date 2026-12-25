# RPG de Batalha por Turnos (protótipo)

Protótipo jogável feito em **Godot 4** (GDScript): batalha por turnos 3 contra 3
com personagens de anime com nomes fictícios, habilidades especiais, defesa,
energia, críticos e IA inimiga simples.

## Como abrir e jogar

1. Abra o Godot 4 e importe o arquivo `project.godot` desta pasta.
2. Aperte **Play** (F5). A cena principal é `scenes/batalha.tscn`.
3. No seu turno, escolha **Ataque básico**, **Habilidades** ou **Defender**
   e toque no inimigo alvo. Vença derrubando os três inimigos.
4. Também há exportação para Web (preset "Web", single-thread): no editor,
   use *Project > Export > Web*. A pasta `web/` gerada pode ir para qualquer
   hospedagem estática. É um jogo horizontal: em paisagem ele preenche a
   tela; em retrato, o canvas apenas se ajusta à largura, sem girar o jogo.

## Estrutura

- `scenes/batalha.tscn` — cena principal da batalha.
- `scripts/batalha/batalha.gd` — controlador: interface, turnos e animações.
- `scripts/batalha/combate.gd` — lógica pura: ordem dos turnos, dano, IA.
- `scripts/dados/personagens.gd` — dados dos personagens e habilidades.
- `scripts/ui/fundo.gd` — cenário desenhado por código.
- `assets/personagens/<id>/` — sprites (idle, ataque, dano, derrota, especial).

## Como adicionar um personagem

1. Coloque os sprites em `assets/personagens/<id>/` com os nomes
   `<id>_idle.png`, `<id>_ataque.png`, `<id>_dano.png`, `<id>_derrota.png`
   e `<id>_especial.png`.
2. Em `scripts/dados/personagens.gd`, copie um bloco de personagem, troque
   id, nome, atributos e habilidades, e inclua na lista de aliados ou inimigos.
3. Ajuste as posições em `_criar_lutadores()` se mudar a quantidade de lutadores.

## Como adicionar uma habilidade

No bloco do personagem, adicione um item em `habilidades` com `nome`, `custo`
(de energia), `multiplicador` (de dano), `area` (true = atinge todos os
inimigos), `cor` do efeito e `descricao`.
