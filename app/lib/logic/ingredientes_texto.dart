import '../core/unidades.dart';
import '../models/receta.dart';

/// Convierte un texto como "200 g de harina", "1/2 taza leche", "5 huevos",
/// "harina 200 g" en un IngredienteReceta. Si no logra leer la cantidad, la
/// deja en 0 con confianza baja para que el usuario la revise (RN-ESC-03).
IngredienteReceta parsearIngrediente(String texto) {
  final original = texto.trim();
  var t = original.replaceAll(RegExp(r'^[-•*·]\s*'), '');

  // Patrón A: cantidad al inicio. "200 g de harina", "1 ½ taza de leche", "5 huevos"
  final a = RegExp(r'^([\d.,/\s¼½¾⅓⅔]+)\s*([a-zA-Záéíóúñ.]+)?\s*(?:de\s+)?(.*)$').firstMatch(t);
  if (a != null) {
    final cant = leerCantidad(a[1]!.trim());
    final posibleUnidad = a[2] ?? '';
    final unidad = Unidad.desdeTexto(posibleUnidad);
    if (cant != null) {
      final nombre = unidad != null ? a[3]!.trim() : '$posibleUnidad ${a[3]}'.trim();
      if (nombre.isNotEmpty) {
        return IngredienteReceta(
          nombre: _limpiarNombre(nombre),
          cantidad: cant,
          unidad: unidad ?? Unidad.pza,
          textoOriginal: original,
          confianza: unidad != null ? 0.95 : 0.85,
        );
      }
    }
  }

  // Patrón B: cantidad al final. "Harina 200 g", "Huevos: 5"
  final b = RegExp(r'^(.*?)[\s:]+([\d.,/¼½¾]+)\s*([a-zA-Záéíóúñ.]+)?$').firstMatch(t);
  if (b != null) {
    final cant = leerCantidad(b[2]!);
    final unidad = Unidad.desdeTexto(b[3] ?? '') ?? Unidad.pza;
    if (cant != null && b[1]!.trim().isNotEmpty) {
      return IngredienteReceta(
          nombre: _limpiarNombre(b[1]!), cantidad: cant, unidad: unidad, textoOriginal: original, confianza: 0.85);
    }
  }

  return IngredienteReceta(nombre: _limpiarNombre(t), cantidad: 0, unidad: Unidad.g, textoOriginal: original, confianza: 0.3);
}

String _limpiarNombre(String n) {
  final s = n.trim().replaceAll(RegExp(r'[.;,]+$'), '');
  return s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

/// Separa una celda con varios ingredientes: "200 g harina; 5 huevos\n1 taza leche".
List<IngredienteReceta> parsearListaIngredientes(String texto) => texto
    .split(RegExp(r'[;\n|]'))
    .map((e) => e.trim())
    .where((e) => e.isNotEmpty)
    .map(parsearIngrediente)
    .toList();

/// Separa los pasos: por saltos de línea, ";" o numeración "1. ", "2) ".
List<String> parsearPasos(String texto) => texto
    .split(RegExp(r'[\n;]|(?=\b\d+[.)]\s)'))
    .map((e) => e.replaceAll(RegExp(r'^\d+[.)]\s*'), '').trim())
    .where((e) => e.isNotEmpty)
    .toList();
