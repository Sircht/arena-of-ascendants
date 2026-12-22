# r: sincronia de efeito e som

Quadro = quadro do jogo a 30 por segundo, contado do começo da skill. "Do golpe" = distância até o instante do dano.

| Skill | Fase | Quadro | Tempo | Do golpe | Visual ou som |
|---|---|---|---|---|---|
| atlas/r | Preparação | 1 | 0.03 s | -667 ms | anel |
| atlas/r | Preparação | 1 | 0.03 s | -667 ms | sprite (proprios/atlas_constelacao) |
| atlas/r | Preparação | 1 | 0.03 s | -667 ms | sprite (disco) |
| atlas/r | Preparação | 1 | 0.03 s | -667 ms | particulas |
| atlas/r | Preparação | 1 | 0.03 s | -667 ms | som `atlas_r_canal` (-3 dB, tom 1.00) |
| atlas/r | Impacto | 22 | 0.73 s | +26 ms | sprite (pecas_2d/riscos) |
| atlas/r | Acerto no alvo | 1 | 0.03 s |  | sprite (pecas_2d/estouro) |
| atlas/r | Acerto no alvo | 1 | 0.03 s |  | som `atlas_acerto` (-5 dB, tom 0.75) |
| atlas/r | Saída | 37 | 1.22 s | +521 ms | tremor |
| atlas/r | Saída | 37 | 1.22 s | +521 ms | som `atlas_r_queda` (-1 dB, tom 1.00) |
| atlas/r | Saída | 37 | 1.22 s | +521 ms | luz |
| atlas/r | Saída | 37 | 1.22 s | +521 ms | sprite (proprios/atlas_poeira) |
| atlas/r | Saída | 37 | 1.22 s | +521 ms | particulas (pedra) |
| atlas/r | Saída | 37 | 1.22 s | +521 ms | sprite (pecas_2d/estouro) |
| atlas/r | Saída | 37 | 1.22 s | +521 ms | anel |
| atlas/r | Saída | 37 | 1.22 s | +521 ms | sprite (disco) |
| atlas/r | Saída | 37 | 1.22 s | +521 ms | sprite (proprios/atlas_rachadura) |
| atlas/r | Saída | 38 | 1.26 s | +559 ms | sprite (proprios/atlas_poeira) |
| atlas/r | Saída | 40 | 1.33 s | +625 ms | particulas (proprios/atlas_estrela) |
| atlas/passo | Impacto | 1 | 0.03 s | +33 ms | sprite (proprios/atlas_poeira) |
| atlas/passo | Impacto | 1 | 0.03 s | +33 ms | particulas (pedra) |
| atlas/passo | Impacto | 1 | 0.03 s | +33 ms | som `atlas_passo` (-4 dB, tom 1.00) |
| atlas/passo | Impacto | 1 | 0.03 s | +33 ms | tremor |
