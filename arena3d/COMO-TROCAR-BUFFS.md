# Buffs 3D do mapa, como trocar

Só o buff voando e luminoso, sem pedestal: chama vermelha para dano (Fúria),
asas ciano para velocidade (Vento), cruz verde para regeneração. Flutua, gira
devagar, tem halo, faíscas subindo, sombra e reflexo no chão e anel de luz no
raio real de coleta. Coletar explode em partículas e o símbolo voa até o peito
de quem pegou. Apagado, vira gema fantasma neutra enchendo de baixo para cima
com arco de progresso no anel, porque o próximo tipo é sorteado no spawn e o
fantasma não promete cor.

## Onde mexer

- Números e cores da aparência: `data/buffs_3d.json`. O bloco `geral` vale
  para todos; qualquer chave repetida dentro de um tipo vale só para ele.
  Altura de flutuação, giro, tamanho, espessura, chanfro, brilho, halo,
  faíscas, anel, sombra, fantasma e coleta.
- Regra, tempos, bônus e raio de coleta: `data/balance.json`, bloco `buffs`.
  Nada disso mora aqui; o anel usa o `raio_coleta` real do balance.
- Desenho e animação: `arena3d/buffs_3d.gd`. Contornos dos símbolos no topo
  do arquivo (`CHAMA`, `ASA`, `CRUZ` e miolos), extrudados com chanfro em
  código, sem textura e sem asset de terceiros. Shaders no fim do arquivo.
- Ligação com a partida: `arena3d/jogo_base.gd` cria o nó `Buffs3D` e chama
  `atualizar(sim, dt)` a cada quadro. Na partida 3D o desenho 2D antigo de
  `mundo/buffs_visual.gd` desliga (flag `sim.buffs_3d` em `main.gd`), sobrando
  só o ícone pequeno acima do herói; no 2D ele continua inteiro.
- Luz pontual: vem desligada em `data/buffs_3d.json` (`luz_ligada`), porque
  no renderizador Compatibility ela acende o piso em quadrados. O reflexo no
  chão do shader do anel faz o papel dela. Ligar é trocar para `true`.

## Trocar um símbolo

Edite o contorno no topo de `arena3d/buffs_3d.gd` (unidades de desenho, y
para baixo, 50 unidades = 1 m antes do `tamanho` do JSON) ou ajuste as peças
em `_pecas_do_tipo`. A chama vai em cruz, duas placas a 90 graus, para ler de
qualquer lado enquanto gira; as asas são espelhadas e inclinadas em V.

## Conferir

- Teste: `ferramentas/testes/teste_buffs_3d.gd`, dentro da suíte
  `ferramentas/testar.gd` (TUDO OK).
- Prints e quadros do GIF: `ferramentas/print_buffs_3d.gd`. A coleta do GIF
  passa pela regra real (`step_buffs`); o resto é encenado na cena do jogo
  com a simulação pausada, para a foto não depender de bot.
