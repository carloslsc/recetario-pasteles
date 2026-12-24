-- Tamaños de pastel con su precio (RN-TAM).
-- Pegar completo en Supabase → SQL Editor → Run. Se puede ejecutar más de una vez.

begin;

alter table public.recetas
  add column if not exists tamano_base text not null default '' check (char_length(tamano_base) <= 40),
  add column if not exists tamanos jsonb not null default '[]'
    check (case when jsonb_typeof(tamanos) = 'array' then jsonb_array_length(tamanos) <= 8 else false end);

-- El cliente ve además nombre, porciones y precio de cada tamaño. Nunca ingredientes, cantidades, pasos, notas,
-- costo ni la hoja (RN-CLI-02).
create or replace function public.receta_compartida(clave uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'nombre', r.nombre, 'descripcion', r.descripcion_cliente, 'precio', r.precio,
    'alergenos', r.alergenos, 'imagen', r.imagen,
    'tamanos', case when jsonb_array_length(r.tamanos) = 0 then '[]'::jsonb else
      jsonb_build_array(jsonb_build_object('nombre', r.tamano_base, 'porciones', r.porciones, 'precio', r.precio))
      || (select jsonb_agg(jsonb_build_object('nombre', t.x->'nombre', 'porciones', t.x->'porciones', 'precio', t.x->'precio') order by t.n)
          from jsonb_array_elements(r.tamanos) with ordinality as t(x, n)) end,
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

commit;
