// Orden y secciones de los ingredientes (RN-REC-13, RN-REC-14), despensa (RN-DES-06).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recetario/core/unidades.dart';
import 'package:recetario/logic/compras.dart';
import 'package:recetario/logic/lectura_receta.dart';
import 'package:recetario/logic/secciones.dart';
import 'package:recetario/models/receta.dart';
import 'package:recetario/screens/receta_editor_screen.dart';
import 'package:recetario/state/estado_app.dart';

IngredienteReceta ing(String n, [String s = '', double c = 100]) => IngredienteReceta(nombre: n, cantidad: c, unidad: Unidad.g, seccion: s);
String ver(Iterable<Object> f) => f.map((x) => x is IngredienteReceta ? '${x.nombre}:${x.seccion}' : '[$x]').join(' ');

void main() {
  test('mover dentro de una sección y entre secciones', () {
    final filas = filasPorSeccion([ing('A'), ing('R', 'Relleno'), ing('B')]);
    expect(ver(filas), '[] A: B: [Relleno] R:Relleno');
    expect(ver(moverFila(filas, 2, 1)), '[] B: A: [Relleno] R:Relleno');
    expect(ver(moverFila(filas, 1, 4)), '[] B: [Relleno] R:Relleno A:Relleno');
    expect(ver(moverFila(filas, 4, 0)).startsWith('[] R:'), isTrue); // Nada queda antes del primer título.
    expect(moverFila(filas, 0, 2), filas); // Los títulos no se mueven.
  });

  test('las recetas guardadas con la sección en el nombre se separan solas', () {
    final i = IngredienteReceta.fromJson({'nombre': 'Azúcar glass (glaseado)', 'cantidad': 3, 'unidad': 'taza'});
    expect([i.nombre, i.seccion], ['Azúcar glass', 'Glaseado']);
    expect(IngredienteReceta.fromJson({'nombre': 'Fresas (decorar)', 'cantidad': 3, 'unidad': 'g'}).seccion, 'Decoración');
    final otro = IngredienteReceta.fromJson({'nombre': 'Leche (entera)', 'cantidad': 1, 'unidad': 'l'});
    expect([otro.nombre, otro.seccion], ['Leche (entera)', '']);
    expect(IngredienteReceta.fromJson(ing('X', 'Relleno').toJson()).seccion, 'Relleno');
  });

  test('Compras suma el mismo ingrediente de todas las secciones', () {
    final r = Receta(id: 'a', nombre: 'A', ingredientes: [ing('Azúcar'), ing('Azúcar', 'Relleno', 50)]);
    final l = calcularCompras(recetas: [r], pastelesPorReceta: {'a': 2}, despensa: []);
    expect(l.single.necesitas, 300);
  });

  test('el escáner reconoce los títulos de sección', () {
    LineaLeida l(String t) => [for (final p in t.split(' ')) PalabraLeida(p, 95)];
    final r = interpretarReceta([
      [
        'Pastel',
        'Ingredientes para la masa',
        'Harina 300 g',
        'Para el relleno',
        'Fresas 200 g',
        'Ingredientes de la cubierta',
        'Crema 500 ml',
        'Preparación',
        'Mezclar todo.'
      ].map(l).toList(),
    ], id: 'x');
    expect(ver(r.ingredientes), 'Harina: Fresas:Relleno Crema:Cubierta');
    expect(r.pasos, ['Mezclar todo.']);
  });

  for (final tam in const [Size(360, 740), Size(1366, 768)]) {
    testWidgets('editor en ${tam.width.toInt()}: arrastrar, menú y secciones', (tester) async {
      tester.view.physicalSize = tam;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      Receta? guardada;
      final r = Receta(id: 'a', nombre: 'Prueba', ingredientes: [ing('Uno'), ing('Dos'), ing('Tres')], pasos: ['x']);
      await tester.pumpWidget(
          EstadoScope(estado: EstadoApp(), child: MaterialApp(home: RecetaEditorScreen(receta: r, alGuardar: (x) => guardada = x))));
      await tester.pumpAndSettle();
      Future<void> irA(String opcion, double paso) async {
        await tester.scrollUntilVisible(find.byTooltip(opcion), paso, scrollable: find.byType(Scrollable).first);
        await tester.pumpAndSettle();
      }

      await irA('Opciones del ingrediente 1', 80);
      final dedo = await tester.startGesture(tester.getCenter(find.byIcon(Icons.drag_indicator).first));
      for (var i = 0; i < 8; i++) {
        await dedo.moveBy(const Offset(0, 10));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await dedo.up();
      await tester.pumpAndSettle();

      await irA('Agregar sección', 80);
      await tester.tap(find.byTooltip('Agregar sección'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Relleno').last);
      await tester.pumpAndSettle();
      await irA('Opciones del ingrediente 1', -80);
      await tester.tap(find.byTooltip('Opciones del ingrediente 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pasar a Relleno'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      // Arrastrado: Dos, Uno, Tres; después, Dos pasa a Relleno.
      expect(ver(guardada!.ingredientes), 'Uno: Tres: Dos:Relleno');
    });
  }
}
