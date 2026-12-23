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

A cobrança está **desligada** (`vende_gold` nasce falso). Os pacotes aparecem com "Em breve" e não clicam.
Enquanto o SQL não for aplicado, a seção mostra "A seção Gold ainda não abriu" e o resto da loja funciona igual.

## Como o servidor protege o saldo

- O jogo só consegue ler o próprio saldo (`loja_gold_ver`) e pedir um conjunto (`loja_gold_comprar`).
- Preço, saldo e entrega são decididos no banco, numa transação só. Se o preço da tela estiver velho, nada
  é cobrado.
- Cada compra tem um número de pedido. Se a internet cair, tentar de novo repete o mesmo pedido e não cobra
  duas vezes.
- Todo movimento fica em `gold_extrato`. Creditar e estornar só com a chave secreta do servidor.

Limite conhecido: a lista de itens da conta ainda é gravada pelo jogo. Quem alterar o próprio jogo consegue
marcar um item como seu, mas não consegue criar Gold.

## Pix pelo Mercado Pago

1. O jogador escolhe o pacote, confirma que tem 18 anos ou é o responsável e pede o Pix.
2. `supabase/functions/gold_pix` abre o pedido no banco e cria o Pix no Mercado Pago com o preço do banco.
3. O Mercado Pago avisa `gold_pix/aviso`. A assinatura é conferida, o pagamento é consultado direto no Mercado
   Pago e só então o Gold entra. Aviso falso, repetido ou com valor diferente não credita.
4. Devolução total ou contestação tira o Gold. Devolução parcial não muda o saldo: resolver à mão.

O e-mail da conta do jogador vai para o Mercado Pago, que exige um e-mail do pagador.

## Ligar (cada passo só com o ok do dono do jogo)

1. Rodar `supabase/loja_gold.sql` no SQL Editor do Supabase. Precisa de `schema.sql` e
   `codigos_promocionais.sql` antes. Pode rodar de novo sem mexer em saldo.
2. No Mercado Pago, criar a aplicação e pegar a credencial **de teste**. Em Webhooks, pôr o endereço
   `https://<projeto>.supabase.co/functions/v1/gold_pix/aviso`, marcar o evento de order e copiar a assinatura secreta.
3. No Supabase, em Edge Functions > Secrets, criar `MP_ACCESS_TOKEN` e `MP_WEBHOOK_SECRET`. Nunca no jogo.
4. Publicar a função `gold_pix` com a verificação de JWT desligada (o login é conferido dentro dela).
5. Testar só com uma conta: `update public.gold_config set testador = '<id da conta>'`. Os outros continuam vendo "Em breve".
6. Tirar o testador e o Gold de teste dele, trocar para a credencial de produção e mudar `vende_gold` para `true`.
   Voltar para `false` fecha a venda na hora; Pix já gerado e pago continua sendo creditado.

## Testar

- `python3 supabase/testes/testar_loja_gold.py`: regras do servidor num banco descartável.
- `python3 supabase/testes/provar_loja_gold.py`: compra pela tela, com prints.
- `python3 supabase/testes/testar_gold_pix.py`: Pix com um provedor de mentira. Precisa do Deno.
- `ferramentas/testes/teste_loja_gold.gd`: entra na suíte completa.
