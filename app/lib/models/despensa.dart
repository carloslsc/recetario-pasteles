import '../core/unidades.dart';

/// Lo que el usuario tiene en casa. Siempre en unidad base (g, ml o pza).
class ItemDespensa {
  ItemDespensa({
    String? id,
    required this.nombre,
    required this.tipo,
    required this.cantidadBase,
    this.precioPorUnidadBase,
  }) : id = id ?? 'd-${DateTime.now().microsecondsSinceEpoch}-${_consecutivo++}';

  /// Evita ids repetidos al crear varios en el mismo instante.
  static int _consecutivo = 0;

  final String id;

  String nombre;
  TipoUnidad tipo;
  double cantidadBase;

  /// Precio aproximado por g, ml o pieza. Sirve para estimar el costo de compras.
  double? precioPorUnidadBase;

  Map<String, dynamic> toJson() => {
        'id': id,
        'nombre': nombre,
        'tipo': tipo.name,
        'cantidadBase': cantidadBase,
        'precioPorUnidadBase': precioPorUnidadBase,
      };

  factory ItemDespensa.fromJson(Map<String, dynamic> j) => ItemDespensa(
        id: j['id'] as String?,
        nombre: j['nombre'] as String,
        tipo: TipoUnidad.values.firstWhere((t) => t.name == j['tipo'], orElse: () => TipoUnidad.masa),
        cantidadBase: (j['cantidadBase'] as num).toDouble(),
        precioPorUnidadBase: (j['precioPorUnidadBase'] as num?)?.toDouble(),
      );
}
