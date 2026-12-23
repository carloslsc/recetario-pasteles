-- Agrega UNA receta de ejemplo a cada usuario que ya exista.
-- Ejecutar después de la migración y de crear tu usuario en Authentication → Users.
-- Si la receta ya está, no la duplica ni la modifica. Debe devolver 1 fila por usuario.
insert into public.recetas
  (usuario_id, id, nombre, categoria, porciones, tiempo_total_min, horneado_min, temperatura_c, dificultad,
   molde, costo_aprox, alergenos, ingredientes, pasos, notas, origen, favorita)
select u.id, 'r-tres-leches', 'Pastel tres leches de chocolate', 'Pasteles', 12, 80, 35, 180, 'media',
  '23 × 33 cm', 185, array['Gluten', 'Lácteos', 'Huevo'],
  '[
    {"nombre": "Harina de trigo",   "cantidad": 200, "unidad": "g",    "confianza": 1},
    {"nombre": "Cacao en polvo",    "cantidad": 50,  "unidad": "g",    "confianza": 1},
    {"nombre": "Azúcar",            "cantidad": 180, "unidad": "g",    "confianza": 1},
    {"nombre": "Huevos",            "cantidad": 5,   "unidad": "pza",  "confianza": 1},
    {"nombre": "Leche evaporada",   "cantidad": 360, "unidad": "ml",   "confianza": 1},
    {"nombre": "Leche condensada",  "cantidad": 387, "unidad": "g",    "confianza": 1},
    {"nombre": "Media crema",       "cantidad": 225, "unidad": "ml",   "confianza": 1},
    {"nombre": "Polvo de hornear",  "cantidad": 2,   "unidad": "cdta", "confianza": 1}
  ]'::jsonb,
  array[
    'Precalienta el horno a 180 °C y engrasa el molde.',
    'Bate los huevos con el azúcar hasta que doblen su volumen.',
    'Incorpora la harina, el cacao y el polvo de hornear cernidos, con movimientos envolventes.',
    'Hornea 35 minutos o hasta que un palillo salga limpio.',
    'Deja entibiar y pica toda la superficie con un tenedor.',
    'Licúa las tres leches y báñalo poco a poco.',
    'Refrigera al menos 4 horas antes de servir.'
  ],
  'Queda mejor si se refrigera toda la noche.', 'escaneo', true
from auth.users as u
on conflict do nothing
returning nombre, usuario_id;
