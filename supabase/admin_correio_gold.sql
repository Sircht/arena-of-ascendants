-- Ferramenta do criador: enviar Gold pelo correio, com auditoria e idempotencia.
-- Rodar depois de correio.sql, correio_protecao.sql e loja_gold.sql.
-- A funcao so pode ser chamada com a chave secreta do servidor (service_role).
-- Nenhum segredo fica neste arquivo nem no cliente do jogo.

create table if not exists public.admin_gold_envios (
  id uuid primary key,
  conta uuid not null references auth.users(id) on delete cascade,
  apelido text not null,
  gold integer not null check (gold between 1 and 100000),
  motivo text not null check (char_length(trim(motivo)) between 3 and 200),
  correio_id uuid unique references public.correio(id) on delete set null,
  criado_em timestamptz not null default now()
);
alter table public.admin_gold_envios enable row level security;
revoke all on public.admin_gold_envios from public, anon, authenticated;

alter table public.gold_extrato drop constraint if exists gold_extrato_tipo_check;
alter table public.gold_extrato add constraint gold_extrato_tipo_check
  check (tipo in ('compra', 'gasto', 'estorno', 'presente'));

create or replace function public.admin_enviar_gold_correio(
  p_envio uuid,
  p_apelido text,
  p_gold integer,
  p_motivo text
) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  v_conta uuid;
  v_correio uuid;
  v_existente public.admin_gold_envios%rowtype;
begin
  if p_envio is null then raise exception 'envio_obrigatorio'; end if;
  if p_gold is null or p_gold < 1 or p_gold > 100000 then
    raise exception 'gold_fora_do_limite';
  end if;
  if char_length(trim(coalesce(p_motivo, ''))) < 3
     or char_length(trim(p_motivo)) > 200 then
    raise exception 'motivo_invalido';
  end if;
  select * into v_existente from public.admin_gold_envios where id = p_envio;
  if found then
    if lower(v_existente.apelido) <> lower(trim(p_apelido))
       or v_existente.gold <> p_gold
       or v_existente.motivo <> trim(p_motivo) then
      raise exception 'envio_repetido_diferente';
    end if;
    return jsonb_build_object('envio', v_existente.id, 'correio', v_existente.correio_id,
      'gold', v_existente.gold, 'repetido', true);
  end if;
  select id into v_conta from public.perfis
   where lower(nome) = lower(trim(coalesce(p_apelido, '')));
  if v_conta is null then raise exception 'jogador_nao_encontrado'; end if;
  insert into public.admin_gold_envios(id, conta, apelido, gold, motivo)
  values (p_envio, v_conta, trim(p_apelido), p_gold, trim(p_motivo));
  insert into public.correio(conta, titulo, texto, recompensas)
  values (v_conta, 'Gold do criador',
    'Voce recebeu ' || p_gold || ' de Gold. Motivo: ' || trim(p_motivo), '{}'::jsonb)
  returning id into v_correio;
  update public.admin_gold_envios set correio_id = v_correio where id = p_envio;
  perform public.gold_mover(v_conta, p_gold, 'presente', 'admin_correio:' || p_envio);
  return jsonb_build_object('envio', p_envio, 'correio', v_correio,
    'gold', p_gold, 'repetido', false);
end $$;
revoke all on function public.admin_enviar_gold_correio(uuid, text, integer, text)
  from public, anon, authenticated;
grant execute on function public.admin_enviar_gold_correio(uuid, text, integer, text)
  to service_role;
