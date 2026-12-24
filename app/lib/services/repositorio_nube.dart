import 'dart:math';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/ajustes.dart';
import '../models/despensa.dart';
import '../models/gasto.dart';
import '../models/modelo3d.dart';
import '../models/receta.dart';

typedef Fila = Map<String, dynamic>;

/// Lo que se guarda en la nube por usuario.
class DatosNube {
  DatosNube({
    this.recetas = const [],
    this.despensa = const [],
    this.modelos = const [],
    this.gastos = const [],
    this.ajustes,
    this.pasteles = const {},
    this.comprados = const {},
  });
  final List<Receta> recetas;
  final List<ItemDespensa> despensa;
  final List<Modelo3D> modelos;
  final List<Gasto> gastos;
  final Ajustes? ajustes;
  final Map<String, int> pasteles;
  final Set<String> comprados;
}

/// Acceso a la base de datos. Tablas en `supabase/migrations/`.
abstract class RepositorioNube {
  Future<DatosNube> cargar();

  /// Inserta o actualiza filas de 'recetas', 'despensa', 'modelos_3d', 'gastos', 'compras' o 'ajustes'.
  Future<void> guardar(String tabla, List<Fila> filas);
  Future<void> borrar(String tabla, List<String> ids);

  /// Sube la foto de un pastel y devuelve su ruta (RN-CLI-04).
  Future<String> subirFoto(Uint8List bytes);
  String urlFoto(String ruta);

  /// Guarda el archivo de un modelo 3D y devuelve su ruta (RN-3D-09).
  Future<String> subirModelo(Uint8List bytes, Formato3D formato);
  String urlModelo(String ruta);

  /// Fotos de la hoja escaneada: privadas, con dirección temporal (RN-ESC-06).
  Future<String> subirHoja(Uint8List bytes);
  Future<List<String>> urlsHojas(List<String> rutas);

  /// [almacen]: 'fotos', 'modelos' u 'hojas'.
  Future<void> borrarArchivos(String almacen, List<String> rutas);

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
    final modelos = await _todas('modelos_3d');
    final gastos = await _todas('gastos');
    final ajustes = await _db.from('ajustes').select().maybeSingle();
    final compras = await _db.from('compras').select().maybeSingle();
    return DatosNube(
      recetas: recetas.map(recetaDeFila).toList(),
      despensa: despensa.map(despensaDeFila).toList()..sort((a, b) => a.nombre.compareTo(b.nombre)),
      modelos: [
        for (final f in modelos) modeloDeFila(f)..url = f['archivo'] == null ? null : urlModelo(f['archivo'] as String),
      ]..sort((a, b) => b.creadoEn.compareTo(a.creadoEn)),
      gastos: gastos.map(Gasto.fromJson).toList(),
      ajustes: ajustes == null ? null : Ajustes.fromJson(ajustes),
      pasteles: ((compras?['pasteles'] as Map?) ?? {}).map((k, v) => MapEntry(k as String, (v as num).toInt())),
      comprados: ((compras?['comprados'] as List?) ?? []).cast<String>().toSet(),
    );
  }

  @override
  Future<void> guardar(String tabla, List<Fila> filas) =>
      _db.from(tabla).upsert(filas, onConflict: const {'compras', 'ajustes'}.contains(tabla) ? 'usuario_id' : 'usuario_id,id');

  @override
  Future<void> borrar(String tabla, List<String> ids) => _db.from(tabla).delete().inFilter('id', ids);

  @override
  Future<String> subirFoto(Uint8List bytes) => _subirImagen('fotos', bytes);

  Future<String> _subirImagen(String almacen, Uint8List bytes) async {
    final tipo = tipoImagen(bytes);
    if (tipo == null) throw const FormatException('Formato de imagen no admitido');
    return _subir(almacen, bytes, tipo, 'image/$tipo');
  }

  /// El nombre es aleatorio: conocer un archivo no permite adivinar otros.
  Future<String> _subir(String almacen, Uint8List bytes, String extension, String mime) async {
    final azar = Random.secure();
    final nombre = List.generate(16, (_) => azar.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    final ruta = '${_db.auth.currentUser!.id}/$nombre.$extension';
    await _db.storage.from(almacen).uploadBinary(ruta, bytes, fileOptions: FileOptions(contentType: mime));
    return ruta;
  }

  @override
  Future<String> subirModelo(Uint8List bytes, Formato3D formato) => _subir(
      'modelos',
      bytes,
      formato.name,
      switch (formato) {
        Formato3D.glb => 'model/gltf-binary',
        Formato3D.gltf => 'model/gltf+json',
        _ => 'application/octet-stream',
      });

  @override
  String urlModelo(String ruta) => _db.storage.from('modelos').getPublicUrl(ruta);

  @override
  Future<String> subirHoja(Uint8List bytes) => _subirImagen('hojas', bytes);

  @override
  Future<List<String>> urlsHojas(List<String> rutas) async =>
      [for (final u in await _db.storage.from('hojas').createSignedUrls(rutas, 3600)) u.signedUrl];

  @override
  Future<void> borrarArchivos(String almacen, List<String> rutas) => _db.storage.from(almacen).remove(rutas);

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
// `modelo3dId` tampoco: la relación se guarda en `modelos_3d.receta_id`.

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
      'hojas': r.hojas,
      'tamano_base': r.tamanoBase,
      'tamanos': r.tamanos.map((t) => t.toJson()).toList(),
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
      'tamanoBase': f['tamano_base'],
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

Fila modeloAFila(Modelo3D m) => {
      'id': m.id,
      'nombre': m.nombre,
      'origen': m.origen.name,
      'formato': m.formato.name,
      'estado': m.estado.name,
      'archivo': m.archivo,
      'receta_id': m.recetaId,
      'tamano_bytes': m.tamanoBytes,
      'diametro_cm': m.diametroCm,
      'altura_cm': m.alturaCm,
      'creado_en': m.creadoEn.toUtc().toIso8601String(),
    };

Modelo3D modeloDeFila(Fila f) => Modelo3D.fromJson({
      ...f,
      'recetaId': f['receta_id'],
      'tamanoBytes': f['tamano_bytes'],
      'diametroCm': f['diametro_cm'],
      'alturaCm': f['altura_cm'],
      'creadoEn': f['creado_en'],
    });
