# Como trocar o baú de cartas 3D

O baú da partida 3D é modelado peça por peça em `arena3d/bau_3d.gd`
(madeira em tábuas, painéis azul royal, faixas e cantos dourados, tampa curva
com dobradiça, fecho com gema ciano, moedas e brilho dentro, anel no chão,
coluna de luz, faíscas e rótulo). Ele só desenha: quando cai, quanto tempo
leva para abrir e a carta surpresa continuam em `data/cartas.json` e
`nucleo/cartas.gd`.

## Mudar cor, tamanho e brilho (sem código)

Edite `data/bau_3d.json`:

- `largura_m`, `profundidade_m`, `altura_corpo_m`, `altura_tampa_m`: tamanho.
- `cor_madeira`, `cor_madeira_clara`: tábuas do corpo e da tampa.
- `cor_azul_royal`, `cor_azul_profundo`: painéis.
- `cor_dourado`, `cor_dourado_claro`: faixas, cantos, fecho e moedas.
- `cor_gema`: gema do fecho. `cor_brilho_interior`: luz de dentro e coluna.
- `tampa_abre_graus`: quanto a tampa abre enquanto alguém está abrindo.
- `tampa_abre_total_graus`: abertura final no estouro, quando abre de verdade.
- `queda_altura_m`, `anel_forca`, `coluna_luz_forca`, `luz_energia`,
  `luz_alcance_m`, `faiscas_quantidade`: queda, anel, coluna, luz e faíscas.
- `rotulo` e `rotulo_abrindo`: texto flutuando sobre o baú.

Salve e rode `ferramentas/testar.bat` procurando TUDO OK.

## Mudar o desenho das peças

As peças são caixas montadas em `_montar()` de `arena3d/bau_3d.gd`, cada uma
com nome claro (Tabua0, PainelAzulFrente, FaixaDourada, TampaSeg0, FechoDourado,
GemaCiano, Moedas). A tampa gira no nó `Corpo/Tampa`, com o pivô na dobradiça
de trás. A animação (queda, tremida, abertura, estouro com moedas) fica em
`atualizar()`, lendo `sim.bau` sem tocar na regra.
