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
| P10 | **Mejorar el escáner** | Propuesta: cambiar Tesseract por PaddleOCR (PP-OCRv5 latino) en el navegador, gratis y sin servidor. En las 2 hojas de prueba leyó bien todas las cantidades impresas (medido en PC, falta en navegador y teléfono) | Decisión del dueño |
| P11 | **Modelo 3D desde video** | Servidor con GPU (RN-3D-04, RN-3D-08) | Presupuesto |
| P12 | **Modelo 3D desde fotos** | Propuesta: Edge Function + API de pago por modelo; alternativa gratis: app de fotogrametría y subir el GLB | Decisión del dueño |
| P13 | **Confirmar al eliminar de la despensa** | Mensaje «Se quitará de tu despensa junto con su precio. Tus gastos en Administrador no cambian». Propuesta: no borrar los gastos | Decisión del dueño |
| P14 | **Dominio propio y catálogo para clientes** | Página pública con los pasteles que el dueño marque y detalle como el actual (`cliente.html`). Archivos estáticos + Supabase, sin servidor propio; propuesta: alojarlos en el cPanel del dueño | Decisión del dueño, datos del dominio y SQL |

Aplazado por el dueño: verificación en dos pasos.

Hecho: fondo de la tarjeta del cliente; vista de administrador con gastos; ajustes de marca; catálogo de alérgenos; enviar por WhatsApp; marca y modelo 3D en la página del cliente; modelos 3D y hoja original en la nube; PDF y varias fotos en el escáner; descripción, precio y foto para el cliente, con icono si faltan;
enlace de solo lectura; login una vez por dispositivo; cambiar contraseña.

## Pendientes conocidos de la v0.1

- El OCR lee bien el texto impreso, pero falla con los apuntes a mano; quedan en las notas como «Texto poco claro».
- El escaneo solo funciona en la versión web.
- Los videos no se guardan ni se convierten.
- El plan gratuito de Supabase da 1 GB para archivos en total.
- Grabar video en web depende del navegador; en escritorio abre el selector de archivos.
- `.gltf` con archivos externos no se puede ver (usar `.glb`).
- GitHub Pages no permite uso comercial tipo SaaS: para producción, mover el frontend a otro hosting.
