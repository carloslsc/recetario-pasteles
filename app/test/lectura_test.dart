// Lectura de fotos: del texto del OCR a la receta (RN-ESC-05 a RN-ESC-10).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:recetario/core/unidades.dart';
import 'package:recetario/logic/lectura_receta.dart';
import 'package:recetario/models/receta.dart';

List<LineaLeida> lineas(String t) => [
      for (final l in t.trim().split('\n')) [for (final p in l.trim().split(RegExp(r'\s+'))) PalabraLeida(p, 95)]
    ];

void main() {
  test('hoja real en dos fotos: panqué de blueberry', () {
    final r = interpretarReceta(paginasDesdeJson(File('test/datos/lectura_panque.json').readAsStringSync()), id: 'x');
    // ignore: avoid_print
    if (Platform.environment['VER'] != null) print('${r.toJson()}\n${r.camposPorRevisar}'.replaceAll('}, {', '},\n{'));
    expect(r.nombre, 'Panqué de blueberry con limón');
    expect(r.temperaturaC, 180);
    expect(r.horneadoMin, 25);
    expect(r.origen, OrigenReceta.escaneo);
    IngredienteReceta ing(String n) => r.ingredientes.firstWhere((i) => i.nombre == n, orElse: () => fail('Falta $n'));
    void es(String n, double c, Unidad u) {
      expect(ing(n).cantidad, closeTo(c, 0.001), reason: n);
      expect(ing(n).unidad, u, reason: n);
    }

    es('Huevo', 3, Unidad.pza);
    es('Vainilla', 1, Unidad.cdta);
    es('Leche condensada', 1, Unidad.pza);
    es('Leche', 1 / 3, Unidad.taza);
    es('Jugo de limón verde', 2, Unidad.cda);
    es('Harina', 300, Unidad.g);
    es('Polvo para hornear', 3, Unidad.cdta);
    es('Bicarbonato de sodio', 1, Unidad.cdta);
    es('Sal', 1 / 8, Unidad.cdta);
    es('Aceite', 0.75, Unidad.taza);
    es('Azúcar', 0.5, Unidad.taza);
    es('Blueberry', 1, Unidad.taza);
    es('Azúcar glass', 3, Unidad.taza);
    expect(ing('Azúcar glass').seccion, 'Glaseado'); // RN-REC-13
    es('Ralladura de limón amarillo', 1, Unidad.pza);
    expect(r.ingredientes, hasLength(14));
    expect(r.pasos.any((p) => p.endsWith('en forma envolvente.')), isTrue);
    expect(ing('Sal').confianza, lessThan(umbralConfianza));
    expect(r.alergenos, ['Gluten', 'Lácteos', 'Huevo']);
    expect(r.pasos.first, 'Precalentar el horno a 180 °C');
    expect(r.pasos, contains('Sacar y dejar enfriar.'));
    expect(r.notas, contains('blueberry (decoración)'));
    expect(r.camposPorRevisar, containsAll(['nombre', 'porciones', 'notas']));
  });

  test('misma hoja leída en Chrome: el número equivocado queda por revisar (RN-ESC-11)', () {
    final r = interpretarReceta(paginasDesdeJson(File('test/datos/lectura_panque_chrome.json').readAsStringSync()), id: 'x');
    // ignore: avoid_print
    if (Platform.environment['VER'] != null) print('${r.toJson()}'.replaceAll('}, {', '},\n{'));
    final mal = r.ingredientes.firstWhere((i) => i.nombre == 'Bicarbonato de sodio');
    expect(mal.cantidad, 4); // En la hoja dice 1.
    expect(mal.confianza, lessThan(umbralConfianza));
    expect(r.ingredientes, hasLength(14));
    expect(r.nombre, 'Panqué de blueberry con limón');
    expect(r.temperaturaC, 180);
    expect(r.horneadoMin, 25);
  });

  test('misma hoja leída con PaddleOCR: todas las cantidades impresas', () {
    final r = interpretarReceta(paginasDesdeJson(File('test/datos/lectura_panque_paddle.json').readAsStringSync()), id: 'x');
    expect(r.ingredientes.map((i) => '${i.cantidad.toStringAsFixed(3)} ${i.unidad.simbolo} ${i.nombre}'), [
      '3.000 pza Huevo', '1.000 pza Ralladura de limón amarillo', '1.000 cdta Vainilla', '1.000 pza Leche condensada',
      '0.333 taza Leche', '2.000 cda Jugo de limón verde', '300.000 g Harina', '3.000 cdta Polvo para hornear',
      '1.000 cdta Bicarbonato de sodio', '0.125 cdta Sal', '0.750 taza Aceite', '0.500 taza Azúcar', '1.000 taza Blueberry',
      '3.000 taza Azúcar glass', //
    ]);
    expect(r.nombre, 'Panqué de blueberry con limón');
    expect([r.temperaturaC, r.horneadoMin], [180, 25]);
    // La palabra adivinada queda por revisar (RN-ESC-09) y los apuntes van a las notas (RN-ESC-17).
    expect(r.ingredientes[1].confianza, lessThan(umbralConfianza));
    expect(r.notas, contains('Moldes paulina'));
    expect(r.pasos, contains('Sacar y dejar enfriar.'));
  });

  test('cantidades que el lector junta o confunde (RN-ESC-16)', () {
    final r = interpretarReceta([
      lineas('''
Flan
Ingredientes
Vainilla I cucharadita
Sal l pizca
Aceite 3/4taza
Azúcar I/2taza
Leche 11/2 taza
Miel 3/+taza
Jugo de limón verde 2cdas
Ralladura de limón amar.110 I pieza
•3 huevos
I limón
Harina 300g
Preparación
- Mezclar todo con la harina
- Hornear a I80 °C por 30 minutos.
''')
    ], id: 'x');
    expect(r.ingredientes.map((i) => '${i.cantidad} ${i.unidad.simbolo} ${i.nombre}'), [
      '1.0 cdta Vainilla', '0.125 cdta Sal', '0.75 taza Aceite', '0.5 taza Azúcar', '1.5 taza Leche', '0.75 taza Miel',
      '2.0 cda Jugo de limón verde', '1.0 pza Ralladura de limón amarillo', '3.0 pza Huevos', '1.0 pza Limón', '300.0 g Harina', //
    ]);
    // Donde hubo que adivinar, queda por revisar.
    final dudosos = [for (final i in r.ingredientes) if (i.confianza < umbralConfianza) i.nombre];
    expect(dudosos, ['Sal', 'Leche', 'Miel', 'Ralladura de limón amarillo', 'Limón']);
    expect(r.temperaturaC, 180);
    expect(r.pasos, ['Mezclar todo con la harina', 'Hornear a 180 °C por 30 minutos.']);
  });

  test('cantidad al inicio y pasos numerados', () {
    final r = interpretarReceta([
      lineas('''
Pastel de zanahoria
Rinde 12 porciones
Ingredientes:
250 g de harina
1 1/2 taza de azúcar
4 huevos
300g zanahoria
Preparación
1. Mezclar los secos con 250 g de harina
y reservar.
2. Hornear a 175°C por 40 minutos.
'''),
    ], id: 'x');
    expect(r.nombre, 'Pastel de zanahoria');
    expect(r.porciones, 12);
    expect(r.temperaturaC, 175);
    expect(r.horneadoMin, 40);
    expect(r.ingredientes.map((i) => '${i.cantidad} ${i.unidad.simbolo} ${i.nombre}'),
        ['250.0 g Harina', '1.5 taza Azúcar', '4.0 pza Huevos', '300.0 g Zanahoria']);
    expect(r.pasos, ['Mezclar los secos con 250 g de harina y reservar.', 'Hornear a 175 °C por 40 minutos.']);
  });

  test('rayones y «c/n» mal leído no se vuelven ingredientes (RN-ESC-10)', () {
    final r = interpretarReceta([
      [
        ...lineas('Panqué\nIngredientes\nHarina 300 g\nJugo de limón 2W 1 hmón'),
        [PalabraLeida('Y', 40), PalabraLeida('pon', 30), PalabraLeida('4', 60)],
      ]
    ], id: 'x');
    expect(r.ingredientes.map((i) => i.nombre), ['Harina']);
    expect(r.notas, contains('jugo de limón [1 hmón]'));
    expect(r.notas, contains('Y pon 4'));
  });

  test('cantidades raras quedan por revisar (RN-ESC-13)', () {
    final r = interpretarReceta([lineas('Flan\nIngredientes\nHuevos 41 piezas\nLeche 1/33 taza\nHarina 2 1/2 tazas\nAzúcar 300 g')], id: 'x');
    expect(r.ingredientes.map((i) => i.confianza < umbralConfianza), [true, true, false, false]);
  });

  test('sin texto legible avisa', () {
    expect(() => interpretarReceta([[]], id: 'x'), throwsA(isA<LecturaVacia>()));
  });

  test('un ingrediente sin cantidad queda en 0 y por revisar (RN-ESC-03)', () {
    final r = interpretarReceta([lineas('Flan\nIngredientes\nLeche evaporada\nHuevos 5 piezas')], id: 'x');
    expect(r.ingredientes.first.cantidad, 0);
    expect(r.ingredientes.first.confianza, lessThan(umbralConfianza));
  });
}
