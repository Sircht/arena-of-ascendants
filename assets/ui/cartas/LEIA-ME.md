# Artes das cartas do Modo Caos

Uma arte por carta, em pixel art detalhada: `<id>.png`, onde `<id>` é o `id`
da carta em `data/cartas.json` (ex.: `rei_da_colina.png` = Rei da Colina).

- PNG transparente, 512x512, arte travada em grade 128x128 (pixel duro,
  paleta de 32 cores). Sem moldura e sem texto: a moldura, a raridade e a
  família continuam desenhadas pelo código.
- Quem desenha é `interface/ui_cards.gd`: `desenhar_arte()` na janela grande
  da carta e `icon_carta()` nos tamanhos pequenos (build, placar, pódio,
  painel de rivais). O projeto já usa filtro Nearest
  (`textures/canvas_textures/default_texture_filter=0`), então o pixel não borra.
- **Carta sem arquivo aqui cai no ícone genérico** do campo `icone` do
  `cartas.json` — nada quebra. Para dar arte a uma carta nova, basta salvar
  o PNG com o nome do `id` nesta pasta.

Estado: 71 de 71 cartas gerais com arte (Ímã de Ouro e Pele de Magma foram
geradas depois, no mesmo estilo). As 12 cartas de herói (2 por personagem,
campo `herois` com um só herói e `unica: true`) ainda usam o ícone genérico
até ganharem arte própria.
