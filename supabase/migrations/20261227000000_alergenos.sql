-- Catálogo de alérgenos en Ajustes (RN-MAR-04).
-- Pegar completo en Supabase → SQL Editor → Run. Se puede ejecutar más de una vez.

alter table public.ajustes
  add column if not exists alergenos text[] not null
    default array['Gluten', 'Lácteos', 'Huevo', 'Nueces', 'Cacahuate', 'Soya']
    check (cardinality(alergenos) <= 40);
