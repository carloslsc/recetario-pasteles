# 01 · Visión y alcance

## Qué es

Un **recetario de pasteles** para web, teléfono y tablet (incluido iPad mini) que permite:

1. **Escanear** recetas en papel con la cámara y revisarlas antes de guardar.
2. Mantener un **catálogo** de recetas con los datos que importan al hornear.
3. **Importar** recetas desde hojas de cálculo (Excel / CSV; después Google Sheets y fotos de hojas).
4. **Buscar** recetas por texto, filtros y «con lo que tengo en casa».
5. **Administrar compras**: elegir recetas y número de pasteles, multiplicar ingredientes, descontar la
   despensa y marcar con check lo comprado.
6. Ver cada pastel en **3D**: subir un modelo propio o crearlo grabando un video.

## Principios

- **Muy intuitiva**: máximo 3 toques para lo frecuente; textos claros en español.
- **Nada automático sin revisión**: lo escaneado o importado siempre pasa por una pantalla de comprobación
  donde se puede editar.
- **Datos importantes visibles** en todas las vistas: tiempo, porciones, temperatura, dificultad, costo,
  alérgenos.
- **Responsiva** de verdad: una sola base de código Flutter con 3 diseños (teléfono, tablet, escritorio).

## Alcance de la versión preliminar (v0.1, solo frontend)

| Incluido | Fuera (siguientes fases) |
|---|---|
| Catálogo, detalle, editor y validaciones | Cuentas de usuario y sincronización |
| Escaneo con cámara/galería + pantalla de revisión (OCR gratuito en web) | OCR en Android/iOS; lectura con Claude (opcional) |
| Importar .xlsx/.csv con mapeo de columnas y revisión | Google Sheets, foto de hoja |
| Compras con checks y despensa | Compartir lista |
| Búsqueda con filtros | — |
| Subir GLB/glTF y verlo en 3D (solo en la sesión) | Guardar modelos en la nube, convertir otros formatos |
| Grabar video (crea trabajo pendiente) | Generar el modelo 3D desde el video |
| Datos guardados en el navegador | Base de datos (Supabase) |
| Publicación en GitHub Pages | Apps en tiendas |

## Usuarios

Personas que hornean en casa o pequeños negocios de repostería que quieren tener sus recetas en un solo
lugar, calcular compras para pedidos y mostrar sus pasteles.
