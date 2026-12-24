import 'package:flutter/material.dart';

import '../core/texto.dart';
import '../logic/compras.dart';
import '../logic/tamanos.dart';
import '../state/estado_app.dart';
import '../ui/comunes.dart';
import '../ui/tema.dart';
import 'shell.dart';

/// Administrar compras (proceso P-COM).
class ComprasScreen extends StatefulWidget {
  const ComprasScreen({super.key});

  @override
  State<ComprasScreen> createState() => _ComprasScreenState();
}

class _ComprasScreenState extends State<ComprasScreen> {
  bool verYaTengo = false;

  @override
  Widget build(BuildContext context) {
    final estado = EstadoScope.of(context);
    final lineas = estado.lineasCompra;
    final porComprar = lineas.where((l) => !l.alcanza).toList();
    final yaTengo = lineas.where((l) => l.alcanza).toList();
    final marcados = porComprar.where((l) => estado.comprados.contains(l.clave)).length;
    final costoPendiente = porComprar
        .where((l) => !estado.comprados.contains(l.clave))
        .fold<double>(0, (s, l) => s + (l.costo ?? 0));
    final sinPrecio = porComprar.where((l) => l.costo == null).length;
    // Cada tamaño es una opción aparte (RN-TAM-04).
    final opciones = [
      for (final r in estado.recetas)
        for (final t in tamanosDe(r))
          (clave: claveCompra(r.id, t?.id), nombre: nombreConTamano(r, t), porciones: t?.porciones ?? r.porciones)
    ];
    final seleccion = opciones.where((o) => estado.pastelesPorReceta.containsKey(o.clave)).toList();
    final disponibles = opciones.where((o) => !estado.pastelesPorReceta.containsKey(o.clave)).toList();
    final movil = Pantalla.esMovil(context);
    final total = estado.totalPasteles;

    final panelRecetas = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('¿Qué vas a hornear?', style: titulo(18)),
      const SizedBox(height: 10),
      if (seleccion.isEmpty) const Aviso(texto: 'Agrega una receta para calcular lo que necesitas comprar.'),
      for (final r in seleccion)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(r.nombre, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
                    Text(
                      '${estado.pastelesPorReceta[r.clave]} ${estado.pastelesPorReceta[r.clave] == 1 ? 'pastel' : 'pasteles'} · '
                      '${r.porciones * estado.pastelesPorReceta[r.clave]!} porciones',
                      style: const TextStyle(fontSize: 12.5, color: Paleta.tenue),
                    ),
                  ]),
                ),
                Contador(
                  valor: estado.pastelesPorReceta[r.clave]!,
                  etiqueta: 'pasteles de ${r.nombre}',
                  onCambio: (v) => estado.ponerPasteles(r.clave, v),
                ),
              ]),
            ),
          ),
        ),
      if (disponibles.isNotEmpty) ...[
        const SizedBox(height: 4),
        DropdownButtonFormField<String>(
          key: ValueKey(disponibles.length),
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Agregar receta', prefixIcon: Icon(Icons.add)),
          items: [for (final r in disponibles) DropdownMenuItem(value: r.clave, child: Text(r.nombre, overflow: TextOverflow.ellipsis))],
          onChanged: (id) {
            if (id != null) estado.ponerPasteles(id, 1);
          },
        ),
      ],
      const SizedBox(height: 10),
      const Text(
        'Las cantidades se multiplican por el número de pasteles, se suman los ingredientes repetidos y se descuenta lo que tienes en tu despensa.',
        style: TextStyle(fontSize: 12.5, color: Paleta.tenue, height: 1.4),
      ),
      const SizedBox(height: 8),
      Wrap(spacing: 8, children: [
        TextButton.icon(
          onPressed: () => seccionActual.value = Seccion.despensa,
          icon: const Icon(Icons.kitchen_outlined),
          label: const Text('Editar despensa'),
        ),
        TextButton.icon(
          onPressed: () => seccionActual.value = Seccion.gastos,
          icon: const Icon(Icons.bar_chart),
          label: const Text('Ver gastos'),
        ),
        if (seleccion.isNotEmpty)
          TextButton.icon(
            onPressed: () async {
              if (await confirmar(context, 'Vaciar lista', 'Se quitarán todas las recetas y los checks.', si: 'Vaciar')) {
                estado.vaciarCompras();
              }
            },
            icon: const Icon(Icons.delete_sweep_outlined),
            label: const Text('Vaciar lista'),
          ),
      ]),
    ]);

    final lista = verYaTengo ? yaTengo : porComprar;
    final panelLista = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Paleta.tinta, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Por comprar · costo aprox.', style: TextStyle(color: Color(0xFFE8DCD5), fontSize: 12.5)),
              Text(formatearDinero(costoPendiente), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
              if (sinPrecio > 0)
                Text('$sinPrecio sin precio en la despensa', style: const TextStyle(color: Color(0xFFE8DCD5), fontSize: 11.5)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            const Text('Marcados', style: TextStyle(color: Color(0xFFE8DCD5), fontSize: 12.5)),
            Text('$marcados de ${porComprar.length}', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
          ]),
        ]),
      ),
      const SizedBox(height: 12),
      SegmentedButton<bool>(
        segments: [
          ButtonSegment(value: false, label: Text('Por comprar (${porComprar.length})')),
          ButtonSegment(value: true, label: Text('Ya tengo (${yaTengo.length})')),
        ],
        selected: {verYaTengo},
        showSelectedIcon: false,
        onSelectionChanged: (s) => setState(() => verYaTengo = s.first),
      ),
      const SizedBox(height: 8),
      // RN-COM-06: arriba y siempre visible, para que la lista no se mueva al marcar.
      if (!verYaTengo && porComprar.isNotEmpty) ...[
        FilledButton.icon(
          onPressed: marcados == 0
              ? null
              : () {
                  final n = estado.guardarCompradosEnDespensa();
                  mostrarMensaje(context, n == 1 ? 'Se guardó 1 ingrediente en tu despensa.' : 'Se guardaron $n ingredientes en tu despensa.');
                },
          icon: const Icon(Icons.kitchen),
          label: Text(switch (marcados) {
            0 => 'Marca lo que compraste para guardarlo',
            1 => 'Guardar 1 comprado en la despensa',
            _ => 'Guardar $marcados comprados en la despensa',
          }),
        ),
        const SizedBox(height: 8),
      ],
      if (lista.isEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Aviso(
            tipo: verYaTengo ? 'info' : 'ok',
            icono: verYaTengo ? Icons.info_outline : Icons.check_circle_outline,
            texto: seleccion.isEmpty
                ? 'Aún no hay recetas en la lista.'
                : (verYaTengo ? 'No te alcanza ningún ingrediente con la despensa.' : '¡Tienes todo lo necesario!'),
          ),
        ),
      Card(
        child: Column(children: [
          for (var i = 0; i < lista.length; i++) ...[
            if (i > 0) const Divider(),
            _FilaCompra(linea: lista[i], marcado: estado.comprados.contains(lista[i].clave), yaTengo: verYaTengo),
          ],
        ]),
      ),
    ]);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(movil ? 20 : 32, 24, movil ? 20 : 32, 40),
      child: Centrado(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Lista de compras', style: titulo(movil ? 26 : 32)),
          Text(total == 0 ? 'Sin pasteles seleccionados' : 'Para $total ${total == 1 ? 'pastel' : 'pasteles'}',
              style: const TextStyle(color: Paleta.tenue)),
          const SizedBox(height: 18),
          if (MediaQuery.sizeOf(context).width >= 900)
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 360, child: panelRecetas),
              const SizedBox(width: 28),
              Expanded(child: panelLista),
            ])
          else ...[
            panelRecetas,
            const SizedBox(height: 20),
            panelLista,
          ],
        ]),
      ),
    );
  }
}

class _FilaCompra extends StatelessWidget {
  const _FilaCompra({required this.linea, required this.marcado, required this.yaTengo});
  final LineaCompra linea;
  final bool marcado, yaTengo;

  @override
  Widget build(BuildContext context) {
    final estado = EstadoScope.of(context);
    final l = linea;
    return CheckboxListTile(
      value: yaTengo ? true : marcado,
      onChanged: yaTengo ? null : (_) => estado.alternarComprado(l.clave),
      activeColor: Paleta.verde,
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(
        l.nombre,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          decoration: marcado && !yaTengo ? TextDecoration.lineThrough : null,
          color: marcado && !yaTengo ? Paleta.tenue : Paleta.tinta,
        ),
      ),
      subtitle: Text('Necesitas ${l.necesitasTexto} · tienes ${l.tienesTexto}', style: const TextStyle(fontSize: 12.5, color: Paleta.tenue)),
      secondary: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(
          yaTengo ? 'Alcanza' : 'Comprar ${l.comprarTexto}',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: yaTengo ? Paleta.verde : (marcado ? Paleta.tenue : Paleta.acentoOscuro),
          ),
        ),
        if (!yaTengo && l.costo != null) Text(formatearDinero(l.costo!), style: const TextStyle(fontSize: 12, color: Paleta.tenue)),
      ]),
    );
  }
}
