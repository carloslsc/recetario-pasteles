# Recetario de pasteles

App Flutter responsiva (web, teléfono, tablet) para escanear, organizar, buscar y comprar para tus recetas
de pasteles, con modelos 3D. Versión preliminar **v0.1**: solo frontend, datos en el navegador.

## Probar en tu equipo

Requisitos: Flutter 3.16.2 o compatible.

```bash
cd app
flutter pub get
flutter test
flutter run -d chrome
```

## Publicar en GitHub Pages

1. Crea un repositorio en GitHub (por ejemplo `recetario`) y sube esta carpeta a la rama `main`.
2. En el repositorio: **Settings → Pages → Build and deployment → Source: GitHub Actions**.
3. Cada `push` a `main` que toque `app/` ejecuta `.github/workflows/web.yml`: pruebas → compilación →
   publicación. También puedes lanzarlo a mano en la pestaña **Actions**.
4. La app queda en `https://<tu-usuario>.github.io/<repositorio>/`.

## Qué funciona y qué está simulado

- ✅ Catálogo, detalle, editor, búsqueda, compras con checks, despensa, importar Excel/CSV con revisión,
  visor 3D, subir GLB/glTF.
- 🧪 Simulado: la lectura del escaneo (la cámara y la pantalla de revisión sí funcionan), el modelo 3D desde
  video, y los modelos subidos se pierden al recargar.

## Documentación

Procesos, reglas de negocio, datos y arquitectura en [docs/](docs/). Contexto para asistentes de IA en
[CLAUDE.md](CLAUDE.md).

## Herramientas

`tools/generar_pastel_glb.mjs` genera el modelo de demostración (`node tools/generar_pastel_glb.mjs app/assets/models/pastel_demo.glb`).
