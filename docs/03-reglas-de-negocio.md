# 03 · Reglas de negocio

Cada regla tiene un **ID estable** (`RN-ÁREA-NN`). El código las cita en comentarios, así que
si cambias una regla, busca su ID en `app/lib/` y actualiza ambos lados.

Estado: ✅ implementada en la versión preliminar · 🔜 pendiente (requiere backend) · 📝 decisión tomada, aún sin código.

---

## RN-UNI · Unidades de medida

| ID | Regla | Estado | Dónde |
|---|---|---|---|
| RN-UNI-01 | Unidades permitidas: `g`, `kg`, `ml`, `l`, `taza`, `cda`, `cdta`, `pza`. | ✅ | `core/unidades.dart` |
| RN-UNI-02 | Cada unidad pertenece a un tipo: **masa** (g, kg), **volumen** (ml, l, taza, cda, cdta) o **piezas** (pza). | ✅ | `core/unidades.dart` |
| RN-UNI-03 | Equivalencias fijas: 1 kg = 1000 g · 1 l = 1000 ml · 1 taza = 240 ml · 1 cda = 15 ml · 1 cdta = 5 ml. | ✅ | `Unidad.factorBase` |
| RN-UNI-04 | Para sumar o comparar, todo se convierte a la unidad base de su tipo: g, ml o pza. | ✅ | `Unidad.aBase` |
| RN-UNI-05 | **Nunca** se suman cantidades de tipos distintos (no se convierte masa a volumen). Si el mismo ingrediente aparece en g y en ml, son dos líneas distintas. | ✅ | `logic/compras.dart` |
| RN-UNI-06 | Se aceptan fracciones al capturar: `1/2`, `½`, `1 ½`, `0,5`. Al mostrar volumen o piezas se usan ⅛ ¼ ⅓ ½ ⅔ ¾. | ✅ | `leerCantidad`, `formatearCantidad` |
| RN-UNI-07 | Al mostrar: ≥ 1000 g se muestra en kg y ≥ 1000 ml en l, con 1 decimal; las piezas se redondean hacia arriba. | ✅ | `formatearBase` |
| RN-UNI-08 | Sinónimos de unidades al leer texto: «gr», «gramos», «tz», «cucharada», «lata»→pza, etc. | ✅ | `Unidad.desdeTexto` |

## RN-ING · Ingredientes

| ID | Regla | Estado | Dónde |
|---|---|---|---|
| RN-ING-01 | Un ingrediente de receta tiene: nombre, cantidad (> 0), unidad, texto original (opcional) y confianza (0–1). | ✅ | `models/receta.dart` |
| RN-ING-02 | Dos ingredientes son «el mismo» si coinciden su **clave**: nombre sin acentos, en minúsculas, en singular («limones» = «limón») y pasado por la tabla de sinónimos (ej. «maicena» = «fécula de maíz», «harina» = «harina de trigo», «huevo» = «huevos»). | ✅ | `core/texto.dart` → `claveIngrediente` |
| RN-ING-03 | La tabla de sinónimos crecerá con las correcciones del usuario (diccionario personal). | 🔜 | API |

## RN-REC · Recetas

| ID | Regla | Estado | Dónde |
|---|---|---|---|
| RN-REC-01 | **Nombre** obligatorio, 2 a 80 caracteres. | ✅ bloquea | `logic/validacion.dart` |
| RN-REC-02 | Si ya existe una receta con el mismo nombre (sin acentos/mayúsculas) se **avisa**, pero se permite guardar. | ✅ aviso | `validarReceta` |
| RN-REC-03 | **Porciones** = lo que rinde **un** pastel; entre 1 y 200. | ✅ bloquea | `validarReceta` |
| RN-REC-04 | **Temperatura** del horno, si se indica, entre 100 y 260 °C. **Tiempo total** entre 1 min y 72 h. El **horneado** no puede ser mayor que el tiempo total. | ✅ bloquea | `validarReceta` |
| RN-REC-05 | Toda receta guarda su **origen**: manual, escaneo u hoja de cálculo. No cambia al editarla. | ✅ | `OrigenReceta` |
| RN-REC-06 | Al menos **1 ingrediente** con nombre y cantidad > 0. | ✅ bloquea | `validarReceta` |
| RN-REC-07 | Cantidades mayores a 20 kg / 20 l o 100 piezas generan un **aviso** («parece demasiado grande»). | ✅ aviso | `validarReceta` |
| RN-REC-08 | Sin pasos de preparación: solo **aviso**. | ✅ aviso | `validarReceta` |
| RN-REC-09 | El costo, si se indica, no puede ser negativo. Es el costo de **un** pastel. El costo por porción = costo ÷ porciones. | ✅ | `validarReceta`, detalle |
| RN-REC-10 | Al ver una receta, cambiar las porciones **escala** todas las cantidades por (porciones nuevas ÷ porciones originales) solo en pantalla; no modifica la receta. | ✅ | `receta_detalle_screen.dart` |
| RN-REC-11 | Eliminar una receta pide confirmación, la quita de la lista de compras y desvincula su modelo 3D (el modelo no se borra). | ✅ | `EstadoApp.eliminarReceta` |
| RN-REC-12 | Alérgenos sugeridos: Gluten, Lácteos, Huevo, Nueces, Cacahuate, Soya. | ✅ | `logic/alergenos.dart` |
| RN-REC-13 | Cada ingrediente pertenece a una **sección**: masa o base (la principal), relleno, glaseado, cubierta, betún, merengue o decoración. Los títulos solo se muestran si hay más de una. Quitar una sección pasa sus ingredientes a la principal. Compras suma todas juntas. Al escanear, los títulos de la hoja («Para el relleno») asignan la sección. | ✅ | `logic/secciones.dart` |
| RN-REC-14 | El orden de los ingredientes se cambia **arrastrando**, o con «Subir / Bajar / Pasar a…» de su menú. Al soltarlo bajo otro título, cambia de sección. | ✅ | `moverFila`, `receta_editor_screen.dart` |

## RN-TAM · Tamaños de pastel

| ID | Regla | Estado | Dónde |
|---|---|---|---|
| RN-TAM-01 | Un pastel puede tener varios tamaños. El de la receta capturada es uno de ellos (`tamanoBase` es su nombre); se agregan hasta 8 más, cada uno con nombre, porciones y precio. Sin tamaños adicionales, la receta funciona como siempre. | ✅ | `TamanoReceta`, `maxTamanos` |
| RN-TAM-02 | Con varios tamaños, todos llevan nombre (máx. 40) y no se repiten. Porciones de 1 a 200. | ✅ | `validarReceta` |
| RN-TAM-03 | Cantidad de un ingrediente en un tamaño: la **fijada a mano** para ese tamaño; si no, la de la receta × el factor. El factor es el que escriba el dueño o, si está vacío, porciones del tamaño ÷ porciones de la receta. El costo aproximado usa el factor. Los pasos, tiempos y temperatura son los mismos para todos. | ✅ | `cantidadEn`, `factorDe` |
| RN-TAM-04 | En Compras cada tamaño se cuenta aparte y usa sus cantidades; los gastos se reparten a «Panqué (Grande)». El carrito del catálogo pregunta el tamaño. Al quitar un tamaño, sale de la lista. | ✅ | `claveCompra`, `calcularCompras`, `agregarACompras` |
| RN-TAM-05 | El detalle permite elegir el tamaño y cambia cantidades, porciones, costo y precio. El cliente ve nombre, porciones y precio de cada tamaño; para compartir, todos deben tener precio. | ✅ | `recetaEn`, `cliente.js`, `faltaParaCliente` |

## RN-BUS · Búsqueda

| ID | Regla | Estado | Dónde |
|---|---|---|---|
| RN-BUS-01 | La búsqueda ignora mayúsculas y acentos. | ✅ | `logic/busqueda.dart` |
| RN-BUS-02 | Busca en nombre, categoría, ingredientes, molde y notas. **Todas** las palabras escritas deben aparecer en algún campo. | ✅ | `buscarRecetas` |
| RN-BUS-03 | Orden: coincidencias en el nombre primero (más si el nombre empieza con la palabra), luego en otros campos, luego las más recientes. | ✅ | `buscarRecetas` |
| RN-BUS-04 | Filtro «Con lo que tengo en casa»: compara la receta (1 pastel) con la despensa, ordena por menos ingredientes faltantes y oculta las que necesitan **más de 3** ingredientes que no alcanzan. | ✅ | `buscarRecetas`, `faltantesPara` |
| RN-BUS-05 | Filtros: categoría, tiempo máximo (1 h / 2 h), dificultad, sin alérgeno, con modelo 3D, favoritas. Se combinan con «Y». | ✅ | `FiltrosBusqueda` |

## RN-ESC · Escaneo de recetas

| ID | Regla | Estado | Dónde |
|---|---|---|---|
| RN-ESC-01 | Una receta por escaneo; de 1 a **5 páginas** en orden. | ✅ | `escanear_screen.dart` |
| RN-ESC-02 | La imagen se reduce a máx. 2400 px de ancho y calidad 85 antes de procesar. | ✅ | `ImagePicker` |
| RN-ESC-03 | Cada campo leído trae una **confianza** (0–1). Por debajo de **0.8** se marca en amarillo para revisar. Un ingrediente sin cantidad legible queda con cantidad 0 y confianza baja. | ✅ | `umbralConfianza`, `parsearIngrediente` |
| RN-ESC-04 | **Nada se guarda sin pasar por «Comprobar y editar».** Al guardar, el usuario confirma los campos y la confianza pasa a 1. | ✅ | `receta_editor_screen.dart` |
| RN-ESC-05 | La foto se lee **gratis y en el dispositivo** con OCR y no se envía a ningún servidor. Lee **PaddleOCR**, en segundo plano; si no se puede (sin memoria, sin descarga, tarda demasiado), lee Tesseract. Reglas propias ordenan el texto en receta. Solo web; en Android/iOS 🔜 (ML Kit / Apple Vision). Opción futura: Claude en una Edge Function, con la clave **solo** en el backend. | ✅ web | `web/ocr/lector.js`, `tool/lector-ocr/`, `lectura_receta.dart` |
| RN-ESC-06 | Al guardar una receta escaneada se guardan sus páginas (JPEG, máx. 1600 px) en un almacén **privado**: solo las ve el dueño, con direcciones que caducan en 1 h. Se borran con la receta. | ✅ | `_guardarHojas`, `hoja_original.dart`, bucket `hojas` |
| RN-ESC-07 | Validaciones de sentido común antes de mostrar: temperatura 100–260 °C, cantidades razonables (mismas de RN-REC). | ✅ | `validarReceta` |
| RN-ESC-08 | Solo con Tesseract: antes de leer se quitan sombras y manchas de luz, y la imagen se lleva a 1300 px en su lado corto. | ✅ | `lector.js` |
| RN-ESC-09 | Los errores de lectura se corrigen con un vocabulario de repostería («Acette» → «Aceite»). Un ingrediente con palabras adivinadas o desconocidas queda **por revisar**. Alérgenos sugeridos según ingredientes, siempre por confirmar. | ✅ | `lectura_receta.dart` |
| RN-ESC-10 | Los ingredientes «c/n» (cantidad necesaria) no llevan número: van a las **notas**. Lo ilegible también, como «Texto poco claro». | ✅ | `lectura_receta.dart` |
| RN-ESC-11 | Si el número no concuerda con la unidad («4 cucharadita», «1 tazas»), el ingrediente queda **por revisar**: el lector confunde 1 con 4. | ✅ | `lectura_receta.dart` |
| RN-ESC-12 | Se acepta PDF: cada página se dibuja como imagen en el dispositivo y cuenta para el máximo de 5. | ✅ web | `lector.js`, `escanear_screen.dart` |
| RN-ESC-13 | Cantidades poco creíbles (más de 20 piezas, tazas o cucharadas; fracciones como 1/33) quedan **por revisar**. | ✅ | `lectura_receta.dart` |
| RN-ESC-14 | Cada cantidad se une con el ingrediente de su renglón, aunque la hoja esté inclinada o curva. | ✅ | `tool/lector-ocr/renglones.js` |
| RN-ESC-15 | Si la hoja está de lado o de cabeza, se gira y se lee otra vez. | ✅ web | `tool/lector-ocr/worker.js` |
| RN-ESC-16 | Se reparan cantidades que el lector junta o confunde: «I cucharadita» → 1, «1/2taza» → 1/2 taza, «11/2» → 1 1/2, «I80 °C» → 180 °C. Si hubo que adivinar, el ingrediente queda **por revisar**. | ✅ | `_repararCantidades` |
| RN-ESC-17 | Los apuntes no se mezclan con la receta: los del margen izquierdo pasan al final, y los que siguen a los ingredientes van a las **notas**, por revisar. | ✅ | `renglones.js`, `lectura_receta.dart` |

## RN-IMP · Importación desde hojas

| ID | Regla | Estado | Dónde |
|---|---|---|---|
| RN-IMP-01 | Formatos: **.xlsx** y **.csv** (separador `,` `;` o tabulador, detectado solo). Máx. **5 MB** y **500 filas**. Se usa la primera hoja con datos. | ✅ | `logic/importacion.dart`, `importar_screen.dart` |
| RN-IMP-02 | La primera fila no vacía son los encabezados. Las columnas se asignan solas por palabras clave del encabezado; el usuario puede cambiarlas. | ✅ | `adivinarCampo` |
| RN-IMP-03 | Obligatorio asignar **Nombre** e **Ingredientes**. Dos columnas no pueden ir al mismo campo. | ✅ | `_faltaObligatorio` |
| RN-IMP-04 | Celda de ingredientes: separados por `;`, salto de línea o `|`. Cada uno se interpreta como «cantidad unidad nombre» o «nombre cantidad unidad». Pasos: por salto de línea, `;` o numeración «1.», «2)». | ✅ | `logic/ingredientes_texto.dart` |
| RN-IMP-05 | Cada fila queda **Lista**, **Duplicada** (ya existe una receta con ese nombre) o **Error** (no pasa una regla que bloquea). Las de error **no se importan** hasta corregirlas. | ✅ | `FilaImportada.estado` |
| RN-IMP-06 | Para duplicadas el usuario elige: actualizar la existente (conserva su favorita y su modelo 3D), guardar como nueva u omitir. Por defecto: actualizar. | ✅ | `AccionDuplicada`, `importarFilas` |
| RN-IMP-07 | Tiempos en texto: «80», «80 min», «1:20», «1 h 20». Si no se entiende (ej. «1:3O»), el campo queda vacío y marcado para revisar. | ✅ | `leerMinutos` |
| RN-IMP-08 | Toda fila se puede editar antes de importar, con el mismo formulario y validaciones que una receta normal. | ✅ | `revisar_importacion_screen.dart` |
| RN-IMP-09 | Google Sheets, sincronización diaria y foto de hoja de papel. | 🔜 | API |

## RN-COM · Compras

| ID | Regla | Estado | Dónde |
|---|---|---|---|
| RN-COM-01 | La lista se arma eligiendo recetas y **cuántos pasteles** de cada una (1 a 99). Poner 0 quita la receta. | ✅ | `EstadoApp.ponerPasteles` |
| RN-COM-02 | Necesitas = Σ (cantidad del ingrediente × número de pasteles), convertido a unidad base, sumando ingredientes con la misma clave (RN-ING-02) y tipo (RN-UNI-05). | ✅ | `calcularCompras` |
| RN-COM-03 | Comprar = máx(0, necesitas − lo que hay en la despensa). Si comprar = 0, la línea va a «Ya tengo». | ✅ | `LineaCompra.comprar` |
| RN-COM-04 | Costo aprox. de una línea = comprar × precio por unidad base de la despensa. Si no hay precio, no suma y se indica cuántas líneas no tienen precio. El total muestra solo lo **no marcado**. | ✅ | `compras_screen.dart` |
| RN-COM-05 | Cada línea se puede marcar/desmarcar (check). Los checks se identifican por la clave de la línea y se guardan. | ✅ | `EstadoApp.alternarComprado` |
| RN-COM-06 | «Guardar comprados en la despensa» suma a la despensa lo que se compró de cada línea marcada, lo registra como gasto (RN-GAS-01) y borra los checks. El botón va arriba de la lista. | ✅ | `guardarCompradosEnDespensa` |
| RN-COM-07 | Vaciar la lista pide confirmación. | ✅ | `compras_screen.dart` |
| RN-COM-08 | Compartir / imprimir la lista. | 🔜 | — |
| RN-COM-09 | Cada receta del catálogo y del buscador tiene un botón de carrito que suma 1 pastel a la lista y muestra cuántos lleva. | ✅ | `BotonCompras` |

## RN-DES · Despensa

| ID | Regla | Estado | Dónde |
|---|---|---|---|
| RN-DES-01 | Cada artículo tiene nombre, tipo (peso, volumen, piezas), cantidad en unidad base y precio aproximado opcional. | ✅ | `models/despensa.dart` |
| RN-DES-02 | En pantalla se captura en kg / l / piezas y el precio por kg / l / pieza; internamente se guarda por g / ml / pza. | ✅ | `despensa_screen.dart` |
| RN-DES-03 | Cantidad 0 = «Agotado» (se conserva el artículo para no perder su precio). | ✅ | `despensa_screen.dart` |
| RN-DES-04 | El ingrediente se elige de los que usan las recetas (cada uno una vez, según RN-ING-02), con buscador, y solo en las medidas que usan las recetas. | ✅ | `logic/despensa.dart`, `despensa_screen.dart` |
| RN-DES-05 | No se repite un ingrediente con el mismo tipo de medida: al elegir uno que ya está, se edita. Puede estar en dos medidas (peso y volumen) si las recetas lo usan así, porque no se convierten entre sí (RN-UNI-05). Repetidos anteriores se suman en Compras. | ✅ | `guardarItemDespensa`, `calcularCompras` |
| RN-DES-06 | Eliminar algo de la despensa pide confirmación. Se pierde su precio; los gastos ya registrados no cambian. | ✅ | `despensa_screen.dart` |

## RN-3D · Modelos 3D

| ID | Regla | Estado | Dónde |
|---|---|---|---|
| RN-3D-01 | Formatos aceptados al subir: **GLB, glTF, USDZ, OBJ, STL, FBX**. | ✅ | `Formato3D` |
| RN-3D-02 | Tamaño máximo por archivo subido: **50 MB** (límite del plan gratuito de Supabase). | ✅ | `tamanoMaximo3D`, bucket `modelos` |
| RN-3D-03 | GLB/glTF se muestran **al instante**. USDZ, OBJ, STL y FBX quedan «Pendiente de procesar» hasta que la API 3D los convierta. | ✅ | `modelos_screen.dart` |
| RN-3D-04 | La API 3D siempre entrega: `modelo.glb` (≤ ~8 MB, ~50 mil triángulos, texturas 2K), `modelo.usdz` (realidad aumentada en iPhone), `modelo_ligero.glb` y `miniatura.webp`. | 📝 | API 3D |
| RN-3D-05 | Una receta tiene **como máximo un** modelo principal. Un modelo puede no tener receta. Vincular un modelo a otra receta lo desvincula de la anterior, y al modelo que tuviera. | ✅ | `EstadoApp._vincular` |
| RN-3D-06 | Video para 3D: 45 a 90 s (máx. 120 s), una vuelta a la altura del plato y otra desde arriba. | ✅ límite / 🔜 guía | `modelos_screen.dart` |
| RN-3D-07 | El interior (capas) no sale del video exterior: el corte se dibuja con las capas de la receta o con un video de una rebanada. | 📝 | — |
| RN-3D-08 | El video original se borra después de procesar (o se conserva 30 días en almacenamiento barato). | 📝 | API 3D |
| RN-3D-09 | El archivo se guarda en Supabase Storage y la ficha en `modelos_3d`. Un `.glb` se comprueba antes de subirlo. Al eliminar el modelo se borra el archivo. | ✅ | `subirModelo`, `esGlb` |

## RN-SEG · Cuentas y seguridad

| ID | Regla | Estado | Dónde |
|---|---|---|---|
| RN-SEG-01 | Cada usuario solo ve y modifica sus datos. Sin sesión no hay acceso. Lo garantiza la base de datos (Row Level Security), no la app. | ✅ | `supabase/migrations/`, `RaizApp` |
| RN-SEG-02 | Las cuentas las crea el administrador en Supabase; la app no ofrece registro. | ✅ | `sesion_screen.dart` |
| RN-SEG-03 | Contraseña nueva de al menos 10 caracteres; al cambiarla se cierran las sesiones de los demás dispositivos. | ✅ | `cambiarContrasena` |
| RN-SEG-04 | El servidor envía encabezados de seguridad (CSP, HSTS, sin marcos). Requiere Cloudflare; GitHub Pages no los admite. | ⏳ cuenta | `app/web/_headers` |

## RN-CLI · Compartir con clientes

| ID | Regla | Estado | Dónde |
|---|---|---|---|
| RN-CLI-01 | Descripción para el cliente (máx. 600) y precio **no son obligatorios al guardar**. Si faltan, el catálogo muestra un icono; para compartir sí se piden. | ✅ | `faltaParaCliente`, `IconoPorCompletar` |
| RN-CLI-02 | El cliente ve **solo** la marca, nombre, foto, modelo 3D, descripción, precio (o la lista de tamaños con porciones y precio) y alérgenos. Nunca ingredientes, cantidades, pasos, notas, costo ni la hoja original: la base no se los entrega. | ✅ | `receta_compartida()` |
| RN-CLI-03 | Cada enlace lleva una clave aleatoria (UUID) después de «#». Solo da lectura de esa receta y se puede desactivar. | ✅ | `compartidos`, `enlaceCliente` |
| RN-CLI-06 | «Enviar por WhatsApp» abre WhatsApp con el mensaje listo (marca, nombre y enlace). La app no envía nada por su cuenta ni guarda teléfonos. | ✅ | `enlaceWhatsApp` |
| RN-CLI-07 | La tarjeta del cliente tiene fondo `#EFE6DB` sobre una página crema más clara (`#FAF6F0`); sus textos contrastan al menos 4.5:1. | ✅ | `web/cliente.html`, `logic/marca.dart` |
| RN-CLI-05 | Si hay foto y modelo 3D, se ve la foto con el botón «Ver en 3D»; si solo hay modelo, se abre directo. Si el modelo no carga, vuelve la foto. | ✅ | `cliente.js` |
| RN-CLI-04 | Fotos: JPG, PNG o WebP, máx. 5 MB, reducidas a 1600 px y sin datos ocultos. Son visibles para quien tenga su dirección exacta, aun después de dejar de compartir. | ✅ | bucket `fotos` |

## RN-MAR · Marca de la empresa

| ID | Regla | Estado | Dónde |
|---|---|---|---|
| RN-MAR-01 | Un logo y un nombre (máx. 60) por cuenta, opcionales. Aparecen en todos los enlaces compartidos, también en los ya enviados. | ✅ | `ajustes_screen.dart`, tabla `ajustes` |
| RN-MAR-02 | 8 fuentes para el nombre, con los archivos en la propia página (no se piden a Google desde la página del cliente). | ✅ | `FuenteMarca`, `web/fuentes/` |
| RN-MAR-03 | Color de una paleta o `#RRGGBB`. Si se lee mal sobre la tarjeta del cliente (contraste < 3) se avisa, sin impedirlo. | ✅ | `logic/marca.dart` |
| RN-MAR-04 | El dueño agrega y quita alérgenos del catálogo (máx. 40, sin repetidos). Los propios se sugieren al escanear si su nombre aparece en los ingredientes. El editor y el filtro «Sin …» ofrecen el catálogo más los que ya usan las recetas; acentos y mayúsculas no cuentan. | ✅ | `logic/alergenos.dart`, `ajustes_screen.dart` |
| RN-MAR-05 | Quitar un alérgeno del catálogo **no lo borra de las recetas** que lo usan ni de sus enlaces. | ✅ | `opcionesAlergenos` |
| RN-MAR-06 | En la web, el logo es el icono de la pestaña y la empresa su título, en el recetario y en la página del cliente. Sin logo o sin empresa quedan los del recetario. | ✅ web | `web/pestana.js`, `main.dart` |

## RN-GAS · Gastos (vista de administrador)

| ID | Regla | Estado | Dónde |
|---|---|---|---|
| RN-GAS-01 | Un gasto se registra al «Guardar comprados en la despensa» (fecha de hoy), y al agregar o aumentar algo en Despensa: hoy si «Lo compré hoy» está marcado (así empieza al agregar; al editar, no), o en la fecha que se elija al desmarcarlo. Sin fecha no se registra. La despensa muestra la última compra. No se registran compras anteriores a esta función. | ✅ | `EstadoApp`, tabla `gastos` |
| RN-GAS-02 | Costo = cantidad comprada × precio de la despensa; se puede corregir con lo pagado. Sin precio **no suma** y se avisa; al ponerlo, también queda en la despensa si no tenía. | ✅ | `ponerCosto`, `gastos_screen.dart` |
| RN-GAS-03 | Se agrupa por día, semana (de lunes a domingo) o mes, según la fecha del dispositivo al comprar. | ✅ | `Periodo` |
| RN-GAS-04 | El gasto de un ingrediente se reparte entre los pasteles según cuánto necesita cada uno. Lo agregado directo en Despensa va a «Sin pastel asignado». | ✅ | `LineaCompra.porReceta`, `ResumenGastos` |
| RN-GAS-05 | Eliminar un gasto pide confirmación y no cambia la despensa. | ✅ | `eliminarGasto` |

## RN-NUB · Guardado en la nube

| ID | Regla | Estado | Dónde |
|---|---|---|---|
| RN-NUB-01 | Cada cambio se envía al momento y solo se envía lo que cambió. Si se edita lo mismo en dos equipos, gana el último guardado. | ✅ | `EstadoApp._guardarNube` |
| RN-NUB-02 | Si un cambio no se pudo guardar se avisa en cualquier pantalla, con «Reintentar». Cerrar sesión con cambios pendientes pide confirmación. | ✅ | `RecetarioApp` |
| RN-NUB-03 | Las reglas que bloquean (RN-REC-01, 03, 04, 06, 09) también se validan en la base de datos. | ✅ | `supabase/migrations/` |
| RN-NUB-04 | Al publicar una versión, el navegador debe usar todos los archivos nuevos (también iconos): el service worker pregunta siempre al servidor. | ✅ | `app/tool/revalidar_archivos.sh`, workflows |

## RN-UI · Interfaz

| ID | Regla | Estado | Dónde |
|---|---|---|---|
| RN-UI-01 | Responsivo: **< 600 px** teléfono (barra inferior con 5 secciones: Recetas, Buscar, Escanear, Compras, 3D) · **600–1099 px** tablet/iPad mini (riel lateral con todas) · **≥ 1100 px** escritorio (menú lateral extendido). | ✅ | `screens/shell.dart`, `Pantalla` |
| RN-UI-02 | Áreas táctiles de al menos 44–48 px; textos con contraste ≥ 4.5:1; botones de solo ícono con `tooltip`. | ✅ | `ui/tema.dart` |
| RN-UI-03 | Toda acción destructiva (eliminar, vaciar, restablecer) pide confirmación. | ✅ | `confirmar()` |
| RN-UI-04 | Idioma de la interfaz: español (México). Moneda: pesos con `$` y separador de miles. | ✅ | `formatearDinero` |
| RN-UI-05 | Campos dudosos (escaneo/importación) en **amarillo**; errores que bloquean en **rosa/rojo**; correcto en **verde**. | ✅ | editor, revisión |
