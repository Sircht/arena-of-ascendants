# ESCOLHA SEU HERÓI (sala 1v1, 3v3 e Caos): como trocar qualquer peça

Desenho próprio: título e timer no topo, aliados à esquerda, grade de
cartas com busca e filtro por função no centro, herói em destaque à direita com função, tags e
habilidades, inimigos na ponta direita (só nome e selo, o herói deles nunca aparece) e CONFIRMAR
grande embaixo da grade. Fundo novo do hub. A seleção solo contra bots (`interface/ui_select.gd`)
segue o mesmo desenho.

Regra do Christopher: tudo modular. Nenhuma imagem desta tela tem texto grudado. Para mudar:

- **trocar uma imagem**: salve por cima do PNG, com o mesmo nome, nesta pasta;
- **mover ou redimensionar**: mude os números em `data/selecao_layout.json` (pixels de uma tela 1920x1080);
- **mudar um texto (PT ou EN)**: edite `data/textos_selecao.json`;
- **tempo da seleção**: `data/selecao_layout.json` -> `regras` -> `tempo_s`.

O código da tela é `interface/tela_selecao.gd` (só desenha). A regra de não repetir herói fica em
`rede/selecao_herois.gd` e quem decide é o anfitrião (`rede/net.gd`). Você não precisa mexer em código para trocar peças.

## Peças desta pasta

| Arquivo | O que é | Nome no layout |
|---|---|---|
| `barra-topo.png` | faixa azul de cima, com o fio dourado embaixo | `barra_topo` |
| `caixa-modo.png` | caixa do MODO 3 x 3 | `caixa_modo` |
| `caixa-tempo.png` | caixa do cronômetro | `caixa_tempo` |
| `botao-confirmar.png` | botão dourado CONFIRMAR (esticado só no meio) | `botao_confirmar` |
| `painel-equipe.png` | painel SUA EQUIPE | `painel_equipe` |
| `cartao-aliado.png` / `cartao-aliado-voce.png` | cartão de cada aliado / o seu (borda azul clara) | `cartao_aliado` |
| `moldura-retrato.png` | anel dourado dos retratos redondos (miolo vazio: o retrato fica por baixo) | `foto_aliado`, `grade` |
| `moldura-retrato-selecionado.png` | anel do herói que você está vendo | `grade` -> `moldura_selecionado` |
| `moldura-retrato-bloqueado.png` | anel cinza do herói bloqueado ou EM BREVE | `grade` -> `moldura_bloqueado` |
| `selo-escolhendo.png` / `selo-confirmado.png` / `selo-bot.png` | selinhos ESCOLHENDO, CONFIRMADO e BOT | `selo_aliado` |
| `faixa-herois.png` | faixa de baixo com a fileira de heróis | `faixa_herois` |
| `painel-habilidades.png` | painel das habilidades | `painel_habilidades` |
| `moldura-habilidade.png` / `moldura-habilidade-ultimate.png` | anel de cada habilidade / da ultimate | `habilidades` |
| `faixa-funcao.png` | faixa dourada da função (LUTADOR · GUERREIRO) | `faixa_funcao` |
| `aviso.png` | faixa vermelha do aviso "um aliado já confirmou esse herói" | `aviso` |

Peças de outras pastas, pelo caminho completo no layout: fundo novo do hub (`assets/interface/hub/fundo-hub.png`) e
cadeado (`assets/interface/login/icone-cadeado.png`).

## Arte dos heróis (nada novo)

- herói grande do destaque: `assets/<classe>/selecao.png`;
- arte de fundo atrás dele: `assets/<classe>/splash_rework.jpg`;
- ícones das habilidades: `assets/ui/skills/<classe>_<tecla>.png`;
- retratos das cartas e dos aliados: recorte do rosto dentro do `selecao.png`. O recorte de cada herói fica em
  `data/selecao_layout.json` -> `retratos` (`[x do meio, y do meio, lado]`, em pixels da imagem).
  Se um rosto ficar torto, ajuste esses três números.

Herói que ainda não existe no jogo (sem bloco no `data/balance.json`) aparece
como EM BREVE, escuro e sem clique. Quando ele entrar no jogo, ele fica escolhível sozinho. A ordem da
grade fica em `herois_grade` -> `ordem`. A última carta da grade é o ALEATÓRIO (só olha um herói
livre, confirmar continua sendo decisão do jogador). Busca (`busca`), botões de símbolo por função (`filtros`; desenho em `interface/filtro_funcao.gd`, símbolos em `data/simbolos.json` -> `papeis`),
grade (`grade`; mostra `linhas_visiveis` fileiras e rola o resto), informações (`info_centro`) e coluna de inimigos (`painel_inimigos`,
`cartao_inimigo`) têm posição e tamanho no layout, desenhados pelo código com as cores do layout.

## Como trocar uma peça

1. Desenhe a peça nova com fundo transparente (menos o fundo).
2. Salve por cima do arquivo com o mesmo nome, nesta pasta.
3. Abra o projeto no Godot (ele importa a imagem) e rode. Sem código.

Para usar outro arquivo, troque o `arquivo` da peça no layout. `visivel: false` esconde a peça.
As peças originais foram geradas por `ferramentas/gerar_pecas_telas.py` (Python + Pillow); rodar de novo
sobrescreve estas peças.
