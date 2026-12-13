# Receitas Niagara das 30 skills

> **RECEITA NÃO EXECUTADA.** Este documento foi escrito sem Unreal Engine: não existe UE neste ambiente nem no PC do dono (sem UnrealEditor, sem .uproject), não há Blender, nem acesso ao Google Drive ou ao ChatGPT. O Codex só existe como app desktop (sem CLI) e não atua no Unreal. Nada aqui foi aberto, compilado ou testado no editor. Gerado por `ferramentas/vfx_skills/gerar_receitas.py` a partir de `assets/vfx/skills/vfx_skills.json` (fonte única). Não edite à mão: mude o gerador e rode de novo.

## Convenções

- Escala: jogo 24 px = 1 m (`camera.ppm` = 24); Unreal 1 m = 100 cm. Todos os tamanhos abaixo já estão em **cm** (Unreal) e os parâmetros de usuário em **m/s**.
- Câmera: o jogo usa ortográfica inclinada 50° (referência visual 60°). No Unreal: CameraActor ortográfico, Pitch −50°, Ortho Width ≈ 2000 cm para enquadrar uma área de 20 m.
- Plano do chão = XY, Z para cima. `User.Direcao` é a mira (`m.f` do jogo) no plano XY.
- Malhas: glTF de `assets/vfx/skills/meshes/` (gerados por `ferramentas/vfx_skills/gerar_meshes.py`; glTF Y para cima, frente −Z, 1 unidade = 1 m; o importador do UE converte para Z para cima e cm). Medidas na escala 1: `SM_vfx_anel` raio externo 1 m / interno 0,8 m (UV v = raio) → **Mesh Scale = raio em m**; `SM_vfx_quad_chao` lado 1 m → **Mesh Scale = diâmetro em m**; `SM_vfx_cone_telegraph` raio 1 m, **90° fixos** (UV u = ângulo, v = raio); `SM_vfx_faixa` 1 × 0,25 m; `SM_vfx_estilhaco` ~0,3 m de altura; `SM_vfx_coluna` Ø 1 m × 2 m de altura, pivô na base. Confira depois de importar (régua do viewport).
- Material das malhas sem flipbook (anéis, estilhaços, colunas, faixas): `MI_VFX_Malha_Aditiva` (ou `MI_VFX_Malha_Translucida` quando indicado), cor vinda da Particle Color. Telegraphs usam `MI_<id>_Chao`.
- CPU em tudo: orçamentos são pequenos (≤ 200), CPU sim dá eventos/ribbons sem dor; GPU não compensa aqui.
- Pico de partículas = soma dos picos de todos os emissores (conservador: supõe tudo vivo junto). Calculado pelo gerador e conferido contra `orcamento_particulas`.
- Fases: `cast` (t=0), `telegraph` (0→atraso), `impacto` (atraso), `loop` (atraso→atraso+duração), `rastro` (enquanto move), `evento` (o jogo dispara), `fim`.
- Effect Types: `EFT_Arena_Basico` (botão esquerdo), `EFT_Arena_Skill` (Q/E/SHIFT), `EFT_Arena_Ult` (R). Em todos: Cull Max Distance 6000 cm, Update Frequency High, Significance Handler Distance.

## Legibilidade (vale para todas)

Todo aviso de área (telegraph) tem **borda clara** (cor do núcleo, alpha ≈ 0,9, largura ≈ 25 cm = 6 px) e **preenchimento de baixa opacidade** no chão (cor principal, alpha 0,12–0,25, pulsando devagar). A borda mostra o tamanho exato do golpe (raio real do balance, sem exagero) e o preenchimento mostra quanto falta (Progresso 0→1 durante o atraso). A 50° de inclinação um círculo vira elipse e detalhe fino some: por isso nada de borda tracejada fina, ruído forte no preenchimento ou cor escura no chão escuro. Efeito de impacto nunca deve cobrir o personagem por mais de ~0,2 s; partículas altas (Z) ficam pequenas e curtas. Contraste: o preenchimento é aditivo fraco; a borda é o elemento de maior luminância da área. BAPBAP serve só como referência de legibilidade (leitura rápida de área), nunca para copiar forma, cor ou arte.

## Índice

- `war_b` Combo — Valeron: 5 emissores, pico 35/40
- `war_q` Golpe Sísmico — Valeron: 5 emissores, pico 80/90
- `war_e` Guarda de Ferro — Valeron: 5 emissores, pico 34/40
- `war_r` Quebra-Terra — Valeron: 8 emissores, pico 125/140
- `war_s` Investida — Valeron: 4 emissores, pico 52/60
- `arc_b` Tiro — Lyra: 6 emissores, pico 18/24
- `arc_q` Flecha Perfurante — Lyra: 7 emissores, pico 33/40
- `arc_e` Armadilha — Lyra: 5 emissores, pico 35/40
- `arc_r` Chuva de Flechas — Lyra: 5 emissores, pico 143/160
- `arc_s` Rolamento — Lyra: 5 emissores, pico 53/60
- `mag_b` Estilhaço — Thalion: 6 emissores, pico 30/36
- `mag_q` Lança de Gelo — Thalion: 6 emissores, pico 42/48
- `mag_e` Muralha de Gelo — Thalion: 5 emissores, pico 80/90
- `mag_r` Zero Absoluto — Thalion: 6 emissores, pico 161/180
- `mag_s` Blink — Thalion: 4 emissores, pico 63/70
- `dk_b` Orbes — Nyxar: 6 emissores, pico 30/36
- `dk_q` Corrente de Almas — Nyxar: 4 emissores, pico 44/50
- `dk_e` Passo Sombrio — Nyxar: 5 emissores, pico 53/60
- `dk_r` Eclipse — Nyxar: 6 emissores, pico 179/200
- `dk_s` Névoa — Nyxar: 6 emissores, pico 54/60
- `brom_b` Martelada — Brom: 5 emissores, pico 54/60
- `brom_q` Terremoto — Brom: 5 emissores, pico 108/120
- `brom_e` Rugido — Brom: 5 emissores, pico 80/90
- `brom_r` Colosso de Fúria — Brom: 7 emissores, pico 179/200
- `brom_s` Avalanche — Brom: 4 emissores, pico 52/60
- `ves_b` Corte Duplo — Vesper: 5 emissores, pico 35/40
- `ves_q` Corte em X — Vesper: 5 emissores, pico 41/48
- `ves_e` Marca da Morte — Vesper: 4 emissores, pico 20/24
- `ves_r` Dança das Lâminas — Vesper: 7 emissores, pico 107/120
- `ves_s` Passo Sombrio — Vesper: 5 emissores, pico 62/70

## Sub UV com intro + loop (para quadros_loop)

O módulo Sub UV Animation do Niagara toca linear ou em loop infinito, mas não 'intro e depois loop'. Para skills com `quadros_loop = [a, b]` e a > 0, crie um Scratch Pad Module (Particle Update) que escreve `Particles.SubImageIndex`:

```
q = floor(Particles.Age * FPS)
SubImageIndex = (q < A) ? q : A + fmod(q - A, B - A + 1)
```

com FPS, A, B como entradas do módulo (valores de cada skill abaixo). Sem loop: Sub UV Animation em modo Linear, Start Frame 0, End Frame quadros−1, Lifetime = quadros/fps.

## war_b — Combo (Valeron, básico (botão esquerdo))

*3 golpes em arco. O terceiro empurra longe.* Indicador: `cone`. Arquétipo: `corte_arco`.

- **Sistema:** `NS_war_b` — Effect Type `EFT_Arena_Basico` — material `MI_war_b`
- **Balance (JSON):** recarga=0.3, raio=48, arco=109, raio_final=74
- **Cores:** principal `#ffc766`, secundária `#ff6a1f`, núcleo `#fff4d6`
- **Flipbook:** `T_war_b_sheet` ← `res://assets/vfx/skills/war/war_b_sheet.png` — grade 4×2 (8 quadros de 128×128 px), 24 fps, sem loop
- **Orçamento:** pico somado 35 partículas ≤ 40 (`orcamento_particulas`)

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Raio_m` | float | 2 | raio 48 px |
| `User.RaioFinal_m` | float | 3.08 | raio_final 74 px |
| `User.Arco_graus` | float | 109 | arco |
| `User.Atraso_s` | float | 0 | sem atraso |
| `User.Duracao_s` | float | 0.22 | vida do slash em mundo/fx.gd |
| `User.Cor` | LinearColor | #ffc766 (lin (1.0, 0.5711, 0.1329)) | cor principal |
| `User.CorSecundaria` | LinearColor | #ff6a1f (lin (1.0, 0.1441, 0.0137)) | cor secundária |
| `User.CorNucleo` | LinearColor | #fff4d6 (lin (1.0, 0.9047, 0.6724)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |
| `User.GolpeFinal` | bool | 0 | 1 no último golpe do combo |

**Emissores:**

1. **Flipbook principal** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.33 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 616.67 × 616.67 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×2 no renderer, 24 fps, linear 0..7, sem loop; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Custom Facing Vector (0,0,1) (deitado no chão), Alignment = Custom Alignment = User.Direcao, Sort Order Hint = By View Depth; material `MI_war_b`
   - Obs.: Posição = dono + User.Direcao × 110 cm. Espelhar (UV flip) a cada golpe alternado.
2. **Arco do corte (ribbon)** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 11
   - Lifetime: 0.12–0.2 s (Random Range)
   - Initialize Particle: cor principal→secundária ao longo do ribbon; Ribbon Width 60 cm
   - Velocidade/forma: sem velocidade: Shape Location = Ring, raio 160 cm (User.Raio_m×80), arco 109° centrado em User.Direcao; Ribbon Link Order = ângulo normalizado
   - Scale Color over life: alpha 1 (0%) → 0,8 (40%) → 0 (100%)
   - Ribbon Width (curva sobre a vida) over life: largura 1,0 → 0,3
   - Renderer: Ribbon Renderer, Facing = Screen, UV0 = Scale to Ribbon Length, Tessellation off (pixel art)
3. **Faíscas** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 15
   - Lifetime: 0.15–0.3 s (Random Range)
   - Initialize Particle: cor núcleo→principal; Sprite Size 6–10 cm (pixel quadrado)
   - Velocidade/forma: Add Velocity in Cone: eixo User.Direcao, ângulo 54.5°, 600–1000 cm/s
   - Forças: Drag 4
   - Scale Color over life: 1,0 → 1,0 (50%) → 0 (100%)
   - Scale Sprite Size over life: 1,0 → 0,4
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
4. **Anel do golpe final** — CPU — fase: fim da skill / golpe final
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.25 s
   - Initialize Particle: cor núcleo; Mesh Scale 0.2 → 3.08 (raio 3.08 m)
   - Scale Color over life: alpha 1 → 0 linear
   - Scale Mesh Size over life: Scale Mesh Size 0,2 → 1,0 (ease-out)
   - Renderer: Mesh Renderer, mesh SM_vfx_anel, Facing = Default (sem billboard); material `MI_VFX_Malha_Aditiva`
   - Escalabilidade: **desligado em Low** (Detail Level / Scalability override)
   - Obs.: Só no último golpe do combo (User.GolpeFinal = 1).
5. **Poeira do golpe final** — CPU — fase: fim da skill / golpe final
   - Spawn: Spawn Burst Instantaneous 7
   - Lifetime: 0.3–0.5 s (Random Range)
   - Initialize Particle: cor secundária a 40% alpha; Sprite Size 20–35 cm
   - Velocidade/forma: Add Velocity from Point, 616.67–925 cm/s, no plano do chão
   - Forças: Drag 5; Curl Noise Force: Noise Strength 150, Noise Frequency 0.02
   - Scale Color over life: 0 → 0,5 (10%) → 0 (100%)
   - Scale Sprite Size over life: 0,6 → 1,4
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
   - Escalabilidade: **desligado em Low** (Detail Level / Scalability override)

**Sincronização:** tudo no instante do clique (sem atraso no balance). Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Basico):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 40.

## war_q — Golpe Sísmico (Valeron, Q)

*Cone com atraso que atordoa. Super armor durante o golpe.* Indicador: `cone`. Arquétipo: `onda_cone`.

- **Sistema:** `NS_war_q` — Effect Type `EFT_Arena_Skill` — material `MI_war_q` + `MI_war_q_Chao`
- **Balance (JSON):** recarga=5.5, atraso=0.4, raio=198, arco=130
- **Cores:** principal `#ffc766`, secundária `#ff6a1f`, núcleo `#fff4d6`
- **Flipbook:** `T_war_q_sheet` ← `res://assets/vfx/skills/war/war_q_sheet.png` — grade 4×2 (8 quadros de 192×128 px), 16 fps, sem loop
- **Orçamento:** pico somado 80 partículas ≤ 90 (`orcamento_particulas`)

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Raio_m` | float | 8.25 | raio 198 px |
| `User.Arco_graus` | float | 130 | arco |
| `User.Atraso_s` | float | 0.4 | atraso |
| `User.Duracao_s` | float | 0.5 | vida visual = quadros/fps (skill instantânea) |
| `User.Cor` | LinearColor | #ffc766 (lin (1.0, 0.5711, 0.1329)) | cor principal |
| `User.CorSecundaria` | LinearColor | #ff6a1f (lin (1.0, 0.1441, 0.0137)) | cor secundária |
| `User.CorNucleo` | LinearColor | #fff4d6 (lin (1.0, 0.9047, 0.6724)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |

**Emissores:**

1. **Telegraph de cone** — CPU — fase: t = 0 → User.Atraso_s (aviso)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.4 s
   - Initialize Particle: cor principal (preenchimento) + núcleo (borda); Mesh Scale (16.5, 16.5, 1) — quadrado de lado 2×raio = 16.5 m; cone de 130° recortado no material (MI Arco_graus = 130)
   - Scale Color over life: preenchimento 0,18 pulsando; borda 0,9; Progresso 0→1 (enche do dono até a borda)
   - Scale Mesh Size over life: 1,0
   - Renderer: Mesh Renderer, mesh SM_vfx_quad_chao, Facing = Default (sem billboard); material `MI_war_q_Chao`
   - Obs.: Vida = User.Atraso_s. Pivô no dono; gire a malha (Mesh Orientation) para o +U do UV apontar para User.Direcao. SM_vfx_cone_telegraph do pacote tem 90° fixos e não cobre 130°: use-o só se o arco for ≤ 90° (com RaioPeloV = true).
2. **Flipbook principal** — CPU — fase: t = User.Atraso_s (impacto)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.5 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 1567.5 × 1045 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×2 no renderer, 16 fps, linear 0..7, sem loop; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Custom Facing Vector (0,0,1) (deitado no chão), Alignment = Custom Alignment = User.Direcao, Sort Order Hint = By View Depth; material `MI_war_q`
   - Obs.: Spawn em t = User.Atraso_s. Âncora no dono, deslocado User.Direcao × 412.5 cm.
3. **Poeira em cone** — CPU — fase: t = User.Atraso_s (impacto)
   - Spawn: Spawn Burst Instantaneous 55
   - Lifetime: 0.4–0.7 s (Random Range)
   - Initialize Particle: cor secundária→principal a 50% alpha; Sprite Size 25–45 cm
   - Velocidade/forma: Add Velocity in Cone: eixo User.Direcao, ângulo 65°, 1375–2062.5 cm/s (chega na borda em ~0,4 s)
   - Forças: Drag 3; Curl Noise Force: Noise Strength 200, Noise Frequency 0.01
   - Scale Color over life: 0 → 0,6 (10%) → 0,3 (60%) → 0
   - Scale Sprite Size over life: 0,5 → 1,5
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
4. **Estilhaços de chão** — CPU — fase: t = User.Atraso_s (impacto)
   - Spawn: Spawn Burst Instantaneous 22
   - Lifetime: 0.6 s
   - Initialize Particle: cor secundária; Mesh Scale 0.3–0.55 aleatório (estilhaço de 0.3 m → 9–16 cm)
   - Velocidade/forma: cone para cima (Z) + User.Direcao, 300–600 cm/s; Gravity Force -980 cm/s²; Mesh Rotation Rate 360–720°/s
   - Scale Color over life: 1 até 70%, → 0
   - Scale Mesh Size over life: 1,0 → 0,6
   - Renderer: Mesh Renderer, mesh SM_vfx_estilhaco, Facing = Default (sem billboard); material `MI_VFX_Malha_Aditiva`
5. **Frente de onda** — CPU — fase: t = User.Atraso_s (impacto)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.35 s
   - Initialize Particle: cor núcleo; Sprite Size 660 × 30 cm (faixa)
   - Velocidade/forma: Add Velocity linear User.Direcao × 2357.14 cm/s
   - Scale Color over life: 1 → 0 linear
   - Scale Sprite Size over life: X 0,4 → 1,2
   - Renderer: Sprite Renderer, Facing Mode = Custom Facing Vector (0,0,1) (deitado no chão), Alignment = Custom Alignment = User.Direcao, Sort Order Hint = By View Depth
   - Escalabilidade: **desligado em Low** (Detail Level / Scalability override)

**Sincronização:** aviso (telegraph) de 0 a 0.4 s; impacto em 0.4 s. Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Skill):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 90.

## war_e — Guarda de Ferro (Valeron, E)

*Segure para bloquear. Nos primeiros 0,25 s vira parry e atordoa.* Indicador: `nenhum`. Arquétipo: `escudo`.

- **Sistema:** `NS_war_e` — Effect Type `EFT_Arena_Skill` — material `MI_war_e`
- **Balance (JSON):** recarga=4.5
- **Cores:** principal `#ffc766`, secundária `#ff6a1f`, núcleo `#fff4d6`
- **Flipbook:** `T_war_e_sheet` ← `res://assets/vfx/skills/war/war_e_sheet.png` — grade 4×2 (8 quadros de 128×128 px), 14 fps, loop [2, 5]
- **Orçamento:** pico somado 34 partículas ≤ 40 (`orcamento_particulas`)
- **Nota:** Duração máx. da guarda 2.2 s e janela de parry 0.25 s vêm de `data/balance.json` (`duracao_max`, `janela_parry`).

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Atraso_s` | float | 0 | sem atraso |
| `User.Duracao_s` | float | 2.2 | ver notas |
| `User.Cor` | LinearColor | #ffc766 (lin (1.0, 0.5711, 0.1329)) | cor principal |
| `User.CorSecundaria` | LinearColor | #ff6a1f (lin (1.0, 0.1441, 0.0137)) | cor secundária |
| `User.CorNucleo` | LinearColor | #fff4d6 (lin (1.0, 0.9047, 0.6724)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |

**Emissores:**

1. **Flipbook principal** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 2.2 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 400 × 400 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×2 no renderer, 14 fps, intro 0..1, depois loop 2..5 até o fim da fase; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0); material `MI_war_e`
   - Obs.: Segue o dono (Local Space). Vida = User.Duracao_s (= tempo segurando, máx. 2.2 s). Ao soltar: Kill + quadros 6–7 em emissor de saída (opcional).
2. **Clarão do parry** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 12
   - Lifetime: 0.1–0.25 s (Random Range)
   - Initialize Particle: cor núcleo; Sprite Size 10–18 cm
   - Velocidade/forma: Add Velocity from Point 400–700 cm/s, esfera achatada (Z×0,3)
   - Forças: Drag 6
   - Scale Color over life: 1 → 0 em 0,25 s (= janela de parry)
   - Scale Sprite Size over life: 1,0 → 0,2
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
3. **Runas orbitando** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Rate 20/s (pico 12 vivas)
   - Lifetime: 0.4–0.6 s (Random Range)
   - Initialize Particle: cor principal; Sprite Size 8–12 cm
   - Velocidade/forma: Shape Location Cylinder raio 166.67 cm altura 120 cm; Vortex Velocity 180°/s em Z
   - Scale Color over life: 0 → 1 (20%) → 0
   - Scale Sprite Size over life: 1,0
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
4. **Anel no chão** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 2.2 s
   - Initialize Particle: cor secundária a 60% alpha; Mesh Scale (1.67, 1.67, 1)
   - Scale Color over life: 0,6 pulsando ±0,2 a 3 Hz
   - Scale Mesh Size over life: 1,0
   - Renderer: Mesh Renderer, mesh SM_vfx_anel, Facing = Default (sem billboard); material `MI_VFX_Malha_Aditiva`
5. **Faíscas de bloqueio** — CPU — fase: disparado pelo jogo (acerto/gatilho)
   - Spawn: Spawn Burst Instantaneous 8
   - Lifetime: 0.1–0.2 s (Random Range)
   - Initialize Particle: cor núcleo→principal; Sprite Size 6 cm
   - Velocidade/forma: Add Velocity in Cone ângulo 50°, oposto ao golpe recebido, 500–800 cm/s
   - Forças: Drag 5
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,5
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
   - Obs.: Disparado pelo jogo a cada golpe bloqueado (User.Bloqueou como trigger, ou sistema filho NS_war_e_Bloqueio).

**Sincronização:** loop de 0 s a 2.2 s. Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Skill):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 40.

## war_r — Quebra-Terra (Valeron, R (ultimate))

*Salta até o cursor e esmaga a área.* Indicador: `area`. Arquétipo: `impacto_salto`.

- **Sistema:** `NS_war_r` — Effect Type `EFT_Arena_Ult` — material `MI_war_r` + `MI_war_r_Chao`
- **Balance (JSON):** raio=120, alcance=360
- **Cores:** principal `#ffc766`, secundária `#ff6a1f`, núcleo `#fff4d6`
- **Flipbook:** `T_war_r_sheet` ← `res://assets/vfx/skills/war/war_r_sheet.png` — grade 4×2 (8 quadros de 192×160 px), 16 fps, sem loop
- **Orçamento:** pico somado 125 partículas ≤ 140 (`orcamento_particulas`)
- **Nota:** Atraso 0,5 s do Quebra-Terra é constante do código (`herois/skills_war.gd`, `add_area(... "delay": 0.5)`), não está no balance.

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Raio_m` | float | 5 | raio 120 px |
| `User.Alcance_m` | float | 15 | alcance 360 px |
| `User.Atraso_s` | float | 0.5 | ver notas |
| `User.Duracao_s` | float | 0.5 | vida visual = quadros/fps (skill instantânea) |
| `User.Cor` | LinearColor | #ffc766 (lin (1.0, 0.5711, 0.1329)) | cor principal |
| `User.CorSecundaria` | LinearColor | #ff6a1f (lin (1.0, 0.1441, 0.0137)) | cor secundária |
| `User.CorNucleo` | LinearColor | #fff4d6 (lin (1.0, 0.9047, 0.6724)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |
| `User.Origem / User.Destino` | Position | — | pontos do salto/corrente |

**Emissores:**

1. **Telegraph no chão** — CPU — fase: t = 0 → User.Atraso_s (aviso)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.5 s
   - Initialize Particle: cor principal (preenchimento) + núcleo (borda); Mesh Scale (10, 10, 1) — diâmetro 10 m (malha de 1 m)
   - Scale Color over life: preenchimento alpha 0,18 pulsando ±0,06 a 4 Hz; borda alpha 0,9 fixa; Dynamic Parameter Progresso 0→1 na vida
   - Scale Mesh Size over life: 1,0 constante (área real do golpe, não animar o tamanho)
   - Renderer: Mesh Renderer, mesh SM_vfx_quad_chao, Facing = Default (sem billboard); material `MI_war_r_Chao`
   - Obs.: Vida = User.Atraso_s. Usa M_VFX_Telegraph_Chao. Desenhar no ponto de pouso (até 15 m).
2. **Rastro do salto** — CPU — fase: t = 0 → User.Atraso_s (aviso)
   - Spawn: Spawn Rate 48/s (pico 12 vivas)
   - Lifetime: 0.15–0.25 s (Random Range)
   - Initialize Particle: cor principal; Ribbon Width 40 cm
   - Velocidade/forma: preso ao dono (Local Space off)
   - Scale Color over life: 1 → 0
   - Ribbon Width (curva sobre a vida) over life: 1 → 0,2
   - Renderer: Ribbon Renderer, Facing = Screen, UV0 = Scale to Ribbon Length, Tessellation off (pixel art)
3. **Flipbook principal** — CPU — fase: t = User.Atraso_s (impacto)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.5 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 1300 × 1083.33 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×2 no renderer, 16 fps, linear 0..7, sem loop; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0); material `MI_war_r`
   - Obs.: Spawn em t = User.Atraso_s no ponto de pouso, pivô embaixo.
4. **Anéis de choque** — CPU — fase: t = User.Atraso_s (impacto)
   - Spawn: Spawn Burst Instantaneous 2
   - Lifetime: 0.3 s
   - Initialize Particle: cor núcleo (1º) / principal (2º, +0,06 s); Mesh Scale 0.2 → 5 (raio 5 m)
   - Scale Color over life: 1 → 0
   - Scale Mesh Size over life: 0,2 → 1,0 ease-out
   - Renderer: Mesh Renderer, mesh SM_vfx_anel, Facing = Default (sem billboard); material `MI_VFX_Malha_Aditiva`
5. **Estilhaços** — CPU — fase: t = User.Atraso_s (impacto)
   - Spawn: Spawn Burst Instantaneous 36
   - Lifetime: 0.8 s
   - Initialize Particle: cor secundária; Mesh Scale 0.35–0.7
   - Velocidade/forma: Add Velocity from Point 300–700 cm/s + Z 400–700; Gravity -980; Rotation Rate 360–900°/s
   - Scale Color over life: 1 até 75%, → 0
   - Scale Mesh Size over life: 1 → 0,5
   - Renderer: Mesh Renderer, mesh SM_vfx_estilhaco, Facing = Default (sem billboard); material `MI_VFX_Malha_Aditiva`
6. **Poeira radial** — CPU — fase: t = User.Atraso_s (impacto)
   - Spawn: Spawn Burst Instantaneous 48
   - Lifetime: 0.5–0.8 s (Random Range)
   - Initialize Particle: cor secundária a 45% alpha; Sprite Size 35–60 cm
   - Velocidade/forma: Shape Location Ring raio 150 cm; Add Velocity from Point 200–400 cm/s (plano XY)
   - Forças: Drag 3; Curl Noise Force: Noise Strength 200, Noise Frequency 0.01
   - Scale Color over life: 0 → 0,5 (10%) → 0
   - Scale Sprite Size over life: 0,6 → 1,6
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
7. **Brasas** — CPU — fase: t = User.Atraso_s (impacto)
   - Spawn: Spawn Burst Instantaneous 24
   - Lifetime: 0.4–0.7 s (Random Range)
   - Initialize Particle: cor núcleo→principal; Sprite Size 5–8 cm
   - Velocidade/forma: Z 300–600 cm/s, espalhamento 250 cm/s
   - Forças: Drag 1.5; Curl Noise Force: Noise Strength 300, Noise Frequency 0.03
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
   - Escalabilidade: **desligado em Low** (Detail Level / Scalability override)
8. **Clarão vertical** — CPU — fase: t = User.Atraso_s (impacto)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.15 s
   - Initialize Particle: cor núcleo; Mesh Scale (5, 5, 1) — Ø 5 m × 2 m de altura
   - Scale Color over life: 1 → 0
   - Scale Mesh Size over life: Z 0,5 → 1,2
   - Renderer: Mesh Renderer, mesh SM_vfx_coluna, Facing = Default (sem billboard); material `MI_VFX_Malha_Aditiva`
   - Escalabilidade: **desligado em Low** (Detail Level / Scalability override)

**Sincronização:** aviso (telegraph) de 0 a 0.5 s; impacto em 0.5 s. Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Ult):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 140.

## war_s — Investida (Valeron, SHIFT)

*Avanço de ombro que empurra quem estiver na frente.* Indicador: `dash`. Arquétipo: `rastro_dash`.

- **Sistema:** `NS_war_s` — Effect Type `EFT_Arena_Skill` — material `MI_war_s`
- **Balance (JSON):** recarga=3.5, duracao=0.18, velocidade=620
- **Cores:** principal `#ffc766`, secundária `#ff6a1f`, núcleo `#fff4d6`
- **Flipbook:** `T_war_s_sheet` ← `res://assets/vfx/skills/war/war_s_sheet.png` — grade 4×2 (8 quadros de 192×96 px), 24 fps, sem loop
- **Orçamento:** pico somado 52 partículas ≤ 60 (`orcamento_particulas`)

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Velocidade_mps` | float | 25.83 | velocidade 620 px/s |
| `User.Atraso_s` | float | 0 | sem atraso |
| `User.Duracao_s` | float | 0.18 | duracao |
| `User.Cor` | LinearColor | #ffc766 (lin (1.0, 0.5711, 0.1329)) | cor principal |
| `User.CorSecundaria` | LinearColor | #ff6a1f (lin (1.0, 0.1441, 0.0137)) | cor secundária |
| `User.CorNucleo` | LinearColor | #fff4d6 (lin (1.0, 0.9047, 0.6724)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |

**Emissores:**

1. **Flipbook principal** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.33 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 800 × 400 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×2 no renderer, 24 fps, linear 0..7, sem loop; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Custom Facing Vector (0,0,1) (deitado no chão), Alignment = Custom Alignment = User.Direcao, Sort Order Hint = By View Depth; material `MI_war_s`
   - Obs.: Na origem do dash, alinhado a User.Direcao (borda de ataque para a frente).
2. **Rastro (ribbon)** — CPU — fase: durante o deslocamento
   - Spawn: Spawn Per Unit: 1 a cada 35.77 cm (pico 13 vivas)
   - Lifetime: 0.2–0.3 s (Random Range)
   - Initialize Particle: cor principal→secundária; Ribbon Width 60 cm
   - Velocidade/forma: preso ao dono; Spawn Per Unit (espaçamento calculado)
   - Scale Color over life: 1 → 0
   - Ribbon Width (curva sobre a vida) over life: 1 → 0,2
   - Renderer: Ribbon Renderer, Facing = Screen, UV0 = Scale to Ribbon Length, Tessellation off (pixel art)
3. **Linhas de velocidade** — CPU — fase: durante o deslocamento
   - Spawn: Spawn Per Unit: 1 a cada 24.47 cm (pico 19 vivas)
   - Lifetime: 0.1–0.18 s (Random Range)
   - Initialize Particle: cor núcleo; Sprite Size 4 × 30 cm
   - Velocidade/forma: Add Velocity −User.Direcao × 200 cm/s, offset aleatório ±30 cm lateral
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: Y 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
4. **Poeira início/fim** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 19
   - Lifetime: 0.3–0.5 s (Random Range)
   - Initialize Particle: cor secundária a 40% alpha; Sprite Size 20–35 cm
   - Velocidade/forma: Add Velocity in Cone eixo −User.Direcao, 60°, 100–250 cm/s
   - Forças: Drag 4; Curl Noise Force: Noise Strength 120, Noise Frequency 0.02
   - Scale Color over life: 0 → 0,45 (15%) → 0
   - Scale Sprite Size over life: 0,6 → 1,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)

**Sincronização:** deslocamento por 0.18 s. Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Skill):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 60.

## arc_b — Tiro (Lyra, básico (botão esquerdo))

*Toque para tiro rápido. Segure para carregar um tiro forte.* Indicador: `linha`. Arquétipo: `projetil_flecha`.

- **Sistema:** `NS_arc_b` — Effect Type `EFT_Arena_Basico` — material `MI_arc_b`
- **Balance (JSON):** recarga=0.36, raio=4, alcance=450, velocidade=620
- **Cores:** principal `#ccff80`, secundária `#3fbf6a`, núcleo `#f4ffe0`
- **Flipbook:** `T_arc_b_sheet` ← `res://assets/vfx/skills/arc/arc_b_sheet.png` — grade 4×1 (4 quadros de 128×48 px), 20 fps, loop [0, 3]
- **Orçamento:** pico somado 18 partículas ≤ 24 (`orcamento_particulas`)
- **Nota:** Tiro carregado: velocidade 1300 px/s, raio 6 px (`data/balance.json`, `velocidade_carregado`, `raio_carregado`).

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Raio_m` | float | 0.17 | raio 4 px |
| `User.Alcance_m` | float | 18.75 | alcance 450 px |
| `User.Velocidade_mps` | float | 25.83 | velocidade 620 px/s |
| `User.Atraso_s` | float | 0 | sem atraso |
| `User.Duracao_s` | float | 0.73 | tempo de voo = alcance/velocidade |
| `User.Cor` | LinearColor | #ccff80 (lin (0.6038, 1.0, 0.2159)) | cor principal |
| `User.CorSecundaria` | LinearColor | #3fbf6a (lin (0.0497, 0.521, 0.1441)) | cor secundária |
| `User.CorNucleo` | LinearColor | #f4ffe0 (lin (0.9047, 1.0, 0.7454)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |
| `User.Carga` | float | 0 | 0–1 enquanto segura |

**Emissores:**

1. **Flipbook principal** — CPU — fase: durante o deslocamento
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.73 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 266.67 × 100 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×1 no renderer, 20 fps, loop 0..3; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned; material `MI_arc_b`
   - Obs.: Cabeça do projétil: sistema anexado ao projétil do jogo (Local Space on). Vida = User.Duracao_s = alcance/velocidade. User.Carga (0–1) escala o tamanho 1,0→1,5 e a cor para o núcleo (tiro carregado).
2. **Cauda (ribbon)** — CPU — fase: durante o deslocamento
   - Spawn: Spawn Rate 41/s (pico 5 vivas)
   - Lifetime: 0.08–0.12 s (Random Range)
   - Initialize Particle: cor principal→secundária; Ribbon Width 41.67 cm
   - Velocidade/forma: Local Space off (fica no mundo); Spawn Rate fixo
   - Scale Color over life: 1 → 0
   - Ribbon Width (curva sobre a vida) over life: 1 → 0
   - Renderer: Ribbon Renderer, Facing = Screen, UV0 = Scale to Ribbon Length, Tessellation off (pixel art)
3. **Brilhos da cauda** — CPU — fase: durante o deslocamento
   - Spawn: Spawn Rate 10/s (pico 3 vivas)
   - Lifetime: 0.15–0.3 s (Random Range)
   - Initialize Particle: cor núcleo; Sprite Size 5–8 cm
   - Velocidade/forma: Add Velocity −User.Direcao × 60–150 cm/s, In-Sphere raio 20.83 cm
   - Forças: Drag 2
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
   - Escalabilidade: **desligado em Low** (Detail Level / Scalability override)
4. **Disparo (boca)** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 3
   - Lifetime: 0.1–0.2 s (Random Range)
   - Initialize Particle: cor núcleo→principal; Sprite Size 6–10 cm
   - Velocidade/forma: Add Velocity in Cone eixo User.Direcao, 40°, 300–600 cm/s
   - Forças: Drag 5
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,4
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
5. **Impacto** — CPU — fase: disparado pelo jogo (acerto/gatilho)
   - Spawn: Spawn Burst Instantaneous 5
   - Lifetime: 0.15–0.3 s (Random Range)
   - Initialize Particle: cor núcleo→principal; Sprite Size 6–12 cm
   - Velocidade/forma: Add Velocity from Point 300–600 cm/s (semiesfera oposta ao voo)
   - Forças: Drag 4
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
   - Obs.: Sistema filho NS_arc_b_Impacto disparado pelo jogo no acerto/fim do alcance.
6. **Brilho de carga** — CPU — fase: t = 0 → User.Atraso_s (aviso)
   - Spawn: Spawn Rate 3/s (pico 1 vivas)
   - Lifetime: 0.2–0.3 s (Random Range)
   - Initialize Particle: cor principal; Sprite Size 6–10 cm
   - Velocidade/forma: In-Sphere raio 30 cm em volta da mão; Point Attraction 400 cm/s² para a mão
   - Scale Color over life: 0 → 1 → 0
   - Scale Sprite Size over life: 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
   - Escalabilidade: **desligado em Low** (Detail Level / Scalability override)
   - Obs.: Só enquanto segura (User.Carga > 0).

**Sincronização:** deslocamento por 0.73 s. Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Basico):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 24.

## arc_q — Flecha Perfurante (Lyra, Q)

*Atravessa todos e causa mais dano de longe.* Indicador: `linha`. Arquétipo: `projetil_perfurante`.

- **Sistema:** `NS_arc_q` — Effect Type `EFT_Arena_Skill` — material `MI_arc_q`
- **Balance (JSON):** recarga=5.5, raio=7, alcance=800, velocidade=1600
- **Cores:** principal `#ccff80`, secundária `#3fbf6a`, núcleo `#f4ffe0`
- **Flipbook:** `T_arc_q_sheet` ← `res://assets/vfx/skills/arc/arc_q_sheet.png` — grade 4×1 (4 quadros de 160×48 px), 24 fps, loop [0, 3]
- **Orçamento:** pico somado 33 partículas ≤ 40 (`orcamento_particulas`)

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Raio_m` | float | 0.29 | raio 7 px |
| `User.Alcance_m` | float | 33.33 | alcance 800 px |
| `User.Velocidade_mps` | float | 66.67 | velocidade 1600 px/s |
| `User.Atraso_s` | float | 0 | sem atraso |
| `User.Duracao_s` | float | 0.5 | tempo de voo = alcance/velocidade |
| `User.Cor` | LinearColor | #ccff80 (lin (0.6038, 1.0, 0.2159)) | cor principal |
| `User.CorSecundaria` | LinearColor | #3fbf6a (lin (0.0497, 0.521, 0.1441)) | cor secundária |
| `User.CorNucleo` | LinearColor | #f4ffe0 (lin (0.9047, 1.0, 0.7454)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |

**Emissores:**

1. **Flipbook principal** — CPU — fase: durante o deslocamento
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.5 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 400 × 120 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×1 no renderer, 24 fps, loop 0..3; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned; material `MI_arc_q`
   - Obs.: Cabeça do projétil: sistema anexado ao projétil do jogo (Local Space on). Vida = User.Duracao_s = alcance/velocidade. Não morre no acerto: atravessa todos.
2. **Cauda (ribbon)** — CPU — fase: durante o deslocamento
   - Spawn: Spawn Rate 36/s (pico 8 vivas)
   - Lifetime: 0.15–0.22 s (Random Range)
   - Initialize Particle: cor principal→secundária; Ribbon Width 87.5 cm
   - Velocidade/forma: Local Space off (fica no mundo); Spawn Rate fixo
   - Scale Color over life: 1 → 0
   - Ribbon Width (curva sobre a vida) over life: 1 → 0
   - Renderer: Ribbon Renderer, Facing = Screen, UV0 = Scale to Ribbon Length, Tessellation off (pixel art)
3. **Brilhos da cauda** — CPU — fase: durante o deslocamento
   - Spawn: Spawn Rate 16/s (pico 5 vivas)
   - Lifetime: 0.15–0.3 s (Random Range)
   - Initialize Particle: cor núcleo; Sprite Size 5–8 cm
   - Velocidade/forma: Add Velocity −User.Direcao × 60–150 cm/s, In-Sphere raio 43.75 cm
   - Forças: Drag 2
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
   - Escalabilidade: **desligado em Low** (Detail Level / Scalability override)
4. **Disparo (boca)** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 5
   - Lifetime: 0.1–0.2 s (Random Range)
   - Initialize Particle: cor núcleo→principal; Sprite Size 6–10 cm
   - Velocidade/forma: Add Velocity in Cone eixo User.Direcao, 40°, 300–600 cm/s
   - Forças: Drag 5
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,4
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
5. **Impacto** — CPU — fase: disparado pelo jogo (acerto/gatilho)
   - Spawn: Spawn Burst Instantaneous 8
   - Lifetime: 0.15–0.3 s (Random Range)
   - Initialize Particle: cor núcleo→principal; Sprite Size 6–12 cm
   - Velocidade/forma: Add Velocity from Point 300–600 cm/s (semiesfera oposta ao voo)
   - Forças: Drag 4
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
   - Obs.: Sistema filho NS_arc_q_Impacto disparado pelo jogo no acerto/fim do alcance.
6. **Faíscas de perfuração** — CPU — fase: disparado pelo jogo (acerto/gatilho)
   - Spawn: Spawn Burst Instantaneous 5
   - Lifetime: 0.12–0.2 s (Random Range)
   - Initialize Particle: cor núcleo; Sprite Size 5–8 cm
   - Velocidade/forma: Add Velocity in Cone eixo User.Direcao, 25°, 600–900 cm/s
   - Forças: Drag 3
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
   - Obs.: Por inimigo atravessado (trigger do jogo, sem matar o sistema).
7. **Corte de disparo** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.18 s
   - Initialize Particle: cor principal; Sprite Size 283.33 × 60 cm
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: X 0,6 → 1,0
   - Renderer: Sprite Renderer, Facing Mode = Custom Facing Vector (0,0,1) (deitado no chão), Alignment = Custom Alignment = User.Direcao, Sort Order Hint = By View Depth
   - Obs.: Equivale ao fx.slash de 34 px do código.

**Sincronização:** deslocamento por 0.5 s. Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Skill):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 40.

## arc_e — Armadilha (Lyra, E)

*Espinhos que prendem por 1 s quem pisar.* Indicador: `area`. Arquétipo: `armadilha`.

- **Sistema:** `NS_arc_e` — Effect Type `EFT_Arena_Skill` — material `MI_arc_e` + `MI_arc_e_Chao`
- **Balance (JSON):** recarga=8, alcance=250
- **Cores:** principal `#ccff80`, secundária `#3fbf6a`, núcleo `#f4ffe0`
- **Flipbook:** `T_arc_e_sheet` ← `res://assets/vfx/skills/arc/arc_e_sheet.png` — grade 4×2 (8 quadros de 128×128 px), 14 fps, loop [4, 7]
- **Orçamento:** pico somado 35 partículas ≤ 40 (`orcamento_particulas`)
- **Nota:** Armar 0.75 s, raio do gatilho 50 px e prender 1 s vêm de `data/balance.json` (`armar`, `raio_gatilho`, `prende`).

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Alcance_m` | float | 10.42 | alcance 250 px |
| `User.Atraso_s` | float | 0.75 | ver notas |
| `User.Duracao_s` | float | 1 | ver notas |
| `User.Cor` | LinearColor | #ccff80 (lin (0.6038, 1.0, 0.2159)) | cor principal |
| `User.CorSecundaria` | LinearColor | #3fbf6a (lin (0.0497, 0.521, 0.1441)) | cor secundária |
| `User.CorNucleo` | LinearColor | #f4ffe0 (lin (0.9047, 1.0, 0.7454)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |

**Emissores:**

1. **Marcação de colocação** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.3 s
   - Initialize Particle: cor principal; Mesh Scale 0.3 → 1
   - Scale Color over life: 1 → 0
   - Scale Mesh Size over life: 0,3 → 1,0
   - Renderer: Mesh Renderer, mesh SM_vfx_anel, Facing = Default (sem billboard); material `MI_VFX_Malha_Aditiva`
   - Obs.: Equivale ao fx.ring de 24 px do código.
2. **Flipbook principal** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: infinita (o jogo mata o sistema)
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 533.33 × 533.33 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×2 no renderer, 14 fps, intro 0..3, depois loop 4..7 até o fim da fase; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Custom Facing Vector (0,0,1) (deitado no chão), Alignment = Custom Alignment = User.Direcao, Sort Order Hint = By View Depth; material `MI_arc_e`
   - Obs.: Quadros 0–3 = armando (User.Atraso_s = 0.75 s), loop 4–7 = armada até disparar. Vida infinita; morre por trigger do jogo.
3. **Raio do gatilho (baixa opacidade)** — CPU — fase: t = User.Atraso_s (armada) até o gatilho/remoção (sem fim fixo)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: infinita (o jogo mata o sistema)
   - Initialize Particle: cor principal 12% + borda secundária 60%; Mesh Scale (4.17, 4.17, 1) — raio 2.08 m
   - Scale Color over life: aparece só depois de armada (t ≥ User.Atraso_s); para o inimigo deve ser discreto
   - Scale Mesh Size over life: 1,0
   - Renderer: Mesh Renderer, mesh SM_vfx_quad_chao, Facing = Default (sem billboard); material `MI_arc_e_Chao`
4. **Espinhos ao disparar** — CPU — fase: disparado pelo jogo (acerto/gatilho)
   - Spawn: Spawn Burst Instantaneous 18
   - Lifetime: 0.35 s
   - Initialize Particle: cor secundária→principal; Mesh Scale 0.4–0.8 (alongado em Z)
   - Velocidade/forma: Shape Location Disc raio 125 cm; Z 500–800 cm/s; Gravity -1600
   - Scale Color over life: 1 até 80%, → 0
   - Scale Mesh Size over life: Z 0,2 → 1,0 em 0,08 s
   - Renderer: Mesh Renderer, mesh SM_vfx_estilhaco, Facing = Default (sem billboard); material `MI_VFX_Malha_Aditiva`
5. **Vinhas prendendo** — CPU — fase: disparado pelo jogo (acerto/gatilho)
   - Spawn: Spawn Rate 23/s (pico 14 vivas)
   - Lifetime: 0.4–0.6 s (Random Range)
   - Initialize Particle: cor secundária; Sprite Size 10–16 cm
   - Velocidade/forma: Shape Location Ring raio 30 cm em volta do alvo; Z 40–80 cm/s
   - Forças: Curl Noise Force: Noise Strength 60, Noise Frequency 0.04
   - Scale Color over life: 0 → 0,9 → 0
   - Scale Sprite Size over life: 0,5 → 1,0
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
   - Obs.: Dura User.Duracao_s = 1 s (prender).

**Sincronização:** evento principal em 0.75 s (sem telegraph no chão: armando). Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Skill):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 40.

## arc_r — Chuva de Flechas (Lyra, R (ultimate))

*Área grande que machuca por 3 s.* Indicador: `area`. Arquétipo: `chuva_area`.

- **Sistema:** `NS_arc_r` — Effect Type `EFT_Arena_Ult` — material `MI_arc_r` + `MI_arc_r_Chao`
- **Balance (JSON):** atraso=0.7, duracao=3, raio=105, alcance=500
- **Cores:** principal `#ccff80`, secundária `#3fbf6a`, núcleo `#f4ffe0`
- **Flipbook:** `T_arc_r_sheet` ← `res://assets/vfx/skills/arc/arc_r_sheet.png` — grade 4×2 (8 quadros de 192×192 px), 14 fps, loop [2, 7]
- **Orçamento:** pico somado 143 partículas ≤ 160 (`orcamento_particulas`)

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Raio_m` | float | 4.38 | raio 105 px |
| `User.Alcance_m` | float | 20.83 | alcance 500 px |
| `User.Atraso_s` | float | 0.7 | atraso |
| `User.Duracao_s` | float | 3 | duracao |
| `User.Cor` | LinearColor | #ccff80 (lin (0.6038, 1.0, 0.2159)) | cor principal |
| `User.CorSecundaria` | LinearColor | #3fbf6a (lin (0.0497, 0.521, 0.1441)) | cor secundária |
| `User.CorNucleo` | LinearColor | #f4ffe0 (lin (0.9047, 1.0, 0.7454)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |

**Emissores:**

1. **Telegraph no chão** — CPU — fase: t = 0 → User.Atraso_s (aviso)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.7 s
   - Initialize Particle: cor principal (preenchimento) + núcleo (borda); Mesh Scale (8.75, 8.75, 1) — diâmetro 8.75 m (malha de 1 m)
   - Scale Color over life: preenchimento alpha 0,18 pulsando ±0,06 a 4 Hz; borda alpha 0,9 fixa; Dynamic Parameter Progresso 0→1 na vida
   - Scale Mesh Size over life: 1,0 constante (área real do golpe, não animar o tamanho)
   - Renderer: Mesh Renderer, mesh SM_vfx_quad_chao, Facing = Default (sem billboard); material `MI_arc_r_Chao`
   - Obs.: Vida = User.Atraso_s. Usa M_VFX_Telegraph_Chao. 
2. **Flipbook principal** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 3 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 875 × 875 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×2 no renderer, 14 fps, intro 0..1, depois loop 2..7 até o fim da fase; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Custom Facing Vector (0,0,1) (deitado no chão), Alignment = Custom Alignment = User.Direcao, Sort Order Hint = By View Depth; material `MI_arc_r`
   - Obs.: Spawn em t = User.Atraso_s; vida = User.Duracao_s; intro 0–1 e loop 2–7.
3. **Flechas caindo** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Rate 200/s (pico 70 vivas)
   - Lifetime: 0.35 s
   - Initialize Particle: cor principal com ponta núcleo; Mesh Scale (0.5, 0.3, 1) — 50 × 7.5 cm, Mesh Orientation = Velocity
   - Velocidade/forma: Shape Location Cylinder raio 437.5 cm, altura +600 cm; Velocity Z −1800 cm/s (inclinada 10° p/ câmera 50°)
   - Scale Color over life: 1 → 1 → 0 no último 10%
   - Scale Mesh Size over life: 1,0
   - Renderer: Mesh Renderer, mesh SM_vfx_faixa, Facing = Default (sem billboard); material `MI_VFX_Malha_Aditiva`
   - Obs.: Kill Particles ao tocar Z=0 (Kill Volume/Collision plano) e gerar evento Location para 'Poeira de cravada'.
4. **Poeira de cravada** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Rate 200/s (pico 70 vivas)
   - Lifetime: 0.2–0.35 s (Random Range)
   - Initialize Particle: cor secundária a 50%; Sprite Size 12–20 cm
   - Velocidade/forma: Location Event da flecha; Add Velocity from Point 80–160 cm/s
   - Forças: Drag 4
   - Scale Color over life: 0,6 → 0
   - Scale Sprite Size over life: 0,6 → 1,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
   - Escalabilidade: **desligado em Low** (Detail Level / Scalability override)
5. **Borda viva da área** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 3 s
   - Initialize Particle: cor núcleo 70%; Mesh Scale (4.38, 4.38, 1)
   - Scale Color over life: 0,7 pulsando ±0,15 a 2 Hz (tick 0.5 s)
   - Scale Mesh Size over life: 1,0
   - Renderer: Mesh Renderer, mesh SM_vfx_anel, Facing = Default (sem billboard); material `MI_VFX_Malha_Aditiva`
   - Obs.: Mantém a área legível durante o dano (raio real).

**Sincronização:** aviso (telegraph) de 0 a 0.7 s; impacto em 0.7 s; loop de 0.7 s a 3.7 s. Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Ult):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 160.

## arc_s — Rolamento (Lyra, SHIFT)

*Rola para trás e dispara uma flecha.* Indicador: `dash`. Arquétipo: `rastro_dash`.

- **Sistema:** `NS_arc_s` — Effect Type `EFT_Arena_Skill` — material `MI_arc_s`
- **Balance (JSON):** recarga=3, duracao=0.2, velocidade=500
- **Cores:** principal `#ccff80`, secundária `#3fbf6a`, núcleo `#f4ffe0`
- **Flipbook:** `T_arc_s_sheet` ← `res://assets/vfx/skills/arc/arc_s_sheet.png` — grade 4×2 (8 quadros de 192×96 px), 24 fps, sem loop
- **Orçamento:** pico somado 53 partículas ≤ 60 (`orcamento_particulas`)
- **Nota:** A flecha do Rolamento usa `tiro` de `data/balance.json`: velocidade 760 px/s, alcance 420 px.

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Velocidade_mps` | float | 20.83 | velocidade 500 px/s |
| `User.Atraso_s` | float | 0 | sem atraso |
| `User.Duracao_s` | float | 0.2 | duracao |
| `User.Cor` | LinearColor | #ccff80 (lin (0.6038, 1.0, 0.2159)) | cor principal |
| `User.CorSecundaria` | LinearColor | #3fbf6a (lin (0.0497, 0.521, 0.1441)) | cor secundária |
| `User.CorNucleo` | LinearColor | #f4ffe0 (lin (0.9047, 1.0, 0.7454)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |

**Emissores:**

1. **Flipbook principal** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.33 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 800 × 400 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×2 no renderer, 24 fps, linear 0..7, sem loop; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Custom Facing Vector (0,0,1) (deitado no chão), Alignment = Custom Alignment = User.Direcao, Sort Order Hint = By View Depth; material `MI_arc_s`
   - Obs.: Na origem do dash, alinhado a User.Direcao (borda de ataque para a frente).
2. **Rastro (ribbon)** — CPU — fase: durante o deslocamento
   - Spawn: Spawn Per Unit: 1 a cada 32.05 cm (pico 13 vivas)
   - Lifetime: 0.2–0.3 s (Random Range)
   - Initialize Particle: cor principal→secundária; Ribbon Width 60 cm
   - Velocidade/forma: preso ao dono; Spawn Per Unit (espaçamento calculado)
   - Scale Color over life: 1 → 0
   - Ribbon Width (curva sobre a vida) over life: 1 → 0,2
   - Renderer: Ribbon Renderer, Facing = Screen, UV0 = Scale to Ribbon Length, Tessellation off (pixel art)
3. **Linhas de velocidade** — CPU — fase: durante o deslocamento
   - Spawn: Spawn Per Unit: 1 a cada 21.93 cm (pico 19 vivas)
   - Lifetime: 0.1–0.18 s (Random Range)
   - Initialize Particle: cor núcleo; Sprite Size 4 × 30 cm
   - Velocidade/forma: Add Velocity −User.Direcao × 200 cm/s, offset aleatório ±30 cm lateral
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: Y 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
4. **Poeira início/fim** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 19
   - Lifetime: 0.3–0.5 s (Random Range)
   - Initialize Particle: cor secundária a 40% alpha; Sprite Size 20–35 cm
   - Velocidade/forma: Add Velocity in Cone eixo −User.Direcao, 60°, 100–250 cm/s
   - Forças: Drag 4; Curl Noise Force: Noise Strength 120, Noise Frequency 0.02
   - Scale Color over life: 0 → 0,45 (15%) → 0
   - Scale Sprite Size over life: 0,6 → 1,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
5. **Flecha do rolamento** — CPU — fase: fim da skill / golpe final
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.55 s
   - Initialize Particle: cor —; —
   - Renderer: Sem renderer: dispara o sistema NS_arc_b (mesma flecha do básico) no fim do rolamento
   - Obs.: Tempo de voo = 420/760 ≈ 0,55 s (tiro do balance).

**Sincronização:** deslocamento por 0.2 s. Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Skill):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 60.

## mag_b — Estilhaço (Thalion, básico (botão esquerdo))

*Projétil rápido que aplica 1 Frio.* Indicador: `linha`. Arquétipo: `projetil_orbe`.

- **Sistema:** `NS_mag_b` — Effect Type `EFT_Arena_Basico` — material `MI_mag_b`
- **Balance (JSON):** recarga=0.6, raio=12, alcance=450, velocidade=650
- **Cores:** principal `#8ce0ff`, secundária `#2f7dff`, núcleo `#f0fbff`
- **Flipbook:** `T_mag_b_sheet` ← `res://assets/vfx/skills/mag/mag_b_sheet.png` — grade 4×2 (8 quadros de 96×96 px), 20 fps, loop [0, 7]
- **Orçamento:** pico somado 30 partículas ≤ 36 (`orcamento_particulas`)

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Raio_m` | float | 0.5 | raio 12 px |
| `User.Alcance_m` | float | 18.75 | alcance 450 px |
| `User.Velocidade_mps` | float | 27.08 | velocidade 650 px/s |
| `User.Atraso_s` | float | 0 | sem atraso |
| `User.Duracao_s` | float | 0.69 | tempo de voo = alcance/velocidade |
| `User.Cor` | LinearColor | #8ce0ff (lin (0.2623, 0.7454, 1.0)) | cor principal |
| `User.CorSecundaria` | LinearColor | #2f7dff (lin (0.0284, 0.2051, 1.0)) | cor secundária |
| `User.CorNucleo` | LinearColor | #f0fbff (lin (0.8714, 0.9647, 1.0)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |

**Emissores:**

1. **Flipbook principal** — CPU — fase: durante o deslocamento
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.69 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 125 × 125 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×2 no renderer, 20 fps, loop 0..7; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned; material `MI_mag_b`
   - Obs.: Cabeça do projétil: sistema anexado ao projétil do jogo (Local Space on). Vida = User.Duracao_s = alcance/velocidade. 
2. **Cauda (ribbon)** — CPU — fase: durante o deslocamento
   - Spawn: Spawn Rate 28/s (pico 7 vivas)
   - Lifetime: 0.15–0.25 s (Random Range)
   - Initialize Particle: cor principal→secundária; Ribbon Width 80 cm
   - Velocidade/forma: Local Space off (fica no mundo); Spawn Rate fixo
   - Scale Color over life: 1 → 0
   - Ribbon Width (curva sobre a vida) over life: 1 → 0
   - Renderer: Ribbon Renderer, Facing = Screen, UV0 = Scale to Ribbon Length, Tessellation off (pixel art)
3. **Brilhos da cauda** — CPU — fase: durante o deslocamento
   - Spawn: Spawn Rate 16/s (pico 5 vivas)
   - Lifetime: 0.15–0.3 s (Random Range)
   - Initialize Particle: cor núcleo; Sprite Size 5–8 cm
   - Velocidade/forma: Add Velocity −User.Direcao × 60–150 cm/s, In-Sphere raio 40 cm
   - Forças: Drag 2
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
   - Escalabilidade: **desligado em Low** (Detail Level / Scalability override)
4. **Disparo (boca)** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 5
   - Lifetime: 0.1–0.2 s (Random Range)
   - Initialize Particle: cor núcleo→principal; Sprite Size 6–10 cm
   - Velocidade/forma: Add Velocity in Cone eixo User.Direcao, 40°, 300–600 cm/s
   - Forças: Drag 5
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,4
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
5. **Impacto** — CPU — fase: disparado pelo jogo (acerto/gatilho)
   - Spawn: Spawn Burst Instantaneous 7
   - Lifetime: 0.15–0.3 s (Random Range)
   - Initialize Particle: cor núcleo→principal; Sprite Size 6–12 cm
   - Velocidade/forma: Add Velocity from Point 300–600 cm/s (semiesfera oposta ao voo)
   - Forças: Drag 4
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
   - Obs.: Sistema filho NS_mag_b_Impacto disparado pelo jogo no acerto/fim do alcance.
6. **Fagulhas orbitando** — CPU — fase: durante o deslocamento
   - Spawn: Spawn Rate 12/s (pico 5 vivas)
   - Lifetime: 0.25–0.4 s (Random Range)
   - Initialize Particle: cor principal; Sprite Size 5–8 cm
   - Velocidade/forma: Shape Location Torus raio 50 cm (Local Space); Vortex Velocity 540°/s
   - Forças: Curl Noise Force: Noise Strength 100, Noise Frequency 0.05
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
   - Escalabilidade: **desligado em Low** (Detail Level / Scalability override)

**Sincronização:** deslocamento por 0.69 s. Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Basico):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 36.

## mag_q — Lança de Gelo (Thalion, Q)

*Lenta e forte, aplica 2 Frio e empurra.* Indicador: `linha`. Arquétipo: `projetil_lanca`.

- **Sistema:** `NS_mag_q` — Effect Type `EFT_Arena_Skill` — material `MI_mag_q`
- **Balance (JSON):** recarga=4.5, raio=16, alcance=520, velocidade=380
- **Cores:** principal `#8ce0ff`, secundária `#2f7dff`, núcleo `#f0fbff`
- **Flipbook:** `T_mag_q_sheet` ← `res://assets/vfx/skills/mag/mag_q_sheet.png` — grade 4×2 (8 quadros de 160×64 px), 16 fps, loop [0, 7]
- **Orçamento:** pico somado 42 partículas ≤ 48 (`orcamento_particulas`)

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Raio_m` | float | 0.67 | raio 16 px |
| `User.Alcance_m` | float | 21.67 | alcance 520 px |
| `User.Velocidade_mps` | float | 15.83 | velocidade 380 px/s |
| `User.Atraso_s` | float | 0 | sem atraso |
| `User.Duracao_s` | float | 1.37 | tempo de voo = alcance/velocidade |
| `User.Cor` | LinearColor | #8ce0ff (lin (0.2623, 0.7454, 1.0)) | cor principal |
| `User.CorSecundaria` | LinearColor | #2f7dff (lin (0.0284, 0.2051, 1.0)) | cor secundária |
| `User.CorNucleo` | LinearColor | #f0fbff (lin (0.8714, 0.9647, 1.0)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |

**Emissores:**

1. **Flipbook principal** — CPU — fase: durante o deslocamento
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 1.37 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 300 × 120 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×2 no renderer, 16 fps, loop 0..7; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned; material `MI_mag_q`
   - Obs.: Cabeça do projétil: sistema anexado ao projétil do jogo (Local Space on). Vida = User.Duracao_s = alcance/velocidade. Lenta: a cauda deve ser longa e ficar ~0,4 s no chão.
2. **Cauda (ribbon)** — CPU — fase: durante o deslocamento
   - Spawn: Spawn Rate 25/s (pico 10 vivas)
   - Lifetime: 0.25–0.4 s (Random Range)
   - Initialize Particle: cor principal→secundária; Ribbon Width 120 cm
   - Velocidade/forma: Local Space off (fica no mundo); Spawn Rate fixo
   - Scale Color over life: 1 → 0
   - Ribbon Width (curva sobre a vida) over life: 1 → 0
   - Renderer: Ribbon Renderer, Facing = Screen, UV0 = Scale to Ribbon Length, Tessellation off (pixel art)
3. **Brilhos da cauda** — CPU — fase: durante o deslocamento
   - Spawn: Spawn Rate 23/s (pico 7 vivas)
   - Lifetime: 0.15–0.3 s (Random Range)
   - Initialize Particle: cor núcleo; Sprite Size 5–8 cm
   - Velocidade/forma: Add Velocity −User.Direcao × 60–150 cm/s, In-Sphere raio 60 cm
   - Forças: Drag 2
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
   - Escalabilidade: **desligado em Low** (Detail Level / Scalability override)
4. **Disparo (boca)** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 7
   - Lifetime: 0.1–0.2 s (Random Range)
   - Initialize Particle: cor núcleo→principal; Sprite Size 6–10 cm
   - Velocidade/forma: Add Velocity in Cone eixo User.Direcao, 40°, 300–600 cm/s
   - Forças: Drag 5
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,4
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
5. **Impacto** — CPU — fase: disparado pelo jogo (acerto/gatilho)
   - Spawn: Spawn Burst Instantaneous 10
   - Lifetime: 0.15–0.3 s (Random Range)
   - Initialize Particle: cor núcleo→principal; Sprite Size 6–12 cm
   - Velocidade/forma: Add Velocity from Point 300–600 cm/s (semiesfera oposta ao voo)
   - Forças: Drag 4
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
   - Obs.: Sistema filho NS_mag_q_Impacto disparado pelo jogo no acerto/fim do alcance.
6. **Cristais no impacto** — CPU — fase: disparado pelo jogo (acerto/gatilho)
   - Spawn: Spawn Burst Instantaneous 7
   - Lifetime: 0.7 s
   - Initialize Particle: cor núcleo→principal; Mesh Scale 0.35–0.75
   - Velocidade/forma: Add Velocity from Point 200–500 cm/s + Z 200–400; Gravity -980; Rotation Rate 180–540°/s
   - Scale Color over life: 1 até 70%, → 0
   - Scale Mesh Size over life: 1 → 0,6
   - Renderer: Mesh Renderer, mesh SM_vfx_estilhaco, Facing = Default (sem billboard); material `MI_VFX_Malha_Aditiva`
   - Obs.: No NS_mag_q_Impacto (substitui explosao_gelo de 130 px do código).

**Sincronização:** deslocamento por 1.37 s. Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Skill):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 48.

## mag_e — Muralha de Gelo (Thalion, E)

*Blocos que barram tiros e passagem. Dá para quebrar.* Indicador: `muro`. Arquétipo: `muro`.

- **Sistema:** `NS_mag_e` — Effect Type `EFT_Arena_Skill` — material `MI_mag_e` + `MI_mag_e_Chao`
- **Balance (JSON):** recarga=9, duracao=3, alcance=210
- **Cores:** principal `#8ce0ff`, secundária `#2f7dff`, núcleo `#f0fbff`
- **Flipbook:** `T_mag_e_sheet` ← `res://assets/vfx/skills/mag/mag_e_sheet.png` — grade 4×2 (8 quadros de 128×192 px), 14 fps, sem loop
- **Orçamento:** pico somado 80 partículas ≤ 90 (`orcamento_particulas`)
- **Nota:** 4 blocos espaçados 26 px vêm de `data/balance.json` (`blocos`) e do código (`herois/skills_mag.gd`).

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Alcance_m` | float | 8.75 | alcance 210 px |
| `User.Atraso_s` | float | 0 | sem atraso |
| `User.Duracao_s` | float | 3 | duracao |
| `User.Cor` | LinearColor | #8ce0ff (lin (0.2623, 0.7454, 1.0)) | cor principal |
| `User.CorSecundaria` | LinearColor | #2f7dff (lin (0.0284, 0.2051, 1.0)) | cor secundária |
| `User.CorNucleo` | LinearColor | #f0fbff (lin (0.8714, 0.9647, 1.0)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |

**Emissores:**

1. **Telegraph da muralha** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.2 s
   - Initialize Particle: cor principal 25% + borda núcleo; Mesh Scale (4.5, 5, 1) — 4 blocos × 26 px de largura, profundidade 30 px (faixa de 1 × 0.25 m)
   - Scale Color over life: 0 → 0,8 → 0 em 0,2 s
   - Scale Mesh Size over life: 1,0
   - Renderer: Mesh Renderer, mesh SM_vfx_faixa, Facing = Default (sem billboard); material `MI_mag_e_Chao`
   - Obs.: Perpendicular a User.Direcao, centrado no cursor (até 8.75 m).
2. **Flipbook principal** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.57 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 641.67 × 962.5 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×2 no renderer, 14 fps, linear 0..7, sem loop; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0); material `MI_mag_e`
   - Obs.: muro_gelo_surge: largura 154 px = blocos×26+50 (código), pivô embaixo.
3. **Blocos de gelo** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Burst Instantaneous 4
   - Lifetime: 3 s
   - Initialize Particle: cor principal (corpo) com fresnel núcleo; Mesh Scale (1.25, 1.25, 0.8) cada (Ø 30 px, 1.6 m de altura), centros espaçados 108.33 cm
   - Scale Color over life: alpha 0,85 fixo; últimos 0,3 s piscam
   - Scale Mesh Size over life: Z 0 → 1 em 0,15 s (surge), 1 até o fim
   - Renderer: Mesh Renderer, mesh SM_vfx_coluna, Facing = Default (sem billboard); material `MI_VFX_Malha_Translucida`
   - Obs.: Vida = User.Duracao_s; o jogo mata o bloco quebrado (User.BlocoQuebrado → Kill por índice).
4. **Névoa fria** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Rate 26/s (pico 32 vivas)
   - Lifetime: 0.8–1.2 s (Random Range)
   - Initialize Particle: cor núcleo 25%; Sprite Size 30–50 cm
   - Velocidade/forma: Shape Location Box 641.67 × 40 × 20 cm; Z 10–30 cm/s
   - Forças: Drag 1; Curl Noise Force: Noise Strength 60, Noise Frequency 0.01
   - Scale Color over life: 0 → 0,25 → 0
   - Scale Sprite Size over life: 0,8 → 1,5
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
   - Escalabilidade: **desligado em Low** (Detail Level / Scalability override)
5. **Quebra (estilhaços)** — CPU — fase: fim da skill / golpe final
   - Spawn: Spawn Burst Instantaneous 42
   - Lifetime: 0.6 s
   - Initialize Particle: cor núcleo→principal; Mesh Scale 0.3–0.6
   - Velocidade/forma: por bloco: Add Velocity from Point 200–450 cm/s + Z 200–400; Gravity -980
   - Scale Color over life: 1 até 70%, → 0
   - Scale Mesh Size over life: 1 → 0,5
   - Renderer: Mesh Renderer, mesh SM_vfx_estilhaco, Facing = Default (sem billboard); material `MI_VFX_Malha_Aditiva`
   - Obs.: No fim da duração ou quando o bloco quebra.

**Sincronização:** loop de 0 s a 3 s. Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Skill):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 90.

## mag_r — Zero Absoluto (Thalion, R (ultimate))

*Zona gigante que causa dano, lentifica e acumula Frio.* Indicador: `area`. Arquétipo: `zona_area`.

- **Sistema:** `NS_mag_r` — Effect Type `EFT_Arena_Ult` — material `MI_mag_r` + `MI_mag_r_Chao`
- **Balance (JSON):** atraso=0.7, duracao=4, raio=130, alcance=380
- **Cores:** principal `#8ce0ff`, secundária `#2f7dff`, núcleo `#f0fbff`
- **Flipbook:** `T_mag_r_sheet` ← `res://assets/vfx/skills/mag/mag_r_sheet.png` — grade 4×2 (8 quadros de 192×192 px), 12 fps, loop [3, 4]
- **Orçamento:** pico somado 161 partículas ≤ 180 (`orcamento_particulas`)

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Raio_m` | float | 5.42 | raio 130 px |
| `User.Alcance_m` | float | 15.83 | alcance 380 px |
| `User.Atraso_s` | float | 0.7 | atraso |
| `User.Duracao_s` | float | 4 | duracao |
| `User.Cor` | LinearColor | #8ce0ff (lin (0.2623, 0.7454, 1.0)) | cor principal |
| `User.CorSecundaria` | LinearColor | #2f7dff (lin (0.0284, 0.2051, 1.0)) | cor secundária |
| `User.CorNucleo` | LinearColor | #f0fbff (lin (0.8714, 0.9647, 1.0)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |

**Emissores:**

1. **Telegraph no chão** — CPU — fase: t = 0 → User.Atraso_s (aviso)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.7 s
   - Initialize Particle: cor principal (preenchimento) + núcleo (borda); Mesh Scale (10.83, 10.83, 1) — diâmetro 10.83 m (malha de 1 m)
   - Scale Color over life: preenchimento alpha 0,18 pulsando ±0,06 a 4 Hz; borda alpha 0,9 fixa; Dynamic Parameter Progresso 0→1 na vida
   - Scale Mesh Size over life: 1,0 constante (área real do golpe, não animar o tamanho)
   - Renderer: Mesh Renderer, mesh SM_vfx_quad_chao, Facing = Default (sem billboard); material `MI_mag_r_Chao`
   - Obs.: Vida = User.Atraso_s. Usa M_VFX_Telegraph_Chao. Também toca o flipbook anel_gelo (2,2×raio) a partir de 0,6×atraso, como no código.
2. **Flipbook principal** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 4 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 1191.67 × 655.42 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×2 no renderer, 12 fps, intro 0..2, depois loop 3..4 até o fim da fase; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Custom Facing Vector (0,0,1) (deitado no chão), Alignment = Custom Alignment = User.Direcao, Sort Order Hint = By View Depth; material `MI_mag_r`
   - Obs.: Squash 0,55 no código = chão visto a 50°; no Unreal o próprio ângulo da câmera faz isso, então use 2,2×raio nos dois eixos se o renderer for deitado no chão.
3. **Flocos** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Rate 58/s (pico 70 vivas)
   - Lifetime: 0.8–1.2 s (Random Range)
   - Initialize Particle: cor núcleo; Sprite Size 5–9 cm
   - Velocidade/forma: Shape Location Cylinder raio 541.67 cm altura 200 cm; Z −60 a −120 cm/s
   - Forças: Curl Noise Force: Noise Strength 120, Noise Frequency 0.02
   - Scale Color over life: 0 → 1 (15%) → 0
   - Scale Sprite Size over life: 1,0
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
4. **Névoa gelada** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Rate 35/s (pico 53 vivas)
   - Lifetime: 1–1.5 s (Random Range)
   - Initialize Particle: cor principal 25%; Sprite Size 60–100 cm
   - Velocidade/forma: Shape Location Disc raio 487.5 cm; Vortex Velocity 30°/s
   - Forças: Drag 1; Curl Noise Force: Noise Strength 80, Noise Frequency 0.01
   - Scale Color over life: 0 → 0,25 → 0
   - Scale Sprite Size over life: 0,8 → 1,3
   - Renderer: Sprite Renderer, Facing Mode = Custom Facing Vector (0,0,1) (deitado no chão), Alignment = Custom Alignment = User.Direcao, Sort Order Hint = By View Depth
   - Escalabilidade: **desligado em Low** (Detail Level / Scalability override)
5. **Borda viva da zona** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 4 s
   - Initialize Particle: cor núcleo 80%; Mesh Scale (5.42, 5.42, 1)
   - Scale Color over life: 0,8 pulsando ±0,15 a 5 Hz (tick 0.2 s)
   - Scale Mesh Size over life: 1,0
   - Renderer: Mesh Renderer, mesh SM_vfx_anel, Facing = Default (sem billboard); material `MI_VFX_Malha_Aditiva`
6. **Cristais subindo (impacto)** — CPU — fase: t = User.Atraso_s (impacto)
   - Spawn: Spawn Burst Instantaneous 35
   - Lifetime: 0.3–0.5 s (Random Range)
   - Initialize Particle: cor núcleo→principal; Sprite Size 8–14 cm
   - Velocidade/forma: Shape Location Ring raio 541.67 cm; Z 300–500 cm/s
   - Forças: Drag 3
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,4
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned

**Sincronização:** aviso (telegraph) de 0 a 0.7 s; impacto em 0.7 s; loop de 0.7 s a 4.7 s. Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Ult):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 180.

## mag_s — Blink (Thalion, SHIFT)

*Teleporte curto na direção do movimento.* Indicador: `dash`. Arquétipo: `blink`.

- **Sistema:** `NS_mag_s` — Effect Type `EFT_Arena_Skill` — material `MI_mag_s`
- **Balance (JSON):** recarga=4
- **Cores:** principal `#8ce0ff`, secundária `#2f7dff`, núcleo `#f0fbff`
- **Flipbook:** `T_mag_s_sheet` ← `res://assets/vfx/skills/mag/mag_s_sheet.png` — grade 4×2 (8 quadros de 128×160 px), 20 fps, sem loop
- **Orçamento:** pico somado 63 partículas ≤ 70 (`orcamento_particulas`)
- **Nota:** Distância do blink 132 px vem de `data/balance.json` (`distancia`).

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Atraso_s` | float | 0 | sem atraso |
| `User.Duracao_s` | float | 0.4 | vida visual = quadros/fps (skill instantânea) |
| `User.Cor` | LinearColor | #8ce0ff (lin (0.2623, 0.7454, 1.0)) | cor principal |
| `User.CorSecundaria` | LinearColor | #2f7dff (lin (0.0284, 0.2051, 1.0)) | cor secundária |
| `User.CorNucleo` | LinearColor | #f0fbff (lin (0.8714, 0.9647, 1.0)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |
| `User.Origem / User.Destino` | Position | — | pontos do salto/corrente |

**Emissores:**

1. **Flipbook principal** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.4 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 533.33 × 666.67 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×2 no renderer, 20 fps, linear 0..7, sem loop; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0); material `MI_mag_s`
   - Obs.: Toca na ORIGEM (pivô embaixo). Uma 2ª instância (mesmo emissor, Spawn Burst com offset User.Destino) toca no destino.
2. **Explosão na origem** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 27
   - Lifetime: 0.25–0.4 s (Random Range)
   - Initialize Particle: cor principal→secundária; Sprite Size 6–12 cm
   - Velocidade/forma: Add Velocity from Point 300–500 cm/s, esfera
   - Forças: Drag 4
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
3. **Implosão no destino** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 27
   - Lifetime: 0.2–0.3 s (Random Range)
   - Initialize Particle: cor núcleo→principal; Sprite Size 6–10 cm
   - Velocidade/forma: Shape Location Sphere raio 80 cm em User.Destino; Point Attraction 1500 cm/s² para o centro
   - Scale Color over life: 0 → 1 → 0
   - Scale Sprite Size over life: 1 → 0,2
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
4. **Linha do salto (ribbon)** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 8
   - Lifetime: 0.15 s
   - Initialize Particle: cor núcleo; Ribbon Width 25 cm
   - Velocidade/forma: 8 partículas em linha de User.Origem até User.Destino (5 m)
   - Scale Color over life: 1 → 0
   - Ribbon Width (curva sobre a vida) over life: 1 → 0
   - Renderer: Ribbon Renderer, Facing = Screen, UV0 = Scale to Ribbon Length, Tessellation off (pixel art)

**Sincronização:** tudo no instante do clique (sem atraso no balance). Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Skill):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 70.

## dk_b — Orbes (Nyxar, básico (botão esquerdo))

*Orbe sombrio teleguiado que atravessa um inimigo.* Indicador: `linha`. Arquétipo: `projetil_orbe`.

- **Sistema:** `NS_dk_b` — Effect Type `EFT_Arena_Basico` — material `MI_dk_b`
- **Balance (JSON):** recarga=0.64, raio=12, alcance=520, velocidade=650
- **Cores:** principal `#b866ff`, secundária `#3a0f6e`, núcleo `#f3e6ff`
- **Flipbook:** `T_dk_b_sheet` ← `res://assets/vfx/skills/dk/dk_b_sheet.png` — grade 4×2 (8 quadros de 96×96 px), 20 fps, loop [0, 7]
- **Orçamento:** pico somado 30 partículas ≤ 36 (`orcamento_particulas`)

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Raio_m` | float | 0.5 | raio 12 px |
| `User.Alcance_m` | float | 21.67 | alcance 520 px |
| `User.Velocidade_mps` | float | 27.08 | velocidade 650 px/s |
| `User.Atraso_s` | float | 0 | sem atraso |
| `User.Duracao_s` | float | 0.8 | tempo de voo = alcance/velocidade |
| `User.Cor` | LinearColor | #b866ff (lin (0.4793, 0.1329, 1.0)) | cor principal |
| `User.CorSecundaria` | LinearColor | #3a0f6e (lin (0.0423, 0.0048, 0.1559)) | cor secundária |
| `User.CorNucleo` | LinearColor | #f3e6ff (lin (0.8963, 0.7913, 1.0)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |

**Emissores:**

1. **Flipbook principal** — CPU — fase: durante o deslocamento
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.8 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 125 × 125 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×2 no renderer, 20 fps, loop 0..7; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned; material `MI_dk_b`
   - Obs.: Cabeça do projétil: sistema anexado ao projétil do jogo (Local Space on). Vida = User.Duracao_s = alcance/velocidade. Teleguiado em dk_b: o ribbon curva sozinho porque segue a posição.
2. **Cauda (ribbon)** — CPU — fase: durante o deslocamento
   - Spawn: Spawn Rate 28/s (pico 7 vivas)
   - Lifetime: 0.15–0.25 s (Random Range)
   - Initialize Particle: cor principal→secundária; Ribbon Width 80 cm
   - Velocidade/forma: Local Space off (fica no mundo); Spawn Rate fixo
   - Scale Color over life: 1 → 0
   - Ribbon Width (curva sobre a vida) over life: 1 → 0
   - Renderer: Ribbon Renderer, Facing = Screen, UV0 = Scale to Ribbon Length, Tessellation off (pixel art)
3. **Brilhos da cauda** — CPU — fase: durante o deslocamento
   - Spawn: Spawn Rate 16/s (pico 5 vivas)
   - Lifetime: 0.15–0.3 s (Random Range)
   - Initialize Particle: cor núcleo; Sprite Size 5–8 cm
   - Velocidade/forma: Add Velocity −User.Direcao × 60–150 cm/s, In-Sphere raio 40 cm
   - Forças: Drag 2
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
   - Escalabilidade: **desligado em Low** (Detail Level / Scalability override)
4. **Disparo (boca)** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 5
   - Lifetime: 0.1–0.2 s (Random Range)
   - Initialize Particle: cor núcleo→principal; Sprite Size 6–10 cm
   - Velocidade/forma: Add Velocity in Cone eixo User.Direcao, 40°, 300–600 cm/s
   - Forças: Drag 5
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,4
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
5. **Impacto** — CPU — fase: disparado pelo jogo (acerto/gatilho)
   - Spawn: Spawn Burst Instantaneous 7
   - Lifetime: 0.15–0.3 s (Random Range)
   - Initialize Particle: cor núcleo→principal; Sprite Size 6–12 cm
   - Velocidade/forma: Add Velocity from Point 300–600 cm/s (semiesfera oposta ao voo)
   - Forças: Drag 4
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
   - Obs.: Sistema filho NS_dk_b_Impacto disparado pelo jogo no acerto/fim do alcance.
6. **Fagulhas orbitando** — CPU — fase: durante o deslocamento
   - Spawn: Spawn Rate 12/s (pico 5 vivas)
   - Lifetime: 0.25–0.4 s (Random Range)
   - Initialize Particle: cor principal; Sprite Size 5–8 cm
   - Velocidade/forma: Shape Location Torus raio 50 cm (Local Space); Vortex Velocity 540°/s
   - Forças: Curl Noise Force: Noise Strength 100, Noise Frequency 0.05
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
   - Escalabilidade: **desligado em Low** (Detail Level / Scalability override)

**Sincronização:** deslocamento por 0.8 s. Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Basico):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 36.

## dk_q — Corrente de Almas (Nyxar, Q)

*Puxa o alvo até você e atordoa.* Indicador: `linha`. Arquétipo: `corrente`.

- **Sistema:** `NS_dk_q` — Effect Type `EFT_Arena_Skill` — material `MI_dk_q`
- **Balance (JSON):** recarga=5.5, raio=10, alcance=270, velocidade=500
- **Cores:** principal `#b866ff`, secundária `#3a0f6e`, núcleo `#f3e6ff`
- **Flipbook:** `T_dk_q_sheet` ← `res://assets/vfx/skills/dk/dk_q_sheet.png` — grade 4×2 (8 quadros de 192×96 px), 16 fps, sem loop
- **Orçamento:** pico somado 44 partículas ≤ 50 (`orcamento_particulas`)

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Raio_m` | float | 0.42 | raio 10 px |
| `User.Alcance_m` | float | 11.25 | alcance 270 px |
| `User.Velocidade_mps` | float | 20.83 | velocidade 500 px/s |
| `User.Atraso_s` | float | 0 | sem atraso |
| `User.Duracao_s` | float | 0.54 | tempo de voo = alcance/velocidade |
| `User.Cor` | LinearColor | #b866ff (lin (0.4793, 0.1329, 1.0)) | cor principal |
| `User.CorSecundaria` | LinearColor | #3a0f6e (lin (0.0423, 0.0048, 0.1559)) | cor secundária |
| `User.CorNucleo` | LinearColor | #f3e6ff (lin (0.8963, 0.7913, 1.0)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |
| `User.Origem / User.Destino` | Position | — | pontos do salto/corrente |

**Emissores:**

1. **Flipbook principal** — CPU — fase: durante o deslocamento
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.54 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 480 × 240 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×2 no renderer, 16 fps, linear 0..7, sem loop; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned; material `MI_dk_q`
   - Obs.: Gancho/cabeça da corrente anexado ao projétil; vida = alcance/vel = 0.54 s.
2. **Corrente (ribbon)** — CPU — fase: durante o deslocamento
   - Spawn: Spawn Per Unit: 1 a cada 102.27 cm (pico 11 vivas)
   - Lifetime: 0.84 s
   - Initialize Particle: cor principal com elos núcleo; Ribbon Width 83.33 cm
   - Velocidade/forma: Ribbon de 2 pontas: User.Origem (mão) → posição do projétil; UV Tiled by Distance com textura de elo (T_dk_q_sheet coluna 0)
   - Scale Color over life: 1 → 1 → 0 nos últimos 0,1 s
   - Ribbon Width (curva sobre a vida) over life: 1,0
   - Renderer: Ribbon Renderer, Facing = Screen, UV0 = Tiled by Distance (Tile Over Length em cm = largura do elo × 2), Tessellation off
3. **Almas (wisps)** — CPU — fase: durante o deslocamento
   - Spawn: Spawn Rate 32/s (pico 16 vivas)
   - Lifetime: 0.3–0.5 s (Random Range)
   - Initialize Particle: cor núcleo→principal; Sprite Size 8–14 cm
   - Velocidade/forma: ao longo da corrente; Add Velocity −User.Direcao × 100 cm/s
   - Forças: Curl Noise Force: Noise Strength 250, Noise Frequency 0.03
   - Scale Color over life: 0 → 0,9 → 0
   - Scale Sprite Size over life: 1 → 0,4
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
4. **Puxão (acerto)** — CPU — fase: disparado pelo jogo (acerto/gatilho)
   - Spawn: Spawn Burst Instantaneous 16
   - Lifetime: 0.2–0.35 s (Random Range)
   - Initialize Particle: cor secundária→principal; Sprite Size 8–12 cm
   - Velocidade/forma: Shape Location Sphere 40 cm no alvo; Velocity para User.Origem 600–900 cm/s
   - Forças: Drag 2
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,4
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
   - Obs.: Quando puxa (força 1140 do balance) e atordoa 0.5 s.

**Sincronização:** deslocamento por 0.54 s. Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Skill):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 50.

## dk_e — Passo Sombrio (Nyxar, E)

*Marca um ponto. Aperte de novo em até 4 s para teleportar e explodir.* Indicador: `area`. Arquétipo: `portal_marca`.

- **Sistema:** `NS_dk_e` — Effect Type `EFT_Arena_Skill` — material `MI_dk_e` + `MI_dk_e_Chao`
- **Balance (JSON):** recarga=9, raio=65, alcance=280
- **Cores:** principal `#b866ff`, secundária `#3a0f6e`, núcleo `#f3e6ff`
- **Flipbook:** `T_dk_e_sheet` ← `res://assets/vfx/skills/dk/dk_e_sheet.png` — grade 4×2 (8 quadros de 128×128 px), 14 fps, loop [2, 7]
- **Orçamento:** pico somado 53 partículas ≤ 60 (`orcamento_particulas`)
- **Nota:** Janela de 4 s para reativar vem de `data/balance.json` (`janela`); explosão com atraso 0,12 s é constante do código (`herois/skills_dk.gd`).

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Raio_m` | float | 2.71 | raio 65 px |
| `User.Alcance_m` | float | 11.67 | alcance 280 px |
| `User.Atraso_s` | float | 0 | sem atraso |
| `User.Duracao_s` | float | 4 | ver notas |
| `User.Cor` | LinearColor | #b866ff (lin (0.4793, 0.1329, 1.0)) | cor principal |
| `User.CorSecundaria` | LinearColor | #3a0f6e (lin (0.0423, 0.0048, 0.1559)) | cor secundária |
| `User.CorNucleo` | LinearColor | #f3e6ff (lin (0.8963, 0.7913, 1.0)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |

**Emissores:**

1. **Marca no chão** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 4 s
   - Initialize Particle: cor secundária 25% + borda principal; Mesh Scale (5.42, 5.42, 1) — raio 2.71 m
   - Scale Color over life: preenchimento 0,2 pulsando; borda 0,9; Progresso 1→0 (tempo restante da janela)
   - Scale Mesh Size over life: 1,0
   - Renderer: Mesh Renderer, mesh SM_vfx_quad_chao, Facing = Default (sem billboard); material `MI_dk_e_Chao`
   - Obs.: Vida = User.Duracao_s = janela de 4 s. Mostra a área da explosão futura.
2. **Flipbook principal** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 4 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 533.33 × 533.33 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×2 no renderer, 14 fps, intro 0..1, depois loop 2..7 até o fim da fase; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Custom Facing Vector (0,0,1) (deitado no chão), Alignment = Custom Alignment = User.Direcao, Sort Order Hint = By View Depth; material `MI_dk_e`
   - Obs.: Intro 0–1 ao marcar, loop 2–7 enquanto a janela dura.
3. **Fiapos subindo** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Rate 15/s (pico 14 vivas)
   - Lifetime: 0.6–0.9 s (Random Range)
   - Initialize Particle: cor principal; Sprite Size 6–10 cm
   - Velocidade/forma: Shape Location Ring raio 216.67 cm; Z 60–120 cm/s
   - Forças: Curl Noise Force: Noise Strength 120, Noise Frequency 0.03
   - Scale Color over life: 0 → 0,8 → 0
   - Scale Sprite Size over life: 1 → 0,4
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
   - Escalabilidade: **desligado em Low** (Detail Level / Scalability override)
4. **Explosão ao teleportar** — CPU — fase: disparado pelo jogo (acerto/gatilho)
   - Spawn: Spawn Burst Instantaneous 36
   - Lifetime: 0.3–0.5 s (Random Range)
   - Initialize Particle: cor núcleo→principal→secundária; Sprite Size 8–16 cm
   - Velocidade/forma: Add Velocity from Point 500–900 cm/s (plano XY)
   - Forças: Drag 3
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
   - Obs.: 0,12 s depois do teleporte (código); raio 2.71 m.
5. **Anel da explosão** — CPU — fase: disparado pelo jogo (acerto/gatilho)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.35 s
   - Initialize Particle: cor principal; Mesh Scale 0.2 → 2.71
   - Scale Color over life: 1 → 0
   - Scale Mesh Size over life: 0,2 → 1,0 ease-out
   - Renderer: Mesh Renderer, mesh SM_vfx_anel, Facing = Default (sem billboard); material `MI_VFX_Malha_Aditiva`

**Sincronização:** loop de 0 s a 4 s. Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Skill):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 60.

## dk_r — Eclipse (Nyxar, R (ultimate))

*Buraco negro que suga e explode atordoando.* Indicador: `area`. Arquétipo: `buraco_negro`.

- **Sistema:** `NS_dk_r` — Effect Type `EFT_Arena_Ult` — material `MI_dk_r` + `MI_dk_r_Chao`
- **Balance (JSON):** atraso=0.78, duracao=1.4, raio=101, alcance=260
- **Cores:** principal `#b866ff`, secundária `#3a0f6e`, núcleo `#f3e6ff`
- **Flipbook:** `T_dk_r_sheet` ← `res://assets/vfx/skills/dk/dk_r_sheet.png` — grade 4×2 (8 quadros de 192×192 px), 12 fps, loop [1, 2]
- **Orçamento:** pico somado 179 partículas ≤ 200 (`orcamento_particulas`)

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Raio_m` | float | 4.21 | raio 101 px |
| `User.Alcance_m` | float | 10.83 | alcance 260 px |
| `User.Atraso_s` | float | 0.78 | atraso |
| `User.Duracao_s` | float | 1.4 | duracao |
| `User.Cor` | LinearColor | #b866ff (lin (0.4793, 0.1329, 1.0)) | cor principal |
| `User.CorSecundaria` | LinearColor | #3a0f6e (lin (0.0423, 0.0048, 0.1559)) | cor secundária |
| `User.CorNucleo` | LinearColor | #f3e6ff (lin (0.8963, 0.7913, 1.0)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |

**Emissores:**

1. **Telegraph no chão** — CPU — fase: t = 0 → User.Atraso_s (aviso)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.78 s
   - Initialize Particle: cor principal (preenchimento) + núcleo (borda); Mesh Scale (8.42, 8.42, 1) — diâmetro 8.42 m (malha de 1 m)
   - Scale Color over life: preenchimento alpha 0,18 pulsando ±0,06 a 4 Hz; borda alpha 0,9 fixa; Dynamic Parameter Progresso 0→1 na vida
   - Scale Mesh Size over life: 1,0 constante (área real do golpe, não animar o tamanho)
   - Renderer: Mesh Renderer, mesh SM_vfx_quad_chao, Facing = Default (sem billboard); material `MI_dk_r_Chao`
   - Obs.: Vida = User.Atraso_s. Usa M_VFX_Telegraph_Chao. 
2. **Flipbook principal** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 1.4 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 841.67 × 841.67 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×2 no renderer, 12 fps, intro 0..0, depois loop 1..2 até o fim da fase; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0); material `MI_dk_r`
   - Obs.: Spawn em User.Atraso_s; vida User.Duracao_s; intro 0, loop 1–2, quadros 3–7 = colapso no fim (2º emissor ou SubUV por Normalized Age).
3. **Sucção (partículas para dentro)** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Rate 121/s (pico 97 vivas)
   - Lifetime: 0.5–0.8 s (Random Range)
   - Initialize Particle: cor principal→núcleo; Sprite Size 5–10 cm
   - Velocidade/forma: Shape Location Ring raio 420.83 cm; Point Attraction 1200 cm/s² p/ centro; Vortex Velocity 240°/s
   - Forças: Drag 0.5
   - Scale Color over life: 0 → 1 → 0 ao chegar no centro (Kill in sphere 20 cm)
   - Scale Sprite Size over life: 1 → 0,2
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
4. **Núcleo escuro** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 1.4 s
   - Initialize Particle: cor secundária #3a0f6e opaca; Sprite Size 210.42 cm
   - Scale Color over life: alpha 0 → 0,95 (10%) → 0,95 → 0
   - Scale Sprite Size over life: 0,4 → 1,0 → 1,15 pulsando
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
   - Obs.: Material M_VFX_Translucido_Blend (escurece de verdade).
5. **Anel de borda** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 1.4 s
   - Initialize Particle: cor principal 80%; Mesh Scale (4.21, 4.21, 1)
   - Scale Color over life: 0,8; encolhe 3% por tick (0.55 s)
   - Scale Mesh Size over life: 1,0 → 0,9
   - Renderer: Mesh Renderer, mesh SM_vfx_anel, Facing = Default (sem billboard); material `MI_VFX_Malha_Aditiva`
6. **Explosão final** — CPU — fase: fim da skill / golpe final
   - Spawn: Spawn Burst Instantaneous 78
   - Lifetime: 0.3–0.5 s (Random Range)
   - Initialize Particle: cor núcleo→principal; Sprite Size 10–18 cm
   - Velocidade/forma: Add Velocity from Point 700–1100 cm/s
   - Forças: Drag 3
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
   - Obs.: Em t = Atraso + Duração (2.18 s): dano final e atordoa 0.55 s.

**Sincronização:** aviso (telegraph) de 0 a 0.78 s; impacto em 0.78 s; loop de 0.78 s a 2.18 s. Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Ult):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 200.

## dk_s — Névoa (Nyxar, SHIFT)

*Dash com invencibilidade que deixa rastro que lentifica.* Indicador: `dash`. Arquétipo: `rastro_dash`.

- **Sistema:** `NS_dk_s` — Effect Type `EFT_Arena_Skill` — material `MI_dk_s` + `MI_dk_s_Chao`
- **Balance (JSON):** recarga=4, duracao=0.05, velocidade=3000
- **Cores:** principal `#b866ff`, secundária `#3a0f6e`, núcleo `#f3e6ff`
- **Flipbook:** `T_dk_s_sheet` ← `res://assets/vfx/skills/dk/dk_s_sheet.png` — grade 4×2 (8 quadros de 192×96 px), 24 fps, sem loop
- **Orçamento:** pico somado 54 partículas ≤ 60 (`orcamento_particulas`)
- **Nota:** Rastro: 3 áreas de raio 28 px por 1,6 s, a 30/80/130 px do início (código `herois/skills_dk.gd`).

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Velocidade_mps` | float | 125 | velocidade 3000 px/s |
| `User.Atraso_s` | float | 0 | sem atraso |
| `User.Duracao_s` | float | 0.05 | duracao |
| `User.Cor` | LinearColor | #b866ff (lin (0.4793, 0.1329, 1.0)) | cor principal |
| `User.CorSecundaria` | LinearColor | #3a0f6e (lin (0.0423, 0.0048, 0.1559)) | cor secundária |
| `User.CorNucleo` | LinearColor | #f3e6ff (lin (0.8963, 0.7913, 1.0)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |

**Emissores:**

1. **Flipbook principal** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.33 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 800 × 400 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×2 no renderer, 24 fps, linear 0..7, sem loop; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Custom Facing Vector (0,0,1) (deitado no chão), Alignment = Custom Alignment = User.Direcao, Sort Order Hint = By View Depth; material `MI_dk_s`
   - Obs.: Na origem do dash, alinhado a User.Direcao (borda de ataque para a frente).
2. **Rastro (ribbon)** — CPU — fase: durante o deslocamento
   - Spawn: Spawn Per Unit: 1 a cada 62.5 cm (pico 10 vivas)
   - Lifetime: 0.2–0.3 s (Random Range)
   - Initialize Particle: cor principal→secundária; Ribbon Width 60 cm
   - Velocidade/forma: preso ao dono; Spawn Per Unit (espaçamento calculado)
   - Scale Color over life: 1 → 0
   - Ribbon Width (curva sobre a vida) over life: 1 → 0,2
   - Renderer: Ribbon Renderer, Facing = Screen, UV0 = Scale to Ribbon Length, Tessellation off (pixel art)
3. **Linhas de velocidade** — CPU — fase: durante o deslocamento
   - Spawn: Spawn Per Unit: 1 a cada 41.67 cm (pico 15 vivas)
   - Lifetime: 0.1–0.18 s (Random Range)
   - Initialize Particle: cor núcleo; Sprite Size 4 × 30 cm
   - Velocidade/forma: Add Velocity −User.Direcao × 200 cm/s, offset aleatório ±30 cm lateral
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: Y 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
4. **Poeira início/fim** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 15
   - Lifetime: 0.3–0.5 s (Random Range)
   - Initialize Particle: cor secundária a 40% alpha; Sprite Size 20–35 cm
   - Velocidade/forma: Add Velocity in Cone eixo −User.Direcao, 60°, 100–250 cm/s
   - Forças: Drag 4; Curl Noise Force: Noise Strength 120, Noise Frequency 0.02
   - Scale Color over life: 0 → 0,45 (15%) → 0
   - Scale Sprite Size over life: 0,6 → 1,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
5. **Névoa que lentifica (chão)** — CPU — fase: t = 0 → 1,6 s (rastro que fica no chão, independe de User.Duracao_s)
   - Spawn: Spawn Burst Instantaneous 3
   - Lifetime: 1.6 s
   - Initialize Particle: cor secundária a 35% alpha + borda principal; Mesh Scale 3 × (2.33, 2.33, 1) a 30/80/130 px
   - Scale Color over life: 0 → 0,35 (10%) → 0,35 (85%) → 0
   - Scale Mesh Size over life: 0,8 → 1,0
   - Renderer: Mesh Renderer, mesh SM_vfx_quad_chao, Facing = Default (sem billboard); material `MI_dk_s_Chao`
   - Obs.: Área real de dano/lentidão (raio 28 px, 1,6 s, do código).
6. **Fumaça da névoa** — CPU — fase: t = 0 → 1,6 s (rastro que fica no chão, independe de User.Duracao_s)
   - Spawn: Spawn Rate 11/s (pico 10 vivas)
   - Lifetime: 0.6–0.9 s (Random Range)
   - Initialize Particle: cor secundária→principal a 30%; Sprite Size 30–50 cm
   - Velocidade/forma: Shape Location Box ao longo do rastro; Z 20–50 cm/s
   - Forças: Curl Noise Force: Noise Strength 80, Noise Frequency 0.01
   - Scale Color over life: 0 → 0,3 → 0
   - Scale Sprite Size over life: 0,7 → 1,4
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
   - Escalabilidade: **desligado em Low** (Detail Level / Scalability override)

**Sincronização:** deslocamento por 0.05 s. Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Skill):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 60.

## brom_b — Martelada (Brom, básico (botão esquerdo))

*Duas marteladas. A segunda é pesada e atordoa rapidinho.* Indicador: `cone`. Arquétipo: `impacto_martelo`.

- **Sistema:** `NS_brom_b` — Effect Type `EFT_Arena_Basico` — material `MI_brom_b`
- **Balance (JSON):** recarga=0.38, raio=72, arco=120, raio_final=84
- **Cores:** principal `#ff8c40`, secundária `#ff4026`, núcleo `#fff0c8`
- **Flipbook:** `T_brom_b_sheet` ← `res://assets/vfx/skills/brom/brom_b_sheet.png` — grade 4×2 (8 quadros de 160×128 px), 16 fps, sem loop
- **Orçamento:** pico somado 54 partículas ≤ 60 (`orcamento_particulas`)

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Raio_m` | float | 3 | raio 72 px |
| `User.RaioFinal_m` | float | 3.5 | raio_final 84 px |
| `User.Arco_graus` | float | 120 | arco |
| `User.Atraso_s` | float | 0 | sem atraso |
| `User.Duracao_s` | float | 0.22 | vida do slash em mundo/fx.gd |
| `User.Cor` | LinearColor | #ff8c40 (lin (1.0, 0.2623, 0.0513)) | cor principal |
| `User.CorSecundaria` | LinearColor | #ff4026 (lin (1.0, 0.0513, 0.0194)) | cor secundária |
| `User.CorNucleo` | LinearColor | #fff0c8 (lin (1.0, 0.8714, 0.5776)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |
| `User.GolpeFinal` | bool | 0 | 1 no último golpe do combo |

**Emissores:**

1. **Flipbook principal** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.5 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 777.78 × 622.22 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×2 no renderer, 16 fps, linear 0..7, sem loop; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0); material `MI_brom_b`
   - Obs.: Na ponta do martelo: dono + User.Direcao × 210 cm.
2. **Arco do golpe (ribbon)** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 13
   - Lifetime: 0.15–0.24 s (Random Range)
   - Initialize Particle: cor principal→secundária; Ribbon Width 90 cm
   - Velocidade/forma: Shape Location Ring raio 240 cm, arco 120°
   - Scale Color over life: 1 → 0
   - Ribbon Width (curva sobre a vida) over life: 1 → 0,3
   - Renderer: Ribbon Renderer, Facing = Screen, UV0 = Scale to Ribbon Length, Tessellation off (pixel art)
3. **Poeira no chão** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 26
   - Lifetime: 0.35–0.6 s (Random Range)
   - Initialize Particle: cor secundária 45%; Sprite Size 25–40 cm
   - Velocidade/forma: Add Velocity in Cone eixo User.Direcao, 60°, 150–350 cm/s
   - Forças: Drag 4; Curl Noise Force: Noise Strength 150, Noise Frequency 0.02
   - Scale Color over life: 0 → 0,5 → 0
   - Scale Sprite Size over life: 0,6 → 1,4
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
4. **Pedras** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 13
   - Lifetime: 0.5 s
   - Initialize Particle: cor secundária; Mesh Scale 0.3–0.5
   - Velocidade/forma: Z 300–500 cm/s + User.Direcao 100–250; Gravity -980
   - Scale Color over life: 1 até 80%, → 0
   - Scale Mesh Size over life: 1 → 0,6
   - Renderer: Mesh Renderer, mesh SM_vfx_estilhaco, Facing = Default (sem billboard); material `MI_VFX_Malha_Aditiva`
5. **Anel da 2ª martelada** — CPU — fase: fim da skill / golpe final
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.3 s
   - Initialize Particle: cor núcleo; Mesh Scale 0.2 → 3.5
   - Scale Color over life: 1 → 0
   - Scale Mesh Size over life: 0,2 → 1,0
   - Renderer: Mesh Renderer, mesh SM_vfx_anel, Facing = Default (sem billboard); material `MI_VFX_Malha_Aditiva`
   - Escalabilidade: **desligado em Low** (Detail Level / Scalability override)
   - Obs.: Só no golpe pesado (User.GolpeFinal = 1).

**Sincronização:** tudo no instante do clique (sem atraso no balance). Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Basico):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 60.

## brom_q — Terremoto (Brom, Q)

*Crava o martelo no chão: dano em volta e deixa lento.* Indicador: `em_volta`. Arquétipo: `onda_anel`.

- **Sistema:** `NS_brom_q` — Effect Type `EFT_Arena_Skill` — material `MI_brom_q` + `MI_brom_q_Chao`
- **Balance (JSON):** recarga=6, atraso=0.35, raio=135
- **Cores:** principal `#ff8c40`, secundária `#ff4026`, núcleo `#fff0c8`
- **Flipbook:** `T_brom_q_sheet` ← `res://assets/vfx/skills/brom/brom_q_sheet.png` — grade 4×2 (8 quadros de 192×160 px), 14 fps, sem loop
- **Orçamento:** pico somado 108 partículas ≤ 120 (`orcamento_particulas`)

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Raio_m` | float | 5.62 | raio 135 px |
| `User.Atraso_s` | float | 0.35 | atraso |
| `User.Duracao_s` | float | 0.57 | vida visual = quadros/fps (skill instantânea) |
| `User.Cor` | LinearColor | #ff8c40 (lin (1.0, 0.2623, 0.0513)) | cor principal |
| `User.CorSecundaria` | LinearColor | #ff4026 (lin (1.0, 0.0513, 0.0194)) | cor secundária |
| `User.CorNucleo` | LinearColor | #fff0c8 (lin (1.0, 0.8714, 0.5776)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |

**Emissores:**

1. **Telegraph no chão** — CPU — fase: t = 0 → User.Atraso_s (aviso)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.35 s
   - Initialize Particle: cor principal (preenchimento) + núcleo (borda); Mesh Scale (11.25, 11.25, 1) — diâmetro 11.25 m (malha de 1 m)
   - Scale Color over life: preenchimento alpha 0,18 pulsando ±0,06 a 4 Hz; borda alpha 0,9 fixa; Dynamic Parameter Progresso 0→1 na vida
   - Scale Mesh Size over life: 1,0 constante (área real do golpe, não animar o tamanho)
   - Renderer: Mesh Renderer, mesh SM_vfx_quad_chao, Facing = Default (sem billboard); material `MI_brom_q_Chao`
   - Obs.: Vida = User.Atraso_s. Usa M_VFX_Telegraph_Chao. Centrado no dono deslocado 24 px para a frente (`deslocamento`).
2. **Flipbook principal** — CPU — fase: t = User.Atraso_s (impacto)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.57 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 1125 × 937.5 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×2 no renderer, 14 fps, linear 0..7, sem loop; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Custom Facing Vector (0,0,1) (deitado no chão), Alignment = Custom Alignment = User.Direcao, Sort Order Hint = By View Depth; material `MI_brom_q`
   - Obs.: Spawn em t = User.Atraso_s (rachaduras/onda).
3. **Onda de choque** — CPU — fase: t = User.Atraso_s (impacto)
   - Spawn: Spawn Burst Instantaneous 2
   - Lifetime: 0.35 s
   - Initialize Particle: cor núcleo (1º) / principal (2º, +0,08 s); Mesh Scale 0.2 → 5.62 (raio 5.62 m)
   - Scale Color over life: 1 → 0
   - Scale Mesh Size over life: 0,2 → 1,0 ease-out
   - Renderer: Mesh Renderer, mesh SM_vfx_anel, Facing = Default (sem billboard); material `MI_VFX_Malha_Aditiva`
4. **Poeira em anel** — CPU — fase: t = User.Atraso_s (impacto)
   - Spawn: Spawn Burst Instantaneous 65
   - Lifetime: 0.5–0.8 s (Random Range)
   - Initialize Particle: cor secundária 45%; Sprite Size 30–55 cm
   - Velocidade/forma: Shape Location Ring raio 225 cm; Add Velocity from Point 250–450 cm/s
   - Forças: Drag 3; Curl Noise Force: Noise Strength 180, Noise Frequency 0.01
   - Scale Color over life: 0 → 0,5 → 0
   - Scale Sprite Size over life: 0,6 → 1,5
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
5. **Pedras** — CPU — fase: t = User.Atraso_s (impacto)
   - Spawn: Spawn Burst Instantaneous 39
   - Lifetime: 0.7 s
   - Initialize Particle: cor secundária; Mesh Scale 0.35–0.7
   - Velocidade/forma: Shape Location Ring raio 281.25 cm; Z 400–700 cm/s; Gravity -980
   - Scale Color over life: 1 até 75%, → 0
   - Scale Mesh Size over life: 1 → 0,5
   - Renderer: Mesh Renderer, mesh SM_vfx_estilhaco, Facing = Default (sem billboard); material `MI_VFX_Malha_Aditiva`

**Sincronização:** aviso (telegraph) de 0 a 0.35 s; impacto em 0.35 s. Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Skill):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 120.

## brom_e — Rugido (Brom, E)

*Fica imparável, cura um pouco, ganha Fúria e deixa lento quem está perto.* Indicador: `nenhum`. Arquétipo: `aura_rugido`.

- **Sistema:** `NS_brom_e` — Effect Type `EFT_Arena_Skill` — material `MI_brom_e`
- **Balance (JSON):** recarga=9, duracao=2, raio=160
- **Cores:** principal `#ff8c40`, secundária `#ff4026`, núcleo `#fff0c8`
- **Flipbook:** `T_brom_e_sheet` ← `res://assets/vfx/skills/brom/brom_e_sheet.png` — grade 4×2 (8 quadros de 160×160 px), 14 fps, sem loop
- **Orçamento:** pico somado 80 partículas ≤ 90 (`orcamento_particulas`)

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Raio_m` | float | 6.67 | raio 160 px |
| `User.Atraso_s` | float | 0 | sem atraso |
| `User.Duracao_s` | float | 2 | duracao |
| `User.Cor` | LinearColor | #ff8c40 (lin (1.0, 0.2623, 0.0513)) | cor principal |
| `User.CorSecundaria` | LinearColor | #ff4026 (lin (1.0, 0.0513, 0.0194)) | cor secundária |
| `User.CorNucleo` | LinearColor | #fff0c8 (lin (1.0, 0.8714, 0.5776)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |

**Emissores:**

1. **Flipbook principal** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 2 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 375 × 375 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×2 no renderer, 14 fps, linear 0..7, sem loop; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0); material `MI_brom_e`
   - Obs.: cura_dourada (90 px no código), segue o dono, pivô embaixo. Vida = User.Duracao_s = 2 s.
2. **Ondas do rugido** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 2
   - Lifetime: 0.45 s
   - Initialize Particle: cor principal (externa) / #ffe699 (interna, cor do código); Mesh Scale 0.2 → 6.67 e 0.2 → 4
   - Scale Color over life: 1 → 0
   - Scale Mesh Size over life: 0,2 → 1,0 ease-out
   - Renderer: Mesh Renderer, mesh SM_vfx_anel, Facing = Default (sem billboard); material `MI_VFX_Malha_Aditiva`
   - Obs.: Raio externo = raio de lentidão 6.67 m.
3. **Chamas de fúria** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Rate 85/s (pico 51 vivas)
   - Lifetime: 0.35–0.6 s (Random Range)
   - Initialize Particle: cor núcleo→principal→secundária; Sprite Size 10–18 cm
   - Velocidade/forma: Shape Location Cylinder raio 40 cm em volta do dono; Z 150–300 cm/s
   - Forças: Drag 1; Curl Noise Force: Noise Strength 220, Noise Frequency 0.04
   - Scale Color over life: 0 → 1 (10%) → 0
   - Scale Sprite Size over life: 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
4. **Faíscas de cura** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Rate 27/s (pico 25 vivas)
   - Lifetime: 0.6–0.9 s (Random Range)
   - Initialize Particle: cor núcleo; Sprite Size 5–8 cm
   - Velocidade/forma: In-Sphere 50 cm; Z 80–150 cm/s
   - Scale Color over life: 0 → 1 → 0
   - Scale Sprite Size over life: 1,0
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
   - Escalabilidade: **desligado em Low** (Detail Level / Scalability override)
5. **Borda da lentidão** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.6 s
   - Initialize Particle: cor secundária 50%; Mesh Scale (6.67, 6.67, 1)
   - Scale Color over life: 0,5 → 0
   - Scale Mesh Size over life: 1,0
   - Renderer: Mesh Renderer, mesh SM_vfx_anel, Facing = Default (sem billboard); material `MI_VFX_Malha_Aditiva`

**Sincronização:** loop de 0 s a 2 s. Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Skill):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 90.

## brom_r — Colosso de Fúria (Brom, R (ultimate))

*Com a Fúria no ápice, vira o Colosso: maior, mais dano, menos dano recebido, imparável e marteladas em onda de choque.* Indicador: `nenhum`. Arquétipo: `transformacao`.

- **Sistema:** `NS_brom_r` — Effect Type `EFT_Arena_Ult` — material `MI_brom_r`
- **Balance (JSON):** duracao=8, raio=150
- **Cores:** principal `#ff8c40`, secundária `#ff4026`, núcleo `#fff0c8`
- **Flipbook:** `T_brom_r_sheet` ← `res://assets/vfx/skills/brom/brom_r_sheet.png` — grade 4×2 (8 quadros de 160×224 px), 12 fps, sem loop
- **Orçamento:** pico somado 179 partículas ≤ 200 (`orcamento_particulas`)

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Raio_m` | float | 6.25 | raio 150 px |
| `User.Atraso_s` | float | 0 | sem atraso |
| `User.Duracao_s` | float | 8 | duracao |
| `User.Cor` | LinearColor | #ff8c40 (lin (1.0, 0.2623, 0.0513)) | cor principal |
| `User.CorSecundaria` | LinearColor | #ff4026 (lin (1.0, 0.0513, 0.0194)) | cor secundária |
| `User.CorNucleo` | LinearColor | #fff0c8 (lin (1.0, 0.8714, 0.5776)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |

**Emissores:**

1. **Flipbook principal** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.67 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 500 × 700 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×2 no renderer, 12 fps, linear 0..7, sem loop; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0); material `MI_brom_r`
   - Obs.: coluna_fogo (120 px no código, atraso 0,3 s), segue o dono, pivô embaixo.
2. **Coluna de fúria** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.6 s
   - Initialize Particle: cor principal→núcleo; Mesh Scale (1.0, 1.0, 0 → 1.5) — Ø 1 m × até 3 m
   - Scale Color over life: 1 → 0
   - Scale Mesh Size over life: Z 0 → 1 em 0,15 s, depois X/Y 1 → 0,3
   - Renderer: Mesh Renderer, mesh SM_vfx_coluna, Facing = Default (sem billboard); material `MI_VFX_Malha_Aditiva`
3. **Anel de ativação** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.5 s
   - Initialize Particle: cor secundária (RAGE); Mesh Scale 0.2 → 3.75
   - Scale Color over life: 1 → 0
   - Scale Mesh Size over life: 0,2 → 1,0
   - Renderer: Mesh Renderer, mesh SM_vfx_anel, Facing = Default (sem billboard); material `MI_VFX_Malha_Aditiva`
   - Obs.: fx.ring 90 px do código.
4. **Explosão de ativação** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 58
   - Lifetime: 0.4–0.6 s (Random Range)
   - Initialize Particle: cor núcleo→principal; Sprite Size 8–16 cm
   - Velocidade/forma: Add Velocity from Point 600–1000 cm/s; Gravity −330 cm/s² (código grav −80)
   - Forças: Drag 2
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
5. **Brasas da aura** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Rate 78/s (pico 78 vivas)
   - Lifetime: 0.6–1 s (Random Range)
   - Initialize Particle: cor núcleo→principal; Sprite Size 5–9 cm
   - Velocidade/forma: Shape Location Cylinder raio 50 cm (Local Space); Z 120–250 cm/s
   - Forças: Curl Noise Force: Noise Strength 250, Noise Frequency 0.03
   - Scale Color over life: 0 → 1 → 0
   - Scale Sprite Size over life: 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
   - Obs.: Durante User.Duracao_s = 8 s.
6. **Calor nos pés** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Rate 48/s (pico 39 vivas)
   - Lifetime: 0.5–0.8 s (Random Range)
   - Initialize Particle: cor secundária 40%; Sprite Size 40–60 cm
   - Velocidade/forma: In-Sphere 40 cm (achatada Z×0,2)
   - Forças: Curl Noise Force: Noise Strength 80, Noise Frequency 0.02
   - Scale Color over life: 0 → 0,4 → 0
   - Scale Sprite Size over life: 0,8 → 1,3
   - Renderer: Sprite Renderer, Facing Mode = Custom Facing Vector (0,0,1) (deitado no chão), Alignment = Custom Alignment = User.Direcao, Sort Order Hint = By View Depth
   - Escalabilidade: **desligado em Low** (Detail Level / Scalability override)
7. **Onda da martelada transformada** — CPU — fase: disparado pelo jogo (acerto/gatilho)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.35 s
   - Initialize Particle: cor núcleo; Mesh Scale 0.2 → 6.25 (raio 6.25 m)
   - Scale Color over life: 1 → 0
   - Scale Mesh Size over life: 0,2 → 1,0
   - Renderer: Mesh Renderer, mesh SM_vfx_anel, Facing = Default (sem billboard); material `MI_VFX_Malha_Aditiva`
   - Obs.: Sistema filho NS_brom_r_Onda disparado a cada martelada enquanto transformado.

**Sincronização:** loop de 0 s a 8 s. Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Ult):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 200.

## brom_s — Avalanche (Brom, SHIFT)

*Corrida de ombro curta que empurra quem estiver na frente.* Indicador: `dash`. Arquétipo: `rastro_dash`.

- **Sistema:** `NS_brom_s` — Effect Type `EFT_Arena_Skill` — material `MI_brom_s`
- **Balance (JSON):** recarga=4, duracao=0.14, velocidade=560
- **Cores:** principal `#ff8c40`, secundária `#ff4026`, núcleo `#fff0c8`
- **Flipbook:** `T_brom_s_sheet` ← `res://assets/vfx/skills/brom/brom_s_sheet.png` — grade 4×2 (8 quadros de 192×96 px), 24 fps, sem loop
- **Orçamento:** pico somado 52 partículas ≤ 60 (`orcamento_particulas`)

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Velocidade_mps` | float | 23.33 | velocidade 560 px/s |
| `User.Atraso_s` | float | 0 | sem atraso |
| `User.Duracao_s` | float | 0.14 | duracao |
| `User.Cor` | LinearColor | #ff8c40 (lin (1.0, 0.2623, 0.0513)) | cor principal |
| `User.CorSecundaria` | LinearColor | #ff4026 (lin (1.0, 0.0513, 0.0194)) | cor secundária |
| `User.CorNucleo` | LinearColor | #fff0c8 (lin (1.0, 0.8714, 0.5776)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |

**Emissores:**

1. **Flipbook principal** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.33 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 800 × 400 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×2 no renderer, 24 fps, linear 0..7, sem loop; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Custom Facing Vector (0,0,1) (deitado no chão), Alignment = Custom Alignment = User.Direcao, Sort Order Hint = By View Depth; material `MI_brom_s`
   - Obs.: Na origem do dash, alinhado a User.Direcao (borda de ataque para a frente).
2. **Rastro (ribbon)** — CPU — fase: durante o deslocamento
   - Spawn: Spawn Per Unit: 1 a cada 25.13 cm (pico 13 vivas)
   - Lifetime: 0.2–0.3 s (Random Range)
   - Initialize Particle: cor principal→secundária; Ribbon Width 60 cm
   - Velocidade/forma: preso ao dono; Spawn Per Unit (espaçamento calculado)
   - Scale Color over life: 1 → 0
   - Ribbon Width (curva sobre a vida) over life: 1 → 0,2
   - Renderer: Ribbon Renderer, Facing = Screen, UV0 = Scale to Ribbon Length, Tessellation off (pixel art)
3. **Linhas de velocidade** — CPU — fase: durante o deslocamento
   - Spawn: Spawn Per Unit: 1 a cada 17.19 cm (pico 19 vivas)
   - Lifetime: 0.1–0.18 s (Random Range)
   - Initialize Particle: cor núcleo; Sprite Size 4 × 30 cm
   - Velocidade/forma: Add Velocity −User.Direcao × 200 cm/s, offset aleatório ±30 cm lateral
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: Y 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
4. **Poeira início/fim** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 19
   - Lifetime: 0.3–0.5 s (Random Range)
   - Initialize Particle: cor secundária a 40% alpha; Sprite Size 20–35 cm
   - Velocidade/forma: Add Velocity in Cone eixo −User.Direcao, 60°, 100–250 cm/s
   - Forças: Drag 4; Curl Noise Force: Noise Strength 120, Noise Frequency 0.02
   - Scale Color over life: 0 → 0,45 (15%) → 0
   - Scale Sprite Size over life: 0,6 → 1,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)

**Sincronização:** deslocamento por 0.14 s. Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Skill):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 60.

## ves_b — Corte Duplo (Vesper, básico (botão esquerdo))

*2 cortes rápidos e um giro que empurra. Passiva: pelas costas +50% e pontos de Sombra (3 pontos = explosão).* Indicador: `cone`. Arquétipo: `corte_arco`.

- **Sistema:** `NS_ves_b` — Effect Type `EFT_Arena_Basico` — material `MI_ves_b`
- **Balance (JSON):** recarga=0.2, raio=54, arco=120, raio_final=52
- **Cores:** principal `#54f0ff`, secundária `#9a4dff`, núcleo `#f0ffff`
- **Flipbook:** `T_ves_b_sheet` ← `res://assets/vfx/skills/ves/ves_b_sheet.png` — grade 4×2 (8 quadros de 128×128 px), 24 fps, sem loop
- **Orçamento:** pico somado 35 partículas ≤ 40 (`orcamento_particulas`)
- **Nota:** Giro (3º golpe) usa `raio_final` = 52 px.

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Raio_m` | float | 2.25 | raio 54 px |
| `User.RaioFinal_m` | float | 2.17 | raio_final 52 px |
| `User.Arco_graus` | float | 120 | arco |
| `User.Atraso_s` | float | 0 | sem atraso |
| `User.Duracao_s` | float | 0.22 | vida do slash em mundo/fx.gd |
| `User.Cor` | LinearColor | #54f0ff (lin (0.0887, 0.8714, 1.0)) | cor principal |
| `User.CorSecundaria` | LinearColor | #9a4dff (lin (0.3231, 0.0742, 1.0)) | cor secundária |
| `User.CorNucleo` | LinearColor | #f0ffff (lin (0.8714, 1.0, 1.0)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |
| `User.GolpeFinal` | bool | 0 | 1 no último golpe do combo |

**Emissores:**

1. **Flipbook principal** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.33 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 433.33 × 433.33 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×2 no renderer, 24 fps, linear 0..7, sem loop; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Custom Facing Vector (0,0,1) (deitado no chão), Alignment = Custom Alignment = User.Direcao, Sort Order Hint = By View Depth; material `MI_ves_b`
   - Obs.: Posição = dono + User.Direcao × 123.75 cm. Espelhar (UV flip) a cada golpe alternado.
2. **Arco do corte (ribbon)** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 11
   - Lifetime: 0.12–0.2 s (Random Range)
   - Initialize Particle: cor principal→secundária ao longo do ribbon; Ribbon Width 67.5 cm
   - Velocidade/forma: sem velocidade: Shape Location = Ring, raio 180 cm (User.Raio_m×80), arco 120° centrado em User.Direcao; Ribbon Link Order = ângulo normalizado
   - Scale Color over life: alpha 1 (0%) → 0,8 (40%) → 0 (100%)
   - Ribbon Width (curva sobre a vida) over life: largura 1,0 → 0,3
   - Renderer: Ribbon Renderer, Facing = Screen, UV0 = Scale to Ribbon Length, Tessellation off (pixel art)
3. **Faíscas** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 15
   - Lifetime: 0.15–0.3 s (Random Range)
   - Initialize Particle: cor núcleo→principal; Sprite Size 6–10 cm (pixel quadrado)
   - Velocidade/forma: Add Velocity in Cone: eixo User.Direcao, ângulo 60°, 675–1125 cm/s
   - Forças: Drag 4
   - Scale Color over life: 1,0 → 1,0 (50%) → 0 (100%)
   - Scale Sprite Size over life: 1,0 → 0,4
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
4. **Anel do golpe final** — CPU — fase: fim da skill / golpe final
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.25 s
   - Initialize Particle: cor núcleo; Mesh Scale 0.2 → 2.17 (raio 2.17 m)
   - Scale Color over life: alpha 1 → 0 linear
   - Scale Mesh Size over life: Scale Mesh Size 0,2 → 1,0 (ease-out)
   - Renderer: Mesh Renderer, mesh SM_vfx_anel, Facing = Default (sem billboard); material `MI_VFX_Malha_Aditiva`
   - Escalabilidade: **desligado em Low** (Detail Level / Scalability override)
   - Obs.: Só no último golpe do combo (User.GolpeFinal = 1).
5. **Poeira do golpe final** — CPU — fase: fim da skill / golpe final
   - Spawn: Spawn Burst Instantaneous 7
   - Lifetime: 0.3–0.5 s (Random Range)
   - Initialize Particle: cor secundária a 40% alpha; Sprite Size 20–35 cm
   - Velocidade/forma: Add Velocity from Point, 433.33–650 cm/s, no plano do chão
   - Forças: Drag 5; Curl Noise Force: Noise Strength 150, Noise Frequency 0.02
   - Scale Color over life: 0 → 0,5 (10%) → 0 (100%)
   - Scale Sprite Size over life: 0,6 → 1,4
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
   - Escalabilidade: **desligado em Low** (Detail Level / Scalability override)

**Sincronização:** tudo no instante do clique (sem atraso no balance). Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Basico):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 40.

## ves_q — Corte em X (Vesper, Q)

*2 cortes em X. No alvo marcado o 2º corte dobra e deixa lento.* Indicador: `cone`. Arquétipo: `corte_x`.

- **Sistema:** `NS_ves_q` — Effect Type `EFT_Arena_Skill` — material `MI_ves_q`
- **Balance (JSON):** recarga=6, raio=56, arco=120
- **Cores:** principal `#54f0ff`, secundária `#9a4dff`, núcleo `#f0ffff`
- **Flipbook:** `T_ves_q_sheet` ← `res://assets/vfx/skills/ves/ves_q_sheet.png` — grade 4×2 (8 quadros de 128×128 px), 22 fps, sem loop
- **Orçamento:** pico somado 41 partículas ≤ 48 (`orcamento_particulas`)
- **Nota:** Cortes em 0,06 s e 0,20 s após o clique são constantes do código (`herois/skills_ves.gd`, `agendar`).

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Raio_m` | float | 2.33 | raio 56 px |
| `User.Arco_graus` | float | 120 | arco |
| `User.Atraso_s` | float | 0.06 | ver notas |
| `User.Duracao_s` | float | 0.22 | vida do slash em mundo/fx.gd |
| `User.Cor` | LinearColor | #54f0ff (lin (0.0887, 0.8714, 1.0)) | cor principal |
| `User.CorSecundaria` | LinearColor | #9a4dff (lin (0.3231, 0.0742, 1.0)) | cor secundária |
| `User.CorNucleo` | LinearColor | #f0ffff (lin (0.8714, 1.0, 1.0)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |

**Emissores:**

1. **Flipbook principal** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.36 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 466.67 × 466.67 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×2 no renderer, 22 fps, linear 0..7, sem loop; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Custom Facing Vector (0,0,1) (deitado no chão), Alignment = Custom Alignment = User.Direcao, Sort Order Hint = By View Depth; material `MI_ves_q`
   - Obs.: Quadros 0–3 = 1º corte (t=0,06 s), 4–7 = 2º corte (t=0,20 s), em User.Direcao ±0,6 rad (código).
2. **Corte 1 (ribbon)** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 8
   - Lifetime: 0.15–0.2 s (Random Range)
   - Initialize Particle: cor principal (ciano); Ribbon Width 58.33 cm
   - Velocidade/forma: Spawn em t=0.06 s; linha reta de 326.67 cm girada −0,6 rad em relação a User.Direcao
   - Scale Color over life: 1 → 0
   - Ribbon Width (curva sobre a vida) over life: 1 → 0,2
   - Renderer: Ribbon Renderer, Facing = Screen, UV0 = Scale to Ribbon Length, Tessellation off (pixel art)
3. **Corte 2 (ribbon)** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 8
   - Lifetime: 0.15–0.2 s (Random Range)
   - Initialize Particle: cor secundária (roxo); Ribbon Width 58.33 cm
   - Velocidade/forma: Spawn em t=0.2 s; linha reta de 326.67 cm girada +0,6 rad em relação a User.Direcao
   - Scale Color over life: 1 → 0
   - Ribbon Width (curva sobre a vida) over life: 1 → 0,2
   - Renderer: Ribbon Renderer, Facing = Screen, UV0 = Scale to Ribbon Length, Tessellation off (pixel art)
4. **Faíscas cruzadas** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 16
   - Lifetime: 0.12–0.25 s (Random Range)
   - Initialize Particle: cor núcleo; Sprite Size 5–8 cm
   - Velocidade/forma: Add Velocity in Cone eixo User.Direcao, 60°, 500–800 cm/s
   - Forças: Drag 5
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
5. **Marca de lentidão** — CPU — fase: disparado pelo jogo (acerto/gatilho)
   - Spawn: Spawn Burst Instantaneous 8
   - Lifetime: 0.4–0.6 s (Random Range)
   - Initialize Particle: cor secundária; Sprite Size 8–12 cm
   - Velocidade/forma: In-Sphere 30 cm no alvo marcado; Z 40–80 cm/s
   - Scale Color over life: 0 → 1 → 0
   - Scale Sprite Size over life: 1,0
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
   - Escalabilidade: **desligado em Low** (Detail Level / Scalability override)
   - Obs.: Só quando o 2º corte acerta o marcado (dobra e lentifica 1 s).

**Sincronização:** evento principal em 0.06 s (sem telegraph no chão: golpe imediato). Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Skill):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 48.

## ves_e — Marca da Morte (Vesper, E)

*Marca o inimigo mais perto do mouse por 4 s: +20% de dano nele. Matar o marcado recarrega o SHIFT.* Indicador: `nenhum`. Arquétipo: `marca_alvo`.

- **Sistema:** `NS_ves_e` — Effect Type `EFT_Arena_Skill` — material `MI_ves_e`
- **Balance (JSON):** recarga=10, duracao=4, alcance=168
- **Cores:** principal `#54f0ff`, secundária `#9a4dff`, núcleo `#f0ffff`
- **Flipbook:** `T_ves_e_sheet` ← `res://assets/vfx/skills/ves/ves_e_sheet.png` — grade 4×2 (8 quadros de 96×96 px), 12 fps, loop [0, 7]
- **Orçamento:** pico somado 20 partículas ≤ 24 (`orcamento_particulas`)

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Alcance_m` | float | 7 | alcance 168 px |
| `User.Atraso_s` | float | 0 | sem atraso |
| `User.Duracao_s` | float | 4 | duracao |
| `User.Cor` | LinearColor | #54f0ff (lin (0.0887, 0.8714, 1.0)) | cor principal |
| `User.CorSecundaria` | LinearColor | #9a4dff (lin (0.3231, 0.0742, 1.0)) | cor secundária |
| `User.CorNucleo` | LinearColor | #f0ffff (lin (0.8714, 1.0, 1.0)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |

**Emissores:**

1. **Flipbook principal** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 4 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 291.67 × 291.67 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×2 no renderer, 12 fps, loop 0..7; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0); material `MI_ves_e`
   - Obs.: espiral_roxa 70 px acima do alvo (−30 px), segue o alvo. Vida = User.Duracao_s = 4 s.
2. **Anel no alvo** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 4 s
   - Initialize Particle: cor secundária; Mesh Scale (1.25, 1.25, 1)
   - Scale Color over life: 1 pulsando ±0,2 a 3 Hz; últimos 0,5 s piscam
   - Scale Mesh Size over life: 1,0 (0,5 → 1,0 no spawn)
   - Renderer: Mesh Renderer, mesh SM_vfx_anel, Facing = Default (sem billboard); material `MI_VFX_Malha_Aditiva`
3. **Fagulhas da marca** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Rate 13/s (pico 8 vivas)
   - Lifetime: 0.4–0.6 s (Random Range)
   - Initialize Particle: cor secundária→principal; Sprite Size 4–7 cm
   - Velocidade/forma: Shape Location Ring raio 50 cm acima do alvo; Z −40 cm/s
   - Forças: Curl Noise Force: Noise Strength 80, Noise Frequency 0.05
   - Scale Color over life: 0 → 1 → 0
   - Scale Sprite Size over life: 1,0
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
4. **Explosão ao matar o marcado** — CPU — fase: disparado pelo jogo (acerto/gatilho)
   - Spawn: Spawn Burst Instantaneous 10
   - Lifetime: 0.3–0.5 s (Random Range)
   - Initialize Particle: cor núcleo→secundária; Sprite Size 6–12 cm
   - Velocidade/forma: Add Velocity from Point 400–700 cm/s
   - Forças: Drag 3
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
   - Escalabilidade: **desligado em Low** (Detail Level / Scalability override)
   - Obs.: Junto com o banner 'SHIFT PRONTO' do jogo.

**Sincronização:** loop de 0 s a 4 s. Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Skill):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 24.

## ves_r — Dança das Lâminas (Vesper, R (ultimate))

*Some 1 s invisível e invencível, aparece na área e dá 3 cortes. O último executa quem ficar abaixo de 25%. Se não matar, volta.* Indicador: `area`. Arquétipo: `danca_laminas`.

- **Sistema:** `NS_ves_r` — Effect Type `EFT_Arena_Ult` — material `MI_ves_r` + `MI_ves_r_Chao`
- **Balance (JSON):** atraso=1, raio=72, alcance=144
- **Cores:** principal `#54f0ff`, secundária `#9a4dff`, núcleo `#f0ffff`
- **Flipbook:** `T_ves_r_sheet` ← `res://assets/vfx/skills/ves/ves_r_sheet.png` — grade 4×2 (8 quadros de 160×160 px), 18 fps, sem loop
- **Orçamento:** pico somado 107 partículas ≤ 120 (`orcamento_particulas`)
- **Nota:** Cortes em atraso+0,05 / +0,27 / +0,49 s e retorno em atraso+0,75 s são constantes do código (`herois/skills_ves.gd`).

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Raio_m` | float | 3 | raio 72 px |
| `User.Alcance_m` | float | 6 | alcance 144 px |
| `User.Atraso_s` | float | 1 | atraso |
| `User.Duracao_s` | float | 0.44 | vida visual = quadros/fps (skill instantânea) |
| `User.Cor` | LinearColor | #54f0ff (lin (0.0887, 0.8714, 1.0)) | cor principal |
| `User.CorSecundaria` | LinearColor | #9a4dff (lin (0.3231, 0.0742, 1.0)) | cor secundária |
| `User.CorNucleo` | LinearColor | #f0ffff (lin (0.8714, 1.0, 1.0)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |

**Emissores:**

1. **Telegraph no chão** — CPU — fase: t = 0 → User.Atraso_s (aviso)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 1 s
   - Initialize Particle: cor principal (preenchimento) + núcleo (borda); Mesh Scale (6, 6, 1) — diâmetro 6 m (malha de 1 m)
   - Scale Color over life: preenchimento alpha 0,18 pulsando ±0,06 a 4 Hz; borda alpha 0,9 fixa; Dynamic Parameter Progresso 0→1 na vida
   - Scale Mesh Size over life: 1,0 constante (área real do golpe, não animar o tamanho)
   - Renderer: Mesh Renderer, mesh SM_vfx_quad_chao, Facing = Default (sem billboard); material `MI_ves_r_Chao`
   - Obs.: Vida = User.Atraso_s. Usa M_VFX_Telegraph_Chao. Círculo da área (fx.sprite circle 2×raio, vida atraso+0,7 s no código).
2. **Some (fumaça na origem)** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 30
   - Lifetime: 0.4–0.5 s (Random Range)
   - Initialize Particle: cor secundária; Sprite Size 8–14 cm
   - Velocidade/forma: Add Velocity from Point 600–1000 cm/s
   - Forças: Drag 3
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
   - Obs.: burst 22 roxo do código.
3. **Flipbook principal** — CPU — fase: t = User.Atraso_s (impacto)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.44 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 660 × 660 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×2 no renderer, 18 fps, linear 0..7, sem loop; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Custom Facing Vector (0,0,1) (deitado no chão), Alignment = Custom Alignment = User.Direcao, Sort Order Hint = By View Depth; material `MI_ves_r`
   - Obs.: Começa em t = User.Atraso_s + 0,05; 8 quadros a 18 fps ≈ 0,44 s cobrem os 3 cortes.
4. **Corte 1 (ribbon)** — CPU — fase: t = User.Atraso_s (impacto)
   - Spawn: Spawn Burst Instantaneous 15
   - Lifetime: 0.18–0.22 s (Random Range)
   - Initialize Particle: cor principal; Ribbon Width 75 cm
   - Velocidade/forma: t = Atraso + 0.05 s; Shape Location Ring raio 240 cm, arco 137° (2,4 rad), girado 0 rad
   - Scale Color over life: 1 → 0
   - Ribbon Width (curva sobre a vida) over life: 1 → 0,2
   - Renderer: Ribbon Renderer, Facing = Screen, UV0 = Scale to Ribbon Length, Tessellation off (pixel art)
5. **Corte 2 (ribbon)** — CPU — fase: t = User.Atraso_s (impacto)
   - Spawn: Spawn Burst Instantaneous 15
   - Lifetime: 0.18–0.22 s (Random Range)
   - Initialize Particle: cor principal; Ribbon Width 75 cm
   - Velocidade/forma: t = Atraso + 0.27 s; Shape Location Ring raio 240 cm, arco 137° (2,4 rad), girado 2.1 rad
   - Scale Color over life: 1 → 0
   - Ribbon Width (curva sobre a vida) over life: 1 → 0,2
   - Renderer: Ribbon Renderer, Facing = Screen, UV0 = Scale to Ribbon Length, Tessellation off (pixel art)
6. **Corte 3 (ribbon)** — CPU — fase: t = User.Atraso_s (impacto)
   - Spawn: Spawn Burst Instantaneous 15
   - Lifetime: 0.18–0.22 s (Random Range)
   - Initialize Particle: cor secundária (último, executa); Ribbon Width 75 cm
   - Velocidade/forma: t = Atraso + 0.49 s; Shape Location Ring raio 240 cm, arco 137° (2,4 rad), girado 4.2 rad
   - Scale Color over life: 1 → 0
   - Ribbon Width (curva sobre a vida) over life: 1 → 0,2
   - Renderer: Ribbon Renderer, Facing = Screen, UV0 = Scale to Ribbon Length, Tessellation off (pixel art)
7. **Faíscas de execução** — CPU — fase: fim da skill / golpe final
   - Spawn: Spawn Burst Instantaneous 30
   - Lifetime: 0.2–0.35 s (Random Range)
   - Initialize Particle: cor núcleo; Sprite Size 6–10 cm
   - Velocidade/forma: Add Velocity from Point 500–900 cm/s
   - Forças: Drag 4
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
   - Escalabilidade: **desligado em Low** (Detail Level / Scalability override)
   - Obs.: Só se o último corte executar (abaixo de 25% da vida).

**Sincronização:** aviso (telegraph) de 0 a 1 s; impacto em 1 s. Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Ult):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 120.

## ves_s — Passo Sombrio (Vesper, SHIFT)

*Blink curto. Mirando no marcado, aparece nas costas dele. Fica invisível por 1,5 s.* Indicador: `dash`. Arquétipo: `blink`.

- **Sistema:** `NS_ves_s` — Effect Type `EFT_Arena_Skill` — material `MI_ves_s`
- **Balance (JSON):** recarga=8, alcance=192
- **Cores:** principal `#54f0ff`, secundária `#9a4dff`, núcleo `#f0ffff`
- **Flipbook:** `T_ves_s_sheet` ← `res://assets/vfx/skills/ves/ves_s_sheet.png` — grade 4×2 (8 quadros de 128×160 px), 20 fps, sem loop
- **Orçamento:** pico somado 62 partículas ≤ 70 (`orcamento_particulas`)
- **Nota:** Invisibilidade 1.5 s e distância 120 px vêm de `data/balance.json` (`invis_duracao`, `distancia`).

**Parâmetros de usuário** (no Unreal multiplique metros por 100 → cm):

| Parâmetro | Tipo | Valor padrão | Origem |
|---|---|---|---|
| `User.Alcance_m` | float | 8 | alcance 192 px |
| `User.Atraso_s` | float | 0 | sem atraso |
| `User.Duracao_s` | float | 1.5 | ver notas |
| `User.Cor` | LinearColor | #54f0ff (lin (0.0887, 0.8714, 1.0)) | cor principal |
| `User.CorSecundaria` | LinearColor | #9a4dff (lin (0.3231, 0.0742, 1.0)) | cor secundária |
| `User.CorNucleo` | LinearColor | #f0ffff (lin (0.8714, 1.0, 1.0)) | cor do núcleo |
| `User.Direcao` | Vector | (1,0,0) | mira do jogador (m.f), plano XY |
| `User.Origem / User.Destino` | Position | — | pontos do salto/corrente |

**Emissores:**

1. **Flipbook principal** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 1
   - Lifetime: 0.4 s
   - Initialize Particle: cor branco × User.Cor (tinta na MI); Sprite Size = 533.33 × 666.67 cm
   - Scale Color over life: alpha 0→1 em 0–5%, 1 até 80%, 1→0 em 100%
   - Scale Sprite Size over life: constante 1,0 (o flipbook já anima)
   - Sub UV Animation: Sub Image Size 4×2 no renderer, 20 fps, linear 0..7, sem loop; Sub UV Blending **off** (pixel art)
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0); material `MI_ves_s`
   - Obs.: Toca na ORIGEM (pivô embaixo). Uma 2ª instância (mesmo emissor, Spawn Burst com offset User.Destino) toca no destino.
2. **Explosão na origem** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 20
   - Lifetime: 0.25–0.4 s (Random Range)
   - Initialize Particle: cor principal→secundária; Sprite Size 6–12 cm
   - Velocidade/forma: Add Velocity from Point 300–500 cm/s, esfera
   - Forças: Drag 4
   - Scale Color over life: 1 → 0
   - Scale Sprite Size over life: 1 → 0,3
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
3. **Implosão no destino** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 20
   - Lifetime: 0.2–0.3 s (Random Range)
   - Initialize Particle: cor núcleo→principal; Sprite Size 6–10 cm
   - Velocidade/forma: Shape Location Sphere raio 80 cm em User.Destino; Point Attraction 1500 cm/s² para o centro
   - Scale Color over life: 0 → 1 → 0
   - Scale Sprite Size over life: 1 → 0,2
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Velocity Aligned
4. **Linha do salto (ribbon)** — CPU — fase: t = 0 (ao apertar)
   - Spawn: Spawn Burst Instantaneous 8
   - Lifetime: 0.15 s
   - Initialize Particle: cor núcleo; Ribbon Width 25 cm
   - Velocidade/forma: 8 partículas em linha de User.Origem até User.Destino (8 m)
   - Scale Color over life: 1 → 0
   - Ribbon Width (curva sobre a vida) over life: 1 → 0
   - Renderer: Ribbon Renderer, Facing = Screen, UV0 = Scale to Ribbon Length, Tessellation off (pixel art)
5. **Fumaça de invisibilidade** — CPU — fase: User.Atraso_s → User.Atraso_s + User.Duracao_s (loop)
   - Spawn: Spawn Rate 21/s (pico 13 vivas)
   - Lifetime: 0.4–0.6 s (Random Range)
   - Initialize Particle: cor secundária 25%; Sprite Size 20–35 cm
   - Velocidade/forma: preso ao dono; In-Sphere 30 cm; Z 20–40 cm/s
   - Forças: Curl Noise Force: Noise Strength 60, Noise Frequency 0.03
   - Scale Color over life: 0 → 0,25 → 0
   - Scale Sprite Size over life: 0,7 → 1,2
   - Renderer: Sprite Renderer, Facing Mode = Face Camera Plane, Alignment = Unaligned, pivô embaixo (Pivot Offset 0.5, 1.0)
   - Escalabilidade: **desligado em Low** (Detail Level / Scalability override)
   - Obs.: Durante User.Duracao_s = 1.5 s (invisível). Só o próprio jogador/aliados veem (o jogo decide a visibilidade).

**Sincronização:** loop de 0 s a 1.5 s. Use Emitter State com Loop Behavior = Once, Loop Delay = User.Atraso_s nos emissores de impacto/loop e Loop Duration = User.Duracao_s nos de loop.

**Escalabilidade (EFT_Arena_Skill):** Low = Spawn Count Scale 0,35 e emissores marcados desligados; Medium = 0,65; High = 1,0. Max Particles do sistema = 70.

