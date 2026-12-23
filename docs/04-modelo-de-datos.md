# 04 · Modelo de datos

## Hoy (frontend, `app/lib/models/`)

Todo se guarda como un JSON en el navegador (`SharedPreferences`, clave `recetario.v1`):
`{ recetas, despensa, modelos, compras: { pasteles: {recetaId: n}, comprados: [clave] } }`.
Los modelos con `temporal = true` no se guardan.

### Receta (`receta.dart`)

| Campo | Tipo | Notas |
|---|---|---|
| id | String | `r-<timestamp>` |
| nombre | String | 2–80 caracteres |
| categoria | String | Pasteles, Cheesecakes, Cupcakes, Tartas, Galletas, Postres fríos, Otros |
| porciones | int | de **un** pastel, 1–200 |
| tiempoTotalMin | int? | minutos |
| horneadoMin | int? | ≤ tiempoTotalMin |
| temperaturaC | int? | 100–260 |
| dificultad | enum | facil · media · dificil |
| molde | String? | texto libre, ej. «Redondo 23 cm» |
| costoAprox | double? | de un pastel, ≥ 0 |
| alergenos | List<String> | |
| ingredientes | List<IngredienteReceta> | ≥ 1 |
| pasos | List<String> | |
| notas | String? | |
| origen | enum | manual · escaneo · hoja |
| favorita | bool | |
| creadaEn | DateTime | |
| modelo3dId | String? | máx. 1 modelo principal |
| camposPorRevisar | Set<String> | **no se guarda**; solo para la pantalla de revisión |

### IngredienteReceta

| Campo | Tipo | Notas |
|---|---|---|
| nombre | String | |
| cantidad | double | > 0 |
| unidad | Unidad | g, kg, ml, l, taza, cda, cdta, pza |
| textoOriginal | String? | lo que se leyó (escaneo/hoja) |
| confianza | double | 0–1; < 0.8 = revisar |

### ItemDespensa (`despensa.dart`)

| Campo | Tipo | Notas |
|---|---|---|
| nombre | String | |
| tipo | TipoUnidad | masa · volumen · piezas |
| cantidadBase | double | en g, ml o pza |
| precioPorUnidadBase | double? | precio por g, ml o pza |

### Modelo3D (`modelo3d.dart`)

| Campo | Tipo | Notas |
|---|---|---|
| id | String | |
| nombre | String | |
| origen | enum | demo · subido · video |
| formato | enum | glb, gltf, usdz, obj, stl, fbx |
| estado | enum | listo · pendiente · procesando · error |
| url | String? | asset, blob o (futuro) URL firmada |
| recetaId | String? | |
| tamanoBytes | int? | ≤ 100 MB |
| diametroCm, alturaCm | double? | |
| creadoEn | DateTime | |
| temporal | bool | no se guarda |

### Calculados (no se guardan)

- `LineaCompra`: clave, nombre, tipo, necesitas, tienes, precio → comprar, alcanza, costo.
- `FilaImportada`: número, receta, problemas, duplicadaDeId, acción → estado.

## Futuro (Supabase / Postgres)

```sql
usuarios          (id uuid pk, nombre, creado_en)
recetas           (id uuid pk, usuario_id fk, nombre, categoria, porciones, tiempo_total_min,
                   horneado_min, temperatura_c, dificultad, molde, costo_aprox, alergenos text[],
                   pasos jsonb, notas, origen, favorita, modelo_principal_id fk, creada_en, actualizada_en)
ingredientes      (id uuid pk, receta_id fk, orden, nombre, clave, cantidad, unidad, texto_original, confianza)
despensa          (id uuid pk, usuario_id fk, nombre, clave, tipo, cantidad_base, precio_por_unidad_base)
listas_compra     (id uuid pk, usuario_id fk, creada_en)
lista_recetas     (lista_id fk, receta_id fk, pasteles int)
lista_comprados   (lista_id fk, clave text)
escaneos          (id uuid pk, usuario_id fk, receta_id fk null, imagenes text[], resultado jsonb, estado, creado_en)
importaciones     (id uuid pk, usuario_id fk, archivo, mapeo jsonb, filas int, importadas int, creada_en)
modelos_3d        (id uuid pk, usuario_id fk, receta_id fk null, origen, formato, estado,
                   ruta_glb, ruta_usdz, ruta_miniatura, tamano_bytes, diametro_cm, altura_cm, creado_en)
trabajos_3d       (id uuid pk, modelo_id fk, tipo 'convertir'|'video', estado, progreso int,
                   error text, intentos int, creado_en, terminado_en)
sinonimos_usuario (usuario_id fk, texto, clave)  -- RN-ING-03
```

Storage (buckets privados, URL firmadas): `escaneos/`, `modelos/<usuario>/<modelo>/modelo.glb|modelo.usdz|miniatura.webp`, `videos/` (se borran tras procesar, RN-3D-08).
Seguridad: Row Level Security en todas las tablas por `usuario_id = auth.uid()`.
