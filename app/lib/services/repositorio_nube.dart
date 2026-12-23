import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/despensa.dart';
import '../models/receta.dart';

typedef Fila = Map<String, dynamic>;

/// Lo que se guarda en la nube por usuario.
class DatosNube {
  DatosNube({this.recetas = const [], this.despensa = const [], this.pasteles = const {}, this.comprados = const {}});
  final List<Receta> recetas;
  final List<ItemDespensa> despensa;
  final Map<String, int> pasteles;
  final Set<String> comprados;
}

/// Acceso a la base de datos. Tablas en `supabase/migrations/`.
abstract class RepositorioNube {
  Future<DatosNube> cargar();

  /// Inserta o actualiza filas de 'recetas', 'despensa' o 'compras'.
  Future<void> guardar(String tabla, List<Fila> filas);
  Future<void> borrar(String tabla, List<String> ids);
}

class RepositorioSupabase implements RepositorioNube {
  RepositorioSupabase(this._db);
  final SupabaseClient _db;

  static const _pagina = 1000; // máximo de filas por respuesta de la API

  Future<List<Fila>> _todas(String tabla) async {
    final res = <Fila>[];
    while (true) {
      final p = await _db.from(tabla).select().order('id', ascending: true).range(res.length, res.length + _pagina - 1);
      res.addAll(p);
      if (p.length < _pagina) return res;
    }
  }

  @override
  Future<DatosNube> cargar() async {
    final recetas = await _todas('recetas');
    final despensa = await _todas('despensa');
    final compras = await _db.from('compras').select().maybeSingle();
    return DatosNube(
      recetas: recetas.map(recetaDeFila).toList(),
      despensa: despensa.map(despensaDeFila).toList()..sort((a, b) => a.nombre.compareTo(b.nombre)),
      pasteles: ((compras?['pasteles'] as Map?) ?? {}).map((k, v) => MapEntry(k as String, (v as num).toInt())),
      comprados: ((compras?['comprados'] as List?) ?? []).cast<String>().toSet(),
    );
  }

  @override
  Future<void> guardar(String tabla, List<Fila> filas) =>
      _db.from(tabla).upsert(filas, onConflict: tabla == 'compras' ? 'usuario_id' : 'usuario_id,id');

  @override
  Future<void> borrar(String tabla, List<String> ids) => _db.from(tabla).delete().inFilter('id', ids);
}

// ---------- Conversión fila ↔ modelo ----------
// `usuario_id` no se envía: la base de datos lo toma de la sesión.
// `modelo3dId` tampoco: los modelos 3D aún viven solo en la sesión (RN-3D-09).

Fila recetaAFila(Receta r) => {
      'id': r.id,
      'nombre': r.nombre,
      'categoria': r.categoria,
      'porciones': r.porciones,
      'tiempo_total_min': r.tiempoTotalMin,
      'horneado_min': r.horneadoMin,
      'temperatura_c': r.temperaturaC,
      'dificultad': r.dificultad.name,
      'molde': r.molde,
      'costo_aprox': r.costoAprox,
      'alergenos': r.alergenos,
      'ingredientes': r.ingredientes.map((i) => i.toJson()).toList(),
      'pasos': r.pasos,
      'notas': r.notas,
      'origen': r.origen.name,
      'favorita': r.favorita,
      'creada_en': r.creadaEn.toUtc().toIso8601String(),
    };

Receta recetaDeFila(Fila f) => Receta.fromJson({
      ...f,
      'tiempoTotalMin': f['tiempo_total_min'],
      'horneadoMin': f['horneado_min'],
      'temperaturaC': f['temperatura_c'],
      'costoAprox': f['costo_aprox'],
      'creadaEn': f['creada_en'],
    });

Fila despensaAFila(ItemDespensa d) => {
      'id': d.id,
      'nombre': d.nombre,
      'tipo': d.tipo.name,
      'cantidad_base': d.cantidadBase,
      'precio_por_unidad_base': d.precioPorUnidadBase,
    };

ItemDespensa despensaDeFila(Fila f) => ItemDespensa.fromJson({
      ...f,
      'cantidadBase': f['cantidad_base'],
      'precioPorUnidadBase': f['precio_por_unidad_base'],
    });
