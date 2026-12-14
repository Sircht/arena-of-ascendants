# Build completa (com os packs licenciados)

O repositório é público. Os packs comprados ou com licença que proíbe redistribuir a fonte
não entram no Git:

| Pack | Pasta local (no `.gitignore`) | Usado em |
|---|---|---|
| Synty POLYGON Particle FX | `Assets/Particle_FX/` | `arena3d/synty_fx.gd` (poeira do dash, folhas, moscas) |
| Synty POLYGON Pride Weapons | `Assets/Synty/PolygonPrideWeapons/` | `arena3d/synty_fx.gd` (flecha 3D da Lyra) |
| Crisp Juice Particles (sampler) | `addons/crisp_juice_fx/` | `arena3d/efeitos_juice.gd` (fogo, acerto, fumaça, brilhos) |

Sem essas pastas o jogo abre igual e usa o desenho de antes (a Release automática do GitHub
é essa versão). Com elas, as licenças deixam distribuir o jogo compilado, não a fonte.

## Como gerar

1. Copiar as pastas acima para a raiz do projeto (dos zips originais do Christopher).
2. `godot --headless --path . --import` (refaz o cache de classes do Crisp).
3. Conferir: `godot --headless --path . -s res://ferramentas/testar.gd` → `TUDO OK`, e
   `xvfb-run godot --path . -s res://ferramentas/print_pacotes.gd -- /tmp/pp` → `SYNTY`
   com `disponivel true` e `CRISP` com `carregado true`.
4. Exportar: `godot --headless --path . --export-release "Windows Desktop" "build/windows/Arena of Ascendants.exe"`.
5. Compactar com o launcher (igual ao workflow) e anexar à Release como
   `ArenaOfAscendants-windows-completo.zip`.

O launcher (`launcher/`) baixa sempre o `ArenaOfAscendants-windows.zip` da Release mais nova.
