-- Acceso protegido, datos para el cliente, fotos y enlaces para compartir (RN-SEG, RN-CLI).
-- Pegar completo en Supabase → SQL Editor → Run. Se puede ejecutar más de una vez.

begin;

-- 1. Vuelve a cerrar la base: sin sesión no se lee ni se escribe nada (RN-SEG-01).
do $$
declare t text;
begin
  foreach t in array array['recetas', 'despensa', 'compras'] loop
    execute format('drop policy if exists "uso personal sin login" on public.%I', t);
    execute format('revoke all on public.%I from anon', t);
    execute format('alter table public.%I alter column usuario_id set default auth.uid()', t);
  end loop;
end $$;

-- 2. Datos para el cliente. No son obligatorios (RN-CLI-01).
alter table public.recetas
  add column if not exists descripcion_cliente text not null default '' check (char_length(descripcion_cliente) <= 600),
  add column if not exists precio double precision check (precio >= 0),
  add column if not exists imagen text;

-- 3. Enlaces compartidos: uno por receta, con una clave imposible de adivinar (RN-CLI-03).
create table if not exists public.compartidos (
  token      uuid primary key default gen_random_uuid(),
  usuario_id uuid not null default auth.uid(),
  receta_id  text not null,
  creado_en  timestamptz not null default now(),
  unique (usuario_id, receta_id),
  foreign key (usuario_id, receta_id) references public.recetas (usuario_id, id) on delete cascade
);
alter table public.compartidos enable row level security;
drop policy if exists "solo lo propio" on public.compartidos;
create policy "solo lo propio" on public.compartidos for all to authenticated
  using ((select auth.uid()) = usuario_id) with check ((select auth.uid()) = usuario_id);
revoke all on public.compartidos from anon, authenticated;
grant select, insert, update, delete on public.compartidos to authenticated;

-- 4. Lo único que ve un cliente. Nunca incluye ingredientes, pasos, notas ni costo (RN-CLI-02).
create or replace function public.receta_compartida(clave uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'nombre', r.nombre, 'descripcion', r.descripcion_cliente, 'precio', r.precio,
    'alergenos', r.alergenos, 'imagen', r.imagen)
  from public.compartidos c
  join public.recetas r on r.usuario_id = c.usuario_id and r.id = c.receta_id
  where c.token = clave
$$;
revoke all on function public.receta_compartida(uuid) from public;
grant execute on function public.receta_compartida(uuid) to anon, authenticated;

-- 5. Fotos de los pasteles: cada quien sube solo a su carpeta; se ven con su dirección exacta (RN-CLI-04).
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('fotos', 'fotos', true, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update set public = true, file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;
drop policy if exists "fotos propias" on storage.objects;
create policy "fotos propias" on storage.objects for all to authenticated
  using (bucket_id = 'fotos' and (storage.foldername(name))[1] = (select auth.uid())::text)
  with check (bucket_id = 'fotos' and (storage.foldername(name))[1] = (select auth.uid())::text);

commit;
