// Ajustes de la marca (RN-MAR).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recetario/logic/marca.dart';
import 'package:recetario/main.dart';
import 'package:recetario/models/ajustes.dart';
import 'package:recetario/screens/modelos_screen.dart';
import 'package:recetario/screens/shell.dart';
import 'package:recetario/state/estado_app.dart';

import 'nube_test.dart' show NubeFalsa;

void main() {
  test('RN-MAR-03: color válido y legible', () {
    expect(normalizarColor(' 9c1249'), '#9C1249');
    expect(normalizarColor('rojo'), isNull);
    expect(seLeeSobreBlanco('#9C1249'), isTrue);
    expect(seLeeSobreBlanco('#FFEB3B'), isFalse);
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
      await tocar(find.text('Guardar'));
      expect(estado.ajustes.toJson(), {'empresa': 'Dulce Hogar', 'fuente': 'pacifico', 'color': '#FFEB3B', 'logo': null});
      expect(nube.llamadas, ['guardar ajustes']);
    });
  }
}
