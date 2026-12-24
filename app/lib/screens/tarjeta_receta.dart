import 'package:flutter/material.dart';

import '../core/texto.dart';
import '../logic/cliente.dart';
import '../logic/tamanos.dart';
import '../models/receta.dart';
import '../state/estado_app.dart';
import '../ui/comunes.dart';
import '../ui/tema.dart';
import 'receta_detalle_screen.dart';

void abrirReceta(BuildContext context, String id) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => RecetaDetalleScreen(recetaId: id)));

String resumenReceta(Receta r) => [formatearMinutos(r.tiempoTotalMin), '${r.porciones} porciones', r.dificultad.etiqueta].join(' · ');

/// Foto del pastel; sin foto (o si no carga), la ilustración.
class PortadaReceta extends StatelessWidget {
  const PortadaReceta({super.key, required this.receta, this.tam = 56});
  final Receta receta;
  final double tam;

  @override
  Widget build(BuildContext context) {
    final dibujo = IlustracionPastel(receta: receta, tam: tam);
    final nube = EstadoScope.of(context).nube;
    return nube == null || receta.imagen == null
        ? dibujo
        : Image.network(nube.urlFoto(receta.imagen!),
            fit: BoxFit.cover, semanticLabel: 'Foto de ${receta.nombre}', errorBuilder: (_, __, ___) => dibujo);
  }
}

/// Icono de que faltan datos para el cliente (RN-CLI-01).
class IconoPorCompletar extends StatelessWidget {
  const IconoPorCompletar({super.key, required this.receta});
  final Receta receta;

  @override
  Widget build(BuildContext context) {
    final texto = 'Falta ${faltaParaCliente(receta).join(' y ')}';
    return Tooltip(
      message: texto,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: const BoxDecoration(color: Paleta.ambarClaro, shape: BoxShape.circle),
        child: Icon(Icons.edit_note, color: Paleta.ambar, size: 20, semanticLabel: texto),
      ),
    );
  }
}

/// Suma 1 pastel a la lista. Si la receta tiene varios tamaños, pregunta cuál (RN-TAM-04).
Future<void> agregarACompras(BuildContext context, Receta r) async {
  final estado = EstadoScope.of(context);
  int llevas(TamanoReceta? t) => estado.pastelesPorReceta[claveCompra(r.id, t?.id)] ?? 0;
  TamanoReceta? elegido;
  if (r.tamanos.isNotEmpty) {
    final indice = await showDialog<int>(
      context: context,
      builder: (c) => SimpleDialog(title: const Text('¿Qué tamaño?'), children: [
        for (final (i, t) in tamanosDe(r).indexed)
          SimpleDialogOption(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            onPressed: () => Navigator.pop(c, i),
            child: Row(children: [
              Expanded(child: Text('${nombreTamano(r, t)} · ${t?.porciones ?? r.porciones} porciones')),
              if (llevas(t) > 0) Etiqueta.rosa('Llevas ${llevas(t)}'),
            ]),
          ),
      ]),
    );
    if (indice == null || !context.mounted) return;
    elegido = tamanosDe(r)[indice];
  }
  estado.ponerPasteles(claveCompra(r.id, elegido?.id), llevas(elegido) + 1);
  mostrarMensaje(context, 'Se agregó 1 pastel de "${nombreConTamano(r, elegido)}" a compras.');
}

/// Suma un pastel a la lista de compras sin abrir la receta (RN-COM-09).
class BotonCompras extends StatelessWidget {
  const BotonCompras({super.key, required this.receta, this.conTexto = false});
  final Receta receta;
  final bool conTexto;

  @override
  Widget build(BuildContext context) {
    final estado = EstadoScope.of(context);
    final n = pastelesDe(receta, estado.pastelesPorReceta);
    final icono = Badge(
      isLabelVisible: n > 0,
      label: Text('$n'),
      backgroundColor: Paleta.acento,
      child: const Icon(Icons.add_shopping_cart),
    );
    void agregar() => agregarACompras(context, receta);

    return conTexto
        ? OutlinedButton.icon(onPressed: agregar, icon: icono, label: Text(n == 0 ? 'Agregar a compras' : 'Agregar otro'))
        : IconButton(
            tooltip: n == 0 ? 'Agregar a compras' : 'Agregar otro a compras (llevas $n)',
            onPressed: agregar,
            color: Paleta.acento,
            icon: icono,
          );
  }
}

/// Fila de receta para listas en teléfono.
class FilaReceta extends StatelessWidget {
  const FilaReceta({super.key, required this.receta, this.extra});
  final Receta receta;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final estado = EstadoScope.of(context);
    final con3d = estado.modeloDeReceta(receta) != null;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => abrirReceta(context, receta.id),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(width: 76, height: 76, child: PortadaReceta(receta: receta)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(receta.nombre, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                const SizedBox(height: 3),
                Text(resumenReceta(receta), style: const TextStyle(fontSize: 13, color: Paleta.tenue)),
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 4, children: [
                  Etiqueta(receta.origen.etiqueta),
                  if (con3d) const Etiqueta.verde('Modelo 3D'),
                  if (receta.favorita) const Etiqueta.rosa('Favorita'),
                ]),
                if (extra != null) ...[const SizedBox(height: 6), extra!],
              ]),
            ),
            Column(children: [
              if (faltaParaCliente(receta).isNotEmpty) IconoPorCompletar(receta: receta),
              BotonCompras(receta: receta),
            ]),
          ]),
        ),
      ),
    );
  }
}

/// Tarjeta de receta para cuadrículas en tablet y escritorio.
class TarjetaReceta extends StatelessWidget {
  const TarjetaReceta({super.key, required this.receta, this.extra});
  final Receta receta;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final estado = EstadoScope.of(context);
    final con3d = estado.modeloDeReceta(receta) != null;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => abrirReceta(context, receta.id),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            height: 140,
            child: Stack(fit: StackFit.expand, children: [
              PortadaReceta(receta: receta, tam: 96),
              if (faltaParaCliente(receta).isNotEmpty) Positioned(bottom: 8, right: 8, child: IconoPorCompletar(receta: receta)),
              if (con3d) const Positioned(top: 10, right: 10, child: Etiqueta.verde('Modelo 3D')),
              if (receta.favorita)
                const Positioned(top: 8, left: 8, child: Icon(Icons.favorite, color: Paleta.acento, size: 22, semanticLabel: 'Favorita')),
            ]),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(receta.nombre,
                    maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                const SizedBox(height: 4),
                Text(resumenReceta(receta), style: const TextStyle(fontSize: 13, color: Paleta.tenue)),
                const SizedBox(height: 4),
                Text(receta.origen.etiqueta, style: const TextStyle(fontSize: 12, color: Paleta.tenue)),
                if (extra != null) ...[const SizedBox(height: 6), extra!],
                const Spacer(),
                const SizedBox(height: 10),
                SizedBox(width: double.infinity, child: BotonCompras(receta: receta, conTexto: true)),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Lista o cuadrícula según el ancho disponible.
class ListaRecetas extends StatelessWidget {
  const ListaRecetas({super.key, required this.recetas, this.extra, this.padding = const EdgeInsets.all(20)});
  final List<Receta> recetas;
  final Widget? Function(Receta)? extra;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth < 560) {
        return Column(children: [
          for (final r in recetas) Padding(padding: const EdgeInsets.only(bottom: 12), child: FilaReceta(receta: r, extra: extra?.call(r))),
        ]);
      }
      final columnas = (c.maxWidth / 260).floor().clamp(2, 5);
      final filas = <Widget>[];
      for (var i = 0; i < recetas.length; i += columnas) {
        filas.add(Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var j = 0; j < columnas; j++) ...[
                if (j > 0) const SizedBox(width: 16),
                Expanded(
                  child:
                      i + j < recetas.length ? TarjetaReceta(receta: recetas[i + j], extra: extra?.call(recetas[i + j])) : const SizedBox(),
                ),
              ],
            ]),
          ),
        ));
      }
      return Column(children: filas);
    });
  }
}
