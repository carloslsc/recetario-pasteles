/// Tamaños de un pastel: precio, porciones y cantidades de cada uno (RN-TAM).
library;

import '../models/receta.dart';

const maxTamanos = 8;

/// Por cuánto se multiplica la receta: lo que fijó el dueño o, si no, según las porciones (RN-TAM-03).
double factorDe(Receta r, TamanoReceta t) => t.factor ?? (r.porciones > 0 ? t.porciones / r.porciones : 1);

/// Cantidad de un ingrediente en ese tamaño: la fijada a mano o la calculada. Sin [t], la de la receta.
double cantidadEn(Receta r, IngredienteReceta i, TamanoReceta? t) =>
    t == null ? i.cantidad : i.porTamano[t.id] ?? i.cantidad * factorDe(r, t);

/// El tamaño con ese id; null es el de la receta capturada (también si el tamaño ya no existe).
TamanoReceta? tamanoDe(Receta r, String? id) => r.tamanos.where((t) => t.id == id).firstOrNull;

/// La receta con las cantidades, porciones, precio y costo de ese tamaño. Solo para mostrar: no se guarda.
Receta recetaEn(Receta r, TamanoReceta? t) {
  if (t == null) return r;
  final v = r.copia()
    ..porciones = t.porciones
    ..precio = t.precio
    ..molde = '' // El molde capturado es el del tamaño de la receta.
    ..costoAprox = r.costoAprox == null ? null : r.costoAprox! * factorDe(r, t);
  for (var k = 0; k < v.ingredientes.length; k++) {
    v.ingredientes[k].cantidad = cantidadEn(r, r.ingredientes[k], t);
  }
  return v;
}

String nombreTamano(Receta r, TamanoReceta? t) => t?.nombre ?? r.tamanoBase;

/// «Panqué (Grande)», o solo «Panqué» si hay un único tamaño.
String nombreConTamano(Receta r, TamanoReceta? t) => r.tamanos.isEmpty ? r.nombre : '${r.nombre} (${nombreTamano(r, t)})';

/// Todos los tamaños, empezando por el de la receta capturada (null).
List<TamanoReceta?> tamanosDe(Receta r) => [null, ...r.tamanos];

/// Cómo se identifica en la lista de compras: la receta y, si no es el de la receta, su tamaño (RN-TAM-04).
String claveCompra(String recetaId, [String? tamanoId]) => tamanoId == null ? recetaId : '$recetaId#$tamanoId';

/// Cuántos pasteles de esa receta hay en la lista, de todos los tamaños.
int pastelesDe(Receta r, Map<String, int> pasteles) => tamanosDe(r).fold(0, (s, t) => s + (pasteles[claveCompra(r.id, t?.id)] ?? 0));

/// Quita de la lista los tamaños que la receta ya no tiene. Con [r] null, la receta completa.
void quitarSobrantes(Map<String, int> pasteles, String recetaId, Receta? r) {
  final validas = {if (r != null) ...tamanosDe(r).map((t) => claveCompra(recetaId, t?.id))};
  pasteles.removeWhere((k, _) => (k == recetaId || k.startsWith('$recetaId#')) && !validas.contains(k));
}
