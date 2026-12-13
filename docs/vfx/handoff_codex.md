# Handoff: executar o pacote de VFX no Unreal (Codex ou o dono)

> **RECEITA NÃO EXECUTADA.** Escrito sem Unreal Engine: não há UE neste ambiente nem no PC do dono hoje (sem UnrealEditor, sem .uproject), sem Blender, sem Google Drive, sem ChatGPT. O Codex do PC é o app desktop da Microsoft Store (sem CLI) e **não** consegue operar o Unreal sozinho: quem executa é o dono, com o Codex ajudando a ler/ajustar os scripts. O PC (RTX 3060 Ti) roda UE 5.x se o UE for instalado.

## Regras

- **Não** dar `git push`, merge nem abrir PR sem o dono pedir. Trabalhe na branch local `vfx-skills-local`.
- **Não** usar nenhum asset sem licença clara (Marketplace/Fab só com licença que permita jogo comercial e registro no manifesto). Arte de `assets/vfx/terceiros/` não pode ser publicada nem distribuída.
- **BAPBAP é só referência de legibilidade.** Não copiar forma, paleta, efeito nem composição de nenhum jogo.
- Não mudar números de jogo: eles vêm de `data/balance.json` → `assets/vfx/skills/vfx_skills.json`. Se um número mudar, rode `python3 ferramentas/vfx_skills/gerar_receitas.py` de novo.
- O projeto Unreal fica **fora do repositório** (não versionar binários do UE no Git do jogo).

## 1. Instalar

1. Epic Games Launcher → Unreal Engine **5.4 ou mais novo** (5.4/5.5/5.6).
2. Criar projeto em branco (Games → Blank, Blueprint, sem Starter Content) chamado **ArenaVFX** em `C:\Users\chris\OneDrive\Documentos\ArenaVFX_UE`. Dica: OneDrive sincroniza a pasta `DerivedDataCache`/`Intermediate` e deixa tudo lento: pause a sincronização ou exclua essas pastas do OneDrive.
3. Edit → Plugins: ligar **Niagara** (vem ligado), **Python Editor Script Plugin**, **Editor Scripting Utilities** e **glTF Importer**. Reiniciar o editor.
4. Edit → Project Settings → Python: marcar *Developer Mode* (gera stubs para autocompletar) — opcional.

## 2. Importar

1. Os 30 sheets PNG ainda precisam existir em `assets/vfx/skills/<heroi>/<id>_sheet.png` (gerados pelo pacote procedural ou pelos prompts de `prompts_chatgpt.md`). O script pula os que faltarem e avisa.
2. Meshes glTF do pacote (`vfx_anel`, `vfx_quad_chao`, `vfx_cone_telegraph`, `vfx_faixa`, `vfx_estilhaco`, `vfx_coluna`): Content Browser → Import → `/Game/VFX/Meshes/`, nomes `SM_vfx_*`, Import Uniform Scale tal que 1 unidade glTF = 1 m (glTF é em metros → UE converte para 100 cm automaticamente). Conferir: `SM_vfx_quad_chao` deve medir 100×100 cm.
3. Rodar o script: Tools → Execute Python Script… → `<repo>\ferramentas\vfx_skills\ue_criar_materiais.py` (ou no Output Log, modo Python: `exec(open(r'<repo>\ferramentas\vfx_skills\ue_criar_materiais.py', encoding='utf-8').read())`; nesse modo defina antes a variável de ambiente `ARENA_VFX_SKILLS_DIR` com a pasta `<repo>\ferramentas\vfx_skills`, porque `exec` não define `__file__`). Ele cria `/Game/VFX/Texturas/T_<id>_sheet`, `/Game/VFX/Materiais/M_VFX_*` e `/Game/VFX/Materiais/Instancias/MI_<id>` (+ `MI_<id>_Chao`). Ler o Output Log: cada nó que não pôde ser criado aparece como `[VFX] AVISO`.
4. Abrir cada M_VFX_* e conferir contra `docs/vfx/materiais_ue.md`; corrigir à mão o que o log apontar e clicar Apply.

## 3. Montar os Niagara Systems (manual)

A API Python do Niagara **não cria emissores nem adiciona/configura módulos de forma confiável** (não há função estável para inserir módulos no stack). Por isso esta parte é manual ou por template:

1. Criar 6 emissores-modelo à mão em `/Game/VFX/Niagara/Modelos/`: `NE_Burst_Sprite`, `NE_Rate_Sprite`, `NE_Ribbon`, `NE_Mesh_Anel`, `NE_Flipbook_SubUV` (com o Scratch Pad de intro+loop), `NE_Telegraph_Chao` (Mesh + Dynamic Parameter Progresso = Normalized Age).
2. Para cada skill: New Niagara System → *Empty* → `NS_<id>` em `/Game/VFX/Niagara/`; adicionar os emissores a partir dos modelos e preencher os números de `docs/vfx/receitas_niagara.md` (contagens, vidas, tamanhos em cm, curvas, Sub Image Size, User params).
3. Effect Types: criar `EFT_Arena_Basico`, `EFT_Arena_Skill`, `EFT_Arena_Ult` com Low/Medium/High (Spawn Count Scale 0,35/0,65/1,0) e atribuir em cada NS.
4. Conferir o pico: Niagara Debugger (ou `fx.Niagara.Debug.Hud 1`) mostrando partículas vivas ≤ `orcamento_particulas` de cada skill.

## 4. Renderizar flipbooks de volta para o Godot

1. Cena de captura: fundo preto **com alpha** (Niagara Baker captura alpha), sem pós-processo (Exposure fixa 1, Bloom off, Tone Mapper neutro), câmera **ortográfica Pitch −50°**, Ortho Width = tamanho do quadro em cm (ex.: quadro 128 px de jogo → 128/24 m = 533 cm).
2. No `NS_<id>`: adicionar **Baker** (aba Baker): Output = Texture (Scene Color + alpha, *Render Target*), Frames Per Dimension = **colunas × linhas do JSON**, Frame Size = **quadro_w × quadro_h do JSON**, Duração = quadros/fps, Start = 0 (ou User.Atraso_s se o flipbook é só do impacto).
3. Exportar o resultado como PNG para `assets/vfx/skills/<heroi>/<id>_sheet.png` (alpha reto, sem premultiplicar). Se o PNG sair premultiplicado, despremultiplicar (RGB / A) antes de salvar.
4. Reduzir para pixel art: capturar em 2× ou 4× e reduzir com **nearest**; quantizar para a paleta do JSON (3 cores + variações).
5. No Godot o importador deve ficar com filtro Nearest e sem mipmaps (já é o padrão do pacote); `.tres` de SpriteFrames já apontam para o caminho do JSON.

## 5. Critérios de aceite

- 30/30 `NS_<id>` montados, abrindo sem erro de compilação, com os User params da receita.
- Pico de partículas de cada NS ≤ `orcamento_particulas` (print do Debug HUD).
- Telegraph com borda clara + preenchimento fraco, mesmo tamanho do raio/arco do balance (medir com régua no viewport: 1 m = 100 cm = 24 px).
- Impacto exatamente em `User.Atraso_s`; loop durando `User.Duracao_s`.
- 30 sheets PNG exportados na grade e no tamanho exatos do JSON, fundo transparente, alpha reto.
- Manifesto de licença atualizado (origem: "Unreal Niagara, projeto ArenaVFX do dono", data, autor).
- `ferramentas/testar.bat` no Godot termina com **TUDO OK** depois de trocar os PNG.

## 6. Arquivos de saída

No projeto Unreal (fora do Git): `/Game/VFX/Texturas/T_<id>_sheet` ×30, `/Game/VFX/Materiais/M_VFX_Aditivo`, `M_VFX_Translucido_Blend`, `M_VFX_Telegraph_Chao`, `M_VFX_Distorcao` (opcional), `/Game/VFX/Materiais/Instancias/MI_<id>` ×30 (+ `MI_<id>_Chao`), `/Game/VFX/Niagara/NS_<id>` ×30, `EFT_Arena_*` ×3, `/Game/VFX/Meshes/SM_vfx_*` ×6.

No repositório (único retorno para o jogo): os PNG abaixo.

| Skill | NS | MI | PNG de volta para o Godot | Grade | Quadro |
|---|---|---|---|---|---|
| war_b Combo | `NS_war_b` | `MI_war_b` | `assets/vfx/skills/war/war_b_sheet.png` | 4×2 | 128×128 px |
| war_q Golpe Sísmico | `NS_war_q` | `MI_war_q` | `assets/vfx/skills/war/war_q_sheet.png` | 4×2 | 192×128 px |
| war_e Guarda de Ferro | `NS_war_e` | `MI_war_e` | `assets/vfx/skills/war/war_e_sheet.png` | 4×2 | 128×128 px |
| war_r Quebra-Terra | `NS_war_r` | `MI_war_r` | `assets/vfx/skills/war/war_r_sheet.png` | 4×2 | 192×160 px |
| war_s Investida | `NS_war_s` | `MI_war_s` | `assets/vfx/skills/war/war_s_sheet.png` | 4×2 | 192×96 px |
| arc_b Tiro | `NS_arc_b` | `MI_arc_b` | `assets/vfx/skills/arc/arc_b_sheet.png` | 4×1 | 128×48 px |
| arc_q Flecha Perfurante | `NS_arc_q` | `MI_arc_q` | `assets/vfx/skills/arc/arc_q_sheet.png` | 4×1 | 160×48 px |
| arc_e Armadilha | `NS_arc_e` | `MI_arc_e` | `assets/vfx/skills/arc/arc_e_sheet.png` | 4×2 | 128×128 px |
| arc_r Chuva de Flechas | `NS_arc_r` | `MI_arc_r` | `assets/vfx/skills/arc/arc_r_sheet.png` | 4×2 | 192×192 px |
| arc_s Rolamento | `NS_arc_s` | `MI_arc_s` | `assets/vfx/skills/arc/arc_s_sheet.png` | 4×2 | 192×96 px |
| mag_b Estilhaço | `NS_mag_b` | `MI_mag_b` | `assets/vfx/skills/mag/mag_b_sheet.png` | 4×2 | 96×96 px |
| mag_q Lança de Gelo | `NS_mag_q` | `MI_mag_q` | `assets/vfx/skills/mag/mag_q_sheet.png` | 4×2 | 160×64 px |
| mag_e Muralha de Gelo | `NS_mag_e` | `MI_mag_e` | `assets/vfx/skills/mag/mag_e_sheet.png` | 4×2 | 128×192 px |
| mag_r Zero Absoluto | `NS_mag_r` | `MI_mag_r` | `assets/vfx/skills/mag/mag_r_sheet.png` | 4×2 | 192×192 px |
| mag_s Blink | `NS_mag_s` | `MI_mag_s` | `assets/vfx/skills/mag/mag_s_sheet.png` | 4×2 | 128×160 px |
| dk_b Orbes | `NS_dk_b` | `MI_dk_b` | `assets/vfx/skills/dk/dk_b_sheet.png` | 4×2 | 96×96 px |
| dk_q Corrente de Almas | `NS_dk_q` | `MI_dk_q` | `assets/vfx/skills/dk/dk_q_sheet.png` | 4×2 | 192×96 px |
| dk_e Passo Sombrio | `NS_dk_e` | `MI_dk_e` | `assets/vfx/skills/dk/dk_e_sheet.png` | 4×2 | 128×128 px |
| dk_r Eclipse | `NS_dk_r` | `MI_dk_r` | `assets/vfx/skills/dk/dk_r_sheet.png` | 4×2 | 192×192 px |
| dk_s Névoa | `NS_dk_s` | `MI_dk_s` | `assets/vfx/skills/dk/dk_s_sheet.png` | 4×2 | 192×96 px |
| brom_b Martelada | `NS_brom_b` | `MI_brom_b` | `assets/vfx/skills/brom/brom_b_sheet.png` | 4×2 | 160×128 px |
| brom_q Terremoto | `NS_brom_q` | `MI_brom_q` | `assets/vfx/skills/brom/brom_q_sheet.png` | 4×2 | 192×160 px |
| brom_e Rugido | `NS_brom_e` | `MI_brom_e` | `assets/vfx/skills/brom/brom_e_sheet.png` | 4×2 | 160×160 px |
| brom_r Colosso de Fúria | `NS_brom_r` | `MI_brom_r` | `assets/vfx/skills/brom/brom_r_sheet.png` | 4×2 | 160×224 px |
| brom_s Avalanche | `NS_brom_s` | `MI_brom_s` | `assets/vfx/skills/brom/brom_s_sheet.png` | 4×2 | 192×96 px |
| ves_b Corte Duplo | `NS_ves_b` | `MI_ves_b` | `assets/vfx/skills/ves/ves_b_sheet.png` | 4×2 | 128×128 px |
| ves_q Corte em X | `NS_ves_q` | `MI_ves_q` | `assets/vfx/skills/ves/ves_q_sheet.png` | 4×2 | 128×128 px |
| ves_e Marca da Morte | `NS_ves_e` | `MI_ves_e` | `assets/vfx/skills/ves/ves_e_sheet.png` | 4×2 | 96×96 px |
| ves_r Dança das Lâminas | `NS_ves_r` | `MI_ves_r` | `assets/vfx/skills/ves/ves_r_sheet.png` | 4×2 | 160×160 px |
| ves_s Passo Sombrio | `NS_ves_s` | `MI_ves_s` | `assets/vfx/skills/ves/ves_s_sheet.png` | 4×2 | 128×160 px |

