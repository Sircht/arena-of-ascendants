-- Arena of Ascendants: amigos, presença e sussurro no hub.
-- Rode depois de supabase/schema.sql, no SQL Editor do projeto, uma vez só.
-- Sem rodar isto, o jogo fica no fallback local nomeado na tela.
-- Nenhum segredo aqui e nenhum e-mail exposto: jogador só vê nome único.
-- Quem protege é o RLS, a chave do jogo segue sendo a publishable.

create extension if not exists pgcrypto;

-- Pedido e amizade numa tabela só: linha de quem pediu para quem.
-- estado: pendente, aceita. Recusar, cancelar e remover apagam a linha.
create table if not exists public.amizades (
  de uuid not null references public.perfis (id) on delete cascade,
  para uuid not null references public.perfis (id) on delete cascade,
  estado text not null default 'pendente' check (estado in ('pendente', 'aceita')),
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now(),
  primary key (de, para),
  constraint amizades_sem_si_mesmo check (de <> para)
);

create table if not exists public.bloqueios (
  de uuid not null references public.perfis (id) on delete cascade,
  para uuid not null references public.perfis (id) on delete cascade,
  criado_em timestamptz not null default now(),
  primary key (de, para),
  constraint bloqueios_sem_si_mesmo check (de <> para)
);

-- Presença é um pulso: o jogo atualiza visto_em a cada 30 segundos
-- (data/amigos.json). Online é visto há menos de 90 segundos.
create table if not exists public.presenca (
  jogador uuid primary key references public.perfis (id) on delete cascade,
  visto_em timestamptz not null default now(),
  em_partida boolean not null default false
);

create table if not exists public.mensagens_privadas (
  id bigint generated always as identity primary key,
  de uuid not null references public.perfis (id) on delete cascade,
  para uuid not null references public.perfis (id) on delete cascade,
  texto text not null check (char_length(texto) between 1 and 200),
  criado_em timestamptz not null default now(),
  lida_em timestamptz
);
create index if not exists mensagens_privadas_para_idx
  on public.mensagens_privadas (para, criado_em desc);

create table if not exists public.convites_sala (
  id bigint generated always as identity primary key,
  de uuid not null references public.perfis (id) on delete cascade,
  para uuid not null references public.perfis (id) on delete cascade,
  codigo_sala text not null check (char_length(codigo_sala) between 1 and 32),
  criado_em timestamptz not null default now(),
  expira_em timestamptz not null default now() + interval '5 minutes'
);

alter table public.amizades enable row level security;
alter table public.bloqueios enable row level security;
alter table public.presenca enable row level security;
alter table public.mensagens_privadas enable row level security;
alter table public.convites_sala enable row level security;

-- Amizade: vejo as minhas, peço como eu, aceito só pedido feito para mim
-- e só se não houver bloqueio nos dois sentidos. Apago as minhas.
drop policy if exists "amizades leitura propria" on public.amizades;
create policy "amizades leitura propria" on public.amizades for select
  to authenticated using (auth.uid() in (de, para));
drop policy if exists "amizades pedir" on public.amizades;
create policy "amizades pedir" on public.amizades for insert
  to authenticated with check (
    auth.uid() = de and estado = 'pendente'
    and not exists (select 1 from public.bloqueios b
      where (b.de = de and b.para = para) or (b.de = para and b.para = de))
  );
drop policy if exists "amizades aceitar" on public.amizades;
create policy "amizades aceitar" on public.amizades for update
  to authenticated using (auth.uid() = para)
  with check (auth.uid() = para and estado = 'aceita');
drop policy if exists "amizades apagar propria" on public.amizades;
create policy "amizades apagar propria" on public.amizades for delete
  to authenticated using (auth.uid() in (de, para));

-- Bloqueio é só meu, ninguém vê quem eu bloqueei.
drop policy if exists "bloqueios proprios" on public.bloqueios;
create policy "bloqueios proprios" on public.bloqueios for all
  to authenticated using (auth.uid() = de) with check (auth.uid() = de);

-- Presença: amigos aceitos veem a minha, eu só escrevo a minha.
drop policy if exists "presenca amigos leem" on public.presenca;
create policy "presenca amigos leem" on public.presenca for select
  to authenticated using (
    auth.uid() = jogador or exists (
      select 1 from public.amizades a where a.estado = 'aceita'
        and ((a.de = auth.uid() and a.para = jogador)
          or (a.para = auth.uid() and a.de = jogador)))
  );
drop policy if exists "presenca propria escreve" on public.presenca;
create policy "presenca propria escreve" on public.presenca for all
  to authenticated using (auth.uid() = jogador)
  with check (auth.uid() = jogador);

-- Sussurro: leio os meus dois lados, envio como eu e nunca para quem
-- me bloqueou nem para quem eu bloqueei. Marcar lida é do destinatário.
drop policy if exists "sussurro leitura propria" on public.mensagens_privadas;
create policy "sussurro leitura propria" on public.mensagens_privadas for select
  to authenticated using (auth.uid() in (de, para));
drop policy if exists "sussurro enviar" on public.mensagens_privadas;
create policy "sussurro enviar" on public.mensagens_privadas for insert
  to authenticated with check (
    auth.uid() = de and de <> para
    and not exists (select 1 from public.bloqueios b
      where (b.de = de and b.para = para) or (b.de = para and b.para = de))
  );
drop policy if exists "sussurro marcar lida" on public.mensagens_privadas;
create policy "sussurro marcar lida" on public.mensagens_privadas for update
  to authenticated using (auth.uid() = para) with check (auth.uid() = para);

-- Convite de sala segue a mesma regra do sussurro.
drop policy if exists "convite leitura propria" on public.convites_sala;
create policy "convite leitura propria" on public.convites_sala for select
  to authenticated using (auth.uid() in (de, para));
drop policy if exists "convite enviar" on public.convites_sala;
create policy "convite enviar" on public.convites_sala for insert
  to authenticated with check (
    auth.uid() = de and de <> para
    and not exists (select 1 from public.bloqueios b
      where (b.de = de and b.para = para) or (b.de = para and b.para = de))
  );

-- Achar jogador pelo nome único sem enxergar perfil alheio nem e-mail:
-- devolve só id e nome na grafia oficial.
create or replace function public.buscar_jogador(p_nome text)
returns table (id uuid, nome text)
language sql stable security definer set search_path = public
as $$
  select p.id, p.nome from public.perfis p
  where lower(p.nome) = lower(trim(p_nome)) limit 1;
$$;
revoke all on function public.buscar_jogador(text) from public;
grant execute on function public.buscar_jogador(text) to authenticated;

-- Nomes por ids (so id+nome, autenticados). Aplicar manualmente.
create or replace function public.perfis_por_ids(p_ids uuid[]) returns table (id uuid, nome text) language sql stable security definer set search_path = public as $$ select p.id, p.nome from public.perfis p where p.id = any(p_ids); $$;
revoke all on function public.perfis_por_ids(uuid[]) from public;
grant execute on function public.perfis_por_ids(uuid[]) to authenticated;

-- Migracao idempotente (30/12/2026): producao tinha versao antiga deste
-- schema, sem perfis_por_ids e sem colunas novas de presenca/convites.
-- Rodar de novo no SQL Editor alinha sem apagar dado nenhum.
alter table public.presenca add column if not exists visto_em timestamptz not null default now();
alter table public.presenca add column if not exists em_partida boolean not null default false;
alter table public.convites_sala add column if not exists codigo_sala text not null default '';
alter table public.convites_sala add column if not exists expira_em timestamptz not null default now() + interval '5 minutes';
alter table public.amizades add column if not exists estado text not null default 'pendente';
alter table public.mensagens_privadas add column if not exists lida_em timestamptz;

-- Privilegio de tabela para autenticado (quem filtra linha e o RLS acima).
-- Sem isto, tabela criada fora do padrao do Supabase da permission denied.
grant select, insert, update, delete on public.amizades to authenticated;
grant select, insert, update, delete on public.bloqueios to authenticated;
grant select, insert, update, delete on public.presenca to authenticated;
grant select, insert, update, delete on public.mensagens_privadas to authenticated;
grant select, insert, update, delete on public.convites_sala to authenticated;
grant usage, select on all sequences in schema public to authenticated;
