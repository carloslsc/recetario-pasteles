import 'package:flutter/material.dart';

import '../core/texto.dart' show claveIngrediente;
import '../core/unidades.dart';
import '../logic/despensa.dart';
import '../logic/gastos.dart' show Periodo;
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
        onPressed: () => _agregar(context),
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
                      [
                        items[i].precioPorUnidadBase == null ? 'Sin precio' : 'Precio aprox.: \$${_precioVisible(items[i])}',
                        if (estado.ultimaCompra(items[i]) case final f?) 'Comprado el ${Periodo.dia.larga(f)}',
                      ].join(' · '),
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

  /// Primero se elige el ingrediente; si ya está en la despensa, se edita ese (RN-DES-04, RN-DES-05).
  Future<void> _agregar(BuildContext context) async {
    final elegido = await _elegirIngrediente(context);
    if (elegido == null || !context.mounted) return;
    final despensa = EstadoScope.of(context).despensa;
    final libre = elegido.tipos.where((t) => enDespensa(despensa, elegido.nombre, t) == null).firstOrNull;
    await _editar(context, libre == null ? enDespensa(despensa, elegido.nombre, elegido.tipos.first) : null,
        elegido: elegido, tipoInicial: libre);
  }

  Future<IngredienteConocido?> _elegirIngrediente(BuildContext context) => showDialog<IngredienteConocido>(
        context: context,
        builder: (_) => const _SelectorIngrediente(),
      );

  Future<void> _editar(BuildContext context, ItemDespensa? item, {IngredienteConocido? elegido, TipoUnidad? tipoInicial}) async {
    final estado = EstadoScope.of(context);
    final conocidos = ingredientesDeRecetas(estado.recetas);
    var nombre = item?.nombre ?? elegido!.nombre;
    var tipo = item?.tipo ?? tipoInicial!;
    var comprado = item == null;
    DateTime? fecha;
    String? error, errorFecha;
    final esGrande = item != null && item.tipo != TipoUnidad.piezas;
    final cantidad = TextEditingController(
      text: item == null ? '' : (esGrande ? (item.cantidadBase / 1000).toString() : item.cantidadBase.toStringAsFixed(0)),
    );
    final precio = TextEditingController(
      text: item?.precioPorUnidadBase == null
          ? ''
          : (item!.tipo == TipoUnidad.piezas
              ? item.precioPorUnidadBase!.toString()
              : (item.precioPorUnidadBase! * 1000).toStringAsFixed(0)),
    );
    await showDialog<void>(
      context: context,
      builder: (c) => StatefulBuilder(builder: (c, set) {
        final unidadGrande = switch (tipo) { TipoUnidad.masa => 'kg', TipoUnidad.volumen => 'l', TipoUnidad.piezas => 'pzas' };
        final usados = conocidos.where((i) => i.clave == claveIngrediente(nombre)).firstOrNull?.tipos ?? const <TipoUnidad>[];
        // Se ofrecen las medidas que usan las recetas, más la que ya tenía.
        final tipos = TipoUnidad.values.where((t) => t == tipo || usados.contains(t)).toList();
        return AlertDialog(
          title: Text(item == null ? 'Agregar a la despensa' : 'Editar ${item.nombre}'),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const SizedBox(height: 6),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () async {
                    final otro = await _elegirIngrediente(c);
                    if (otro == null) return;
                    set(() {
                      nombre = otro.nombre;
                      if (!otro.tipos.contains(tipo)) tipo = otro.tipos.first;
                      error = null;
                    });
                  },
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Ingrediente',
                      suffixIcon: const Icon(Icons.search, semanticLabel: 'Cambiar ingrediente'),
                      errorText: error,
                      errorMaxLines: 3,
                    ),
                    child: Text(nombre),
                  ),
                ),
                if (tipos.length > 1) ...[
                  const SizedBox(height: 12),
                  SegmentedButton<TipoUnidad>(
                    segments: [
                      for (final t in tipos)
                        ButtonSegment(
                          value: t,
                          label: Text(
                              switch (t) { TipoUnidad.masa => 'Peso', TipoUnidad.volumen => 'Volumen', TipoUnidad.piezas => 'Piezas' }),
                        ),
                    ],
                    selected: {tipo},
                    showSelectedIcon: false,
                    onSelectionChanged: (s) => set(() {
                      tipo = s.first;
                      error = null;
                    }),
                  ),
                ],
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
                // RN-GAS-01: corregir una cantidad no es un gasto; por eso se pregunta.
                CheckboxListTile(
                  value: comprado,
                  onChanged: (v) => set(() {
                    comprado = v!;
                    errorFecha = null;
                  }),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text('Lo compré hoy', style: TextStyle(fontSize: 14.5)),
                  subtitle: !comprado
                      ? null
                      : Text(
                          item == null ? 'Se suma a tus gastos.' : 'Se suma a tus gastos lo que aumentó.',
                          style: const TextStyle(fontSize: 12.5, color: Paleta.tenue),
                        ),
                ),
                if (!comprado)
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () async {
                      final hoy = DateTime.now();
                      final f = await showDatePicker(
                        context: c,
                        initialDate: fecha ?? hoy,
                        firstDate: DateTime(hoy.year - 5),
                        lastDate: hoy,
                        helpText: 'Fecha de compra',
                        confirmText: 'Aceptar',
                      );
                      if (f != null && c.mounted) {
                        set(() {
                          fecha = f;
                          errorFecha = null;
                        });
                      }
                    },
                    child: InputDecorator(
                      isEmpty: fecha == null,
                      decoration: InputDecoration(
                        labelText: 'Fecha de compra (opcional)',
                        helperText: fecha == null ? 'Sin fecha no se suma a tus gastos.' : 'Se suma a tus gastos de ese día.',
                        errorText: errorFecha,
                        errorMaxLines: 2,
                        suffixIcon: fecha == null
                            ? const Icon(Icons.event)
                            : IconButton(
                                tooltip: 'Quitar fecha',
                                onPressed: () => set(() {
                                  fecha = null;
                                  errorFecha = null;
                                }),
                                icon: const Icon(Icons.close),
                              ),
                      ),
                      child: fecha == null ? null : Text(Periodo.dia.larga(fecha!)),
                    ),
                  ),
              ]),
            ),
          ),
          actions: [
            if (item != null)
              TextButton(
                onPressed: () async {
                  final si = await confirmar(c, 'Eliminar de la despensa',
                      '«${item.nombre}» se quitará de tu despensa junto con su precio. Tus gastos en Administrador no cambian.');
                  if (!si) return;
                  estado.eliminarItemDespensa(item);
                  if (c.mounted) Navigator.pop(c);
                },
                child: const Text('Eliminar'),
              ),
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () {
                final cant = leerCantidad(cantidad.text) ?? 0;
                if (cant < 0) return;
                final factor = tipo == TipoUnidad.piezas ? 1 : 1000;
                // Una fecha sin cantidad nueva no se podría registrar: mejor avisar que perderla.
                final mismo = item != null && item.tipo == tipo && claveIngrediente(item.nombre) == claveIngrediente(nombre);
                if (!comprado && fecha != null && cant * factor <= (mismo ? item.cantidadBase : 0)) {
                  return set(
                      () => errorFecha = mismo ? 'Para registrar la compra, aumenta la cantidad.' : 'Escribe la cantidad que compraste.');
                }
                final pr = double.tryParse(precio.text.replaceAll(',', '.'));
                final guardado = estado.guardarItemDespensa(
                  ItemDespensa(
                      nombre: nombre, tipo: tipo, cantidadBase: cant * factor, precioPorUnidadBase: pr == null ? null : pr / factor),
                  reemplaza: item,
                  compradoEl: comprado ? DateTime.now() : fecha,
                );
                if (!guardado) return set(() => error = 'Ya está en tu despensa con esa medida. Edita ese en la lista.');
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

/// Lista de ingredientes de las recetas, con buscador (RN-DES-04).
class _SelectorIngrediente extends StatefulWidget {
  const _SelectorIngrediente();

  @override
  State<_SelectorIngrediente> createState() => _SelectorIngredienteState();
}

class _SelectorIngredienteState extends State<_SelectorIngrediente> {
  String texto = '';

  @override
  Widget build(BuildContext context) {
    final estado = EstadoScope.of(context);
    final todos = ingredientesDeRecetas(estado.recetas);
    final lista = filtrarIngredientes(todos, texto);
    return AlertDialog(
      title: const Text('Elige un ingrediente'),
      content: SizedBox(
        width: 380,
        height: 420,
        child: todos.isEmpty
            ? const Aviso(texto: 'Aquí aparecen los ingredientes de tus recetas. Primero agrega una receta.')
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                TextField(
                  autofocus: true,
                  onChanged: (v) => setState(() => texto = v),
                  decoration: const InputDecoration(labelText: 'Buscar ingrediente', prefixIcon: Icon(Icons.search)),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: lista.isEmpty
                      ? const Aviso(texto: 'Ninguna receta usa ese ingrediente. Agrégalo primero en la receta.')
                      : ListView.builder(
                          itemCount: lista.length,
                          itemBuilder: (_, n) {
                            final i = lista[n];
                            final tengo = [
                              for (final d in estado.despensa)
                                if (claveIngrediente(d.nombre) == i.clave) formatearBase(d.cantidadBase, d.tipo)
                            ];
                            return ListTile(
                              title: Text(i.nombre),
                              subtitle: tengo.isEmpty ? null : Text('En tu despensa: ${tengo.join(' y ')}'),
                              onTap: () => Navigator.pop(context, i),
                            );
                          },
                        ),
                ),
              ]),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar'))],
    );
  }
}
