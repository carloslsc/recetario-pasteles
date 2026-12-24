import '../core/texto.dart';
import '../core/unidades.dart';
import '../models/despensa.dart';
import '../models/receta.dart';
import 'tamanos.dart';

/// Una línea de la lista de compras ya calculada.
class LineaCompra {
  LineaCompra({
    required this.clave,
    required this.nombre,
    required this.tipo,
    required this.necesitas,
    required this.tienes,
    this.precioPorUnidadBase,
    this.porReceta = const {},
  });

  /// claveIngrediente + tipo de unidad. Identifica la línea (y su check).
  final String clave;
  final String nombre;
  final TipoUnidad tipo;
  final double necesitas;
  final double tienes;
  final double? precioPorUnidadBase;

  /// Nombre de la receta → cuánto necesita de este ingrediente. Reparte el gasto por pastel (RN-GAS-04).
  final Map<String, double> porReceta;

  double get comprar => (necesitas - tienes) > 0 ? necesitas - tienes : 0;
  bool get alcanza => comprar == 0;
  double? get costo => precioPorUnidadBase == null ? null : comprar * precioPorUnidadBase!;

  String get necesitasTexto => formatearBase(necesitas, tipo);
  String get tienesTexto => formatearBase(tienes, tipo);
  String get comprarTexto => formatearBase(comprar, tipo);
}

String claveLinea(String nombre, TipoUnidad tipo) => '${claveIngrediente(nombre)}|${tipo.name}';

/// Calcula la lista de compras (proceso P-COM, reglas RN-COM-01 a RN-COM-05).
///
/// 1. Por cada receta y tamaño seleccionados: cantidad de ese tamaño × número de pasteles (RN-TAM-04).
/// 2. Convierte a unidad base y suma ingredientes iguales (misma clave y tipo).
/// 3. Resta lo que hay en la despensa (misma clave y tipo).
/// 4. Lo que falta es lo que hay que comprar (nunca negativo).
List<LineaCompra> calcularCompras({
  required List<Receta> recetas,
  required Map<String, int> pastelesPorReceta,
  required List<ItemDespensa> despensa,
}) {
  final total = <String, double>{};
  final nombres = <String, String>{}; // por ingrediente: mismo nombre aunque se mida distinto
  final tipos = <String, TipoUnidad>{};
  final porReceta = <String, Map<String, double>>{};

  for (final r in recetas) {
    for (final t in tamanosDe(r)) {
      final n = pastelesPorReceta[claveCompra(r.id, t?.id)] ?? 0;
      if (n <= 0) continue;
      final pastel = nombreConTamano(r, t);
      for (final ing in r.ingredientes) {
        final clave = claveLinea(ing.nombre, ing.unidad.tipo);
        final cuanto = ing.unidad.aBase(cantidadEn(r, ing, t)) * n;
        total[clave] = (total[clave] ?? 0) + cuanto;
        final partes = porReceta.putIfAbsent(clave, () => {});
        partes[pastel] = (partes[pastel] ?? 0) + cuanto;
        nombres.putIfAbsent(claveIngrediente(ing.nombre), () => capitalizar(ing.nombre.trim()));
        tipos[clave] = ing.unidad.tipo;
      }
    }
  }

  // Si la despensa trae un ingrediente repetido, se suma (RN-DES-05).
  final tienes = <String, double>{};
  final precios = <String, double>{};
  for (final d in despensa) {
    final clave = claveLinea(d.nombre, d.tipo);
    tienes[clave] = (tienes[clave] ?? 0) + d.cantidadBase;
    if (d.precioPorUnidadBase != null) precios.putIfAbsent(clave, () => d.precioPorUnidadBase!);
  }

  final lineas = total.keys.map((clave) {
    return LineaCompra(
      clave: clave,
      nombre: nombres[clave.split('|').first]!,
      tipo: tipos[clave]!,
      necesitas: total[clave]!,
      tienes: tienes[clave] ?? 0,
      precioPorUnidadBase: precios[clave],
      porReceta: porReceta[clave]!,
    );
  }).toList();
  lineas.sort((a, b) => a.nombre.compareTo(b.nombre));
  return lineas;
}

/// Ingredientes de una receta que no alcanzan con la despensa para 1 pastel.
List<String> faltantesPara(Receta receta, List<ItemDespensa> despensa) {
  final lineas = calcularCompras(recetas: [receta], pastelesPorReceta: {receta.id: 1}, despensa: despensa);
  return lineas.where((l) => !l.alcanza).map((l) => l.nombre).toList();
}
