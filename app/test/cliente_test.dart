// Compartir con clientes (RN-CLI).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recetario/core/config.dart';
import 'package:recetario/core/texto.dart';
import 'package:recetario/core/unidades.dart';
import 'package:recetario/logic/cliente.dart';
import 'package:recetario/logic/validacion.dart';
import 'package:recetario/main.dart';
import 'package:recetario/models/receta.dart';
import 'package:recetario/screens/tarjeta_receta.dart';
import 'package:recetario/services/repositorio_nube.dart';
import 'package:recetario/state/estado_app.dart';

import 'nube_test.dart' show NubeFalsa;

Receta _receta({String descripcion = '', double? precio}) => Receta(
      id: 'a',
      nombre: 'Pastel de prueba',
      descripcionCliente: descripcion,
      precio: precio,
      ingredientes: [IngredienteReceta(nombre: 'Harina', cantidad: 1, unidad: Unidad.taza)],
    );

void main() {
  test('RN-CLI-01: descripción y precio no son obligatorios, pero se avisa que faltan', () {
    expect(puedeGuardarse(validarReceta(_receta())), isTrue);
    expect(faltaParaCliente(_receta()), hasLength(2));
    expect(faltaParaCliente(_receta(descripcion: 'Rico', precio: 0)), isEmpty);
    expect(puedeGuardarse(validarReceta(_receta(precio: -1))), isFalse);
  });

  test('RN-CLI-03: el enlace funciona en cualquier servidor y lleva la clave tras #', () {
    expect(enlaceCliente(Uri.parse('https://x.github.io/recetario/#/'), 'abc'), 'https://x.github.io/recetario/cliente.html#abc');
    expect(enlaceCliente(Uri.parse('https://x.pages.dev/?a=1'), 'abc'), 'https://x.pages.dev/cliente.html#abc');
  });

  test('RN-CLI-06: el mensaje de WhatsApp conserva acentos, símbolos y la clave del enlace', () {
    const enlace = 'https://x.pages.dev/cliente.html#abc';
    final u = enlaceWhatsApp(nombre: 'Panqué & limón #1', empresa: ' Dulce Hogar ', enlace: enlace);
    expect(u.host, 'wa.me');
    expect(u.hasFragment, isFalse);
    expect(u.toString(), isNot(contains('+')));
    expect(u.queryParameters['text'], 'Hola, te comparto este pastel de Dulce Hogar: Panqué & limón #1\n$enlace');
    expect(enlaceWhatsApp(nombre: 'Flan', empresa: '', enlace: enlace).queryParameters['text'], startsWith('Hola, te comparto este pastel: Flan'));
  });

  test('la página para clientes usa la misma conexión que la app', () {
    final js = File('web/cliente.js').readAsStringSync();
    expect(js, contains(supabaseUrl));
    expect(js, contains(supabaseClavePublica));
  });

  test('precio con centavos', () {
    expect(formatearPrecio(1350), r'$1,350');
    expect(formatearPrecio(350.5), r'$350.50');
  });

  for (final ancho in [390.0, 1366.0]) {
    testWidgets('icono de pendiente y compartir a $ancho px', (tester) async {
      tester.view.physicalSize = Size(ancho, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final nube = NubeFalsa(DatosNube(recetas: [_receta()]));
      final estado = EstadoApp(nube: nube);
      await estado.cargar();
      await tester.pumpWidget(RecetarioApp(estado: estado));
      await tester.pumpAndSettle();
      expect(find.byType(IconoPorCompletar), findsOneWidget);

      await tester.tap(find.text('Pastel de prueba'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Compartir con un cliente'));
      await tester.pumpAndSettle();
      expect(find.text('Falta información para el cliente'), findsOneWidget);
      expect(nube.llamadas, isEmpty);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      estado.guardarReceta(_receta(descripcion: 'Suave', precio: 350));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Compartir con un cliente'));
      await tester.pumpAndSettle();
      expect(find.textContaining('cliente.html#11111111'), findsOneWidget);
      expect(find.text('Enviar por WhatsApp'), findsOneWidget);
      await tester.tap(find.text('Dejar de compartir'));
      await tester.pumpAndSettle();
      expect(nube.llamadas, ['guardar recetas Pastel de prueba', 'compartir a', 'dejar a']);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(IconoPorCompletar), findsNothing);
    });
  }
}
