import 'package:flutter/material.dart';

import '../logic/alergenos.dart';
import '../logic/busqueda.dart';
import '../models/receta.dart';
import '../state/estado_app.dart';
import '../ui/comunes.dart';
import '../ui/tema.dart';
import 'tarjeta_receta.dart';

class BuscarScreen extends StatefulWidget {
  const BuscarScreen({super.key});

  @override
  State<BuscarScreen> createState() => _BuscarScreenState();
}

class _BuscarScreenState extends State<BuscarScreen> {
  final filtros = FiltrosBusqueda();
  final ctrl = TextEditingController();

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  Widget _chip(String label, bool activo, VoidCallback onTap) => FilterChip(
        label: Text(label),
        selected: activo,
        onSelected: (_) => setState(onTap),
      );

  @override
  Widget build(BuildContext context) {
    final estado = EstadoScope.of(context);
    final resultados = buscarRecetas(estado.recetas, filtros, estado.despensa, conModelo: estado.recetasConModelo);
    final movil = Pantalla.esMovil(context);

    final panelFiltros = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Expanded(child: Text('Filtros', style: TextStyle(fontWeight: FontWeight.w600))),
        if (filtros.activos) TextButton(onPressed: () => setState(filtros.limpiar), child: const Text('Limpiar')),
      ]),
      const SizedBox(height: 6),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final c in categorias.take(5))
          _chip(c, filtros.categoria == c, () => filtros.categoria = filtros.categoria == c ? null : c),
        _chip('Menos de 1 h', filtros.maxMinutos == 60, () => filtros.maxMinutos = filtros.maxMinutos == 60 ? null : 60),
        _chip('Menos de 2 h', filtros.maxMinutos == 120, () => filtros.maxMinutos = filtros.maxMinutos == 120 ? null : 120),
        for (final d in Dificultad.values)
          _chip(d.etiqueta, filtros.dificultad == d, () => filtros.dificultad = filtros.dificultad == d ? null : d),
        for (final a in opcionesAlergenos(estado.ajustes.alergenos, estado.recetas.expand((r) => r.alergenos)))
          _chip('Sin ${a.toLowerCase()}', filtros.sinAlergenos.contains(a),
              () => filtros.sinAlergenos.contains(a) ? filtros.sinAlergenos.remove(a) : filtros.sinAlergenos.add(a)),
        _chip('Con modelo 3D', filtros.soloCon3D, () => filtros.soloCon3D = !filtros.soloCon3D),
        _chip('Favoritas', filtros.soloFavoritas, () => filtros.soloFavoritas = !filtros.soloFavoritas),
      ]),
      const SizedBox(height: 14),
      Card(
        child: SwitchListTile(
          value: filtros.conLoQueTengo,
          onChanged: (v) => setState(() => filtros.conLoQueTengo = v),
          activeColor: Paleta.acento,
          title: const Text('Con lo que tengo en casa', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
          subtitle: Text('Usa tu despensa (${estado.despensa.where((d) => d.cantidadBase > 0).length} ingredientes)',
              style: const TextStyle(fontSize: 12.5, color: Paleta.tenue)),
        ),
      ),
    ]);

    final listaResultados = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(child: Text(resultados.length == 1 ? '1 resultado' : '${resultados.length} resultados', style: titulo(20))),
      ]),
      const SizedBox(height: 12),
      if (resultados.isEmpty)
        const Aviso(texto: 'No encontramos recetas con esa búsqueda. Prueba con otra palabra o quita filtros.')
      else
        ListaRecetas(
          recetas: resultados.map((r) => r.receta).toList(),
          padding: EdgeInsets.zero,
          extra: filtros.conLoQueTengo
              ? (rec) {
                  final f = resultados.firstWhere((x) => x.receta.id == rec.id).faltantes;
                  return Text(
                    f.isEmpty ? 'Tienes todos los ingredientes' : 'Te faltan ${f.length}: ${f.join(', ')}',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: f.isEmpty ? Paleta.verde : Paleta.ambar),
                  );
                }
              : null,
        ),
    ]);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(movil ? 20 : 32, 24, movil ? 20 : 32, 40),
      child: Centrado(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Buscar recetas', style: titulo(movil ? 26 : 32)),
          const SizedBox(height: 14),
          TextField(
            controller: ctrl,
            autofocus: !movil,
            onChanged: (v) => setState(() => filtros.texto = v),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Nombre, ingrediente, molde…',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: ctrl.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Borrar búsqueda',
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() {
                        ctrl.clear();
                        filtros.texto = '';
                      }),
                    ),
            ),
          ),
          const SizedBox(height: 18),
          if (Pantalla.esEscritorio(context))
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 300, child: panelFiltros),
              const SizedBox(width: 28),
              Expanded(child: listaResultados),
            ])
          else ...[
            panelFiltros,
            const SizedBox(height: 20),
            listaResultados,
          ],
        ]),
      ),
    );
  }
}
