# Pagamento do Gold (PayPal)

**Nasce desligado.** O módulo está pronto e testado com um PayPal de mentira. Nada cobra até todas as
chaves da tabela abaixo estarem ligadas. Colar a credencial, sozinha, não liga a venda.

## Peças

| Peça | O que faz |
|---|---|
| `data/pagamento.json` | Chave do jogo e meio usado |
| `nucleo/pagamento.gd` | Única porta entre a loja e o pagamento: `ligado()` e `pedir()` |
| `interface/hub/painel_pagamento.gd` | Janela: idade, abrir a página do PayPal, esperar o Gold |
| `supabase/functions/pagamento/index.ts` | Servidor: abre, confirma e manda creditar |
| `supabase/functions/pagamento/contrato.ts` | O que todo meio de pagamento precisa cumprir |
| `supabase/functions/pagamento/paypal.ts` | Só o PayPal |
| `supabase/pagamento.sql` | Registro, crédito, estorno e reconciliação no banco |

Para trocar o meio: criar um arquivo ao lado de `paypal.ts` que cumpra `Meio`, pôr uma linha em `MEIOS`
(`index.ts`) e mudar `meio`, `links` e os textos `loja.pagamento`. A loja não muda.

## Caminho do dinheiro, sem ação manual

1. O jogador escolhe o pacote e confirma a idade ou o responsável. O jogo só manda o nome do pacote.
2. O servidor abre o pedido com o preço do banco e cria a cobrança. O navegador abre o PayPal.
3. O jogador aprova. A volta do navegador **ou** o aviso assinado do PayPal faz o servidor cobrar e conferir.
4. Pedido, valor, moeda, meio e ambiente batem: o banco credita e registra na mesma transação.
5. O jogo pergunta o saldo a cada 4 segundos e mostra o Gold.

| Situação | O que acontece |
|---|---|
| Mesmo aviso, volta repetida ou os dois juntos | Credita uma vez só |
| Jogador fechou o navegador | O aviso cobra e credita |
| Volta e aviso se perderam | A reconciliação acha em alguns minutos, por até 3 dias |
| Devolução inteira ou dinheiro retirado pelo PayPal | Tira o Gold. Se já foi gasto, o saldo fica negativo |
| Contestação aberta | Só registra |
| Contestação perdida | Tira o Gold |
| Contestação ganha ou cancelada pelo comprador | Devolve o Gold que tinha saído |
| Devolução em parte, ou caso fechado com proteção do PayPal | Só registra: decidir à mão |

Tudo fica em `pagamento_registro` (só cresce) e `gold_extrato`. Valor diferente do pedido não credita e
aparece no registro com o motivo.

## Variáveis do servidor (só os nomes)

Colar em Supabase > Edge Functions > Secrets. **Nunca** no jogo, no repositório ou em conversa.

| Nome | O que é |
|---|---|
| `PAGAMENTO_LIGADO` | `sim` liga. Vazio ou outra coisa = desligado |
| `PAGAMENTO_TAREFA_CHAVE` | Senha longa inventada, só para a reconciliação |
| `PAYPAL_AMBIENTE` | `producao` cobra de verdade. Vazio ou outra coisa = sandbox |
| `PAYPAL_CLIENT_ID` | Do aplicativo criado no PayPal |
| `PAYPAL_CLIENT_SECRET` | Do mesmo aplicativo |
| `PAYPAL_WEBHOOK_ID` | Número do webhook criado no mesmo aplicativo |

## Testar em sandbox (cada passo só com o ok do dono do jogo)

1. Rodar no SQL Editor: `supabase/loja_gold.sql` e depois `supabase/pagamento.sql`.
2. Em developer.paypal.com > Apps & Credentials, aba **Sandbox**, criar um aplicativo e copiar os dois
   primeiros valores do PayPal direto para os Secrets.
3. No aplicativo, criar um webhook com o endereço `https://<projeto>.supabase.co/functions/v1/pagamento/aviso/paypal`
   e os eventos: `CHECKOUT.ORDER.APPROVED`, `PAYMENT.CAPTURE.COMPLETED`, `PAYMENT.CAPTURE.REFUNDED`,
   `PAYMENT.CAPTURE.REVERSED`, `CUSTOMER.DISPUTE.CREATED`, `CUSTOMER.DISPUTE.RESOLVED`.
   Copiar o número dele para os Secrets.
4. Publicar a função `pagamento` com a verificação de JWT desligada (o login é conferido dentro dela).
5. Escolher a conta de teste: `update public.gold_config set testador = '<id da conta>'`. Em sandbox **só** ela
   compra, mesmo com a venda ligada, porque ali o dinheiro é de mentira.
6. Pôr `PAGAMENTO_LIGADO` = `sim` e lançar uma versão com `"ligado": true` em `data/pagamento.json`. Para os
   outros jogadores os pacotes continuam em "Em breve".
7. Agendar a reconciliação (extensões `pg_cron` e `pg_net` ligadas; a senha fica no Vault com o nome
   `pagamento_tarefa`, igual a `PAGAMENTO_TAREFA_CHAVE`):

```sql
select cron.schedule('gold-reconciliar', '*/10 * * * *', $$
  select net.http_post(
    url := 'https://<projeto>.supabase.co/functions/v1/pagamento/reconciliar',
    headers := jsonb_build_object('Content-Type', 'application/json', 'Authorization',
      'Bearer ' || (select decrypted_secret from vault.decrypted_secrets where name = 'pagamento_tarefa')));
$$);
```

## Cobrar de verdade

Antes, resolver com o PayPal:

- **Tipo de conta.** A credencial de produção pede conta Premier ou Business verificada
  (https://developer.paypal.com/api/rest/production). No Brasil a conta comercial pede CNPJ.
- **Pré-aprovação.** A política de uso lista moeda virtual de jogo entre as atividades que precisam de
  aprovação antes de vender (https://www.paypal.com/br/legalhub/paypal/acceptableuse-full).

Depois: tirar o testador e o Gold de teste, criar aplicativo e webhook na aba **Live**, trocar os valores,
pôr `PAYPAL_AMBIENTE` = `producao` e, por último, `gold_config.vende_gold` = `true`.

**Desligar na hora:** `vende_gold` = `false` ou apagar `PAGAMENTO_LIGADO`. Quem já pagou continua recebendo.

## Testar

- `python3 supabase/testes/testar_pagamento.py`: servidor inteiro com um PayPal de mentira. Precisa do Deno.
- `ferramentas/testes/teste_loja_gold.gd`: chaves, idade, links aceitos e janela. Entra na suíte completa.
