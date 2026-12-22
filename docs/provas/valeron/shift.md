# shift: sincronia de efeito e som

Quadro = quadro do jogo a 30 por segundo, contado do começo da skill. "Do golpe" = distância até o instante do dano.

| Skill | Fase | Quadro | Tempo | Do golpe | Visual ou som |
|---|---|---|---|---|---|
| war/s | Preparação | 1 | 0.03 s | +33 ms | som `valeron_investida` (+1 dB, tom 1.00) |
| war/s | Preparação | 1 | 0.03 s | +33 ms | sprite (pecas_2d/poeira) |
| war/s | Preparação | 1 | 0.03 s | +33 ms | rastro |
| war/s | Preparação | 1 | 0.03 s | +33 ms | particulas (fumaca) |
| war/s | Preparação | 1 | 0.03 s | +33 ms | particulas |
| war/s | Acerto no alvo | 1 | 0.03 s |  | sprite (pecas_2d/estouro) |
| war/s | Acerto no alvo | 1 | 0.03 s |  | sprite (pecas_2d/riscos) |
| war/s | Acerto no alvo | 1 | 0.03 s |  | particulas (faisca) |
| war/s | Acerto no alvo | 1 | 0.03 s |  | som `valeron_ombrada` (+1 dB, tom 1.00) |
| war/s | Acerto no alvo | 1 | 0.03 s |  | tremor |
| war/s | Saída | 6 | 0.20 s | +203 ms | particulas (fumaca) |
