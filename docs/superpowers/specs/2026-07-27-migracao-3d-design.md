# Hora do Banho — Migração para 3D

**Data:** 2026-07-27
**Status:** Design aprovado, aguardando plano de implementação
**Engine:** Godot 4.7.1, GDScript

---

## 1. Contexto

O MVP 2D está jogável e validado: a mecânica de perseguição/fuga foi considerada
divertida, que era o risco principal apontado no `prompt-jogo-pega-pega.md`.

Com a mecânica validada, o objetivo agora é o salto de apresentação: visão 3D,
personagens mais elaborados, casa cartunizada e mais cômodos.

Esta spec cobre o design completo. A implementação será fatiada em entregas
menores no plano de implementação.

## 2. Objetivo

Uma versão 3D jogável de "Hora do Banho" com casa térrea de 5-6 cômodos,
personagens e mobília cartunizados, mantendo a versão 2D jogável e intacta como
baseline de comparação.

## 3. Decisões fechadas

| Decisão | Escolha | Motivo |
|---|---|---|
| Origem dos modelos | Packs CC0 (Kenney, Quaternius) | Cartunizados, riggados, uso comercial liberado. Trocáveis por arte própria depois sem mexer em código |
| Câmera | Top-down 3D inclinada (~57°), seguindo o jogador, yaw travado | Preserva a leitura tática que fez o pega-pega funcionar; WASD continua mapeando direto para o mundo |
| Escala da casa | Térrea, 5-6 cômodos | Bem mais rica que o mapa atual sem tornar a partida uma caçada |
| Captura | Mão dada até o banheiro | Faz o banheiro e a planta importarem de verdade |
| Versão 2D | Mantida jogável e **congelada** | Serve de baseline; foi ela que validou a diversão |
| Convivência 2D/3D | Núcleo compartilhado + pacotes de cena separados | Regra de jogo num lugar só, sem abstração prematura entre `Vector2` e `Vector3` |

### Abordagens descartadas

**Abstração completa entre 2D e 3D** (uma IA única com motor de movimento
injetado): `Vector2`/`Vector3`, `NavigationAgent2D`/`3D` e as físicas divergem o
bastante para que a abstração custe mais atrito do que a duplicação que evita.
A IA 3D usa navmesh; a 2D não. Complexidade comprada adiantado.

**Dois jogos independentes** (cada um com seu manager): autoload é global, então
dois `GameManager` disputariam o mesmo espaço, com HUD e menu duplicados e
balanceamento feito em dobro.

## 4. Fora de escopo

- Sobrado / múltiplos andares
- Planta gerada proceduralmente
- Áudio, música, gamepad
- Integração Steam / GodotSteam
- Arte própria (os packs CC0 são placeholders de qualidade)
- Alterar a mecânica da versão 2D

## 5. Arquitetura

O `GameManager` continua sendo o **único autoload** e passa a ser agnóstico de
dimensão. Não contém `Vector2` nem `Vector3`.

```gdscript
enum GameMode { DOIS_D, TRES_D }
start_game(filhos: int, tempo: int, modo: GameMode) -> void
```

O modo resolve o caminho da cena de nível. As regras — cronômetro, contagem,
condições de vitória/derrota, resultado — ficam todas nele.

### Estrutura de arquivos

```
/scenes
  Main.tscn                menu: modo + filhos + tempo
  UI_ConfigMenu.tscn
  UI_HUD.tscn              compartilhado (só texto e barra)
  /2d                      CONGELADO
    Level01.tscn  Player.tscn  Child.tscn
  /3d
    Level3D.tscn  Player3D.tscn  Child3D.tscn
/scripts
  /core
    game_manager.gd        autoload, agnóstico de dimensão
  /2d
    player.gd  child_ai.gd  level_01.gd
  /3d
    player_3d.gd  child_ai_3d.gd  level_3d.gd  camera_rig.gd
  main.gd  hud.gd  config_menu.gd
/assets/models             packs CC0
/tests
  smoke_test.gd            regressão do 2D congelado
  smoke_test_3d.gd         cobertura do 3D
```

### Reuso da contagem

No 3D, "pegar" significa **entregar no banheiro**. A entrega chama o mesmo
`on_child_caught()` que o 2D chama no toque, então a condição de vitória não muda
de forma.

O estado "de mãos dadas" é contagem transitória, exposta só para a HUD. Um filho
rebocado **não** conta como capturado até ser entregue.

### Primitivas antes dos modelos

A casa e os personagens são construídos com `BoxMesh` e `CapsuleMesh` primeiro,
com o visual isolado num nó filho separado da lógica (`Visual` como filho de
`CharacterBody3D`).

Consequências: a jogabilidade 3D fica testável sem depender do download dos
packs, e trocar cápsula por modelo Kenney depois não encosta em código de
movimento ou IA.

## 6. Personagens e mecânica de mão dada

### Máquina de estados do filho

```
SEEKING_EXIT ──(pai perto)──> FLEEING ──(toque)──> HELD
     ^                           ^                   │
     └───────(pai longe)─────────┘                   │
                                 ┌──(se solta)───────┤
                                 │                   │
     ESCAPED <──(porta da rua)   └──> DELIVERED <────┘ (banheiro)
```

- `SEEKING_EXIT` — navega até a porta da rua
- `FLEEING` — amostra pontos navegáveis na direção oposta ao pai/mãe e navega até um deles
- `HELD` — segue o pai/mãe a curta distância; conta na HUD, não na vitória
- `DELIVERED` — entrou na área do banheiro sendo rebocado; chama `on_child_caught()`
- `ESCAPED` — entrou na área da porta da rua; chama `on_child_escaped()`

### Parâmetros

Todos exportados como constantes ajustáveis no editor.

| Parâmetro | Padrão | Motivo |
|---|---|---|
| Filhos simultâneos de mão dada | 2 | Uma mão cada. Temático, e obriga a escolher quem levar |
| Tempo até se soltar | 6 s | Cria pressão para não dar voltas pela casa |
| Imunidade após se soltar | 1,5 s | Evita repegar no mesmo passo e anular a fuga |
| Lentidão por filho rebocado | −12% cada | Risco/recompensa de levar dois de uma vez |
| Tempo padrão de partida (3D) | 120 s | Entregar leva muito mais tempo que encostar |

O "se solta" existe para impedir a estratégia degenerada de juntar todo mundo e
passear tranquilo. Combinado com a lentidão acumulada, levar dois filhos vira uma
aposta: mais eficiente se der certo, desastroso se ambos se soltarem longe do
banheiro.

**Balanceamento é hipótese, não fato.** Estes números saíram do design, não de
partidas. Devem ser tratados como ponto de partida para ajuste jogando.

### Casos de borda

| Situação | Comportamento |
|---|---|
| Encostar num filho já com 2 rebocados | Ignorado; o filho permanece em `FLEEING` |
| Filho em `HELD` passa pela porta da rua | **Não** conta como fuga. O gatilho de escape só vale em `FLEEING` e `SEEKING_EXIT` — senão o pai/mãe faria o filho escapar ao carregá-lo pela porta |
| Filho em `FLEEING` passa pelo banheiro sozinho | Nada acontece; entrega exige estar em `HELD` |
| Tempo acaba com filhos rebocados | Não contam como entregues. Filhos vencem |
| Contagem "restantes" na HUD | `total − entregues`. Um filho rebocado ainda conta como restante |
| Como se pega | Automático ao encostar, sem botão — igual ao 2D |

## 7. Casa, navegação e câmera

### Planta

Corredor central conectando sala, cozinha, dois quartos e banheiro.

Regra de ouro do layout: **banheiro e porta da rua em extremos opostos**. Todo
trajeto de entrega vira uma travessia arriscada pela casa inteira, e a porta que
o jogador precisa defender fica longe do lugar onde ele precisa estar.

Pontos de spawn dos filhos distribuídos por cômodo, no mínimo 6.

### Paredes baixas, sem teto

Altura de ~1,2 m — o pai/mãe passa da metade da parede.

Resolve três problemas de uma vez:
- A câmera inclinada não fica com parede na frente, dispensando código de fade
- O jogador enxerga por cima para onde os filhos correram nos cômodos vizinhos
- É exatamente o visual de casa de boneca cartunizada pedido

Esta é a decisão que mais compra por menos esforço no design todo.

### Navegação

`NavigationRegion3D` assada sobre o piso, com os vãos de porta abertos na malha.
Filhos usam `NavigationAgent3D`.

A fuga deixa de ser vetor cru: o filho amostra pontos navegáveis na direção
oposta ao pai e escolhe um como destino. É o que faz ele contornar um sofá em vez
de tremer contra ele.

O truque atual da IA 2D (raycast + girar 90°) não sobrevive a 5-6 cômodos com
portas e **não** é portado. O 2D continua com ele.

### Câmera

Rig `Node3D` que segue a posição do jogador com suavização, com `Camera3D` num
deslocamento fixo a ~57°. Sem rotação controlada pelo jogador.

O yaw travado é o que permite que WASD continue mapeando direto para as direções
do mundo — o controle validado no 2D não muda.

### Escala

| Elemento | Tamanho |
|---|---|
| Pai/mãe | 1,7 m |
| Filho | 1,0 m |
| Cômodo | ~4 × 4 m |
| Parede | 1,2 m de altura |
| Grid modular | 1 m |

A escala precisa ser fixada **antes** de qualquer modelo entrar, porque define o
tamanho do grid modular e o recorte dos kits.

## 8. Interface

**Menu.** Ganha a escolha de modo (2D / 3D) acima dos sliders existentes. O tempo
padrão sugerido muda conforme o modo: 60 s no 2D, 120 s no 3D.

**HUD.** Além de tempo e entregues/restantes, mostra `De mãos dadas: N/2` com uma
barra de resistência do filho mais próximo de se soltar.

Sem essa barra o "se solta" vira punição aleatória; com ela, vira decisão — dá
para avaliar se corre ao banheiro ou larga e pega outro.

## 9. Tratamento de erros

| Falha | Comportamento |
|---|---|
| Navmesh não assada ou agente sem caminho | Movimento direto degradado em vez de congelar, com aviso no log |
| Filho preso (sem progresso por ~2 s) | Replaneja o destino |
| Modelos ausentes (packs não baixados) | Primitivas são o padrão; modelos entram por cima. O jogo nunca quebra por falta de asset |
| Pontos de spawn insuficientes | Já resolvido pelo `set_active_children()` existente |

## 10. Testes

Ambos os testes rodam headless e retornam código de saída.

```
Godot_console.exe --headless --path <projeto> res://tests/SmokeTest.tscn
```

**`smoke_test.gd` (existente) vira guarda de regressão do 2D congelado.** Se
ficar vermelho, a refatoração do núcleo quebrou o que foi validado. É isso que
torna "congelar o 2D" uma afirmação verificável em vez de uma intenção.

**`smoke_test_3d.gd` (novo)** cobre:

- Navmesh assada, com caminho válido entre cada spawn e a porta da rua
- Toque do pai/mãe levando o filho a `HELD`
- Filho em `HELD` seguindo o pai/mãe
- Entrega no banheiro contando como capturado
- Filho se soltando por timeout e voltando a `FLEEING`
- Imunidade impedindo repegar imediatamente
- Fuga pela porta da rua contando como escapada
- Ambos os modos (2D e 3D) carregando pelo menu

Nota de armadilha, já encontrada no MVP: o nó de teste é destruído se
`end_game()` disparar `change_scene_to_file()` durante o teste. O harness deve
neutralizar isso (ex.: `escape_threshold` alto) antes de exercitar fuga ou
entrega.

## 11. Riscos

| Risco | Mitigação |
|---|---|
| Balanceamento da mão dada não ser divertido | Parâmetros exportados; ajuste jogando. O 2D permanece como baseline de comparação |
| Packs CC0 não terem os modelos esperados | Primitivas mantêm o jogo funcional; modelos são camada opcional |
| Navmesh com portas estreitas travando agentes | Vãos dimensionados com folga; detecção de "preso" com replanejamento |
| Refatoração do núcleo quebrar o 2D | `smoke_test.gd` como guarda de regressão |
| **Projeto sem controle de versão** | Recomendado `git init` antes de começar. Sem ele, não há caminho de volta para o MVP validado |

## 12. Fatiamento sugerido

1. **Núcleo agnóstico** — refatorar `GameManager` para modo, reorganizar pastas, manter `smoke_test.gd` verde
2. **Núcleo 3D jogável** — player, câmera, casa em primitivas, navmesh, IA com `NavigationAgent3D`, captura ainda instantânea
3. **Mão dada** — estado `HELD`, entrega no banheiro, soltar, HUD
4. **Casa completa** — 5-6 cômodos, mobília, spawns por cômodo
5. **Modelos** — trocar primitivas pelos packs CC0, animações de andar/correr

Cada fatia deve terminar jogável e com testes verdes.
