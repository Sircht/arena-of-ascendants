# Arca de cartas 3D

Desenhada na cena real da partida (`arena3d/jogo_base.gd`): preload, var, `preparar(_mundo)`, `add_child` e
`atualizar(sim, dt)` todo quadro. Aparência em `data/bau_3d.json`, conteúdo em `data/bau_loot.json`, regra em
`nucleo/cartas.gd` e `nucleo/bau_loot.gd`. Passo a passo em `arena3d/COMO-TROCAR-BAU.md`.

Travas: `ferramentas/testes/teste_bau_3d.gd`, `teste_bau_loot.gd` e `ferramentas/trava_anti_regresso.py`.

Selo arcano é nó separado (`arena3d/selo_arcano.gd`), não faz parte do mesmo nó do baú. Ele é ligado na mesma
cena e desenha o chão do E e do R do Aion.
