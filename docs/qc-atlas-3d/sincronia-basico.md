# basico: sincronia de efeito e som

Quadro = quadro do jogo a 30 por segundo, contado do começo da skill. "Do golpe" = distância até o instante do dano.

| Skill | Fase | Quadro | Tempo | Do golpe | Visual ou som |
|---|---|---|---|---|---|
| atlas/placa | Impacto | 1 | 0.03 s | +33 ms | particulas (proprios/atlas_estrela) |
| atlas/placa | Impacto | 1 | 0.03 s | +33 ms | som `atlas_placa` (-4 dB, tom 1.00) |
| atlas/basico1 | Preparação | 1 | 0.03 s | -147 ms | rastro |
| atlas/basico1 | Preparação | 1 | 0.03 s | -147 ms | som `atlas_soco_prep` (-4 dB, tom 1.00) |
| atlas/basico1 | Impacto | 5 | 0.17 s | -15 ms | sprite (proprios/atlas_arco) |
| atlas/basico1 | Impacto | 5 | 0.17 s | -15 ms | som `atlas_soco` (-3 dB, tom 1.00) |
| atlas/basico1 | Impacto | 6 | 0.20 s | +18 ms | sprite (proprios/atlas_poeira) |
| atlas/basico1 | Acerto no alvo | 1 | 0.03 s |  | sprite (pecas_2d/estouro) |
| atlas/basico1 | Acerto no alvo | 1 | 0.03 s |  | particulas (pedra) |
| atlas/basico1 | Acerto no alvo | 1 | 0.03 s |  | som `atlas_acerto` (-3 dB, tom 1.00) |
| atlas/basico1 | Acerto no alvo | 1 | 0.03 s |  | tremor |
| atlas/basico2 | Preparação | 1 | 0.03 s | -147 ms | rastro |
| atlas/basico2 | Preparação | 1 | 0.03 s | -147 ms | som `atlas_soco_prep` (-4 dB, tom 0.90) |
| atlas/basico2 | Impacto | 5 | 0.17 s | -15 ms | sprite (proprios/atlas_arco) |
| atlas/basico2 | Impacto | 5 | 0.17 s | -15 ms | som `atlas_soco` (-3 dB, tom 0.90) |
| atlas/basico2 | Impacto | 6 | 0.20 s | +18 ms | sprite (proprios/atlas_poeira) |
| atlas/basico2 | Acerto no alvo | 1 | 0.03 s |  | sprite (pecas_2d/estouro) |
| atlas/basico2 | Acerto no alvo | 1 | 0.03 s |  | particulas (pedra) |
| atlas/basico2 | Acerto no alvo | 1 | 0.03 s |  | som `atlas_acerto` (-3 dB, tom 0.93) |
| atlas/basico2 | Acerto no alvo | 1 | 0.03 s |  | tremor |
| atlas/basico3 | Preparação | 1 | 0.03 s | -307 ms | rastro |
| atlas/basico3 | Preparação | 1 | 0.03 s | -307 ms | som `atlas_soco_prep` (-1 dB, tom 0.75) |
| atlas/basico3 | Impacto | 11 | 0.36 s | +23 ms | sprite (proprios/atlas_rachadura) |
| atlas/basico3 | Impacto | 11 | 0.36 s | +23 ms | sprite (disco) |
| atlas/basico3 | Impacto | 11 | 0.36 s | +23 ms | anel |
| atlas/basico3 | Impacto | 11 | 0.36 s | +23 ms | particulas (pedra) |
| atlas/basico3 | Impacto | 11 | 0.36 s | +23 ms | sprite (proprios/atlas_poeira) |
| atlas/basico3 | Impacto | 11 | 0.36 s | +23 ms | som `atlas_marreta` (-2 dB, tom 1.00) |
| atlas/basico3 | Impacto | 11 | 0.36 s | +23 ms | tremor |
| atlas/basico3 | Acerto no alvo | 1 | 0.03 s |  | sprite (pecas_2d/estouro) |
| atlas/basico3 | Acerto no alvo | 1 | 0.03 s |  | som `atlas_acerto` (-5 dB, tom 0.80) |
| atlas/basico3 | Impacto | 12 | 0.40 s | +61 ms | sprite (proprios/atlas_poeira) |
| atlas/basico3 | Saída | 15 | 0.50 s | +160 ms | particulas (proprios/atlas_estrela) |
