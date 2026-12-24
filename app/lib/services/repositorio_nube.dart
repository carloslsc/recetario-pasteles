import 'dart:typed_data';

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

  /// Sube la foto de un pastel y devuelve su ruta (RN-CLI-04).
  Future<String> subirFoto(Uint8List bytes);
  String urlFoto(String ruta);

  /// Devuelve la clave del enlace; si ya estaba compartida, la misma (RN-CLI-03).
  Future<String> compartir(String recetaId);
  Future<void> dejarDeCompartir(String recetaId);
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

  @override
  Future<String> subirFoto(Uint8List bytes) async {
    final tipo = tipoImagen(bytes);
    if (tipo == null) throw const FormatException('Formato de imagen no admitido');
    final ruta = '${_db.auth.currentUser!.id}/${DateTime.now().microsecondsSinceEpoch}.$tipo';
    await _db.storage.from('fotos').uploadBinary(ruta, bytes, fileOptions: FileOptions(contentType: 'image/$tipo'));
    return ruta;
  }

  @override
  String urlFoto(String ruta) => _db.storage.from('fotos').getPublicUrl(ruta);

  @override
  Future<String> compartir(String recetaId) async {
    final f = await _db.from('compartidos').upsert({'receta_id': recetaId}, onConflict: 'usuario_id,receta_id').select('token').single();
    return f['token'] as String;
  }

  @override
  Future<void> dejarDeCompartir(String recetaId) => _db.from('compartidos').delete().eq('receta_id', recetaId);
}

/// 'jpeg', 'png' o 'webp' según el contenido del archivo, o null.
String? tipoImagen(Uint8List b) {
  if (b.length < 12) return null;
  if (b[0] == 0xFF && b[1] == 0xD8) return 'jpeg';
  if (b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E) return 'png';
  if (String.fromCharCodes(b, 8, 12) == 'WEBP') return 'webp';
  return null;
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
      'descripcion_cliente': r.descripcionCliente,
      'precio': r.precio,
      'imagen': r.imagen,
      'creada_en': r.creadaEn.toUtc().toIso8601String(),
    };

Receta recetaDeFila(Fila f) => Receta.fromJson({
      ...f,
      'tiempoTotalMin': f['tiempo_total_min'],
      'horneadoMin': f['horneado_min'],
      'temperaturaC': f['temperatura_c'],
      'costoAprox': f['costo_aprox'],
      'creadaEn': f['creada_en'],
      'descripcionCliente': f['descripcion_cliente'],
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
