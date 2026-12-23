# Loja: Prata e Gold

| | Prata | Gold |
|---|---|---|
| Como se consegue | Jogando | Comprando com dinheiro (ainda desligado) |
| Onde fica o saldo | Progresso da conta (`gold` em `prof`, nome antigo mantido) | Servidor, tabela `gold_carteiras` |
| O que compra | Rotação do dia e da semana, Mercado | Itens exclusivos, com arte própria |
| Onde mudar preço | `data/colecao.json`, `data/loja.json` | `supabase/loja_gold.sql` e `data/loja_gold.json` |

Regras: nada é sorteado, nada muda a partida e os itens Alpha, Beta e Primeira Luz não são vendidos.
Por Gold não se vende arte de carta, aura, cor de nome nem balão simples. As auras saíram da loja inteira
(`fora_da_loja` em `data/loja.json`): quem já tem continua usando.

Na vitrine: molduras Chama, Gelo Eterno e Lua Crescente. A Pedra Viva é vendida por Prata (`preco_prata` em
`data/colecao.json`). Os conjuntos de `supabase/testes/conjuntos_teste.json` são só para os testes.

## O que está ligado

A cobrança em dinheiro **não existe ainda**. Os pacotes aparecem com "Em breve" e não clicam. Enquanto o
SQL não for aplicado, a seção mostra "A seção Gold ainda não abriu" e o resto da loja funciona igual.

## Como o servidor protege o saldo

- O jogo só consegue ler o próprio saldo (`loja_gold_ver`) e pedir um conjunto (`loja_gold_comprar`).
- Preço, saldo e entrega são decididos no banco, numa transação só. Se o preço da tela estiver velho, nada
  é cobrado.
- Cada compra tem um número de pedido. Se a internet cair, tentar de novo repete o mesmo pedido e não cobra
  duas vezes.
- Todo movimento fica em `gold_extrato`. Creditar e estornar só com a chave secreta do servidor.

Limite conhecido: a lista de itens da conta ainda é gravada pelo jogo. Quem alterar o próprio jogo consegue
marcar um item como seu, mas não consegue criar Gold.

## Ligar (depois do ok do dono do jogo)

1. Rodar `supabase/loja_gold.sql` no SQL Editor do Supabase. Precisa de `schema.sql` e
   `codigos_promocionais.sql` antes. Pode rodar de novo sem mexer em saldo.
2. Escolher o provedor de pagamento e abrir a conta.
3. Criar a função do servidor que abre a cobrança (`gold_pedido_abrir`), confirma quando o provedor avisa
   (`gold_pedido_confirmar`) e devolve (`gold_pedido_estornar`). A chave do provedor fica só no servidor.
4. Ligar o botão dos pacotes em `interface/hub/loja_gold.gd`, com a confirmação de idade ou do responsável.
5. Mudar `gold_config.vende_gold` para `true`. Voltar para `false` fecha a venda na hora.

## Testar

- `python3 supabase/testes/testar_loja_gold.py`: regras do servidor num banco descartável.
- `python3 supabase/testes/provar_loja_gold.py`: compra pela tela, com prints.
- `ferramentas/testes/teste_loja_gold.gd`: entra na suíte completa.
