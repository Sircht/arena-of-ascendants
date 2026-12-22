# Mapa base 3D — Ilha-Templo v2 (padrão), Arena dos Anéis e Cidade-templo de Pedraluz

**Mapa padrão: Arena dos Anéis** (desde 14/12/2026), montada só com o kit modular
(`mapa_modular.gd`, layout em `data/mapas3d/arena_definitiva.json`, peças em
`data/mapas3d/kit_modular.json`). A **Ilha-Templo v2** (`mapa_ilha.gd`, build-60) abre com `-- --ilha`. Tudo sobre ela, topologia, catálogo do
kit, como editar e o QC, está em [MAPA_DEFINITIVO.md](MAPA_DEFINITIVO.md). Para a Pedraluz,
`-- --pedraluz`.

**Ilha-Templo v2** (`mapa_ilha.gd`, 66 × 54 m), feita para jogar
como os mapas do BAPBAP do reel de referência: ilha com borda caindo no vazio,
dois canais com 3 pontes cada (pontes desencontradas, sem corredor reto),
Santuário no centro com a Fonte Rúnica e 4 biomas com papéis diferentes:
Bosque (NO, campo de cobertura com moitas), Geleira (NE, platô aberto),
Ruínas (SO, labirinto de salas) e Forja (SE, vila de prédios pequenos).
Moitas verde-limão escondem quem está dentro (regra das moitas do `main.gd`).
Ainda é só cenário: encher/secar os canais, lava dando dano, o Mirante
revelando e a alavanca do Cais **não** estão ligados.

Para jogar na Pedraluz antiga: rode com `-- --pedraluz` (ex.:
`godot --path . arena3d/jogo_base.tscn -- --pedraluz`). Ela continua descrita abaixo.

O mapa onde o jogo acontece: arena 3D grande (90 × 64 m) de exploração, inspirada
na complexidade do BAPBAP (quarteirões, becos, pátios, cobertura, distritos), mas
no tema do Arena of Ascendants. A simulação continua a mesma (`main.gd`, x/y);
esta pasta só desenha o mundo em 3D e liga o fog de linha de visão.

## Como testar

No jogo: hub → card **CONTRA BOTS** → modo **ASCENSÃO** → JOGAR → escolha o
herói. É o Modo Caos (todos contra todos, draft de cartas) no mapa base 3D;
ao fim da partida — ou saindo pelo ESC — volta direto para o hub.

Para desenvolver: abra `arena3d/jogo_base.tscn` e aperte **F6** (login e modos
funcionam dentro da cena). Rode `ferramentas/testar.bat` (precisa mostrar
**TUDO OK**).

## Arquivos

- `mapa_base.gd` — o desenho do mapa: tabelas de sólidos/chão/props/loot/spawns
  (em metros), construção dos prédios com telhado, texturas pixel art geradas,
  linha de visão contra os sólidos altos e o fade de telhado/parede que esconderia
  o jogador. **Para mudar o mapa, edite as tabelas no topo deste arquivo.**
- `jogo_base.gd` — a integração: cria a simulação em modo `render3d`, converte os
  sólidos em obstáculos, câmera inclinada que segue o jogador, corpos em sprite
  billboard, fog, Zona Juízo Celestial circular e loot nos distritos.
- `mapa_ilha.gd` — a Ilha-Templo v2. Herda de `mapa_base.gd` e só troca as
  tabelas (`ILHA_SOLIDOS`, `ILHA_MOITAS`, `ILHA_LOOT`, `ILHA_SPAWNS`, `CANAIS`,
  `PONTES`), o chão pintado por bioma e o vazio em volta. **Para mudar a ilha,
  edite as tabelas no topo desse arquivo.** Os 2 primeiros spawns são os dos
  times (1x1/3x3).
- `jogo_base.tscn` — a cena para abrir e apertar F6.
- `heroi_visual_3d.gd` — herói GLB animado no lugar do sprite (veja `HEROIS_3D.md`).

## O mapa

Simetria de rotação de 180° (nenhum lado nasce com vantagem). Distritos:

| Onde | Distrito | O que tem |
|---|---|---|
| centro | Praça do Templo | aberta, pórticos N/S, altares, círculo de tinta, loot disputado |
| NO / SE | Biblioteca / Arquivo | salas fechadas de 1 porta, estantes que bloqueiam a visão, santuário com loot |
| NE / SO | Mercado | barracas baixas em fileiras, corredores, quarteirões nos cantos |
| E / O | Pátio das Lanternas | arena de luta cercada de prédios, fonte no meio, becos de saída |
| N / S | Quarteirões | prédios altos, becos e quintais com loot |
| volta | Anel de ruas + beco perimetral | rotas de flanco atrás dos prédios, muralha da cidade |

- **Cobertura alta** (prédio, parede, pilar, estante — altura ≥ 2,2 m): bloqueia
  corpo, projétil **e visão**.
- **Cobertura baixa** (barraca, mureta, caixa, fonte, altar): bloqueia corpo e
  projétil, não a visão.
- **Spawns do FFA**: 12 pontos espalhados pelos distritos (pares vizinhos para
  duplas). 1x1/3x3 nascem nas bordas da praça, como antes.
- **Loot**: 9 pontos de buff nos distritos (santuários, mercados, pátios, beco e
  centro da praça), usando o sistema de buffs que já existia.
- **Zona Juízo Celestial**: checkpoint P0 com ZoneManager independente
  (`nucleo/zone_manager.gd`). Centro fixo na rodada, fechamento contínuo por
  round máximo de 90 segundos, raio de 100 para 70, 45, 25, 10 e 0 por
  cento, dano fora de 0, 1, 2, 3, 5 e 10 por cento da vida máxima por
  segundo. Aos 90 s toda a arena fica insegura, inclusive o centro. Um time
  vivo vence; mais de um time vivo é empate explícito, sem prorrogação. Fio branco
  e dourado de núcleo 0,12 m no chão marca o início do dano, parede violeta
  de 5,4 m com topo fluindo, terreno fora escurecido, dessaturado e tingido
  sem esconder heróis ou skills. Números em `data/balance.json`, bloco `zona`.
  Regra e desenho usam o mesmo estado do ZoneManager.

## Fog de linha de visão

- Inimigo atrás de prédio/parede **não aparece**: nem corpo, nem barra de vida,
  nem seta fora da tela. A regra mora em `seen_by` (`main.gd`) com o gancho
  `los_mapa` ligado por `jogo_base.gd`; vale também para os bots, que não miram
  através de parede.
- Raio de visão: `visao_raio` do `data/balance.json` (316 px ≈ 13,2 m desde 13/12/2026), contado de
  qualquer aliado vivo. Bem de perto (`VISAO_PERTO`, 4 m) sempre se percebe o inimigo.
- Bater ou apanhar revela por ~1 s (`reveal_t`, que já existia para as moitas).
- O chão fora da visão escurece numa grade de células de 1,5 m (atualizada 10×/s),
  no estilo do BAPBAP (`shaders/fog_reel.gdshader`): nunca fica preto, perde cor,
  e escurece (a trama de pontos foi desligada em 13/12/2026, `pontos_forca = 0`). Nunca visto = forte; já
  explorado = fraco. Telhados continuam visíveis como silhueta, para se orientar.
- Até `VISAO_PERTO` (4 m, em `jogo_base.gd`) sempre se vê, mesmo sem linha de visão.

## Câmera (estilo BAPBAP)

- Ortográfica, 50° abaixo do horizonte, 26 m de largura no zoom padrão (lidos de
  `data/camera.json`; `INCLINACAO` e `LARGURA_CAMERA` em `jogo_base.gd` são só reserva).
  A rodinha só ajusta ±10% (`zoom_faixa`). O PR 57 tinha 60°; o conselho de 12/12 fixou 50°.
- A câmera anda de 1,5 a 2 m na direção da mira (`olhar_min_m`, `olhar_max_m`).
- Herói em sprite: billboard virado para a câmera, altura aparente `ALTURA_SPRITE`
  (~7-8% da altura da tela, como no BAPBAP).
- Indicadores (main.gd): a sua mira é branca (cinza se em recarga); o aviso de área
  inimiga é vermelho, com o recheio crescendo até a borda.
- Prints sem jogar: `godot --path . -s res://ferramentas/print_arena3d.gd -- <pasta> [herói]`.
- Telhado/parede entre a câmera e o jogador fica translúcido; o teto da
  biblioteca some quando o jogador entra nela.

## Mudanças no main.gd (mínimas, sem efeito no 2D)

- `HALF3D` virou variável (mesmo valor padrão): o mapa define a área andável.
- Ganchos novos, vazios por padrão: `spawns_mapa` (spawns do FFA) e `los_mapa`
  (teste extra de visão usado por `seen_by`/`fog_on`).
- `zone_u` usa círculo em `render3d`, pelo ZoneManager; o 2D legado mantém a elipse antiga.
- `draw_fog` (névoa radial 2D) não desenha em `render3d`: quem escurece é a
  grade 3D desta pasta.

## Limitações conhecidas

- **Não testado no Godot** por quem escreveu (sem binário no ambiente): layout
  validado por script externo (BFS de alcançabilidade, spawns/loot livres,
  simetria), mas o visual e a sensação precisam do F6.
- Pedestais de buff e o baú de cartas aparecem através do fog (são desenhados
  pela camada 2D da simulação) — funcionam como farol de loot; se incomodar,
  dá para filtrar em `draw_buffs`/`draw_bau` usando o mesmo gancho de visão.
- Projéteis e áreas de inimigo escondido também vazam pela camada 2D até bater
  na parede. O corpo e a barra de vida, não.
- 9 pontos de buff é chute inicial de exploração: se sobrar buff, reduza a
  tabela `LOOT` em `mapa_base.gd` ou aumente o `respawn` no balance.json.
- Minimapa no canto de baixo à direita (`interface/minimapa.gd`): mostra você, o time, inimigo à vista,
  zona e pontos de buff.
- O protótipo antigo (`prototipos/hd2d/`) continua intacto e não é o mapa final.
