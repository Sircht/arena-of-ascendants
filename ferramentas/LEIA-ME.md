# Ferramentas: mudar o jogo sem gastar IA

Tudo aqui roda no seu PC, de graça, quantas vezes quiser. A IA fica para o que é novo de verdade
(um herói novo, uma mecânica nova). Ajuste de número, teste e corte de sprite não precisam dela.

Na primeira vez, cada `.bat` procura o Godot sozinho. Se não achar, ele pede para você arrastar o
`Godot_v4.7-stable_win64_console.exe` para a janela (vem no mesmo zip do Godot). O caminho fica salvo em
`ferramentas/godot_path.txt`.

| Arquivo | Para que serve |
|---|---|
| `data/balance.json` | Todos os números: vida, velocidade, dano, recarga, alcance, projéteis. |
| **F5 dentro do jogo** | Recarrega o `balance.json` na hora, sem fechar o jogo. |
| `testar.bat` | Confere scripts, o `balance.json` (vírgula faltando, campo com nome errado, número negativo) e roda partidas bot x bot procurando erros. Termina com **TUDO OK** ou a lista do que quebrou. |
| `balancear.bat` | Roda dezenas de partidas bot x bot em alta velocidade (1x1 e 3x3) e gera `relatorios/balanceamento.txt` e `.csv`: quem ganha de quem, duração das lutas, K/D/A médio e de qual skill vem o dano. |
| `balancear_cartas.bat` | Roda partidas de todos contra todos só com bots e gera `relatorios/cartas.txt` e `.csv`: para cada carta, quantas vezes foi pega, a colocação média de quem pegou, vitórias e pódios (marca **forte?** e **fraca?**). Mesmo relatório para os conjuntos. |
| `fatiar_sprites.bat` | Arraste uma folha de sprites (ChatGPT/Leonardo) em cima dele: corta em quadros, apaga o fundo, alinha os pés e salva em `assets/<herói>/<nome>.png`. |

## Ciclo de balanceamento (sem IA)

1. Rode `balancear.bat` e veja quem aparece como **FORTE demais?** ou **FRACO?** (acima de 58% ou abaixo de 42% de vitória).
2. Abra `data/balance.json`, mude um número de cada vez (ex.: `"dano": 22` para `"dano": 19`).
3. Rode `testar.bat` para garantir que não quebrou nada.
4. Rode `balancear.bat` de novo e compare. Para sentir na mão, jogue e aperte **F5** depois de cada mudança.

Dica: no relatório, a linha "De onde vem o dano" mostra se um herói depende demais da ultimate
(ex.: `r 70%`). Nesses casos, baixar o dano da ultimate ou `ult_por_dano_causado` em `geral` resolve sem mexer no resto.

## Skill shots: o que dá para mudar em cada projétil

| Campo | O que faz | Exemplo |
|---|---|---|
| `dano` | Dano por acerto | `12` |
| `velocidade` | Pixels por segundo (24 px = 1 metro) | `950` |
| `alcance` | Distância máxima antes de sumir | `650` |
| `raio` | Tamanho da hitbox | `7` |
| `perfura` | Quantos inimigos atravessa (99 = todos) | `2` |
| `quica` | Quantas vezes rebate em parede, pilar e muralha de gelo | `1` |
| `salta` | Quantas vezes pula para o inimigo mais próximo depois de acertar | `2` |
| `quantidade` | Quantos projéteis por disparo | `3` |
| `espalhamento` | Abertura do leque em graus (do primeiro ao último) | `20` |
| `teleguiado` | Graus por segundo que o tiro curva até o alvo (0 = reto) | `90` |
| `aceleracao` | Ganha (ou perde, se negativo) velocidade por segundo | `-400` |
| `bonus_distancia` | Dano extra quando acerta no alcance máximo | `14` |
| `bloqueia_projeteis` | `true` = apaga os projéteis inimigos que encostam nele e segue voando (parede de vento). Sem isso, projéteis se atravessam | `true` |
| `empurrao`, `atordoa`, `lentidao`, `frio` | Efeitos no alvo (atordoa e lentidão em segundos) | `0.4` |

Skills de área usam `raio`, `atraso` (aviso antes de explodir), `duracao`, `tick` e `dano`.
A seção `geral` controla o carregamento da ultimate, o modo 3x3 (abates para vencer, tempo, renascimento)
e a janela de assistência.

## Sons

O jogo sintetiza todos os sons sozinho. Para usar sons de verdade (ex.: pacotes gratuitos CC0 da Kenney,
"Impact Sounds" e "RPG Audio", ou do freesound.org), coloque arquivos `.ogg`, `.wav` ou `.mp3` em
`assets/sfx/` com estes nomes. Variações com `_1`, `_2`, `_3` são sorteadas a cada vez (`hit_1.ogg`, `hit_2.ogg`...).

- Golpes: `swing`, `swing_big`, `hit`, `heavy`, `slam`, `block`, `parry`, `guard`, `hurt`, `confirm`
- Arco: `shot`, `shot_big`, `charge`, `pierce`, `trap`, `rain`, `ricochet`, `chainhop`
- Gelo: `frost`, `ice`, `icecast`, `wall`, `shatter`, `freeze`, `zero`, `blink`
- Sombras: `orb`, `chain`, `portal`, `tp`, `blackhole`, `bhend`, `shadow`
- Movimento e status: `dash`, `dodge`, `stun`, `heart`
- Partida: `fight`, `round_win`, `round_lose`, `kill`, `killconfirm`, `golpe_final` (último golpe do round), `respawn`, `ultready`, `ultcast`, `riser`
- Menus: `click`, `select`, `lockin`, `chat`

O que não tiver arquivo continua sintetizado, então dá para trocar um som por vez.

## Sprites gerados por IA de imagem

Peça à IA de imagem uma folha em grade (ex.: 4 colunas x 2 linhas), mesmo personagem, mesmo tamanho,
fundo de cor lisa. Depois arraste em `fatiar_sprites.bat` e informe colunas, linhas, a pasta do herói e
os nomes dos quadros na ordem (ex.: `idle,run1,run2,run3,run4,atk1,atk2,atk3`). A ferramenta mostra a
altura de referência para colocar em `REFS` no `main.gd` se o personagem ficar grande ou pequeno demais.
