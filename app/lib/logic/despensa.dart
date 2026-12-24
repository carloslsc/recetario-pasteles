import '../core/texto.dart';
import '../core/unidades.dart';
import '../models/despensa.dart';
import '../models/receta.dart';
import 'compras.dart';

/// Un ingrediente que aparece en alguna receta, una sola vez aunque se escriba distinto (RN-DES-04).
class IngredienteConocido {
  IngredienteConocido(this.nombre) : clave = claveIngrediente(nombre);
  final String nombre, clave;

  /// Cómo lo miden las recetas; solo así Compras puede descontarlo (RN-UNI-05).
  final List<TipoUnidad> tipos = [];
}

/// Ingredientes de todas las recetas, sin repetir y en orden alfabético.
List<IngredienteConocido> ingredientesDeRecetas(List<Receta> recetas) {
  final res = <String, IngredienteConocido>{};
  for (final i in recetas.expand((r) => r.ingredientes)) {
    if (i.nombre.trim().isEmpty) continue;
    final c = res.putIfAbsent(claveIngrediente(i.nombre), () => IngredienteConocido(capitalizar(i.nombre.trim())));
    if (!c.tipos.contains(i.unidad.tipo)) c.tipos.add(i.unidad.tipo);
  }
  return res.values.toList()..sort((a, b) => normalizar(a.nombre).compareTo(normalizar(b.nombre)));
}

/// Busca sin acentos ni mayúsculas; también por sinónimo («maicena» encuentra «Fécula de maíz»).
List<IngredienteConocido> filtrarIngredientes(List<IngredienteConocido> todos, String texto) {
  final palabras = normalizar(texto).split(' ').where((p) => p.isNotEmpty);
  final clave = claveIngrediente(texto);
  return todos.where((i) => i.clave == clave || palabras.every(normalizar(i.nombre).contains)).toList();
}

/// El artículo de la despensa con ese ingrediente y tipo de medida, si existe (RN-DES-05).
ItemDespensa? enDespensa(List<ItemDespensa> despensa, String nombre, TipoUnidad tipo) =>
    despensa.where((d) => claveLinea(d.nombre, d.tipo) == claveLinea(nombre, tipo)).firstOrNull;
