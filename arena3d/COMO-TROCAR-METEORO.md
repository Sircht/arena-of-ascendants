# Como trocar o meteoro 3D

O meteoro do evento Chuva de Meteoros é desenhado em 3D por
`arena3d/meteoro_3d.gd`. A regra (tempo de aviso, raio e dano) continua em
`data/cartas.json`: `meteoro_aviso`, `meteoro_raio`, `meteoro_dano`.

## Só mudar número e cor (sem programar)

Edite `data/meteoro_3d.json` e rode o jogo de novo:

- `rocha_raio_m`: tamanho da pedra.
- `rocha_cor` e `rocha_cor_clara`: tons da pedra.
- `fenda_cor` e `fenda_brilho`: lava nas fendas da rocha.
- `altura_queda_m` e `desvio_queda_m`: de onde a pedra vem (alto e diagonal).
- `chama_comprimento_m` e `chama_largura_m`: cone de fogo atrás da pedra.
- `faiscas_quantidade` e `fumaca_quantidade`: rastro de partículas.
- `aviso_cor`: círculo de aviso no chão (o raio dele é o raio real do dano).
- `sombra_forca`: mancha escura que cresce conforme a pedra chega.
- `impacto_particulas`, `impacto_fragmentos`, `cratera_segundos`: explosão,
  pedaços de rocha voando e quanto tempo a cratera fica no chão.

## Trocar a peça

A rocha é modelada no código (icosaedro com ruído, fendas por cor de vértice)
na função `_rocha` de `arena3d/meteoro_3d.gd`. Para usar um modelo seu,
troque `pedra.mesh` por um GLB importado em `assets/` mantendo o nome do nó
`Pedra`. Chama, aviso, sombra, onda e cratera são shaders no mesmo arquivo
(`SH_CHAMA`, `SH_AVISO`, `SH_SOMBRA`, `SH_ONDA`).

## Conferir

- Teste: `ferramentas/testar.bat` (procure TUDO OK).
- Prova visual: `godot --path . --fixed-fps 30 --resolution 1280x720 -s res://ferramentas/print_meteoro_3d.gd -- <pasta>`
