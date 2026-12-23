# 05 · Arquitectura

## Piezas

```
┌──────────────┐   HTTPS    ┌──────────────────┐        ┌─────────────────────┐
│ Flutter app  │──────────▶│ API principal    │──SQL──▶│ Supabase            │
│ web/móvil    │           │ Node.js          │        │ Postgres + Auth +   │
│ GitHub Pages │◀──────────│ Cloud Run/Render │        │ Storage             │
└──────────────┘           └────────┬─────────┘        └──────────▲──────────┘
       │ subida directa (URL firmada)│ cola de trabajos            │
       └─────────────────────────────┼─────────────────────────────┘
                                     ▼
                           ┌──────────────────┐
                           │ API / worker 3D  │  Python + GPU (Modal u Oracle)
                           │ video → GLB/USDZ │
                           └──────────────────┘
```

**Hoy solo existe la app Flutter**: todo lo demás está simulado o se guarda en el navegador.

## Frontend (`app/`)

| Carpeta | Contenido |
|---|---|
| `lib/core/` | Utilidades puras: unidades (`unidades.dart`), texto, sinónimos, formatos |
| `lib/models/` | Entidades con `toJson/fromJson` |
| `lib/logic/` | Reglas de negocio **puras** (sin Flutter): compras, búsqueda, validación, importación, lectura de ingredientes. Probadas en `test/` |
| `lib/services/` | Acceso a lo externo, detrás de interfaces. Aquí se conectará la API |
| `lib/state/` | `EstadoApp` (ChangeNotifier) + `EstadoScope` (InheritedNotifier). Persistencia local |
| `lib/ui/` | Tema, paleta, componentes comunes |
| `lib/screens/` | Pantallas. `shell.dart` decide la navegación según el ancho |
| `assets/models/` | `pastel_demo.glb` (generado con `tools/generar_pastel_glb.mjs`) |

### Reglas de arquitectura

1. La lógica de negocio va en `lib/logic/` sin importar Flutter, y cada regla nueva lleva su prueba.
2. Las pantallas no llaman a servicios externos directamente: usan `EstadoApp` o un `Servicio*`.
3. Nunca poner claves (Claude, Supabase service role, etc.) en el frontend. El frontend solo tendrá la
   URL de la API y, en su momento, la clave **anon** de Supabase.
4. Compatibilidad: Flutter **3.16.2** / Dart 3.2 (usar `MaterialStateProperty`, `withOpacity`;
   `google_fonts` fijado en 6.1.0).

### Servicios a reemplazar cuando exista el backend

| Hoy | Mañana |
|---|---|
| `ServicioEscaneoSimulado` | `ServicioEscaneoApi` → `POST /escaneos` |
| `EstadoApp` con `SharedPreferences` | Repositorio que lee/escribe en la API (con caché local) |
| `crearUrlLocal` (blob) para modelos | `POST /modelos` → URL firmada de subida → Storage |
| Video → modelo «pendiente» | `POST /modelos/video` → trabajo en el worker 3D |
| Importación 100 % local | Igual, pero `POST /recetas/lote` para guardar |

## API principal (futuro, Node.js)

| Método | Ruta | Qué hace |
|---|---|---|
| POST | `/escaneos` | Recibe texto OCR + imágenes; llama a Claude; devuelve receta con confianza por campo |
| GET/POST/PATCH/DELETE | `/recetas`, `/recetas/:id` | CRUD |
| POST | `/recetas/lote` | Importación |
| GET/PUT | `/despensa` | Despensa |
| GET/PUT | `/compras` | Lista activa |
| POST | `/modelos` | Devuelve URL firmada para subir un archivo 3D |
| POST | `/modelos/:id/procesar` | Encola conversión u optimización |
| POST | `/modelos/video` | Crea trabajo de reconstrucción |
| GET | `/modelos/:id` | Estado y URLs firmadas de lectura |

## Worker 3D (futuro, Python)

- Convertir: OBJ/STL/FBX/USDZ → GLB optimizado + USDZ (Blender headless / `gltf-transform`).
- Video: extraer cuadros → reconstrucción → limpiar → escalar → exportar (RN-3D-04).
- Lee trabajos de `trabajos_3d`, actualiza `progreso` y `estado`, sube resultados a Storage.

## Despliegue

- **Frontend**: `.github/workflows/web.yml` → pruebas → `flutter build web --base-href /<repo>/` → GitHub Pages.
- API y worker: fuera de GitHub Pages (ver [07-roadmap.md](07-roadmap.md)).
