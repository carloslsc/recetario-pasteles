import 'dart:math';

import '../core/texto.dart';
import '../models/gasto.dart';

/// Cómo se agrupan los gastos (RN-GAS-03). La semana empieza en lunes.
enum Periodo {
  dia('Día', 'Día anterior'),
  semana('Semana', 'Semana anterior'),
  mes('Mes', 'Mes anterior');

  const Periodo(this.etiqueta, this.anterior);
  final String etiqueta, anterior;

  DateTime inicio(DateTime f) => switch (this) {
        Periodo.dia => DateTime(f.year, f.month, f.day),
        Periodo.semana => DateTime(f.year, f.month, f.day - (f.weekday - 1)),
        Periodo.mes => DateTime(f.year, f.month),
      };

  /// Avanza [n] periodos desde un inicio de periodo.
  DateTime mover(DateTime i, int n) => switch (this) {
        Periodo.dia => DateTime(i.year, i.month, i.day + n),
        Periodo.semana => DateTime(i.year, i.month, i.day + 7 * n),
        Periodo.mes => DateTime(i.year, i.month + n),
      };

  /// Para el eje de la gráfica: «23», «21 dic», «dic».
  String corta(DateTime i) => switch (this) {
        Periodo.dia => '${i.day}',
        Periodo.semana => '${i.day} ${_meses[i.month - 1].substring(0, 3)}',
        Periodo.mes => _meses[i.month - 1].substring(0, 3),
      };

  /// «23 de diciembre de 2026», «21 dic – 27 dic 2026», «Diciembre de 2026».
  String larga(DateTime i) {
    if (this == Periodo.dia) return '${i.day} de ${_meses[i.month - 1]} de ${i.year}';
    if (this == Periodo.mes) return '${capitalizar(_meses[i.month - 1])} de ${i.year}';
    final f = DateTime(i.year, i.month, i.day + 6);
    return '${corta(i)} – ${corta(f)} ${f.year}';
  }
}

const _meses = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', //
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'
];

const sinPastel = 'Sin pastel asignado';

class ResumenGastos {
  ResumenGastos(this.gastos) {
    final pasteles = <String, double>{}, ingredientes = <String, double>{}, nombres = <String, String>{};
    for (final g in gastos) {
      final c = g.costo;
      if (c == null) {
        sinCosto++;
        continue;
      }
      total += c;
      final clave = claveIngrediente(g.ingrediente);
      nombres.putIfAbsent(clave, () => g.ingrediente);
      ingredientes[clave] = (ingredientes[clave] ?? 0) + c;
      final partes = g.pasteles.isEmpty ? const {sinPastel: 1.0} : g.pasteles;
      for (final p in partes.entries) {
        pasteles[p.key] = (pasteles[p.key] ?? 0) + c * p.value;
      }
    }
    porPastel = _mayores(pasteles);
    porIngrediente = _mayores({for (final e in ingredientes.entries) nombres[e.key]!: e.value});
  }

  final List<Gasto> gastos;
  double total = 0;

  /// Compras sin precio: no suman, se avisa (RN-GAS-02).
  int sinCosto = 0;
  late final List<MapEntry<String, double>> porPastel, porIngrediente;

  /// De mayor a menor; del octavo en adelante se juntan en «Otros».
  static List<MapEntry<String, double>> _mayores(Map<String, double> m) {
    final l = m.entries.where((e) => e.value > 0).toList()..sort((a, b) => b.value.compareTo(a.value));
    if (l.length <= 8) return l;
    return [...l.take(7), MapEntry('Otros', l.skip(7).fold(0.0, (s, e) => s + e.value))];
  }
}

/// Gastos del periodo que empieza en [inicio], del más reciente al más antiguo.
ResumenGastos resumenGastos(List<Gasto> todos, Periodo p, DateTime inicio) => ResumenGastos(
      todos.where((g) => p.inicio(g.fecha) == inicio).toList()..sort((a, b) => b.fecha.compareTo(a.fecha)),
    );

/// Total de cada uno de los [n] periodos que terminan en [ultimo], en orden.
List<(DateTime, double)> serieGastos(List<Gasto> todos, Periodo p, DateTime ultimo, int n) {
  final totales = <DateTime, double>{};
  for (final g in todos) {
    final i = p.inicio(g.fecha);
    totales[i] = (totales[i] ?? 0) + (g.costo ?? 0);
  }
  return [
    for (var k = n - 1; k >= 0; k--)
      if (p.mover(ultimo, -k) case final i) (i, totales[i] ?? 0)
  ];
}

/// Tope redondo del eje: 1, 2 o 5 × potencia de 10. Al menos 10.
double topeEje(double maximo) {
  if (maximo <= 10) return 10;
  final base = pow(10, (log(maximo) / ln10).floor()).toDouble();
  return [1, 2, 5, 10].map((x) => x * base).firstWhere((x) => x >= maximo * 0.999999);
}
