import '../core/unidades.dart';

enum OrigenGasto { compra, despensa }

/// Un ingrediente comprado en una fecha (RN-GAS-01).
class Gasto {
  Gasto({
    String? id,
    required DateTime fecha,
    required this.ingrediente,
    required this.tipo,
    required this.cantidadBase,
    this.costo,
    required this.origen,
    this.pasteles = const {},
  })  : id = id ?? 'g-${DateTime.now().microsecondsSinceEpoch}-${_consecutivo++}',
        fecha = DateTime(fecha.year, fecha.month, fecha.day);

  static int _consecutivo = 0;

  final String id;

  /// Solo el día, sin hora: así no cambia con la zona horaria.
  final DateTime fecha;
  final String ingrediente;
  final TipoUnidad tipo;
  final double cantidadBase;

  /// null = se compró sin saber el precio; se puede completar después.
  double? costo;
  final OrigenGasto origen;

  /// Nombre de la receta → parte de la compra que le toca (suman 1). Vacío si no venía de recetas.
  final Map<String, double> pasteles;

  Map<String, dynamic> toJson() => {
        'id': id,
        'fecha': fecha.toIso8601String().substring(0, 10),
        'ingrediente': ingrediente,
        'tipo': tipo.name,
        'cantidad_base': cantidadBase,
        'costo': costo,
        'origen': origen.name,
        'pasteles': pasteles,
      };

  factory Gasto.fromJson(Map<String, dynamic> j) => Gasto(
        id: j['id'] as String,
        fecha: DateTime.parse(j['fecha'] as String),
        ingrediente: j['ingrediente'] as String,
        tipo: TipoUnidad.values.byName(j['tipo'] as String),
        cantidadBase: (j['cantidad_base'] as num).toDouble(),
        costo: (j['costo'] as num?)?.toDouble(),
        origen: OrigenGasto.values.byName(j['origen'] as String),
        pasteles: ((j['pasteles'] as Map?) ?? {}).map((k, v) => MapEntry(k as String, (v as num).toDouble())),
      );
}
