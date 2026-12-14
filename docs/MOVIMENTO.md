# Movimento do herói (14/12/2026)

## O que mudou

- **Resposta**: `data/balance.json` → `geral.aceleracao_s` foi de 0,08 para 0,07 s (antes chegava a 90% em 83 ms).
  - O herói chega a 90% da velocidade em 67 ms.
  - Para em 50 ms, deslizando 2 px (0,08 m).
  - O teste `teste_movimento` mede esses números.
- **Para onde o modelo 3D olha** (`arena3d/heroi_visual_3d.gd`, `_virar`):
  - Correndo sem lutar, olha para onde anda. Usa a direção pedida (`sx`/`sy`), não a velocidade com empurrões, que tremia.
  - Em combate, olha para a mira. Combate é atacar, segurar o clique, mirar skill, bloquear ou carregar.
  - Continua olhando para a mira por 0,45 s depois do último golpe (`JANELA_COMBATE`).
  - O giro tem limite de 900 graus/s (1.440 no começo de um golpe). Nunca estala 180 graus num quadro.
  - Os seis heróis usam `virar_para: movimento` em `data/herois_3d.json`.
- **Antes**: com cliques espaçados, o modelo virava para a mira no golpe e voltava para o movimento entre um golpe e outro. Era o "solto no próprio eixo".
  - Medido com `ferramentas/print_movimento.gd` (Valeron correndo com W e clicando a cada 0,5 s).
  - Antes: fora da mira 25 graus em média, máximo 148.
  - Depois: 0 graus.

## Comparação: "W anda para o mouse" × estilo arena de cima

Os dois foram implementados. O primeiro fica em `geral.mover_pela_mira` e vem desligado.

| | Estilo arena de cima (padrão) | W anda para o mouse |
|---|---|---|
| WASD | eixos da tela (W sempre sobe) | W/S frente e trás da mira, A/D de lado |
| Correr com W 1 s e virar a mira para trás 0,3 s para atirar | anda 117 px (4,9 m) | anda 47 px (1,9 m): a corrida inverte enquanto atira |
| Mouse perto do herói | direção estável | a direção gira junto com o mouse (o código trava abaixo de 8 px) |
| Controle (gamepad) | mesmo esquema | não se aplica |

**Escolha: estilo arena de cima.** Os números da tabela vêm de `ferramentas/testes/teste_movimento.gd`.

- Em arena com projéteis, o jogador precisa fugir numa direção e atirar em outra (kite).
- Com "W para o mouse", cada mira para trás freia ou inverte a fuga.
- Ele também girava a direção quando o mouse passava perto do herói, que era o sintoma relatado.

## Onde mexer

- Velocidade e aceleração: `data/balance.json` → `geral`.
- Giro do modelo: constantes `JANELA_COMBATE` e `GIRO_GRAUS_S` em `arena3d/heroi_visual_3d.gd`.
- Ligar "W para o mouse": `geral.mover_pela_mira: true`.
