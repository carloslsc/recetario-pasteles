# Contexto para la IA · Recetario de pasteles

Lee esto antes de cambiar algo. Es el índice del contexto del proyecto.

## Qué es

App Flutter (web, Android, iOS; responsiva para teléfono, tablet/iPad mini y escritorio) para recetas de
pasteles: escanear, catálogo, importar hojas, buscar, compras con checks y modelos 3D (subir propio o
desde video). La app (v0.2) se publica en GitHub Pages y guarda en Supabase
(`supabase/migrations/`); el escaneo usa OCR en el navegador (`app/web/ocr/`) y el 3D en la
nube está planeado.

## Documentación (fuente de verdad)

| Archivo | Para qué |
|---|---|
| [docs/01-vision-y-alcance.md](docs/01-vision-y-alcance.md) | Objetivo, principios, qué entra en v0.1 |
| [docs/02-procesos.md](docs/02-procesos.md) | Flujos paso a paso (P-REC, P-ESC, P-IMP, P-COM, P-DES, P-BUS, P-3D-A, P-3D-B, P-VIS, P-SES, P-CLI, P-MAR, P-GAS) |
| [docs/03-reglas-de-negocio.md](docs/03-reglas-de-negocio.md) | **Todas las reglas con ID** (RN-UNI, RN-ING, RN-REC, RN-TAM, RN-BUS, RN-ESC, RN-IMP, RN-COM, RN-DES, RN-3D, RN-SEG, RN-CLI, RN-MAR, RN-GAS, RN-NUB, RN-UI) |
| [docs/04-modelo-de-datos.md](docs/04-modelo-de-datos.md) | Entidades y tablas de Supabase |
| [docs/05-arquitectura.md](docs/05-arquitectura.md) | Carpetas, servicios, Supabase, worker 3D |
| [docs/06-diseno-ui.md](docs/06-diseno-ui.md) | Paleta, tamaños de pantalla, pantallas y componentes |
| [docs/07-roadmap.md](docs/07-roadmap.md) | Fases y pendientes conocidos |

## Cómo trabajar en este repo

1. **Antes de cambiar comportamiento**, busca la regla en `docs/03` y su ID en el código (`grep RN-XXX-NN app/lib`).
2. **Si cambias una regla**, actualiza en el mismo cambio: el código, el doc 03 (y 02 si cambia el flujo) y la prueba en `app/test/`.
3. **Regla nueva** → nuevo ID consecutivo en su área, comentario `// RN-XXX-NN` donde se aplica, prueba.
4. La lógica de negocio vive en `app/lib/logic/` y no importa Flutter. Las pantallas solo presentan.
5. Todo lo escaneado o importado **pasa por la pantalla de comprobación** antes de guardarse (RN-ESC-04).
6. Nunca pongas claves secretas en la app (la de Claude va solo en una Edge Function; de Supabase, solo la `publishable`).
7. Textos de interfaz en español (México). Nombres de código en español, sin acentos.

## Versión de Flutter

Flutter **3.16.2** / Dart 3.2.2 (local y en `.github/workflows/web.yml`). Por eso:
`MaterialStateProperty` (no `WidgetStateProperty`), `withOpacity` (no `withValues`), `google_fonts` fijado en
6.1.0. Si se actualiza Flutter, cambiar también el workflow.

## Comandos (desde `app/`)

```bash
flutter pub get
flutter analyze        # debe quedar en "No issues found!"
flutter test           # pruebas de reglas de negocio
flutter run -d chrome  # desarrollo
bash tool/lector-ocr/preparar.sh   # lector PaddleOCR, antes de compilar; requiere Node. Sin él se lee con Tesseract
flutter build web --release --base-href /<repositorio>/
```

En Windows, si la ruta del proyecto es muy larga, `flutter build web` falla al escribir archivos: compila
desde una unidad corta (`subst R: <ruta>\app`, luego `cd R:\`).

## Mapa rápido de `app/lib`

- `core/` unidades y texto · `models/` entidades · `logic/` reglas puras · `services/` integraciones
  (Supabase, sesión, escaneo OCR, URL local) · `state/estado_app.dart` estado y persistencia · `ui/` tema y componentes ·
  `screens/` pantallas (`shell.dart` = navegación responsiva) · `data/datos_ejemplo.dart` datos iniciales.
