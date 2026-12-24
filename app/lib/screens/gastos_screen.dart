import 'package:flutter/material.dart';

import '../core/texto.dart';
import '../core/unidades.dart';
import '../logic/gastos.dart';
import '../models/gasto.dart';
import '../state/estado_app.dart';
import '../ui/comunes.dart';
import '../ui/tema.dart';

/// Vista de administrador: gastos por día, semana y mes (proceso P-GAS, reglas RN-GAS).
class GastosScreen extends StatefulWidget {
  const GastosScreen({super.key});

  @override
  State<GastosScreen> createState() => _GastosScreenState();
}

class _GastosScreenState extends State<GastosScreen> {
  Periodo periodo = Periodo.semana;
  late DateTime elegido = periodo.inicio(DateTime.now());

  /// Último periodo que se ve en la gráfica.
  late DateTime ultimo = elegido;

  void _cambiarPeriodo(Periodo p) => setState(() {
        periodo = p;
        elegido = ultimo = p.inicio(DateTime.now());
      });

  void _mover(int n, int visibles) => setState(() {
        elegido = periodo.mover(elegido, n);
        if (elegido.isAfter(ultimo)) ultimo = elegido;
        if (elegido.isBefore(periodo.mover(ultimo, 1 - visibles))) ultimo = periodo.mover(elegido, visibles - 1);
      });

  Future<void> _editar(Gasto g) async {
    final estado = EstadoScope.of(context);
    final ctrl = TextEditingController(text: g.costo?.toStringAsFixed(2) ?? '');
    String? error;
    await showDialog<void>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text(g.ingrediente),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${formatearBase(g.cantidadBase, g.tipo)} · ${Periodo.dia.larga(g.fecha)}', style: const TextStyle(color: Paleta.tenue)),
            const SizedBox(height: 14),
            TextField(
              controller: ctrl,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: 'Lo que pagaste en total', prefixText: '\$ ', errorText: error),
            ),
          ]),
          actions: [
            TextButton(
              onPressed: () async {
                if (await confirmar(c, 'Eliminar gasto', 'Se quitará de tus gastos. Tu despensa no cambia.')) {
                  estado.eliminarGasto(g);
                  if (c.mounted) Navigator.pop(c);
                }
              },
              child: const Text('Eliminar'),
            ),
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () {
                final v = double.tryParse(ctrl.text.trim().replaceAll(',', '.'));
                if (v == null || v < 0 || !v.isFinite) return set(() => error = 'Escribe un número, por ejemplo 85.50');
                estado.ponerCosto(g, v);
                Navigator.pop(c);
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gastos = EstadoScope.of(context).gastos;
    final movil = Pantalla.esMovil(context);
    final visibles = switch (periodo) { Periodo.dia => movil ? 7 : 14, Periodo.semana => movil ? 6 : 8, Periodo.mes => movil ? 6 : 12 };
    final r = resumenGastos(gastos, periodo, elegido);
    final antes = resumenGastos(gastos, periodo, periodo.mover(elegido, -1)).total;
    final esActual = !elegido.isBefore(periodo.inicio(DateTime.now()));

    final desgloses = [
      _Desglose(titulo: 'Por pastel', filas: r.porPastel, total: r.total),
      _Desglose(titulo: 'Por ingrediente', filas: r.porIngrediente, total: r.total),
    ];

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(movil ? 20 : 32, 24, movil ? 20 : 32, 40),
      child: Centrado(
        ancho: 1000,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Administrador', style: titulo(movil ? 26 : 32)),
          const Text('Lo que gastas en ingredientes para tus pasteles.', style: TextStyle(color: Paleta.tenue)),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: SegmentedButton<Periodo>(
              segments: [for (final p in Periodo.values) ButtonSegment(value: p, label: Text(p.etiqueta))],
              selected: {periodo},
              showSelectedIcon: false,
              onSelectionChanged: (s) => _cambiarPeriodo(s.first),
            ),
          ),
          const SizedBox(height: 14),
          if (gastos.isEmpty)
            const Aviso(
              texto: 'Aún no hay gastos. Se registran solos cuando en Compras guardas lo comprado en la despensa, '
                  'o cuando agregas algo en Despensa y marcas «Lo compré hoy».',
            )
          else ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    Expanded(child: Text(periodo.larga(elegido), style: const TextStyle(fontWeight: FontWeight.w600))),
                    IconButton(tooltip: periodo.anterior, onPressed: () => _mover(-1, visibles), icon: const Icon(Icons.chevron_left)),
                    IconButton(
                      tooltip: 'Siguiente',
                      onPressed: esActual ? null : () => _mover(1, visibles),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ]),
                  Text(formatearPrecio(r.total), style: titulo(36)),
                  Text('${periodo.anterior}: ${formatearPrecio(antes)}', style: const TextStyle(color: Paleta.tenue, fontSize: 13)),
                  const SizedBox(height: 18),
                  GraficaGastos(
                    serie: serieGastos(gastos, periodo, ultimo, visibles),
                    periodo: periodo,
                    elegido: elegido,
                    alElegir: (d) => setState(() => elegido = d),
                  ),
                ]),
              ),
            ),
            if (r.sinCosto > 0) ...[
              const SizedBox(height: 12),
              Aviso(
                tipo: 'ambar',
                texto: r.sinCosto == 1
                    ? '1 compra no tiene precio y no suma. Tócala abajo para ponerlo.'
                    : '${r.sinCosto} compras no tienen precio y no suman. Tócalas abajo para ponerlo.',
              ),
            ],
            const SizedBox(height: 16),
            if (r.total > 0) ...[
              if (movil) ...[
                desgloses[0],
                const SizedBox(height: 16),
                desgloses[1],
              ] else
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: desgloses[0]),
                  const SizedBox(width: 16),
                  Expanded(child: desgloses[1]),
                ]),
              const SizedBox(height: 20),
            ],
            Text('Compras del periodo', style: titulo(18)),
            const SizedBox(height: 8),
            if (r.gastos.isEmpty)
              const Aviso(texto: 'No hubo compras en este periodo.')
            else
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(children: [
                  for (final (i, g) in r.gastos.indexed) ...[
                    if (i > 0) const Divider(),
                    ListTile(
                      onTap: () => _editar(g),
                      title: Text(g.ingrediente, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        '${formatearBase(g.cantidadBase, g.tipo)} · ${Periodo.semana.corta(g.fecha)}'
                        '${g.pasteles.isEmpty ? '' : ' · ${g.pasteles.keys.join(', ')}'}',
                        style: const TextStyle(fontSize: 12.5, color: Paleta.tenue),
                      ),
                      trailing: g.costo == null
                          ? const Etiqueta.ambar('Poner precio')
                          : Text(formatearPrecio(g.costo!), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    ),
                  ],
                ]),
              ),
          ],
        ]),
      ),
    );
  }
}

/// Barras de gasto por periodo. Se toca una barra para ver su detalle.
class GraficaGastos extends StatelessWidget {
  const GraficaGastos({super.key, required this.serie, required this.periodo, required this.elegido, required this.alElegir});
  final List<(DateTime, double)> serie;
  final Periodo periodo;
  final DateTime elegido;
  final ValueChanged<DateTime> alElegir;

  static const _alto = 160.0;

  /// Barras no elegidas: mismo tono, apagado, con contraste 3:1 sobre la tarjeta.
  static const _apagado = Color(0xFFB77F92);

  @override
  Widget build(BuildContext context) {
    final tope = topeEje(serie.fold(0, (m, s) => s.$2 > m ? s.$2 : m));
    const eje = TextStyle(fontSize: 11, color: Paleta.tenue);
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(
        height: _alto + 14,
        child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final v in [tope, tope / 2, 0.0]) SizedBox(height: 14, child: Text(formatearDinero(v), style: eje)),
        ]),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Stack(children: [
          for (final y in [0.0, 0.5, 1.0])
            Positioned(left: 0, right: 0, top: 7 + _alto * y, child: Container(height: 1, color: y == 1 ? Paleta.borde : Paleta.bordeSuave)),
          Row(children: [
            for (final (inicio, valor) in serie)
              Expanded(
                child: Tooltip(
                  message: '${periodo.larga(inicio)}: ${formatearPrecio(valor)}',
                  excludeFromSemantics: true,
                  child: Semantics(
                    button: true,
                    selected: inicio == elegido,
                    label: '${periodo.larga(inicio)}: ${formatearPrecio(valor)}',
                    excludeSemantics: true,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => alElegir(inicio),
                      child: Column(children: [
                        const SizedBox(height: 7),
                        SizedBox(
                          height: _alto,
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: Container(
                              // Un gasto pequeño siempre se alcanza a ver.
                              height: valor == 0 ? 0 : (_alto * valor / tope).clamp(3, _alto),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              constraints: const BoxConstraints(maxWidth: 28),
                              decoration: BoxDecoration(
                                color: inicio == elegido ? Paleta.acento : _apagado,
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          periodo.corta(inicio),
                          maxLines: 1,
                          style: inicio == elegido ? eje.copyWith(color: Paleta.tinta, fontWeight: FontWeight.w700) : eje,
                        ),
                        const SizedBox(height: 4),
                      ]),
                    ),
                  ),
                ),
              ),
          ]),
        ]),
      ),
    ]);
  }
}

class _Desglose extends StatelessWidget {
  const _Desglose({required this.titulo, required this.filas, required this.total});
  final String titulo;
  final List<MapEntry<String, double>> filas;
  final double total;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(titulo, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            for (final f in filas) ...[
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: Text(f.key, style: const TextStyle(fontSize: 13.5))),
                const SizedBox(width: 8),
                Text(formatearPrecio(f.value), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
              ]),
              const SizedBox(height: 5),
              Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: (f.value / total).clamp(0.01, 1.0),
                  child: Container(
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Paleta.acento,
                      borderRadius: BorderRadius.horizontal(right: Radius.circular(4)),
                    ),
                  ),
                ),
              ),
            ],
          ]),
        ),
      );
}
