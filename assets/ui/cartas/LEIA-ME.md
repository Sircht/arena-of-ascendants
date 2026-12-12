# Artes das cartas (pixel art)

Uma arte por carta do Modo Caos: `assets/ui/cartas/<id_da_carta>.png`,
onde o id é o campo `id` em `data/cartas.json` (83 cartas).

- PNG transparente, 512x512, arte travada em grade 128x128 (pixel duro,
  paleta limitada, contorno escuro), sem moldura e sem texto, moldura,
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
  e pronto, nenhum código novo é necessário.

## Validação, especificação v1.1

Revisão explícita do conselho em 12/12/2026. Não é maquiagem de teste: a regra
de 90% na paleta comum perdeu o status eliminatório e virou informação.

- Obrigatório e eliminatório: PNG 512x512, grade lógica 128x128, blocos 4x4
  uniformes, alfa binário, no máximo 32 cores visíveis, cantos transparentes
  e id existente em `data/cartas.json`.
- Gate visual obrigatório: revisão de contorno e contraste e leitura a 104 px
  com mínimo 8,8. Isso se julga no draft e nas folhas, não só no validador.
- Paleta comum dos 69 originais: só informativa. O percentual de cada carta
  continua reportado na auditoria e impresso no teste, nunca escondido, mas
  não reprova. Paleta elemental própria é permitida.
- Sem remapeamento automático. Os 69 originais ficam byte a byte como estão.
  `coracao_sem_degelo` e `fortaleza_de_pedraluz` preservam a paleta própria e
  `terceiro_ato` fica congelado.
- O jogo carrega a entrega 512 já reduzida para a grade 128 (exato) e gera
  uma mini 32x32 para os microícones (`interface/cartas_arte.gd`).
- `ferramentas/testar.bat` barra PNG fora do formato eliminatório da v1.1 e
  imprime os percentuais de paleta comum como informação.
- Gabarito: com as originais aprovadas na pasta, rode
  `godot --headless --path . -s res://ferramentas/auditar_cartas.gd -- --gravar-gabarito`
  (mede só as que não estão em `novas` de `data/cartas_arte.json`).
  Sem a flag, gera `relatorios/cartas_auditoria.md` e `relatorios/cartas_folha.png`,
  com reprovação só por formato e atenção de coerência separada.
- Microícone simplificado (opcional): `assets/ui/cartas/mini/<id>.png`, 32x32,
  alfa só 0/255; ganha da mini automática. O master 512 não muda.
- Draft de verdade: `ferramentas/print_draft_cartas.gd` (ver o topo do arquivo),
  em `--resolution 1280x720` e `1920x1080`.
