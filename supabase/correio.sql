-- Correio dentro do jogo: admin envia so com service_role (fora do repo), jogador le e resgata o proprio.
create table if not exists public.correio (
  id uuid primary key default gen_random_uuid(),
  dono uuid not null references auth.users(id) on delete cascade,
  chave_unica text not null,
  titulo text not null check (char_length(titulo) between 1 and 120),
  corpo text not null default '' check (char_length(corpo) <= 2000),
  recompensas jsonb not null default '{}'::jsonb,
  lido boolean not null default false,
  resgatado_em timestamptz,
  expira_em timestamptz,
  criado_em timestamptz not null default now(),
  unique (dono, chave_unica)
);
alter table public.correio enable row level security;
drop policy if exists correio_dono_le on public.correio;
create policy correio_dono_le on public.correio for select to authenticated using (auth.uid() = dono);
drop policy if exists correio_dono_lido on public.correio;
create policy correio_dono_lido on public.correio for update to authenticated using (auth.uid() = dono) with check (auth.uid() = dono);
-- sem policy de insert/delete para anon/authenticated: envio so service_role/admin seguro.
create or replace function public.resgatar_correio(p_id uuid)
returns jsonb language plpgsql security definer set search_path = public as $$
declare r jsonb;
begin
  update public.correio set resgatado_em = now(), lido = true
  where id = p_id and dono = auth.uid() and resgatado_em is null
    and (expira_em is null or expira_em > now())
  returning recompensas into r;
  return r;
end $$;
revoke all on function public.resgatar_correio(uuid) from public, anon;
grant execute on function public.resgatar_correio(uuid) to authenticated;
