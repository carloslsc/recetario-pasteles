import 'package:flutter/material.dart';

import '../core/texto.dart';
import '../logic/importacion.dart';
import '../state/estado_app.dart';
import '../ui/comunes.dart';
import '../ui/tema.dart';
import 'receta_editor_screen.dart';
import 'shell.dart';

/// Comprobar y editar importación (P-IMP paso 3).
class RevisarImportacionScreen extends StatefulWidget {
  const RevisarImportacionScreen({super.key, required this.tabla, required this.filas});
  final TablaImportada tabla;
  final List<FilaImportada> filas;

  @override
  State<RevisarImportacionScreen> createState() => _RevisarImportacionScreenState();
}

class _RevisarImportacionScreenState extends State<RevisarImportacionScreen> {
  EstadoFila? filtro;

  int _cuenta(EstadoFila e) => widget.filas.where((f) => f.estado == e).length;

  Future<void> _editar(FilaImportada f) async {
    final estado = EstadoScope.of(context);
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => RecetaEditorScreen(
        receta: f.receta,
        modo: ModoEditor.revisarImportacion,
        alGuardar: (r) => f.receta = r,
      ),
    ));
    setState(() => revalidarFila(f, estado.recetas, widget.filas.map((x) => x.receta)));
  }

  @override
  Widget build(BuildContext context) {
    final estado = EstadoScope.of(context);
    final visibles = widget.filas.where((f) => filtro == null || f.estado == filtro).toList();
    final aImportar = widget.filas.where((f) => f.seImporta).length;
    final errores = _cuenta(EstadoFila.error);

    Widget chip(String label, EstadoFila? e) => ChoiceChip(
          label: Text(label),
          selected: filtro == e,
          onSelected: (_) => setState(() => filtro = e),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Comprueba la importación')),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: const BoxDecoration(color: Paleta.superficie, border: Border(top: BorderSide(color: Paleta.borde))),
          child: Centrado(
            ancho: 900,
            child: Row(children: [
              Expanded(
                child: Text(
                  errores > 0 ? '$errores con errores no se importarán' : 'Todo listo',
                  style: TextStyle(fontSize: 13, color: errores > 0 ? Paleta.acentoOscuro : Paleta.verde, fontWeight: FontWeight.w600),
                ),
              ),
              FilledButton(
                onPressed: aImportar == 0
                    ? null
                    : () {
                        final n = estado.importarFilas(widget.filas);
                        final mensajero = ScaffoldMessenger.of(context);
                        Navigator.of(context).pop(true);
                        seccionActual.value = Seccion.recetas;
                        mensajero.showSnackBar(SnackBar(content: Text('Se importaron $n recetas.')));
                      },
                child: Text('Importar $aImportar ${aImportar == 1 ? 'receta' : 'recetas'}'),
              ),
            ]),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Centrado(
            ancho: 900,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('${widget.tabla.nombreArchivo} · ${widget.filas.length} filas', style: const TextStyle(color: Paleta.tenue)),
              const SizedBox(height: 12),
              Row(children: [
                for (final x in [
                  (_cuenta(EstadoFila.lista), 'listas', Paleta.verdeClaro, Paleta.verde),
                  (_cuenta(EstadoFila.duplicada), 'duplicadas', Paleta.ambarClaro, Paleta.ambar),
                  (errores, 'con errores', Paleta.acentoClaro, Paleta.acentoOscuro),
                ]) ...[
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(color: x.$3, borderRadius: BorderRadius.circular(12)),
                      child: Column(children: [
                        Text('${x.$1}', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: x.$4)),
                        Text(x.$2, style: TextStyle(fontSize: 12, color: x.$4)),
                      ]),
                    ),
                  ),
                ],
              ]),
              const SizedBox(height: 14),
              Wrap(spacing: 8, runSpacing: 8, children: [
                chip('Todas (${widget.filas.length})', null),
                chip('Con errores ($errores)', EstadoFila.error),
                chip('Duplicadas (${_cuenta(EstadoFila.duplicada)})', EstadoFila.duplicada),
                chip('Listas (${_cuenta(EstadoFila.lista)})', EstadoFila.lista),
              ]),
              const SizedBox(height: 14),
              if (visibles.isEmpty) const Aviso(texto: 'No hay filas en este filtro.'),
              for (final f in visibles) Padding(padding: const EdgeInsets.only(bottom: 10), child: _tarjeta(f)),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _tarjeta(FilaImportada f) {
    final r = f.receta;
    final (etiqueta, fondo, color) = switch (f.estado) {
      EstadoFila.lista => ('Lista', Paleta.verdeClaro, Paleta.verde),
      EstadoFila.duplicada => ('Duplicada', Paleta.ambarClaro, Paleta.ambar),
      EstadoFila.error => ('Error', Paleta.acentoClaro, Paleta.acentoOscuro),
    };
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: f.estado == EstadoFila.error ? const Color(0xFFE79BB6) : Paleta.borde),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: f.estado != EstadoFila.lista,
        shape: const Border(),
        title: Text(r.nombre.isEmpty ? '(sin nombre)' : r.nombre, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
          'Fila ${f.numero} · ${r.ingredientes.length} ingredientes · ${formatearMinutos(r.tiempoTotalMin)} · ${r.porciones} porciones',
          style: const TextStyle(fontSize: 12.5, color: Paleta.tenue),
        ),
        trailing: Etiqueta(etiqueta, fondo: fondo, color: color),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final p in f.problemas)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Aviso(tipo: p.bloquea ? 'error' : 'ambar', icono: p.bloquea ? Icons.error_outline : Icons.warning_amber, texto: p.mensaje),
            ),
          if (f.duplicadaDeId != null) ...[
            const Padding(
              padding: EdgeInsets.only(top: 4, bottom: 2),
              child: Text('Ya existe en tu catálogo. ¿Qué hacemos?', style: TextStyle(fontSize: 13, color: Paleta.ambar)),
            ),
            for (final a in AccionDuplicada.values)
              RadioListTile<AccionDuplicada>(
                dense: true,
                contentPadding: EdgeInsets.zero,
                activeColor: Paleta.acento,
                value: a,
                groupValue: f.accion,
                title: Text(a.etiqueta),
                onChanged: (v) => setState(() => f.accion = v!),
              ),
          ],
          if (r.ingredientes.isNotEmpty)
            Text(
              r.ingredientes.map((i) => i.textoOriginal ?? i.nombre).join(' · '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, color: Paleta.tenue),
            ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(onPressed: () => _editar(f), icon: const Icon(Icons.edit_outlined), label: const Text('Editar')),
          ),
        ],
      ),
    );
  }
}
