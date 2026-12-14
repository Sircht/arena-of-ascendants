# Login modular do Arena of Ascendants: como trocar qualquer peça

Regra do Christopher: tudo modular. Nenhuma imagem da tela tem texto, botão ou logo grudado dentro.
Cada peça é um arquivo separado, com nome em português. Para mudar a tela sem IA:

- **trocar uma imagem**: salve por cima do PNG, com o mesmo nome, nesta pasta;
- **mover ou redimensionar**: mude os números em `data/login_layout.json`;
- **mudar um texto (PT ou EN)**: edite `data/textos_login.json`.

O código da tela é `interface/tela_login.gd`. As contas (e-mail, senha só como hash, lembrar,
entrar automático) ficam em `nucleo/accounts.gd`. Você não precisa mexer em nenhum dos dois para trocar peças.

## Onde cada peça fica

Pasta: `assets/interface/login/`

| Arquivo | O que é | Nome no `data/login_layout.json` |
|---|---|---|
| `fundo.png` | cenário da tela, sem interface. Cobre a tela toda sem distorcer (corta as sobras) | `fundo` |
| `estandarte.png` | bandeira azul vazia, sem logo e sem texto | `estandarte` |
| `logo.png` | logo ARENA OF ASCENDANTS transparente | `logo` |
| `gema.png` | gema ciano no meio da linha abaixo do logo | `gema` (a linha é `linha_logo`) |
| `mascote.png` | mascote oficial, medalhão na ponta do estandarte (também é o ícone do campo Nome do herói) | `mascote` |
| `campo.png` | campo de digitar vazio (e-mail, senha, nome). Esticado só no meio: as pontas não deformam | `campo_email`, `campo_senha`, `formulario` |
| `icone-email.png` | envelope dentro do campo E-mail | `icones_campos` -> `email` |
| `icone-cadeado.png` | cadeado dentro dos campos de senha | `icones_campos` -> `senha` |
| `icone-olho.png` | olhinho de mostrar e esconder a senha | `icones_campos` -> `olho` |
| `check-vazio.png` / `check-marcado.png` | caixinhas de Lembrar de mim e Entrar automaticamente | `check_lembrar`, `check_automatico` |
| `botao-principal.png` | botão dourado (ENTRAR NA ARENA, CRIAR CONTA, SALVAR SENHA, VINCULAR) | `botao_entrar` |
| `botao-secundario.png` | botão azul (Esqueci a senha, Agora não) | `botao_esqueci` |
| `botao-voltar.png` | botão redondo de voltar | `botao_voltar` |
| `bandeira-pt.png` / `bandeira-en.png` | bandeirinhas de idioma no canto de cima | `bandeira_pt`, `bandeira_en` |
| `icone-configuracoes.png` | engrenagem das configurações | `icone_configuracoes` |
| `logo-estudio.png` | logo Sircht Interactive branca, canto de baixo à direita | `logo_estudio` |

O texto de cada botão, campo e check é desenhado pelo jogo em cima do PNG, nunca vem da imagem.

## Como trocar uma peça

1. Gere ou desenhe a peça nova com fundo transparente (menos o `fundo.png`).
2. Salve por cima do arquivo com o mesmo nome, nesta pasta.
3. Abra o projeto no Godot (ele importa a imagem nova) e rode o jogo. Não precisa mexer em código.

Se a peça nova tiver outra proporção, ajuste em `data/login_layout.json`:

- `x`, `y`: canto de cima à esquerda da peça, em pixels de uma tela 1920x1080;
- `largura`: largura na tela. A altura segue a proporção do PNG;
- `altura`: só em campos e botões, que esticam pelo meio;
- `visivel`: `false` esconde a peça;
- `opacidade`: 0 a 1;
- `ancora`: de qual canto a peça se mede (`superior_direito`, `inferior_esquerdo`, `inferior_direito`).
  Sem ancora, a peça fica no quadro central e acompanha o estandarte.

Em 720p e 1080p a tela é a mesma, só com mais ou menos nitidez. Em telas mais largas ou mais altas, o fundo cobre
tudo e o estandarte continua no meio; as peças com `ancora` grudam no canto.

Para trocar uma peça por outro arquivo (por exemplo `botao-principal-natal.png`), mude o `arquivo` dela no layout.
Cores dos textos ficam em `cores`, fontes em `fontes`.

## Estados dos botões

Passar o mouse, apertar e desativado são feitos no código com brilho e escala sobre o mesmo PNG
(`estados_botao` no layout). Não precisa de imagem nova para cada estado.

## Versão do canto inferior esquerdo

Não é texto fixo nem vem de imagem: a tela lê `data/versao.json`, fonte única.
Mude o campo `versao` lá e o canto muda junto. O campo `build` a Release injeta
sozinha na hora de exportar (ex.: `v1.0.0 (build-84)`), não edite na mão.
Se `data/versao.json` falhar, o login mostra a versão do projeto
(`project.godot`) e continua funcionando. A posição e o tamanho do texto da
versão ficam em `data/login_layout.json`, peça `versao`.

## Textos

Todos em `data/textos_login.json`, com `pt` e `en`. Mensagens de erro ficam em `erros`.
Deixe `%s` e `%d` no texto: o jogo troca pelo nome, pela data ou pelos segundos.

## Peças originais

O pacote original (com o halo branco nas bordas, que aparecia em cima do azul) foi guardado em
`_arquivo/login-antigo/pacote-original-com-halo/`, fora do Git. As bandeiras PT e EN foram criadas para
esta tela, porque não vinham no pacote. Em 14/12/2026 o estandarte realista foi trocado pelo estilizado
aprovado e a logo pela serifada épica (ARENA OF pequeno, ASCENDANTS grande), as duas com fundo branco
removido e borda limpa. A mesma logo nova fica na abertura do jogo (`assets/logo/logo.png`, boot splash
sobre azul royal escuro), no launcher (`launcher/app/arte/logo.png`) e na marca do menu 2D
(`assets/logo/marca.png`).
