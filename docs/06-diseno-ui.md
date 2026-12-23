# 06 · Diseño de interfaz

## Paleta (`lib/ui/tema.dart` → `Paleta`)

| Nombre | Color | Uso |
|---|---|---|
| fondo | `#FBF7F4` | Fondo de la app |
| superficie | `#FFFFFF` | Tarjetas, campos |
| tinta | `#2A1E1A` | Texto principal, resumen de compras |
| tenue | `#6B5A52` | Texto secundario |
| borde | `#EADFD8` | Bordes y divisores |
| acento | `#C2185B` | Acción principal, selección |
| acentoOscuro / acentoClaro | `#9C1249` / `#FCE4EC` | Texto sobre claro, errores / fondos de chip |
| verde / verdeClaro | `#2F6B48` / `#E3F1E8` | Correcto, «ya tengo», checks |
| ámbar / ámbarClaro | `#7A4F00` / `#FFF1D6` | Por revisar, avisos |

Tipografía: **Bricolage Grotesque** para títulos (`titulo(tam)`), **Inter** para el resto.

## Tamaños de pantalla (RN-UI-01)

| Ancho | Diseño | Navegación |
|---|---|---|
| < 600 px | Teléfono | Barra inferior: Recetas · Buscar · Escanear · Compras · 3D. Importar y Despensa desde accesos rápidos de Inicio |
| 600–1099 px | Tablet / iPad mini (744 × 1133) | Riel lateral compacto con todas las secciones |
| ≥ 1100 px | Escritorio | Riel lateral extendido con textos |

Contenido centrado con ancho máximo (`Centrado`, 1200 px por defecto). Detalle de receta, compras y visor
3D pasan a 2 columnas desde 900 px.

## Pantallas

| Pantalla | Archivo | Campos clave visibles |
|---|---|---|
| Inicio / catálogo | `inicio_screen.dart` | Buscador, accesos rápidos, categorías, tarjetas con tiempo, porciones, dificultad, origen, 3D, favorita |
| Buscar | `buscar_screen.dart` | Texto, filtros, «con lo que tengo», faltantes |
| Detalle de receta | `receta_detalle_screen.dart` | Tiempo, horneado, temperatura, porciones, dificultad, molde, costo y costo por porción, alérgenos, ingredientes escalables, pasos |
| Editor / Comprobar y editar | `receta_editor_screen.dart` | Todos los campos; dudosos en ámbar con «Se leyó» |
| Escanear | `escanear_screen.dart` | Páginas, consejos |
| Importar | `importar_screen.dart` | Archivo, mapeo de columnas con muestra |
| Comprobar importación | `revisar_importacion_screen.dart` | Contadores, filtros, problemas por fila, acción para duplicadas |
| Compras | `compras_screen.dart` | Recetas × pasteles, costo pendiente, marcados, necesitas/tienes/comprar |
| Despensa | `despensa_screen.dart` | Cantidad, precio |
| Modelos 3D | `modelos_screen.dart` | Formato, origen, estado, tamaño, receta |
| Visor 3D | `visor3d_screen.dart` | Diámetro, altura, tamaño |

Las maquetas originales están en el artefacto de diseño (15 pantallas: teléfono, tablet y web).

## Componentes comunes (`lib/ui/comunes.dart`)

`IlustracionPastel` (dibujo cuando no hay foto/3D) · `Etiqueta` · `Dato` · `Aviso` (info/ámbar/error/ok) ·
`Contador` · `Centrado` (ancho máximo; su alto se ajusta al contenido, también en barras inferiores) · `mostrarMensaje` · `confirmar`.
