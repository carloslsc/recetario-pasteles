# 04 · Modelo de datos

## En la app (`app/lib/models/`)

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
| seccion | String | «Relleno», «Glaseado»…; vacío = masa o base |
| porTamano | Map (id de tamaño → cantidad) | Solo las cantidades fijadas a mano (RN-TAM-03) |
| textoOriginal | String? | lo que se leyó (escaneo/hoja) |
| confianza | double | 0–1; < 0.8 = revisar |

### ItemDespensa (`despensa.dart`)

| Campo | Tipo | Notas |
|---|---|---|
| id | String | `d-<timestamp>-<n>` |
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
| tamanoBytes | int? | ≤ 50 MB |
| diametroCm, alturaCm | double? | |
| creadoEn | DateTime | |
| temporal | bool | no se guarda |

### Calculados (no se guardan)

- `LineaCompra`: clave, nombre, tipo, necesitas, tienes, precio → comprar, alcanza, costo.
- `FilaImportada`: número, receta, problemas, duplicadaDeId, acción → estado.

## En Supabase (Postgres)

Definición: `supabase/migrations/`. Conversión fila ↔ modelo: `app/lib/services/repositorio_nube.dart`.

| Tabla | Clave | Contenido |
|---|---|---|
| `recetas` | (usuario_id, id) | Campos de Receta en snake_case. `ingredientes` es jsonb dentro de la receta, para guardarla completa en una sola operación. `hojas`: fotos de la hoja escaneada (bucket privado `hojas`). Para el cliente: `descripcion_cliente`, `precio`, `imagen` (ruta en el bucket `fotos`). Tamaños: `tamano_base` (nombre del de la receta) y `tamanos` jsonb `[{id, nombre, porciones, precio, factor}]` (RN-TAM) |
| `despensa` | (usuario_id, id) | Campos de ItemDespensa |
| `compartidos` | token | Enlace de cliente: una receta por clave (RN-CLI-03) |
| `ajustes` | usuario_id | Marca: empresa, fuente, color, logo; y el catálogo de `alergenos` |
| `gastos` | Historial de compras: fecha, ingrediente, tipo, cantidad_base, costo (opcional), origen (compra · despensa) y `pasteles` (receta → parte del gasto) |
| `modelos_3d` | (usuario_id, id) | Ficha del modelo; `archivo` es la ruta en el bucket `modelos` y `receta_id` su receta |
| `compras` | usuario_id | Una lista activa: `pasteles` {recetaId o recetaId#tamañoId: n} y `comprados` [clave] |

## Futuro

```sql
escaneos          (id uuid pk, usuario_id fk, receta_id fk null, imagenes text[], resultado jsonb, estado, creado_en)
importaciones     (id uuid pk, usuario_id fk, archivo, mapeo jsonb, filas int, importadas int, creada_en)
trabajos_3d       (id uuid pk, modelo_id fk, tipo 'convertir'|'video', estado, progreso int,
                   error text, intentos int, creado_en, terminado_en)
sinonimos_usuario (usuario_id fk, texto, clave)  -- RN-ING-03
```

Storage (buckets privados, URL firmadas): `escaneos/`, `modelos/<usuario>/<modelo>/modelo.glb|modelo.usdz|miniatura.webp`, `videos/` (se borran tras procesar, RN-3D-08).
Seguridad: Row Level Security en todas las tablas  por `usuario_id = auth.uid()`.
