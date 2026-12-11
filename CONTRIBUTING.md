# Como contribuir

Projeto privado em desenvolvimento ativo. Antes de mexer no código, leia
`AGENTS.md`, `ARCHITECTURE.md` e `COMO_MODIFICAR.md`.

## Fluxo de trabalho

1. Crie uma branch a partir da `main` com nome curto e descritivo
   (ex.: `fix-zona-dano`, `feat-heroi-novo`).
2. Faça mudanças pequenas e focadas; um assunto por PR.
3. Rode os testes antes de abrir o PR:
   - `ferramentas\testar.bat` (testes automatizados)
   - `ferramentas\balancear.bat` (simulações de balanceamento, quando mexer
     em números de heróis/cartas)
4. Abra o PR para a `main` descrevendo o que muda, por quê e como testou.
5. O merge é feito pelo mantenedor (Christopher).

## Convenções

- GDScript no estilo já usado no projeto; comentários e textos do jogo em
  português, com tradução para inglês em `data/idioma_en.json`.
- Números de balanceamento ficam em `data/` (JSON), não espalhados no código.
- Assets novos seguem a direção de arte do projeto: pixel art limpa,
  contorno escuro, sem efeitos embutidos nos sprites de personagem.
- Não adicione assets de terceiros sem licença compatível e registrada em
  créditos.
- Nunca commite segredos, builds (`.exe`/`.pck`) ou dados de jogador.
