# Pacote beta tester: como trocar a arte e conceder

Itens exclusivos de beta tester, nunca vendidos na Loja: moldura, título
Pioneiro da Ascensão e adorno de nome BETA. Os dados ficam em
`data/colecao.json`, na seção `pacote_beta`. A regra fica em
`nucleo/colecao.gd`. O jogador equipa na aba COLEÇÃO, nas categorias
TÍTULOS, MOLDURAS e ADORNOS DE NOME.

## Trocar cada PNG

Troque o arquivo mantendo o mesmo nome e a mesma proporção. Não precisa
mexer em código. Se mudar o tamanho em pixels mantendo a proporção, o
jogo escala sozinho.

- `moldura-beta-tester.png` (1024x1048): moldura dourada quadrada, gema
  ciano no topo e faixa de tecido azul BETA TESTER embaixo. O centro é
  transparente e é por ali que a foto quadrada de perfil aparece. A
  moldura inteira cabe no espaço quadrado da foto, sem vazar para nome,
  nível ou XP. Mantenha o centro transparente e a abertura circular no mesmo
  lugar: a posição da abertura está em `data/colecao.json`, no item da
  moldura, campo `abertura` com [x, y, largura, altura] em fração da
  imagem. Se a arte nova tiver a abertura em outro lugar, ajuste esses
  quatro números.
- `titulo-pioneiro-da-ascensao.png` (1024x337): placa do título com o
  texto PIONEIRO DA ASCENSÃO desenhado na arte. Se trocar o nome do
  título, troque também o campo `nome` do item em `data/colecao.json` e
  a tradução em `data/idioma_en.json`.
- `adorno-nome-beta.png` (1024x194): placa fina azul royal profundo vazia,
  gema ciano pequena na ponta esquerda e selo BETA legível na ponta
  direita. O nome do jogador é desenhado por cima, centralizado no miolo
  vazio. Mantenha a placa vazia, sem nome desenhado, e o centro escuro
  para o nome branco ler bem. O jogo desenha sem esticar.

Depois de trocar um PNG, abra o jogo uma vez no Godot para ele reimportar
a imagem (o arquivo `.import` ao lado continua valendo).

## Quem tem o pacote

Tem o pacote quem cumprir qualquer uma destas condições:

1. Fase beta: a conta entrou no jogo com `fase_atual` igual a `beta` em
   `data/testers.json`, ou o nome da conta está na lista `beta` desse
   arquivo. É a mesma concessão do título Beta Tester.
2. Painel ADM: no hub, F1 abre o painel de ADM (contas de
   `data/adm.json`). Marcar a fase beta da conta concede o pacote junto.
3. Código de resgate: a conta resgatou um código com o pacote em
   Configurações. Quem resgatou pelo sistema antigo continua com o pacote.
4. Os três ids já estão no perfil da conta, em `colecao`.

## Código de resgate

Os códigos são gerados pela ferramenta local e conferidos no servidor. Nada
de código, hash ou lista fica no jogo ou no repositório. Para dar o pacote
beta por código, marque "Pacote Beta" ao gerar o lote. Passo a passo em
`docs/CODIGOS_PROMOCIONAIS.md`.

## Número de pioneiro

Quem tem o pacote ganha um número de pioneiro, por exemplo Pioneiro nº 7,
mostrado no perfil e na Coleção. Como as contas são locais, sem servidor, o
número é sequencial neste PC: vale a ordem em que cada conta resgatou o
código ou apareceu com o pacote pela primeira vez (fase beta ou painel ADM).
O registro fica em `user://pioneiros.cfg`, na pasta de dados do jogo, e o
número também fica gravado no perfil da conta. Em outro PC a contagem é
outra, porque não há servidor para juntar as contas.
