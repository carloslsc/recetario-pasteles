// Tamaños de pastel: cantidades, precios, compras y validación (RN-TAM).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recetario/core/unidades.dart';
import 'package:recetario/logic/cliente.dart';
import 'package:recetario/logic/compras.dart';
import 'package:recetario/logic/tamanos.dart';
import 'package:recetario/logic/validacion.dart';
import 'package:recetario/models/receta.dart';
import 'package:recetario/screens/receta_detalle_screen.dart';
import 'package:recetario/screens/receta_editor_screen.dart';
import 'package:recetario/services/repositorio_nube.dart';
import 'package:recetario/state/estado_app.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mediano de 10 porciones; Grande de 20 (doble, pero 3 huevos fijados a mano); Mini con factor propio.
Receta receta() => Receta(
    id: 'a',
    nombre: 'Panqué',
    porciones: 10,
    precio: 300,
    costoAprox: 80,
    descripcionCliente: 'Rico',
    pasos: ['x'],
    ingredientes: [
      IngredienteReceta(nombre: 'Harina', cantidad: 300, unidad: Unidad.g),
      IngredienteReceta(nombre: 'Huevo', cantidad: 2, unidad: Unidad.pza, porTamano: {'g': 3}),
    ],
    tamanoBase: 'Mediano',
    tamanos: [
      TamanoReceta(id: 'g', nombre: 'Grande', porciones: 20, precio: 550),
      TamanoReceta(id: 'm', nombre: 'Mini', porciones: 4, precio: 150, factor: .5),
    ]);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('cantidades por tamaño: según porciones, factor propio o fijada a mano', () {
    final r = receta();
    List<double> c(String? id) => recetaEn(r, tamanoDe(r, id)).ingredientes.map((i) => i.cantidad).toList();
    expect(c(null), [300, 2]);
    expect(c('g'), [600, 3]);
    expect(c('m'), [150, 1]);
    final g = recetaEn(r, tamanoDe(r, 'g'));
    expect([g.precio, g.porciones, g.costoAprox, g.molde], [550, 20, 160, '']);
    expect(r.ingredientes.first.cantidad, 300); // No modifica la original.
  });

  test('Compras calcula cada tamaño por separado y reparte el gasto', () {
    final r = receta();
    final l = calcularCompras(recetas: [r], pastelesPorReceta: {'a': 1, claveCompra('a', 'g'): 2}, despensa: []);
    final harina = l.firstWhere((x) => x.nombre == 'Harina');
    expect(harina.necesitas, 300 + 2 * 600);
    expect(harina.porReceta, {'Panqué (Mediano)': 300, 'Panqué (Grande)': 1200});
    expect(l.firstWhere((x) => x.nombre == 'Huevo').necesitas, 2 + 2 * 3);
    // Sin tamaños, el nombre no cambia.
    final uno = calcularCompras(recetas: [r..tamanos.clear()], pastelesPorReceta: {'a': 1}, despensa: []);
    expect(uno.first.porReceta.keys, ['Panqué']);
  });

  test('quitar un tamaño o la receta lo saca de la lista de compras', () async {
    final e = EstadoApp()..recetas = [receta()];
    e.pastelesPorReceta = {'a': 1, 'a#g': 2, 'a#m': 1, 'ab': 4};
    e.guardarReceta(receta()..tamanos.removeWhere((t) => t.id == 'g'));
    expect(e.pastelesPorReceta, {'a': 1, 'a#m': 1, 'ab': 4});
    e.eliminarReceta('a');
    expect(e.pastelesPorReceta, {'ab': 4});
  });

  test('validación y lo que falta para el cliente', () {
    List<String> campos(Receta r) => validarReceta(r).where((p) => p.bloquea).map((p) => p.campo).toList();
    expect(campos(receta()), isEmpty);
    expect(campos(receta()..tamanoBase = ' '), ['tam:base']);
    expect(campos(receta()..tamanos[1].nombre = 'GRANDE'), ['tam:1']);
    expect(campos(receta()..tamanos[0].porciones = 0), ['tam:0']);
    expect(campos(receta()..tamanos[0].factor = 0), ['tam:0']);
    expect(faltaParaCliente(receta()), isEmpty);
    expect(faltaParaCliente(receta()..tamanos[0].precio = null), ['el precio de cada tamaño']);
  });

  test('se guarda y se lee igual en la nube y en local', () {
    final r = receta();
    expect(recetaAFila(recetaDeFila(recetaAFila(r))), recetaAFila(r));
    expect(Receta.fromJson(r.toJson()).toJson(), r.toJson());
    expect(r.copia().toJson(), r.toJson());
    final f = recetaAFila(r)..remove('tamanos');
    expect(recetaDeFila(f).tamanos, isEmpty);
  });

  testWidgets('el detalle cambia de tamaño y agrega ese tamaño a compras', (tester) async {
    tester.view.physicalSize = const Size(1366, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final e = EstadoApp()
      ..recetas = [receta()]
      ..cargado = true;
    await tester.pumpWidget(EstadoScope(estado: e, child: const MaterialApp(home: RecetaDetalleScreen(recetaId: 'a'))));
    expect(find.text('300 g'), findsOneWidget);
    await tester.tap(find.text('Grande'));
    await tester.pumpAndSettle();
    expect(find.text('600 g'), findsOneWidget);
    expect(find.text('Precio al cliente: \$550'), findsOneWidget);
    await tester.tap(find.text('Agregar a compras'));
    await tester.pumpAndSettle();
    expect(e.pastelesPorReceta, {'a#g': 1});
  });

  for (final ancho in const [360.0, 1366.0]) {
    testWidgets('editor en ${ancho.toInt()}: agregar un tamaño', (tester) async {
      tester.view.physicalSize = Size(ancho, 3200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      Receta? guardada;
      await tester.pumpWidget(EstadoScope(
        estado: EstadoApp(),
        child: MaterialApp(home: RecetaEditorScreen(receta: receta()..tamanos.clear(), alGuardar: (x) => guardada = x)),
      ));
      await tester.pumpAndSettle();
      Future<void> escribir(String campo, String v) => tester.enterText(find.widgetWithText(TextFormField, campo), v);
      await tester.tap(find.text('Agregar tamaño'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(guardada, isNull); // Falta el nombre.
      await escribir('Nombre del tamaño', 'Grande');
      await tester.enterText(find.widgetWithText(TextFormField, 'Porciones').last, '15');
      await escribir('Precio', '450');
      await tester.pumpAndSettle();
      expect(find.text('1.5 (según las porciones)'), findsOneWidget);
      await tester.tap(find.text('Ajustar ingredientes'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextFormField, '450').last, '500'); // Harina, sugerido 450.
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      final t = guardada!.tamanos.single;
      expect([t.nombre, t.porciones, t.precio, t.factor], ['Grande', 15, 450, null]);
      expect(recetaEn(guardada!, t).ingredientes.map((i) => i.cantidad), [500, 3]);
    });
  }
}
