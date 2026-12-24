import 'package:flutter/material.dart';

import '../core/texto.dart';
import '../core/unidades.dart';
import '../logic/cliente.dart';
import '../logic/secciones.dart';
import '../logic/tamanos.dart';
import '../models/receta.dart';
import '../state/estado_app.dart';
import '../ui/comunes.dart';
import '../ui/tema.dart';
import 'compartir_dialogo.dart';
import 'hoja_original.dart';
import 'receta_editor_screen.dart';
import 'shell.dart';
import 'tarjeta_receta.dart' show PortadaReceta;
import 'visor3d_screen.dart';

class RecetaDetalleScreen extends StatefulWidget {
  const RecetaDetalleScreen({super.key, required this.recetaId});
  final String recetaId;

  @override
  State<RecetaDetalleScreen> createState() => _RecetaDetalleScreenState();
}

class _RecetaDetalleScreenState extends State<RecetaDetalleScreen> {
  int? porciones;

  /// Id del tamaño que se ve; null, el de la receta capturada (RN-TAM-05).
  String? tamano;
  final tengo = <int>{};

  @override
  Widget build(BuildContext context) {
    final estado = EstadoScope.of(context);
    final r = estado.receta(widget.recetaId);
    if (r == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Esta receta ya no existe.')));
    }
    final t = tamanoDe(r, tamano);
    final v = recetaEn(r, t); // Con las cantidades de ese tamaño.
    final p = porciones ?? v.porciones;
    final factor = p / v.porciones;
    final modelo = estado.modeloDeReceta(r);
    final ancho = MediaQuery.sizeOf(context).width;
    final dosColumnas = ancho >= 900;

    final cabecera = ClipRRect(
      borderRadius: BorderRadius.circular(dosColumnas ? 20 : 0),
      child: SizedBox(
        height: dosColumnas ? 300 : 220,
        child: Stack(fit: StackFit.expand, children: [
          PortadaReceta(receta: r, tam: 150),
          Positioned(
            right: 14,
            bottom: 14,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: Paleta.tinta),
              onPressed: () {
                if (modelo != null) {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => Visor3DScreen(modeloId: modelo.id)));
                } else {
                  Navigator.of(context).popUntil((r) => r.isFirst);
                  seccionActual.value = Seccion.modelos;
                  mostrarMensaje(context, 'Sube o graba un modelo y vincúlalo a "${r.nombre}".');
                }
              },
              icon: const Icon(Icons.view_in_ar),
              label: Text(modelo != null ? 'Ver en 3D' : 'Agregar modelo 3D'),
            ),
          ),
        ]),
      ),
    );

    final datos = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('${r.categoria} · ${r.origen.etiqueta}', style: const TextStyle(fontSize: 13, color: Paleta.tenue)),
      const SizedBox(height: 4),
      Text(r.nombre, style: titulo(28)),
      const SizedBox(height: 14),
      LayoutBuilder(builder: (context, c) {
        final cols = c.maxWidth < 380 ? 2 : 4;
        final w = (c.maxWidth - (cols - 1) * 8) / cols;
        final items = [
          ('Tiempo total', formatearMinutos(r.tiempoTotalMin)),
          ('Horneado', formatearMinutos(r.horneadoMin)),
          ('Horno', r.temperaturaC == null ? '—' : '${r.temperaturaC} °C'),
          ('Dificultad', r.dificultad.etiqueta),
          ('Molde', v.molde.isEmpty ? '—' : v.molde),
          ('Rinde (1 pastel)', '${v.porciones} porciones'),
          ('Costo aprox.', v.costoAprox == null ? '—' : formatearDinero(v.costoAprox!)),
          ('Por porción', v.costoAprox == null ? '—' : formatearDinero(v.costoAprox! / v.porciones)),
        ];
        return Wrap(spacing: 8, runSpacing: 8, children: [
          for (final i in items) SizedBox(width: w, child: Dato(etiqueta: i.$1, valor: i.$2)),
        ]);
      }),
      const SizedBox(height: 12),
      Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
        const Text('Alérgenos:', style: TextStyle(fontSize: 13, color: Paleta.tenue)),
        if (r.alergenos.isEmpty) const Text('ninguno registrado', style: TextStyle(fontSize: 13)),
        for (final a in r.alergenos) Etiqueta.ambar(a),
      ]),
      const SizedBox(height: 16),
      if (faltaParaCliente(r).isNotEmpty)
        Aviso(
          tipo: 'ambar',
          icono: Icons.edit_note,
          texto: 'Para compartirla con clientes falta ${faltaParaCliente(r).join(' y ')}.',
          accion: TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => RecetaEditorScreen(receta: r))),
            child: const Text('Completar'),
          ),
        ),
      if (r.hojas.isNotEmpty && estado.nube != null)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: OutlinedButton.icon(
            onPressed: () => verHojaOriginal(context, r),
            icon: const Icon(Icons.description_outlined),
            label: const Text('Ver hoja original'),
          ),
        ),
      if (v.precio != null) Text('Precio al cliente: ${formatearPrecio(v.precio!)}', style: const TextStyle(fontWeight: FontWeight.w600)),
      if (r.descripcionCliente.isNotEmpty) ...[const SizedBox(height: 4), Text(r.descripcionCliente)],
    ]);

    final ingredientes = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text('Ingredientes', style: titulo(18))),
        const Text('Porciones', style: TextStyle(fontSize: 13, color: Paleta.tenue)),
        const SizedBox(width: 8),
        Contador(valor: p, min: 1, etiqueta: 'porciones', onCambio: (v) => setState(() => porciones = v)),
      ]),
      if (r.tamanos.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(spacing: 8, runSpacing: 4, children: [
            for (final x in tamanosDe(r))
              ChoiceChip(
                label: Text(nombreTamano(r, x)),
                selected: x?.id == t?.id,
                onSelected: (_) => setState(() {
                  tamano = x?.id;
                  porciones = null;
                }),
              ),
          ]),
        ),
      if (factor != 1)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text('Cantidades ajustadas ×${(factor * 100).round() / 100}',
              style: const TextStyle(fontSize: 12.5, color: Paleta.acentoOscuro, fontWeight: FontWeight.w600)),
        ),
      const SizedBox(height: 6),
      for (final f in filasPorSeccion(v.ingredientes))
        if (f is String) ...[
          // Los títulos solo hacen falta si hay más de una sección (RN-REC-13).
          if (seccionesDe(v.ingredientes).length > 1 && v.ingredientes.any((i) => i.seccion == f))
            Padding(padding: const EdgeInsets.only(top: 12, bottom: 2), child: Text(nombreSeccion(f), style: titulo(15.5))),
        ] else if (v.ingredientes.indexOf(f as IngredienteReceta) case final i)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: Paleta.verde,
            dense: true,
            value: tengo.contains(i),
            onChanged: (_) => setState(() => tengo.contains(i) ? tengo.remove(i) : tengo.add(i)),
            title: Row(children: [
              Expanded(child: Text(v.ingredientes[i].nombre, style: const TextStyle(fontSize: 14.5))),
              Text(formatearCantidad(v.ingredientes[i].cantidad * factor, v.ingredientes[i].unidad),
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
            ]),
          ),
    ]);

    final pasos = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Pasos', style: titulo(18)),
      const SizedBox(height: 8),
      if (r.pasos.isEmpty) const Text('Sin pasos registrados.', style: TextStyle(color: Paleta.tenue)),
      for (var i = 0; i < r.pasos.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(
              radius: 13,
              backgroundColor: Paleta.acentoClaro,
              child: Text('${i + 1}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Paleta.acentoOscuro)),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(r.pasos[i], style: const TextStyle(fontSize: 14.5, height: 1.45))),
          ]),
        ),
      if (r.notas.isNotEmpty) ...[
        const SizedBox(height: 8),
        Aviso(texto: r.notas, icono: Icons.sticky_note_2_outlined),
      ],
    ]);

    final clave = claveCompra(r.id, t?.id);
    final enCompras = estado.pastelesPorReceta[clave];

    return Scaffold(
      appBar: AppBar(
        title: Text(dosColumnas ? '' : r.nombre, overflow: TextOverflow.ellipsis),
        actions: [
          if (estado.nube != null)
            IconButton(
              tooltip: 'Compartir con un cliente',
              onPressed: () => compartirReceta(context, r),
              icon: const Icon(Icons.share_outlined),
            ),
          IconButton(
            tooltip: r.favorita ? 'Quitar de favoritas' : 'Agregar a favoritas',
            onPressed: () => estado.alternarFavorita(r.id),
            icon: Icon(r.favorita ? Icons.favorite : Icons.favorite_border, color: Paleta.acento),
          ),
          IconButton(
            tooltip: 'Editar receta',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => RecetaEditorScreen(receta: r))),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Eliminar receta',
            onPressed: () async {
              if (await confirmar(context, 'Eliminar receta', '¿Eliminar "${r.nombre}"? Esta acción no se puede deshacer.')) {
                estado.eliminarReceta(r.id);
                if (context.mounted) Navigator.of(context).pop();
              }
            },
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: const BoxDecoration(color: Paleta.superficie, border: Border(top: BorderSide(color: Paleta.borde))),
          child: Centrado(
            ancho: 900,
            child: Row(children: [
              Expanded(
                child: Text(
                  enCompras == null ? 'No está en tu lista de compras' : 'En compras: $enCompras ${enCompras == 1 ? 'pastel' : 'pasteles'}',
                  style: const TextStyle(fontSize: 13.5, color: Paleta.tenue),
                ),
              ),
              FilledButton.icon(
                onPressed: () {
                  estado.ponerPasteles(clave, (enCompras ?? 0) + 1);
                  mostrarMensaje(context, 'Se agregó 1 pastel de "${nombreConTamano(r, t)}" a compras.');
                },
                icon: const Icon(Icons.add_shopping_cart),
                label: const Text('Agregar a compras'),
              ),
            ]),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(dosColumnas ? 32 : 0, dosColumnas ? 8 : 0, dosColumnas ? 32 : 0, 32),
        child: Centrado(
          ancho: 1200,
          child: dosColumnas
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    flex: 5,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      cabecera,
                      const SizedBox(height: 20),
                      datos,
                    ]),
                  ),
                  const SizedBox(width: 32),
                  Expanded(
                    flex: 6,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Card(child: Padding(padding: const EdgeInsets.all(18), child: ingredientes)),
                      const SizedBox(height: 16),
                      Card(child: Padding(padding: const EdgeInsets.all(18), child: pasos)),
                    ]),
                  ),
                ])
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  cabecera,
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      datos,
                      const SizedBox(height: 20),
                      ingredientes,
                      const Divider(height: 32),
                      pasos,
                    ]),
                  ),
                ]),
        ),
      ),
    );
  }
}

/// Texto auxiliar usado en otras pantallas.
String cantidadTexto(IngredienteReceta i) => formatearCantidad(i.cantidad, i.unidad);
