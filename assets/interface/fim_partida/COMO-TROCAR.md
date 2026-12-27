# Fim de partida: como trocar qualquer peça

Aparece antes das estatísticas. Palavra gigante no fundo (VITÓRIA dourada, DERROTA carmesim, EMPATE
azul-acinzentado), placar nos cantos de cima, heróis da sua equipe em pé e um cartão embaixo de cada
um. CONTINUAR (ou ENTER / ESPAÇO / ESC) abre as estatísticas que já existiam (`interface/ui_pos_partida.gd`);
de lá, REVANCHE ou VOLTAR AO LOBBY seguem como antes.

- **trocar uma imagem**: salve por cima do PNG, com o mesmo nome, nesta pasta;
- **mover ou redimensionar**: `data/fim_partida_layout.json` (pixels de uma tela 1920x1080);
- **equipe grande (5x5)**: heróis e cartões diminuem sozinhos até caber todo mundo; a sobra dos lados é
  `herois` -> `margem` e o vão entre cartões é `herois` -> `vao_minimo`;
- **mudar um texto (PT ou EN)**: `data/textos_fim_partida.json` (VITÓRIA, DERROTA, EMPATE, MVP, ...);
- **cores** da palavra e do placar: `data/fim_partida_layout.json` -> `cores`.

## Peças desta pasta

| Arquivo | O que é | Nome no layout |
|---|---|---|
| `cartao-jogador.png` | cartão translúcido de cada jogador (vitória / empate) | `cartao` -> `arquivo` |
| `cartao-jogador-derrota.png` | o mesmo cartão com borda carmesim (derrota) | `cartao` -> `arquivo_derrota` |
| `cartao-jogador-mvp.png` | cartão com borda dourada forte de quem tem o selo | `cartao` -> `arquivo_mvp` |
| `selo-mvp.png` | fita dourada do selo (o jogo escreve MVP ou MVP DA EQUIPE) | `selo_mvp` |
| `botao-continuar.png` | botão CONTINUAR | `botao_continuar` |
| `brilho-chao.png` | luz no chão atrás dos heróis | `brilho_chao` |
| `enfeite-placar.png` | fio com gemas embaixo de cada número do placar | `enfeite_placar_meu`, `enfeite_placar_inimigo` |

Fundo: `assets/ui/fundo_menu_arena.png`, com um véu de cor diferente para cada resultado (`veu_vitoria`,
`veu_derrota`, `veu_empate`). Heróis: `assets/<classe>/selecao.png`. Foto: imagem de perfil da Coleção.

## Números reais

Tudo vem do boletim da partida (`nucleo/pos_partida.gd`), fechado no anfitrião e enviado para cada
convidado no fim (`h_end`). A tela não calcula nada:

- placar: rounds de cada equipe (Caos: pontos);
- K/D/A: abates, mortes e assistências do boletim;
- pontuação: nota de contribuição do boletim dividida por `pontuacao_divisor` (100);
- selo: **MVP** se o melhor da partida é da sua equipe; senão o melhor da sua equipe ganha **MVP DA EQUIPE**
  (também na derrota);
- EMPATE quando as duas equipes terminam com o mesmo placar.
