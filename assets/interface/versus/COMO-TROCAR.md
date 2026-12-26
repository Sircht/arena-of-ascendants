# Loading da partida: como trocar qualquer parte

É a única tela de loading: aparece no primeiro quadro depois do Jogar e sai quando a partida está pronta.
Desenho em `interface/tela_versus.gd`; quem está na partida em `nucleo/dados_loading.gd`.

| Quero mudar | Onde |
|---|---|
| posição, tamanho, cor, força do desfoque | `data/versus_layout.json` (pixels de uma tela 1920x1080) |
| textos em português e inglês | `data/textos_versus.json` |
| nome do mapa | `data/mapas3d/arena_definitiva.json` -> `nome` (o Dojo: `mapa_treino` nos textos) |
| nome do modo | `data/modos_menu.json` -> `rotulos` |
| meta de pontos | `data/pontos_partida.json` -> `meta_padrao`, ou a sala |
| foto redonda | imagem de perfil que o jogador equipou; sem nenhuma, o avatar do herói |
| título do jogador | o que ele equipou na Coleção ou nas Conquistas (bot não tem) |
| título do herói | `data/balance.json` -> `titulo` |
| recorte da arte do herói no cartão | `data/versus_layout.json` -> `arte.focos` |
| tempo mínimo e espera máxima na rede | `data/versus_layout.json` -> `regras` |

## Fotos do mapa

`mapa-arena.jpg` e `mapa-dojo.jpg` são fotos do próprio jogo. O desfoque é feito na hora. Mudou o mapa?

    godot --path . --resolution 1280x720 -s res://ferramentas/foto_mapa_loading.gd -- arena
    godot --path . --resolution 1280x720 -s res://ferramentas/foto_mapa_loading.gd -- dojo

## Progresso real

A barra é tarefas terminadas / total (`nucleo/carregamento_partida.gd`): mapa, partes do cenário, regras,
sons, corpo de cada herói e cada skill de cada herói. Em rede, cada jogador tem a barra que o PC dele
mandou. Bot não tem porcentagem, porque ela não existe.

## Pré-aquecimento

`arena3d/preaquecimento.gd` desenha uma vez, atrás do loading, o mapa, os heróis e as skills desta partida.
Herói ou efeito novo entra sozinho. Para medir: `ferramentas/medir_partida.gd`.
