-- GUILD: nome, tag, membros, cargos e convites ficam no banco, nunca no jogo.
-- NÃO RODE EM PRODUÇÃO sem o ok do dono do jogo. Depende só de public.perfis (supabase/schema.sql).
-- Pode rodar de novo. Guia: docs/GUILD.md. Prova: supabase/testes/testar_guild.py.
--
-- * Cada conta fica em uma guild só. Tag e nome são únicos, sem diferenciar maiúsculas.
-- * O jogador não lê nem escreve nas tabelas: só alcança as funções guild_* do fim do arquivo.
-- * Líder faz tudo. Oficial convida e expulsa membro comum. Membro só vê e sai.
-- * Líder que sai passa a guild ao oficial mais antigo (ou ao membro mais antigo). Vazia, ela some.
begin;

create table if not exists public.guilds (
  id uuid primary key default gen_random_uuid(),
  nome text not null check (char_length(nome) between 3 and 24 and nome ~ '^[[:alnum:]]+( [[:alnum:]]+)*$'),
  tag text not null unique check (tag ~ '^[A-Z0-9]{2,5}$'),
  criada_em timestamptz not null default now()
);
create unique index if not exists guilds_nome_unico on public.guilds (lower(nome));

create table if not exists public.guild_membros (
  conta uuid primary key references public.perfis (id) on delete cascade,
  guild uuid not null references public.guilds (id) on delete cascade,
  cargo text not null default 'membro' check (cargo in ('lider', 'oficial', 'membro')),
  entrou_em timestamptz not null default clock_timestamp()
);
create index if not exists guild_membros_guild on public.guild_membros (guild);
create unique index if not exists guild_um_lider on public.guild_membros (guild) where cargo = 'lider';

create table if not exists public.guild_convites (
  guild uuid not null references public.guilds (id) on delete cascade,
  conta uuid not null references public.perfis (id) on delete cascade,
  de uuid references public.perfis (id) on delete set null,
  criado_em timestamptz not null default clock_timestamp(),
  primary key (guild, conta)
);
create index if not exists guild_convites_conta on public.guild_convites (conta);

-- Tags que ninguém pega. "para" = nome da única conta que pode usar (vazio = ninguém).
create table if not exists public.guild_tags_reservadas (
  tag text primary key check (tag ~ '^[A-Z0-9]{2,5}$'),
  para text not null default ''
);
insert into public.guild_tags_reservadas (tag, para) values
  ('AOA', 'Saint'), ('ADM', ''), ('ADMIN', ''), ('GM', ''), ('MOD', ''), ('BOT', ''), ('STAFF', '')
  on conflict do nothing;

alter table public.guilds enable row level security;
alter table public.guild_membros enable row level security;
alter table public.guild_convites enable row level security;
alter table public.guild_tags_reservadas enable row level security;
revoke all on public.guilds, public.guild_membros, public.guild_convites, public.guild_tags_reservadas from public, anon, authenticated;

-- ---------------------------------------------------------------- funções internas
create or replace function public.guild_nao(p_motivo text) returns jsonb
language sql immutable set search_path = public as $$ select jsonb_build_object('ok', false, 'motivo', p_motivo) $$;

-- Trava a guild de quem chama até o fim do pedido: dois cliques ao mesmo tempo não furam o limite
-- nem deixam a guild sem líder.
create or replace function public.guild_travar(p_conta uuid) returns public.guild_membros
language plpgsql security definer set search_path = public as $$
declare m public.guild_membros;
begin
  perform 1 from guilds where id = (select guild from guild_membros where conta = p_conta) for update;
  select * into m from guild_membros where conta = p_conta;
  return m;
end $$;

-- Conta que apaga o perfil também não pode deixar guild sem líder nem guild vazia.
create or replace function public.guild_suceder() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if not exists (select 1 from guild_membros where guild = old.guild) then
    delete from guilds where id = old.guild;
  elsif old.cargo = 'lider' and not exists (select 1 from guild_membros where guild = old.guild and cargo = 'lider') then
    update guild_membros set cargo = 'lider' where conta = (
      select conta from guild_membros where guild = old.guild
      order by (cargo = 'oficial') desc, entrou_em, conta limit 1);
  end if;
  return null;
end $$;
drop trigger if exists guild_saiu on public.guild_membros;
create trigger guild_saiu after delete on public.guild_membros
  for each row execute function public.guild_suceder();

-- ---------------------------------------------------------------- o que o jogo chama
-- Minha guild com os membros, ou os convites que recebi.
create or replace function public.guild_ver() returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare eu guild_membros; g guilds;
begin
  select * into eu from guild_membros where conta = auth.uid();
  if eu.conta is null then
    return jsonb_build_object('ok', true, 'guild', null, 'cargo', '', 'convites', (
      select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'nome', x.nome, 'tag', x.tag, 'de', coalesce(p.nome, '')) order by c.criado_em desc), '[]')
      from guild_convites c join guilds x on x.id = c.guild left join perfis p on p.id = c.de
      where c.conta = auth.uid()));
  end if;
  select * into g from guilds where id = eu.guild;
  return jsonb_build_object('ok', true, 'cargo', eu.cargo, 'convites', '[]'::jsonb,
    'guild', jsonb_build_object('id', g.id, 'nome', g.nome, 'tag', g.tag),
    'membros', (select jsonb_agg(jsonb_build_object('conta', m.conta, 'nome', p.nome, 'cargo', m.cargo)
        order by array_position(array['lider', 'oficial', 'membro'], m.cargo), m.entrou_em)
      from guild_membros m join perfis p on p.id = m.conta where m.guild = g.id),
    'enviados', case when eu.cargo = 'membro' then '[]'::jsonb else (
      select coalesce(jsonb_agg(jsonb_build_object('conta', c.conta, 'nome', p.nome) order by c.criado_em), '[]')
      from guild_convites c join perfis p on p.id = c.conta where c.guild = g.id) end);
end $$;

create or replace function public.guild_criar(p_nome text, p_tag text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare v_nome text := regexp_replace(trim(coalesce(p_nome, '')), '\s+', ' ', 'g');
  v_tag text := upper(trim(coalesce(p_tag, ''))); v_id uuid; v_qual text;
begin
  if not exists (select 1 from perfis where id = auth.uid()) then return guild_nao('sem_conta'); end if;
  if v_tag !~ '^[A-Z0-9]{2,5}$' then return guild_nao('tag_invalida'); end if;
  if char_length(v_nome) not between 3 and 24 or v_nome !~ '^[[:alnum:]]+( [[:alnum:]]+)*$' then return guild_nao('nome_invalido'); end if;
  if exists (select 1 from guild_membros where conta = auth.uid()) then return guild_nao('ja_tem_guild'); end if;
  if exists (select 1 from guild_tags_reservadas r where r.tag = v_tag and not exists (
      select 1 from perfis p where p.id = auth.uid() and lower(p.nome) = lower(r.para))) then
    return guild_nao('tag_em_uso');
  end if;
  begin
    insert into guilds (nome, tag) values (v_nome, v_tag) returning id into v_id;
    insert into guild_membros (conta, guild, cargo) values (auth.uid(), v_id, 'lider');
  exception when unique_violation then
    get stacked diagnostics v_qual = constraint_name;
    return guild_nao(case v_qual when 'guilds_tag_key' then 'tag_em_uso' when 'guilds_nome_unico' then 'nome_em_uso' else 'ja_tem_guild' end);
  end;
  delete from guild_convites where conta = auth.uid();
  return guild_ver();
end $$;

create or replace function public.guild_convidar(p_nome text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare eu guild_membros := guild_travar(auth.uid()); alvo uuid;
begin
  if eu.conta is null then return guild_nao('sem_guild'); end if;
  if eu.cargo = 'membro' then return guild_nao('sem_permissao'); end if;
  select id into alvo from perfis where lower(nome) = lower(trim(coalesce(p_nome, '')));
  if alvo is null then return guild_nao('jogador_nao_existe'); end if;
  if exists (select 1 from guild_membros where conta = alvo) then return guild_nao('jogador_tem_guild'); end if;
  if (select count(*) from guild_membros where guild = eu.guild) >= 50 then return guild_nao('guild_cheia'); end if;
  if (select count(*) from guild_convites where guild = eu.guild) >= 50 then return guild_nao('muitos_convites'); end if;
  insert into guild_convites (guild, conta, de) values (eu.guild, alvo, auth.uid()) on conflict do nothing;
  return guild_ver();
end $$;

create or replace function public.guild_cancelar_convite(p_conta uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
declare eu guild_membros := guild_travar(auth.uid());
begin
  if eu.conta is null then return guild_nao('sem_guild'); end if;
  if eu.cargo = 'membro' then return guild_nao('sem_permissao'); end if;
  delete from guild_convites where guild = eu.guild and conta = p_conta;
  return guild_ver();
end $$;

create or replace function public.guild_responder(p_guild uuid, p_aceitar boolean) returns jsonb
language plpgsql security definer set search_path = public as $$
begin
  perform 1 from guilds where id = p_guild for update;
  if not exists (select 1 from guild_convites where guild = p_guild and conta = auth.uid()) then
    return guild_nao('convite_nao_existe');
  end if;
  if p_aceitar is true then
    if exists (select 1 from guild_membros where conta = auth.uid()) then return guild_nao('ja_tem_guild'); end if;
    if (select count(*) from guild_membros where guild = p_guild) >= 50 then return guild_nao('guild_cheia'); end if;
    begin
      insert into guild_membros (conta, guild) values (auth.uid(), p_guild);
    exception when unique_violation then return guild_nao('ja_tem_guild');
    end;
    delete from guild_convites where conta = auth.uid();
  else
    delete from guild_convites where guild = p_guild and conta = auth.uid();
  end if;
  return guild_ver();
end $$;

create or replace function public.guild_sair() returns jsonb
language plpgsql security definer set search_path = public as $$
declare eu guild_membros := guild_travar(auth.uid());
begin
  if eu.conta is null then return guild_nao('sem_guild'); end if;
  delete from guild_membros where conta = auth.uid();     -- o gatilho guild_saiu escolhe o novo líder
  return guild_ver();
end $$;

create or replace function public.guild_expulsar(p_conta uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
declare eu guild_membros := guild_travar(auth.uid()); alvo guild_membros;
begin
  if eu.conta is null then return guild_nao('sem_guild'); end if;
  select * into alvo from guild_membros where conta = p_conta and guild = eu.guild;
  if alvo.conta is null then return guild_nao('jogador_nao_existe'); end if;
  if not ((eu.cargo = 'lider' and alvo.cargo <> 'lider') or (eu.cargo = 'oficial' and alvo.cargo = 'membro')) then
    return guild_nao('sem_permissao');
  end if;
  delete from guild_membros where conta = p_conta;
  return guild_ver();
end $$;

-- Só o líder. Cargo "lider" passa a liderança, e quem passou vira oficial.
create or replace function public.guild_cargo(p_conta uuid, p_cargo text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare eu guild_membros := guild_travar(auth.uid());
begin
  if eu.conta is null then return guild_nao('sem_guild'); end if;
  if eu.cargo <> 'lider' or p_conta = auth.uid() then return guild_nao('sem_permissao'); end if;
  if p_cargo is null or p_cargo not in ('lider', 'oficial', 'membro') then return guild_nao('cargo_invalido'); end if;
  if not exists (select 1 from guild_membros where conta = p_conta and guild = eu.guild) then return guild_nao('jogador_nao_existe'); end if;
  if p_cargo = 'lider' then update guild_membros set cargo = 'oficial' where conta = auth.uid(); end if;
  update guild_membros set cargo = p_cargo where conta = p_conta;
  return guild_ver();
end $$;

-- ---------------------------------------------------------------- permissões
revoke all on function public.guild_nao(text), public.guild_travar(uuid), public.guild_suceder(), public.guild_ver(),
  public.guild_criar(text, text), public.guild_convidar(text), public.guild_cancelar_convite(uuid),
  public.guild_responder(uuid, boolean), public.guild_sair(), public.guild_expulsar(uuid), public.guild_cargo(uuid, text)
  from public, anon, authenticated;
grant execute on function public.guild_ver(), public.guild_criar(text, text), public.guild_convidar(text),
  public.guild_cancelar_convite(uuid), public.guild_responder(uuid, boolean), public.guild_sair(),
  public.guild_expulsar(uuid), public.guild_cargo(uuid, text) to authenticated;
commit;
