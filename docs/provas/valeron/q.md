# q: sincronia de efeito e som

Quadro = quadro do jogo a 30 por segundo, contado do começo da skill. "Do golpe" = distância até o instante do dano.

| Skill | Fase | Quadro | Tempo | Do golpe | Visual ou som |
|---|---|---|---|---|---|
| war/q | Preparação | 1 | 0.03 s | -367 ms | som `valeron_q_sobe` (+1 dB, tom 1.00) |
| war/q | Preparação | 1 | 0.03 s | -367 ms | rastro |
| war/q | Preparação | 1 | 0.03 s | -367 ms | particulas |
| war/q | Impacto | 13 | 0.43 s | +29 ms | sprite (valeron/fenda) |
| war/q | Impacto | 13 | 0.43 s | +29 ms | sprite (pecas_2d/estouro) |
| war/q | Impacto | 13 | 0.43 s | +29 ms | particulas (pedra) |
| war/q | Impacto | 13 | 0.43 s | +29 ms | particulas (fumaca) |
| war/q | Impacto | 13 | 0.43 s | +29 ms | som `valeron_q_impacto` (+1 dB, tom 1.00) |
| war/q | Impacto | 13 | 0.43 s | +29 ms | tremor |
| war/q | Acerto no alvo | 1 | 0.03 s |  | sprite (pecas_2d/riscos) |
| war/q | Acerto no alvo | 1 | 0.03 s |  | som `valeron_acerto` (-2 dB, tom 0.80) |
| war/q | Saída | 22 | 0.73 s | +331 ms | particulas |
| war/q | Saída | 22 | 0.73 s | +331 ms | som `valeron_brasas` (+2 dB, tom 1.00) |
