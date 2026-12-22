# basico: sincronia de efeito e som

Quadro = quadro do jogo a 30 por segundo, contado do começo da skill. "Do golpe" = distância até o instante do dano.

| Skill | Fase | Quadro | Tempo | Do golpe | Visual ou som |
|---|---|---|---|---|---|
| war/basico1 | Preparação | 1 | 0.03 s | -67 ms | som `valeron_corte` (+1 dB, tom 1.00) |
| war/basico1 | Preparação | 1 | 0.03 s | -67 ms | rastro |
| war/basico1 | Impacto | 2 | 0.07 s | -34 ms | sprite (valeron/corte_fogo) |
| war/basico2 | Preparação | 1 | 0.03 s | -67 ms | som `valeron_corte` (+1 dB, tom 1.10) |
| war/basico2 | Preparação | 1 | 0.03 s | -67 ms | rastro |
| war/basico2 | Impacto | 2 | 0.07 s | -34 ms | sprite (valeron/corte_fogo) |
| war/basico3 | Preparação | 1 | 0.03 s | -67 ms | som `valeron_corte_forte` (+1 dB, tom 1.00) |
| war/basico3 | Preparação | 1 | 0.03 s | -67 ms | rastro |
| war/basico3 | Impacto | 2 | 0.07 s | -34 ms | sprite (valeron/corte_fogo) |
| war/basico3 | Impacto | 4 | 0.13 s | +32 ms | particulas (pedra) |
| war/basico3 | Impacto | 4 | 0.13 s | +32 ms | sprite (valeron/corte_fogo) |
| war/basico3 | Acerto no alvo | 1 | 0.03 s |  | sprite (pecas_2d/estouro) |
| war/basico3 | Acerto no alvo | 1 | 0.03 s |  | sprite (pecas_2d/riscos) |
| war/basico3 | Acerto no alvo | 1 | 0.03 s |  | particulas (faisca) |
| war/basico3 | Acerto no alvo | 1 | 0.03 s |  | som `valeron_acerto` (+2 dB, tom 0.84) |
| war/basico3 | Acerto no alvo | 1 | 0.03 s |  | tremor |
| war/basico3 | Saída | 7 | 0.24 s | +136 ms | particulas |
