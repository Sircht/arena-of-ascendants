# Texturas dos assets modelados (kit da Arena dos Anéis + Lyra + Thalion)

Lista tirada dos materiais e UVs reais dos assets polidos (`assets/arena3d/kit/relatorio_kit.json`,
`arena3d/mapa_ilha.gd::_mat`, `arena3d/mapa_modular.gd::_mat`). Só entram texturas que um material
dos assets realmente lê. Nada de normal/roughness/AO: o jogo roda no renderer `gl_compatibility` e os
materiais do mapa usam **só albedo** (o relevo vem da própria pintura, como nas texturas atuais).

## Como as texturas entram no jogo

- **Pedra, mármore, telha e madeira** são aplicadas em **triplanar de mundo** (`uv1_world_triplanar`).
  As UVs dos GLB não são usadas para elas, então a textura **tem de ser seamless nos dois eixos (X e Y)**
  e não pode ter direção “de cima/de baixo” forte (cai nas paredes e nos topos ao mesmo tempo).
- A cor final é `textura × tinta` (a tinta fica no código). Por isso **pedra e mármore pedem uma imagem clara
  e quase neutra**: uma só `pedra_mural.png` vira pedra clara, pedra escura, arenito e basalto pela tinta.
- **Estandarte** é a única textura com UV própria (quad 0..1), não tileável.
- **Lyra e Thalion não têm UVs nem texturas** (materiais de cor lisa por parte, no estilo dos outros heróis
  GLB do jogo). Não há textura a gerar para eles.

## Tabela

| # | Arquivo (caminho no projeto) | Situação | Material(is) → peças | Tamanho | Tileável | Canais | Formato / cor |
|---|---|---|---|---|---|---|---|
| 1 | `assets/arena3d/pedra_mural.png` | já existe no main; gerar só para substituir | `pedra_mural`, `pedra_mural_escura`, `arenito`, `basalto` → alavanca, altar_selo, arco_portao, casa_grande, casa_pequena, comporta, lanterna, muro_alto_2, muro_alto_2_b, muro_alto_4, muro_alto_4_b, muro_baixo_2, muro_baixo_2_b, muro_baixo_4, muro_baixo_4_b, pedestal, pilar, torre_mirante (18 peças) | 512 × 512 | sim, X e Y | albedo | PNG RGB(A opaco), sRGB |
| 2 | `assets/arena3d/marmore_chao.png` | já existe no main; gerar só para substituir | `marmore_ilha`, `arenito_topo` → altar_selo, arco_portao, casa_grande, casa_pequena, comporta, degraus, muro_alto_2, muro_alto_2_b, muro_alto_4, muro_alto_4_b, pedestal, pilar, placa_mirante, torre_mirante (14 peças) e o piso | 512 × 512 | sim, X e Y | albedo | PNG RGB(A opaco), sRGB |
| 3 | `assets/arena3d/telha.png` | já existe no main; gerar só para substituir | `telha_ilha` → casa_grande, casa_pequena, torre_mirante | 512 × 512 | sim, X e Y | albedo | PNG RGB(A opaco), sRGB |
| 4 | `assets/arena3d/madeira.png` | **nova** (hoje é madeira procedural de 64 px) | `madeira` → caixote, barris, comporta, casa_grande, casa_pequena, torre_mirante, arvore (tronco) — 7 peças | 512 × 512 | sim, X e Y | albedo | PNG RGB, sRGB |
| 6 | `assets/arena3d/bronze.png` | **nova** (hoje cor lisa) | `bronze` → frisos, cantoneiras, arandelas e detalhes de 22 peças (todas menos arvore e moita) | 512 × 512 | sim, X e Y | albedo (metálico 0.55 e rugosidade 0.42 ficam no código) | PNG RGB, sRGB |
| 7 | `assets/arena3d/basalto.png` | **nova** (hoje é a pedra_mural tingida de escuro) | `basalto` → muro_baixo_2, muro_baixo_2_b, muro_baixo_4, muro_baixo_4_b, muro_alto_2_b, muro_alto_4_b | 512 × 512 | sim, X e Y | albedo | PNG RGB, sRGB |
| 8 | `assets/arena3d/folhagem.png` | **nova** (hoje cor lisa) | `moita`, `moita_clara` → moita (a clara usa a mesma imagem com tinta mais clara) | 512 × 512 | sim, X e Y | albedo | PNG RGB, sRGB |
| 5 | `assets/arena3d/estandarte.png` | já existe no main; gerar só para substituir | `estandarte_ilha` → estandartes do arco_portao e da torre_mirante | 256 × 512 (1:2, vertical) | não | albedo | PNG RGB(A opaco), sRGB |

Materiais dos assets que **ficam sem textura** (cor lisa de propósito, leitura limpa a 50°):
`barril` (pontas vermelhas da alavanca e faixas dos barris, áreas pequenas), `runa` (emissivo do altar_selo),
`copa_ilha` (copa da árvore, textura de pixel procedural do próprio jogo, igual à grama), `lampada` (lanterna,
emissiva).

As nº 4, 6, 7 e 8 são **novas** e são as que mais melhoram a aparência (madeira, bronze, pedra escura e arbusto
deixam de ser cor lisa). As nº 1, 2, 3 e 5 já existem e servem; refazer é opcional.

## Estilo

Tirado das texturas atuais: pintura à mão estilizada, tons quentes e claros, contorno suave,
pouco ruído fino, leitura em vista de cima a média distância, sem emenda nas bordas e sem texto.

## Depois de trocar

1. Redimensionar para o tamanho da tabela (512 × 512, ou 256 × 512 no estandarte) e gravar como PNG sRGB
   no caminho exato.
2. Conferir a costura (deve dar poucas unidades, como as atuais, 2 a 6):
   ```
   python3 -c "from PIL import Image; import numpy as np, sys; a=np.asarray(Image.open(sys.argv[1]).convert('RGB')).astype(float); print('LR', abs(a[:,0]-a[:,-1]).mean().round(1), 'TB', abs(a[0]-a[-1]).mean().round(1))" assets/arena3d/madeira.png
   ```
3. Abrir o editor (ou `godot --headless --path . --import`) para importar.
4. As novas (`madeira`, `bronze`, `basalto`, `folhagem`) entram sozinhas: `TEX_OPCIONAIS` em
   `mapa_modular.gd` usa cada textura quando o arquivo existe e, sem ela, o material fica como estava.
   Escala e tinta de cada uma estão nessa tabela do código (madeira e bronze repetem a cada ~1,8 m, basalto a
   cada ~5,6 m, folhagem a cada ~2,7 m). Só valem na Arena dos Anéis; o mapa do main não muda. As outras
   substituem o arquivo atual sem mudar código.

## Lote 2 (terreno, copa, arenito e Selo)

Já ligadas no código, todas opcionais:

| Arquivo | Onde entra | Ligação no código |
|---|---|---|
| `grama.png` | chão dos jardins (`,`) | `TEX_TERRENO["grama_kit"]`; sem o arquivo, volta à grama de pixel |
| `lajes_praca.png` | praças, templo (`.`) e pontes (`=`) | `TEX_TERRENO["lajes_kit"]`; sem o arquivo, volta ao `marmore_ilha` |
| `caminho_ronda.png` | anel de ronda e caminhos (`:`) | `TEX_TERRENO["ronda_kit"]`; sem o arquivo, volta ao `marmore_ilha` |
| `rocha_penhasco.png` | saia de rocha da borda da ilha | `TEX_TERRENO["penhasco_kit"]`; sem o arquivo, volta à `pedra_mural_escura` |
| `agua.png` | canais (`~`) | `TEX_TERRENO["agua_kit"]`; sem o arquivo, cor lisa |
| `copa_arvore.png` | copa da árvore | `TEX_OPCIONAIS["copa_ilha"]` |
| `arenito.png` | muros altos, casas, torre, arco | `TEX_OPCIONAIS["arenito"]` |
| `piso_selo.png` (1024 × 1024, não tileável) | praça do Selo Solar | `TEX_SELO`; sem o arquivo, o selo procedural |
| `barril_pintado.png` | aduelas vermelhas dos barris e pomo da alavanca | `TEX_OPCIONAIS["barril"]` |

Com textura, a célula do terreno usa a cor "com textura" de `TEX_TERRENO` (quase branca) no lugar
da cor do kit, porque a cor já vem da imagem.
