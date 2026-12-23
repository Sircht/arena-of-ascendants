-- PAGAMENTO DO GOLD: abre, conclui e registra cobranças de qualquer meio (PayPal e os próximos).
-- NÃO RODE EM PRODUÇÃO sem o ok do dono do jogo. Rodar depois de supabase/loja_gold.sql. Pode rodar de novo.
-- Guia: docs/PAGAMENTO.md. Prova: supabase/testes/testar_pagamento.py.
-- Só o servidor de pagamento (service_role) alcança estas funções. Nada aqui liga a venda.
begin;

-- Registro de tudo que aconteceu com cada cobrança. Só cresce, nunca é editado. Sem nome nem e-mail de ninguém.
create table if not exists public.pagamento_registro (
  id bigint generated always as identity primary key,
  provedor text not null,
  ambiente text not null check (ambiente in ('sandbox', 'producao')),
  pedido uuid not null references public.gold_pedidos (id),
  situacao text not null check (situacao in ('aberto', 'ordem', 'pago', 'estornado', 'restituido', 'nada')),
  motivo text not null default '',               -- por que não teve efeito, ou 'repetido'
  pagamento text,
  ordem text,
  evento text,                                   -- número do aviso no provedor
  centavos int,
  extrato uuid,                                  -- linha de gold_extrato criada por este registro
  criado_em timestamptz not null default now(),
  unique (provedor, evento)
);
create index if not exists pagamento_registro_pedido on public.pagamento_registro (pedido);
alter table public.pagamento_registro enable row level security;
revoke all on public.pagamento_registro from public, anon, authenticated, service_role;

-- Em sandbox o dinheiro é de mentira: só a conta de teste (gold_config.testador) abre pedido, mesmo com a venda ligada.
create or replace function public.pagamento_abrir(p_conta uuid, p_pacote text, p_provedor text, p_ambiente text, p_maior_ou_responsavel boolean)
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare r jsonb;
begin
  if p_ambiente is distinct from 'producao' and not exists (select 1 from public.gold_config where testador = p_conta) then
    return jsonb_build_object('ok', false, 'motivo', 'fechada');
  end if;
  r := public.gold_pedido_abrir(p_conta, p_pacote, p_provedor, p_maior_ou_responsavel);
  if (r->>'ok')::boolean then
    insert into public.pagamento_registro (provedor, ambiente, pedido, situacao, centavos)
      values (p_provedor, p_ambiente, (r->>'pedido')::uuid, 'aberto', (r->>'centavos')::int);
  end if;
  return r;
end $$;

-- Guarda o número da cobrança no provedor, para a reconciliação achar depois.
create or replace function public.pagamento_guardar_ordem(p_pedido uuid, p_ordem text)
returns boolean language sql volatile security definer set search_path = '' as $$
  insert into public.pagamento_registro (provedor, ambiente, pedido, situacao, ordem)
    select provedor, ambiente, pedido, 'ordem', p_ordem from public.pagamento_registro where pedido = p_pedido and situacao = 'aberto'
    returning true;
$$;

-- Pedidos dos últimos 3 dias que continuam sem crédito. Os 2 primeiros minutos ficam para a volta e o aviso.
create or replace function public.pagamento_pendentes(p_provedor text, p_ambiente text)
returns jsonb language sql volatile security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('ordem', ordem)), '[]'::jsonb) from (
    select r.ordem from public.pagamento_registro r join public.gold_pedidos p on p.id = r.pedido
      where r.situacao = 'ordem' and r.provedor = p_provedor and r.ambiente = p_ambiente and p.estado = 'aberto'
        and r.criado_em between now() - interval '3 days' and now() - interval '2 minutes'
      order by random() limit 60) x;                -- sorteio: nenhum pedido fica sempre para trás
$$;

-- Credita, tira ou devolve o Gold e registra, tudo numa transação.
-- * O pedido precisa ter nascido no mesmo meio e ambiente.
-- * O pedido fica preso até o fim e o mesmo aviso (p_evento) só vale uma vez: nada é creditado em dobro.
-- * O estado do pedido manda: pago só sai de aberto, estornado só de pago, restituído só de estornado.
create or replace function public.pagamento_concluir(p_provedor text, p_ambiente text, p_situacao text, p_pedido uuid,
  p_pagamento text, p_centavos int, p_ordem text, p_evento text)
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare
  p public.gold_pedidos;
  r jsonb := '{"ok": true}';
  ultima text;
  ref uuid;
begin
  select * into p from public.gold_pedidos where id = p_pedido for update;
  if not found or not exists (select 1 from public.pagamento_registro where pedido = p_pedido and situacao = 'aberto'
      and provedor = p_provedor and ambiente = p_ambiente) then
    return jsonb_build_object('ok', false, 'motivo', 'pedido_desconhecido');
  end if;
  if exists (select 1 from public.pagamento_registro where provedor = p_provedor and evento = p_evento) then
    return jsonb_build_object('ok', true, 'motivo', 'repetido');
  end if;
  select situacao into ultima from public.pagamento_registro
    where pedido = p.id and situacao in ('estornado', 'restituido') order by id desc limit 1;

  if p_situacao = 'pago' then
    if p.estado = 'aberto' and ultima = 'estornado' then
      r := jsonb_build_object('ok', false, 'motivo', 'ja_estornado');      -- os avisos chegaram fora de ordem
    else
      r := public.gold_pedido_confirmar(p.id, p_pagamento, p_centavos);
      ref := case when r ? 'saldo' then p.id end;
    end if;
  elsif p_situacao = 'estornado' then
    if p.estado = 'pago' then
      ref := gen_random_uuid();
      update public.gold_pedidos set estado = 'estornado', estornado_em = now() where id = p.id;
      if p.conta is not null then
        r := jsonb_build_object('ok', true, 'saldo', public.gold_mover(p.conta, 'estorno', -p.gold, ref));
      end if;
    else
      r := jsonb_build_object('ok', true, 'motivo', case p.estado when 'aberto' then 'nao_pago' else 'repetido' end);
    end if;
  elsif p_situacao = 'restituido' then
    if p.estado = 'estornado' then
      ref := gen_random_uuid();
      update public.gold_pedidos set estado = 'pago', estornado_em = null where id = p.id;
      if p.conta is not null then
        r := jsonb_build_object('ok', true, 'saldo', public.gold_mover(p.conta, 'compra', p.gold, ref));
      end if;
    elsif p.estado = 'aberto' then
      r := public.gold_pedido_confirmar(p.id, p_pagamento, p_centavos);
      ref := case when r ? 'saldo' then p.id end;
    else
      r := jsonb_build_object('ok', true, 'motivo', 'repetido');           -- o Gold nunca tinha saído
    end if;
  end if;
  insert into public.pagamento_registro (provedor, ambiente, pedido, situacao, motivo, pagamento, ordem, evento, centavos, extrato)
    values (p_provedor, p_ambiente, p.id, p_situacao, coalesce(r->>'motivo', ''), p_pagamento, p_ordem, p_evento, p_centavos, ref);
  return r;
end $$;

do $$
declare f regprocedure;
begin
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'pagamento\_%' loop
    execute format('revoke all on function %s from public, anon, authenticated, service_role', f);
    execute format('grant execute on function %s to service_role', f);
  end loop;
end $$;

notify pgrst, 'reload schema';
commit;
