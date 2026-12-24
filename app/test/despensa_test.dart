// Carrito en las recetas, botón de comprados y selector de ingredientes (RN-COM-06, RN-COM-09, RN-DES-04, RN-DES-05).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recetario/core/texto.dart';
import 'package:recetario/core/unidades.dart';
import 'package:recetario/logic/compras.dart';
import 'package:recetario/logic/despensa.dart';
import 'package:recetario/main.dart';
import 'package:recetario/models/despensa.dart';
import 'package:recetario/models/receta.dart';
import 'package:recetario/screens/shell.dart';
import 'package:recetario/screens/tarjeta_receta.dart';
import 'package:recetario/state/estado_app.dart';

import 'nube_test.dart' show NubeFalsa;

Receta _receta(String id, Map<String, Unidad> ing) => Receta(id: id, nombre: 'Pastel $id', ingredientes: [
      for (final e in ing.entries) IngredienteReceta(nombre: e.key, cantidad: 2, unidad: e.value),
    ]);

void main() {
  test('RN-ING-02: singular y plural son el mismo ingrediente', () {
    for (final (a, b) in [
      ('Limón', 'limones'), ('Nuez', 'Nueces'), ('fresa', 'Fresas'), ('Huevo', 'huevos'), ('Aceite', 'aceites'),
      ('Dulce de leche', 'dulces de leche'), ('Azúcar glas', 'azúcar glass'), ('Vinagre', 'vinagres'), ('Arándano azul', 'arándanos azules'),
    ]) {
      expect(claveIngrediente(a), claveIngrediente(b), reason: '$a / $b');
      expect(claveIngrediente(claveIngrediente(a)), claveIngrediente(a));
    }
    expect(claveIngrediente('Leche'), isNot(claveIngrediente('Leche condensada')));
  });

  final recetas = [
    _receta('a', {'harina': Unidad.g, 'Limones': Unidad.pza, 'Fécula de maíz': Unidad.g}),
    _receta('b', {'Harina de trigo': Unidad.taza, 'limón': Unidad.pza, 'Azúcar': Unidad.kg}),
  ];

  test('RN-DES-04: ingredientes de las recetas sin repetir y con buscador', () {
    final l = ingredientesDeRecetas(recetas);
    expect(l.map((i) => i.nombre), ['Azúcar', 'Fécula de maíz', 'Harina', 'Limones']);
    expect(l[2].tipos, [TipoUnidad.masa, TipoUnidad.volumen]);
    expect(filtrarIngredientes(l, 'AZUC').single.nombre, 'Azúcar');
    expect(filtrarIngredientes(l, 'maicena').single.nombre, 'Fécula de maíz');
    expect(filtrarIngredientes(l, 'chocolate'), isEmpty);
    expect(filtrarIngredientes(l, ' ').length, 4);
  });

  test('RN-DES-05: la despensa no repite ingredientes y Compras suma los que ya lo estaban', () {
    ItemDespensa limon(String n, double c) => ItemDespensa(nombre: n, tipo: TipoUnidad.piezas, cantidadBase: c);
    final e = EstadoApp(nube: NubeFalsa());
    final primero = limon('Limón', 1);
    expect(e.guardarItemDespensa(primero), isTrue);
    expect(e.guardarItemDespensa(limon('limones', 5)), isFalse);
    expect(e.guardarItemDespensa(limon('Limones', 3), reemplaza: primero), isTrue);
    expect(e.despensa.single.cantidadBase, 3);

    final l = calcularCompras(recetas: recetas, pastelesPorReceta: {'a': 1, 'b': 1}, despensa: [limon('Limón', 1), limon('Limones', 2)]);
    expect(l.firstWhere((x) => x.tipo == TipoUnidad.piezas).comprar, 1);
    expect(l.where((x) => x.clave.startsWith('harina')).map((x) => x.nombre), ['Harina', 'Harina']);
  });

  for (final tam in const [Size(390, 844), Size(1366, 900)]) {
    testWidgets('carrito, comprados y despensa en ${tam.width.toInt()} px', (tester) async {
      tester.view.physicalSize = tam;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final e = EstadoApp(nube: NubeFalsa())
        ..recetas = [...recetas]
        ..cargado = true;
      seccionActual.value = Seccion.recetas;
      await tester.pumpWidget(RecetarioApp(estado: e));
      await tester.pumpAndSettle();
      Future<void> tocar(Finder f) async {
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      final id = tester.widget<BotonCompras>(find.byType(BotonCompras).first).receta.id;
      await tocar(find.byType(BotonCompras).first);
      await tocar(find.byType(BotonCompras).first);
      expect(e.pastelesPorReceta, {id: 2});

      seccionActual.value = Seccion.compras;
      await tester.pumpAndSettle();
      expect(find.text('Marca lo que compraste para guardarlo'), findsOneWidget);
      await tocar(find.byType(CheckboxListTile).first);
      final guardar = find.text('Guardar 1 comprado en la despensa');
      expect(tester.getTopLeft(guardar).dy, lessThan(tester.getTopLeft(find.byType(CheckboxListTile).first).dy));
      await tocar(guardar);
      expect(e.despensa, hasLength(1));

      e.despensa.clear();
      await tester.pump(const Duration(seconds: 5)); // se va el mensaje de abajo
      seccionActual.value = Seccion.despensa;
      await tester.pumpAndSettle();
      Future<void> elegirLimon() async {
        await tocar(find.text('Agregar'));
        await tester.enterText(find.widgetWithText(TextField, 'Buscar ingrediente'), 'limon');
        await tester.pumpAndSettle();
        expect(find.descendant(of: find.byType(AlertDialog), matching: find.byType(ListTile)), findsOneWidget);
        await tocar(find.widgetWithText(ListTile, 'Limones').last);
      }

      await elegirLimon();
      await tester.enterText(find.widgetWithText(TextField, 'Cantidad que tienes'), '4');
      await tocar(find.text('Guardar'));
      expect(e.despensa.single.nombre, 'Limones');
      expect(e.despensa.single.cantidadBase, 4);

      await elegirLimon();
      expect(find.text('Editar Limones'), findsOneWidget);
      await tester.enterText(find.widgetWithText(TextField, 'Cantidad que tienes'), '6');
      await tocar(find.text('Guardar'));
      expect(e.despensa.single.cantidadBase, 6);
      expect(tester.takeException(), isNull);
    });
  }
}
