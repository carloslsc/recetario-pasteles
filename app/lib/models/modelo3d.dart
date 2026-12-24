/// Modelo 3D asociado (o no) a una receta. Ver docs/02-procesos.md, P-3D.
enum OrigenModelo {
  demo('Demostración'),
  subido('Subido por ti'),
  video('Generado de video');

  const OrigenModelo(this.etiqueta);
  final String etiqueta;
}

enum EstadoModelo {
  listo('Listo'),
  pendiente('Pendiente de procesar'),
  procesando('Procesando'),
  error('Error');

  const EstadoModelo(this.etiqueta);
  final String etiqueta;
}

/// Formatos aceptados al subir (RN-3D-01). Los marcados como visibles se pueden
/// mostrar sin convertir; el resto espera a la API 3D.
enum Formato3D {
  glb('GLB', visibleDirecto: true),
  gltf('glTF', visibleDirecto: true),
  usdz('USDZ', visibleDirecto: false),
  obj('OBJ', visibleDirecto: false),
  stl('STL', visibleDirecto: false),
  fbx('FBX', visibleDirecto: false);

  const Formato3D(this.etiqueta, {required this.visibleDirecto});
  final String etiqueta;
  final bool visibleDirecto;

  static Formato3D? desdeExtension(String nombreArchivo) {
    final ext = nombreArchivo.split('.').last.toLowerCase();
    for (final f in Formato3D.values) {
      if (f.name == ext) return f;
    }
    return null;
  }
}

/// Tamaño máximo de archivo 3D subido: 50 MB, el límite del plan gratuito de Supabase (RN-3D-02).
const tamanoMaximo3D = 50 * 1024 * 1024;

class Modelo3D {
  Modelo3D({
    required this.id,
    required this.nombre,
    required this.origen,
    required this.formato,
    required this.estado,
    this.url,
    this.archivo,
    this.recetaId,
    this.tamanoBytes,
    this.diametroCm,
    this.alturaCm,
    DateTime? creadoEn,
    this.temporal = false,
  }) : creadoEn = creadoEn ?? DateTime.now();

  final String id;
  String nombre;
  final OrigenModelo origen;
  final Formato3D formato;
  EstadoModelo estado;

  /// Ruta del asset o URL (blob: en web) que el visor puede abrir.
  String? url;

  /// Ruta del archivo en Supabase Storage (RN-3D-09).
  String? archivo;
  String? recetaId;
  int? tamanoBytes;
  double? diametroCm;
  double? alturaCm;
  final DateTime creadoEn;

  /// Solo en memoria (pruebas sin nube): no se guarda.
  final bool temporal;

  bool get visible => estado == EstadoModelo.listo && url != null && formato.visibleDirecto;

  Map<String, dynamic> toJson() => {
        'id': id,
        'nombre': nombre,
        'origen': origen.name,
        'formato': formato.name,
        'estado': estado.name,
        'url': url,
        'archivo': archivo,
        'recetaId': recetaId,
        'tamanoBytes': tamanoBytes,
        'diametroCm': diametroCm,
        'alturaCm': alturaCm,
        'creadoEn': creadoEn.toIso8601String(),
      };

  factory Modelo3D.fromJson(Map<String, dynamic> j) => Modelo3D(
        id: j['id'] as String,
        nombre: j['nombre'] as String,
        origen: OrigenModelo.values.firstWhere((o) => o.name == j['origen'], orElse: () => OrigenModelo.subido),
        formato: Formato3D.values.firstWhere((f) => f.name == j['formato'], orElse: () => Formato3D.glb),
        estado: EstadoModelo.values.firstWhere((e) => e.name == j['estado'], orElse: () => EstadoModelo.pendiente),
        url: j['url'] as String?,
        archivo: j['archivo'] as String?,
        recetaId: j['recetaId'] as String?,
        tamanoBytes: j['tamanoBytes'] as int?,
        diametroCm: (j['diametroCm'] as num?)?.toDouble(),
        alturaCm: (j['alturaCm'] as num?)?.toDouble(),
        creadoEn: DateTime.tryParse(j['creadoEn'] as String? ?? ''),
      );
}
