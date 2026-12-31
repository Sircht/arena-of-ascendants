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

## Regressão e pendências da primeira rodada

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

## Segunda rodada a partir de 533ab153

| Commit | Alteração |
|---|---|
| c20fb8c2 | Atualiza o roteiro LAN para a configuração de sala atual e duas partidas 3D consecutivas. |
| 26f742d7 | Compacta a fila de efeitos 3D em ordem, reaproveitando a lista. Evita varrer efeitos contínuos quando não há nenhum. |
| 1ce7bfd7 | Libera a textura da transição ao terminar o fade. Evita ler a tela no servidor sem renderização. |
| d45cd44e | Inicia o combate depois do versus nos testes de Caos. Testa os pontos aliados e rivais pelo comportamento do placar. |

### Medições de CPU e memória

Para reproduzir, usar Godot 4.7.2 após a importação. Copiar os dois scripts
novos de medição e teste para o checkout anterior ao comparar.

```sh
godot --headless -s ferramentas/medir_fila_vfx.gd
godot --headless -s ferramentas/testar_transicao.gd
godot --audio-driver Dummy --resolution 960x600 -s ferramentas/testar_transicao.gd
```

Cinco pares alternados na mesma CPU lógica, mediana de 11 lotes por processo.
O teste da fila substitui apenas o desenho por uma função vazia e verifica
ordem, expiração, tempo residual e devolução à reserva. Com a suíte rodando
em paralelo, houve variação considerável. Usar estes números como referência
para repetir a medição em máquina dedicada.

| Mediana por 1.000 atualizações | 533ab153 | d45cd44e |
|---|---:|---:|
| Sem efeitos | 6,744 ms | 3,665 ms |
| 64 efeitos | 128,282 ms | 120,450 ms |

A captura da transição em 960×600 contém 2.304.000 bytes de imagem. A textura
permanecia vinculada ao controle depois do fade. Agora o teste verifica
opacidade de 50% no meio do efeito e referência nula ao final. Não se inferiu
economia de memória total do processo a partir do tamanho da imagem.

### Cena 3D

```sh
godot --audio-driver Dummy --resolution 480x270 -s ferramentas/medir_partida.gd -- /tmp/medicoes rodada
```

Uma execução completa de cada versão com Xvfb e Mesa llvmpipe. O projeto
produziu capturas em 960×600. O script usa escala 3D de 0,25 e oculta o mapa
na medição de habilidades. Uma tentativa anterior com limite de 360 s
parou em 17 habilidades e ficou fora da comparação.

| Medida | 533ab153 | d45cd44e |
|---|---:|---:|
| Tempo até jogar | 69,477 s | 71,112 s |
| Etapas de carregamento | 51,607 s | 51,208 s |
| Quadro médio na primeira ativação | 1.103,7 ms | 1.018,9 ms |
| Quadro médio na segunda ativação | 1.143,0 ms | 1.002,1 ms |
| Memória estática ao término | 143 MiB | 143 MiB |

As duas versões executaram 20 habilidades duas vezes. A janela inicial teve
somente dois quadros por versão, insuficientes para comparar FPS. A inspeção
das capturas mostrou mapa, personagem, minimapa e HUD nas duas versões, com
pequena diferença de câmera. Repetir em GPU real com cache controlado para
avaliar FPS, estabilidade e consumo de VRAM. Não houve alteração de qualidade
gráfica no jogo nem nos arquivos de balanceamento.

### Rede e regressão

Rodar os comandos em dois terminais, primeiro como anfitrião. Para Ascensão,
acrescentar `--modo ascensao` ao final dos dois comandos.

```sh
XDG_DATA_HOME=/tmp/lanA godot --headless -s ferramentas/teste_lan_duas_instancias.gd -- --papel anfitriao
XDG_DATA_HOME=/tmp/lanB godot --headless -s ferramentas/teste_lan_duas_instancias.gd -- --papel amigo
```

- Anfitrião e convidado passaram em Caos (240 e 278 atualizações recebidas)
  e Ascensão (255 e 197). O roteiro encerra cada partida após 12 segundos,
  confere o retorno e inicia a revanche na mesma sala. O teste anterior usava
  a antiga cena 2D para zona e cartas. A cobertura dessas regras na simulação
  local ainda precisa ser complementada por uma partida LAN até o fim natural.
- Durante a revanche de Ascensão houve um erro de RPC para JogoBase/Sim/Net
  antes de o nó existir. A partida prosseguiu. Reproduzir com latência e
  investigar a ordem de criação do nó e envio de pacotes antes de alterar o
  protocolo. Também persistem avisos de materiais no renderizador dummy e
  recursos ainda em uso no encerramento.
- Para rodar toda a suíte, usar `godot --headless -s ferramentas/testar.gd`.
  Reiniciar o processo depois de alterar testes, pois a etapa inicial carrega
  os scripts em cache. As duas falhas originais do placar procuravam texto
  em main.gd após a extração para nucleo/placar_partida.gd. O teste atual
  verifica saldo, fila compacta, ausência de banner e ocultação do ponto rival.
- Execução final em d45cd44e com saída 0 e TUDO OK. Foram 240 confrontos
  1x1, quatro partidas 3x3, Caos solo e em duplas e cinco cenários com
  três a cinco rodadas cada, sem lutadores fora do chão. Os 60 bots
  chegaram ao destino. Após o resultado, o Godot apontou 115 recursos
  em uso na saída da suíte. Investigar com --verbose e separar os objetos
  criados pelos testes dos que persistem em partidas normais.

## Terceira rodada a partir de de3eaa7a

| Commit | Mudança |
|---|---|
| 4e55eda5 | Desvincula referências entre lutadores quando o elenco é descartado ou a simulação é liberada. Conserva estatísticas e recarga de poção. |
| 485c6c55 | Cria JogoBase/Sim/Net antes do primeiro quadro do carregamento LAN. Guarda a ordem de início até o mapa estar pronto. Mantém assinaturas RPC e protocolo. |
| bdd82bdc | Mantém o esqueleto de origem em PackedScene sem malhas, cria um nó temporário apenas na conversão e o libera após o uso. Atualiza o validador do Valeron para o osso espada, a posição inicial do clipe e a configuração da investida. |
| 88878665 | Libera os três clientes simulados e os modelos de teste e reutiliza a textura do minimapa sem criar outra instância de mapa. |

### Memória e comportamento

Godot 4.7.2, Linux, sem janela. Testar após a importação dos recursos.

```sh
godot --headless --verbose -s ferramentas/medir_arena.gd
godot --headless -s ferramentas/testar_ciclo_lutadores.gd
godot --headless --verbose -s ferramentas/testar_cache_animacoes.gd
godot --headless -s ferramentas/validar_imperial.gd
godot --headless --verbose -s ferramentas/testar.gd
```

No benchmark com a semente 731, antes e depois de 4e55eda5, foram 1.800
ticks e soma de 522 projéteis nos ticks. As 16 instâncias e o recurso
lutador.gd reportados ao encerrar deixaram de aparecer. O pico estático
passou de 229.900.337 para 229.957.944 bytes. A mudança trata retenção
entre rodadas e não indica redução do pico. O teste com referências fracas
encontrou 0 de 42 lutadores vivos após liberar o jogo e confirmou a
continuidade de abates, dano por habilidade e recarga.

No teste isolado de seis heróis, os 12 clipes de morte e reação a dano
produziram os mesmos hashes de tempos, valores e caminhos de trilhas nas
duas versões. O relatório anterior tinha 15 instâncias e oito recursos
retidos. O atual não apresentou esses avisos. No segundo uso, as animações
convertidas foram reutilizadas. O teste de modelos, o do cliente Supabase
sem rede e o do minimapa criavam respectivamente 55, 3 e 1 nós órfãos.
A repetição isolada após 88878665 registrou zero nos três casos.

### Rede

Repetir os dois comandos LAN da rodada anterior. O teste agora exige que
Sim/Net exista com o papel correto já no primeiro quadro. Em Caos o cliente
recebeu 240 e 239 atualizações. Em Ascensão recebeu 241 e 228, e na
repetição com o novo cache recebeu 124 e 230. Todos os processos reportaram
zero falhas. A falha de caminho RPC não reapareceu nos logs. A última
execução de Ascensão não reportou recursos em uso ao sair. Persistem erros
de material nulo em material_get_instance_shader_parameters no renderizador
dummy. Ainda é preciso validar atraso assimétrico, perda de pacotes e uma
partida até o final natural em duas máquinas.

### Resultado final e retomada

A suíte completa em 88878665 terminou com TUDO OK e código 0, incluindo
240 confrontos 1x1, quatro partidas 3x3 e a travessia de 60 bots. Após os
testes, o Godot ainda registrou 182 instâncias (180 RefCounted, um GDScript
e uma classe nativa) e um recurso, nucleo/lutador.gd. A referência da rodada
anterior registrava 1.013 instâncias e 115 recursos. São medições ao encerrar
a suíte, que também cria objetos temporários. Não representam memória do
jogo em execução. Os números podem variar com as partidas aleatórias.

Próxima investigação: rastrear com WeakRef os lutadores criados pelos testes
que substituem sim.P diretamente e restauram um elenco salvo. Conferir os
ciclos antes de implantar limpeza adicional, preservando o elenco que será
restaurado. O benchmark 3x3 e a última execução LAN de Ascensão não
reproduziram a retenção restante da suíte.

## Quarta rodada — 30/12/2026

Retomada a partir do commit remoto `163282f8e1d2e6f3e2c05f15c37f1b15ddb5b2b1` da branch `refactor/aoa-01-placar`, com os 17 patches fornecidos reaplicados sem conflito na branch local `refactor/aoa-performance`. O HEAD reconstruído da terceira rodada é `1886741` (árvore `7e7baa5788713211cb2ee06f13407c1e73338597`); os SHAs dos patches reaplicados mudaram pelo novo committer, não pelo conteúdo. A main remota observada era `06eef6587dcc05f158f371fe91bae65cd4f399db` e não foi alterada nem usada como base. Nenhum push, PR, merge ou release.

| Commit | Alteração |
|---|---|
| `d443977` | Limpa metadados transitórios de habilidades na desvinculação definitiva do lutador. Amplia o teste de ciclos para referências diretas, arrays e dicionários. |
| `e31889c` | Desvincula elencos descartados de Anthares e da travessia de 60 bots, sem tocar o elenco salvo que será restaurado. |

### Memória: achados confirmados

O `Fighter` é RefCounted. A terceira rodada limpava campos explícitos (`ai_tg`, `dmg_by`, `duelo_com` etc.), mas skills guardam referências fortes em metadados — por exemplo `aion_alvo`, `aion_q_dash_acertou`, `an_preso`. Remover esses metadados ao descartar o elenco inteiro rompe ciclos adicionais. Não há alteração de campos de snapshot, balanceamento, assets, regras de dano, renderização ou habilidades em uso.

- Antes da correção, o teste `testar_ciclo_lutadores.gd` ampliado (20 trocas de rodada + destruição da simulação) reteve **42/42** lutadores e saiu 1. Depois, **0/42**, saiu 0, preservando estatísticas, dano por habilidade e recarga da poção.
- Um rastreamento temporário com WeakRef e etiqueta por teste (suíte sem os 240 duelos, com partida curta inicial e todos os testes específicos) encontrou, após liberar a simulação, 143 referências a lutadores ainda vivas: 82 de Anthares, 30 da travessia de 60 bots e 31 em outros testes. Essa tabela de referências vivas naquele instante não é a mesma métrica que os avisos de vazamento do Godot na saída definitiva.
- Após a correção dos dois maiores casos, testes isolados com um marcador e referências mútuas no elenco salvo verificaram: Anthares **0/155** vivos após liberar o jogo, travessia **0/120**; em ambos, o elenco original foi restaurado com as mesmas identidades, metadado e alvos, e as listas de falhas estavam vazias. Não foi refeito o rastreamento completo por origem após essas duas mudanças.

### Regressão executada

Ambiente Linux, Godot **4.8 stable** (`6b1d9928d`); diferente do 4.7.2 usado nas medições históricas. Importação `godot --headless --editor --import` saiu 0, com erros já documentados (dois PNGs print-vorana corrompidos e referências de textura ausentes, inclusive MapleTree_Leaves.png). Alterações automáticas de `.import`, `.uid` e um PNG da Mori ficaram fora dos commits.

```sh
godot --headless -s ferramentas/testar_ciclo_lutadores.gd
godot --headless -s ferramentas/regressao_arena.gd
godot --headless -s ferramentas/testar_fluidos_arena.gd
godot --headless --verbose -s ferramentas/testar.gd
```

Todos saíram 0. Regressão focada: 24 verificações de combate, 16 de rede, projéteis, dash, ancoragem, fluxo do mapa, Aion, Atlas, Gravion, Nocthar e runas, sem falhas. Fluidos: OK. Suíte completa: **TUDO OK**, 240 duelos 1x1, quatro 3x3, Caos solo/duplas. Os 60 bots atravessaram (média 16,1 s; último 21,9 s; maior parada 0,2 s; 116 setores); a luta de 60 bots fechou aos 88,3 s, 1 jogador de pé, 9 regiões usadas, maior parada em combate 1,4 s. O Godot 4.8 ainda relatou 6 instâncias RefCounted ao encerrar a suíte (e StringNames não recuperados); não interpretar como comparação direta com as 182 instâncias relatadas em 4.7.2. Nenhum teste LAN independente foi refeito e não há medição nova em GPU real.

### Benchmark de CPU (mesmo ambiente e cenário)

Cinco pares em processos separados, afinidade na mesma CPU lógica (`taskset -c 2`), ordem alternada antes/depois. Script `ferramentas/medir_arena.gd` intacto: semente 731, 1.800 ticks e 522 projéteis somados nos ticks em **todas** as execuções. Medianas:

| Métrica | Antes | Depois |
|---|---:|---:|
| Recarga de props e arena | 3,084 ms | 3,185 ms |
| Tick p50 | 0,675 ms | 0,668 ms |
| Tick p95 | 1,757 ms | 1,759 ms |
| Tick p99 | 2,469 ms | 2,489 ms |
| Pico de memória estática Godot | 245.868.464 bytes | 245.873.664 bytes |

O p95 oscilou entre 1,701 e 1,827 ms antes e entre 1,741 e 1,937 ms depois. Uma primeira série sem afinidade (três pares) apresentou p95 de 1,796 vs 1,922 ms; ao controlar a CPU e alternar a ordem a diferença de medianas ficou em 0,002 ms. Os números não comprovam ganho de FPS nem de pico de memória; indicam custo de simulação semelhante, com a correção de retenção validada independentemente pelo teste WeakRef. O teste mede CPU headless, não VRAM nem o carregamento integral do jogo. Não comparar com o relatório 4.7.2 como se fossem o mesmo ambiente.

### Próxima prioridade — troca de heróis no Dojo

Falha adicional isolada: `main.gd::swap_hero` e `nucleo/dojo.gd::trazer` removem um lutador da lista sem desvincular o descartado. Em um estudo temporário, criei referências recíprocas em `dmg_by` entre o jogador e o herói simulado, troquei ambos 20 vezes alternando classes e liberei a simulação. Permaneceram **40/40** lutadores. Não corrigido nesta rodada: é necessário tratar referências de lutadores substituídos sem limpar dados de outros lutadores ainda em combate ou modificar o comportamento de armadilhas/efeitos com dono antigo.

Reprodução conceitual do teste, dentro da simulação headless iniciada com `mode = "treino"`, `start_training()` e `set_process(false)`:

```gdscript
var refs := []
for i in range(20):
    var a = g.P[0]
    var b = g.DOJO.boneco_simulado(g)
    a.dmg_by[b] = g.gtime
    b.dmg_by[a] = g.gtime
    refs.append(weakref(a))
    refs.append(weakref(b))
    g.swap_hero("aion" if i % 2 == 0 else "war")
    g.DOJO.trazer(g, "ves" if i % 2 == 0 else "brom", "", false)
g.free()
print(refs.filter(func(r): return r.get_ref() != null).size())
```

Prioridades seguintes: (1) ciclo de vida individual no Dojo, incluindo troca de simulador e remoção de dummies; (2) mapear as seis retenções residuais da suíte e outros testes com elencos temporários; (3) perfil de CPU e GPU em hardware real, incluindo FPS, p95 de quadro, draw calls e VRAM em 3x3 e Caos, antes de mexer em qualidade visual; (4) validar LAN até fim natural com perda de pacotes/latência assimétrica e corrigir erros de importação em frente isolada.

## Porte para a main — 30/12/2026

A série acima foi reaplicada sobre `origin/main` em `ed19a81d`. Os commits de placar e fluidos entraram primeiro, depois os 20 patches. A extração de `queue_press` e `press_skill` preservou as regras atuais do Sirius, inclusive Lança, Raijin e `lanca_segura`. O porte também removeu duas linhas duplicadas no fim de `draw_combo`, que impediam o `main.gd` de carregar.

Godot 4.7.2 no Windows, depois da importação: ciclo de lutadores 0/42, fluidos OK e regressão focada sem falhas. A suíte completa saiu 1 com os mesmos 5 problemas da `origin/main` neste PC (três textos do hub sem inglês e quatro falhas do teste de códigos). Não houve medição nova de FPS ou GPU. A troca de herói no Dojo continua pendente.

A verificação dos popups de pontos pelo comportamento entrou junto com a extração do placar, para que essa etapa passe sozinha. Desde `ed19a81d`, a volta da partida 3D exige conta online confirmada, e o teste LAN entra sem login. O roteiro agora desliga o online apenas na memória de cada cliente que cria. Em Caos, as duas pontas passaram na partida e na revanche, com 322 e 348 atualizações recebidas.

## Quinta rodada — ciclo de vida individual no Dojo

`swap_hero`, `DOJO.trazer` e `remove_dummies` tiravam lutadores de `P` sem passar por `desvincular_elenco()`. Agora esses lutadores entram em `fora_do_elenco` por `descartar_lutador()` e são desvinculados junto com o restante do elenco, ao recomeçar ou ao liberar a simulação. Sair do Dojo troca de cena e libera a simulação.

A limpeza espera o fim do elenco de propósito. Uma armadilha continua ativa com o dono antigo, e `enemies()` lê o duelo desse dono. O Duelo Real do Anthares se encerra sozinho no passo seguinte. Limpar na hora da troca mudaria esses casos. Quem continua em `P` não é alterado. Cada lutador trocado ocupa cerca de 22 KB até o fim da sessão.

`godot --headless -s ferramentas/testar_ciclo_dojo.gd`, Godot 4.7.2 no Windows:

| Cenário | Antes | Depois |
|---|---:|---:|
| 20 trocas do jogador e do herói simulado, ao sair | 40/40 | 0/40 |
| As mesmas trocas e remoção de bonecos, ao recomeçar | 40/47 | 0/47 |
| Luta real com os 17 heróis no Dojo, ao sair | 8/34 | 0/34 |

O teste também confirma que a armadilha do herói trocado ainda dispara, que o histórico de quem ficou é preservado e que o duelo termina pela regra de sempre. Os testes de Dojo, Anthares, ciclo de lutadores e a regressão focada passaram. A suíte completa manteve os mesmos 5 problemas da `main` e as mesmas 53 instâncias no encerramento, que seguem como próxima investigação.
