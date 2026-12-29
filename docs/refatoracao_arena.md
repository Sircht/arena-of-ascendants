# Arena of Ascendants | Retomada da refatoração

Branch local `refactor/aoa-performance`. Base `refactor/aoa-01-placar`, com
`74575b46` (placar) e `163282f8` (fluidos) preservados. Sem merge na main.

| Etapa | Commit | Mudança e limite |
|---|---|---|
| 1 | a5c1eae7 | Indexa PNGs, carrega os objetos usados pelo mapa e resolve os demais no editor. O cache cresce ao visitar mapas e é reiniciado por load_props. |
| 2 | ecbde479 | mundo/catalogo_arenas.gd reúne caminhos, seleção e migração dos objetos. main.gd mantém a API. |
| 3 | d0fd3962 | Filtra inimigos sem closure, compara distâncias quadráticas na busca teleguiada e decide o tipo de colisão uma vez por projétil. Mantém ordem, colisão varrida e dano. |
| 4 | dc5825b1 | combate/habilidades.gd reúne mira, fila de comandos, envio ao servidor e geometria de dash. Cada herói mantém regras e dados próprios. |
| 5 | 04097037 | mundo/vfx.gd cria materiais independentes para zona e filtro e emissores de poeira para dojo e mapa base. Preserva cores, quantidades e tamanhos. |
| 6 | ae7d2d9e | HUD remove descontos expirados em ordem inversa. O cliente descarta o prefixo confirmado da fila ordenada sem alterar o protocolo. |

## Reprodução

Godot 4.7.2 Linux. Em cada checkout, importar primeiro. Para a base, copiar
os dois scripts de medição desta branch. Na regressão da base substituir
`sim.textura_prop(tipo)` por `sim.prop_tex[tipo]`.

```sh
godot --headless --editor --import
godot --headless -s ferramentas/testar_fluidos_arena.gd
godot --headless -s ferramentas/regressao_arena.gd
for i in 1 2 3; do godot --headless -s ferramentas/medir_arena.gd; done
godot --audio-driver Dummy --disable-vsync --resolution 800x500 -s ferramentas/medir_quadros.gd
```

## Medições

Medianas de três processos por versão. Cada um executou três partidas 3x3
com semente 731, 1.800 ticks e soma de 522 projéteis observados nos ticks.
A medição do mapa abrange load_props e load_arena("arena") após inicializar
o jogo. Não mede a inicialização completa nem a primeira importação.

| Métrica | 163282f8 | ae7d2d9e |
|---|---:|---:|
| Recarga de objetos e arena (ms) | 69,802 | 3,867 |
| Tick p50 (ms) | 1,230 | 1,143 |
| Tick p95 (ms) | 5,215 | 3,959 |
| Tick p99 (ms) | 7,537 | 5,924 |
| Pico estático Godot (bytes) | 229897209 | 229890609 |
| FPS 2D | 21,96 | 22,85 |
| Quadro p95 (ms) | 60,156 | 56,358 |

O p95 dos ticks variou de 3,691 a 5,224 ms na base e de 3,779 a 4,193 ms
na branch. A memória estática ficou praticamente igual. Não mede VRAM.
FPS e quadro usam uma execução por versão em Xvfb, Mesa llvmpipe, OpenGL,
30 quadros de aquecimento e 120 medidos. O driver não permitiu mudar o
VSync. Há variabilidade de CPU e os resultados não comprovam ganho em GPU.

## Regressão e pendências

- Fluidos e regressão focada passaram nas duas versões. A regressão cobre
  mapas, texturas, 24 verificações de combate, projéteis, dash, ancoragem,
  Aion, Atlas, Gravion, Nocthar, runas e 16 verificações de rede. A branch
  também passou nos casos de ACK repetido, atrasado, parcial e total.
- O executor usa DT de 0,033 s como a suíte original após tick. Com o valor
  inicial de 0,016 s o teste de cura simulava menos de um segundo em 60 passos.
- O benchmark relatou 16 objetos e um recurso em uso ao sair em ambas as versões.
  A regressão também apresenta avisos de liberação no renderizador dummy.
  A importação reportou duas capturas print-vorana corrompidas e referências
  de textura ausentes, incluindo MapleTree_Leaves.png. Investigar separadamente.
- O teste LAN de revanche chama draft_rect(), ausente na base. Atualizar o
  roteiro para a seleção atual e repetir com dois clientes.
- LAN Gravion passou nas duas pontas na base e na repetição isolada da branch.
  A primeira execução da branch, simultânea a outros testes, não observou
  lâminas, marca, onda, ergueu e seis em nenhuma ponta. A causa não foi isolada.
  Repetir em terminais distintos com XDG_DATA_HOME separado e
  `godot --headless -s ferramentas/teste_lan_gravion.gd -- --papel 0`
  e `--papel 1`. O elenco dos bots varia.
- Próxima rodada: rodar a suíte completa `ferramentas/testar.gd`, medir o
  modo 3D em GPU com vários mapas e conferir capturas lado a lado, uso de
  VRAM, efeitos e latência com perda de pacotes. A validação atual é parcial.
