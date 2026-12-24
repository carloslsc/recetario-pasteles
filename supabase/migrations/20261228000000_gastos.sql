-- Historial de gastos para la vista de administrador (RN-GAS).
-- Pegar completo en Supabase → SQL Editor → Run. Se puede ejecutar más de una vez.

begin;

create table if not exists public.gastos (
  usuario_id    uuid not null default auth.uid() references auth.users (id) on delete cascade,
  id            text not null,
  fecha         date not null,
  ingrediente   text not null check (btrim(ingrediente) <> ''),
  tipo          text not null check (tipo in ('masa', 'volumen', 'piezas')),
  cantidad_base double precision not null check (cantidad_base > 0),
  costo         double precision check (costo >= 0),
  origen        text not null check (origen in ('compra', 'despensa')),
  pasteles      jsonb not null default '{}',
  primary key (usuario_id, id)
);

alter table public.gastos enable row level security;
drop policy if exists "solo lo propio" on public.gastos;
create policy "solo lo propio" on public.gastos for all to authenticated
  using ((select auth.uid()) = usuario_id) with check ((select auth.uid()) = usuario_id);
revoke all on public.gastos from anon, authenticated;
grant select, insert, update, delete on public.gastos to authenticated;

commit;
