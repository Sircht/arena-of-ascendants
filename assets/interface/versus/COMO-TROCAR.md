# Carregamento versus: como trocar qualquer peça

Layout v2 aprovado: faixas horizontais empilhadas, minha equipe à esquerda (azul e dourado) e a
equipe inimiga à direita, espelhada (carmesim). Centro com nome do mapa, modo e VS; fundo é a vista
do mapa da partida escurecida.

- **trocar uma imagem**: salve por cima do PNG, com o mesmo nome, nesta pasta;
- **mover ou redimensionar**: `data/versus_layout.json` (pixels de uma tela 1920x1080);
- **mudar um texto (PT ou EN)**: `data/textos_versus.json`;
- **tempo mínimo na tela / tempo máximo esperando alguém**: `data/versus_layout.json` -> `regras`.

As posições dentro da faixa (retrato, foto, nome, herói, barra, porcentagem) são medidas a partir do
canto da faixa da **esquerda**. A faixa da direita usa os mesmos números, espelhados. Mude uma vez e
os dois lados acompanham.

## Peças desta pasta

| Arquivo | O que é | Nome no layout |
|---|---|---|
| `faixa-aliada.png` / `faixa-inimiga.png` | faixa de cada jogador (azul / carmesim) | `faixas` |
| `moldura-retrato-aliado.png` / `moldura-retrato-inimigo.png` | moldura quadrada do retrato do herói na ponta | `retrato_heroi` |
| `barra-carga-fundo.png` | trilho da barrinha de cada jogador | `barra_jogador` -> `fundo` |
| `barra-carga-aliada.png` / `barra-carga-inimiga.png` | recheio da barrinha (cortado na porcentagem, sem esticar) | `barra_jogador` |
| `emblema-vs.png` | o VS do meio (a única peça com letras, porque ela É o VS) | `emblema_vs` |
| `enfeite-titulo-aliado.png` / `enfeite-titulo-inimigo.png` | fio com gemas embaixo de MINHA EQUIPE / EQUIPE INIMIGA | `enfeite_aliado`, `enfeite_inimigo` |
| `enfeite-modo.png` | fio dourado embaixo do MODO | `enfeite_modo` |
| `caixa-dica.png` | caixa da dica | `caixa_dica` |
| `barra-geral-fundo.png` / `barra-geral.png` | barra geral de baixo | `barra_geral` |

Fundo: `assets/arena/fundo_<mapa>.png` (o mesmo cenário do mapa). Sem esse arquivo, usa o `reserva`.
Retratos: recorte do rosto em `assets/<classe>/selecao.png` (números em `data/selecao_layout.json` -> `retratos`).
Foto de perfil: a imagem de perfil da Coleção de cada jogador; sem imagem, o retrato do herói dele.

## Progresso real (nada inventado)

- sua barra = etapas que o seu PC terminou (`nucleo/carregamento_partida.gd`: arena + quadros e artes de cada herói da partida);
- em rede, cada barra é a que o PC daquele jogador mandou (`c_carga` -> anfitrião -> `h_carga`);
- bots rodam no PC do anfitrião: contra bots, a barra do bot é o herói dele carregando no seu PC;
  em rede, segue a barra do anfitrião;
- barra geral = média das barras dos jogadores de verdade. A partida começa quando todos chegam a 100%
  e passou o `tempo_minimo_s`. Se alguém travar, começa no `tempo_maximo_s` e ele entra quando terminar.
