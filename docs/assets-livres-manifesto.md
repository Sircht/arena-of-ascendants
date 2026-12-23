# Manifesto de assets livres

Regra do Christopher (13/12/2026): asset da internet só entra com licença
livre verificada na fonte (CC0 ou MIT), registrado aqui com fonte e licença,
e transformado para a identidade própria do jogo. Sem verificação, não usa.
Asset de terceiros sem licença livre (ex.: `assets/vfx/terceiros/`) continua
fora de publicação, como manda o CONTRIBUTING.md.

## Kenney Nature Kit 2.1 (CC0)

- Fonte: https://kenney.nl/assets/nature-kit (página oficial, "CC0 License",
  conferido em 13/12/2026)
- Pacote: `kenney_nature-kit.zip`, SHA-256
  `fa7974a0d342bfe63c38664ba9f8ec1a4aab8ea25f099bdc56870e33588c4d9d`
- Licença dentro do pacote (`License.txt`, cópia em
  `assets/arena3d/kit_livre/LICENCA-KENNEY.txt`): Creative Commons Zero
  (CC0), uso pessoal, educacional e comercial, crédito não obrigatório.
- O que foi usado (4 de 329 modelos, o resto não entrou no repo):
  `tree_default`, `tree_cone`, `rock_largeA`, `plant_bushLarge`.
- Transformação (`ferramentas/transformar_assets_livres.py`): materiais
  recoloridos para a paleta do concept Art Master (copa verde vivo, tronco
  quente, rocha de pedra marfim), nós e malhas renomeados, gerando peças
  próprias em `assets/arena3d/kit_livre/` (`arvore_solar.glb`,
  `pinheiro_solar.glb`, `rocha_solar.glb`, `arbusto_solar.glb`). Escala,
  rotação e posição são das instâncias em `data/mapa_ilha_kit.json`, junto
  das peças procedurais do kit modular. Geometria original não foi alterada.
- Crédito de cortesia: assets base de Kenney (kenney.nl), CC0.

## KayKit Adventurers 2.0 FREE (CC0)

- Fonte: pacote enviado por Christopher em 14/12/2026 (KayKit, Kay Lousberg,
  www.kaylousberg.com). Pacote `KayKit_Adventurers_2.0_FREE.zip`, SHA-256
  `abe48f4763fba0896bab486ee9e6d08ca6b5b3884b9601f235c8847ae94dc479`
- Licença dentro do pacote (cópia em
  `assets/arena3d/publico_kaykit/LICENCA-KAYKIT.txt`): Creative Commons Zero
  (CC0), uso pessoal, educacional e comercial, crédito não obrigatório.
- O que foi usado (7 de 266 arquivos): os 6 personagens `Characters/gltf/*.glb`
  e as animações `Animations/gltf/Rig_Medium/Rig_Medium_General.glb`, em
  `assets/arena3d/publico_kaykit/`. Viram o público do anel de fora da Arena
  dos Anéis (só visual, sem colisão), em `arena3d/mapa_modular.gd` → `_publico()`.
  Armas, escudos e outros props do pack não entraram.
- Build-65: os clipes `Death_A` e `Hit_A` do mesmo `anim_geral.glb` (nenhum ficheiro novo)
  são convertidos em tempo de carga para o esqueleto dos 6 heróis por
  `arena3d/kaykit_retarget.gd` (mapa de ossos por lado do mundo, rotação no mundo a partir da
  pose T, quadril na escala de cada herói). Viram os clipes lógicos `die` e `hurt`
  (`data/herois_3d.json` → `kaykit`). Teste: `ferramentas/testes/teste_kaykit_herois.gd`.
- Crédito de cortesia: personagens do público por Kay Lousberg (KayKit), CC0.

## Universal Animation Library 2 Standard (CC0) — recebido, não usado ainda

- Fonte: pacote enviado por Christopher em 14/12/2026 (Quaternius).
  `Universal Animation Library 2[Standard].zip`, SHA-256 `4008ea208a604773a2b2177d965f0f5d3195498b5bf838c3f5785d68e95f2a68`
- Licença (`License.txt` do pacote): CC0 1.0 Universal.
- Não entrou no repositório nesta build: as animações são de um esqueleto
  próprio (Mannequin) e os 6 heróis têm esqueletos e clipes próprios; usar
  exige um mapa de ossos por herói e QC de cada golpe. Fica pendente.

## Crisp Juice Particles, Free Sampler — licença de uso, NÃO livre para redistribuir

- Fonte: pacote enviado por Christopher em 14/12/2026 (`CrispJuiceParticles_Free_Sampler.zip`,
  anipixels.itch.io/crisp-juice-particles).
- Licença (`LICENSE.txt` do pacote): pode usar e modificar em jogos, sem crédito obrigatório;
  **não pode** revender, redistribuir ou dar o pack ou os seus arquivos, sozinhos ou dentro de
  outro pack/template/ferramenta.
- Por isso o pack **não entra neste repositório público**: fica só local em
  `addons/crisp_juice_fx/` (no `.gitignore`). O código procura o pack em tempo de execução; sem
  ele, o jogo usa versões próprias do fogo, acerto, fumaça e brilhos. Para a Release levar o
  pack falta decidir como entregá-lo ao build sem publicá-lo.
- Usado só o que o sampler traz: fogo (tochas de lava da Arena), acerto (pancadas fortes e
  quedas), fumaça (quedas e explosões) e brilhos (ao pegar buff). A moeda (coin_pickup) não entrou.
- Escudo, buff e cura são próprios (`arena3d/efeitos_juice.gd`), sem copiar efeitos do pack.

## Quaternius Ultimate Stylized Nature e Medieval Village MegaKit (CC0) — build-65

- Fonte: links enviados por Christopher (Quaternius). Cópias usadas: espelhos públicos
  `walterpalladino/godot-quaternius-ultimate-stylized-nature` (prefabs Godot, MIT no código do
  espelho, modelos CC0) e `J-Ponzo/gltf-medieval-village-megakit` (glTF, CC0).
- Licença: CC0 (Quaternius). Cópias das licenças em `assets/arena3d/quaternius/natureza/` e
  `assets/arena3d/quaternius/vila/`.
- O que entrou: 16 peças de natureza (árvores, rochas, arbustos, tufos, flores) e 8 props da vila
  (caixote, carroça, cercas, trepadeiras, borda de pedra), texturas reduzidas para 512/256 px.
  Distribuídas pelo mapa em `arena3d/mapa_modular.gd` → `_natureza_quaternius()` (233 peças,
  sem colisão, sem sombra). Desligar: `--sem-quaternius`.

## Synty POLYGON Particle FX e POLYGON Pride Weapons — licença de uso, NÃO redistribuir a fonte

- Fonte: pacotes comprados por Christopher (uploads de 14/12/2026). Ficam só na máquina de build
  em `res://Assets/` (no `.gitignore`); o repositório é público e não leva nenhum ficheiro deles.
- Uso no jogo: `arena3d/synty_fx.gd` (flecha 3D da Lyra no básico e no Q, poeira do dash, folhas
  e moscas de ambiente). Sem a pasta, o jogo usa o desenho de antes. Só a build completa
  (`docs/BUILD_COMPLETA.md`) leva os modelos, compilados dentro do `.pck`.
