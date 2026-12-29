# Artes das cartas

Uma arte por carta: `assets/ui/cartas/<id_da_carta>.png`, onde o id é o
campo `id` em `data/cartas.json` (95 cartas).

Especificação v2, aprovada em 29/12/2026:

- PNG transparente, 384x384, objeto isolado sem fundo, sem moldura e sem
  texto. Moldura, raridade e família continuam desenhadas no código.
- Estilo atual do jogo, hand-painted facetado, luz quente do topo esquerdo,
  silhueta forte e leitura clara em tamanho de carta e a 104 px.
- A arte tem que fazer sentido com o nome e o efeito da carta. Objeto
  trocado ou genérico reprova, mesmo com acabamento bom.
- Sem grade pixel nem teto de cores. Cantos transparentes e id existente
  em `data/cartas.json` são obrigatórios.
- Quem desenha é `interface/ui_cards.gd`: `desenhar_arte()` na janela da
  carta do draft e `icon_carta()` nos ícones pequenos (HUD, painel SUA
  BUILD, placar, pódio e a lista de escolhas dos outros jogadores).
- O jogo carrega a entrega 384 reduzida para 128 e gera uma mini 32x32
  para os microícones (`interface/cartas_arte.gd`). Os números ficam em
  `data/cartas_arte.json`.
- Sem o PNG o jogo não quebra: cai no ícone genérico desenhado por código
  (campo `icone` da carta).
- Os `.import` são gerados pelo Godot ao abrir o projeto e não precisam
  ser editados à mão.
- Carta nova: gere a arte no mesmo padrão, salve com o nome do id aqui e
  pronto, nenhum código novo é necessário.
- Validação: `ferramentas/testes/teste_cartas_arte.gd` confere formato,
  cantos, ocupação e mini. A fração na paleta comum é só informativa.
