# Recetario de pasteles

App Flutter responsiva (web, teléfono, tablet) para escanear, organizar, buscar y comprar para tus recetas
de pasteles, con modelos 3D. Versión **v0.2**: recetas, despensa y compras se guardan en Supabase, por usuario.

## Probar en tu equipo

Requisitos: Flutter 3.16.2 o compatible.

```bash
cd app
flutter pub get
flutter test
flutter run -d chrome
```

## Base de datos (Supabase, una sola vez)

1. **Authentication → Users → Add user**: crea tu usuario.
2. **SQL Editor**: ejecuta, en orden, los archivos de `supabase/migrations/`. El `20261224` abría la base sin login y
   el `20261225` la vuelve a cerrar: no ejecutes el `20261224` solo.
3. Opcional: ejecuta `supabase/semilla_receta.sql` para agregar una receta de ejemplo.

La conexión está en `app/lib/core/config.dart` (solo la clave pública).

## Publicar en GitHub Pages

1. Crea un repositorio en GitHub (por ejemplo `recetario`) y sube esta carpeta a la rama `main`.
2. En el repositorio: **Settings → Pages → Build and deployment → Source: GitHub Actions**.
3. Cada `push` a `main` que toque `app/` ejecuta `.github/workflows/web.yml`: pruebas → compilación →
   publicación. También puedes lanzarlo a mano en la pestaña **Actions**.
4. La app queda en `https://<tu-usuario>.github.io/<repositorio>/`.

## Qué funciona y qué está simulado

- ✅ Catálogo, detalle, editor, búsqueda, compras con checks, despensa, importar Excel/CSV con revisión,
  visor 3D, subir GLB/glTF.
- ✅ Escanear recetas en la versión web: OCR gratuito en el navegador (la foto no se envía). Falla con apuntes a mano.
- 🧪 Simulado: el modelo 3D desde video, y los modelos subidos se pierden al recargar.

## Probar la conexión con Supabase

`tools/probar_api.mjs` prueba recetas, despensa, compras, validaciones y permisos. Usa registros temporales y los borra. En PowerShell:

```powershell
$env:RECETARIO_CORREO = "tu correo"; $env:RECETARIO_CONTRASENA = "tu contraseña"
node tools/probar_api.mjs
```

## Documentación

Procesos, reglas de negocio, datos y arquitectura en [docs/](docs/). Contexto para asistentes de IA en
[CLAUDE.md](CLAUDE.md).

## Herramientas

`tools/generar_pastel_glb.mjs` genera el modelo de demostración (`node tools/generar_pastel_glb.mjs app/assets/models/pastel_demo.glb`).
