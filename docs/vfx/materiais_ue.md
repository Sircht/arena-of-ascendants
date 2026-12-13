# Materiais Unreal das 30 skills

> **RECEITA NÃO EXECUTADA.** Este documento foi escrito sem Unreal Engine: não existe UE neste ambiente nem no PC do dono (sem UnrealEditor, sem .uproject), não há Blender, nem acesso ao Google Drive ou ao ChatGPT. O Codex só existe como app desktop (sem CLI) e não atua no Unreal. Nada aqui foi aberto, compilado ou testado no editor. Gerado por `ferramentas/vfx_skills/gerar_receitas.py` a partir de `assets/vfx/skills/vfx_skills.json` (fonte única). Não edite à mão: mude o gerador e rode de novo.

O script `ferramentas/vfx_skills/ue_criar_materiais.py` tenta criar tudo isto automaticamente (não testado: sem Unreal aqui). Esta página é a referência para montar ou conferir à mão.

## Importar os PNG (sheets)

- **Alpha reto (straight) vs premultiplicado:** os sheets do pacote são **alpha reto** (cor cheia mesmo onde alpha < 1; `vfx_skills.json` → `flipbook.alpha`). O Unreal espera alpha reto no Texture2D, então **não** premultiplique ao exportar. Se uma ferramenta exportar premultiplicado (bordas escuras/halo preto no aditivo), refaça a exportação ou, em último caso, divida RGB pelo alpha no material (só no M_VFX_Translucido_Blend).
- No material **aditivo**, o alpha é usado só como máscara multiplicando a cor (Emissive = RGB × A × cor × intensidade); no **translúcido**, Emissive = RGB × cor e Opacity = A.
- Configuração do Texture2D: **sRGB = on**; Compression = **UserInterface2D (RGBA)** (sem perda de pixel art; = `TC_EDITOR_ICON` no Python) ou **BC7** se precisar economizar memória (confira a borda dos pixels); **Mip Gen Settings = NoMipmaps**; **Filter = Nearest**; Texture Group = UI ou Effects (sem streaming: Never Stream = on); Address X/Y = Clamp.
- Pixel art: quadros com tamanho exato do JSON, sem padding extra entre quadros (o Sub UV divide a textura em colunas×linhas iguais).

## Materiais mestres

Todos: Material Domain = Surface, Shading Model = Unlit, Two Sided = on, Usage: Niagara Sprites, Niagara Ribbons, Niagara Mesh Particles = on.

### M_VFX_Aditivo

Blend Mode = Additive. Nós:

1. `TextureSampleParameterSubUV` **Flipbook** (Particle SubUV: lê Sub Image Index e blend do Niagara; Sub UV Blending off no renderer para pixel art).
2. `ParticleColor` (cor/alpha que o Niagara escreve: User.Cor × Scale Color).
3. `VectorParameter` **Cor** (padrão branco) × `ScalarParameter` **Emissivo** (padrão 2,0).
4. `DynamicParameter` (Param1 renomeado **Erosao**, Param2 **EmissivoExtra**) → erosão: `Saturate((Flipbook.A − Erosao) / max(Suavidade, 0,01))` com `ScalarParameter` **Suavidade** = 0,05 (pixel art: deixe baixo para corte seco).
5. `DepthFade` (Fade Distance = `ScalarParameter` **DepthFade_cm** = 20) multiplicando o alpha final, para não cortar duro no chão.
6. Emissive Color = Flipbook.RGB × ParticleColor.RGB × Cor × Emissivo × (alpha erodido × ParticleColor.A × DepthFade).

### M_VFX_Translucido_Blend (alpha reto)

Blend Mode = Translucent, Lighting Mode = Volumetric NonDirectional (ou Surface ForwardShading desligado; é Unlit), Responsive AA off. Mesmos nós 1–5; Emissive = Flipbook.RGB × ParticleColor.RGB × Cor × Emissivo; **Opacity** = alpha erodido × ParticleColor.A × DepthFade. Use para coisas que precisam **escurecer** ou cobrir: buraco negro, muro de gelo, armadilha, corrente, marca do portal.

### M_VFX_Telegraph_Chao

Para `SM_vfx_quad_chao` / `SM_vfx_cone_telegraph` / `SM_vfx_faixa` / `SM_vfx_anel` deitados no chão (ou como Deferred Decal: Material Domain = Deferred Decal, Blend = Translucent; a versão mesh é a recomendada porque o Niagara controla a vida). Blend = Translucent, Unlit, Disable Depth Test off, Translucency Sort Priority −1 (fica sob os outros efeitos).

1. `TexCoord[0]` → `Distance` até `Constant2Vector (0,5; 0,5)` × 2 = **r** (0 no centro, 1 na borda). `StaticSwitchParameter` **RaioPeloV** (padrão false): se true, r = `TexCoord.V` (para `SM_vfx_cone_telegraph`/`SM_vfx_anel`, cujo UV v já é o raio).
2. Borda ("fresnel" radial): `SmoothStep(1 − Largura, 1 − Largura×0,5, r) × (1 − SmoothStep(0,98, 1,0, r))`, `ScalarParameter` **LarguraBorda** = 0,08 (≈ 6 px num círculo de 150 px).
3. Preenchimento: `(1 − Step(1, r)) × OpacidadePreench × (0,75 + 0,25 × Sine(Time × PulsoHz × 2π))`, **OpacidadePreench** = 0,18, **PulsoHz** = 4.
4. Progresso (enche durante o atraso): `DynamicParameter` **Progresso** (0→1 escrito pelo Niagara com Normalized Age) → `(1 − Step(Progresso, r)) × 0,15` somado ao preenchimento.
5. Cone (máscara angular, para arcos > 90° como o Golpe Sísmico de 130°): d = UV − 0,5; ang = `Abs(Arctangent2(d.y, d.x))` (0 = direção +U = frente); meio = `Arco_graus` × π/360; **dentroArco** = `SmoothStep(0, 0,005, (meio − ang) × r)`; **bordaLado** = dentroArco × (1 − `SmoothStep(0, LarguraBorda, (meio − ang) × r)`) × dentro do círculo, zerada quando Arco_graus ≥ 359. Borda final = Max(borda do círculo × dentroArco, bordaLado); preenchimento × dentroArco. `ScalarParameter` **Arco_graus** = 360 (círculo) por padrão. O `SM_vfx_cone_telegraph` do pacote tem 90° fixos: use-o só para arcos ≤ 90° (com RaioPeloV = true).
6. Emissive = (Borda × CorBorda × BrilhoBorda) + (Preench × Cor); Opacity = Max(Borda × 0,9, Preench) × ParticleColor.A.

Parâmetros: **Cor** (preenchimento), **CorBorda** (núcleo), **BrilhoBorda** = 1,5, **LarguraBorda**, **OpacidadePreench**, **PulsoHz**, **Arco_graus**, **RaioPeloV**.

### Instâncias compartilhadas para malhas

- `MI_VFX_Malha_Aditiva` (pai M_VFX_Aditivo, Flipbook = textura branca `/Engine/EngineResources/WhiteSquareTexture`, Emissivo 2): anéis, estilhaços, colunas e faixas; a cor vem da Particle Color (User.Cor etc.). Mesh Renderer com Sub Image Size 1×1.
- `MI_VFX_Malha_Translucida` (pai M_VFX_Translucido_Blend, mesma textura branca, Emissivo 1): blocos da Muralha de Gelo e malhas que precisam cobrir o fundo.

### M_VFX_Distorcao (opcional)

Blend = Translucent, Refraction Mode = Pixel Normal Offset; Normal = textura de ruído tileável `T_VFX_ruido_tile` panorâmica (`Panner` 0,1/s) × `DynamicParameter` **Forca**; Opacity 0. Só em ultimates (ondas de choque) e só em High. Pixel art costuma ficar melhor **sem** distorção: deixe opcional.

## Material Instances por skill

Cada skill tem `MI_<id>` (flipbook) e, se tem área no chão, `MI_<id>_Chao` (filha de M_VFX_Telegraph_Chao, Cor = principal, CorBorda = núcleo). Cores abaixo em hex sRGB e já convertidas para linear (o que o VectorParameter espera).

| Skill | MI | Pai | T_ (textura) | Arquivo do sheet | Grade | Cor (lin) | Emissivo | MI de chão |
|---|---|---|---|---|---|---|---|---|
| war_b Combo | `MI_war_b` | `M_VFX_Aditivo` | `T_war_b_sheet` | `res://assets/vfx/skills/war/war_b_sheet.png` | 4×2, 24 fps | #ffc766 (1.0, 0.5711, 0.1329) | 2 | — |
| war_q Golpe Sísmico | `MI_war_q` | `M_VFX_Aditivo` | `T_war_q_sheet` | `res://assets/vfx/skills/war/war_q_sheet.png` | 4×2, 16 fps | #ffc766 (1.0, 0.5711, 0.1329) | 3 | `MI_war_q_Chao` |
| war_e Guarda de Ferro | `MI_war_e` | `M_VFX_Aditivo` | `T_war_e_sheet` | `res://assets/vfx/skills/war/war_e_sheet.png` | 4×2, 14 fps | #ffc766 (1.0, 0.5711, 0.1329) | 2.5 | — |
| war_r Quebra-Terra | `MI_war_r` | `M_VFX_Aditivo` | `T_war_r_sheet` | `res://assets/vfx/skills/war/war_r_sheet.png` | 4×2, 16 fps | #ffc766 (1.0, 0.5711, 0.1329) | 4 | `MI_war_r_Chao` |
| war_s Investida | `MI_war_s` | `M_VFX_Aditivo` | `T_war_s_sheet` | `res://assets/vfx/skills/war/war_s_sheet.png` | 4×2, 24 fps | #ffc766 (1.0, 0.5711, 0.1329) | 2.5 | — |
| arc_b Tiro | `MI_arc_b` | `M_VFX_Aditivo` | `T_arc_b_sheet` | `res://assets/vfx/skills/arc/arc_b_sheet.png` | 4×1, 20 fps | #ccff80 (0.6038, 1.0, 0.2159) | 2 | — |
| arc_q Flecha Perfurante | `MI_arc_q` | `M_VFX_Aditivo` | `T_arc_q_sheet` | `res://assets/vfx/skills/arc/arc_q_sheet.png` | 4×1, 24 fps | #ccff80 (0.6038, 1.0, 0.2159) | 3 | — |
| arc_e Armadilha | `MI_arc_e` | `M_VFX_Translucido_Blend` | `T_arc_e_sheet` | `res://assets/vfx/skills/arc/arc_e_sheet.png` | 4×2, 14 fps | #ccff80 (0.6038, 1.0, 0.2159) | 1.25 | `MI_arc_e_Chao` |
| arc_r Chuva de Flechas | `MI_arc_r` | `M_VFX_Aditivo` | `T_arc_r_sheet` | `res://assets/vfx/skills/arc/arc_r_sheet.png` | 4×2, 14 fps | #ccff80 (0.6038, 1.0, 0.2159) | 4 | `MI_arc_r_Chao` |
| arc_s Rolamento | `MI_arc_s` | `M_VFX_Aditivo` | `T_arc_s_sheet` | `res://assets/vfx/skills/arc/arc_s_sheet.png` | 4×2, 24 fps | #ccff80 (0.6038, 1.0, 0.2159) | 2.5 | — |
| mag_b Estilhaço | `MI_mag_b` | `M_VFX_Aditivo` | `T_mag_b_sheet` | `res://assets/vfx/skills/mag/mag_b_sheet.png` | 4×2, 20 fps | #8ce0ff (0.2623, 0.7454, 1.0) | 2 | — |
| mag_q Lança de Gelo | `MI_mag_q` | `M_VFX_Aditivo` | `T_mag_q_sheet` | `res://assets/vfx/skills/mag/mag_q_sheet.png` | 4×2, 16 fps | #8ce0ff (0.2623, 0.7454, 1.0) | 3 | — |
| mag_e Muralha de Gelo | `MI_mag_e` | `M_VFX_Translucido_Blend` | `T_mag_e_sheet` | `res://assets/vfx/skills/mag/mag_e_sheet.png` | 4×2, 14 fps | #8ce0ff (0.2623, 0.7454, 1.0) | 1.25 | `MI_mag_e_Chao` |
| mag_r Zero Absoluto | `MI_mag_r` | `M_VFX_Aditivo` | `T_mag_r_sheet` | `res://assets/vfx/skills/mag/mag_r_sheet.png` | 4×2, 12 fps | #8ce0ff (0.2623, 0.7454, 1.0) | 4 | `MI_mag_r_Chao` |
| mag_s Blink | `MI_mag_s` | `M_VFX_Aditivo` | `T_mag_s_sheet` | `res://assets/vfx/skills/mag/mag_s_sheet.png` | 4×2, 20 fps | #8ce0ff (0.2623, 0.7454, 1.0) | 2.5 | — |
| dk_b Orbes | `MI_dk_b` | `M_VFX_Aditivo` | `T_dk_b_sheet` | `res://assets/vfx/skills/dk/dk_b_sheet.png` | 4×2, 20 fps | #b866ff (0.4793, 0.1329, 1.0) | 2 | — |
| dk_q Corrente de Almas | `MI_dk_q` | `M_VFX_Translucido_Blend` | `T_dk_q_sheet` | `res://assets/vfx/skills/dk/dk_q_sheet.png` | 4×2, 16 fps | #b866ff (0.4793, 0.1329, 1.0) | 1.5 | — |
| dk_e Passo Sombrio | `MI_dk_e` | `M_VFX_Translucido_Blend` | `T_dk_e_sheet` | `res://assets/vfx/skills/dk/dk_e_sheet.png` | 4×2, 14 fps | #b866ff (0.4793, 0.1329, 1.0) | 1.25 | `MI_dk_e_Chao` |
| dk_r Eclipse | `MI_dk_r` | `M_VFX_Translucido_Blend` | `T_dk_r_sheet` | `res://assets/vfx/skills/dk/dk_r_sheet.png` | 4×2, 12 fps | #b866ff (0.4793, 0.1329, 1.0) | 2 | `MI_dk_r_Chao` |
| dk_s Névoa | `MI_dk_s` | `M_VFX_Aditivo` | `T_dk_s_sheet` | `res://assets/vfx/skills/dk/dk_s_sheet.png` | 4×2, 24 fps | #b866ff (0.4793, 0.1329, 1.0) | 2.5 | `MI_dk_s_Chao` |
| brom_b Martelada | `MI_brom_b` | `M_VFX_Aditivo` | `T_brom_b_sheet` | `res://assets/vfx/skills/brom/brom_b_sheet.png` | 4×2, 16 fps | #ff8c40 (1.0, 0.2623, 0.0513) | 2 | — |
| brom_q Terremoto | `MI_brom_q` | `M_VFX_Aditivo` | `T_brom_q_sheet` | `res://assets/vfx/skills/brom/brom_q_sheet.png` | 4×2, 14 fps | #ff8c40 (1.0, 0.2623, 0.0513) | 3 | `MI_brom_q_Chao` |
| brom_e Rugido | `MI_brom_e` | `M_VFX_Aditivo` | `T_brom_e_sheet` | `res://assets/vfx/skills/brom/brom_e_sheet.png` | 4×2, 14 fps | #ff8c40 (1.0, 0.2623, 0.0513) | 2.5 | — |
| brom_r Colosso de Fúria | `MI_brom_r` | `M_VFX_Aditivo` | `T_brom_r_sheet` | `res://assets/vfx/skills/brom/brom_r_sheet.png` | 4×2, 12 fps | #ff8c40 (1.0, 0.2623, 0.0513) | 4 | — |
| brom_s Avalanche | `MI_brom_s` | `M_VFX_Aditivo` | `T_brom_s_sheet` | `res://assets/vfx/skills/brom/brom_s_sheet.png` | 4×2, 24 fps | #ff8c40 (1.0, 0.2623, 0.0513) | 2.5 | — |
| ves_b Corte Duplo | `MI_ves_b` | `M_VFX_Aditivo` | `T_ves_b_sheet` | `res://assets/vfx/skills/ves/ves_b_sheet.png` | 4×2, 24 fps | #54f0ff (0.0887, 0.8714, 1.0) | 2 | — |
| ves_q Corte em X | `MI_ves_q` | `M_VFX_Aditivo` | `T_ves_q_sheet` | `res://assets/vfx/skills/ves/ves_q_sheet.png` | 4×2, 22 fps | #54f0ff (0.0887, 0.8714, 1.0) | 3 | — |
| ves_e Marca da Morte | `MI_ves_e` | `M_VFX_Aditivo` | `T_ves_e_sheet` | `res://assets/vfx/skills/ves/ves_e_sheet.png` | 4×2, 12 fps | #54f0ff (0.0887, 0.8714, 1.0) | 2.5 | — |
| ves_r Dança das Lâminas | `MI_ves_r` | `M_VFX_Aditivo` | `T_ves_r_sheet` | `res://assets/vfx/skills/ves/ves_r_sheet.png` | 4×2, 18 fps | #54f0ff (0.0887, 0.8714, 1.0) | 4 | `MI_ves_r_Chao` |
| ves_s Passo Sombrio | `MI_ves_s` | `M_VFX_Aditivo` | `T_ves_s_sheet` | `res://assets/vfx/skills/ves/ves_s_sheet.png` | 4×2, 20 fps | #54f0ff (0.0887, 0.8714, 1.0) | 2.5 | — |

Nas MI de chão de cone (`onda_cone`), `Arco_graus` = arco do balance; nas demais 360.

Parâmetros de cada MI: `Flipbook` = T_<id>_sheet, `Cor` = branco (o Niagara tinge via Particle Color com User.Cor; deixe a tinta na MI em branco para o sheet manter as cores pintadas), `Emissivo` = coluna acima, `Suavidade` = 0,05, `DepthFade_cm` = 20. Nas MI de chão: `Cor` = principal, `CorBorda` = núcleo.

