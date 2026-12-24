# 02 · Procesos

Cada proceso tiene un ID (`P-XXX`). Las reglas que aplica cada paso están en
[03-reglas-de-negocio.md](03-reglas-de-negocio.md).

Leyenda: ✅ funciona en la versión preliminar · 🔜 necesita backend.

---

## P-REC · Crear, ver, editar y eliminar recetas

1. **Crear**: Inicio → botón «Nueva receta» → formulario (`RecetaEditorScreen`, modo `nueva`). ✅
2. **Ver**: tocar una receta → `RecetaDetalleScreen`: ilustración o botón 3D, datos clave, alérgenos,
   escalador de porciones (RN-REC-10), ingredientes con check, pasos y notas. ✅
3. **Editar**: ícono lápiz → mismo formulario en modo `editar`. Al guardar se valida (RN-REC-01…09). ✅
4. **Favorita**: ícono corazón. ✅
5. **Eliminar**: ícono basura → confirmación → RN-REC-11. ✅
6. **Agregar a compras**: botón inferior del detalle → suma 1 pastel a la lista (P-COM). ✅
7. **Tamaños** (RN-TAM): en el editor, «Agregar tamaño» → nombre, porciones y precio; las cantidades se calculan solas y se
   pueden ajustar por ingrediente. En el detalle se elige el tamaño, y a Compras va el elegido. ✅

## P-ESC · Escanear una receta en papel

```
Tomar/elegir fotos (1–5) → Leer receta → Comprobar y editar → Guardar → Detalle
```

1. Sección **Escanear**: «Tomar foto» (cámara) o «Elegir de la galería». Se pueden agregar hasta 5 páginas
   y quitar cualquiera (RN-ESC-01, RN-ESC-02). ✅
2. «Leer receta» pasa las páginas a `ServicioEscaneo.procesar()`. ✅ web
   - `ServicioEscaneoOcr`: lee el texto en el navegador, endereza la hoja si está girada y arma la receta con
     **confianza por campo** (RN-ESC-05, RN-ESC-09, RN-ESC-10, RN-ESC-14 a RN-ESC-17).
   - El botón dice qué página se está leyendo. La primera vez se descargan unos 22 MB.
   - De un PDF se leen sus páginas como imágenes (RN-ESC-12).
   - Si no hay texto legible, avisa y conserva las fotos. En Android/iOS todavía no está disponible 🔜.
3. **Comprobar y editar** (`RecetaEditorScreen`, modo `revisarEscaneo`): ✅
   - Aviso con el número de campos por revisar; los dudosos (confianza < 0.8) en amarillo con el texto leído
     («Se leyó: …») (RN-ESC-03, RN-UI-05).
   - Botón «Ver foto» para comparar con la imagen original.
   - Todo es editable; nada se guarda sin este paso (RN-ESC-04).
4. **Guardar**: valida, la receta queda con origen «Escaneada», se guarda la foto de la hoja (RN-ESC-06) y abre su
   detalle, donde está «Ver hoja original». ✅

## P-IMP · Importar recetas desde hojas

```
Elegir archivo → Relacionar columnas → Comprobar y editar → Importar
```

1. Sección **Importar hojas** → «Elegir archivo» (.xlsx o .csv) (RN-IMP-01). ✅
2. **Relacionar columnas**: cada encabezado se asigna solo a un campo (RN-IMP-02); el usuario lo cambia
   con la lista desplegable. Se exige Nombre e Ingredientes (RN-IMP-03). ✅
3. **Comprobar y editar** (`RevisarImportacionScreen`): ✅
   - Contadores: listas / duplicadas / con errores (RN-IMP-05). Filtros por estado.
   - Cada fila muestra sus problemas; las duplicadas permiten elegir actualizar / nueva / omitir (RN-IMP-06).
   - «Editar» abre el formulario normal (modo `revisarImportacion`); al volver se revalida la fila (RN-IMP-08).
4. **Importar N recetas**: guarda las filas que se pueden importar, regresa al catálogo y muestra cuántas
   se importaron. Las filas con error se quedan fuera. ✅
5. Google Sheets, sincronización y foto de hoja de papel (RN-IMP-09). 🔜

## P-COM · Administrar compras

1. Sección **Compras** → «¿Qué vas a hornear?»: lista de recetas elegidas con contador de pasteles
   (RN-COM-01). «Agregar receta» suma otra. También con el carrito de
   cada receta en Inicio y Buscar (RN-COM-09). ✅
2. La app calcula al instante (RN-COM-02, RN-COM-03, RN-UNI-05):
   `necesitas = Σ cantidad × pasteles` → `comprar = máx(0, necesitas − despensa)`. ✅
3. Pestañas **Por comprar** y **Ya tengo**. Cada línea: necesitas, tienes, comprar y costo aprox. (RN-COM-04). ✅
4. Marcar con **check** lo que vas comprando (RN-COM-05). El resumen muestra «marcados X de Y» y el costo
   de lo que falta. ✅
5. «Guardar comprados en la despensa», arriba de la lista (RN-COM-06) → la despensa sube y la lista se recalcula. ✅
6. «Vaciar lista» con confirmación (RN-COM-07). ✅

## P-DES · Despensa

1. Sección **Despensa** (o «Editar despensa» desde Compras). ✅
2. Agregar: elegir el ingrediente con el buscador (RN-DES-04); si ya está, se edita (RN-DES-05).
   Luego, igual que al editar: tipo (peso, volumen, piezas), cantidad en kg / l / piezas y precio aprox.
   (RN-DES-01, RN-DES-02). ✅
3. Eliminar desde el mismo diálogo. ✅

## P-GAS · Ver gastos (administrador)

1. Sección **Administrador** (en teléfono: menú ⋮ de Inicio, o «Ver gastos» en Compras). ✅
2. Elegir Día, Semana o Mes (RN-GAS-03). Tocar una barra o usar las flechas cambia el periodo. ✅
3. Se ve el total, el periodo anterior, el gasto por pastel y por ingrediente (RN-GAS-04) y cada compra. ✅
4. Tocar una compra permite poner lo pagado o eliminarla (RN-GAS-02, RN-GAS-05). ✅

## P-BUS · Buscar recetas

1. Escribir en el buscador de Inicio lleva a la sección **Buscar**. ✅
2. Texto libre sin acentos ni mayúsculas (RN-BUS-01, RN-BUS-02), ordenado por relevancia (RN-BUS-03). ✅
3. Filtros combinables (RN-BUS-05) y «Con lo que tengo en casa» (RN-BUS-04), que muestra qué falta. ✅

## P-3D-A · Subir un modelo 3D propio

1. Sección **Modelos 3D** → «Elegir archivo». ✅
2. Se valida el formato (RN-3D-01) y el tamaño (RN-3D-02). ✅
3. Se pregunta a qué receta pertenece (RN-3D-05). ✅
4. GLB/glTF: queda «Listo» y se abre en el visor. Otros formatos: «Pendiente de procesar» (RN-3D-03). ✅
5. El archivo se sube a Storage y queda guardado (RN-3D-09). ✅ Convertir otros formatos 🔜.

## P-3D-B · Crear un modelo 3D con video

1. «Grabar» está desactivado hasta que exista el servidor 3D. Después abrirá la cámara (máx. 120 s) (RN-3D-06). 🔜
2. Se crea un modelo «Pendiente» vinculado a la receta. ✅
3. 🔜 El video se sube a Storage, la API crea un trabajo y el worker 3D hace:
   extraer cuadros → reconstrucción (fotogrametría / Gaussian splatting) → limpieza y escala con el
   diámetro del molde → exportar GLB + USDZ + miniatura (RN-3D-04) → notifica a la app.

## P-VIS · Ver un modelo 3D

1. Desde el detalle de la receta («Ver en 3D») o desde Modelos 3D. ✅
2. `Visor3DScreen` con `model-viewer`: girar, acercar, rotación automática y realidad aumentada en
   equipos compatibles. Muestra diámetro, altura y tamaño del archivo. ✅

## P-SES · Iniciar y cerrar sesión

1. Al abrir la app sin sesión se pide correo y contraseña (RN-SEG-01, RN-SEG-02). ✅
2. La sesión se recuerda: solo se entra una vez en cada dispositivo. ✅
3. Menú ⋮ de Inicio → «Cambiar contraseña» (RN-SEG-03) o «Cerrar sesión» (RN-NUB-02). ✅

## P-CLI · Compartir un pastel con un cliente

1. En el editor, sección «Para el cliente»: descripción, precio y foto. Se pueden dejar para después (RN-CLI-01). ✅
2. En el catálogo, un icono ámbar señala las recetas sin descripción o precio. ✅
3. Detalle → «Compartir»: si falta algo pide completarlo; si no, muestra el enlace para enviarlo por WhatsApp, copiarlo o verlo (RN-CLI-06). ✅
4. El cliente abre `cliente.html#<clave>` sin cuenta y solo ve lo permitido (RN-CLI-02). ✅
5. «Dejar de compartir» o borrar la receta desactiva el enlace (RN-CLI-03). ✅
6. Arriba ve el logo y el nombre de la empresa (RN-MAR); si hay modelo 3D, puede girarlo (RN-CLI-05). ✅

## P-MAR · Ajustes de la marca

1. Sección **Ajustes** (en teléfono: menú ⋮ de Inicio): logo, nombre, fuente y color, con vista previa (RN-MAR). ✅
2. Catálogo de alérgenos: agregar y quitar; son las opciones del editor, del buscador y de lo que sugiere el escáner (RN-MAR-04, RN-MAR-05). ✅
3. «Guardar» aplica la marca a todos los enlaces. ✅

## P-DATOS · Datos

- Recetas, despensa y compras se guardan en Supabase, por usuario (RN-NUB). Si no se pueden cargar, ofrece reintentar.
- `supabase/semilla_receta.sql` agrega una sola receta de ejemplo.
- Los datos de ejemplo de `datos_ejemplo.dart` solo se usan en pruebas (`EstadoApp` sin nube).
- Lo guardado en el navegador por la v0.1 (clave `recetario.v1`) no se sube ni se borra.
