import 'package:flutter/material.dart';

import '../core/unidades.dart';
import '../models/despensa.dart';
import '../state/estado_app.dart';
import '../ui/comunes.dart';
import '../ui/tema.dart';

/// Despensa: lo que tienes en casa y su precio aproximado (lo usa Compras y "Con lo que tengo").
class DespensaScreen extends StatelessWidget {
  const DespensaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final estado = EstadoScope.of(context);
    final movil = Pantalla.esMovil(context);
    final items = [...estado.despensa]..sort((a, b) => a.nombre.compareTo(b.nombre));
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editar(context, null),
        backgroundColor: Paleta.acento,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Agregar'),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(movil ? 20 : 32, 24, movil ? 20 : 32, 100),
        child: Centrado(
          ancho: 820,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Mi despensa', style: titulo(movil ? 26 : 32)),
            const Text('Lo que tienes en casa. Se descuenta al calcular compras.', style: TextStyle(color: Paleta.tenue)),
            const SizedBox(height: 16),
            if (items.isEmpty) const Aviso(texto: 'Tu despensa está vacía.'),
            Card(
              child: Column(children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0) const Divider(),
                  ListTile(
                    title: Text(items[i].nombre, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      items[i].precioPorUnidadBase == null
                          ? 'Sin precio'
                          : 'Precio aprox.: \$${_precioVisible(items[i])}',
                      style: const TextStyle(fontSize: 12.5, color: Paleta.tenue),
                    ),
                    trailing: Text(
                      items[i].cantidadBase <= 0 ? 'Agotado' : formatearBase(items[i].cantidadBase, items[i].tipo),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: items[i].cantidadBase <= 0 ? Paleta.acentoOscuro : Paleta.tinta,
                      ),
                    ),
                    onTap: () => _editar(context, items[i]),
                  ),
                ],
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  /// Muestra el precio por kg, litro o pieza, que es más fácil de entender.
  static String _precioVisible(ItemDespensa d) {
    final p = d.precioPorUnidadBase!;
    return switch (d.tipo) {
      TipoUnidad.masa => '${(p * 1000).toStringAsFixed(0)} / kg',
      TipoUnidad.volumen => '${(p * 1000).toStringAsFixed(0)} / l',
      TipoUnidad.piezas => '${p.toStringAsFixed(2)} / pza',
    };
  }

  Future<void> _editar(BuildContext context, ItemDespensa? item) async {
    final estado = EstadoScope.of(context);
    final nombre = TextEditingController(text: item?.nombre ?? '');
    var tipo = item?.tipo ?? TipoUnidad.masa;
    final esGrande = item != null && item.tipo != TipoUnidad.piezas;
    final cantidad = TextEditingController(
      text: item == null ? '' : (esGrande ? (item.cantidadBase / 1000).toString() : item.cantidadBase.toStringAsFixed(0)),
    );
    final precio = TextEditingController(
      text: item?.precioPorUnidadBase == null
          ? ''
          : (item!.tipo == TipoUnidad.piezas ? item.precioPorUnidadBase!.toString() : (item.precioPorUnidadBase! * 1000).toStringAsFixed(0)),
    );
    await showDialog<void>(
      context: context,
      builder: (c) => StatefulBuilder(builder: (c, set) {
        final unidadGrande = switch (tipo) { TipoUnidad.masa => 'kg', TipoUnidad.volumen => 'l', TipoUnidad.piezas => 'pzas' };
        return AlertDialog(
          title: Text(item == null ? 'Agregar a la despensa' : 'Editar ${item.nombre}'),
          content: SizedBox(
            width: 380,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: nombre, decoration: const InputDecoration(labelText: 'Ingrediente')),
              const SizedBox(height: 12),
              SegmentedButton<TipoUnidad>(
                segments: const [
                  ButtonSegment(value: TipoUnidad.masa, label: Text('Peso')),
                  ButtonSegment(value: TipoUnidad.volumen, label: Text('Volumen')),
                  ButtonSegment(value: TipoUnidad.piezas, label: Text('Piezas')),
                ],
                selected: {tipo},
                showSelectedIcon: false,
                onSelectionChanged: (s) => set(() => tipo = s.first),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: cantidad,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: 'Cantidad que tienes', suffixText: unidadGrande),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: precio,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: 'Precio aprox. (opcional)', prefixText: '\$ ', suffixText: 'por $unidadGrande'),
              ),
            ]),
          ),
          actions: [
            if (item != null)
              TextButton(
                onPressed: () {
                  estado.eliminarItemDespensa(item);
                  Navigator.pop(c);
                },
                child: const Text('Eliminar'),
              ),
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () {
                final n = nombre.text.trim();
                final cant = leerCantidad(cantidad.text) ?? 0;
                if (n.isEmpty || cant < 0) return;
                final factor = tipo == TipoUnidad.piezas ? 1 : 1000;
                final pr = double.tryParse(precio.text.replaceAll(',', '.'));
                estado.guardarItemDespensa(
                  ItemDespensa(nombre: n, tipo: tipo, cantidadBase: cant * factor, precioPorUnidadBase: pr == null ? null : pr / factor),
                  reemplaza: item,
                );
                Navigator.pop(c);
              },
              child: const Text('Guardar'),
            ),
          ],
        );
      }),
    );
  }
}
