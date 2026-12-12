# Artes das cartas (pixel art)

Uma arte por carta do Modo Caos: `assets/ui/cartas/<id_da_carta>.png`,
onde o id é o campo `id` em `data/cartas.json` (83 cartas).

- PNG transparente, 512x512, arte travada em grade 128x128 (pixel duro,
  paleta limitada, contorno escuro), sem moldura e sem texto — moldura,
  raridade e família continuam desenhadas no código.
- Quem desenha é `interface/ui_cards.gd`: `desenhar_arte()` na janela da
  carta do draft e `icon_carta()` nos ícones pequenos (HUD, painel SUA
  BUILD, placar, pódio e a lista de escolhas dos outros jogadores).
- **Sem o PNG o jogo não quebra**: cai no ícone genérico desenhado por
  código (campo `icone` da carta). Por isso o código pode entrar antes
  do upload dos binários.
- Os `.import` são gerados pelo Godot ao abrir o projeto (filtro Nearest
  já é o padrão do projeto); não precisam ser editados à mão.
- Carta nova: gere a arte no mesmo padrão, salve com o nome do id aqui
  e pronto — nenhum código novo é necessário.
