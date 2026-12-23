// Pruebas de las reglas de negocio (docs/03-reglas-de-negocio.md).
import 'package:flutter_test/flutter_test.dart';
import 'package:recetario/core/texto.dart';
import 'package:recetario/core/unidades.dart';
import 'package:recetario/logic/compras.dart';
import 'package:recetario/logic/importacion.dart';
import 'package:recetario/logic/ingredientes_texto.dart';
import 'package:recetario/logic/validacion.dart';
import 'package:recetario/models/despensa.dart';
import 'package:recetario/models/receta.dart';

void main() {
  group('Unidades (RN-UNI)', () {
    test('convierte a base', () {
      expect(Unidad.kg.aBase(1.5), 1500);
      expect(Unidad.taza.aBase(2), 480);
      expect(Unidad.cdta.aBase(3), 15);
    });
    test('lee fracciones', () {
      expect(leerCantidad('1/2'), 0.5);
      expect(leerCantidad('1 ½'), 1.5);
      expect(leerCantidad('0,25'), 0.25);
      expect(leerCantidad('abc'), isNull);
    });
    test('muestra fracciones de cocina', () {
      expect(formatearCantidad(1 / 3, Unidad.taza), '⅓ taza');
      expect(formatearCantidad(1 + 2 / 3, Unidad.taza), '1 ⅔ taza');
      expect(formatearCantidad(1 / 8, Unidad.cdta), '⅛ cdta');
      expect(formatearCantidad(0.75, Unidad.taza), '¾ taza');
    });
    test('formatea base', () {
      expect(formatearBase(1250, TipoUnidad.masa), '1.3 kg');
      expect(formatearBase(360, TipoUnidad.volumen), '360 ml');
      expect(formatearBase(1, TipoUnidad.piezas), '1 pza');
    });
  });

  group('Compras (RN-COM)', () {
    final tl = Receta(id: 'a', nombre: 'A', ingredientes: [
      IngredienteReceta(nombre: 'Harina de trigo', cantidad: 200, unidad: Unidad.g),
      IngredienteReceta(nombre: 'Huevos', cantidad: 5, unidad: Unidad.pza),
    ]);
    final rv = Receta(id: 'b', nombre: 'B', ingredientes: [
      IngredienteReceta(nombre: 'harina', cantidad: 0.25, unidad: Unidad.kg),
      IngredienteReceta(nombre: 'Huevo', cantidad: 2, unidad: Unidad.pza),
    ]);
    final despensa = [
      ItemDespensa(nombre: 'Harina de trigo', tipo: TipoUnidad.masa, cantidadBase: 500, precioPorUnidadBase: 0.03),
      ItemDespensa(nombre: 'Huevos', tipo: TipoUnidad.piezas, cantidadBase: 12),
    ];

    test('multiplica por pasteles, une sinónimos y descuenta despensa', () {
      final l = calcularCompras(recetas: [tl, rv], pastelesPorReceta: {'a': 3, 'b': 1}, despensa: despensa);
      final harina = l.firstWhere((x) => x.clave.startsWith('harina de trigo'));
      expect(harina.necesitas, 850); // 200×3 + 250
      expect(harina.comprar, 350);
      expect(harina.costo, closeTo(10.5, 0.001));
      final huevos = l.firstWhere((x) => x.clave.startsWith('huevos'));
      expect(huevos.necesitas, 17); // 5×3 + 2
      expect(huevos.comprar, 5);
    });

    test('nunca compra cantidades negativas', () {
      final l = calcularCompras(recetas: [tl], pastelesPorReceta: {'a': 1}, despensa: despensa);
      expect(l.every((x) => x.comprar >= 0), isTrue);
      expect(l.every((x) => x.alcanza), isTrue);
    });
  });

  group('Ingredientes en texto', () {
    test('cantidad al inicio', () {
      final i = parsearIngrediente('200 g de harina');
      expect(i.cantidad, 200);
      expect(i.unidad, Unidad.g);
      expect(i.nombre, 'Harina');
    });
    test('piezas sin unidad', () {
      final i = parsearIngrediente('5 huevos');
      expect(i.cantidad, 5);
      expect(i.unidad, Unidad.pza);
    });
    test('sin cantidad queda por revisar', () {
      expect(parsearIngrediente('sal al gusto').confianza, lessThan(umbralConfianza));
    });
  });

  group('Validación (RN-REC)', () {
    test('bloquea sin nombre ni ingredientes', () {
      final p = validarReceta(Receta(id: 'x', nombre: ''));
      expect(puedeGuardarse(p), isFalse);
    });
    test('temperatura fuera de rango', () {
      final r = Receta(id: 'x', nombre: 'Pastel', temperaturaC: 400, ingredientes: [
        IngredienteReceta(nombre: 'Harina', cantidad: 1, unidad: Unidad.kg),
      ]);
      expect(validarReceta(r).any((p) => p.campo == 'temperaturaC'), isTrue);
    });
  });

  group('Importación (RN-IMP)', () {
    test('adivina columnas', () {
      expect(adivinarCampo('Pastel'), CampoImportacion.nombre);
      expect(adivinarCampo('Ingredientes'), CampoImportacion.ingredientes);
      expect(adivinarCampo('Rinde'), CampoImportacion.porciones);
      expect(adivinarCampo('Obs.'), CampoImportacion.notas);
    });
    test('detecta duplicadas y errores', () {
      final tabla = TablaImportada('x.csv', 'CSV', ['Nombre', 'Ingredientes', 'Tiempo'], [
        ['Red velvet', '250 g harina; 2 huevos', '1:45'],
        ['Pay de queso', '', '50'],
        ['Pastel de moka', '220 g harina', '1:3O'],
      ]);
      final existentes = [Receta(id: 'rv', nombre: 'Red Velvet')];
      final filas = convertirFilas(tabla, [CampoImportacion.nombre, CampoImportacion.ingredientes, CampoImportacion.tiempoTotal], existentes);
      expect(filas[0].estado, EstadoFila.duplicada);
      expect(filas[0].receta.tiempoTotalMin, 105);
      expect(filas[1].estado, EstadoFila.error);
      expect(filas[2].receta.camposPorRevisar, contains('tiempoTotalMin'));
    });
  });

  test('minutos', () {
    expect(leerMinutos('1:20'), 80);
    expect(leerMinutos('1 h 20 min'), 80);
    expect(leerMinutos('45'), 45);
    expect(leerMinutos('1:3O'), isNull);
  });
}
