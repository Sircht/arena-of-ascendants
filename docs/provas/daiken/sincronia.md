# Daiken: o que toca e aparece em cada skill

## basico: sincronia de efeito e som

Quadro = quadro do jogo a 30 por segundo, contado do começo da skill. "Do golpe" = distância até o instante do dano.

| Skill | Fase | Quadro | Tempo | Do golpe | Visual ou som |
|---|---|---|---|---|---|
| daiken/palma1 | Preparação | 1 | 0.03 s | -47 ms | rastro |
| daiken/palma1 | Impacto | 2 | 0.07 s | -14 ms | som `daiken_palma` (-8 dB, tom 1.00) |
| daiken/palma1 | Impacto | 3 | 0.10 s | +19 ms | sprite (daiken/ondas) |
| daiken/palma1 | Acerto no alvo | 1 | 0.03 s |  | sprite (pecas_2d/estouro) |
| daiken/palma1 | Acerto no alvo | 1 | 0.03 s |  | som `daiken_acerto` (-6 dB, tom 1.00) |
| daiken/palma1 | Acerto no alvo | 1 | 0.03 s |  | tremor |
| daiken/palma1 | Saída | 6 | 0.20 s | +123 ms | particulas (faisca) |
| daiken/palma2 | Preparação | 1 | 0.03 s | -47 ms | rastro |
| daiken/palma2 | Impacto | 2 | 0.07 s | -14 ms | sprite (pecas_2d/corte_lua) |
| daiken/palma2 | Impacto | 2 | 0.07 s | -14 ms | som `daiken_palma` (-8 dB, tom 1.12) |
| daiken/palma2 | Saída | 7 | 0.23 s | +151 ms | particulas (faisca) |
| daiken/palma3 | Preparação | 1 | 0.03 s | -47 ms | rastro |
| daiken/palma3 | Impacto | 2 | 0.07 s | -14 ms | som `daiken_palma` (-5 dB, tom 0.84) |
| daiken/palma3 | Impacto | 3 | 0.10 s | +19 ms | sprite (daiken/ondas) |
| daiken/palma3 | Impacto | 3 | 0.10 s | +19 ms | sprite (pecas_2d/estouro) |
| daiken/palma3 | Acerto no alvo | 1 | 0.03 s |  | sprite (pecas_2d/estouro) |
| daiken/palma3 | Acerto no alvo | 1 | 0.03 s |  | particulas (faisca) |
| daiken/palma3 | Acerto no alvo | 1 | 0.03 s |  | som `daiken_acerto` (-4 dB, tom 0.88) |
| daiken/palma3 | Acerto no alvo | 1 | 0.03 s |  | tremor |
| daiken/palma3 | Saída | 6 | 0.20 s | +123 ms | particulas (fumaca) |

## q: sincronia de efeito e som

Quadro = quadro do jogo a 30 por segundo, contado do começo da skill. "Do golpe" = distância até o instante do dano.

| Skill | Fase | Quadro | Tempo | Do golpe | Visual ou som |
|---|---|---|---|---|---|
| daiken/q1 | Preparação | 1 | 0.03 s | -127 ms | rastro |
| daiken/q1 | Preparação | 1 | 0.03 s | -127 ms | particulas (fumaca) |
| daiken/q1 | Preparação | 1 | 0.03 s | -127 ms | som `daiken_sopro` (-11 dB, tom 1.25) |
| daiken/q1 | Impacto | 5 | 0.17 s | +5 ms | som `daiken_q1` (-4 dB, tom 1.00) |
| daiken/q1 | Impacto | 5 | 0.17 s | +5 ms | sprite (daiken/palma) |
| daiken/q1 | Impacto | 5 | 0.17 s | +5 ms | particulas (faisca) |
| daiken/q1 | Impacto | 5 | 0.17 s | +5 ms | luz |
| daiken/q1 | Acerto no alvo | 1 | 0.03 s |  | sprite (pecas_2d/estouro) |
| daiken/q1 | Acerto no alvo | 1 | 0.03 s |  | sprite (pecas_2d/riscos) |
| daiken/q1 | Acerto no alvo | 1 | 0.03 s |  | som `daiken_acerto` (-4 dB, tom 1.00) |
| daiken/q1 | Acerto no alvo | 1 | 0.03 s |  | tremor |
| daiken/q1 | Impacto | 7 | 0.24 s | +76 ms | sprite (daiken/ondas) |
| daiken/q1 | Saída | 9 | 0.30 s | +142 ms | particulas (fumaca) |
| daiken/q2 | Preparação | 1 | 0.03 s | -127 ms | rastro |
| daiken/q2 | Preparação | 1 | 0.03 s | -127 ms | som `daiken_sopro` (-10 dB, tom 0.95) |
| daiken/q2 | Impacto | 3 | 0.10 s | -61 ms | sprite (daiken/volta) |
| daiken/q2 | Impacto | 4 | 0.13 s | -28 ms | som `daiken_q2` (-4 dB, tom 1.00) |
| daiken/q2 | Impacto | 5 | 0.17 s | +5 ms | particulas (faisca) |
| daiken/q2 | Impacto | 5 | 0.17 s | +5 ms | luz |
| daiken/q2 | Acerto no alvo | 1 | 0.03 s |  | sprite (pecas_2d/estouro) |
| daiken/q2 | Acerto no alvo | 1 | 0.03 s |  | sprite (pecas_2d/riscos) |
| daiken/q2 | Acerto no alvo | 1 | 0.03 s |  | som `daiken_acerto` (-4 dB, tom 1.10) |
| daiken/q2 | Acerto no alvo | 1 | 0.03 s |  | tremor |
| daiken/q2 | Saída | 9 | 0.30 s | +142 ms | anel |
| daiken/q3 | Preparação | 1 | 0.03 s | -307 ms | sprite (disco) |
| daiken/q3 | Preparação | 1 | 0.03 s | -307 ms | particulas |
| daiken/q3 | Preparação | 1 | 0.03 s | -307 ms | som `daiken_q3_salto` (-8 dB, tom 1.00) |
| daiken/q3 | Impacto | 10 | 0.33 s | -10 ms | som `daiken_q3` (-1 dB, tom 1.00) |
| daiken/q3 | Impacto | 11 | 0.36 s | +23 ms | sprite (daiken/carimbo) |
| daiken/q3 | Impacto | 11 | 0.36 s | +23 ms | anel |
| daiken/q3 | Impacto | 11 | 0.36 s | +23 ms | particulas (pedra) |
| daiken/q3 | Impacto | 11 | 0.36 s | +23 ms | particulas (fumaca) |
| daiken/q3 | Impacto | 11 | 0.36 s | +23 ms | sprite (unreal_licenciado/brom_rachadura) |
| daiken/q3 | Impacto | 11 | 0.36 s | +23 ms | luz |
| daiken/q3 | Impacto | 11 | 0.36 s | +23 ms | tremor |
| daiken/q3 | Impacto | 13 | 0.43 s | +94 ms | anel |
| daiken/q3 | Saída | 15 | 0.50 s | +160 ms | particulas |

## e: sincronia de efeito e som

Quadro = quadro do jogo a 30 por segundo, contado do começo da skill. "Do golpe" = distância até o instante do dano.

| Skill | Fase | Quadro | Tempo | Do golpe | Visual ou som |
|---|---|---|---|---|---|
| daiken/e | Preparação | 1 | 0.03 s | -267 ms | particulas |
| daiken/e | Preparação | 1 | 0.03 s | -267 ms | som `daiken_giro` (-6 dB, tom 1.00) |
| daiken/e | Impacto | 10 | 0.33 s | +30 ms | anel |
| daiken/e | Impacto | 10 | 0.33 s | +30 ms | particulas (fumaca) |
| daiken/e | Impacto | 10 | 0.33 s | +30 ms | luz |
| daiken/e | Impacto | 10 | 0.33 s | +30 ms | som `daiken_ar_para` (-3 dB, tom 1.00) |
| daiken/e | Impacto | 10 | 0.33 s | +30 ms | tremor |
| daiken/e | Acerto no alvo | 1 | 0.03 s |  | sprite (pecas_2d/estouro) |
| daiken/e | Acerto no alvo | 1 | 0.03 s |  | anel |
| daiken/e | Acerto no alvo | 1 | 0.03 s |  | som `daiken_acerto` (-4 dB, tom 0.94) |
| daiken/e | Saída | 14 | 0.47 s | +167 ms | particulas |

## r: sincronia de efeito e som

Quadro = quadro do jogo a 30 por segundo, contado do começo da skill. "Do golpe" = distância até o instante do dano.

| Skill | Fase | Quadro | Tempo | Do golpe | Visual ou som |
|---|---|---|---|---|---|
| daiken/r | Preparação | 1 | 0.03 s | -277 ms | particulas |
| daiken/r | Preparação | 1 | 0.03 s | -277 ms | sprite (disco) |
| daiken/r | Preparação | 1 | 0.03 s | -277 ms | som `daiken_aura_carga` (-6 dB, tom 1.00) |
| daiken/r | Impacto | 9 | 0.30 s | -13 ms | som `daiken_aura` (-1 dB, tom 1.00) |
| daiken/r | Impacto | 10 | 0.33 s | +20 ms | sprite (daiken/carimbo) |
| daiken/r | Impacto | 10 | 0.33 s | +20 ms | sprite (pecas_2d/estouro) |
| daiken/r | Impacto | 10 | 0.33 s | +20 ms | particulas (fumaca) |
| daiken/r | Impacto | 10 | 0.33 s | +20 ms | luz |
| daiken/r | Impacto | 10 | 0.33 s | +20 ms | tremor |
| daiken/r | Impacto | 13 | 0.43 s | +119 ms | anel |
| daiken/r | Saída | 16 | 0.53 s | +218 ms | particulas |

## r2: sincronia de efeito e som

Quadro = quadro do jogo a 30 por segundo, contado do começo da skill. "Do golpe" = distância até o instante do dano.

| Skill | Fase | Quadro | Tempo | Do golpe | Visual ou som |
|---|---|---|---|---|---|
| daiken/onda | Preparação | 1 | 0.03 s | -247 ms | sprite (disco) |
| daiken/onda | Preparação | 1 | 0.03 s | -247 ms | particulas |
| daiken/onda | Preparação | 1 | 0.03 s | -247 ms | som `daiken_aura_carga` (-7 dB, tom 1.40) |
| daiken/onda | Impacto | 8 | 0.26 s | -16 ms | som `daiken_onda` (+0 dB, tom 1.00) |
| daiken/onda | Impacto | 9 | 0.30 s | +17 ms | sprite (daiken/palma) |
| daiken/onda | Impacto | 9 | 0.30 s | +17 ms | particulas (fumaca) |
| daiken/onda | Impacto | 9 | 0.30 s | +17 ms | luz |
| daiken/onda | Impacto | 9 | 0.30 s | +17 ms | tremor |
| daiken/onda | Acerto no alvo | 1 | 0.03 s |  | sprite (pecas_2d/estouro) |
| daiken/onda | Acerto no alvo | 1 | 0.03 s |  | sprite (pecas_2d/riscos) |
| daiken/onda | Acerto no alvo | 1 | 0.03 s |  | som `daiken_acerto` (-3 dB, tom 0.80) |
| daiken/onda | Impacto | 10 | 0.34 s | +55 ms | sprite (daiken/ondas) |
| daiken/onda | Saída | 18 | 0.60 s | +319 ms | particulas |

## shift: sincronia de efeito e som

Quadro = quadro do jogo a 30 por segundo, contado do começo da skill. "Do golpe" = distância até o instante do dano.

| Skill | Fase | Quadro | Tempo | Do golpe | Visual ou som |
|---|---|---|---|---|---|
| daiken/shift | Preparação | 1 | 0.03 s | -327 ms | particulas (fumaca) |
| daiken/shift | Preparação | 1 | 0.03 s | -327 ms | som `daiken_mortal` (-6 dB, tom 1.00) |
| daiken/shift | Impacto | 11 | 0.36 s | +3 ms | sprite (daiken/ondas) |
| daiken/shift | Impacto | 11 | 0.36 s | +3 ms | particulas (fumaca) |
| daiken/shift | Impacto | 11 | 0.36 s | +3 ms | som `daiken_pouso` (-5 dB, tom 1.00) |
| daiken/shift | Impacto | 11 | 0.36 s | +3 ms | tremor |
| daiken/shift | Saída | 14 | 0.46 s | +102 ms | particulas |
