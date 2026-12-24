-- SUSTITUIDA por 20261225000000_clientes.sql, que vuelve a cerrar el acceso. No ejecutar de nuevo.
-- Uso personal sin inicio de sesión (RN-SEG-01).
-- Pegar completo en Supabase → SQL Editor → Run. Se puede ejecutar más de una vez.
-- OJO: cualquiera que tenga el enlace de la app podrá ver, cambiar y borrar los datos.
-- Para volver a cerrarlo:
--   revoke all on public.recetas, public.despensa, public.compras from anon;

do $$
declare
  dueno uuid;
  t text;
begin
  -- El dueño es la cuenta que ya tiene recetas (o la primera que se creó).
  select usuario_id into dueno from public.recetas order by creada_en limit 1;
  if dueno is null then
    select id into dueno from auth.users order by created_at limit 1;
  end if;
  if dueno is null then
    raise exception 'No hay ninguna cuenta en Authentication → Users.';
  end if;

  foreach t in array array['recetas', 'despensa', 'compras'] loop
    -- Sin sesión, lo nuevo se guarda junto a lo que ya existe.
    execute format('alter table public.%I alter column usuario_id set default %L::uuid', t, dueno);
    execute format('drop policy if exists "uso personal sin login" on public.%I', t);
    execute format('create policy "uso personal sin login" on public.%I for all to anon
      using (usuario_id = %L::uuid) with check (usuario_id = %L::uuid)', t, dueno, dueno);
    execute format('grant select, insert, update, delete on public.%I to anon', t);
  end loop;
end $$;
