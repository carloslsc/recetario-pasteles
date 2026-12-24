import '../core/texto.dart';
import '../models/despensa.dart';
import '../models/receta.dart';
import 'compras.dart';

class FiltrosBusqueda {
  String texto = '';
  String? categoria;
  int? maxMinutos;
  Dificultad? dificultad;
  Set<String> sinAlergenos = {};
  bool soloCon3D = false;
  bool soloFavoritas = false;
  bool conLoQueTengo = false;

  bool get activos =>
      categoria != null ||
      maxMinutos != null ||
      dificultad != null ||
      sinAlergenos.isNotEmpty ||
      soloCon3D ||
      soloFavoritas ||
      conLoQueTengo;

  void limpiar() {
    categoria = null;
    maxMinutos = null;
    dificultad = null;
    sinAlergenos = {};
    soloCon3D = false;
    soloFavoritas = false;
    conLoQueTengo = false;
  }
}

class ResultadoBusqueda {
  ResultadoBusqueda(this.receta, this.puntaje, this.faltantes);
  final Receta receta;
  final int puntaje;
  final List<String> faltantes;
}

/// Búsqueda de recetas (proceso P-BUS, reglas RN-BUS-01 a RN-BUS-04).
/// - Ignora mayúsculas y acentos.
/// - Busca en nombre, categoría, ingredientes, molde y notas; el nombre pesa más.
/// - Todas las palabras deben aparecer en algún campo.
/// - "Con lo que tengo" ordena por menos ingredientes faltantes y oculta
///   las que necesitan más de 3 ingredientes que no tienes.
List<ResultadoBusqueda> buscarRecetas(
  List<Receta> recetas,
  FiltrosBusqueda f,
  List<ItemDespensa> despensa, {
  Set<String> conModelo = const {},
}) {
  final palabras = normalizar(f.texto).split(' ').where((p) => p.isNotEmpty).toList();
  final res = <ResultadoBusqueda>[];

  final sin = f.sinAlergenos.map(normalizar).toSet();
  for (final r in recetas) {
    if (f.categoria != null && r.categoria != f.categoria) continue;
    if (f.maxMinutos != null && (r.tiempoTotalMin == null || r.tiempoTotalMin! > f.maxMinutos!)) continue;
    if (f.dificultad != null && r.dificultad != f.dificultad) continue;
    if (r.alergenos.any((a) => sin.contains(normalizar(a)))) continue;
    if (f.soloCon3D && !conModelo.contains(r.id)) continue;
    if (f.soloFavoritas && !r.favorita) continue;

    var puntaje = 0;
    if (palabras.isNotEmpty) {
      final nombre = normalizar(r.nombre);
      final resto = normalizar([r.categoria, r.molde, r.notas, ...r.ingredientes.map((i) => i.nombre)].join(' '));
      var todas = true;
      for (final p in palabras) {
        if (nombre.contains(p)) {
          puntaje += nombre.startsWith(p) ? 15 : 10;
        } else if (resto.contains(p)) {
          puntaje += 3;
        } else {
          todas = false;
          break;
        }
      }
      if (!todas) continue;
    }

    final faltantes = f.conLoQueTengo ? faltantesPara(r, despensa) : <String>[];
    if (f.conLoQueTengo && faltantes.length > 3) continue;
    res.add(ResultadoBusqueda(r, puntaje, faltantes));
  }

  res.sort((a, b) {
    if (f.conLoQueTengo && a.faltantes.length != b.faltantes.length) {
      return a.faltantes.length.compareTo(b.faltantes.length);
    }
    if (a.puntaje != b.puntaje) return b.puntaje.compareTo(a.puntaje);
    return b.receta.creadaEn.compareTo(a.receta.creadaEn);
  });
  return res;
}
