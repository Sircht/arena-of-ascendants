-- PROTEÇÃO DO CORREIO: o jogador só pode marcar a própria carta como lida.
-- Antes, a permissão de editar valia para a carta inteira: dava para trocar o prêmio da própria
-- carta e zerar a data do resgate para receber de novo.
-- Rode no SQL Editor depois de supabase/correio.sql. Pode rodar de novo. Não apaga nem muda cartas.
-- O resgate (função resgatar_correio) e o envio com a chave secreta continuam iguais.
begin;
revoke insert, update, delete, truncate, references, trigger on public.correio from public, anon, authenticated;
revoke select on public.correio from anon;
grant select on public.correio to authenticated;
grant update (lido) on public.correio to authenticated;
commit;
