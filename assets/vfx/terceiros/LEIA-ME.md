> **Desligado.** Todos estes efeitos já têm versão própria em `assets/vfx/proprios/` e `USE_THIRD_PARTY` está `false` em `mundo/fx.gd`. O jogo não usa mais nada desta pasta. Antes de lançar, tire a pasta do Git (mova para `_arquivo/`).

# VFX de terceiros (PLACEHOLDER)

Estes efeitos foram recortados de imagens/GIFs encontrados no Pinterest (autoria desconhecida;
a explosão roxa tem a marca do artista "Ruppenem"). **Não temos licença.** Servem só para testar
o visual. Antes de qualquer lançamento:

1. Troque cada PNG por arte própria ou licenciada **com o mesmo nome** (tira horizontal de quadros
   do mesmo tamanho) e ajuste `terceiros.json` (`frames`, `w`, `h` de um quadro); ou
2. Desligue tudo em `fx.gd`: `const USE_THIRD_PARTY := false` (o jogo volta aos efeitos desenhados).

Uso no código: `fx.anim("nome", x, y, largura, {opções})`, e nas skills as chaves
`vfx`, `vfx_loop`, `vfx_end` (áreas) e `vfx`, `vfx_hit` (projéteis).
