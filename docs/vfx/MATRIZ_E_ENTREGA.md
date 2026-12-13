# VFX das skills: matriz herói × skill e entrega

Sessão de 2026-12-13, branch local `vfx-skills-local` sobre `main` @ ac8760d (o branch `qc-overnight-2026-12-13` do QC anterior não estava neste ambiente). **Sem push, sem merge, sem PR.**

Legenda: ✓ entregue e conferido · R = receita escrita, não executada (sem Unreal) · P = prompt pronto, não executado (sem ChatGPT) · — = não se aplica

| Herói | Slot | Skill | VFX hoje no jogo (código) | Receita Niagara | MI Unreal | Folha Godot (procedural) | SpriteFrames + Processo .tres | Texturas p/ Chat | Ligado no jogo |
|---|---|---|---|---|---|---|---|---|---|
| Valeron (war) | b | Combo | slash_branco (próprio); corte_impacto (próprio, 3º golpe); fx.slash procedural | R `NS_war_b` | R `MI_war_b` | ✓ `war_b_sheet.png` 4×2 @ 24 fps | ✓ | P C04, C08, C13, C01 | não (folha pronta; ligar exige mudar herois/, precisa OK do dono) |
| Valeron (war) | q | Golpe Sísmico | vento_chao (SÓ terceiro, desligado: USE_THIRD_PARTY=false); telegraph de área | R `NS_war_q` | R `MI_war_q` | ✓ `war_q_sheet.png` 4×2 @ 16 fps | ✓ | P C05, C06, C12, C13, C02 | ✓ `vento_chao` próprio substitui o de terceiros desligado |
| Valeron (war) | e | Guarda de Ferro | escudo_runico (próprio) | R `NS_war_e` | R `MI_war_e` | ✓ `war_e_sheet.png` 4×2 @ 14 fps | ✓ | P E02, C08, C10, C13 | não (folha pronta; ligar exige mudar herois/, precisa OK do dono) |
| Valeron (war) | r | Quebra-Terra | corte_impacto (próprio); espada_fogo (SÓ terceiro, desligado); fx.ring | R `NS_war_r` | R `MI_war_r` | ✓ `war_r_sheet.png` 4×2 @ 16 fps | ✓ | P E08, C05, C02, C12, C06, C13 | ✓ `espada_fogo` próprio substitui o de terceiros desligado |
| Valeron (war) | s | Investida | nenhum flipbook (só fantasma/partículas do dash genérico) | R `NS_war_s` | R `MI_war_s` | ✓ `war_s_sheet.png` 4×2 @ 24 fps | ✓ | P C11, C07, C06, C13 | não (folha pronta; ligar exige mudar herois/, precisa OK do dono) |
| Lyra (arc) | b | Tiro | fx.burst procedural; projétil desenhado | R `NS_arc_b` | R `MI_arc_b` | ✓ `arc_b_sheet.png` 4×1 @ 20 fps | ✓ | P E03, C07, C08, C16 | não (folha pronta; ligar exige mudar herois/, precisa OK do dono) |
| Lyra (arc) | q | Flecha Perfurante | fx.slash procedural; projétil desenhado | R `NS_arc_q` | R `MI_arc_q` | ✓ `arc_q_sheet.png` 4×1 @ 24 fps | ✓ | P E03, C07, C08, C16 | não (folha pronta; ligar exige mudar herois/, precisa OK do dono) |
| Lyra (arc) | e | Armadilha | fx.ring procedural | R `NS_arc_e` | R `MI_arc_e` | ✓ `arc_e_sheet.png` 4×2 @ 14 fps | ✓ | P E07, C08, C16 | não (folha pronta; ligar exige mudar herois/, precisa OK do dono) |
| Lyra (arc) | r | Chuva de Flechas | fx.ring procedural; telegraph de área | R `NS_arc_r` | R `MI_arc_r` | ✓ `arc_r_sheet.png` 4×2 @ 14 fps | ✓ | P E03, C02, C06, C16 | não (folha pronta; ligar exige mudar herois/, precisa OK do dono) |
| Lyra (arc) | s | Rolamento | nenhum flipbook | R `NS_arc_s` | R `MI_arc_s` | ✓ `arc_s_sheet.png` 4×2 @ 24 fps | ✓ | P C11, C07, C06, E03, C16 | não (folha pronta; ligar exige mudar herois/, precisa OK do dono) |
| Thalion (mag) | b | Estilhaço | rajada_gelo (próprio); explosao_gelo (próprio, hit) | R `NS_mag_b` | R `MI_mag_b` | ✓ `mag_b_sheet.png` 4×2 @ 20 fps | ✓ | P C01, C07, C08, E05, C14 | não (folha pronta; ligar exige mudar herois/, precisa OK do dono) |
| Thalion (mag) | q | Lança de Gelo | flecha_gelo (próprio); explosao_gelo (próprio, hit) | R `NS_mag_q` | R `MI_mag_q` | ✓ `mag_q_sheet.png` 4×2 @ 16 fps | ✓ | P E11, C07, C08, E05, C14 | não (folha pronta; ligar exige mudar herois/, precisa OK do dono) |
| Thalion (mag) | e | Muralha de Gelo | muro_gelo_surge (próprio); fx.ring/burst | R `NS_mag_e` | R `MI_mag_e` | ✓ `mag_e_sheet.png` 4×2 @ 14 fps | ✓ | P E06, C10, E05, C06, C14 | não (folha pronta; ligar exige mudar herois/, precisa OK do dono) |
| Thalion (mag) | r | Zero Absoluto | anel_gelo (próprio); espada_gelo (SÓ terceiro, desligado, vfx_loop) | R `NS_mag_r` | R `MI_mag_r` | ✓ `mag_r_sheet.png` 4×2 @ 12 fps | ✓ | P C02, E05, C10, C03, C14 | ✓ `espada_gelo` próprio substitui o de terceiros desligado |
| Thalion (mag) | s | Blink | vortice_gelo (próprio) | R `NS_mag_s` | R `MI_mag_s` | ✓ `mag_s_sheet.png` 4×2 @ 20 fps | ✓ | P C09, C11, C06, C14 | não (folha pronta; ligar exige mudar herois/, precisa OK do dono) |
| Nyxar (dk) | b | Orbes | orbe_roxo (SÓ terceiro, desligado); explosao_roxa (próprio, hit); sprite orb | R `NS_dk_b` | R `MI_dk_b` | ✓ `dk_b_sheet.png` 4×2 @ 20 fps | ✓ | P C01, C03, C07, C08, C15 | ✓ `orbe_roxo` próprio substitui o de terceiros desligado |
| Nyxar (dk) | q | Corrente de Almas | correntes (próprio); sprite chain | R `NS_dk_q` | R `MI_dk_q` | ✓ `dk_q_sheet.png` 4×2 @ 16 fps | ✓ | P E04, C07, C08, C15 | não (folha pronta; ligar exige mudar herois/, precisa OK do dono) |
| Nyxar (dk) | e | Passo Sombrio | espiral_roxa (próprio); domo_roxo (SÓ terceiro, desligado); sprite circle | R `NS_dk_e` | R `MI_dk_e` | ✓ `dk_e_sheet.png` 4×2 @ 14 fps | ✓ | P E09, C09, C05, C02, C15 | ✓ `domo_roxo` próprio substitui o de terceiros desligado |
| Nyxar (dk) | r | Eclipse | buraco_negro (próprio, loop); explosao_roxa (próprio, fim) | R `NS_dk_r` | R `MI_dk_r` | ✓ `dk_r_sheet.png` 4×2 @ 12 fps | ✓ | P E01, C02, C05, C08, C06, C15 | não (folha pronta; ligar exige mudar herois/, precisa OK do dono) |
| Nyxar (dk) | s | Névoa | fx.burst procedural | R `NS_dk_s` | R `MI_dk_s` | ✓ `dk_s_sheet.png` 4×2 @ 24 fps | ✓ | P C06, C03, C11, C07, C15 | não (folha pronta; ligar exige mudar herois/, precisa OK do dono) |
| Brom (brom) | b | Martelada | impacto_fogo (próprio); fx.slash | R `NS_brom_b` | R `MI_brom_b` | ✓ `brom_b_sheet.png` 4×2 @ 16 fps | ✓ | P C04, C08, C12, C13 | não (folha pronta; ligar exige mudar herois/, precisa OK do dono) |
| Brom (brom) | q | Terremoto | martelada_chao (próprio) | R `NS_brom_q` | R `MI_brom_q` | ✓ `brom_q_sheet.png` 4×2 @ 14 fps | ✓ | P C05, C02, C12, C06, C13 | não (folha pronta; ligar exige mudar herois/, precisa OK do dono) |
| Brom (brom) | e | Rugido | cura_dourada (próprio); fx.ring x2 | R `NS_brom_e` | R `MI_brom_e` | ✓ `brom_e_sheet.png` 4×2 @ 14 fps | ✓ | P C02, C05, C01, C13 | não (folha pronta; ligar exige mudar herois/, precisa OK do dono) |
| Brom (brom) | r | Colosso de Fúria | explosao_rocha (próprio); coluna_fogo (próprio) | R `NS_brom_r` | R `MI_brom_r` | ✓ `brom_r_sheet.png` 4×2 @ 12 fps | ✓ | P C05, C02, C03, C06, C12, C13 | não (folha pronta; ligar exige mudar herois/, precisa OK do dono) |
| Brom (brom) | s | Avalanche | nenhum flipbook | R `NS_brom_s` | R `MI_brom_s` | ✓ `brom_s_sheet.png` 4×2 @ 24 fps | ✓ | P C11, C07, C06, C12, C13 | não (folha pronta; ligar exige mudar herois/, precisa OK do dono) |
| Vesper (ves) | b | Corte Duplo | slash_branco (próprio); fx.slash; explosao_roxa (passiva Sombra) | R `NS_ves_b` | R `MI_ves_b` | ✓ `ves_b_sheet.png` 4×2 @ 24 fps | ✓ | P C04, C08, C17, C15 | não (folha pronta; ligar exige mudar herois/, precisa OK do dono) |
| Vesper (ves) | q | Corte em X | fx.slash procedural | R `NS_ves_q` | R `MI_ves_q` | ✓ `ves_q_sheet.png` 4×2 @ 22 fps | ✓ | P C04, C08, C17 | não (folha pronta; ligar exige mudar herois/, precisa OK do dono) |
| Vesper (ves) | e | Marca da Morte | espiral_roxa (próprio); fx.ring/burst | R `NS_ves_e` | R `MI_ves_e` | ✓ `ves_e_sheet.png` 4×2 @ 12 fps | ✓ | P E10, C09, C15 | não (folha pronta; ligar exige mudar herois/, precisa OK do dono) |
| Vesper (ves) | r | Dança das Lâminas | corte_impacto (próprio); sprite circle; fx.slash | R `NS_ves_r` | R `MI_ves_r` | ✓ `ves_r_sheet.png` 4×2 @ 18 fps | ✓ | P C04, C09, E09, C05, C17, C15 | não (folha pronta; ligar exige mudar herois/, precisa OK do dono) |
| Vesper (ves) | s | Passo Sombrio | fx.burst procedural | R `NS_ves_s` | R `MI_ves_s` | ✓ `ves_s_sheet.png` 4×2 @ 20 fps | ✓ | P C09, C11, C07, C17, C15 | não (folha pronta; ligar exige mudar herois/, precisa OK do dono) |

30/30 skills levantadas de `herois/herois.gd`, `herois/skills_*.gd` e `data/balance.json`. Nenhuma inventada, nenhuma omitida.

## O que é real e o que é receita

| Fonte | Situação verificada | O que veio dela |
|---|---|---|
| Unreal Engine | Não instalado no PC (sem UnrealEditor, sem .uproject, sem registro do launcher) nem aqui | Nada executado. Receitas `receitas_niagara.md`, `materiais_ue.md`, script `ue_criar_materiais.py` (só `py_compile` + mock) |
| Codex | Só o app desktop da Microsoft Store no PC; sem CLI; sem Unreal para atuar | Nada executado. Handoff em `handoff_codex.md` |
| ChatGPT | Sem acesso nesta sessão | Nada gerado. Especificação de 28 texturas em `texturas_chatgpt.md/.json` + 30 prompts de folha em `prompts_chatgpt.md` |
| Google Drive | Sem conector e sem Drive for Desktop no PC | Nada usado |
| Blender | Não instalado | Meshes glTF gerados por script |
| Godot 4.7.1 (aqui) | Real, headless + render por software (llvmpipe) | Testes, prints de QC, importação dos meshes |

## QC em loop (feito)

- Rodada 1 (agentes): 3 rodadas sobre contact sheets em areia/grama/pedra; quadros vazios, glow cortado, halo, preenchimentos sujos corrigidos; verificador `conferir_flipbooks.py` tudo OK (alfa 0 nas bordas, RGB 0 onde alfa 0, halo 0, loops fecham com razão 0,89–1,13).
- Rodada 1 (Godot): preview a 50° e 60° para os 6 heróis; sprites passaram a billboard (as folhas já vêm achatadas a 50°), tamanhos pelo balance.
- Rodada 2 (câmera real do jogo a 50°, arena 3D): os 5 efeitos ligados desenhados no jogo. P1 corrigido: `espada_gelo` (anel fino sumia na areia → mais grosso, lâminas maiores); `dk_s` Névoa (bolhas escuras sumiam na pedra → roxo claro + brilho). Re-renderizado e conferido.
- Pendências P1 abertas: `espada_gelo` só cobre a metade de trás da zona por causa do `oy` do código; `domo_roxo` ainda um pouco opaco; loop de 2 quadros do `mag_r`/`espada_gelo` tem pouca vida; a 60° as elipses pré-achatadas a 50° ficam um pouco desalinhadas (refazer folhas se 60° virar oficial).
- Desempenho (software, só relativo): cena vazia ~10 ms/quadro; 8 skills de maior orçamento juntas ~19 ms, 847 partículas (orçamento 1210). Todas as skills abaixo do orçamento.

## Testes

`godot --headless --path . -s res://ferramentas/testar.gd` → **TUDO OK** (com o teste novo `ferramentas/testes/teste_vfx_skills.gd`, que também foi conferido falhando quando um .tres some). Os avisos de ObjectDB vazado no encerramento já apareciam antes da mudança.

## Licenças

Ver `manifesto_licencas.json`. Achado P0 fora do escopo desta mudança: `assets/vfx/terceiros/` (48 arquivos sem licença, do Pinterest) está rastreado no git de um repositório público.
