# Arena dos Anéis: o mapa definitivo, montado do kit modular

Desde 14/12/2026 esta arena é o mapa padrão do modo 3D. `jogo_base.gd` chama `criar_mapa(args)`:
sem flag monta `mapa_modular.gd` (esta arena), `--ilha` abre a Ilha-Templo v2 da build-60 e
`--pedraluz` abre a cidade antiga.

```
godot --path . arena3d/jogo_base.tscn            # Arena dos Anéis
godot --path . arena3d/jogo_base.tscn -- --ilha  # Ilha-Templo da build-60, para comparar
```

Texturas que os materiais do kit usam (e prompts para gerar): [TEXTURAS.md](TEXTURAS.md).

## 1. Planta e topologia

Ilha redonda (raio 29,5 m, grade de 60 × 60 m em células de 2 m) com simetria espelhada
L-O. O jogo de time nasce nas praças Oeste e Leste (`spawns_times` [-24, 0] e [24, 0]).

```
                  Templo do Mirante (N, neutro)
           Jardim NO  ·  portão N (arco)  ·  Jardim NE
                 ┌──────── anel do meio (15–16 m) ────────┐
   Praça O ═ponte═╡   Anel de Ronda (8–15 m)              ╞═ponte═ Praça L
   (spawn O)  canal  ┌── anel interno (7–8 m) ──┐  canal   (spawn L)
                     │   Selo Solar (centro)    │
                     └─ 4 portões diagonais ────┘
                 └────────────────────────────────────────┘
           Casario SO ·  portão S (arco) + ponte S  · Casario SE
                  Portão das Comportas (S, neutro) com alavanca
```

- **Zonas** (10): Selo Solar, Anel de Ronda, Praça Oeste, Praça Leste, Templo do Mirante,
  Portão das Comportas, Jardim NO, Jardim NE, Casario SO e Casario SE (retângulos em
  `zonas` do layout).
- **Ligações** (20, em `ligacoes`): 4 portões diagonais de 4,2 m entre o Selo e a Ronda;
  4 portões cardeais (arcos) do anel do meio; 4 aberturas de canto; 8 estradas de borda.
  Cada zona tem grau 2 ou mais e o grafo continua ligado tirando qualquer ligação (teste L).
- **Loops**: Ronda em volta do Selo (loop interno) e estrada de borda (loop externo).
- **Gargalos**: pontes de 4 m sobre os canais O, L e S; portões de 4,2 m.
- **Visão**: muros altos (2,6 m) só no sentido N-S, nos lados L e O dos anéis; muros baixos
  (1 m) no N e no S, para a câmera ao sul nunca esconder o herói atrás de parede comprida.
  Peça alta com mais de 2 m no sentido L-O usa fade.
- **Água**: canais bloqueiam corpo e projétil (regra de `main.gd`); só as pontes cruzam.
- **Mirante** (ligado, hipótese): pisar na moldura do Templo do Mirante revela inimigos até
  18 m, mesmo atrás de parede. Desligar: `mecanicas.mirante.ativo = false`.
- **Pendentes** (só marcadores): alavanca das comportas e encher/secar os canais.

Números medidos pelo teste (`ferramentas/testes/teste_mapa_modular.gd`), na última suíte:
123 peças, 244 malhas, 158 retângulos de colisão, montagem em ~280 ms; os dois times
estão a 26,9 m do centro (diferença 0 %); maior trecho sem cobertura 5,3 m; maior linha
livre passando a 10 m do centro 29,0 m.

## 2. Critérios de aceite (todos automáticos)

| | Critério |
|---|---|
| A | dados válidos (peças, rotações 0/90/180/270, snap de 0,5 m) |
| B | toda peça apoiada em chão (cantos da pegada) |
| C | colisões sem sobreposição |
| D | desenho = colisão: vértices no chão do GLB dentro da colisão (+0,16 m) e colisão ≥ 60 % coberta |
| E | pontes com 4 m ou mais |
| F | tudo alcançável numa grade de 0,5 m com raio do herói 0,6 m |
| G | caminho dos dois spawns ao centro igual (±3 %, ≤ 8 s a 5 m/s); slots do 3x3 livres; spawns de time sem linha de visão; 8 primeiros spawns do FFA a ≥ 12 m |
| H | nenhum trecho sem cobertura maior que 5,5 m |
| I | simetria espelhada |
| J | nenhuma linha livre maior que 30 m a até 10 m do centro |
| K | nenhum bolsão de ≥ 20 m² atrás de gargalo de ≤ 3 m |
| L | grafo de zonas com grau ≥ 2 e sem ponte (2-aresta-conexo) |
| M | peça alta larga no sentido L-O tem fade; parede alta só N-S |
| N | fade acende com o herói logo ao norte da peça e não acende longe |
| R | Mirante revela dentro do raio e não fora |
| O | custo: montagem < 1500 ms, < 800 malhas, < 220 retângulos |
| P | os bots acham caminho com a grade A* real (`sim.BOT.grade`) |
| Q | sem flag abre a Arena dos Anéis; `--ilha` abre a Ilha-Templo da build-60 |

## 3. Kit modular

Grade do terreno de 2 m (ASCII no layout: `.` chão, `~` água, espaço = vazio); peças em
passos de 0,5 m e rotação 0/90/180/270. Pivô no centro da pegada, no chão. Colisão = os
retângulos `colisao` da peça, girados com ela (`girar_rect`). Cada peça tem um GLB feito por
`ferramentas/blender/kit_modular.py` (os 4 muros têm variante b); os materiais do GLB são
trocados pelos da paleta do mapa (`_mat`) pelo nome. `fade_modelo` liga o fade de câmera às
malhas do modelo.

| Peça | Categoria | Tamanho L×A×P (m) | Colisão | Altura de visão (m) | Fade | Tris | Uso |
|---|---|---|---|---|---|---|---|
| `muro_alto_2` | parede | 2.0×2.6×1.0 | 1 ret. | 2.6 | sim | 748 | Parede alta (bloqueia corpo, projétil e visão). Regra: só no sentido N-S (rot 90/270) ou com no máximo 2 m no sentido L-O, para não esconder o herói da câmera ao sul. |
| `muro_alto_4` | parede | 4.0×2.6×1.0 | 1 ret. | 2.6 | sim | 1144 | Parede alta (bloqueia corpo, projétil e visão). Regra: só no sentido N-S (rot 90/270) ou com no máximo 2 m no sentido L-O, para não esconder o herói da câmera ao sul. |
| `muro_baixo_2` | parede | 2.0×1.1×1.0 | 1 ret. | 1.1 | não | 484 | Mureta (cobertura baixa: bloqueia corpo e projétil, não a visão). Livre em qualquer sentido. |
| `muro_baixo_4` | parede | 4.0×1.1×1.0 | 1 ret. | 1.1 | não | 748 | Mureta (cobertura baixa: bloqueia corpo e projétil, não a visão). Livre em qualquer sentido. |
| `pilar` | pilar | 1.0×2.8×1.0 | 1 ret. | 2.8 | sim | 308 | Pilar alto: canto de muro, ponta de portão, quebra de linha de visão pontual. |
| `arco_portao` | portao | 6.0×3.6×1.0 | 2 ret. | 3.2 | sim | 660 | Portão de 4 m livres entre dois pilares; o lintel (sem colisão) some quando o herói passa por baixo. |
| `pedestal` | cobertura | 1.0×1.0×1.0 | 1 ret. | 1.0 | não | 224 | Cobertura baixa de 1 m com chama (ponto de referência). |
| `altar_selo` | objetivo | 2.0×1.0×2.0 | 1 ret. | 1.0 | não | 432 | Altar do Selo Solar no centro: quebra as linhas retas que cruzam o mapa pelo meio. |
| `caixote` | cobertura | 1.0×1.0×1.0 | 1 ret. | 1.0 | não | 396 | Caixote de carga (cobertura baixa). |
| `barris` | cobertura | 2.0×1.0×1.0 | 1 ret. | 1.0 | não | 848 | Par de barris (cobertura baixa de 2 m). |
| `casa_pequena` | predio | 4.0×3.4×4.0 | 1 ret. | 3.4 | sim | 672 | Casa de 4 x 4 m (bloqueia visão). Telhado e paredes somem quando tapam o herói. |
| `casa_grande` | predio | 6.0×3.8×4.0 | 1 ret. | 3.8 | sim | 804 | Casa de 6 x 4 m (bloqueia visão), só nos bordos da ilha. |
| `torre_mirante` | marco | 3.0×4.6×3.0 | 1 ret. | 4.6 | sim | 776 | Torre do Mirante (marco do norte, bloqueia visão). Mecânica de revelar: pendente. |
| `comporta` | marco | 6.0×1.4×1.2 | 1 ret. | 1.4 | sim | 608 | Comporta do sul (cobertura baixa, marco). Pilares visuais somem ao tapar o herói. |
| `alavanca` | mecanica | 1.0×1.3×1.0 | 1 ret. | 1.0 | não | 212 | Alavanca das comportas (marcador). Regra de encher/secar canais: pendente. |
| `arvore` | natureza | 1.0×3.2×1.0 | 1 ret. | 3.2 | sim | 588 | Árvore: tronco de 1 m bloqueia visão; a copa some quando tapa o herói. |
| `moita` | natureza | 3.0×0.9×2.4 | nenhuma | 0.0 | não | 180 | Moita: sem colisão; quem está dentro some para o inimigo (regra das moitas do main.gd). |
| `lanterna` | decor | 0.6×1.6×0.6 | 1 ret. | 1.0 | não | 128 | Poste de lanterna sobre base de 0,6 m (a base desenha a colisão). |
| `placa_mirante` | mecanica | 7.0×0.06×7.0 | nenhuma | 0.0 | não | 352 | Moldura de bronze no chão que marca a área do Mirante (quem pisa dentro enxerga por cima das paredes). Sem colisão. |
| `degraus` | decor | 4.0×0.16×1.0 | nenhuma | 0.0 | não | 176 | Degraus só visuais (a simulação é plana): sugerem desnível nos portões. Sem colisão. |

## 4. Zonas × peças

| Zona | `muro_alto_2` | `muro_alto_4` | `muro_baixo_2` | `muro_baixo_4` | `pilar` | `arco_portao` | `pedestal` | `altar_selo` | `caixote` | `barris` | `casa_pequena` | `torre_mirante` | `comporta` | `alavanca` | `arvore` | `moita` | `lanterna` | `placa_mirante` | `degraus` | Total |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Selo Solar |  |  |  |  |  |  | 4 | 1 |  |  |  |  |  |  |  |  |  |  |  | 5 |
| Anel de Ronda | 6 |  | 6 |  | 8 |  | 4 |  | 6 | 4 |  |  |  |  |  |  |  |  | 4 | 38 |
| Praça Oeste |  |  |  | 2 | 2 |  |  |  |  |  |  |  |  |  |  |  | 2 |  |  | 6 |
| Praça Leste |  |  |  | 2 | 2 |  |  |  |  |  |  |  |  |  |  |  | 2 |  |  | 6 |
| Templo do Mirante |  |  | 2 |  |  |  | 2 |  |  |  |  | 1 |  |  | 2 | 2 | 2 | 1 |  | 12 |
| Portão das Comportas |  |  |  |  |  |  | 2 |  |  | 2 |  |  | 1 | 1 |  |  | 2 |  |  | 8 |
| Jardim NO |  |  |  |  |  |  |  |  | 1 |  |  |  |  |  | 3 | 1 |  |  |  | 5 |
| Jardim NE |  |  |  |  |  |  |  |  | 1 |  |  |  |  |  | 3 | 1 |  |  |  | 5 |
| Casario SO |  |  |  |  |  |  |  |  |  |  | 1 |  |  |  | 1 | 1 |  |  |  | 3 |
| Casario SE |  |  |  |  |  |  |  |  |  |  | 1 |  |  |  | 1 | 1 |  |  |  | 3 |
| anel do meio (15 a 16 m, entre zonas) |  | 8 |  | 8 | 8 | 4 |  |  |  |  |  |  |  |  | 4 |  |  |  |  | 32 |

Total de instâncias: 123

## 5. Como editar

- Mexer só no layout: edite `data/mapas3d/arena_definitiva.json` (`terreno`, `pecas` =
  `[id, x, z, rot]`, spawns, loot, zonas, ligações, mecânicas) e rode o teste.
- Gerar os dois JSON pelos scripts (mais fácil para mudanças grandes):
  `python3 ferramentas/mapa/gerar_json.py` (lê `ferramentas/mapa/kit.py` e `layout.py`);
  `python3 ferramentas/mapa/valida.py data/mapas3d /tmp/previa.png` faz uma checagem rápida
  em Python e uma prévia de cima.
- Modelar ou mudar uma peça: `python3 ferramentas/blender/kit_modular.py <peca>` (precisa de
  `pip install bpy`), depois `godot --headless --path . --import`.
- Testes: `godot --headless --path . -s res://ferramentas/testar_um.gd -- teste_mapa_modular`
  e a suíte inteira com `-s res://ferramentas/testar.gd`.
- Prints de QC (precisam de tela; em servidor use `xvfb-run`):
  - mapa: `-s res://ferramentas/print_mapa_modular.gd -- <pasta> [graus]`
  - peça: `-s res://ferramentas/print_peca_kit.gd -- <pasta> <peca>` (6 vistas) ou
    `-- <pasta> <peca>[@b] vitrine` (vista única de catálogo)

## 6. Heróis novos nesta branch

> Lyra: desde 21/12/2026 o modelo sai de `ferramentas/blender/lyra/gerar_lyra.py` (guia em `docs/lyra_3d/LEIA-ME.md`). O texto abaixo vale para o modelo antigo dela.

Lyra (arc) e Thalion (mag) em 3D, feitos por `ferramentas/blender/heroi_lyra.py` e
`heroi_thalion.py` sobre `heroi_base.py`, no mesmo padrão dos GLB atuais (uma malha por osso,
rig em T, materiais lisos, clipes a 24 fps). Blocos `arc` e `mag` em `data/herois_3d.json`;
`vel_ref` medido pelo `teste_passada`. QC de vistas: `-s res://ferramentas/print_heroi_vistas.gd
-- <pasta> <classe> [glb|-] [vizinho] [poses]`.

## 7. Decisões que ficam para o Christopher (hipóteses reversíveis)

- Ângulo de câmera 50° (prints a 60° só para comparar; nada foi mudado na câmera).
- Mirante ligado com raio de 18 m.
- Regras da alavanca e dos canais (precisam de sincronia de rede): só marcadores.
- Arena dos Anéis é o padrão desde 14/12 (decisão do Christopher); a Ilha-Templo da build-60 abre com `-- --ilha`. Para voltar, troque o `return` final de `criar_mapa`.
- Pares de spawn do FFA em duplas.
