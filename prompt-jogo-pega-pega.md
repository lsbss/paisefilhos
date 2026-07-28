# Prompt para iniciar o projeto no VSCode

> Cole o conteúdo abaixo no chat do Claude Code (ou outro assistente de IA) dentro do VSCode, na pasta vazia onde quer criar o projeto.

---

## PROMPT

Quero criar um jogo 2D chamado (provisoriamente) **"Hora do Banho"**, usando **Godot 4.x** com **GDScript**. O objetivo final é lançar na Steam, mas agora estamos construindo apenas o MVP (versão mínima jogável) para validar a mecânica principal. Você vai me ajudar a criar a estrutura do projeto e implementar o núcleo do jogo passo a passo.

### Conceito do jogo

Um jogo sobre situações do cotidiano entre pais e filhos. Nesta primeira fase:

- O jogador controla **um dos pais** (mãe ou pai), cujo objetivo é levar os filhos até o banheiro (ex: hora do banho).
- Existe uma quantidade **configurável** de filhos (NPCs), por exemplo entre 1 e 6.
- Os filhos tentam **fugir** do pai/mãe e alcançar uma **porta de saída** no mapa.
- É essencialmente um "pega-pega" (tag game) com objetivo e cronômetro.

### Condições de vitória/derrota

- **Pai/mãe vence** se conseguir "pegar" todos os filhos (levá-los ao banheiro) antes do tempo acabar.
- **Filhos vencem** se pelo menos um (ou todos — deixe configurável) alcançar a porta de saída antes do tempo acabar ou antes de serem todos pegos.
- A partida também termina quando o **tempo limite** é atingido (parâmetro configurável, ex: 60–120s).

### Mecânicas principais

1. **Movimentação do pai/mãe (jogador):** teclado (WASD ou setas), movimento 2D top-down (visão de cima), colisão com paredes/móveis do cenário.
2. **IA dos filhos (NPCs):**
   - Comportamento de fuga: quando o pai/mãe está próximo, o filho foge na direção oposta.
   - Quando o pai/mãe está longe, o filho tenta se mover em direção à porta de saída (com alguma variação/aleatoriedade para não parecerem robóticos).
   - Detecção simples de obstáculos para não travarem em quinas/paredes.
3. **Captura:** ao encostar em um filho, o pai/mãe o "pega" (o filho é removido do mapa ou fica "andando de mãos dadas" até o banheiro — decidir na implementação).
4. **Cronômetro** visível na UI, contagem regressiva.
5. **Contador de filhos pegos / restantes** na UI.
6. **Configuração pré-partida:** tela simples para escolher quantidade de filhos e tempo de partida.
7. **Cenário:** um mapa único para o MVP (ex: planta de uma casa simples) com paredes, a porta de saída marcada, e o "banheiro" como destino do pai/mãe.

### Estrutura de projeto desejada

```
/hora-do-banho
  /assets
    /sprites
    /audio
    /fonts
  /scenes
    Main.tscn
    Player.tscn
    Child.tscn
    Level01.tscn
    UI_HUD.tscn
    UI_ConfigMenu.tscn
  /scripts
    player.gd
    child_ai.gd
    game_manager.gd
    hud.gd
    config_menu.gd
  project.godot
```

### O que quero que você faça agora

1. Crie a estrutura de pastas do projeto Godot listada acima.
2. Configure o `project.godot` para um jogo 2D (viewport, input map com WASD/setas).
3. Implemente o script do **Player** (`player.gd`): movimento top-down, animação simples (pode usar placeholders coloridos/retângulos por enquanto), detecção de colisão com filhos.
4. Implemente o script de **IA do filho** (`child_ai.gd`): estado de fuga vs. estado de "indo para a porta", com uma máquina de estados simples (enum: `FLEEING`, `SEEKING_EXIT`, `CAUGHT`).
5. Implemente o **Game Manager** (`game_manager.gd`): controla o cronômetro, quantidade de filhos configurada, verifica condições de vitória/derrota, e troca de cena ao fim da partida.
6. Implemente a **HUD** (`hud.gd`): mostra tempo restante e contador de filhos pegos/restantes.
7. Implemente um **menu de configuração** simples antes da partida (`config_menu.gd`): slider ou input numérico para quantidade de filhos e tempo de partida.
8. Crie um **nível de teste** (`Level01.tscn`) com paredes básicas (usando `TileMap` ou `StaticBody2D` simples), a porta de saída marcada com uma `Area2D`, e pontos de spawn para o pai/mãe e os filhos.
9. Use placeholders visuais simples (retângulos/círculos coloridos com `ColorRect` ou `Polygon2D`) — não precisamos de arte final agora, só a mecânica funcionando.
10. Ao final, me dê instruções de como rodar o projeto no Godot para testar.

Vá implementando por partes (primeiro a estrutura e o player, depois a IA dos filhos, depois o game manager e a UI), explicando brevemente cada arquivo criado, para que eu consiga acompanhar e ajustar conforme necessário.

---

## Observações para você (autor do jogo)

- **Por que Godot:** é gratuito, leve, tem suporte nativo a 2D, exporta para Windows/Mac/Linux e tem plugin oficial (GodotSteam) para integrar com a Steam quando chegar a hora.
- **VSCode:** instale a extensão "godot-tools" no VSCode para autocomplete e debug de GDScript; o Godot precisa estar instalado separadamente (o editor de cenas continua sendo a interface gráfica do Godot, mas os scripts `.gd` podem ser editados 100% no VSCode).
- **Próximos passos após o MVP:** variar o cenário (mais cômodos, obstáculos, itens), adicionar dificuldade progressiva, som/música, suporte a gamepad, e outras "situações do dia a dia" como novos modos de jogo.
- **Sugestão:** valide a diversão da mecânica de perseguição/fuga antes de investir em arte — é o risco principal do projeto.
