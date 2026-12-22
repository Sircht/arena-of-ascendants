# shift: sincronia de efeito e som

Quadro = quadro do jogo a 30 por segundo, contado do começo da skill. "Do golpe" = distância até o instante do dano.

| Skill | Fase | Quadro | Tempo | Do golpe | Visual ou som |
|---|---|---|---|---|---|
| atlas/shift | Impacto | 1 | 0.03 s | +33 ms | sprite (proprios/atlas_rachadura) |
| atlas/shift | Impacto | 1 | 0.03 s | +33 ms | sprite (proprios/atlas_poeira) |
| atlas/shift | Impacto | 1 | 0.03 s | +33 ms | particulas (pedra) |
| atlas/shift | Impacto | 1 | 0.03 s | +33 ms | som `atlas_s_arranca` (-4 dB, tom 1.00) |
| atlas/shift | Impacto | 1 | 0.03 s | +33 ms | tremor |
| atlas/shift_pega | Acerto no alvo | 1 | 0.03 s |  | sprite (pecas_2d/estouro) |
| atlas/shift_pega | Acerto no alvo | 1 | 0.03 s |  | particulas (pedra) |
| atlas/shift_pega | Acerto no alvo | 1 | 0.03 s |  | som `atlas_acerto` (-2 dB, tom 0.85) |
| atlas/shift_pega | Acerto no alvo | 1 | 0.03 s |  | tremor |
| atlas/passo_marcha | Impacto | 1 | 0.03 s | +33 ms | sprite (proprios/atlas_rachadura) |
| atlas/passo_marcha | Impacto | 1 | 0.03 s | +33 ms | sprite (proprios/atlas_poeira) |
| atlas/passo_marcha | Impacto | 1 | 0.03 s | +33 ms | som `atlas_passo` (+0 dB, tom 0.85) |
| atlas/passo_marcha | Impacto | 1 | 0.03 s | +33 ms | tremor |
| atlas/shift_bate_forte | Impacto | 1 | 0.03 s | +33 ms | sprite (proprios/atlas_rachadura) |
| atlas/shift_bate_forte | Impacto | 1 | 0.03 s | +33 ms | sprite (disco) |
| atlas/shift_bate_forte | Impacto | 1 | 0.03 s | +33 ms | anel |
| atlas/shift_bate_forte | Impacto | 1 | 0.03 s | +33 ms | particulas (pedra) |
| atlas/shift_bate_forte | Impacto | 1 | 0.03 s | +33 ms | sprite (proprios/atlas_poeira) |
| atlas/shift_bate_forte | Impacto | 1 | 0.03 s | +33 ms | som `atlas_s_impacto` (-1 dB, tom 1.00) |
| atlas/shift_bate_forte | Impacto | 1 | 0.03 s | +33 ms | tremor |
| atlas/shift_bate_forte | Acerto no alvo | 1 | 0.03 s |  | sprite (pecas_2d/estouro) |
| atlas/shift_bate_forte | Acerto no alvo | 1 | 0.03 s |  | som `atlas_acerto` (-3 dB, tom 0.80) |
| atlas/shift_parede | Acerto no alvo | 1 | 0.03 s |  | sprite (pecas_2d/riscos) |
| atlas/shift_parede | Acerto no alvo | 1 | 0.03 s |  | particulas (pedra) |
| atlas/shift_parede | Acerto no alvo | 1 | 0.03 s |  | som `atlas_marreta` (-4 dB, tom 1.15) |
| atlas/shift_parede | Acerto no alvo | 1 | 0.03 s |  | tremor |
| atlas/shift_bate_forte | Saída | 6 | 0.21 s | +206 ms | particulas (proprios/atlas_estrela) |
| atlas/passo | Impacto | 1 | 0.03 s | +33 ms | sprite (proprios/atlas_poeira) |
| atlas/passo | Impacto | 1 | 0.03 s | +33 ms | particulas (pedra) |
| atlas/passo | Impacto | 1 | 0.03 s | +33 ms | som `atlas_passo` (-4 dB, tom 1.00) |
| atlas/passo | Impacto | 1 | 0.03 s | +33 ms | tremor |
