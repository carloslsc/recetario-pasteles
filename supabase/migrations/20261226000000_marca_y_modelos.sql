-- Marca de la empresa, modelos 3D y hojas originales (RN-MAR, RN-3D, RN-ESC-06).
-- Pegar completo en Supabase → SQL Editor → Run. Se puede ejecutar más de una vez.

begin;

-- 1. Ajustes: una fila por usuario (RN-MAR-01).
create table if not exists public.ajustes (
  usuario_id uuid primary key default auth.uid() references auth.users (id) on delete cascade,
  empresa    text not null default '' check (char_length(empresa) <= 60),
  fuente     text not null default 'bricolage'
             check (fuente in ('bricolage', 'inter', 'playfair', 'lora', 'dancing', 'pacifico', 'vibes', 'lobster')),
  color      text not null default '#9C1249' check (color ~ '^#[0-9A-F]{6}$'),
  logo       text
);

-- 2. Modelos 3D: la ficha aquí y el archivo en Storage (RN-3D-09).
create table if not exists public.modelos_3d (
  usuario_id   uuid not null default auth.uid() references auth.users (id) on delete cascade,
  id           text not null,
  nombre       text not null check (btrim(nombre) <> ''),
  origen       text not null check (origen in ('demo', 'subido', 'video')),
  formato      text not null check (formato in ('glb', 'gltf', 'usdz', 'obj', 'stl', 'fbx')),
  estado       text not null check (estado in ('listo', 'pendiente', 'procesando', 'error')),
  archivo      text,
  receta_id    text,
  tamano_bytes bigint check (tamano_bytes >= 0),
  diametro_cm  double precision,
  altura_cm    double precision,
  creado_en    timestamptz not null default now(),
  primary key (usuario_id, id)
);

-- 3. Fotos de la hoja original de cada receta (RN-ESC-06).
alter table public.recetas add column if not exists hojas text[] not null default '{}';

do $$
declare t text;
begin
  foreach t in array array['ajustes', 'modelos_3d'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists "solo lo propio" on public.%I', t);
    execute format('create policy "solo lo propio" on public.%I for all to authenticated
      using ((select auth.uid()) = usuario_id) with check ((select auth.uid()) = usuario_id)', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('grant select, insert, update, delete on public.%I to authenticated', t);
  end loop;
end $$;

-- 4. El cliente ve además la marca y el modelo 3D. Nunca ingredientes, pasos, notas, costo ni la hoja (RN-CLI-02).
create or replace function public.receta_compartida(clave uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'nombre', r.nombre, 'descripcion', r.descripcion_cliente, 'precio', r.precio,
    'alergenos', r.alergenos, 'imagen', r.imagen,
    'modelo', (select m.archivo from public.modelos_3d m
               where m.usuario_id = r.usuario_id and m.receta_id = r.id
                 and m.estado = 'listo' and m.formato in ('glb', 'gltf')
               order by m.creado_en desc limit 1),
    'marca', (select jsonb_build_object('empresa', a.empresa, 'fuente', a.fuente, 'color', a.color, 'logo', a.logo)
              from public.ajustes a where a.usuario_id = r.usuario_id))
  from public.compartidos c
  join public.recetas r on r.usuario_id = c.usuario_id and r.id = c.receta_id
  where c.token = clave
$$;
revoke all on function public.receta_compartida(uuid) from public;
grant execute on function public.receta_compartida(uuid) to anon, authenticated;

-- 5. Archivos. «modelos» se abre con su dirección exacta; «hojas» es privado y solo lo ve su dueño.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('modelos', 'modelos', true, 52428800, array['model/gltf-binary', 'model/gltf+json', 'application/octet-stream']),
  ('hojas', 'hojas', false, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update set public = excluded.public, file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;
drop policy if exists "modelos y hojas propios" on storage.objects;
create policy "modelos y hojas propios" on storage.objects for all to authenticated
  using (bucket_id in ('modelos', 'hojas') and (storage.foldername(name))[1] = (select auth.uid())::text)
  with check (bucket_id in ('modelos', 'hojas') and (storage.foldername(name))[1] = (select auth.uid())::text);

commit;
