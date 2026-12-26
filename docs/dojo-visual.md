# Dojo: visual e dummies

A "borda estranha" do print não era debug/overlay: era a pintura antiga do piso em `ferramentas/pintar_dojo.py` (moldura dourada, metades azul/rosa, setas e círculo do altar, linguagem de quadra esportiva), mais o tampo dourado da mureta em `arena3d/mapa_dojo.gd`.

Agora o piso usa a linguagem do mapa principal: laje de pedra clara reutilizada (`assets/arena3d/laje_pintada.png`), enso sumi-e fino, caminhos de pedra nas raias e medalhões discretos nos spawns. O tampo da mureta virou pedra clara; o dourado ficou só nos detalhes pequenos.

Dummies: `data/dojo.json` > `dummies.travar_orientacao` (padrão `true`) — o dummy não gira para o jogador, então dá para testar dano pelas costas. Desligar a opção volta ao comportamento antigo.
