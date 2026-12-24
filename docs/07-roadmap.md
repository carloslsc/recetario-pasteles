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

En el orden recomendado; el dueño va a agregar más antes de seguir. Al empezar uno, escribir antes sus
reglas en `03` y su flujo en `02`.

| # | Pendiente | Qué incluye | Depende de |
|---|---|---|---|
| P1 | **Enlaces que caducan** | Fecha límite por enlace (propuesta: 30 días) y poder renovarlo | SQL |
| P2 | **Dos sitios en Cloudflare Pages** | Uno solo con la página del cliente y otro con el catálogo. Apagar GitHub Pages al final | Cuenta del dueño |
| P3 | **Cloudflare Access en el catálogo** | Código al correo antes de abrir el sitio de administración | P2 |
| P4 | **Descargar copia** | Archivo con recetas, despensa y compras; opción para restaurarlo | — |
| P5 | **Ajustes** | Pestaña con logo, nombre de la empresa, fuente y color del nombre, y vista previa | SQL |
| P6 | **Logo y nombre en la página del cliente** | Aplicar lo elegido en Ajustes | P5 |
| P7 | **Guardar modelos 3D** | Archivos y ficha en la nube (hoy se pierden al recargar, RN-3D-09) | SQL |
| P8 | **Modelo 3D en la página del cliente** | Verlo y girarlo desde el enlace | P7 |
| P9 | **Guardar la foto de la hoja original** | Compararla después con la receta (RN-ESC-06) | — |
| P10 | **Mejorar el escáner** | Corregir fallas vistas con la cámara real | Pruebas en teléfono |
| P11 | **Modelo 3D desde video** | Servidor con GPU (RN-3D-04, RN-3D-08) | P7, presupuesto |

Aplazado por el dueño: verificación en dos pasos.

Hecho: PDF y varias fotos en el escáner; descripción, precio y foto para el cliente, con icono si faltan;
enlace de solo lectura; login una vez por dispositivo; cambiar contraseña.

## Pendientes conocidos de la v0.1

- El OCR lee bien el texto impreso, pero falla con los apuntes a mano; quedan en las notas como «Texto poco claro».
- El escaneo solo funciona en la versión web.
- Los modelos subidos y los videos no se guardan al recargar.
- Grabar video en web depende del navegador; en escritorio abre el selector de archivos.
- `.gltf` con archivos externos no se puede ver (usar `.glb`).
- GitHub Pages no permite uso comercial tipo SaaS: para producción, mover el frontend a otro hosting.
