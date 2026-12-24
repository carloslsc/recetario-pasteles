import 'package:flutter/material.dart';

import '../models/receta.dart';
import '../state/estado_app.dart';
import '../ui/comunes.dart';
import '../ui/tema.dart';
import 'receta_editor_screen.dart';
import 'sesion_screen.dart' show cambiarContrasena;
import 'shell.dart';
import 'tarjeta_receta.dart';

/// Inicio / Catálogo de recetas.
class InicioScreen extends StatefulWidget {
  const InicioScreen({super.key});

  @override
  State<InicioScreen> createState() => _InicioScreenState();
}

class _InicioScreenState extends State<InicioScreen> {
  String? categoria;

  @override
  Widget build(BuildContext context) {
    final estado = EstadoScope.of(context);
    final cats = ['Todas', ...categorias.where((c) => estado.recetas.any((r) => r.categoria == c))];
    final lista = estado.recetas.where((r) => categoria == null || r.categoria == categoria).toList()
      ..sort((a, b) => b.creadaEn.compareTo(a.creadaEn));
    final con3d = estado.recetasConModelo.length;
    final movil = Pantalla.esMovil(context);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RecetaEditorScreen())),
        backgroundColor: Paleta.acento,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Nueva receta'),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(movil ? 20 : 32, 24, movil ? 20 : 32, 100),
        child: Centrado(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Mi recetario', style: TextStyle(color: Paleta.tenue, fontSize: 13)),
                  const SizedBox(height: 2),
                  Text('Mis recetas', style: titulo(movil ? 28 : 34)),
                ]),
              ),
              PopupMenuButton<String>(
                tooltip: 'Más opciones',
                onSelected: (v) async {
                  if (v == 'reset' &&
                      await confirmar(context, 'Restablecer datos', 'Se borrarán tus cambios y se cargarán las recetas de ejemplo.',
                          si: 'Restablecer')) {
                    await estado.restablecerEjemplo();
                  }
                  if (v == 'gastos') seccionActual.value = Seccion.gastos;
                  if (v == 'ajustes') seccionActual.value = Seccion.ajustes;
                  if (v == 'contrasena' && context.mounted) await cambiarContrasena(context, estado.alCambiarContrasena!);
                  // RN-NUB-02: no perder cambios pendientes al salir.
                  if (v == 'salir' &&
                      (!estado.hayCambiosSinGuardar ||
                          (context.mounted &&
                              await confirmar(context, 'Cerrar sesión', 'Hay cambios que aún no se guardan en la nube y se perderán.',
                                  si: 'Salir y perderlos')))) {
                    await estado.alCerrarSesion?.call();
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'gastos', child: Text('Administrador (gastos)')),
                  const PopupMenuItem(value: 'ajustes', child: Text('Ajustes')),
                  if (estado.nube == null) const PopupMenuItem(value: 'reset', child: Text('Restablecer datos de ejemplo')),
                  if (estado.alCambiarContrasena != null)
                    const PopupMenuItem(value: 'contrasena', child: Text('Cambiar contraseña')),
                  if (estado.alCerrarSesion != null) const PopupMenuItem(value: 'salir', child: Text('Cerrar sesión')),
                ],
              ),
            ]),
            const SizedBox(height: 16),
            Material(
              color: Paleta.superficie,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Paleta.borde)),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => seccionActual.value = Seccion.buscar,
                child: const SizedBox(
                  height: 50,
                  child: Row(children: [
                    SizedBox(width: 16),
                    Icon(Icons.search, color: Paleta.tenue),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text('Buscar receta, ingrediente…',
                          overflow: TextOverflow.ellipsis, style: TextStyle(color: Paleta.tenue, fontSize: 15)),
                    ),
                  ]),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _AccionesRapidas(movil: movil),
            const SizedBox(height: 20),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final c in cats)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(c),
                      selected: (c == 'Todas' && categoria == null) || c == categoria,
                      onSelected: (_) => setState(() => categoria = c == 'Todas' ? null : c),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 18),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(child: Text('Recientes', style: titulo(20))),
              Text('${estado.recetas.length} recetas · $con3d en 3D', style: const TextStyle(fontSize: 13, color: Paleta.tenue)),
            ]),
            const SizedBox(height: 12),
            if (lista.isEmpty)
              const Aviso(texto: 'Aún no hay recetas en esta categoría. Escanea, importa o crea una nueva.')
            else
              ListaRecetas(recetas: lista, padding: EdgeInsets.zero),
          ]),
        ),
      ),
    );
  }
}

class _AccionesRapidas extends StatelessWidget {
  const _AccionesRapidas({required this.movil});
  final bool movil;

  @override
  Widget build(BuildContext context) {
    final acciones = [
      (Seccion.escanear, 'Escanear receta', Icons.document_scanner_outlined, Paleta.acentoClaro, Paleta.acento),
      (Seccion.modelos, 'Modelos 3D', Icons.view_in_ar_outlined, Paleta.verdeClaro, Paleta.verde),
      (Seccion.importar, 'Importar hojas', Icons.table_chart_outlined, Paleta.ambarClaro, Paleta.ambar),
      (Seccion.despensa, 'Mi despensa', Icons.kitchen_outlined, Paleta.crema, Paleta.tinta),
    ];
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth < 420 ? 2 : 4;
      final ancho = (c.maxWidth - (cols - 1) * 10) / cols;
      return Wrap(spacing: 10, runSpacing: 10, children: [
        for (final a in acciones)
          SizedBox(
            width: ancho,
            child: Material(
              color: Paleta.superficie,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Paleta.borde)),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => seccionActual.value = a.$1,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  child: Row(children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(color: a.$4, borderRadius: BorderRadius.circular(12)),
                      child: Icon(a.$3, color: a.$5, size: 22),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(a.$2, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5))),
                  ]),
                ),
              ),
            ),
          ),
      ]);
    });
  }
}
