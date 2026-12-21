# Prova dos passos por superficie

Antes: `_passos` nunca tocava (testava `sim.P[0] is Dictionary`, mas os lutadores sao objetos; e usava px como metros) - silencio de passos, sem superficie, sem pan.

Depois: sintese propria em `mundo/passos.gd` (nenhum sample do Albion), dados em `data/audio.json` (`passos`), bus/slider Passos, cadencia ~0,5 s (2/s), duracao 0,11-0,19 s, ataque ~3 ms, cauda curta, sem reverb, volume proprio -15 dB (abaixo das skills) centralizado; outros: alcance 18 m, pan pela direcao e corte de timbre fechando com a distancia antes do volume cair. Variacao leve por variante (4, sem repetir a imediata).

Referencia das gravacoes do Christopher: madeira centroide ~912 Hz percussiva, pedra ~2869 Hz raspando, grama/terra ~3263 Hz farfalho.

Audio: `prova-passos.wav` (4 passos por superficie a 0,5 s + outro heroi se aproximando com pan). GIF: `prova-passos.gif` (22 quadros da partida real).

| superficie | centroide medido | pico | RMS |
|---|---|---|---|
| grama (jardim) | 4514 Hz | 0.098 | 0.0157 |
| gelo | 5153 Hz | 0.098 | 0.0170 |
| areia (deserto) | 3975 Hz | 0.098 | 0.0163 |
| lava | 3865 Hz | 0.098 | 0.0171 |
| pedra (centro) | 3778 Hz | 0.098 | 0.0114 |
| madeira (dojo) | 1519 Hz | 0.098 | 0.0165 |
