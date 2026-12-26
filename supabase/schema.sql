-- Arena of Ascendants: conta online no Supabase.
-- Rode este arquivo inteiro no SQL Editor do projeto. Ele é idempotente:
-- pode rodar de novo para alinhar um projeto que já tem as tabelas.
-- Ele cria/alinhar perfis com nome único de verdade, progresso, inventario,
-- ranking, a view pública ranking_publico, RLS ligado e a função que a
-- tela de cadastro usa para perguntar se o nome está livre.
-- Nenhum segredo fica aqui. A chave que vai no jogo é a publishable/anon,
-- que é pública: quem protege os dados são as políticas RLS abaixo.

create extension if not exists pgcrypto;

create table if not exists public.perfis (
  id uuid primary key references auth.users (id) on delete cascade,
  nome text not null,
  titulo text not null default '',
  progresso jsonb not null default '{}'::jsonb,
  versao integer not null default 1,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now(),
  constraint perfis_nome_formato check (nome ~ '^[[:alnum:]_-]{3,16}$'),
  constraint perfis_nome_nao_reservado check (
    lower(nome) not in ('admin', 'administrador', 'moderador', 'gm', 'sistema', 'bot', 'voce', 'you')
  ),
  constraint perfis_progresso_tamanho check (pg_column_size(progresso) <= 262144)
);

-- O coração do nome único: "Saint", "saint" e "SAINT" são o mesmo nome.
-- Se dois jogadores tentarem ao mesmo tempo, o banco aceita um e recusa o
-- outro com erro 23505, que o cliente traduz para "nome já está em uso".
create unique index if not exists perfis_nome_unico
  on public.perfis (lower(nome));

create or replace function public.perfis_tocar_atualizado()
returns trigger
language plpgsql
as $$
begin
  new.atualizado_em = now();
  return new;
end;
$$;

drop trigger if exists perfis_atualizado on public.perfis;
create trigger perfis_atualizado
  before update on public.perfis
  for each row execute function public.perfis_tocar_atualizado();

-- RLS: cada jogador só enxerga e só mexe na própria linha.
alter table public.perfis enable row level security;

drop policy if exists "perfil proprio leitura" on public.perfis;
create policy "perfil proprio leitura"
  on public.perfis for select
  to authenticated
  using (auth.uid() = id);

drop policy if exists "perfil proprio criacao" on public.perfis;
create policy "perfil proprio criacao"
  on public.perfis for insert
  to authenticated
  with check (auth.uid() = id);

drop policy if exists "perfil proprio atualizacao" on public.perfis;
create policy "perfil proprio atualizacao"
  on public.perfis for update
  to authenticated
  using (auth.uid() = id)
  with check (auth.uid() = id);

-- Sem política de delete de propósito: apagar conta é ação de suporte,
-- feita no painel, nunca pelo cliente do jogo.

-- A tela de cadastro pergunta se o nome está livre sem enxergar perfil alheio.
-- security definer só para contar existência; devolve apenas true/false.
create or replace function public.nome_disponivel(p_nome text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select not exists (
    select 1 from public.perfis where lower(nome) = lower(trim(p_nome))
  );
$$;

revoke all on function public.nome_disponivel(text) from public;
grant execute on function public.nome_disponivel(text) to anon, authenticated;

-- ---------------------------------------------------------------- alinhamento
-- Se perfis já existia sem alguma coluna do cliente, ela entra agora.
alter table public.perfis add column if not exists titulo text not null default '';
alter table public.perfis add column if not exists progresso jsonb not null default '{}'::jsonb;
alter table public.perfis add column if not exists versao integer not null default 1;
alter table public.perfis add column if not exists criado_em timestamptz not null default now();
alter table public.perfis add column if not exists atualizado_em timestamptz not null default now();

-- Espelho consultável do progresso inteiro (a fonte com versão é perfis).
create table if not exists public.progresso (
  id uuid primary key references auth.users (id) on delete cascade,
  dados jsonb not null default '{}'::jsonb,
  versao integer not null default 1,
  atualizado_em timestamptz not null default now()
);
alter table public.progresso add column if not exists dados jsonb not null default '{}'::jsonb;
alter table public.progresso add column if not exists versao integer not null default 1;
alter table public.progresso add column if not exists atualizado_em timestamptz not null default now();

-- Inventário: itens possuídos (owned), equipados (equip) e ouro (gold).
create table if not exists public.inventario (
  id uuid primary key references auth.users (id) on delete cascade,
  itens jsonb not null default '[]'::jsonb,
  equipado jsonb not null default '{}'::jsonb,
  ouro integer not null default 0,
  atualizado_em timestamptz not null default now()
);
alter table public.inventario add column if not exists itens jsonb not null default '[]'::jsonb;
alter table public.inventario add column if not exists equipado jsonb not null default '{}'::jsonb;
alter table public.inventario add column if not exists ouro integer not null default 0;
alter table public.inventario add column if not exists atualizado_em timestamptz not null default now();

-- Ranking: só os números que a view pública expõe, junto do nome.
create table if not exists public.ranking (
  id uuid primary key references auth.users (id) on delete cascade,
  nome text not null default '',
  xp integer not null default 0,
  vitorias integer not null default 0,
  partidas integer not null default 0,
  abates integer not null default 0,
  atualizado_em timestamptz not null default now()
);
alter table public.ranking add column if not exists nome text not null default '';
alter table public.ranking add column if not exists xp integer not null default 0;
alter table public.ranking add column if not exists vitorias integer not null default 0;
alter table public.ranking add column if not exists partidas integer not null default 0;
alter table public.ranking add column if not exists abates integer not null default 0;
alter table public.ranking add column if not exists atualizado_em timestamptz not null default now();

-- atualizado_em automático nas três tabelas de espelho.
drop trigger if exists progresso_atualizado on public.progresso;
create trigger progresso_atualizado before update on public.progresso
  for each row execute function public.perfis_tocar_atualizado();
drop trigger if exists inventario_atualizado on public.inventario;
create trigger inventario_atualizado before update on public.inventario
  for each row execute function public.perfis_tocar_atualizado();
drop trigger if exists ranking_atualizado on public.ranking;
create trigger ranking_atualizado before update on public.ranking
  for each row execute function public.perfis_tocar_atualizado();

-- RLS do espelho: cada jogador só lê e só escreve a própria linha.
-- Sem política de delete, igual a perfis.
alter table public.progresso enable row level security;
alter table public.inventario enable row level security;
alter table public.ranking enable row level security;

drop policy if exists "progresso proprio leitura" on public.progresso;
create policy "progresso proprio leitura" on public.progresso
  for select to authenticated using (auth.uid() = id);
drop policy if exists "progresso proprio criacao" on public.progresso;
create policy "progresso proprio criacao" on public.progresso
  for insert to authenticated with check (auth.uid() = id);
drop policy if exists "progresso proprio atualizacao" on public.progresso;
create policy "progresso proprio atualizacao" on public.progresso
  for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);

drop policy if exists "inventario proprio leitura" on public.inventario;
create policy "inventario proprio leitura" on public.inventario
  for select to authenticated using (auth.uid() = id);
drop policy if exists "inventario proprio criacao" on public.inventario;
create policy "inventario proprio criacao" on public.inventario
  for insert to authenticated with check (auth.uid() = id);
drop policy if exists "inventario proprio atualizacao" on public.inventario;
create policy "inventario proprio atualizacao" on public.inventario
  for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);

drop policy if exists "ranking proprio leitura" on public.ranking;
create policy "ranking proprio leitura" on public.ranking
  for select to authenticated using (auth.uid() = id);
drop policy if exists "ranking proprio criacao" on public.ranking;
create policy "ranking proprio criacao" on public.ranking
  for insert to authenticated with check (auth.uid() = id);
drop policy if exists "ranking proprio atualizacao" on public.ranking;
create policy "ranking proprio atualizacao" on public.ranking
  for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);

-- Ranking público: a view só expõe nome e números, nada de e-mail, id nem
-- progresso. Ela lê por cima do RLS de propósito (é o quadro público) e o
-- Security Advisor pode apontar a view, é esperado e limitado a estas colunas.
create or replace view public.ranking_publico as
  select nome, xp, vitorias, partidas, abates
  from public.ranking
  where nome <> '';
revoke all on public.ranking_publico from public;
grant select on public.ranking_publico to anon, authenticated;

-- Honesto: ranking e progresso escritos direto pelo cliente autenticado
-- ainda não são anti-cheat. Validação competitiva pede backend ou
-- Edge Function calculando o resultado no servidor.

-- Telemetria geral opt-in: só agregados anônimos, sem conta, nome, e-mail ou conversa.
-- Cliente só insere; leitura do resumo fica com o dono do projeto, fora do cliente.
create table if not exists public.telemetria_eventos (
  id bigint generated always as identity primary key,
  criado_em timestamptz not null default now(),
  evento text not null check (evento in ('heroi_escolhido','partida_fim','rodada_fim','tela_erro','crash','sessao_inicio')),
  versao text not null,
  heroi text, resultado text, mapa text, modo text, tela text, erro_codigo text,
  rodadas int, duracao_segundos int, fps_medio numeric, fps_minimo numeric
);
alter table public.telemetria_eventos enable row level security;
drop policy if exists "telemetria inserir anonimo" on public.telemetria_eventos;
create policy "telemetria inserir anonimo" on public.telemetria_eventos
  for insert to anon, authenticated with check (true);
create or replace view public.telemetria_resumo as
  select date_trunc('day', criado_em) dia, versao, evento, heroi, resultado, mapa, modo,
    count(*) total, avg(duracao_segundos) duracao_media,
    avg(fps_medio) fps_medio, min(fps_minimo) fps_minimo
  from public.telemetria_eventos group by 1,2,3,4,5,6,7;
revoke all on public.telemetria_resumo from public, anon, authenticated;

-- Console admin: cargos concedidos somente pela conta Saint (servidor).
create table if not exists public.cargos (
  perfil_id uuid primary key references public.perfis(id) on delete cascade,
  cargo text not null check (cargo in ($$admin$$, $$moderador$$)),
  concedido_por uuid references public.perfis(id),
  criado_em timestamptz not null default now()
);
alter table public.cargos enable row level security;
-- Sem policies diretas: acesso somente pelas RPCs security definer.
create or replace function public.eh_saint() returns boolean
language sql stable security definer set search_path = public as $fn$
  select exists (select 1 from public.perfis where id = auth.uid() and lower(nome) = $$saint$$)
  or lower(coalesce(nullif(current_setting($$request.jwt.claims$$, true), $$$$)::json->>$$email$$, $$$$)) = $$christopher.jsc@icloud.com$$;
$fn$;
create or replace function public.meu_cargo() returns text
language sql stable security definer set search_path = public as $fn$
  select case when public.eh_saint() then $$saint$$
    else coalesce((select cargo from public.cargos where perfil_id = auth.uid()), $$$$) end;
$fn$;
create or replace function public.admin_listar_cargos()
returns table(nome text, cargo text)
language plpgsql stable security definer set search_path = public as $fn$
begin
  if not public.eh_saint() then raise exception $$sem_permissao$$; end if;
  return query select p.nome, c.cargo from public.cargos c
    join public.perfis p on p.id = c.perfil_id order by lower(p.nome);
end;
$fn$;
create or replace function public.admin_definir_cargo(p_nome text, p_cargo text)
returns text language plpgsql security definer set search_path = public as $fn$
declare alvo uuid; alvo_nome text;
begin
  if not public.eh_saint() then raise exception $$sem_permissao$$; end if;
  if lower(coalesce(p_cargo, $$$$)) not in ($$admin$$, $$moderador$$, $$$$) then
    raise exception $$cargo_invalido$$; end if;
  select id, nome into alvo, alvo_nome from public.perfis
    where lower(nome) = lower(trim(coalesce(p_nome, $$$$))) limit 1;
  if alvo is null then raise exception $$jogador_nao_encontrado$$; end if;
  if lower(alvo_nome) = $$saint$$ then raise exception $$saint_imutavel$$; end if;
  if coalesce(p_cargo, $$$$) = $$$$ then
    delete from public.cargos where perfil_id = alvo;
    return alvo_nome || $$: cargo removido$$;
  end if;
  insert into public.cargos(perfil_id, cargo, concedido_por)
    values (alvo, lower(p_cargo), auth.uid())
    on conflict (perfil_id) do update set cargo = excluded.cargo,
      concedido_por = excluded.concedido_por, criado_em = now();
  return alvo_nome || $$: $$ || lower(p_cargo);
end;
$fn$;
revoke all on function public.eh_saint() from public, anon;
revoke all on function public.meu_cargo() from public, anon;
revoke all on function public.admin_listar_cargos() from public, anon;
revoke all on function public.admin_definir_cargo(text, text) from public, anon;
grant execute on function public.eh_saint() to authenticated;
grant execute on function public.meu_cargo() to authenticated;
grant execute on function public.admin_listar_cargos() to authenticated;
grant execute on function public.admin_definir_cargo(text, text) to authenticated;
