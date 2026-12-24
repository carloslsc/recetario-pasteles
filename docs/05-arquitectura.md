# 05 · Arquitectura

## Piezas

```
┌──────────────┐  HTTPS + RLS  ┌───────────────────────────┐
│ Flutter app  │──────────────▶│ Supabase                  │
│ GitHub Pages │◀──────────────│ API REST + Postgres + Auth│
└──────────────┘               │ (futuro) Edge Functions:  │──▶ Claude (escaneo)
                               │ (futuro) Storage          │
                               └─────────────▲─────────────┘
                                             │ (futuro)
                               ┌─────────────┴─────────────┐
                               │ Worker 3D: Python + GPU   │
                               └───────────────────────────┘
```

No hay API propia en Node.js: la app usa la API REST que genera Supabase, mediante `supabase_flutter`.

## Carpetas

| Carpeta | Qué contiene |
|---|---|
| `supabase/migrations/` | Tablas, validaciones y permisos. Se aplican a mano en SQL Editor. Un cambio = un archivo nuevo |
| `supabase/semilla_receta.sql` | Una receta de ejemplo |
| `lib/core/config.dart` | URL y clave pública de Supabase |
| `lib/logic/` | Reglas de negocio **puras** (sin Flutter): compras, búsqueda, validación, importación, lectura de ingredientes. Probadas en `test/` |
| `lib/services/` | Acceso a lo externo, detrás de interfaces. Aquí se conectará la API |
| `lib/state/` | `EstadoApp` (ChangeNotifier) + `EstadoScope` (InheritedNotifier). Guarda en la nube, o en local en pruebas |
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

### Servicios

| Servicio | Estado |
|---|---|
| `RepositorioNube` → `RepositorioSupabase` | ✅ recetas, despensa y compras |
| `ServicioSesion` → `ServicioSesionSupabase` | ✅ correo y contraseña |
| `web/cliente.html` + `cliente.js` → `receta_compartida()` | ✅ página de solo lectura para clientes, sin Flutter |
| `ServicioEscaneoOcr` → `web/ocr/lector.js` | ✅ OCR en el navegador: PaddleOCR en un worker (`tool/lector-ocr/`), Tesseract de respaldo · 🔜 ML Kit en Android/iOS · opcional: Edge Function con Claude (la clave solo vive ahí) |
| Archivos en Storage: `fotos`, `modelos` (dirección exacta) y `hojas` (privado) | ✅ |
| Video → modelo «pendiente» | 🔜 trabajo en el worker 3D |

## Worker 3D (futuro, Python)

- Convertir: OBJ/STL/FBX/USDZ → GLB optimizado + USDZ (Blender headless / `gltf-transform`).
- Video: extraer cuadros → reconstrucción → limpiar → escalar → exportar (RN-3D-04).
- Lee trabajos de `trabajos_3d`, actualiza `progreso` y `estado`, sube resultados a Storage.

## Despliegue

- **Frontend**: `.github/workflows/web.yml` → pruebas → `flutter build web --base-href /<repo>/` → GitHub Pages.
- **Base de datos**: pegar la migración en Supabase → SQL Editor, **antes** de publicar la app que la usa.
- **Cloudflare Pages** (⏳): `.github/workflows/cloudflare.yml`, con `web/_headers`. Se activa con la variable `CLOUDFLARE_PROYECTO`.
- Worker 3D: fuera de GitHub Pages (ver [07-roadmap.md](07-roadmap.md)).
