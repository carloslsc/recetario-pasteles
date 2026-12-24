import '../core/unidades.dart';

/// Origen de una receta (RN-REC-05).
enum OrigenReceta {
  manual('Manual'),
  escaneo('Escaneada'),
  hoja('Hoja de cálculo');

  const OrigenReceta(this.etiqueta);
  final String etiqueta;
}

enum Dificultad {
  facil('Fácil'),
  media('Media'),
  dificil('Difícil');

  const Dificultad(this.etiqueta);
  final String etiqueta;
}

const categorias = ['Pasteles', 'Cheesecakes', 'Cupcakes', 'Tartas', 'Galletas', 'Postres fríos', 'Otros'];

class IngredienteReceta {
  IngredienteReceta({
    required this.nombre,
    required this.cantidad,
    required this.unidad,
    this.seccion = '',
    this.textoOriginal,
    this.confianza = 1,
    Map<String, double>? porTamano,
  }) : porTamano = porTamano ?? {};

  String nombre;
  double cantidad;
  Unidad unidad;

  /// «Relleno», «Glaseado»… Vacío: la masa o base (RN-REC-13).
  String seccion;

  /// Cantidad fijada a mano para un tamaño (id → cantidad, en la misma unidad). Lo demás se calcula (RN-TAM-03).
  final Map<String, double> porTamano;

  /// Texto tal como venía del escaneo o de la hoja (para auditoría).
  String? textoOriginal;

  /// 0–1. Por debajo de [umbralConfianza] se marca para revisar (RN-ESC-03).
  double confianza;

  IngredienteReceta copia() => IngredienteReceta(
      nombre: nombre, cantidad: cantidad, unidad: unidad, seccion: seccion, textoOriginal: textoOriginal, confianza: confianza, porTamano: {...porTamano});

  Map<String, dynamic> toJson() => {
        'nombre': nombre,
        'cantidad': cantidad,
        'unidad': unidad.name,
        if (seccion.isNotEmpty) 'seccion': seccion,
        if (textoOriginal != null) 'textoOriginal': textoOriginal,
        'confianza': confianza,
        if (porTamano.isNotEmpty) 'porTamano': porTamano,
      };

  factory IngredienteReceta.fromJson(Map<String, dynamic> j) {
    // Antes el escáner anotaba la sección en el nombre: «Azúcar glass (glaseado)».
    final vieja = j['seccion'] == null ? _seccionEnNombre.firstMatch(j['nombre'] as String) : null;
    return IngredienteReceta(
      nombre: vieja?[1] ?? j['nombre'] as String,
      cantidad: (j['cantidad'] as num).toDouble(),
      unidad: Unidad.porNombre(j['unidad'] as String),
      seccion: switch (vieja?[2]) {
        null => j['seccion'] as String? ?? '',
        'decorar' => 'Decoración',
        final s => '${s[0].toUpperCase()}${s.substring(1)}',
      },
      textoOriginal: j['textoOriginal'] as String?,
      confianza: (j['confianza'] as num?)?.toDouble() ?? 1,
      porTamano: (j['porTamano'] as Map?)?.map((k, v) => MapEntry(k as String, (v as num).toDouble())),
    );
  }
}

final _seccionEnNombre = RegExp(r'^(.+) \((relleno|glaseado|cubierta|betún|merengue|decorar)\)$');

const umbralConfianza = 0.8;

/// Otro tamaño del mismo pastel (RN-TAM-01). El de la receta capturada no lleva ficha: es la receta misma.
class TamanoReceta {
  TamanoReceta({required this.id, this.nombre = '', required this.porciones, this.precio, this.factor});

  final String id;
  String nombre;
  int porciones;
  double? precio;

  /// Por cuánto se multiplican las cantidades. null: según las porciones (RN-TAM-03).
  double? factor;

  TamanoReceta copia() => TamanoReceta(id: id, nombre: nombre, porciones: porciones, precio: precio, factor: factor);

  Map<String, dynamic> toJson() => {'id': id, 'nombre': nombre, 'porciones': porciones, 'precio': precio, 'factor': factor};

  factory TamanoReceta.fromJson(Map<String, dynamic> j) => TamanoReceta(
        id: j['id'] as String,
        nombre: j['nombre'] as String,
        porciones: (j['porciones'] as num).toInt(),
        precio: (j['precio'] as num?)?.toDouble(),
        factor: (j['factor'] as num?)?.toDouble(),
      );
}

class Receta {
  Receta({
    required this.id,
    required this.nombre,
    this.categoria = 'Pasteles',
    this.porciones = 8,
    this.tiempoTotalMin,
    this.horneadoMin,
    this.temperaturaC,
    this.dificultad = Dificultad.media,
    this.molde = '',
    this.costoAprox,
    List<String>? alergenos,
    List<IngredienteReceta>? ingredientes,
    List<String>? pasos,
    this.notas = '',
    this.origen = OrigenReceta.manual,
    this.favorita = false,
    DateTime? creadaEn,
    this.modelo3dId,
    this.descripcionCliente = '',
    this.precio,
    this.imagen,
    List<String>? hojas,
    this.tamanoBase = '',
    List<TamanoReceta>? tamanos,
    this.camposPorRevisar = const {},
  })  : alergenos = alergenos ?? [],
        ingredientes = ingredientes ?? [],
        pasos = pasos ?? [],
        hojas = hojas ?? [],
        tamanos = tamanos ?? [],
        creadaEn = creadaEn ?? DateTime.now();

  final String id;
  String nombre;
  String categoria;

  /// Porciones que rinde UN pastel.
  int porciones;
  int? tiempoTotalMin;
  int? horneadoMin;
  int? temperaturaC;
  Dificultad dificultad;
  String molde;
  double? costoAprox;
  List<String> alergenos;
  List<IngredienteReceta> ingredientes;
  List<String> pasos;
  String notas;
  OrigenReceta origen;
  bool favorita;
  DateTime creadaEn;
  String? modelo3dId;

  /// Lo que ve el cliente al compartir (RN-CLI-01, RN-CLI-02).
  String descripcionCliente;
  double? precio;

  /// Ruta de la foto del pastel en Supabase Storage (RN-CLI-04).
  String? imagen;

  /// Rutas de las fotos de la hoja escaneada; solo las ve el dueño (RN-ESC-06).
  List<String> hojas;

  /// Nombre del tamaño de la receta capturada; solo se usa si hay otros [tamanos] (RN-TAM-01).
  String tamanoBase;
  List<TamanoReceta> tamanos;

  /// Campos que el escáner o la importación marcaron con baja confianza.
  /// Solo vive durante la revisión; no se guarda.
  Set<String> camposPorRevisar;

  Receta copia({String? id}) => Receta(
        id: id ?? this.id,
        nombre: nombre,
        categoria: categoria,
        porciones: porciones,
        tiempoTotalMin: tiempoTotalMin,
        horneadoMin: horneadoMin,
        temperaturaC: temperaturaC,
        dificultad: dificultad,
        molde: molde,
        costoAprox: costoAprox,
        alergenos: [...alergenos],
        ingredientes: ingredientes.map((i) => i.copia()).toList(),
        pasos: [...pasos],
        notas: notas,
        origen: origen,
        favorita: favorita,
        creadaEn: creadaEn,
        modelo3dId: modelo3dId,
        descripcionCliente: descripcionCliente,
        precio: precio,
        imagen: imagen,
        hojas: [...hojas],
        tamanoBase: tamanoBase,
        tamanos: tamanos.map((t) => t.copia()).toList(),
        camposPorRevisar: {...camposPorRevisar},
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nombre': nombre,
        'categoria': categoria,
        'porciones': porciones,
        'tiempoTotalMin': tiempoTotalMin,
        'horneadoMin': horneadoMin,
        'temperaturaC': temperaturaC,
        'dificultad': dificultad.name,
        'molde': molde,
        'costoAprox': costoAprox,
        'alergenos': alergenos,
        'ingredientes': ingredientes.map((i) => i.toJson()).toList(),
        'pasos': pasos,
        'notas': notas,
        'origen': origen.name,
        'favorita': favorita,
        'creadaEn': creadaEn.toIso8601String(),
        'modelo3dId': modelo3dId,
        'descripcionCliente': descripcionCliente,
        'precio': precio,
        'imagen': imagen,
        'hojas': hojas,
        'tamanoBase': tamanoBase,
        'tamanos': tamanos.map((t) => t.toJson()).toList(),
      };

  factory Receta.fromJson(Map<String, dynamic> j) => Receta(
        id: j['id'] as String,
        nombre: j['nombre'] as String,
        categoria: j['categoria'] as String? ?? 'Pasteles',
        porciones: j['porciones'] as int? ?? 8,
        tiempoTotalMin: j['tiempoTotalMin'] as int?,
        horneadoMin: j['horneadoMin'] as int?,
        temperaturaC: j['temperaturaC'] as int?,
        dificultad: Dificultad.values.firstWhere((d) => d.name == j['dificultad'], orElse: () => Dificultad.media),
        molde: j['molde'] as String? ?? '',
        costoAprox: (j['costoAprox'] as num?)?.toDouble(),
        alergenos: (j['alergenos'] as List?)?.cast<String>() ?? [],
        ingredientes: (j['ingredientes'] as List? ?? [])
            .map((e) => IngredienteReceta.fromJson(e as Map<String, dynamic>))
            .toList(),
        pasos: (j['pasos'] as List?)?.cast<String>() ?? [],
        notas: j['notas'] as String? ?? '',
        origen: OrigenReceta.values.firstWhere((o) => o.name == j['origen'], orElse: () => OrigenReceta.manual),
        favorita: j['favorita'] as bool? ?? false,
        creadaEn: DateTime.tryParse(j['creadaEn'] as String? ?? ''),
        modelo3dId: j['modelo3dId'] as String?,
        descripcionCliente: j['descripcionCliente'] as String? ?? '',
        precio: (j['precio'] as num?)?.toDouble(),
        imagen: j['imagen'] as String?,
        hojas: (j['hojas'] as List?)?.cast<String>().toList(),
        tamanoBase: j['tamanoBase'] as String? ?? '',
        tamanos: (j['tamanos'] as List?)?.map((t) => TamanoReceta.fromJson(t as Map<String, dynamic>)).toList(),
      );
}
