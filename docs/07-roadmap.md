# 07 · Plan de trabajo

| Fase | Qué | Estado |
|---|---|---|
| 0 | Repositorio, documentación, CI | ✅ |
| 1 | **Frontend preliminar** en GitHub Pages con datos locales y servicios simulados | ✅ v0.1 |
| 2 | Supabase: tablas, inicio de sesión, RLS; recetas, despensa y compras en la nube | ✅ v0.2 |
| 3 | Supabase Storage: fotos de recetas | ⏳ |
| 4 | Escaneo real: OCR gratuito en el navegador | ✅ web |
| 4b | Escaneo en Android/iOS (ML Kit) y, opcional, lectura con Claude para apuntes a mano | ⏳ |
| 5 | Subir modelo 3D propio a Storage + conversión de formatos | ⏳ |
| 6 | Worker 3D: video → GLB/USDZ (Modal u Oracle Always Free) | ⏳ |
| 7 | Google Sheets, foto de hoja, compartir lista, apps en tiendas | ⏳ |

## Lista de pendientes (pedidos del dueño, dic 2026)

En el orden recomendado. Al empezar uno, escribir antes sus reglas en `03` y su flujo en `02`.

| # | Pendiente | Qué incluye | Depende de |
|---|---|---|---|
| P1 | **Descargar copia** | Archivo con recetas, despensa y compras; opción para restaurarlo | — |
| P2 | **Proteger la edición** (✅ Login una vez por dispositivo) | Hoy no hay login (RN-SEG-01): un cliente con el enlace podría borrar recetas. Los clientes solo deben ver lo compartido | Decisión del dueño |
| P3 | **Guardar imágenes** (✅ foto del pastel; falta la hoja original) | Fotos de la receta y del pastel en Supabase Storage (RN-ESC-06) | SQL de Storage |
| P4 | **Guardar modelos 3D** | Archivos y ficha del modelo en la nube (hoy se pierden al recargar, RN-3D-09) | SQL de Storage |
| P5 | **Ajustes** | Pestaña con logo, nombre de la empresa, fuente y color del nombre, y vista previa | P3 (logo) |
| P6 | **Página para clientes** (✅ básica; falta logo, empresa y 3D) | Plantilla pública de solo lectura con logo, nombre de la empresa e imagen o modelo 3D | P2, P3, P4, P5 |
| P7 | **Compartir con clientes** (✅ Falta el modelo 3D) | Botón en la receta que crea el enlace a P6; poder dejar de compartir | P6 |
| P8 | **Mejorar el escáner** | ✅ varias fotos a la vez y PDF; falta corregir fallas vistas con la cámara real | Pruebas en teléfono |
| P10 | **Servidor con más seguridad** (Cloudflare Pages) | Preparado; falta la cuenta | Cuenta del dueño |
| P9 | **Modelo 3D desde video** | Servidor con GPU (RN-3D-04, RN-3D-08) | P4, presupuesto |

## Pendientes conocidos de la v0.1

- El OCR lee bien el texto impreso, pero falla con los apuntes a mano; quedan en las notas como «Texto poco claro».
- El escaneo solo funciona en la versión web.
- Los modelos subidos y los videos no se guardan al recargar.
- Grabar video en web depende del navegador; en escritorio abre el selector de archivos.
- `.gltf` con archivos externos no se puede ver (usar `.glb`).
- GitHub Pages no permite uso comercial tipo SaaS: para producción, mover el frontend a otro hosting.
