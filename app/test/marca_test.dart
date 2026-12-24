// Ajustes de la marca (RN-MAR).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recetario/logic/alergenos.dart';
import 'package:recetario/logic/busqueda.dart';
import 'package:recetario/logic/marca.dart';
import 'package:recetario/main.dart';
import 'package:recetario/models/ajustes.dart';
import 'package:recetario/models/receta.dart';
import 'package:recetario/screens/modelos_screen.dart';
import 'package:recetario/screens/shell.dart';
import 'package:recetario/state/estado_app.dart';

import 'nube_test.dart' show NubeFalsa;

void main() {
  test('RN-MAR-03: color válido y legible', () {
    expect(normalizarColor(' 9c1249'), '#9C1249');
    expect(normalizarColor('rojo'), isNull);
    expect(seLeeEnTarjeta('#9C1249'), isTrue);
    expect(seLeeEnTarjeta('#FFEB3B'), isFalse);
  });

  test('RN-CLI-07: los textos de la página del cliente se leen sobre su fondo', () {
    final css = File('web/cliente.html').readAsStringSync();
    expect(css, contains('margin: 0 auto; background: ${fondoTarjetaCliente.toLowerCase()};'));
    String color(String regla) => RegExp('${RegExp.escape(regla)} \\{[^}]*[ ;]color: (#[0-9a-f]{6})').firstMatch(css)![1]!;
    for (final r in ['body', '#precio', '.nota', '#aviso']) {
      expect(contraste(color(r), fondoTarjetaCliente), greaterThanOrEqualTo(4.5), reason: r);
    }
    expect(contraste(color('li'), '#fffaf2'), greaterThanOrEqualTo(4.5));
  });

  test('RN-MAR-04/05: sugerencias según el catálogo y sin perder los ya usados', () {
    const ing = ['Harina', 'Leche', 'Fresa', 'Semillas de ajonjolí'];
    expect(sugerirAlergenos(ing, alergenosIniciales), ['Gluten', 'Lácteos']);
    expect(sugerirAlergenos(ing, ['Gluten', 'Fresas', 'Ajonjoli', 'Mariscos (todos)']), ['Gluten', 'Fresas', 'Ajonjoli']);
    expect(opcionesAlergenos(['Gluten'], ['Soya', 'Gluten']), ['Gluten', 'Soya']);
    expect(Ajustes.fromJson({'empresa': 'X'}).alergenos, alergenosIniciales);
    expect(nombreDeCatalogo(' lacteos', alergenosIniciales), 'Lácteos');
    expect(nombreDeCatalogo('kiwi', alergenosIniciales), 'Kiwi');
    final r = Receta(id: 'a', nombre: 'Flan', alergenos: ['Lacteos']);
    expect(buscarRecetas([r], FiltrosBusqueda()..sinAlergenos = {'Lácteos'}, []), isEmpty);
  });

  test('solo se acepta un GLB de verdad', () {
    expect(esGlb([0x67, 0x6C, 0x54, 0x46, ...List.filled(20, 0)]), isTrue);
    expect(esGlb('<html>no es un modelo'.codeUnits), isFalse);
  });

  for (final t in const [Size(390, 844), Size(844, 390), Size(744, 1133), Size(1366, 768)]) {
    testWidgets('ajustes en ${t.width.round()}×${t.height.round()}', (tester) async {
      tester.view.physicalSize = t;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      addTearDown(() => seccionActual.value = Seccion.recetas);
      final nube = NubeFalsa();
      final estado = EstadoApp(nube: nube);
      await estado.cargar();
      await tester.pumpWidget(RecetarioApp(estado: estado));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Más opciones'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(PopupMenuItem<String>, 'Ajustes'));
      await tester.pumpAndSettle();

      Future<void> tocar(Finder f) async {
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tester.enterText(find.widgetWithText(TextFormField, 'Nombre de la empresa'), 'Dulce Hogar');
      await tocar(find.text('Divertida'));
      await tester.enterText(find.widgetWithText(TextField, 'Otro color'), '#ffeb3b');
      await tester.pumpAndSettle();
      expect(find.textContaining('muy claro'), findsOneWidget);
      await tester.enterText(find.widgetWithText(TextField, 'Nuevo alérgeno'), 'lacteos');
      await tocar(find.text('Agregar'));
      expect(find.text('Ya está en el catálogo.'), findsOneWidget);
      await tester.enterText(find.widgetWithText(TextField, 'Nuevo alérgeno'), 'ajonjolí');
      await tocar(find.text('Agregar'));
      await tocar(find.byTooltip('Quitar Lácteos'));
      await tocar(find.text('Guardar'));
      expect(estado.ajustes.toJson(), {'empresa': 'Dulce Hogar', 'fuente': 'pacifico', 'color': '#FFEB3B', 'logo': null, 'alergenos': ['Gluten', 'Huevo', 'Nueces', 'Cacahuate', 'Soya', 'Ajonjolí']});
      expect(nube.llamadas, ['guardar ajustes']);
    });
  }
}
