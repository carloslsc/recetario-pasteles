// Pruebas de guardado en la nube y sesión (RN-NUB, RN-SEG, P-SES) con servicios falsos.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recetario/core/unidades.dart';
import 'package:recetario/data/datos_ejemplo.dart';
import 'package:recetario/main.dart';
import 'package:recetario/models/ajustes.dart';
import 'package:recetario/models/despensa.dart';
import 'package:recetario/models/gasto.dart';
import 'package:recetario/models/modelo3d.dart';
import 'package:recetario/models/receta.dart';
import 'package:recetario/screens/sesion_screen.dart';
import 'package:recetario/services/repositorio_nube.dart';
import 'package:recetario/services/servicio_sesion.dart';
import 'package:recetario/state/estado_app.dart';

class NubeFalsa implements RepositorioNube {
  NubeFalsa([this.datos]);
  final DatosNube? datos;
  bool falla = false;
  final llamadas = <String>[];

  @override
  Future<DatosNube> cargar() async {
    if (falla) throw Exception('sin red');
    return datos ?? DatosNube();
  }

  @override
  Future<void> guardar(String tabla, List<Fila> filas) async {
    await Future<void>.delayed(Duration.zero);
    if (falla) throw Exception('sin red');
    llamadas.add('guardar $tabla ${filas.map((f) => f['nombre'] ?? '').join(',')}'.trim());
  }

  @override
  Future<void> borrar(String tabla, List<String> ids) async {
    if (falla) throw Exception('sin red');
    llamadas.add('borrar $tabla ${ids.join(',')}');
  }

  @override
  Future<String> subirFoto(Uint8List bytes) async => 'u/1.jpeg';
  @override
  String urlFoto(String ruta) => 'https://example.com/$ruta';
  @override
  Future<String> subirModelo(Uint8List bytes, Formato3D formato) async => 'u/m.glb';
  @override
  String urlModelo(String ruta) => 'https://example.com/$ruta';
  @override
  Future<String> subirHoja(Uint8List bytes) async => 'u/h.jpeg';
  @override
  Future<List<String>> urlsHojas(List<String> rutas) async => [for (final r in rutas) 'https://example.com/$r'];
  @override
  Future<void> borrarArchivos(String almacen, List<String> rutas) async => llamadas.add('archivos $almacen ${rutas.join(',')}');

  @override
  Future<String> compartir(String recetaId) async {
    llamadas.add('compartir $recetaId');
    return '11111111-2222-4333-8444-555555555555';
  }

  @override
  Future<void> dejarDeCompartir(String recetaId) async => llamadas.add('dejar $recetaId');
}

class SesionFalsa implements ServicioSesion {
  final _c = StreamController<void>.broadcast();
  @override
  String? usuarioId;
  @override
  Stream<void> get cambios => _c.stream;
  @override
  Future<String?> entrar(String correo, String contrasena) async {
    if (contrasena != 'buena') return 'El correo o la contraseña no son correctos.';
    usuarioId = correo;
    _c.add(null);
    return null;
  }

  @override
  Future<String?> cambiarContrasena(String nueva) async => null;

  @override
  Future<void> salir() async {
    usuarioId = null;
    _c.add(null);
  }
}

Receta _receta(String id, String nombre) =>
    Receta(id: id, nombre: nombre, ingredientes: [IngredienteReceta(nombre: 'Harina', cantidad: 1.5, unidad: Unidad.taza)]);

void main() {
  test('receta y despensa van a la nube y vuelven iguales', () {
    for (final r in recetasEjemplo()) {
      expect(recetaAFila(recetaDeFila(recetaAFila(r))), recetaAFila(r));
    }
    for (final d in despensaEjemplo()) {
      expect(despensaAFila(despensaDeFila(despensaAFila(d))), despensaAFila(d));
    }
  });

  test('modelo 3D va a la nube y vuelve igual', () {
    final m = Modelo3D(id: 'm', nombre: 'Panqué', origen: OrigenModelo.subido, formato: Formato3D.glb, estado: EstadoModelo.listo, archivo: 'u/m.glb', recetaId: 'a', tamanoBytes: 9);
    expect(modeloAFila(modeloDeFila(modeloAFila(m))), modeloAFila(m));
    final sql = File('../supabase/migrations/20261226000000_marca_y_modelos.sql').readAsStringSync() +
        File('../supabase/migrations/20261227000000_alergenos.sql').readAsStringSync();
    for (final c in [...modeloAFila(m).keys, ...Ajustes().toJson().keys]) {
      expect(sql, contains(RegExp('(\\n  |add column if not exists )$c ')));
    }
    for (final f in FuenteMarca.values) {
      expect(sql, contains("'${f.name}'"));
      expect(File('web/fuentes/${f.name}.woff2').existsSync(), isTrue);
      expect(File('web/cliente.html').readAsStringSync(), contains('marca-${f.name};'));
    }
  });

  test('RN-3D-05/09: el modelo se guarda, se vincula al cargar y se borra con su archivo', () async {
    Modelo3D m(String id, String? receta) => Modelo3D(id: id, nombre: id, origen: OrigenModelo.subido, formato: Formato3D.glb, estado: EstadoModelo.listo, archivo: 'u/$id.glb', recetaId: receta);
    final nube = NubeFalsa(DatosNube(recetas: [_receta('a', 'Uno')], modelos: [m('viejo', 'a')]));
    final e = EstadoApp(nube: nube);
    await e.cargar();
    expect(e.receta('a')!.modelo3dId, 'viejo');
    e.agregarModelo(m('nuevo', 'a'));
    await pumpEventQueue();
    expect(e.modelo('viejo')!.recetaId, isNull);
    expect(nube.llamadas, ['guardar modelos_3d nuevo,viejo']);
    e.eliminarModelo('nuevo');
    await pumpEventQueue();
    expect(nube.llamadas.skip(1), ['archivos modelos u/nuevo.glb', 'borrar modelos_3d nuevo']);
  });

  test('RN-ESC-06: al borrar la receta se borran su foto y su hoja; cambiar la foto borra la anterior', () async {
    final nube = NubeFalsa(DatosNube(recetas: [_receta('a', 'Uno')..imagen = 'f1'..hojas = ['h1', 'h2']]));
    final e = EstadoApp(nube: nube);
    await e.cargar();
    e.guardarReceta(e.receta('a')!.copia()..imagen = 'f2');
    e.eliminarReceta('a');
    await pumpEventQueue();
    expect(nube.llamadas.where((l) => l.startsWith('archivos')), ['archivos fotos f1', 'archivos fotos f2', 'archivos hojas h1,h2']);
  });

  test('las columnas que envía la app existen en la migración', () {
    final sql = File('../supabase/migrations/20261223000000_inicial.sql').readAsStringSync();
    final clientes = File('../supabase/migrations/20261225000000_clientes.sql').readAsStringSync() +
        File('../supabase/migrations/20261226000000_marca_y_modelos.sql').readAsStringSync() +
        File('../supabase/migrations/20261229000000_tamanos.sql').readAsStringSync();
    String tabla(String t) => sql.split('create table public.$t (')[1].split('\n);')[0];
    for (final c in recetaAFila(_receta('a', 'A')).keys) {
      expect(tabla('recetas') + clientes, contains(RegExp('(\\n  |add column if not exists )$c ')));
    }
    for (final c in despensaAFila(despensaEjemplo().first).keys) {
      expect(tabla('despensa'), contains(RegExp('\\n  $c ')));
    }
    final gastos = File('../supabase/migrations/20261228000000_gastos.sql').readAsStringSync();
    final g = Gasto(fecha: DateTime(2026, 12, 1), ingrediente: 'Harina', tipo: TipoUnidad.masa, cantidadBase: 5, origen: OrigenGasto.compra, pasteles: {'A': 1});
    for (final c in g.toJson().keys) {
      expect(gastos, contains(RegExp('\\n  $c ')));
    }
    expect(Gasto.fromJson(g.toJson()).toJson(), g.toJson());
  });

  test('una cuenta vacía no recibe datos de ejemplo ni escribe al cargar', () async {
    final nube = NubeFalsa();
    final e = EstadoApp(nube: nube);
    await e.cargar();
    expect(e.recetas, isEmpty);
    expect(e.despensa, isEmpty);
    await e.reintentarGuardado();
    expect(nube.llamadas, isEmpty);
  });

  test('RN-NUB-01: solo envía lo que cambió', () async {
    final nube = NubeFalsa(DatosNube(recetas: [_receta('a', 'Uno'), _receta('b', 'Dos')]));
    final e = EstadoApp(nube: nube);
    await e.cargar();
    e.alternarFavorita('a');
    await pumpEventQueue();
    e.eliminarReceta('b');
    await pumpEventQueue();
    e.guardarItemDespensa(ItemDespensa(nombre: 'Harina', tipo: TipoUnidad.masa, cantidadBase: 1));
    await pumpEventQueue();
    e.ponerPasteles('a', 2);
    await pumpEventQueue();
    expect(nube.llamadas, ['guardar recetas Uno', 'borrar recetas b', 'guardar despensa Harina', 'guardar compras']);
  });

  test('cambios hechos durante un envío no se pierden', () async {
    final nube = NubeFalsa();
    final e = EstadoApp(nube: nube);
    await e.cargar();
    e.guardarReceta(_receta('a', 'Uno'));
    e.guardarReceta(_receta('b', 'Dos'));
    await pumpEventQueue();
    expect(nube.llamadas, ['guardar recetas Uno', 'guardar recetas Dos']);
    expect(e.hayCambiosSinGuardar, isFalse);
  });

  test('RN-NUB-02: si falla, avisa y al reintentar se guarda', () async {
    final nube = NubeFalsa();
    final e = EstadoApp(nube: nube);
    await e.cargar();
    nube.falla = true;
    e.guardarReceta(_receta('a', 'Uno'));
    await pumpEventQueue();
    expect(e.errorGuardado, isNotNull);
    nube.falla = false;
    await e.reintentarGuardado();
    expect(e.errorGuardado, isNull);
    expect(nube.llamadas, ['guardar recetas Uno']);
  });

  testWidgets('P-SES: contraseña mala, entrar, aviso de error y cerrar sesión', (tester) async {
    final sesion = SesionFalsa();
    final nube = NubeFalsa(DatosNube(recetas: [_receta('a', 'Pastel de prueba')]));
    await tester.pumpWidget(RaizApp(sesion: sesion, crearRepositorio: () => nube));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'ana');
    await tester.enterText(find.byType(TextField).last, 'mala');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('no son correctos'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'buena');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(find.byType(SesionScreen), findsNothing);
    expect(find.text('Pastel de prueba', skipOffstage: false), findsOneWidget);

    nube.falla = true;
    tester.element(find.text('Mis recetas')).dependOnInheritedWidgetOfExactType<EstadoScope>()!.notifier!.alternarFavorita('a');
    await tester.pumpAndSettle();
    expect(find.textContaining('sin guardar en la nube'), findsOneWidget);
    nube.falla = false;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('sin guardar en la nube'), findsNothing);

    await tester.tap(find.byTooltip('Más opciones'));
    await tester.pumpAndSettle();
    expect(find.text('Restablecer datos de ejemplo'), findsNothing);
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.byType(SesionScreen), findsOneWidget);
  });

  testWidgets('si no se puede cargar, ofrece reintentar', (tester) async {
    final nube = NubeFalsa(DatosNube(recetas: [_receta('a', 'Pastel de prueba')]))..falla = true;
    final e = EstadoApp(nube: nube);
    await e.cargar();
    await tester.pumpWidget(RecetarioApp(estado: e));
    await tester.pumpAndSettle();
    expect(find.textContaining('No se pudieron cargar'), findsOneWidget);
    nube.falla = false;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('Mis recetas'), findsOneWidget);
  });
}
