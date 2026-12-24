import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/texto.dart' show claveIngrediente;
import '../data/datos_ejemplo.dart';
import '../logic/compras.dart';
import '../logic/despensa.dart';
import '../logic/importacion.dart';
import '../logic/tamanos.dart';
import '../models/ajustes.dart';
import '../models/despensa.dart';
import '../models/gasto.dart';
import '../models/modelo3d.dart';
import '../models/receta.dart';
import '../services/repositorio_nube.dart';

/// Estado global de la app y única puerta para modificar datos.
///
/// Con [nube] (la app publicada) carga y guarda en Supabase solo lo que cambió (RN-NUB-01).
/// Sin [nube] (pruebas) usa el almacenamiento local y los datos de ejemplo.
class EstadoApp extends ChangeNotifier {
  EstadoApp({this.nube, this.alCerrarSesion, this.alCambiarContrasena});

  static const _clave = 'recetario.v1';

  final RepositorioNube? nube;
  final Future<void> Function()? alCerrarSesion;
  final Future<String?> Function(String nueva)? alCambiarContrasena;

  List<Receta> recetas = [];
  List<ItemDespensa> despensa = [];
  List<Modelo3D> modelos = [];
  Ajustes ajustes = Ajustes();

  /// Historial de compras (RN-GAS-01).
  List<Gasto> gastos = [];

  /// Lista de compras activa: receta y tamaño ([claveCompra]) → número de pasteles.
  Map<String, int> pastelesPorReceta = {};

  /// Claves de líneas de compra ya marcadas.
  Set<String> comprados = {};

  bool cargado = false;

  /// No se pudieron leer los datos de la nube.
  String? errorCarga;

  /// Hay cambios que no llegaron a la nube (RN-NUB-02).
  String? errorGuardado;

  bool _guardando = false, _otraVez = false, _cerrado = false;

  bool get hayCambiosSinGuardar => _guardando || errorGuardado != null;

  /// Última versión que la nube confirmó, por tabla: id → fila en JSON.
  final Map<String, Map<String, String>> _confirmado = {};

  @override
  void dispose() {
    _cerrado = true;
    super.dispose();
  }

  void _avisar() {
    if (!_cerrado) notifyListeners();
  }

  Future<void> _cargarNube() async {
    errorCarga = null;
    _avisar();
    try {
      final d = await nube!.cargar();
      recetas = [...d.recetas];
      despensa = [...d.despensa];
      modelos = [...d.modelos];
      ajustes = d.ajustes ?? Ajustes();
      gastos = [...d.gastos];
      for (final r in recetas) {
        r.modelo3dId = modelos.where((m) => m.recetaId == r.id).firstOrNull?.id;
      }
      pastelesPorReceta = {...d.pasteles};
      comprados = _clavesAlDia(d.comprados);
      _confirmado.addAll(_filasActuales());
      cargado = true;
    } catch (e) {
      debugPrint('Error al cargar: $e');
      errorCarga = 'No se pudieron cargar tus recetas. Revisa tu conexión e inténtalo de nuevo.';
    }
    _avisar();
  }

  /// Los checks guardados con la clave anterior («fresas|masa») siguen valiendo (RN-ING-02).
  static Set<String> _clavesAlDia(Iterable<String> claves) => {
        for (final c in claves)
          if (c.split('|') case [final nombre, final tipo]) '${claveIngrediente(nombre)}|$tipo' else c
      };

  Map<String, Map<String, String>> _filasActuales() => {
        'recetas': {for (final r in recetas) r.id: jsonEncode(recetaAFila(r))},
        'despensa': {for (final d in despensa) d.id: jsonEncode(despensaAFila(d))},
        'modelos_3d': {for (final m in modelos.where((m) => !m.temporal)) m.id: jsonEncode(modeloAFila(m))},
        'gastos': {for (final g in gastos) g.id: jsonEncode(g.toJson())},
        'ajustes': {'marca': jsonEncode(ajustes.toJson())},
        'compras': {'lista': jsonEncode({'pasteles': pastelesPorReceta, 'comprados': comprados.toList()})},
      };

  /// Envía a la nube solo lo que cambió (RN-NUB-01), un envío a la vez y en orden.
  Future<void> _guardarNube() async {
    if (_guardando) {
      _otraVez = true;
      return;
    }
    _guardando = true;
    String? error;
    do {
      _otraVez = false;
      error = null;
      for (final MapEntry(key: tabla, value: filas) in _filasActuales().entries) {
        final previas = _confirmado.putIfAbsent(tabla, () => {});
        final cambiadas = {
          for (final f in filas.entries)
            if (previas[f.key] != f.value) f.key: f.value
        };
        final borradas = previas.keys.where((id) => !filas.containsKey(id)).toList();
        try {
          if (cambiadas.isNotEmpty) {
            await nube!.guardar(tabla, [for (final f in cambiadas.values) jsonDecode(f) as Fila]);
            previas.addAll(cambiadas);
          }
          if (borradas.isNotEmpty) {
            await nube!.borrar(tabla, borradas);
            borradas.forEach(previas.remove);
          }
        } catch (e) {
          debugPrint('Error al guardar $tabla: $e');
          error = 'Hay cambios sin guardar en la nube. No cierres la app y reintenta.';
        }
      }
    } while (_otraVez);
    _guardando = false;
    errorGuardado = error;
    _avisar();
  }

  Future<void> reintentarGuardado() => _guardarNube();

  Future<void> cargar() async {
    if (nube != null) return _cargarNube();
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_clave);
    if (raw == null) {
      _cargarEjemplo();
    } else {
      try {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        recetas = (j['recetas'] as List).map((e) => Receta.fromJson(e as Map<String, dynamic>)).toList();
        despensa = (j['despensa'] as List).map((e) => ItemDespensa.fromJson(e as Map<String, dynamic>)).toList();
        modelos = (j['modelos'] as List).map((e) => Modelo3D.fromJson(e as Map<String, dynamic>)).toList();
        pastelesPorReceta = (j['compras'] as Map<String, dynamic>? ?? {}).map((k, v) => MapEntry(k, v as int));
        comprados = _clavesAlDia(((j['comprados'] as List?) ?? []).cast<String>());
        gastos = ((j['gastos'] as List?) ?? []).map((e) => Gasto.fromJson(e as Map<String, dynamic>)).toList();
        ajustes = Ajustes.fromJson(j['ajustes'] as Map<String, dynamic>? ?? {});
      } catch (_) {
        _cargarEjemplo();
      }
    }
    cargado = true;
    notifyListeners();
  }

  void _cargarEjemplo() {
    recetas = recetasEjemplo();
    despensa = despensaEjemplo();
    modelos = modelosEjemplo();
    pastelesPorReceta = {'r-tres-leches': 3, 'r-red-velvet': 1};
    comprados = {};
    gastos = [];
  }

  Future<void> _guardar() async {
    if (nube != null) return _guardarNube();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _clave,
      jsonEncode({
        'recetas': recetas.map((r) => r.toJson()).toList(),
        'despensa': despensa.map((d) => d.toJson()).toList(),
        // Los modelos temporales (archivos subidos sin backend) no se guardan.
        'modelos': modelos.where((m) => !m.temporal).map((m) => m.toJson()).toList(),
        'compras': pastelesPorReceta,
        'comprados': comprados.toList(),
        'ajustes': ajustes.toJson(),
        'gastos': gastos.map((g) => g.toJson()).toList(),
      }),
    );
  }

  void _cambio() {
    notifyListeners();
    _guardar();
  }

  /// Solo sin nube: con nube borraría las recetas del usuario.
  Future<void> restablecerEjemplo() async {
    if (nube != null) return;
    _cargarEjemplo();
    _cambio();
  }

  /// Quita de la nube archivos que ya no se usan. Si falla no afecta al usuario: solo ocupan espacio.
  Future<void> _limpiar(String almacen, Iterable<String?> rutas) async {
    final r = rutas.whereType<String>().toList();
    if (nube == null || r.isEmpty) return;
    try {
      await nube!.borrarArchivos(almacen, r);
    } catch (e) {
      debugPrint('No se borraron archivos de $almacen: $e');
    }
  }

  // ---------- Ajustes ----------
  void guardarAjustes(Ajustes a) {
    if (ajustes.logo != a.logo) _limpiar('fotos', [ajustes.logo]);
    ajustes = a;
    _cambio();
  }

  // ---------- Recetas ----------
  Receta? receta(String id) => recetas.where((r) => r.id == id).firstOrNull;

  void guardarReceta(Receta r) {
    r.camposPorRevisar = {};
    for (final i in r.ingredientes) {
      i.confianza = 1; // al confirmar, el usuario validó los datos
    }
    final idx = recetas.indexWhere((x) => x.id == r.id);
    if (idx >= 0) {
      if (recetas[idx].imagen != r.imagen) _limpiar('fotos', [recetas[idx].imagen]);
      recetas[idx] = r;
    } else {
      recetas.insert(0, r);
    }
    quitarSobrantes(pastelesPorReceta, r.id, r);
    _cambio();
  }

  void eliminarReceta(String id) {
    final r = receta(id);
    if (r != null) {
      _limpiar('fotos', [r.imagen]);
      _limpiar('hojas', r.hojas);
    }
    recetas.removeWhere((r) => r.id == id);
    quitarSobrantes(pastelesPorReceta, id, null);
    for (final m in modelos.where((m) => m.recetaId == id)) {
      m.recetaId = null;
    }
    _cambio();
  }

  void alternarFavorita(String id) {
    final r = receta(id);
    if (r == null) return;
    r.favorita = !r.favorita;
    _cambio();
  }

  /// Importa las filas que se pueden importar (RN-IMP-05). Devuelve cuántas.
  int importarFilas(List<FilaImportada> filas) {
    var n = 0;
    for (final f in filas.where((f) => f.seImporta)) {
      final r = f.receta;
      if (f.duplicadaDeId != null && f.accion == AccionDuplicada.actualizar) {
        final viejo = receta(f.duplicadaDeId!);
        final copia = r.copia(id: f.duplicadaDeId);
        copia.favorita = viejo?.favorita ?? false;
        copia.modelo3dId = viejo?.modelo3dId;
        // La hoja de cálculo no trae estos datos: se conservan.
        copia.descripcionCliente = viejo?.descripcionCliente ?? '';
        copia.precio = viejo?.precio;
        copia.imagen = viejo?.imagen;
        copia.hojas = [...?viejo?.hojas];
        copia.tamanoBase = viejo?.tamanoBase ?? '';
        copia.tamanos = [...?viejo?.tamanos];
        guardarSinAviso(copia);
      } else {
        guardarSinAviso(r);
      }
      n++;
    }
    _cambio();
    return n;
  }

  void guardarSinAviso(Receta r) {
    r.camposPorRevisar = {};
    final idx = recetas.indexWhere((x) => x.id == r.id);
    if (idx >= 0) {
      recetas[idx] = r;
    } else {
      recetas.insert(0, r);
    }
  }

  // ---------- Compras ----------
  List<LineaCompra> get lineasCompra =>
      calcularCompras(recetas: recetas, pastelesPorReceta: pastelesPorReceta, despensa: despensa);

  int get totalPasteles => pastelesPorReceta.values.fold(0, (a, b) => a + b);

  /// [clave]: la de [claveCompra].
  void ponerPasteles(String clave, int n) {
    if (n <= 0) {
      pastelesPorReceta.remove(clave);
    } else {
      pastelesPorReceta[clave] = n.clamp(1, 99);
    }
    _cambio();
  }

  void alternarComprado(String clave) {
    comprados.contains(clave) ? comprados.remove(clave) : comprados.add(clave);
    _cambio();
  }

  void vaciarCompras() {
    pastelesPorReceta.clear();
    comprados.clear();
    _cambio();
  }

  /// Pasa a la despensa lo comprado (marcado), lo registra como gasto de hoy y reinicia los checks (RN-COM-06, RN-GAS-01).
  int guardarCompradosEnDespensa() {
    var n = 0;
    for (final l in lineasCompra.where((l) => comprados.contains(l.clave) && l.comprar > 0)) {
      final existente = enDespensa(despensa, l.nombre, l.tipo);
      if (existente != null) {
        existente.cantidadBase += l.comprar;
      } else {
        despensa.add(ItemDespensa(nombre: l.nombre, tipo: l.tipo, cantidadBase: l.comprar));
      }
      gastos.add(Gasto(
        fecha: DateTime.now(),
        ingrediente: l.nombre,
        tipo: l.tipo,
        cantidadBase: l.comprar,
        costo: l.costo,
        origen: OrigenGasto.compra,
        pasteles: l.porReceta.map((r, c) => MapEntry(r, c / l.necesitas)),
      ));
      n++;
    }
    comprados.clear();
    _cambio();
    return n;
  }

  // ---------- Despensa ----------
  /// Devuelve false, sin guardar, si ese ingrediente ya está con la misma medida (RN-DES-05).
  /// Con [compradoEl], lo que aumentó se registra como gasto de esa fecha (RN-GAS-01).
  bool guardarItemDespensa(ItemDespensa item, {ItemDespensa? reemplaza, DateTime? compradoEl}) {
    final clave = claveLinea(item.nombre, item.tipo);
    final esElMismo = reemplaza != null && claveLinea(reemplaza.nombre, reemplaza.tipo) == clave;
    if (!esElMismo && enDespensa(despensa, item.nombre, item.tipo) != null) return false;
    final aumento = item.cantidadBase - (esElMismo ? reemplaza.cantidadBase : 0);
    if (compradoEl != null && aumento > 0) {
      final precio = item.precioPorUnidadBase;
      gastos.add(Gasto(
        fecha: compradoEl,
        ingrediente: item.nombre,
        tipo: item.tipo,
        cantidadBase: aumento,
        costo: precio == null ? null : aumento * precio,
        origen: OrigenGasto.despensa,
      ));
    }
    if (reemplaza != null) despensa.remove(reemplaza);
    despensa.add(item);
    despensa.sort((a, b) => a.nombre.compareTo(b.nombre));
    _cambio();
    return true;
  }

  void eliminarItemDespensa(ItemDespensa item) {
    despensa.remove(item);
    _cambio();
  }

  // ---------- Gastos ----------
  /// Fecha de la compra más reciente de ese ingrediente, si se registró.
  DateTime? ultimaCompra(ItemDespensa d) {
    final clave = claveLinea(d.nombre, d.tipo);
    DateTime? ultima;
    for (final g in gastos.where((g) => claveLinea(g.ingrediente, g.tipo) == clave)) {
      if (ultima == null || g.fecha.isAfter(ultima)) ultima = g.fecha;
    }
    return ultima;
  }

  /// Si la despensa no tenía precio para ese ingrediente, se queda con este (RN-GAS-02).
  void ponerCosto(Gasto g, double costo) {
    g.costo = costo;
    final d = enDespensa(despensa, g.ingrediente, g.tipo);
    if (d != null && costo > 0) d.precioPorUnidadBase ??= costo / g.cantidadBase;
    _cambio();
  }

  void eliminarGasto(Gasto g) {
    gastos.remove(g);
    _cambio();
  }

  // ---------- Modelos 3D ----------
  Modelo3D? modelo(String? id) => id == null ? null : modelos.where((m) => m.id == id).firstOrNull;

  Modelo3D? modeloDeReceta(Receta r) => modelo(r.modelo3dId);

  Set<String> get recetasConModelo =>
      recetas.where((r) => modeloDeReceta(r) != null).map((r) => r.id).toSet();

  void agregarModelo(Modelo3D m) {
    modelos.insert(0, m);
    if (m.recetaId != null) _vincular(m.id, m.recetaId);
    _cambio();
  }

  void vincularModelo(String modeloId, String? recetaId) {
    _vincular(modeloId, recetaId);
    _cambio();
  }

  void _vincular(String modeloId, String? recetaId) {
    final m = modelo(modeloId);
    if (m == null) return;
    // Una receta tiene como máximo un modelo principal (RN-3D-05).
    for (final r in recetas.where((r) => r.modelo3dId == modeloId)) {
      r.modelo3dId = null;
    }
    if (recetaId != null) {
      for (final otro in modelos.where((x) => x.recetaId == recetaId)) {
        otro.recetaId = null;
      }
    }
    m.recetaId = recetaId;
    if (recetaId != null) receta(recetaId)?.modelo3dId = modeloId;
  }

  void eliminarModelo(String id) {
    _limpiar('modelos', [modelo(id)?.archivo]);
    modelos.removeWhere((m) => m.id == id);
    for (final r in recetas.where((r) => r.modelo3dId == id)) {
      r.modelo3dId = null;
    }
    _cambio();
  }
}

/// Da acceso al estado desde cualquier pantalla: `EstadoScope.of(context)`.
class EstadoScope extends InheritedNotifier<EstadoApp> {
  const EstadoScope({super.key, required EstadoApp estado, required super.child}) : super(notifier: estado);

  static EstadoApp of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<EstadoScope>()!.notifier!;
}
