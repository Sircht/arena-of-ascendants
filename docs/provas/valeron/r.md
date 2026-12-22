# r: sincronia de efeito e som

Quadro = quadro do jogo a 30 por segundo, contado do começo da skill. "Do golpe" = distância até o instante do dano.

| Skill | Fase | Quadro | Tempo | Do golpe | Visual ou som |
|---|---|---|---|---|---|
| war/r | Preparação | 1 | 0.03 s | -467 ms | anel |
| war/r | Preparação | 1 | 0.03 s | -467 ms | sprite (pecas_2d/poeira) |
| war/r | Preparação | 1 | 0.03 s | -467 ms | som `valeron_r_salto` (+1 dB, tom 1.00) |
| war/r | Preparação | 1 | 0.03 s | -467 ms | rastro |
| war/r | Preparação | 7 | 0.23 s | -269 ms | som `valeron_r_queda` (+2 dB, tom 1.00) |
| war/r | Impacto | 16 | 0.53 s | +28 ms | tremor |
| war/r | Impacto | 16 | 0.53 s | +28 ms | som `valeron_r_impacto` (+2 dB, tom 1.00) |
| war/r | Impacto | 16 | 0.53 s | +28 ms | luz |
| war/r | Impacto | 16 | 0.53 s | +28 ms | particulas (fumaca) |
| war/r | Impacto | 16 | 0.53 s | +28 ms | particulas (faisca) |
| war/r | Impacto | 16 | 0.53 s | +28 ms | particulas (pedra) |
| war/r | Impacto | 16 | 0.53 s | +28 ms | anel |
| war/r | Impacto | 16 | 0.53 s | +28 ms | sprite (valeron/coroa) |
| war/r | Acerto no alvo | 1 | 0.03 s |  | sprite (pecas_2d/estouro) |
| war/r | Acerto no alvo | 1 | 0.03 s |  | som `valeron_acerto` (-1 dB, tom 0.75) |
| war/r | Impacto | 18 | 0.60 s | +102 ms | sprite (valeron/coroa) |
| war/r | Saída | 26 | 0.87 s | +366 ms | sprite (pecas_2d/chama) |
| war/r | Saída | 26 | 0.87 s | +366 ms | particulas |
| war/r | Saída | 26 | 0.87 s | +366 ms | som `valeron_brasas` (+3 dB, tom 1.00) |
