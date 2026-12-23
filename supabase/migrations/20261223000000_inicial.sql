-- Recetario de pasteles · tablas, reglas y permisos.
-- Pegar completo en Supabase → SQL Editor → Run. Se ejecuta una sola vez.
-- Reglas: docs/03-reglas-de-negocio.md · Modelo: docs/04-modelo-de-datos.md

begin;

-- RN-REC-06: al menos 1 ingrediente, todos con nombre y cantidad > 0.
create function public.ingredientes_validos(lista jsonb) returns boolean
language sql immutable set search_path = '' as $$
  select case when jsonb_typeof(lista) <> 'array' then false
    else jsonb_array_length(lista) >= 1 and not exists (
      select 1 from jsonb_array_elements(lista) as i
      where coalesce(btrim(i->>'nombre'), '') = ''
         or jsonb_typeof(i->'cantidad') is distinct from 'number'
         or (i->>'cantidad')::numeric <= 0
    ) end
$$;

create table public.recetas (
  usuario_id       uuid not null default auth.uid() references auth.users (id) on delete cascade,
  id               text not null,
  nombre           text not null check (char_length(btrim(nombre)) between 2 and 80),       -- RN-REC-01
  categoria        text not null default 'Pasteles',
  porciones        int  not null check (porciones between 1 and 200),                       -- RN-REC-03
  tiempo_total_min int  check (tiempo_total_min between 1 and 4320),                        -- RN-REC-04
  horneado_min     int,
  temperatura_c    int  check (temperatura_c between 100 and 260),                          -- RN-REC-04
  dificultad       text not null default 'media' check (dificultad in ('facil', 'media', 'dificil')),
  molde            text not null default '',
  costo_aprox      double precision check (costo_aprox >= 0),                               -- RN-REC-09
  alergenos        text[] not null default '{}',
  ingredientes     jsonb not null check (public.ingredientes_validos(ingredientes)),        -- RN-REC-06
  pasos            text[] not null default '{}',
  notas            text not null default '',
  origen           text not null default 'manual' check (origen in ('manual', 'escaneo', 'hoja')), -- RN-REC-05
  favorita         boolean not null default false,
  creada_en        timestamptz not null default now(),
  actualizada_en   timestamptz not null default now(),
  primary key (usuario_id, id),
  check (horneado_min <= tiempo_total_min)                                                  -- RN-REC-04
);

create table public.despensa (
  usuario_id             uuid not null default auth.uid() references auth.users (id) on delete cascade,
  id                     text not null,
  nombre                 text not null check (btrim(nombre) <> ''),                         -- RN-DES-01
  tipo                   text not null check (tipo in ('masa', 'volumen', 'piezas')),
  cantidad_base          double precision not null check (cantidad_base >= 0),              -- RN-DES-03
  precio_por_unidad_base double precision,
  primary key (usuario_id, id)
);

-- Una lista de compras activa por usuario.
create table public.compras (
  usuario_id uuid primary key default auth.uid() references auth.users (id) on delete cascade,
  pasteles   jsonb  not null default '{}' check (jsonb_typeof(pasteles) = 'object'),        -- { recetaId: pasteles }
  comprados  text[] not null default '{}'
);

create function public.marcar_actualizada() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.actualizada_en := now();
  return new;
end $$;

create trigger recetas_actualizada before update on public.recetas
  for each row execute function public.marcar_actualizada();

-- RN-SEG-01: cada usuario solo ve y modifica lo suyo; sin sesión no hay acceso.
alter table public.recetas  enable row level security;
alter table public.despensa enable row level security;
alter table public.compras  enable row level security;

create policy "solo lo propio" on public.recetas  for all to authenticated
  using ((select auth.uid()) = usuario_id) with check ((select auth.uid()) = usuario_id);
create policy "solo lo propio" on public.despensa for all to authenticated
  using ((select auth.uid()) = usuario_id) with check ((select auth.uid()) = usuario_id);
create policy "solo lo propio" on public.compras  for all to authenticated
  using ((select auth.uid()) = usuario_id) with check ((select auth.uid()) = usuario_id);

revoke all on public.recetas, public.despensa, public.compras from anon, authenticated;
grant select, insert, update, delete on public.recetas, public.despensa, public.compras to authenticated;

commit;
