// Pruebas de pantallas: catálogo y detalle de receta visibles (P-REC, RN-UI-01).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recetario/logic/importacion.dart';
import 'package:recetario/main.dart';
import 'package:recetario/screens/receta_detalle_screen.dart';
import 'package:recetario/screens/receta_editor_screen.dart';
import 'package:recetario/screens/revisar_importacion_screen.dart';
import 'package:recetario/screens/shell.dart';
import 'package:recetario/screens/tarjeta_receta.dart';
import 'package:recetario/state/estado_app.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const tamanos = {
    'teléfono': Size(390, 844),
    'iPad mini': Size(744, 1133),
    'escritorio': Size(1366, 768),
  };

  for (final t in tamanos.entries) {
    testWidgets('abre una receta y muestra su contenido en ${t.key}', (tester) async {
      tester.view.physicalSize = t.value;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      seccionActual.value = Seccion.recetas;

      final estado = EstadoApp();
      await estado.cargar();
      await tester.pumpWidget(RecetarioApp(estado: estado));
      await tester.pumpAndSettle();
      expect(find.text('Mis recetas'), findsOneWidget);

      final tarjeta = find.byWidgetPredicate((w) => w is FilaReceta || w is TarjetaReceta).first;
      await tester.ensureVisible(tarjeta);
      await tester.pumpAndSettle();
      await tester.tap(tarjeta);
      await tester.pumpAndSettle();

      final detalle = find.byType(RecetaDetalleScreen);
      expect(detalle, findsOneWidget);
      // El contenido debe ocupar la mayor parte de la pantalla, no quedar tapado por la barra inferior.
      final cuerpo = find.descendant(of: detalle, matching: find.byType(SingleChildScrollView)).first;
      expect(tester.getSize(cuerpo).height, greaterThan(t.value.height * 0.6));
      expect(find.text('Ingredientes'), findsOneWidget);
    });
  }

  // Estas pantallas también tienen barra inferior: el cuerpo no debe quedar tapado.
  final conBarra = <String, Widget>{
    'editor': const RecetaEditorScreen(),
    'revisión de importación': RevisarImportacionScreen(
      tabla: TablaImportada('x.csv', 'CSV', const ['Nombre'], const []),
      filas: const [],
    ),
  };
  for (final p in conBarra.entries) {
    testWidgets('el contenido de ${p.key} es visible', (tester) async {
      tester.view.physicalSize = const Size(744, 1133);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(EstadoScope(estado: EstadoApp(), child: MaterialApp(home: p.value)));
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(Scrollable).first).height, greaterThan(1133 * 0.6));
    });
  }
}
