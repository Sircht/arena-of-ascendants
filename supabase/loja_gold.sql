-- LOJA DE GOLD: saldo, cobrança e entrega ficam no banco, nunca no jogo.
-- NÃO RODE EM PRODUÇÃO sem o ok do dono do jogo. Depende de supabase/schema.sql e
-- supabase/codigos_promocionais.sql (usa codigos_aplicar e codigos_recompensa_valida).
-- Pode rodar de novo. Guia: docs/LOJA_GOLD.md. Prova: supabase/testes/testar_loja_gold.py.
--
-- * Gold começa em ZERO para todos. O saldo antigo do jogo (progresso.gold) é a Prata e não vira Gold:
--   ele é gravado pelo próprio jogo, então pode ser alterado por quem mexer no arquivo.
-- * O jogador só alcança duas funções: loja_gold_ver e loja_gold_comprar.
-- * Pôr Gold na conta só com a chave secreta (service_role), que fica no servidor de pagamento.
-- * gold_config.vende_gold nasce desligado: enquanto estiver assim, nenhum pedido em dinheiro é aberto.
begin;

do $$
begin
  if to_regprocedure('public.codigos_aplicar(jsonb,jsonb,uuid)') is null then
    raise exception 'rode antes supabase/codigos_promocionais.sql';
  end if;
end $$;

-- ---------------------------------------------------------------- tabelas
create table if not exists public.gold_config (
  unica boolean primary key default true check (unica),
  vende_gold boolean not null default false,
  testador uuid                                  -- única conta que consegue comprar com a venda desligada
);
insert into public.gold_config default values on conflict do nothing;

-- Pacotes de Gold vendidos em reais. Preços sugeridos: conferir com data/loja_gold.json.
create table if not exists public.gold_pacotes (
  id text primary key,
  ordem int not null,
  gold int not null check (gold > 0),
  bonus int not null default 0 check (bonus >= 0),
  centavos int not null check (centavos > 0),
  ativo boolean not null default true
);

-- Conjuntos de itens pagos com Gold. Nada sorteado: a recompensa é fixa e aparece antes da compra.
create table if not exists public.gold_conjuntos (
  id text primary key,
  ordem int not null,
  preco int not null check (preco > 0),
  recompensa jsonb not null check (public.codigos_recompensa_valida(recompensa)),
  ativo boolean not null default true
);

-- Saldo. Pode ficar negativo só por estorno de Gold já gasto; negativo não compra nada.
create table if not exists public.gold_carteiras (
  conta uuid primary key references auth.users (id) on delete cascade,
  saldo int not null default 0
);

-- Pedido em dinheiro. O valor e o Gold são copiados do pacote na hora: mudar o preço depois não muda o pedido.
create table if not exists public.gold_pedidos (
  id uuid primary key default gen_random_uuid(),
  conta uuid references auth.users (id) on delete set null,
  pacote text not null references public.gold_pacotes (id),
  gold int not null,
  centavos int not null,
  provedor text not null,
  pagamento text,                                -- número do pagamento no provedor
  estado text not null default 'aberto' check (estado in ('aberto', 'pago', 'estornado')),
  maior_confirmado_em timestamptz not null,      -- quando o comprador confirmou ter 18 anos ou ser o responsável
  criado_em timestamptz not null default now(),
  pago_em timestamptz,
  estornado_em timestamptz,
  unique (provedor, pagamento)
);

-- Extrato: uma linha por movimento, nunca editada. (tipo, referencia) único: o mesmo aviso não paga duas vezes.
create table if not exists public.gold_extrato (
  id bigint generated always as identity primary key,
  conta uuid references auth.users (id) on delete set null,
  tipo text not null check (tipo in ('compra', 'gasto', 'estorno')),
  valor int not null check (valor <> 0),
  saldo int not null,
  referencia uuid not null,
  criado_em timestamptz not null default now(),
  unique (tipo, referencia)
);

-- Recibo do que foi comprado com Gold. Um conjunto por conta.
create table if not exists public.gold_entregas (
  id uuid primary key default gen_random_uuid(),
  conta uuid not null references auth.users (id) on delete cascade,
  conjunto text not null references public.gold_conjuntos (id),
  pedido uuid not null,
  preco int not null,
  recompensa jsonb not null,
  criado_em timestamptz not null default now(),
  unique (conta, pedido),
  unique (conta, conjunto)
);

do $$
declare t text;
begin
  foreach t in array array['gold_config', 'gold_pacotes', 'gold_conjuntos', 'gold_carteiras', 'gold_pedidos', 'gold_extrato', 'gold_entregas'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from public, anon, authenticated, service_role', t);
  end loop;
end $$;

-- ---------------------------------------------------------------- vitrine (igual a data/loja_gold.json)
insert into public.gold_pacotes (id, ordem, gold, bonus, centavos) values
  ('gold_250', 1, 250, 0, 490),
  ('gold_500', 2, 500, 25, 990),
  ('gold_1000', 3, 1000, 100, 1990),
  ('gold_2500', 4, 2500, 400, 4990),
  ('gold_5000', 5, 5000, 1000, 9990)
on conflict (id) do update set ordem = excluded.ordem, gold = excluded.gold, bonus = excluded.bonus, centavos = excluded.centavos;

insert into public.gold_conjuntos (id, ordem, preco, recompensa) values
  ('gold_moldura_chama', 1, 250, '{"colecao": ["moldura_chama"]}'),
  ('gold_moldura_gelo_eterno', 2, 250, '{"colecao": ["moldura_gelo_eterno"]}'),
  ('gold_moldura_lua_crescente', 3, 500, '{"colecao": ["moldura_lua_crescente"]}')
on conflict (id) do update set ordem = excluded.ordem, preco = excluded.preco, recompensa = excluded.recompensa;

-- ---------------------------------------------------------------- apoio (fechado para todos)
-- Único lugar que mexe no saldo. Devolve o saldo novo. O update segura a linha da carteira até o fim da transação.
create or replace function public.gold_mover(p_conta uuid, p_tipo text, p_valor int, p_referencia uuid)
returns int language plpgsql volatile security definer set search_path = '' as $$
declare novo int;
begin
  insert into public.gold_carteiras (conta) values (p_conta) on conflict do nothing;
  update public.gold_carteiras set saldo = saldo + p_valor where conta = p_conta returning saldo into novo;
  insert into public.gold_extrato (conta, tipo, valor, saldo, referencia) values (p_conta, p_tipo, p_valor, novo, p_referencia);
  return novo;
end $$;

-- ---------------------------------------------------------------- jogador logado
-- Saldo, vitrine e recibos da própria conta. O jogo chama ao entrar no hub.
create or replace function public.loja_gold_ver()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  if auth.uid() is null then
    raise exception 'entre na conta' using errcode = '42501';
  end if;
  return jsonb_build_object(
    'vende_gold', (select vende_gold or testador is not distinct from auth.uid() from public.gold_config),
    'saldo', coalesce((select saldo from public.gold_carteiras where conta = auth.uid()), 0),
    'pacotes', coalesce((select jsonb_agg(jsonb_build_object('id', id, 'gold', gold, 'bonus', bonus, 'centavos', centavos) order by ordem)
      from public.gold_pacotes where ativo), '[]'::jsonb),
    'conjuntos', coalesce((select jsonb_agg(jsonb_build_object('id', id, 'preco', preco, 'recompensa', recompensa) order by ordem)
      from public.gold_conjuntos where ativo), '[]'::jsonb),
    'entregas', coalesce((select jsonb_agg(jsonb_build_object('entrega', id, 'conjunto', conjunto, 'recompensa', recompensa) order by criado_em)
      from public.gold_entregas where conta = auth.uid()), '[]'::jsonb));
end $$;

-- Compra um conjunto com Gold. Tudo numa transação: ou cobra, grava o recibo e entrega, ou não muda nada.
-- p_preco é o preço que o jogador viu: se mudou, a compra para e nada é cobrado.
create or replace function public.loja_gold_comprar(p_conjunto text, p_preco int, p_pedido uuid)
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare
  eu uuid := auth.uid();
  c public.gold_conjuntos;
  ent public.gold_entregas;
  prog jsonb;
  tenho int;
  versao_nova int;
begin
  if eu is null or p_pedido is null then
    raise exception 'entre na conta para comprar' using errcode = '42501';
  end if;
  -- uma compra por vez em cada conta: dois cliques ou dois PCs não gastam o mesmo saldo
  perform pg_advisory_xact_lock(7303, hashtext(eu::text));
  select coalesce((select saldo from public.gold_carteiras where conta = eu), 0) into tenho;

  -- pedido repetido (a resposta se perdeu na rede): devolve o mesmo recibo, sem cobrar de novo
  select * into ent from public.gold_entregas e where e.conta = eu and e.pedido = p_pedido;
  if found then
    select versao into versao_nova from public.perfis where id = eu;
    return jsonb_build_object('ok', true, 'entrega', ent.id, 'recompensa', ent.recompensa, 'versao', versao_nova, 'saldo', tenho);
  end if;

  select * into c from public.gold_conjuntos where id = p_conjunto and ativo;
  if not found then
    return jsonb_build_object('ok', false, 'motivo', 'fora_da_loja');
  end if;
  if c.preco is distinct from p_preco then
    return jsonb_build_object('ok', false, 'motivo', 'preco_mudou');
  end if;
  select coalesce(progresso, '{}'::jsonb) into prog from public.perfis where id = eu for update;
  if not found then
    return jsonb_build_object('ok', false, 'motivo', 'sem_perfil');
  end if;
  -- já comprou, ou já tem todos os itens por outro caminho: não deixa pagar por nada
  if exists (select 1 from public.gold_entregas e where e.conta = eu and e.conjunto = c.id) or not exists (
      select 1 from jsonb_array_elements_text(coalesce(c.recompensa->'colecao', '[]'::jsonb)) i
        where not coalesce(prog->'colecao', '[]'::jsonb) ? i
      union all
      select 1 from jsonb_array_elements_text(coalesce(c.recompensa->'mercado', '[]'::jsonb)) i
        where not coalesce(prog->'owned', '[]'::jsonb) ? i and not coalesce(prog->'inv', '{}'::jsonb) ? i) then
    return jsonb_build_object('ok', false, 'motivo', 'ja_tem');
  end if;
  if tenho < c.preco then
    return jsonb_build_object('ok', false, 'motivo', 'sem_saldo');
  end if;

  insert into public.gold_entregas (conta, conjunto, pedido, preco, recompensa)
    values (eu, c.id, p_pedido, c.preco, c.recompensa) returning * into ent;
  tenho := public.gold_mover(eu, 'gasto', -c.preco, ent.id);
  update public.perfis set progresso = public.codigos_aplicar(prog, ent.recompensa, ent.id), versao = versao + 1
    where id = eu returning versao into versao_nova;
  return jsonb_build_object('ok', true, 'entrega', ent.id, 'recompensa', ent.recompensa, 'versao', versao_nova, 'saldo', tenho);
end $$;

-- ---------------------------------------------------------------- servidor de pagamento (só service_role)
-- 1) abre o pedido, 2) o provedor cobra, 3) o aviso do provedor confirma ou estorna.
create or replace function public.gold_pedido_abrir(p_conta uuid, p_pacote text, p_provedor text, p_maior_ou_responsavel boolean)
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare
  p public.gold_pacotes;
  novo uuid;
begin
  if not (select vende_gold or testador is not distinct from p_conta from public.gold_config) then
    return jsonb_build_object('ok', false, 'motivo', 'fechada');
  end if;
  -- cada pedido vira uma cobrança no provedor: no máximo 10 sem pagar por hora
  if (select count(*) from public.gold_pedidos where conta = p_conta and estado = 'aberto' and criado_em > now() - interval '1 hour') >= 10 then
    return jsonb_build_object('ok', false, 'motivo', 'muitos');
  end if;
  if p_maior_ou_responsavel is not true then
    return jsonb_build_object('ok', false, 'motivo', 'precisa_responsavel');
  end if;
  select * into p from public.gold_pacotes where id = p_pacote and ativo;
  if not found then
    return jsonb_build_object('ok', false, 'motivo', 'fora_da_loja');
  end if;
  insert into public.gold_pedidos (conta, pacote, gold, centavos, provedor, maior_confirmado_em)
    values (p_conta, p.id, p.gold + p.bonus, p.centavos, p_provedor, now()) returning id into novo;
  return jsonb_build_object('ok', true, 'pedido', novo, 'centavos', p.centavos, 'gold', p.gold + p.bonus);
end $$;

-- Só credita se o valor pago é exatamente o do pedido. Aviso repetido responde ok e não credita de novo.
create or replace function public.gold_pedido_confirmar(p_pedido uuid, p_pagamento text, p_centavos int)
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare p public.gold_pedidos;
begin
  select * into p from public.gold_pedidos where id = p_pedido for update;
  if not found or coalesce(p_pagamento, '') = '' then
    return jsonb_build_object('ok', false, 'motivo', 'pedido_desconhecido');
  end if;
  if p.estado <> 'aberto' then
    return jsonb_build_object('ok', p.pagamento = p_pagamento, 'motivo', 'repetido', 'estado', p.estado);
  end if;
  if p.centavos is distinct from p_centavos then
    return jsonb_build_object('ok', false, 'motivo', 'valor_diferente');
  end if;
  if p.conta is null then
    return jsonb_build_object('ok', false, 'motivo', 'conta_apagada');
  end if;
  update public.gold_pedidos set estado = 'pago', pagamento = p_pagamento, pago_em = now() where id = p.id;
  return jsonb_build_object('ok', true, 'saldo', public.gold_mover(p.conta, 'compra', p.gold, p.id));
end $$;

-- Devolução ou contestação: tira o Gold do pedido. Se já foi gasto, o saldo fica negativo.
create or replace function public.gold_pedido_estornar(p_pedido uuid)
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare p public.gold_pedidos;
begin
  select * into p from public.gold_pedidos where id = p_pedido for update;
  if not found or p.estado = 'aberto' then
    return jsonb_build_object('ok', false, 'motivo', 'nao_pago');
  end if;
  if p.estado = 'estornado' then
    return jsonb_build_object('ok', true, 'motivo', 'repetido');
  end if;
  update public.gold_pedidos set estado = 'estornado', estornado_em = now() where id = p.id;
  if p.conta is null then
    return jsonb_build_object('ok', true, 'motivo', 'conta_apagada');
  end if;
  return jsonb_build_object('ok', true, 'saldo', public.gold_mover(p.conta, 'estorno', -p.gold, p.id));
end $$;

-- ---------------------------------------------------------------- permissões
-- O Supabase abre toda função nova para anon e authenticated: fecha tudo e reabre só o necessário.
do $$
declare f regprocedure;
begin
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace
      and (p.proname like 'gold\_%' or p.proname like 'loja\_gold\_%') loop
    execute format('revoke all on function %s from public, anon, authenticated, service_role', f);
  end loop;
end $$;
grant execute on function public.loja_gold_ver(), public.loja_gold_comprar(text, int, uuid) to authenticated;
grant execute on function public.gold_pedido_abrir(uuid, text, text, boolean), public.gold_pedido_confirmar(uuid, text, int),
  public.gold_pedido_estornar(uuid) to service_role;

notify pgrst, 'reload schema';
commit;
