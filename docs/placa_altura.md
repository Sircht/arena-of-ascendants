# Placa na altura de cada personagem

A altura da barra é medida sozinha no modelo por `arena3d/topo_heroi.gd` (topo da cabeça com o herói parado), então vale para qualquer tamanho, forma ou skin. A folga é em pixels: `barra_vida.respiro_px` em `data/nome_jogador.json`. Ajuste fino por herói: `altura_placa.ajuste_px`. `alturas_m` ficou só como reserva para modelo sem osso de cabeça. Desenho da barra e da faixa da passiva: `interface/barra_vida.gd`. Testes: `teste_barra_vida.gd` e `teste_altura_placa.gd`.
