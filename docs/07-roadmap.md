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

Al empezar uno, escribir antes sus reglas en `03` y su flujo en `02`. Los números no cambian; el orden
dentro de cada tabla es el recomendado.

### Seguridad

| # | Pendiente | Qué incluye | Quién |
|---|---|---|---|
| P15 | **Cerrar el registro de cuentas** | Supabase → Authentication → Sign In / Providers → apagar «Allow new users to sign up». Abierto al 24 dic 2026 | Dueño |
| P16 | **Cambiar la contraseña del recetario** | Menú ⋮ → Cambiar contraseña (la actual se compartió por chat) | Dueño |
| P17 | **Verificación en dos pasos en las cuentas** | GitHub, Supabase, Cloudflare y Hosting México (dominio) | Dueño |
| P3 | **Cloudflare Access en el recetario** | Código al correo antes de abrir el sitio privado | Ambos, después de P19 |
| P1 | **Enlaces que caducan** | Fecha límite por enlace (propuesta: 30 días) y poder renovarlo | Desarrollo + SQL |
| P4 | **Descargar copia** | Archivo con recetas, despensa, compras y gastos; opción para restaurarlo | Desarrollo |
| P18 | **Verificación en dos pasos dentro de la app** | Aplazada por el dueño | — |

### Dominio y páginas públicas

Decidido: solo hay dominio (Hosting México), sin hosting; se usa Cloudflare Pages gratis y Supabase, sin servidor propio.

| # | Pendiente | Qué incluye | Quién |
|---|---|---|---|
| P19 | **Recetario en Cloudflare Pages** | Cuenta, token en GitHub Secrets y variable `CLOUDFLARE_PROYECTO`; el workflow `cloudflare.yml` crea el proyecto y publica | Dueño, con instrucciones |
| P20 | **Conectar el dominio** | Agregarlo a Cloudflare (plan Free) y cambiar los nameservers en Hosting México. Antes, revisar si ya tiene correos o página | Dueño |
| P14 | **Catálogo para clientes** | Página pública con los pasteles marcados «Mostrar en el catálogo» y detalle como `cliente.html`. Por definir: botón «Pedir por WhatsApp» y número | Desarrollo + SQL |
| P2 | **Dos sitios separados** | `dominio` = catálogo y detalle; `app.dominio` = recetario privado. Los enlaces de cliente deben usar el dominio público | Desarrollo, después de P14 y P20 |
| P21 | **Apagar GitHub Pages** | Al final; antes, decidir qué pasa con los enlaces ya enviados, que apuntan ahí | Ambos |

### Funciones

| # | Pendiente | Qué incluye | Depende de |
|---|---|---|---|
| P13 | **Confirmar al eliminar de la despensa** | Mensaje «Se quitará de tu despensa junto con su precio. Tus gastos en Administrador no cambian». Propuesta: no borrar los gastos | Decisión del dueño |
| P10 | **Mejorar el escáner** | Propuesta: cambiar Tesseract por PaddleOCR (PP-OCRv5 latino) en el navegador, gratis y sin servidor. En las 2 hojas de prueba leyó bien todas las cantidades impresas. Página de prueba publicada en `/prueba-ocr/` (`app/tool/prueba-ocr/`): en Chrome de PC, 4.5–5.7 s por foto; con CPU 4 veces más lenta (simulada), 38 s. Falta medir en teléfono. Al integrarlo: usar un worker (no congelar la pantalla) y resolver que necesita `unsafe-eval` | Decisión del dueño |
| P22 | **Tazas a gramos** | Tabla de peso por taza para que un ingrediente no salga en dos líneas de Compras | Decisión del dueño |
| P23 | **Otros gastos operativos** | Anotar gas, luz, empaques y mano de obra en Administrador | Decisión del dueño + SQL |
| P24 | **Ordenar ingredientes arrastrando** | En el editor de recetas (nueva, editar y revisión del escaneo), arrastrar cada ingrediente para cambiar el orden en que se muestra; que funcione con el dedo y con teclado | — |
| P25 | **Sección de rellenos** | Que la receta separe los ingredientes del relleno en su propia sección. Al escanear, si la hoja trae un título como «Relleno», lo que sigue va ahí, por confirmar en la revisión (RN-ESC-04). Compras sigue sumando todo. Por definir: si también se separan glaseado y decoración, y los pasos | Decisión del dueño; revisar si requiere SQL |
| P26 | **Precios por tamaño de pastel** | Cada pastel puede tener varios tamaños (por ejemplo chico, mediano y grande, o por porciones o molde), cada uno con su precio; se muestran en la vista del cliente y en el catálogo | Decisión del dueño (qué tamaños) + SQL |
| P27 | **Receta según el tamaño** | Apartado extra al crear una receta para elegir, según el tamaño, qué receta o cantidades se usan; Compras y gastos calculan con la del tamaño elegido. Por definir: si cada tamaño tiene sus propias cantidades o se eligen recetas ya guardadas | Decisión del dueño, después de P26 |
| P28 | **Logo en la pestaña (web)** | El logo guardado en Ajustes como icono de la pestaña del navegador, con el nombre de la empresa como título; en el recetario, la página del cliente y el catálogo. Sin logo, queda el icono actual | — |
| P12 | **Modelo 3D desde fotos** | Propuesta: Edge Function + API de pago por modelo; alternativa gratis: app de fotogrametría y subir el GLB | Decisión del dueño |
| P11 | **Modelo 3D desde video** | Servidor con GPU (RN-3D-04, RN-3D-08) | Presupuesto |

### Pruebas con la cuenta y el teléfono reales (dueño)

Guardar un alérgeno, un gasto y una fecha de compra; subir logo, foto y modelo 3D; enviar un enlace por
WhatsApp; escanear con la cámara.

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
