# Artes pendentes do jogo

Lista das artes do **jogo em si** (mapas, texturas, props, efeitos, interface e ícones). Personagens ficam de fora.

A fonte oficial é [`artes_pendentes.json`](artes_pendentes.json). Este arquivo é a mesma lista em formato de leitura.

## Como usar (pessoa ou outra IA)

1. Escolha um item com status **falta** ou **refazer**.
2. Copie o prompt inteiro dele para o gerador de imagem. O estilo base já está incluído no prompt.
3. Salve a imagem no caminho de **destino**.
4. No JSON, troque o `status` do item para `feito`.

Para entender o estilo, leia também `docs/agentes_arte/diretor-de-arte.md` e olhe as artes que já existem em `assets/arena/` e `assets/props/`.

Os fundos funcionam assim:

- **verde:** o fundo #00FF00 é recortado depois.
- **preto:** o efeito usa brilho aditivo, então o preto some sozinho.
- **sem_fundo:** é uma textura que repete sem emenda.
- **cheio:** é uma tela inteira.

Resumo: 76 faltam, 2 para refazer, 2 opcional e 31 prontos.

## Efeitos (VFX)

### `vfx_anel_dourado` · REFAZER

Subir de nível / cura forte: anel dourado no chão com estrelinhas subindo.

Motivo para refazer: Primeira versão veio com brilho borrado e degradê; tem que ser pixel duro.

- **Tamanho:** 6 quadros, células quadradas (ex.: 3840x640)
- **Fundo:** preto
- **Destino:** `assets/vfx/proprios/anel_dourado.png`
- **Uso:** Subir de nível, ressurreição, cura grande

```
Pixel art VFX animation strip, 6 frames in one horizontal row, same size square cells, same pivot point in every frame, the effect occupies only the central 70% of each cell, never crossing into the neighbor cell, level up burst: a golden ring expanding on the ground with small 4-point star sparkles rising upward, frame 1 small ring, frames 3-4 widest, frames 5-6 fading sparkles, max 8 colors, crisp hard pixel edges, no anti-aliasing, no glow blur, limited palette, on pure black #000000 background, the whole effect fully inside each cell with margin, no text.
```

### `vfx_rosto_sombrio` · REFAZER

Rosto sombrio (Névoa do Nyxar).

Motivo para refazer: Os quadros vieram de tamanhos diferentes e encostados; não deu para separar sem cortar o rosto.

- **Tamanho:** 6 quadros, células quadradas
- **Fundo:** preto
- **Destino:** `assets/vfx/proprios/rosto_sombrio.png`
- **Uso:** Névoa do Nyxar

```
Pixel art VFX animation strip, 6 frames in one horizontal row, same size square cells, same pivot point in every frame, the effect occupies only the central 70% of each cell, never crossing into the neighbor cell, a dark purple shadow cloud forming a menacing face with glowing violet eyes, then dissolving into wisps, crisp hard pixel edges, no anti-aliasing, no glow blur, limited palette, on pure black #000000 background, the whole effect fully inside each cell with margin, no text.
```

### `vfx_corte_azul_v3` · OPCIONAL

Corte de espada em arco (azul/ciano), versão sem invadir o quadro vizinho.

Motivo para refazer: A v2 já serve; só os quadros 3-4 invadem a célula vizinha.

- **Tamanho:** 6 quadros, células quadradas
- **Fundo:** preto
- **Destino:** `assets/vfx/proprios/slash_branco.png`
- **Uso:** Ataque básico do Valeron

```
Pixel art VFX animation strip, 6 frames in one horizontal row, same size square cells, same pivot point in every frame, the effect occupies only the central 70% of each cell, never crossing into the neighbor cell, a curved sword slash sweeping in a half-circle arc from left to right around the center, white core with cyan and blue edges, frame 1 thin start, frames 3-4 widest, frames 5-6 fading into small sparks, crisp hard pixel edges, no anti-aliasing, no glow blur, limited palette, on pure black #000000 background, the whole effect fully inside each cell with margin, no text.
```

### `vfx_flecha_luz` · FALTA

Flecha da Lyra em voo (verde-dourada).

- **Tamanho:** 6 quadros, células quadradas (ex.: 3840x640)
- **Fundo:** preto
- **Destino:** `assets/vfx/proprios/flecha.png`
- **Uso:** Substitui o VFX de terceiros equivalente em assets/vfx/terceiros/

```
Pixel art VFX animation strip, 6 frames in one horizontal row, same size square cells, same pivot point in every frame, the effect occupies only the central 70% of each cell, never crossing into the neighbor cell, a glowing arrow projectile flying to the right with a short green and gold light trail, frames loop seamlessly, crisp hard pixel edges, no anti-aliasing, no glow blur, limited palette, on pure black #000000 background, the whole effect fully inside each cell with margin, no text.
```

### `vfx_chuva_flechas` · FALTA

Ultimate da Lyra: flechas caindo numa área.

- **Tamanho:** 6 quadros, células quadradas (ex.: 3840x640)
- **Fundo:** preto
- **Destino:** `assets/vfx/proprios/chuva_flechas.png`
- **Uso:** Substitui o VFX de terceiros equivalente em assets/vfx/terceiros/

```
Pixel art VFX animation strip, 6 frames in one horizontal row, same size square cells, same pivot point in every frame, the effect occupies only the central 70% of each cell, never crossing into the neighbor cell, arrows of green light raining down into a circular area seen from slightly above, impacts flashing on the ground, crisp hard pixel edges, no anti-aliasing, no glow blur, limited palette, on pure black #000000 background, the whole effect fully inside each cell with margin, no text.
```

### `vfx_projetil_sombrio` · FEITO

Orbe da Nyxar em voo (roxo).

- **Tamanho:** 6 quadros, células quadradas (ex.: 3840x640)
- **Fundo:** preto
- **Destino:** `assets/vfx/proprios/projetil_sombrio.png`
- **Uso:** Substitui o VFX de terceiros equivalente em assets/vfx/terceiros/

```
Pixel art VFX animation strip, 6 frames in one horizontal row, same size square cells, same pivot point in every frame, the effect occupies only the central 70% of each cell, never crossing into the neighbor cell, a small dark purple shadow orb projectile flying to the right, violet core, black wisps trailing, frames loop seamlessly, crisp hard pixel edges, no anti-aliasing, no glow blur, limited palette, on pure black #000000 background, the whole effect fully inside each cell with margin, no text.
```

### `vfx_eclipse` · FALTA

Ultimate da Nyxar: domo de eclipse.

- **Tamanho:** 6 quadros, células quadradas (ex.: 3840x640)
- **Fundo:** preto
- **Destino:** `assets/vfx/proprios/eclipse.png`
- **Uso:** Substitui o VFX de terceiros equivalente em assets/vfx/terceiros/

```
Pixel art VFX animation strip, 6 frames in one horizontal row, same size square cells, same pivot point in every frame, the effect occupies only the central 70% of each cell, never crossing into the neighbor cell, a dome of dark purple energy forming over the ground with a black eclipse disc and violet ring, fading at the end, crisp hard pixel edges, no anti-aliasing, no glow blur, limited palette, on pure black #000000 background, the whole effect fully inside each cell with margin, no text.
```

### `vfx_nevoa` · FALTA

Névoa sombria (dash da Nyxar).

- **Tamanho:** 6 quadros, células quadradas (ex.: 3840x640)
- **Fundo:** preto
- **Destino:** `assets/vfx/proprios/nevoa.png`
- **Uso:** Substitui o VFX de terceiros equivalente em assets/vfx/terceiros/

```
Pixel art VFX animation strip, 6 frames in one horizontal row, same size square cells, same pivot point in every frame, the effect occupies only the central 70% of each cell, never crossing into the neighbor cell, a puff of dark purple mist bursting and dissipating, crisp hard pixel edges, no anti-aliasing, no glow blur, limited palette, on pure black #000000 background, the whole effect fully inside each cell with margin, no text.
```

### `vfx_terremoto` · FALTA

Terremoto do Brom: rachaduras no chão.

- **Tamanho:** 6 quadros, células quadradas (ex.: 3840x640)
- **Fundo:** preto
- **Destino:** `assets/vfx/proprios/terremoto.png`
- **Uso:** Substitui o VFX de terceiros equivalente em assets/vfx/terceiros/

```
Pixel art VFX animation strip, 6 frames in one horizontal row, same size square cells, same pivot point in every frame, the effect occupies only the central 70% of each cell, never crossing into the neighbor cell, cracks spreading across the ground from the center with rocks and dust bursting up, orange glow inside the cracks, crisp hard pixel edges, no anti-aliasing, no glow blur, limited palette, on pure black #000000 background, the whole effect fully inside each cell with margin, no text.
```

### `vfx_rugido` · FALTA

Rugido do Brom: onda de choque.

- **Tamanho:** 6 quadros, células quadradas (ex.: 3840x640)
- **Fundo:** preto
- **Destino:** `assets/vfx/proprios/rugido.png`
- **Uso:** Substitui o VFX de terceiros equivalente em assets/vfx/terceiros/

```
Pixel art VFX animation strip, 6 frames in one horizontal row, same size square cells, same pivot point in every frame, the effect occupies only the central 70% of each cell, never crossing into the neighbor cell, a circular shockwave of air expanding from the center, white and pale orange rings, crisp hard pixel edges, no anti-aliasing, no glow blur, limited palette, on pure black #000000 background, the whole effect fully inside each cell with margin, no text.
```

### `vfx_sismico` · FALTA

Golpe sísmico do Valeron: onda de pedra em linha.

- **Tamanho:** 6 quadros, células quadradas (ex.: 3840x640)
- **Fundo:** preto
- **Destino:** `assets/vfx/proprios/sismico.png`
- **Uso:** Substitui o VFX de terceiros equivalente em assets/vfx/terceiros/

```
Pixel art VFX animation strip, 6 frames in one horizontal row, same size square cells, same pivot point in every frame, the effect occupies only the central 70% of each cell, never crossing into the neighbor cell, a line of rock spikes erupting from the ground moving from left to right, dust at the base, crisp hard pixel edges, no anti-aliasing, no glow blur, limited palette, on pure black #000000 background, the whole effect fully inside each cell with margin, no text.
```

### `vfx_escudo` · FALTA

Guarda do Valeron: escudo de luz.

- **Tamanho:** 6 quadros, células quadradas (ex.: 3840x640)
- **Fundo:** preto
- **Destino:** `assets/vfx/proprios/escudo.png`
- **Uso:** Substitui o VFX de terceiros equivalente em assets/vfx/terceiros/

```
Pixel art VFX animation strip, 6 frames in one horizontal row, same size square cells, same pivot point in every frame, the effect occupies only the central 70% of each cell, never crossing into the neighbor cell, a golden translucent shield barrier appearing in front, hexagon pattern, flashing then fading, crisp hard pixel edges, no anti-aliasing, no glow blur, limited palette, on pure black #000000 background, the whole effect fully inside each cell with margin, no text.
```

### `vfx_cura` · FALTA

Cura: brilho verde subindo.

- **Tamanho:** 6 quadros, células quadradas (ex.: 3840x640)
- **Fundo:** preto
- **Destino:** `assets/vfx/proprios/cura.png`
- **Uso:** Substitui o VFX de terceiros equivalente em assets/vfx/terceiros/

```
Pixel art VFX animation strip, 6 frames in one horizontal row, same size square cells, same pivot point in every frame, the effect occupies only the central 70% of each cell, never crossing into the neighbor cell, a soft green healing light with small plus-shaped sparkles rising upward, crisp hard pixel edges, no anti-aliasing, no glow blur, limited palette, on pure black #000000 background, the whole effect fully inside each cell with margin, no text.
```

### `vfx_blink` · FALTA

Teleporte (blink do Thalion).

- **Tamanho:** 6 quadros, células quadradas (ex.: 3840x640)
- **Fundo:** preto
- **Destino:** `assets/vfx/proprios/blink.png`
- **Uso:** Substitui o VFX de terceiros equivalente em assets/vfx/terceiros/

```
Pixel art VFX animation strip, 6 frames in one horizontal row, same size square cells, same pivot point in every frame, the effect occupies only the central 70% of each cell, never crossing into the neighbor cell, a quick flash of cyan light imploding into a point then vanishing, small sparkles, crisp hard pixel edges, no anti-aliasing, no glow blur, limited palette, on pure black #000000 background, the whole effect fully inside each cell with margin, no text.
```

### `vfx_respingo` · FEITO

Respingo de água/poça.

- **Tamanho:** 6 quadros, células quadradas (ex.: 3840x640)
- **Fundo:** preto
- **Destino:** `assets/vfx/proprios/respingo.png`
- **Uso:** Substitui o VFX de terceiros equivalente em assets/vfx/terceiros/

```
Pixel art VFX animation strip, 6 frames in one horizontal row, same size square cells, same pivot point in every frame, the effect occupies only the central 70% of each cell, never crossing into the neighbor cell, a splash of water droplets bursting upward and falling back, crisp hard pixel edges, no anti-aliasing, no glow blur, limited palette, on pure black #000000 background, the whole effect fully inside each cell with margin, no text.
```

### `vfx_moeda_brilho` · FALTA

Brilho de moeda coletada.

- **Tamanho:** 6 quadros, células quadradas (ex.: 3840x640)
- **Fundo:** preto
- **Destino:** `assets/vfx/proprios/moeda_brilho.png`
- **Uso:** Substitui o VFX de terceiros equivalente em assets/vfx/terceiros/

```
Pixel art VFX animation strip, 6 frames in one horizontal row, same size square cells, same pivot point in every frame, the effect occupies only the central 70% of each cell, never crossing into the neighbor cell, a small golden coin glint sparkle with tiny stars, quick, crisp hard pixel edges, no anti-aliasing, no glow blur, limited palette, on pure black #000000 background, the whole effect fully inside each cell with margin, no text.
```

### `vfx_orbe_sombrio` · FEITO

Orbe roxo.

- **Destino:** `assets/vfx/proprios/explosao_roxa.png (explosão do Nyxar)`

### `vfx_cristal_gelo` · FEITO

Gelo quebrando.

- **Destino:** `assets/vfx/proprios/explosao_gelo.png (gelo do Thalion)`

### `vfx_explosao_fogo` · FEITO

Explosão de fogo.

- **Destino:** `assets/vfx/proprios/impacto_fogo.png (golpes do Brom)`

### `vfx_faisca_dourada` · FEITO

Faísca de acerto.

- **Destino:** `assets/vfx/proprios/brilho_hit.png (todo acerto)`

### `vfx_poeira` · FEITO

Poeira do dash (cinza, pintada por código).

- **Destino:** `assets/vfx/proprios/poeira.png (pronta, ainda não ligada no dash)`

### `vfx_corte_azul_v2` · FEITO

Corte azul v2.

- **Destino:** `assets/vfx/proprios/slash_branco.png (corte do Valeron e do Brom)`

### `vfx_bola_fogo` · FEITO

Bola de fogo em voo.

- **Destino:** `assets/vfx/proprios/bola_fogo.png (pronta, ainda sem uso no código)`

### `vfx_coluna_fogo` · FEITO

Coluna de fogo que vira fumaça.

- **Destino:** `assets/vfx/proprios/coluna_fogo.png (ultimate do Brom)`

### `vfx_rajada_gelo` · FEITO

Rajada de gelo.

- **Destino:** `assets/vfx/proprios/rajada_gelo.png (Estilhaço do Thalion)`

### `vfx_flecha_gelo` · FEITO

Flecha de gelo em voo.

- **Destino:** `assets/vfx/proprios/flecha_gelo.png (Lança do Thalion)`

### `vfx_muro_gelo_surge` · FEITO

Muralha de gelo surgindo.

- **Destino:** `assets/vfx/proprios/muro_gelo_surge.png (Muralha do Thalion)`

### `vfx_anel_gelo` · FEITO

Anel de gelo explodindo.

- **Destino:** `assets/vfx/proprios/anel_gelo.png (Zero Absoluto do Thalion)`

### `vfx_raio_arcano` · FEITO

Raio arcano com runas.

- **Destino:** `assets/vfx/proprios/raio_arcano.png (Corrente do Nyxar)`

### `vfx_sopro_fogo` · FEITO

Sopro/jato de fogo.

- **Destino:** `assets/vfx/proprios/sopro_fogo.png (pronto, ainda sem uso)`

### `vfx_raio_eletrico` · FEITO

Raio elétrico amarelo.

- **Destino:** `assets/vfx/proprios/raio_eletrico.png (pronto, ainda sem uso)`

### `vfx_vortice_gelo` · FEITO

Vórtice de gelo.

- **Destino:** `assets/vfx/proprios/vortice_gelo.png (Blink do Thalion)`

### `vfx_escudo_runico` · FEITO

Escudo rúnico (domo).

- **Destino:** `assets/vfx/proprios/escudo_runico.png (Guarda do Valeron)`

### `vfx_martelada_chao` · FEITO

Martelada no chão.

- **Destino:** `assets/vfx/proprios/martelada_chao.png (Terremoto do Brom)`

### `vfx_explosao_rocha` · FEITO

Explosão de rocha.

- **Destino:** `assets/vfx/proprios/explosao_rocha.png (Colosso do Brom)`

### `vfx_cura_dourada` · FEITO

Cura dourada.

- **Destino:** `assets/vfx/proprios/cura_dourada.png (Rugido do Brom, que cura)`

### `vfx_correntes` · FEITO

Correntes sombrias.

- **Destino:** `assets/vfx/proprios/correntes.png (Corrente do Nyxar)`

### `vfx_espiral_roxa` · FEITO

Espiral roxa.

- **Destino:** `assets/vfx/proprios/espiral_roxa.png (Passo Sombrio do Nyxar)`

### `vfx_buraco_negro` · FEITO

Buraco negro.

- **Destino:** `assets/vfx/proprios/buraco_negro.png (Eclipse do Nyxar)`

### `vfx_corte_crescente_azul` · FEITO

Corte crescente azul.

- **Destino:** `assets/vfx/proprios/corte_impacto.png (último golpe e Quebra-Terra do Valeron)`

### `vfx_estrela_dourada` · FEITO

Estrela dourada com anéis.

- **Destino:** `assets/vfx/proprios/estrela_dourada.png (pronta, ainda sem uso)`

### `vfx_corte_vento_verde` · FEITO

Corte de vento verde.

- **Destino:** `assets/vfx/proprios/corte_vento_verde.png (pronto, ainda sem uso)`

## Texturas que repetem

### `tex_chao_pedra` · FALTA

Chão de pedra lisa (lajotas brancas gastas).

- **Tamanho:** 256x256 (repete sem emenda)
- **Fundo:** sem_fundo
- **Destino:** `assets/texturas/chao_pedra.png`
- **Uso:** Chão/paredes do mapa 3D em blocos e dos mapas grandes

```
top-down view of smooth weathered white stone floor tiles with thin cracks and faint gold inlay lines, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, seamless tileable texture, edges wrap perfectly on all four sides, no border, no vignette, no focal point in the center, no text.
```

### `tex_chao_grama_flores` · FALTA

Chão de grama com flores.

- **Tamanho:** 256x256 (repete sem emenda)
- **Fundo:** sem_fundo
- **Destino:** `assets/texturas/chao_grama_flores.png`
- **Uso:** Chão/paredes do mapa 3D em blocos e dos mapas grandes

```
top-down view of short lush grass with small scattered white and yellow flowers, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, seamless tileable texture, edges wrap perfectly on all four sides, no border, no vignette, no focal point in the center, no text.
```

### `tex_muro_tijolo_musgo` · FALTA

Lateral de muro (tijolos com musgo).

- **Tamanho:** 256x256 (repete sem emenda)
- **Fundo:** sem_fundo
- **Destino:** `assets/texturas/muro_tijolo_musgo.png`
- **Uso:** Chão/paredes do mapa 3D em blocos e dos mapas grandes

```
front view of an old white stone brick wall with green moss in the gaps, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, seamless tileable texture, edges wrap perfectly on all four sides, no border, no vignette, no focal point in the center, no text.
```

### `tex_rocha_penhasco` · FALTA

Rocha de penhasco (lateral da ilha flutuante).

- **Tamanho:** 256x256 (repete sem emenda)
- **Fundo:** sem_fundo
- **Destino:** `assets/texturas/rocha_penhasco.png`
- **Uso:** Chão/paredes do mapa 3D em blocos e dos mapas grandes

```
front view of rough layered cliff rock, grey-brown strata with small roots, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, seamless tileable texture, edges wrap perfectly on all four sides, no border, no vignette, no focal point in the center, no text.
```

### `tex_madeira_ponte` · FALTA

Madeira de ponte.

- **Tamanho:** 256x256 (repete sem emenda)
- **Fundo:** sem_fundo
- **Destino:** `assets/texturas/madeira_ponte.png`
- **Uso:** Chão/paredes do mapa 3D em blocos e dos mapas grandes

```
top-down view of wooden bridge planks running horizontally with iron nails, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, seamless tileable texture, edges wrap perfectly on all four sides, no border, no vignette, no focal point in the center, no text.
```

### `tex_degrau_pedra` · FALTA

Degraus de escada de pedra.

- **Tamanho:** 256x256 (repete sem emenda)
- **Fundo:** sem_fundo
- **Destino:** `assets/texturas/degrau_pedra.png`
- **Uso:** Chão/paredes do mapa 3D em blocos e dos mapas grandes

```
front view of white stone stair steps, each step with a lighter top edge, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, seamless tileable texture, edges wrap perfectly on all four sides, no border, no vignette, no focal point in the center, no text.
```

### `tex_agua_lago` · FALTA

Água de lago.

- **Tamanho:** 256x256 (repete sem emenda)
- **Fundo:** sem_fundo
- **Destino:** `assets/texturas/agua_lago.png`
- **Uso:** Chão/paredes do mapa 3D em blocos e dos mapas grandes

```
top-down view of calm clear blue-cyan lake water with small light ripples, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, seamless tileable texture, edges wrap perfectly on all four sides, no border, no vignette, no focal point in the center, no text.
```

### `tex_chao_ruinas_sem_centro` · FALTA

Chão das ruínas celestes, sem desenho no meio.

- **Tamanho:** 256x256 (repete sem emenda)
- **Fundo:** sem_fundo
- **Destino:** `assets/texturas/chao_ruinas_sem_centro.png`
- **Uso:** Chão/paredes do mapa 3D em blocos e dos mapas grandes

```
top-down view of ancient sky temple stone floor, mixed large and small slabs, subtle cyan rune fragments scattered evenly, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, seamless tileable texture, edges wrap perfectly on all four sides, no border, no vignette, no focal point in the center, no text.
```

### `tex_chao_deserto` · FALTA

Chão do bioma deserto.

- **Tamanho:** 256x256 (repete sem emenda)
- **Fundo:** sem_fundo
- **Destino:** `assets/texturas/chao_deserto.png`
- **Uso:** Chão/paredes do mapa 3D em blocos e dos mapas grandes

```
top-down view of warm sand with small pebbles and wind ripples, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, seamless tileable texture, edges wrap perfectly on all four sides, no border, no vignette, no focal point in the center, no text.
```

### `tex_chao_floresta` · FALTA

Chão do bioma floresta.

- **Tamanho:** 256x256 (repete sem emenda)
- **Fundo:** sem_fundo
- **Destino:** `assets/texturas/chao_floresta.png`
- **Uso:** Chão/paredes do mapa 3D em blocos e dos mapas grandes

```
top-down view of forest floor with moss, fallen leaves and tiny mushrooms, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, seamless tileable texture, edges wrap perfectly on all four sides, no border, no vignette, no focal point in the center, no text.
```

### `tex_chao_gelo` · FALTA

Chão do bioma gelo.

- **Tamanho:** 256x256 (repete sem emenda)
- **Fundo:** sem_fundo
- **Destino:** `assets/texturas/chao_gelo.png`
- **Uso:** Chão/paredes do mapa 3D em blocos e dos mapas grandes

```
top-down view of packed snow with patches of blue ice, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, seamless tileable texture, edges wrap perfectly on all four sides, no border, no vignette, no focal point in the center, no text.
```

### `tex_chao_vulcao` · FALTA

Chão do bioma vulcão.

- **Tamanho:** 256x256 (repete sem emenda)
- **Fundo:** sem_fundo
- **Destino:** `assets/texturas/chao_vulcao.png`
- **Uso:** Chão/paredes do mapa 3D em blocos e dos mapas grandes

```
top-down view of dark basalt rock with thin glowing orange lava cracks, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, seamless tileable texture, edges wrap perfectly on all four sides, no border, no vignette, no focal point in the center, no text.
```

## Props e objetos

### `prop_cristal_azul_pedestal` · FALTA

Cristal azul brilhante em pedestal.

- **Tamanho:** 1024x1024 (um objeto por imagem)
- **Fundo:** verde
- **Destino:** `assets/props/cristal_azul_pedestal.png`
- **Uso:** Decoração e obstáculos dos mapas

```
a tall glowing cyan crystal floating above a carved white stone pedestal, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `prop_pilar_runico_inteiro` · FALTA

Pilar rúnico inteiro.

- **Tamanho:** 1024x1024 (um objeto por imagem)
- **Fundo:** verde
- **Destino:** `assets/props/pilar_runico_inteiro.png`
- **Uso:** Decoração e obstáculos dos mapas

```
a tall intact white stone pillar with glowing cyan runes and a gold capital, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `prop_tocha_parede` · FALTA

Tocha de parede.

- **Tamanho:** 1024x1024 (um objeto por imagem)
- **Fundo:** verde
- **Destino:** `assets/props/tocha_parede.png`
- **Uso:** Decoração e obstáculos dos mapas

```
a wall-mounted iron torch with a warm orange flame, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `prop_corrimao_ponte` · FALTA

Cerca/corrimão de ponte de pedra.

- **Tamanho:** 1024x1024 (um objeto por imagem)
- **Fundo:** verde
- **Destino:** `assets/props/corrimao_ponte.png`
- **Uso:** Decoração e obstáculos dos mapas

```
a short section of carved white stone bridge railing with small posts, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `prop_raizes_borda` · FALTA

Raízes e trepadeiras penduradas.

- **Tamanho:** 1024x1024 (um objeto por imagem)
- **Fundo:** verde
- **Destino:** `assets/props/raizes_borda.png`
- **Uso:** Decoração e obstáculos dos mapas

```
hanging roots and green vines dangling down from the edge of a floating island, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `prop_nuvem_solta` · FALTA

Nuvens soltas (passam abaixo da ilha).

- **Tamanho:** 1024x1024 (um objeto por imagem)
- **Fundo:** verde
- **Destino:** `assets/props/nuvem_solta.png`
- **Uso:** Decoração e obstáculos dos mapas

```
a small fluffy white pixel cloud, soft rounded shape, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `prop_altar_runas_a` · FALTA

Altar circular, variação A.

- **Tamanho:** 1024x1024 (um objeto por imagem)
- **Fundo:** verde
- **Destino:** `assets/props/altar_runas_a.png`
- **Uso:** Decoração e obstáculos dos mapas

```
a circular stone altar with a ring of glowing cyan runes, runes all different from each other, no repeated symbol, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `prop_altar_runas_b` · FALTA

Altar circular, variação B (outras runas).

- **Tamanho:** 1024x1024 (um objeto por imagem)
- **Fundo:** verde
- **Destino:** `assets/props/altar_runas_b.png`
- **Uso:** Decoração e obstáculos dos mapas

```
a circular stone altar with a ring of glowing gold runes, runes all different from each other and different from variation A, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `prop_bau` · FALTA

Baú de recompensa.

- **Tamanho:** 1024x1024 (um objeto por imagem)
- **Fundo:** verde
- **Destino:** `assets/props/bau.png`
- **Uso:** Decoração e obstáculos dos mapas

```
a small ornate wooden chest with gold trim, closed, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `prop_estandarte_time_azul` · FALTA

Estandarte do time azul.

- **Tamanho:** 1024x1024 (um objeto por imagem)
- **Fundo:** verde
- **Destino:** `assets/props/estandarte_time_azul.png`
- **Uso:** Decoração e obstáculos dos mapas

```
a tall hanging banner on a pole, blue cloth with a gold sun emblem, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `prop_estandarte_time_vermelho` · FALTA

Estandarte do time vermelho.

- **Tamanho:** 1024x1024 (um objeto por imagem)
- **Fundo:** verde
- **Destino:** `assets/props/estandarte_time_vermelho.png`
- **Uso:** Decoração e obstáculos dos mapas

```
a tall hanging banner on a pole, red cloth with a gold sun emblem, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

## Ícones de skill

### `icone_war_0` · FALTA

Ícone da skill 'Combo' de Valeron.

- **Tamanho:** 256x256 (o jogo reduz para 64x64)
- **Fundo:** verde
- **Destino:** `assets/ui/icones/war_0.png`
- **Uso:** Barra de skills do HUD (hoje o ícone é desenhado por código em interface/ui.gd icon())

```
square skill icon for a fantasy game ability, three quick sword slashes, steel and gold color scheme, bold readable silhouette, dark background inside the icon, thin gold square frame, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_war_1` · FALTA

Ícone da skill 'Sísmico' de Valeron.

- **Tamanho:** 256x256 (o jogo reduz para 64x64)
- **Fundo:** verde
- **Destino:** `assets/ui/icones/war_1.png`
- **Uso:** Barra de skills do HUD (hoje o ícone é desenhado por código em interface/ui.gd icon())

```
square skill icon for a fantasy game ability, a shockwave of rock along the ground, steel and gold color scheme, bold readable silhouette, dark background inside the icon, thin gold square frame, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_war_2` · FALTA

Ícone da skill 'Guarda' de Valeron.

- **Tamanho:** 256x256 (o jogo reduz para 64x64)
- **Fundo:** verde
- **Destino:** `assets/ui/icones/war_2.png`
- **Uso:** Barra de skills do HUD (hoje o ícone é desenhado por código em interface/ui.gd icon())

```
square skill icon for a fantasy game ability, a raised golden shield, steel and gold color scheme, bold readable silhouette, dark background inside the icon, thin gold square frame, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_war_3` · FALTA

Ícone da skill 'Quebra-Terra' de Valeron.

- **Tamanho:** 256x256 (o jogo reduz para 64x64)
- **Fundo:** verde
- **Destino:** `assets/ui/icones/war_3.png`
- **Uso:** Barra de skills do HUD (hoje o ícone é desenhado por código em interface/ui.gd icon())

```
square skill icon for a fantasy game ability, a giant sword smashing the ground, steel and gold color scheme, bold readable silhouette, dark background inside the icon, thin gold square frame, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_war_4` · FALTA

Ícone da skill 'Investida' de Valeron.

- **Tamanho:** 256x256 (o jogo reduz para 64x64)
- **Fundo:** verde
- **Destino:** `assets/ui/icones/war_4.png`
- **Uso:** Barra de skills do HUD (hoje o ícone é desenhado por código em interface/ui.gd icon())

```
square skill icon for a fantasy game ability, a warrior charging forward, steel and gold color scheme, bold readable silhouette, dark background inside the icon, thin gold square frame, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_arc_0` · FALTA

Ícone da skill 'Tiro' de Lyra.

- **Tamanho:** 256x256 (o jogo reduz para 64x64)
- **Fundo:** verde
- **Destino:** `assets/ui/icones/arc_0.png`
- **Uso:** Barra de skills do HUD (hoje o ícone é desenhado por código em interface/ui.gd icon())

```
square skill icon for a fantasy game ability, a single glowing arrow, green and gold color scheme, bold readable silhouette, dark background inside the icon, thin gold square frame, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_arc_1` · FALTA

Ícone da skill 'Perfurante' de Lyra.

- **Tamanho:** 256x256 (o jogo reduz para 64x64)
- **Fundo:** verde
- **Destino:** `assets/ui/icones/arc_1.png`
- **Uso:** Barra de skills do HUD (hoje o ícone é desenhado por código em interface/ui.gd icon())

```
square skill icon for a fantasy game ability, an arrow piercing through two targets, green and gold color scheme, bold readable silhouette, dark background inside the icon, thin gold square frame, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_arc_2` · FALTA

Ícone da skill 'Armadilha' de Lyra.

- **Tamanho:** 256x256 (o jogo reduz para 64x64)
- **Fundo:** verde
- **Destino:** `assets/ui/icones/arc_2.png`
- **Uso:** Barra de skills do HUD (hoje o ícone é desenhado por código em interface/ui.gd icon())

```
square skill icon for a fantasy game ability, a spiked snare trap, green and gold color scheme, bold readable silhouette, dark background inside the icon, thin gold square frame, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_arc_3` · FALTA

Ícone da skill 'Chuva' de Lyra.

- **Tamanho:** 256x256 (o jogo reduz para 64x64)
- **Fundo:** verde
- **Destino:** `assets/ui/icones/arc_3.png`
- **Uso:** Barra de skills do HUD (hoje o ícone é desenhado por código em interface/ui.gd icon())

```
square skill icon for a fantasy game ability, arrows raining from the sky, green and gold color scheme, bold readable silhouette, dark background inside the icon, thin gold square frame, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_arc_4` · FALTA

Ícone da skill 'Rolamento' de Lyra.

- **Tamanho:** 256x256 (o jogo reduz para 64x64)
- **Fundo:** verde
- **Destino:** `assets/ui/icones/arc_4.png`
- **Uso:** Barra de skills do HUD (hoje o ícone é desenhado por código em interface/ui.gd icon())

```
square skill icon for a fantasy game ability, a quick dodge roll, green and gold color scheme, bold readable silhouette, dark background inside the icon, thin gold square frame, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_mag_0` · FALTA

Ícone da skill 'Estilhaço' de Thalion.

- **Tamanho:** 256x256 (o jogo reduz para 64x64)
- **Fundo:** verde
- **Destino:** `assets/ui/icones/mag_0.png`
- **Uso:** Barra de skills do HUD (hoje o ícone é desenhado por código em interface/ui.gd icon())

```
square skill icon for a fantasy game ability, ice shards shattering, cyan and white color scheme, bold readable silhouette, dark background inside the icon, thin gold square frame, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_mag_1` · FALTA

Ícone da skill 'Lança' de Thalion.

- **Tamanho:** 256x256 (o jogo reduz para 64x64)
- **Fundo:** verde
- **Destino:** `assets/ui/icones/mag_1.png`
- **Uso:** Barra de skills do HUD (hoje o ícone é desenhado por código em interface/ui.gd icon())

```
square skill icon for a fantasy game ability, an ice spear, cyan and white color scheme, bold readable silhouette, dark background inside the icon, thin gold square frame, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_mag_2` · FALTA

Ícone da skill 'Muralha' de Thalion.

- **Tamanho:** 256x256 (o jogo reduz para 64x64)
- **Fundo:** verde
- **Destino:** `assets/ui/icones/mag_2.png`
- **Uso:** Barra de skills do HUD (hoje o ícone é desenhado por código em interface/ui.gd icon())

```
square skill icon for a fantasy game ability, a wall of ice, cyan and white color scheme, bold readable silhouette, dark background inside the icon, thin gold square frame, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_mag_3` · FALTA

Ícone da skill 'Zero Abs.' de Thalion.

- **Tamanho:** 256x256 (o jogo reduz para 64x64)
- **Fundo:** verde
- **Destino:** `assets/ui/icones/mag_3.png`
- **Uso:** Barra de skills do HUD (hoje o ícone é desenhado por código em interface/ui.gd icon())

```
square skill icon for a fantasy game ability, a huge snowflake freezing everything, cyan and white color scheme, bold readable silhouette, dark background inside the icon, thin gold square frame, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_mag_4` · FALTA

Ícone da skill 'Blink' de Thalion.

- **Tamanho:** 256x256 (o jogo reduz para 64x64)
- **Fundo:** verde
- **Destino:** `assets/ui/icones/mag_4.png`
- **Uso:** Barra de skills do HUD (hoje o ícone é desenhado por código em interface/ui.gd icon())

```
square skill icon for a fantasy game ability, a teleport flash, cyan and white color scheme, bold readable silhouette, dark background inside the icon, thin gold square frame, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_dk_0` · FALTA

Ícone da skill 'Orbes' de Nyxar.

- **Tamanho:** 256x256 (o jogo reduz para 64x64)
- **Fundo:** verde
- **Destino:** `assets/ui/icones/dk_0.png`
- **Uso:** Barra de skills do HUD (hoje o ícone é desenhado por código em interface/ui.gd icon())

```
square skill icon for a fantasy game ability, three dark purple orbs, purple and black color scheme, bold readable silhouette, dark background inside the icon, thin gold square frame, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_dk_1` · FALTA

Ícone da skill 'Corrente' de Nyxar.

- **Tamanho:** 256x256 (o jogo reduz para 64x64)
- **Fundo:** verde
- **Destino:** `assets/ui/icones/dk_1.png`
- **Uso:** Barra de skills do HUD (hoje o ícone é desenhado por código em interface/ui.gd icon())

```
square skill icon for a fantasy game ability, a shadow chain, purple and black color scheme, bold readable silhouette, dark background inside the icon, thin gold square frame, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_dk_2` · FALTA

Ícone da skill 'Passo Sombrio' de Nyxar.

- **Tamanho:** 256x256 (o jogo reduz para 64x64)
- **Fundo:** verde
- **Destino:** `assets/ui/icones/dk_2.png`
- **Uso:** Barra de skills do HUD (hoje o ícone é desenhado por código em interface/ui.gd icon())

```
square skill icon for a fantasy game ability, a shadowy footstep, purple and black color scheme, bold readable silhouette, dark background inside the icon, thin gold square frame, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_dk_3` · FALTA

Ícone da skill 'Eclipse' de Nyxar.

- **Tamanho:** 256x256 (o jogo reduz para 64x64)
- **Fundo:** verde
- **Destino:** `assets/ui/icones/dk_3.png`
- **Uso:** Barra de skills do HUD (hoje o ícone é desenhado por código em interface/ui.gd icon())

```
square skill icon for a fantasy game ability, a black eclipse sun, purple and black color scheme, bold readable silhouette, dark background inside the icon, thin gold square frame, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_dk_4` · FALTA

Ícone da skill 'Névoa' de Nyxar.

- **Tamanho:** 256x256 (o jogo reduz para 64x64)
- **Fundo:** verde
- **Destino:** `assets/ui/icones/dk_4.png`
- **Uso:** Barra de skills do HUD (hoje o ícone é desenhado por código em interface/ui.gd icon())

```
square skill icon for a fantasy game ability, dark purple mist, purple and black color scheme, bold readable silhouette, dark background inside the icon, thin gold square frame, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_brom_0` · FALTA

Ícone da skill 'Martelada' de Brom.

- **Tamanho:** 256x256 (o jogo reduz para 64x64)
- **Fundo:** verde
- **Destino:** `assets/ui/icones/brom_0.png`
- **Uso:** Barra de skills do HUD (hoje o ícone é desenhado por código em interface/ui.gd icon())

```
square skill icon for a fantasy game ability, a heavy hammer strike, orange and red color scheme, bold readable silhouette, dark background inside the icon, thin gold square frame, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_brom_1` · FALTA

Ícone da skill 'Terremoto' de Brom.

- **Tamanho:** 256x256 (o jogo reduz para 64x64)
- **Fundo:** verde
- **Destino:** `assets/ui/icones/brom_1.png`
- **Uso:** Barra de skills do HUD (hoje o ícone é desenhado por código em interface/ui.gd icon())

```
square skill icon for a fantasy game ability, cracked ground with fire, orange and red color scheme, bold readable silhouette, dark background inside the icon, thin gold square frame, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_brom_2` · FALTA

Ícone da skill 'Rugido' de Brom.

- **Tamanho:** 256x256 (o jogo reduz para 64x64)
- **Fundo:** verde
- **Destino:** `assets/ui/icones/brom_2.png`
- **Uso:** Barra de skills do HUD (hoje o ícone é desenhado por código em interface/ui.gd icon())

```
square skill icon for a fantasy game ability, a roaring face with sound waves, orange and red color scheme, bold readable silhouette, dark background inside the icon, thin gold square frame, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_brom_3` · FALTA

Ícone da skill 'Colosso' de Brom.

- **Tamanho:** 256x256 (o jogo reduz para 64x64)
- **Fundo:** verde
- **Destino:** `assets/ui/icones/brom_3.png`
- **Uso:** Barra de skills do HUD (hoje o ícone é desenhado por código em interface/ui.gd icon())

```
square skill icon for a fantasy game ability, a giant fiery colossus silhouette, orange and red color scheme, bold readable silhouette, dark background inside the icon, thin gold square frame, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_brom_4` · FALTA

Ícone da skill 'Avalanche' de Brom.

- **Tamanho:** 256x256 (o jogo reduz para 64x64)
- **Fundo:** verde
- **Destino:** `assets/ui/icones/brom_4.png`
- **Uso:** Barra de skills do HUD (hoje o ícone é desenhado por código em interface/ui.gd icon())

```
square skill icon for a fantasy game ability, falling boulders, orange and red color scheme, bold readable silhouette, dark background inside the icon, thin gold square frame, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

## Ícones de itens

### `icone_mat_fragmento` · FALTA

Ícone do material Fragmento Rúnico.

- **Tamanho:** 256x256
- **Fundo:** verde
- **Destino:** `assets/ui/itens/fragmento.png`
- **Uso:** Mercado/inventário (data/itens.json)

```
inventory item icon, a chipped piece of white stone with a glowing cyan rune, centered, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_mat_ess_aco` · FALTA

Ícone do material Essência de Aço.

- **Tamanho:** 256x256
- **Fundo:** verde
- **Destino:** `assets/ui/itens/ess_aco.png`
- **Uso:** Mercado/inventário (data/itens.json)

```
inventory item icon, a small vial of liquid steel glowing gold, centered, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_mat_ess_fogo` · FALTA

Ícone do material Essência de Fogo.

- **Tamanho:** 256x256
- **Fundo:** verde
- **Destino:** `assets/ui/itens/ess_fogo.png`
- **Uso:** Mercado/inventário (data/itens.json)

```
inventory item icon, a small vial of swirling orange fire, centered, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_mat_ess_gelo` · FALTA

Ícone do material Essência de Gelo.

- **Tamanho:** 256x256
- **Fundo:** verde
- **Destino:** `assets/ui/itens/ess_gelo.png`
- **Uso:** Mercado/inventário (data/itens.json)

```
inventory item icon, a small vial of glowing cyan frost, centered, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_mat_ess_sombra` · FALTA

Ícone do material Essência de Sombra.

- **Tamanho:** 256x256
- **Fundo:** verde
- **Destino:** `assets/ui/itens/ess_sombra.png`
- **Uso:** Mercado/inventário (data/itens.json)

```
inventory item icon, a small vial of swirling purple shadow, centered, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_mat_ess_bosque` · FALTA

Ícone do material Essência do Bosque.

- **Tamanho:** 256x256
- **Fundo:** verde
- **Destino:** `assets/ui/itens/ess_bosque.png`
- **Uso:** Mercado/inventário (data/itens.json)

```
inventory item icon, a small vial with a green leaf glowing inside, centered, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `icone_mat_cristal` · FALTA

Ícone do material Cristal Ascendente.

- **Tamanho:** 256x256
- **Fundo:** verde
- **Destino:** `assets/ui/itens/cristal.png`
- **Uso:** Mercado/inventário (data/itens.json)

```
inventory item icon, a radiant multi-faceted cyan and gold crystal, centered, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

## Interface

### `ui_moldura_retrato` · FALTA

Moldura do retrato do herói no HUD.

- **Tamanho:** 512x512
- **Fundo:** verde
- **Destino:** `assets/ui/moldura_retrato.png`
- **Uso:** Interface

```
an ornate round portrait frame of white stone and gold with a cyan gem at the bottom, empty transparent-looking center filled with green, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `ui_painel_9slice` · FALTA

Painel de menu (9-slice).

- **Tamanho:** 512x512
- **Fundo:** verde
- **Destino:** `assets/ui/painel_9slice.png`
- **Uso:** Interface

```
a rectangular UI panel of dark blue stone with gold corner ornaments and a thin gold border, plain flat center so it can be stretched, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `ui_botao` · FALTA

Botão normal / apertado.

- **Tamanho:** 1024x512
- **Fundo:** verde
- **Destino:** `assets/ui/botao.png`
- **Uso:** Interface

```
two UI buttons side by side, left normal, right pressed (darker, shifted down 2 pixels), dark stone with gold border, plain center for text, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `ui_barra_vida` · FALTA

Moldura da barra de vida e mana.

- **Tamanho:** 1024x256
- **Fundo:** verde
- **Destino:** `assets/ui/barra_vida.png`
- **Uso:** Interface

```
an empty horizontal health bar frame and a thinner mana bar frame below it, gold and white stone, empty inside, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `ui_moldura_minimapa` · FALTA

Moldura do minimapa.

- **Tamanho:** 512x512
- **Fundo:** verde
- **Destino:** `assets/ui/moldura_minimapa.png`
- **Uso:** Interface

```
a square minimap frame of white stone and gold with small compass marks, empty center, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `ui_tooltip` · FALTA

Caixa de dica (tooltip).

- **Tamanho:** 512x256
- **Fundo:** verde
- **Destino:** `assets/ui/tooltip.png`
- **Uso:** Interface

```
a small parchment-style tooltip box with gold corners, plain center, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `ui_fundo_menu` · FALTA

Fundo do menu principal.

- **Tamanho:** 1920x1080
- **Fundo:** cheio
- **Destino:** `assets/ui/fundo_menu.png`
- **Uso:** Interface

```
wide scenic background of floating sky ruins at sunrise above clouds, large empty space in the center for the logo and buttons, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, full scene edge to edge, no text.
```

### `ui_tela_carregando` · FALTA

Tela de carregamento.

- **Tamanho:** 1920x1080
- **Fundo:** cheio
- **Destino:** `assets/ui/tela_carregando.png`
- **Uso:** Interface

```
wide scenic illustration of a giant stone arena on a floating island under a starry sky, empty space at the bottom for a progress bar, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, full scene edge to edge, no text.
```

### `ui_icones_modo` · FALTA

Ícones dos modos de jogo.

- **Tamanho:** 1024x256
- **Fundo:** verde
- **Destino:** `assets/ui/icones_modo.png`
- **Uso:** Interface

```
four square icons in a row: two crossed swords (team battle), a crown (free for all), a skull (survival), a flag (capture), gold on dark stone, 16-bit pixel art for a top-down 3/4 view fantasy arena game (slight high camera angle), crisp hard pixel edges, no anti-aliasing, no glow blur, no gradients, limited palette (max 16 colors), sky-ruins fantasy theme: weathered white stone, gold trim, glowing cyan crystals, soft daylight from top-left, on a flat pure green #00FF00 background, the object fully inside the image with empty margin, no shadow on the background, no text.
```

### `ui_indicador_armadilha` · FALTA

Indicador da armadilha da Lyra (faltou na folha).

- **Tamanho:** 512x512
- **Fundo:** preto
- **Destino:** `assets/ui/indicador_armadilha.png`
- **Uso:** Interface

```
small hidden trap trigger circle seen from above, dotted ring with a single rune in the center, plain white lines so the game can tint it, soft glow allowed, on pure black #000000 background, the whole effect fully inside each cell with margin, no text.
```

### `ui_indicador_perigo_sem_simbolo` · OPCIONAL

Zona de perigo só com listras (opcional).

- **Tamanho:** 512x512
- **Fundo:** preto
- **Destino:** `assets/ui/indicador_perigo_sem_simbolo.png`
- **Uso:** Interface

```
red circular danger zone seen from above, thick red ring with diagonal red stripes inside, no warning triangle symbol, on pure black #000000 background, the whole effect fully inside each cell with margin, no text.
```

### `cursores` · FEITO

4 cursores (seta, espada, mão, retícula).

- **Destino:** `assets/ui/cursores/`

### `indicadores_skill` · FEITO

8 indicadores de skill v2 (linha, cone, área, dash, retângulo, alvo, alcance, perigo). Convertidos para branco e pintados por código.

- **Destino:** `assets/ui/indicadores/`

## Mapas

### `ceu_ruinas_17` · FEITO

Portal com estandartes e altar circular (no mapa grande). As outras 15 peças das ruínas ainda não entraram.

- **Destino:** `assets/props/portal_estandartes.png e altar_circular.png`
