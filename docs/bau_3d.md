# Baú 3D

Religado na cena real da partida (arena3d/jogo_base.gd), mesmo padrão do meteoro: preload, var, preparar(mundo), add_child, atualizar(sim, dt). Dados modulares: data/bau_3d.json. Trava: ferramentas/trava_anti_regresso.py.

Selo arcano é nó separado (arena3d/selo_arcano.gd), não faz parte do mesmo nó do baú; ficou fora, sem inventar regra nova.

Prova: docs/provas/bau-3d.svg (print inteiro gerado: 60 graus, fog, HUD, nome e barra) e GIF se gerado.
