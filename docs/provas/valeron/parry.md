# parry: sincronia de efeito e som

Quadro = quadro do jogo a 30 por segundo, contado do começo da skill. "Do golpe" = distância até o instante do dano.

| Skill | Fase | Quadro | Tempo | Do golpe | Visual ou som |
|---|---|---|---|---|---|
| war/e | Preparação | 1 | 0.03 s | -267 ms | som `valeron_guarda` (+1 dB, tom 1.00) |
| war/e | Preparação | 1 | 0.03 s | -267 ms | sprite (valeron/leao) |
| war/e | Preparação | 1 | 0.03 s | -267 ms | anel |
| war/e_parry | Impacto | 0 | 0.00 s | +0 ms | sprite (valeron/leao) |
| war/e_parry | Impacto | 0 | 0.00 s | +0 ms | sprite (pecas_2d/riscos) |
| war/e_parry | Impacto | 0 | 0.00 s | +0 ms | particulas (faisca) |
| war/e_parry | Impacto | 0 | 0.00 s | +0 ms | luz |
| war/e_parry | Impacto | 0 | 0.00 s | +0 ms | som `valeron_parry` (+2 dB, tom 1.00) |
| war/e | Impacto | 9 | 0.30 s | +0 ms | particulas |
