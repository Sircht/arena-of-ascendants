# Boreas: pacote 3D (modelo, rig e animação)

21/12/2026. Só visual. Dano, recarga, alcance, velocidade e regras não mudaram.

![Frente, costas, lado e câmera de 60 graus](vistas-frente-costas-lado-camera60.png)

![Skills no jogo](resumo-skills.gif)

## Skills reais conferidas no repositório

Lidas em `herois/skills_mag.gd` e `data/balance.json`, bloco `mag`.

| Tecla | Skill no repo | O que ela faz | Bate com o pedido? | Animação |
|---|---|---|---|---|
| Básico | Estilhaço | projétil rápido, 95 de dano, 1 Frio, recarga 0,6 s | sim | `attack`: estocada curta do cajado, impacto em 0,12 s |
| Q | Lança de Gelo | **um** projétil reto, 130 de dano, 2 Frio, recarga 4,5 s | **não** | `q`: planta o passo e estoca de corpo inteiro, impacto em 0,20 s |
| E | Muralha de Gelo | 4 blocos com 280 de vida por 3 s, barra tiro e passagem | sim | `wall`: finca o cajado no chão e a mão esquerda sobe com o gelo, 0,10 s |
| R | Zero Absoluto | zona de gelo por 4 s, começa 0,7 s depois, dá lentidão e Frio | sim (nevasca) | `ult`: ergue o cajado, segura e crava no chão em 0,70 s |
| Shift | Blink | teleporte curto, recarga 7 s | não estava no pedido | `dash`: encolhe e sai em linha |

**Divergência no Q.** O pedido fala em leque de névoa com rachadura no chão. O repo tem uma lança única em linha reta, sem leque e sem rachadura. Animei a lança. O leque seria mudança de gameplay.

O texto do Q também diz que ele "empurra", mas o empurrão no `balance.json` está em 0. Não mexi.

## O que foi feito

- **Modelo:** 13,7 mil triângulos, textura única de 2048 px, corpo de 5,9 cabeças medindo pelo crânio (5,2 contando o volume do cabelo). Mão direita fechada no cabo.
- **Rig:** 38 ossos com os nomes do repo (`hips`, `spine`, `upper_arm.R`...). O cajado tem o osso próprio `staff`, filho de `hand.R`.
- **10 clipes:** `idle`, `run`, `dash`, `attack`, `q`, `wall`, `ult`, `hurt`, `stun`, `die`. Sem caminhada: `walk` aponta para `run`.
- **Ritmo:** carga curta, estalo em 1 ou 2 quadros, pose travada e só depois recolhe.

## Conferências

| O quê | Resultado |
|---|---|
| Suíte completa `ferramentas/testar.gd` | TUDO OK |
| Pé ou cajado abaixo do piso nos quadros gravados | 0 em todos os clipes |
| Folga entre a mão direita e o cabo | 0 em todos os clipes |
| Passada da corrida | clipe mede 115 px/s, `vel_ref` 118 |
| Jogo aberto | Dojo e partida local com a câmera real (32 m, 60 graus) |

O piso e a pegada foram medidos no gerador, antes da física de tecido que o jogo soma por cima.

## Limites que você deve saber

- **Pintura feita por script.** O guia pede textura handpainted sem pintura procedural. As ilhas de UV são orgânicas e as formas foram desenhadas peça a peça, mas em código, não com pincel. Se quiser pincelada de verdade, `boreas_pintura.png` é o arquivo para pintar por cima.
- **Pano na corrida.** No passo mais alto, uma lasca do joelho ainda pode aparecer pelo casaco por 1 ou 2 quadros. Só vi de perto, não na câmera do jogo.
- **Morte branca no jogo.** O clarão branco do golpe não apaga depois que o herói morre: o jogo para de contar esse tempo no morto. Isso está em `main.gd` e não é do Boreas, então não mexi. A morte com as cores certas está em `clipe-die.gif`.
- **Referências.** O sheet estava no Drive como "Boreas - sheet fundo cinza.jpg", e não com o nome `thalion-boreas-sheet-fundo-cinza.jpg`. Nada do Albion foi copiado nem entrou no repo.

## Arquivos

Novos:
- `assets/mag/3d/boreas.glb`, com o `.import`, a textura que o Godot extrai e `boreas_relatorio.json`
- `ferramentas/blender/boreas/`: o gerador (`malha.py`, `pintura.py`, `animacao.py`, `gerar.py`) e a pintura
- `ferramentas/prova_boreas.gd`: abre o jogo e grava as skills
- `docs/provas/boreas/`: este relatório, GIFs e prints

Alterados:
- `data/herois_3d.json`: só o bloco `mag`
- `data/nome_jogador.json`: altura da placa do Boreas, de 2,30 para 2,12, porque o cabelo novo é mais baixo
- `arena3d/heroi_visual_3d.gd`: 2 linhas. Parado, o herói com `terminar_golpe` acaba a recuperação do golpe em vez de cortar. Só o Boreas liga essa opção neste pacote
- `ferramentas/testes/teste_kaykit_herois.gd`: 1 linha. O teste aceita a morte própria (`die`) além da antiga (`kaykit/die`)

O modelo antigo, `thalion.glb`, continua no lugar.

## Como integrar (Muse)

1. Não depende dos pacotes do Nocthar e do Brom. Pode entrar em qualquer ordem. Sugestão: Boreas, Nocthar, Brom.
2. Os três podem trazer as mesmas linhas em `heroi_visual_3d.gd` e `teste_kaykit_herois.gd`. Se der conflito, fique com uma cópia só.
3. Depois do merge, abra o projeto no Godot uma vez para importar o GLB e rode `ferramentas/testar.bat`.
4. Para voltar ao modelo antigo, restaure o bloco `mag` de `data/herois_3d.json` e a altura em `data/nome_jogador.json`.

Para gerar o GLB de novo: `pip install bpy numpy pillow` e `python ferramentas/blender/boreas/gerar.py`.
