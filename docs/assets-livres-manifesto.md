# Manifesto de assets livres

Regra do Christopher (13/12/2026): asset da internet só entra com licença
livre verificada na fonte (CC0 ou MIT), registrado aqui com fonte e licença,
e transformado para a identidade própria do jogo. Sem verificação, não usa.
Asset de terceiros sem licença livre (ex.: `assets/vfx/terceiros/`) continua
fora de publicação, como manda o AGENTS.md.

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
