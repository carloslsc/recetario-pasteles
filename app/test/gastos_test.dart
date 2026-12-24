// Vista de administrador: gastos por día, semana y mes (RN-GAS).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recetario/core/unidades.dart';
import 'package:recetario/logic/gastos.dart';
import 'package:recetario/main.dart';
import 'package:recetario/models/despensa.dart';
import 'package:recetario/models/gasto.dart';
import 'package:recetario/models/receta.dart';
import 'package:recetario/screens/shell.dart';
import 'package:recetario/state/estado_app.dart';

import 'nube_test.dart' show NubeFalsa;

Gasto _g(DateTime f, double? costo, {String ing = 'Harina', Map<String, double> pasteles = const {}}) =>
    Gasto(fecha: f, ingrediente: ing, tipo: TipoUnidad.masa, cantidadBase: 100, costo: costo, origen: OrigenGasto.compra, pasteles: pasteles);

void main() {
  test('RN-GAS-03: día, semana de lunes a domingo y mes, también al cambiar de año', () {
    final jueves = DateTime(2026, 12, 31, 23, 59);
    expect(Periodo.semana.inicio(jueves), DateTime(2026, 12, 28));
    expect(Periodo.semana.inicio(DateTime(2027, 1, 3)), DateTime(2026, 12, 28));
    expect(Periodo.semana.inicio(DateTime(2027, 1, 4)), DateTime(2027, 1, 4));
    expect(Periodo.semana.larga(DateTime(2026, 12, 28)), '28 dic – 3 ene 2027');
    expect(Periodo.mes.mover(DateTime(2027, 1), -1), DateTime(2026, 12));
    expect(Periodo.dia.mover(DateTime(2027, 1, 1), -1), DateTime(2026, 12, 31));

    final l = [_g(jueves, 10), _g(DateTime(2027, 1, 3), 5), _g(DateTime(2027, 1, 4), 1)];
    expect(serieGastos(l, Periodo.semana, DateTime(2027, 1, 4), 3).map((s) => s.$2), [0, 15, 1]);
    expect(serieGastos(l, Periodo.mes, DateTime(2027, 1), 2).map((s) => s.$2), [10, 6]);
    expect(serieGastos(l, Periodo.dia, DateTime(2027, 1, 4), 5).map((s) => s.$2), [10, 0, 0, 5, 1]);
  });

  test('RN-GAS-02/04: sin precio no suma y el gasto se reparte entre pasteles', () {
    final d = DateTime(2026, 12, 1);
    final r = resumenGastos([
      _g(d, 100, pasteles: {'A': 0.75, 'B': 0.25}),
      _g(d, 20, ing: 'Fresas'),
      _g(d, 5, ing: 'fresa'),
      _g(d, null),
    ], Periodo.dia, d);
    expect(r.total, 125);
    expect(r.sinCosto, 1);
    expect({for (final e in r.porPastel) e.key: e.value}, {'A': 75, 'B': 25, sinPastel: 25});
    expect({for (final e in r.porIngrediente) e.key: e.value}, {'Harina': 100, 'Fresas': 25});
  });

  test('tope redondo del eje', () {
    expect([0.0, 10.0, 11.0, 200.0, 201.0, 1000.0, 7300.0].map(topeEje), [10, 10, 20, 200, 500, 1000, 10000]);
  });

  test('RN-GAS-01: registra lo comprado y lo agregado a la despensa, no las correcciones', () {
    Receta r(String n, double g) => Receta(id: n, nombre: n, ingredientes: [IngredienteReceta(nombre: 'Harina', cantidad: g, unidad: Unidad.g)]);
    final e = EstadoApp(nube: NubeFalsa())
      ..recetas = [r('A', 300), r('B', 100)]
      ..despensa = [ItemDespensa(nombre: 'Harina', tipo: TipoUnidad.masa, cantidadBase: 100, precioPorUnidadBase: 0.5)]
      ..pastelesPorReceta = {'A': 1, 'B': 1};
    e.alternarComprado(e.lineasCompra.single.clave);
    e.guardarCompradosEnDespensa();
    expect(e.gastos.single.costo, 150); // (400 − 100) × 0.5
    expect(e.gastos.single.pasteles, {'A': 0.75, 'B': 0.25});

    final harina = e.despensa.single;
    final corregida = ItemDespensa(nombre: 'Harina', tipo: TipoUnidad.masa, cantidadBase: 500, precioPorUnidadBase: 0.5);
    e.guardarItemDespensa(corregida, reemplaza: harina);
    expect(e.gastos, hasLength(1));
    e.guardarItemDespensa(ItemDespensa(nombre: 'Harina', tipo: TipoUnidad.masa, cantidadBase: 700, precioPorUnidadBase: 0.5), reemplaza: corregida, compradoEl: DateTime(2026, 12, 20, 18));
    expect(e.gastos.last.costo, 100);
    expect(e.gastos.last.fecha, DateTime(2026, 12, 20));
    e.guardarItemDespensa(ItemDespensa(nombre: 'Leche', tipo: TipoUnidad.volumen, cantidadBase: 1000), compradoEl: DateTime.now());
    expect(e.gastos.last.costo, isNull);
    e.ponerCosto(e.gastos.last, 30);
    expect(e.despensa.firstWhere((d) => d.nombre == 'Leche').precioPorUnidadBase, 0.03);
  });

  testWidgets('RN-GAS-01: sin «Lo compré hoy» pide la fecha y la guarda', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final e = EstadoApp(nube: NubeFalsa())
      ..cargado = true
      ..recetas = [
        Receta(id: 'a', nombre: 'A', ingredientes: [IngredienteReceta(nombre: 'Harina', cantidad: 1, unidad: Unidad.g)])
      ];
    seccionActual.value = Seccion.despensa;
    await tester.pumpWidget(RecetarioApp(estado: e));
    await tester.pumpAndSettle();
    Future<void> tocar(Finder f) async {
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    final campo = find.text('Fecha de compra (opcional)');
    await tocar(find.text('Agregar'));
    await tocar(find.text('Harina'));
    expect(campo, findsNothing);
    await tocar(find.text('Lo compré hoy'));
    await tocar(campo);
    expect(find.text('Fecha de compra'), findsOneWidget);
    await tocar(find.byTooltip('Mes anterior'));
    await tocar(find.text('15'));
    await tocar(find.text('Aceptar'));
    await tocar(find.text('Guardar'));
    expect(find.text('Escribe la cantidad que compraste.'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Cantidad que tienes'), '2');
    await tocar(find.text('Guardar'));
    final hoy = DateTime.now();
    expect(e.gastos.single.fecha, DateTime(hoy.year, hoy.month - 1, 15));
    expect(find.textContaining('Comprado el 15 de'), findsOneWidget);

    // Corregir la cantidad sin fecha no registra nada.
    await tocar(find.text('Harina'));
    await tester.enterText(find.widgetWithText(TextField, 'Cantidad que tienes'), '3');
    await tocar(find.text('Guardar'));
    expect(e.gastos, hasLength(1));
    expect(e.despensa.single.cantidadBase, 3000);
    expect(tester.takeException(), isNull);
  });

  for (final tam in const [Size(360, 740), Size(744, 1133), Size(1366, 900)]) {
    testWidgets('administrador en ${tam.width.toInt()} px', (tester) async {
      tester.view.physicalSize = tam;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final hoy = DateTime.now();
      final e = EstadoApp(nube: NubeFalsa())
        ..cargado = true
        ..gastos = [
          _g(hoy, 1234.5, pasteles: {'Pastel con un nombre bastante largo para probar': 1}),
          _g(DateTime(hoy.year, hoy.month, hoy.day - 1), 80),
          _g(hoy, null, ing: 'Leche'),
        ];
      seccionActual.value = Seccion.gastos;
      await tester.pumpWidget(RecetarioApp(estado: e));
      await tester.pumpAndSettle();
      Future<void> tocar(Finder f) async {
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tocar(find.text('Mes'));
      await tocar(find.text('Día'));
      expect(find.text(r'$1,234.50'), findsWidgets);
      expect(find.text(r'Día anterior: $80'), findsOneWidget);
      await tocar(find.text('Leche'));
      await tester.enterText(find.byType(TextField), '65.5');
      await tocar(find.text('Guardar'));
      expect(find.text(r'$1,300'), findsOneWidget);
      await tocar(find.byTooltip('Día anterior'));
      expect(find.text(r'$80'), findsWidgets);
      expect(find.text(r'$1,300'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
