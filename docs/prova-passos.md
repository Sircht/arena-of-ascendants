# Prova dos passos por superficie

Antes: `_passos` nunca tocava (testava `sim.P[0] is Dictionary`, mas os lutadores sao objetos; e usava px como metros) - silencio de passos, sem superficie, sem pan.

Depois: sintese propria em `mundo/passos.gd` (nenhum sample do Albion), dados em `data/audio.json` (`passos`), bus/slider Passos, cadencia ~0,5 s (2/s), duracao 0,11-0,19 s, ataque ~3 ms, cauda curta, sem reverb, volume proprio -15 dB (abaixo das skills) centralizado; outros: alcance 18 m, pan pela direcao e corte de timbre fechando com a distancia antes do volume cair. Variacao leve por variante (4, sem repetir a imediata).

Referencia das gravacoes do Christopher: madeira centroide ~912 Hz percussiva, pedra ~2869 Hz raspando, grama/terra ~3263 Hz farfalho.

Audio: `prova-passos.wav` (4 passos por superficie a 0,5 s + outro heroi se aproximando com pan). GIF: `prova-passos.gif` (22 quadros da partida real).

| superficie | centroide medido | pico | RMS |
|---|---|---|---|
| grama (jardim) | 5574 Hz | 0.098 | 0.0179 |
| gelo | 5713 Hz | 0.098 | 0.0166 |
| areia (deserto) | 4910 Hz | 0.098 | 0.0185 |
| lava | 5345 Hz | 0.098 | 0.0151 |
| pedra (centro) | 5480 Hz | 0.098 | 0.0140 |
| madeira (dojo) | 2893 Hz | 0.098 | 0.0133 |
