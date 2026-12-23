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

- `titulo-pioneiro-da-ascensao.png` (1024x337): placa do título com o
  texto PIONEIRO DA ASCENSÃO desenhado na arte. Se trocar o nome do
  título, troque também o campo `nome` do item em `data/colecao.json` e
  a tradução em `data/idioma_en.json`.
- Moldura e adorno: veja `../COMO-TROCAR.md` (vale para Beta e Primeira Luz).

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
