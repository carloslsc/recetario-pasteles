import '../core/unidades.dart';

/// Lo que el usuario tiene en casa. Siempre en unidad base (g, ml o pza).
class ItemDespensa {
  ItemDespensa({
    required this.nombre,
    required this.tipo,
    required this.cantidadBase,
    this.precioPorUnidadBase,
  });

  String nombre;
  TipoUnidad tipo;
  double cantidadBase;

  /// Precio aproximado por g, ml o pieza. Sirve para estimar el costo de compras.
  double? precioPorUnidadBase;

  Map<String, dynamic> toJson() => {
        'nombre': nombre,
        'tipo': tipo.name,
        'cantidadBase': cantidadBase,
        'precioPorUnidadBase': precioPorUnidadBase,
      };

  factory ItemDespensa.fromJson(Map<String, dynamic> j) => ItemDespensa(
        nombre: j['nombre'] as String,
        tipo: TipoUnidad.values.firstWhere((t) => t.name == j['tipo'], orElse: () => TipoUnidad.masa),
        cantidadBase: (j['cantidadBase'] as num).toDouble(),
        precioPorUnidadBase: (j['precioPorUnidadBase'] as num?)?.toDouble(),
      );
}
