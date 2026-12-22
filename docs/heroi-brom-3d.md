# Brom e Colosso 3D: modelo, rig e animação

Pacote só do Brom. Não muda gameplay, dano, recarga nem regra: é modelo, rig, animação e leitura visual das skills que já existem.
Referências: `Brom - sheet fundo cinza.jpg` (visual), `REFERENCIAS-VISUAIS-ALBION.md` e a prancha (só estilo e proporção, nenhum asset, textura ou modelo copiado).

## Skills reais conferidas
Fonte: `herois/skills_brom.gd` e `data/balance.json`. Onde o pedido e o repositório divergem, **vale o repositório**.

| Tecla | O que o jogo faz | Clipe (Brom / Colosso) | Diverge do resumo? |
|---|---|---|---|
| Básico "Martelada" | 2 golpes: varrida (dano em 0,10 s) e martelada pesada que atordoa (0,14 s) | `attack`, `attack2` / `colosso_attack`, `colosso_attack2` | Não |
| Q "Terremoto" | Crava o martelo no chão, área em volta com lentidão (dano em 0,35 s). **Sem pulo** | `q_terremoto` / `colosso_q_terremoto` | **Sim**: o resumo dizia pulo com impacto |
| E "Rugido" | Ruge: imparável, cura, ganha Fúria, deixa lento em volta. **Sem giro de martelo e sem dano** | `rugido` / `colosso_rugido` | **Sim**: o resumo dizia giro do martelo |
| R "Colosso de Fúria" | Salta no lugar, esmaga (0,45 s) e fica 8 s transformado | `ult_colosso`, depois `colosso_*`, e `colosso_volta` no fim | Não |
| Shift "Avalanche" | Corrida de ombro curta (0,2 s) que empurra | `dash` / `colosso_dash` | Não |

Também: `idle`, `run`, `hurt`, `die`, `stun` nas duas formas. São 22 clipes. Não existe caminhada: o personagem está sempre correndo.

## Como ficou
- **Um GLB só** (`assets/brom/3d/brom.glb`): 13.578 triângulos, 15.479 vértices, 34 ossos, 2 malhas (corpo e martelo), 1 textura de 2048 e 1 mapa de brilho.
- **Transformação sem troca de malha.** Cada peça foi modelada nas duas formas com a mesma topologia. A diferença vira 3 morphs (corpo, braços e martelo, crista) mais a posição dos ossos, tudo gravado nos clipes. Os braços estouram primeiro, no salto; o tronco alcança; a crista rompe na queda. Na volta a brasa apaga, a crista some e o corpo murcha.
- **O Colosso não é escala uniforme**: ombros, braços e martelo crescem quase o dobro, a cabeça cresce só 12%, a postura curva e o martelo passa a arrastar.
- **Altura**: Brom 2,29 m no topo do elmo (2,44 m com chifres). O Colosso passa de 3 m na crista.
- **Mão no cabo**: punho fechado em volta do cabo. O osso `martelo` é filho de `hand.R`, então não flutua. A mão esquerda pega o cabo por IK nos golpes de duas mãos.
- **Pés**: plantados por IK. A passada bate com a velocidade real do herói (108 px/s no Brom e 129 px/s no Colosso, medidas pelo `teste_passada`).
- **Ritmo**: antecipação e recuperação longas. Parado, a recuperação do golpe termina (`terminar_golpe`); andando, a corrida vence.

## Limites conhecidos
- **Antecipação cortada pelo balance.** O básico causa dano em 0,10 s e 0,14 s. A antecipação modelada tem 0,46 s e 0,58 s, e o jogo entra no clipe já no alto do golpe para o impacto cair junto do dano. Ver a antecipação inteira exige mudar o atraso no balance, o que não foi feito.
- **Textura pintada por código**, não à mão: `ferramentas/brom/pintura.py` pinta cada texel a partir da posição, da normal e da sombra do modelo. O guia pede handpainted sem pintura procedural. A leitura é de pintura (volumes largos, luz de cima, quina clara), mas um passe manual sobre o PNG ainda pode melhorar.
- **A splash atual** (`assets/brom/splash_rework.jpg`) mostra outro Brom, moreno, sem elmo e com pano azul. Segui o sheet. A splash não foi tocada.
- O `m.jump` do R não levanta o boneco no 3D; o salto está dentro do clipe.

- **Corpo branco na morte que encerra a rodada.** O jogo para de contar o piscar de dano (`m.flash`) quando o herói morre e a rodada acaba, então o corpo cai todo branco. Isso vem do código da partida e não foi mexido; a queda limpa aparece no GIF de estúdio de `die`.

## Provas
![Vistas](qc-brom-3d/vistas.jpg)
![Skills na partida](qc-brom-3d/skills-no-jogo.gif)
![Brom na partida](qc-brom-3d/no-jogo-brom.jpg)
![Colosso na partida](qc-brom-3d/no-jogo-colosso.jpg)

## Arquivos
Do Brom:
- `assets/brom/3d/brom.glb` e `.import` (este com `remove_immutable_tracks=false`, senão o Godot descarta trilhas paradas da transformação)
- `ferramentas/brom/*.py`: gera o GLB do zero (`python ferramentas/brom/gerar.py`; precisa de numpy, scipy, pillow e bpy)
- `ferramentas/prova_brom.gd`: grava as skills dentro da partida
- `ferramentas/testes/teste_brom_forma.gd`: teste novo da transformação
- `data/herois_3d.json`, só o bloco `brom`

Compartilhados:
- `arena3d/heroi_visual_3d.gd`: Colosso no mesmo modelo (`clipes_colosso`, `golpes_colosso`, `vel_ref_colosso`), brasa que acende com a forma e `terminar_golpe`, desligado por padrão
- `arena3d/aura_corpo_ult.gd`: a casca da aura copia o morph do corpo
- `data/nome_jogador.json`: altura da placa do Brom e do Colosso
- `ferramentas/testar.gd`: chama o teste novo
- `ferramentas/testes/teste_kaykit_herois.gd`: aceita morte própria (`die`) além de `kaykit/die`

Ficam no lugar, sem uso pelo Brom novo: `brom_colosso.glb.b64.txt` e `silhueta_brom_colosso.glb.b64.txt`. O `teste_brom_daiken_aura` exige que existam. O `brom.glb` antigo continua no histórico do Git.

## Integração
1. Não depende de Nocthar nem de Boreas; pode entrar em qualquer ordem.
2. O pacote do Boreas usa as mesmas linhas de `terminar_golpe` e do `teste_kaykit_herois.gd`. Se o Git acusar conflito ali, os dois lados têm o mesmo propósito: fica uma cópia só.
3. Em `data/herois_3d.json` e `data/nome_jogador.json` cada pacote mexe só no seu herói.
4. Depois do merge, abrir o projeto uma vez (ou `godot --headless --import --path .`) e rodar `ferramentas/testar.bat`.
