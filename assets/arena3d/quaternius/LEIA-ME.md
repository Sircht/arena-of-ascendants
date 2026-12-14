# Quaternius (CC0) no mapa da arena

Peças escolhidas de dois packs gratuitos do Quaternius, licença **CC0 1.0** (domínio público, pode redistribuir).

## natureza/ (Ultimate Stylized Nature)
- Origem: espelho Godot `walterpalladino/godot-quaternius-ultimate-stylized-nature` no GitHub (modelos CC0 do Quaternius; os `.tres`/`.tscn` do espelho são MIT, ver `natureza/LICENCA-MIT-walterpalladino.txt`).
- 16 peças em `natureza/pecas/`: 3 árvores (bordo, comum, bétula), 4 arbustos, 2 tufos de flores, 2 de grama, 3 rochas e 2 plantas.
- Texturas reduzidas para 512 px (cor) e 256 px (normal). Os originais tinham até 23 MB cada.

## vila/ (Medieval Village MegaKit, versão FREE)
- Origem: espelho `J-Ponzo/gltf-medieval-village-megakit` (cópia da versão itch.io de 22/04/2025, CC0, ver `vila/LICENCA-CC0-QUATERNIUS.txt`).
- 8 adereços: caixote, carroça, cerca de madeira (2), cerca de ferro, borda de pedra e trepadeiras (2). As 168 peças de casa ficaram de fora porque o mapa já tem casas próprias.

## Onde entram
`arena3d/mapa_modular.gd`, função `_natureza_quaternius`: árvores, rochas e arbustos nas ilhas flutuantes; arbustos, flores, cercas e trepadeiras na beira de fora das plataformas, atrás do público; carroça e caixotes nos cantos. Nada disto fica dentro da área de luta nem tem colisão de jogo.
Para desligar: `-- --sem-quaternius`.
