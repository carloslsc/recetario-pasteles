/// Secciones de los ingredientes de una receta: masa, relleno, glaseado… (RN-REC-13).
library;

import '../models/receta.dart';

const seccionesReceta = ['Relleno', 'Glaseado', 'Cubierta', 'Betún', 'Merengue', 'Decoración'];

/// Cómo se muestra la sección principal, que se guarda como texto vacío.
String nombreSeccion(String seccion) => seccion.isEmpty ? 'Masa o base' : seccion;

/// Secciones que usa la receta, en orden de aparición. La principal siempre está y va primero.
List<String> seccionesDe(List<IngredienteReceta> ingredientes) => {'', for (final i in ingredientes) i.seccion}.toList();

/// Lista plana para mostrar: cada sección (String) seguida de sus ingredientes (IngredienteReceta).
List<Object> filasPorSeccion(List<IngredienteReceta> ingredientes, [List<String>? secciones]) => [
      for (final s in secciones ?? seccionesDe(ingredientes)) ...[s, ...ingredientes.where((i) => i.seccion == s)],
    ];

/// Mueve un ingrediente de la posición [de] a la posición [a] (contada ya sin él) y le asigna la sección donde cae (RN-REC-14).
/// La posición 0 es el título de la sección principal: nada queda antes.
List<Object> moverFila(List<Object> filas, int de, int a) {
  final ing = filas[de];
  if (ing is! IngredienteReceta) return filas;
  final r = [...filas]..removeAt(de);
  final destino = a.clamp(1, r.length);
  r.insert(destino, ing);
  ing.seccion = r.take(destino).whereType<String>().last;
  return r;
}
