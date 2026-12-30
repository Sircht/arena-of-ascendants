-- CÓDIGOS PROMOCIONAIS: quem decide se um código vale é o banco, nunca o jogo.
-- Rode este arquivo inteiro no SQL Editor, depois de supabase/schema.sql. Pode rodar de novo.
-- Explicação completa: docs/CODIGOS_PROMOCIONAIS.md. Prova: supabase/testes/testar_codigos.py.
--
-- * Do código só fica o HMAC-SHA256 com um pepper. O pepper nasce aqui, sorteado pelo próprio
--   banco, e mora no Vault do Supabase: ninguém precisa copiar, ver ou guardar esse valor.
--   Se ele for apagado do Vault, os códigos ainda não usados deixam de valer.
-- * O jogador só alcança duas funções: resgatar_codigo e minhas_entregas_codigo.
-- * As funções codigos_admin_* só aceitam a chave secreta do projeto (service_role).
begin;

create schema if not exists extensions;
create extension if not exists pgcrypto with schema extensions;
create schema if not exists vault;
create extension if not exists supabase_vault with schema vault;

do $$
begin
  if to_regprocedure('extensions.hmac(bytea,bytea,text)') is null then
    raise exception 'pgcrypto não está no schema extensions. Em Database > Extensions, desligue e ligue o pgcrypto no schema extensions.';
  end if;
  if not exists (select 1 from vault.secrets where name = 'codigos_promocionais_pepper') then
    perform vault.create_secret(encode(extensions.gen_random_bytes(32), 'hex'), 'codigos_promocionais_pepper',
      'Pepper do hash dos códigos promocionais. Apagar ou trocar invalida os códigos não usados.');
  end if;
end $$;

-- ---------------------------------------------------------------- tabelas
create table if not exists public.codigos_lotes (
  id uuid primary key default gen_random_uuid(),
  nome text not null check (char_length(nome) between 1 and 60),
  recompensa jsonb not null,
  expira_em timestamptz,
  criado_em timestamptz not null default now()
);
create unique index if not exists codigos_lotes_nome on public.codigos_lotes (lower(nome));

create table if not exists public.codigos_promocionais (
  id uuid primary key default gen_random_uuid(),
  lote_id uuid not null references public.codigos_lotes (id),
  numero int not null,                       -- posição no lote, para achar o código sem guardar o texto
  hash bytea not null unique check (octet_length(hash) = 32),
  criado_em timestamptz not null default now(),
  revogado_em timestamptz,
  usado_em timestamptz,
  usado_por uuid references auth.users (id) on delete set null,
  unique (lote_id, numero)
);

-- Recibo de cada resgate. codigo_id único: um código nunca paga duas vezes, nem por engano no código.
create table if not exists public.codigos_entregas (
  id uuid primary key default gen_random_uuid(),
  codigo_id uuid not null unique references public.codigos_promocionais (id),
  conta uuid not null references auth.users (id) on delete cascade,
  pedido uuid not null,                      -- número do pedido do jogo: repetir o pedido devolve este recibo
  recompensa jsonb not null,
  criado_em timestamptz not null default now(),
  unique (conta, pedido)
);

-- Tentativas dos últimos 30 dias. Nunca guarda o texto digitado nem o IP aberto.
create table if not exists public.codigos_tentativas (
  id bigint generated always as identity primary key,
  conta uuid not null references auth.users (id) on delete cascade,
  ip_hash bytea,
  resultado text not null check (resultado in ('resgatado', 'ja_seu', 'inexistente', 'usado', 'expirado', 'revogado', 'bloqueado')),
  criado_em timestamptz not null default now()
);
create index if not exists codigos_tentativas_conta on public.codigos_tentativas (conta, criado_em desc);
create index if not exists codigos_tentativas_ip on public.codigos_tentativas (ip_hash, criado_em desc);
create index if not exists codigos_tentativas_data on public.codigos_tentativas (criado_em);

-- RLS ligada e nenhuma política: pela API ninguém lê nem escreve nestas tabelas.
alter table public.codigos_lotes enable row level security;
alter table public.codigos_promocionais enable row level security;
alter table public.codigos_entregas enable row level security;
alter table public.codigos_tentativas enable row level security;
revoke all on public.codigos_lotes, public.codigos_promocionais, public.codigos_entregas, public.codigos_tentativas
  from public, anon, authenticated, service_role;

-- ---------------------------------------------------------------- apoio (fechado para todos)
create or replace function public.codigos_hmac(p_texto text)
returns bytea language sql stable security definer set search_path = '' as $$
  select extensions.hmac(convert_to(p_texto, 'utf8'), convert_to(decrypted_secret, 'utf8'), 'sha256')
  from vault.decrypted_secrets where name = 'codigos_promocionais_pepper';
$$;

-- Tira traço e espaço e ignora maiúscula. B, S e Z não existem nos códigos: quem leu errado digitou 8, 5 ou 2.
create or replace function public.codigos_normalizar(p_codigo text)
returns text language sql immutable set search_path = '' as $$
  select translate(regexp_replace(upper(left(coalesce(p_codigo, ''), 64)), '[^0-9A-Z]', '', 'g'), 'BSZ', '852');
$$;

-- 16 letras sorteadas entre 27 (uns 76 bits). Sem 0, 1, B, I, L, O, S, U e Z, que confundem na leitura.
create or replace function public.codigos_sortear()
returns text language plpgsql volatile set search_path = '' as $$
declare
  letras constant text := '23456789ACDEFGHJKMNPQRTVWXY';
  saida text := '';
  sorte int;
begin
  while length(saida) < 16 loop
    sorte := get_byte(extensions.gen_random_bytes(1), 0);
    continue when sorte >= 243;              -- 243 = 27 x 9: descarta a sobra para nenhuma letra sair mais
    saida := saida || substr(letras, sorte % 27 + 1, 1);
  end loop;
  return saida;
end $$;

-- Quanto falta para poder tentar de novo, em segundos (0 = liberado). Conta os erros de 24 horas.
create or replace function public.codigos_espera(p_erros bigint, p_ultimo timestamptz, p_por_ip boolean)
returns int language sql stable set search_path = '' as $$
  select greatest(0, ceil(extract(epoch from p_ultimo + case
    when p_por_ip then case when p_erros >= 100 then interval '24 hours' when p_erros >= 60 then interval '2 hours'
                            when p_erros >= 30 then interval '15 minutes' else interval '0' end
    else case when p_erros >= 20 then interval '24 hours' when p_erros >= 15 then interval '1 hour'
              when p_erros >= 10 then interval '15 minutes' when p_erros >= 5 then interval '1 minute' else interval '0' end
    end - clock_timestamp())))::int;
$$;

-- Recompensa aceita: ouro (1 a 100000), ids da Coleção, ids do Mercado e a mensagem do presente
-- (texto curto que o jogador lê ao resgatar; nunca entra no progresso). Mais nada.
create or replace function public.codigos_recompensa_valida(r jsonb)
returns boolean language plpgsql immutable set search_path = '' as $$
declare campo text;
begin
  if r is null or jsonb_typeof(r) <> 'object' or r = '{}'::jsonb or (r - array['ouro', 'colecao', 'mercado', 'mensagem']) <> '{}'::jsonb
     or not (r ?| array['ouro', 'colecao', 'mercado']) then
    return false;
  end if;
  if r ? 'mensagem' and (jsonb_typeof(r->'mensagem') <> 'string'
      or char_length(trim(r->>'mensagem')) not between 1 and 200) then
    return false;
  end if;
  if r ? 'ouro' and (jsonb_typeof(r->'ouro') <> 'number' or (r->>'ouro') !~ '^[1-9][0-9]{0,5}$' or (r->>'ouro')::int > 100000) then
    return false;
  end if;
  foreach campo in array array['colecao', 'mercado'] loop
    if r ? campo then
      if jsonb_typeof(r->campo) <> 'array' or jsonb_array_length(r->campo) not between 1 and 300 then
        return false;
      end if;
      if exists (select 1 from jsonb_array_elements(r->campo) e where jsonb_typeof(e) <> 'string' or (e #>> '{}') !~ '^[a-z0-9_]{1,64}$') then
        return false;
      end if;
    end if;
  end loop;
  return true;
end $$;

-- Põe a recompensa no progresso da conta, nos mesmos campos que o jogo lê (gold, colecao, inv, owned).
create or replace function public.codigos_aplicar(p jsonb, r jsonb, p_entrega uuid)
returns jsonb language plpgsql stable set search_path = '' as $$
declare
  id text;
  colecao jsonb := case when jsonb_typeof(p->'colecao') = 'array' then p->'colecao' else '[]'::jsonb end;
  feitas jsonb := case when jsonb_typeof(p->'entregas_codigo') = 'array' then p->'entregas_codigo' else '[]'::jsonb end;
  inv jsonb := p->'inv';
begin
  if r ? 'ouro' then
    p := p || jsonb_build_object('gold', coalesce(floor((p->>'gold')::numeric), 0) + (r->>'ouro')::int);
  end if;
  for id in select jsonb_array_elements_text(coalesce(r->'colecao', '[]'::jsonb)) loop
    if not colecao ? id then
      colecao := colecao || to_jsonb(id);
    end if;
  end loop;
  p := p || jsonb_build_object('colecao', colecao, 'entregas_codigo', feitas || to_jsonb(p_entrega));
  if r ? 'mercado' then
    if inv is null or jsonb_typeof(inv) <> 'object' then     -- conta antiga: só tinha a lista owned
      select coalesce(jsonb_object_agg(x, 1), '{}'::jsonb) into inv
      from jsonb_array_elements_text(case when jsonb_typeof(p->'owned') = 'array' then p->'owned' else '[]'::jsonb end) x;
    end if;
    for id in select jsonb_array_elements_text(r->'mercado') loop
      inv := inv || jsonb_build_object(id, coalesce((inv->>id)::numeric, 0) + 1);
    end loop;
    p := p || jsonb_build_object('inv', inv, 'owned', (select jsonb_agg(k) from jsonb_object_keys(inv) k));
  end if;
  return p;
end $$;

-- ---------------------------------------------------------------- resgate (jogador logado)
-- Tudo numa transação: ou consome o código, grava o recibo e entrega o prêmio, ou não muda nada.
-- Inexistente, expirado, revogado e usado por outra conta dão a MESMA resposta ("invalido").
create or replace function public.resgatar_codigo(p_codigo text, p_pedido uuid)
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare
  eu uuid := auth.uid();
  cab json := nullif(current_setting('request.headers', true), '')::json;
  ip text := coalesce(cab->>'cf-connecting-ip', nullif(trim(split_part(cab->>'x-forwarded-for', ',', 1)), ''));
  ip_h bytea;
  erros bigint;
  ultimo timestamptz;
  espera int;
  cod public.codigos_promocionais;
  lote public.codigos_lotes;
  ent public.codigos_entregas;
  prog jsonb;
  versao_nova int;
  situacao text;
begin
  if eu is null or p_pedido is null then
    raise exception 'entre na conta para resgatar' using errcode = '42501';
  end if;
  -- uma tentativa por vez em cada conta e em cada IP: pedidos em paralelo não furam o limite
  perform pg_advisory_xact_lock(7301, hashtext(eu::text));
  if ip is not null then
    ip_h := public.codigos_hmac('ip:' || ip);
    perform pg_advisory_xact_lock(7302, hashtext(encode(ip_h, 'hex')));
  end if;

  -- pedido repetido (a resposta se perdeu na rede): devolve o mesmo recibo, sem pagar de novo
  select * into ent from public.codigos_entregas e where e.conta = eu and e.pedido = p_pedido;
  if found then
    select versao into versao_nova from public.perfis where id = eu;
    return jsonb_build_object('ok', true, 'entrega', ent.id, 'recompensa', ent.recompensa, 'versao', versao_nova);
  end if;

  select count(*), max(t.criado_em) into erros, ultimo from public.codigos_tentativas t
    where t.conta = eu and t.criado_em > now() - interval '24 hours'
      and t.resultado in ('inexistente', 'usado', 'expirado', 'revogado');
  espera := coalesce(public.codigos_espera(erros, ultimo, false), 0);
  if ip_h is not null then
    select count(*), max(t.criado_em) into erros, ultimo from public.codigos_tentativas t
      where t.ip_hash = ip_h and t.criado_em > now() - interval '24 hours'
        and t.resultado in ('inexistente', 'usado', 'expirado', 'revogado');
    espera := greatest(espera, coalesce(public.codigos_espera(erros, ultimo, true), 0));
  end if;
  if espera > 0 then
    -- no máximo um registro de bloqueio por minuto, para o próprio bloqueio não encher a tabela
    if not exists (select 1 from public.codigos_tentativas t where t.conta = eu and t.resultado = 'bloqueado'
                   and t.criado_em > now() - interval '1 minute') then
      insert into public.codigos_tentativas (conta, ip_hash, resultado) values (eu, ip_h, 'bloqueado');
    end if;
    return jsonb_build_object('ok', false, 'motivo', 'bloqueado', 'espera_s', espera);
  end if;

  delete from public.codigos_tentativas where criado_em < now() - interval '30 days';

  -- "for update" segura a linha do código: dois resgates juntos entram em fila e só o primeiro ganha
  select * into cod from public.codigos_promocionais c
    where c.hash = public.codigos_hmac(public.codigos_normalizar(p_codigo)) for update;
  if found then
    select * into lote from public.codigos_lotes l where l.id = cod.lote_id;
  end if;
  situacao := case
    when cod.id is null then 'inexistente'
    when cod.usado_por = eu then 'ja_seu'
    when cod.usado_em is not null then 'usado'
    when cod.revogado_em is not null then 'revogado'
    when lote.expira_em is not null and lote.expira_em <= clock_timestamp() then 'expirado'
    else 'resgatado' end;
  if situacao = 'resgatado' then
    select progresso into prog from public.perfis where id = eu for update;
    if not found then
      return jsonb_build_object('ok', false, 'motivo', 'sem_perfil');
    end if;
  end if;
  insert into public.codigos_tentativas (conta, ip_hash, resultado) values (eu, ip_h, situacao);
  if situacao = 'ja_seu' then
    return jsonb_build_object('ok', false, 'motivo', 'ja_seu');
  elsif situacao <> 'resgatado' then
    return jsonb_build_object('ok', false, 'motivo', 'invalido');
  end if;

  update public.codigos_promocionais set usado_em = now(), usado_por = eu where id = cod.id;
  insert into public.codigos_entregas (codigo_id, conta, pedido, recompensa)
    values (cod.id, eu, p_pedido, lote.recompensa) returning * into ent;
  update public.perfis set progresso = public.codigos_aplicar(coalesce(prog, '{}'::jsonb), ent.recompensa, ent.id), versao = versao + 1
    where id = eu returning versao into versao_nova;
  return jsonb_build_object('ok', true, 'entrega', ent.id, 'recompensa', ent.recompensa, 'versao', versao_nova);
end $$;

-- Recibos da própria conta: o jogo confere ao entrar no hub e repõe o que faltar neste PC.
create or replace function public.minhas_entregas_codigo()
returns jsonb language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('entrega', e.id, 'recompensa', e.recompensa) order by e.criado_em), '[]'::jsonb)
  from public.codigos_entregas e where e.conta = auth.uid();
$$;

-- ---------------------------------------------------------------- administração (só service_role)
-- Gera um lote. O texto dos códigos sai nesta resposta e nunca mais: o banco só guarda o hash.
create or replace function public.codigos_admin_gerar(p_nome text, p_recompensa jsonb, p_quantidade int, p_expira_em timestamptz)
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare
  novo uuid;
  texto text;
  lista jsonb := '[]'::jsonb;
begin
  if not public.codigos_recompensa_valida(p_recompensa) then
    raise exception 'recompensa inválida' using errcode = '22023';
  end if;
  if p_quantidade is null or p_quantidade not between 1 and 1000 then
    raise exception 'quantidade deve ser de 1 a 1000' using errcode = '22023';
  end if;
  if p_expira_em is not null and p_expira_em <= now() then
    raise exception 'a validade já passou' using errcode = '22023';
  end if;
  if coalesce(trim(p_nome), '') = '' or exists (select 1 from public.codigos_lotes where lower(nome) = lower(trim(p_nome))) then
    raise exception 'dê ao lote um nome que ainda não existe' using errcode = '22023';
  end if;
  insert into public.codigos_lotes (nome, recompensa, expira_em) values (trim(p_nome), p_recompensa, p_expira_em) returning id into novo;
  for i in 1..p_quantidade loop
    texto := public.codigos_sortear();
    insert into public.codigos_promocionais (lote_id, numero, hash) values (novo, i, public.codigos_hmac(texto));
    lista := lista || jsonb_build_object('numero', i, 'codigo',
      substr(texto, 1, 4) || '-' || substr(texto, 5, 4) || '-' || substr(texto, 9, 4) || '-' || substr(texto, 13, 4));
  end loop;
  return jsonb_build_object('lote', novo, 'codigos', lista);
end $$;

create or replace function public.codigos_admin_listar(p_lote uuid)
returns jsonb language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('numero', c.numero, 'usado_em', c.usado_em, 'conta', p.nome,
    'estado', case when c.usado_em is not null then 'usado' when c.revogado_em is not null then 'revogado'
                   when l.expira_em <= now() then 'expirado' else 'nao_usado' end) order by c.numero), '[]'::jsonb)
  from public.codigos_promocionais c join public.codigos_lotes l on l.id = c.lote_id
  left join public.perfis p on p.id = c.usado_por where c.lote_id = p_lote;
$$;

create or replace function public.codigos_admin_lotes()
returns jsonb language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(to_jsonb(x) order by x.criado_em desc), '[]'::jsonb) from (
    select l.id as lote, l.nome, l.recompensa, l.expira_em, l.criado_em, count(c.id) as total,
      count(*) filter (where c.usado_em is not null) as usado,
      count(*) filter (where c.usado_em is null and c.revogado_em is not null) as revogado,
      count(*) filter (where c.usado_em is null and c.revogado_em is null and l.expira_em <= now()) as expirado,
      count(*) filter (where c.usado_em is null and c.revogado_em is null and (l.expira_em is null or l.expira_em > now())) as nao_usado
    from public.codigos_lotes l join public.codigos_promocionais c on c.lote_id = l.id group by l.id) x;
$$;

-- Revoga um código pelo número, ou o lote inteiro sem número. Código já usado fica como está.
create or replace function public.codigos_admin_revogar(p_lote uuid, p_numero int default null)
returns int language plpgsql volatile security definer set search_path = '' as $$
declare n int;
begin
  update public.codigos_promocionais set revogado_em = now()
    where lote_id = p_lote and (p_numero is null or numero = p_numero) and usado_em is null and revogado_em is null;
  get diagnostics n = row_count;
  return n;
end $$;

-- ---------------------------------------------------------------- permissões
-- O Supabase abre toda função nova para anon e authenticated: fecha tudo e reabre só o necessário.
do $$
declare f regprocedure;
begin
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace
      and (p.proname like 'codigos\_%' or p.proname in ('resgatar_codigo', 'minhas_entregas_codigo')) loop
    execute format('revoke all on function %s from public, anon, authenticated, service_role', f);
  end loop;
end $$;
grant execute on function public.resgatar_codigo(text, uuid), public.minhas_entregas_codigo() to authenticated;
grant execute on function public.codigos_admin_gerar(text, jsonb, int, timestamptz), public.codigos_admin_lotes(),
  public.codigos_admin_listar(uuid), public.codigos_admin_revogar(uuid, int) to service_role;

notify pgrst, 'reload schema';
commit;
