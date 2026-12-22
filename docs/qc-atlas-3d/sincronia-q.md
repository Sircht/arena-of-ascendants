# q: sincronia de efeito e som

Quadro = quadro do jogo a 30 por segundo, contado do começo da skill. "Do golpe" = distância até o instante do dano.

| Skill | Fase | Quadro | Tempo | Do golpe | Visual ou som |
|---|---|---|---|---|---|
| atlas/q | Preparação | 1 | 0.03 s | -267 ms | sprite (proprios/atlas_constelacao) |
| atlas/q | Preparação | 1 | 0.03 s | -267 ms | sprite (disco) |
| atlas/q | Preparação | 1 | 0.03 s | -267 ms | particulas |
| atlas/q | Preparação | 1 | 0.03 s | -267 ms | som `atlas_q_prep` (-3 dB, tom 1.00) |
| atlas/q | Impacto | 10 | 0.33 s | +30 ms | sprite (proprios/atlas_constelacao) |
| atlas/q | Impacto | 10 | 0.33 s | +30 ms | sprite (proprios/atlas_orbita) |
| atlas/q | Impacto | 10 | 0.33 s | +30 ms | particulas (proprios/atlas_estrela) |
| atlas/q | Impacto | 10 | 0.33 s | +30 ms | particulas (pedra) |
| atlas/q | Impacto | 10 | 0.33 s | +30 ms | som `atlas_q_orbita` (-4 dB, tom 1.00) |
| atlas/q | Acerto no alvo | 1 | 0.03 s |  | sprite (pecas_2d/riscos) |
| atlas/q | Saída | 57 | 1.90 s | +1602 ms | sprite (proprios/atlas_orbita) |
| atlas/q | Saída | 57 | 1.90 s | +1602 ms | som `atlas_q_fim` (-4 dB, tom 1.00) |
| atlas/q | Saída | 61 | 2.03 s | +1734 ms | sprite (pecas_2d/estouro) |
| atlas/q | Saída | 61 | 2.03 s | +1734 ms | particulas (proprios/atlas_estrela) |
