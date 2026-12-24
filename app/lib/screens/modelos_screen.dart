import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/modelo3d.dart';
import '../state/estado_app.dart';
import '../services/url_local.dart';
import '../ui/comunes.dart';
import '../ui/tema.dart';
import 'visor3d_screen.dart';

/// Un GLB empieza con las letras «glTF».
bool esGlb(List<int> b) => b.length > 12 && String.fromCharCodes(b.take(4)) == 'glTF';

/// Modelos 3D: subir un archivo propio (P-3D-A) o grabar un video (P-3D-B).
class ModelosScreen extends StatelessWidget {
  const ModelosScreen({super.key});

  Future<void> _subir(BuildContext context) async {
    final estado = EstadoScope.of(context);
    final res = await FilePicker.platform.pickFiles(type: FileType.any, withData: true);
    final f = res?.files.single;
    if (f == null || !context.mounted) return;
    final formato = Formato3D.desdeExtension(f.name);
    if (formato == null) {
      mostrarMensaje(context, 'Formato no aceptado. Usa GLB, glTF, USDZ, OBJ, STL o FBX.');
      return;
    }
    if (f.size > tamanoMaximo3D) {
      mostrarMensaje(context, 'El archivo pesa más de 50 MB.');
      return;
    }
    if (formato == Formato3D.gltf) {
      mostrarMensaje(context, 'Aviso: un .gltf suele depender de otros archivos (.bin, texturas). Si no se ve, súbelo como .glb.');
    }
    final bytes = f.bytes;
    if (bytes == null) return;
    if (formato == Formato3D.glb && !esGlb(bytes)) {
      mostrarMensaje(context, 'Este archivo no es un GLB válido.');
      return;
    }
    final recetaId = await _elegirReceta(context, null);
    if (!context.mounted) return;

    final nube = estado.nube;
    String? archivo;
    if (nube != null) {
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const AlertDialog(
          content: Row(children: [CircularProgressIndicator(), SizedBox(width: 20), Expanded(child: Text('Subiendo el modelo…'))]),
        ),
      );
      final navegador = Navigator.of(context, rootNavigator: true);
      try {
        archivo = await nube.subirModelo(bytes, formato);
      } catch (_) {
        if (context.mounted) mostrarMensaje(context, 'No se pudo subir el modelo. Revisa tu conexión.');
        return;
      } finally {
        navegador.pop();
      }
    }
    final url = !formato.visibleDirecto
        ? null
        : archivo != null
            ? nube!.urlModelo(archivo)
            : crearUrlLocal(bytes, 'model/gltf-binary');
    estado.agregarModelo(Modelo3D(
      id: 'm-${DateTime.now().millisecondsSinceEpoch}',
      nombre: f.name.replaceAll(RegExp(r'\.[^.]+$'), ''),
      origen: OrigenModelo.subido,
      formato: formato,
      // RN-3D-03: GLB/glTF se muestran directo; los demás esperan a poder convertirse.
      estado: url != null ? EstadoModelo.listo : EstadoModelo.pendiente,
      url: url,
      archivo: archivo,
      recetaId: recetaId,
      tamanoBytes: f.size,
      temporal: nube == null,
    ));
    if (context.mounted) {
      mostrarMensaje(context, url != null ? 'Modelo guardado.' : 'Archivo guardado. Para verlo en 3D, expórtalo como GLB: aún no convertimos este formato.');
    }
  }

  Future<void> _grabar(BuildContext context) async {
    final estado = EstadoScope.of(context);
    try {
      final v = await ImagePicker().pickVideo(source: ImageSource.camera, maxDuration: const Duration(seconds: 120));
      if (v == null || !context.mounted) return;
      final recetaId = await _elegirReceta(context, null);
      if (!context.mounted) return;
      estado.agregarModelo(Modelo3D(
        id: 'm-${DateTime.now().millisecondsSinceEpoch}',
        nombre: 'Video ${DateTime.now().day}/${DateTime.now().month}',
        origen: OrigenModelo.video,
        formato: Formato3D.glb,
        estado: EstadoModelo.pendiente,
        recetaId: recetaId,
        temporal: true,
      ));
      mostrarMensaje(context, 'Video recibido. El modelo se generará cuando esté conectada la API 3D.');
    } catch (e) {
      if (context.mounted) mostrarMensaje(context, 'No se pudo abrir la cámara: $e');
    }
  }

  static Future<String?> _elegirReceta(BuildContext context, String? actual) async {
    final estado = EstadoScope.of(context);
    String? elegido = actual;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: const Text('¿De qué receta es?'),
          content: SizedBox(
            width: 380,
            child: DropdownButtonFormField<String?>(
              value: elegido,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Receta'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Sin receta por ahora')),
                for (final r in estado.recetas) DropdownMenuItem(value: r.id, child: Text(r.nombre, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => set(() => elegido = v),
            ),
          ),
          actions: [FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Listo'))],
        ),
      ),
    );
    return ok == true ? elegido : actual;
  }

  @override
  Widget build(BuildContext context) {
    final estado = EstadoScope.of(context);
    final movil = Pantalla.esMovil(context);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(movil ? 20 : 32, 24, movil ? 20 : 32, 40),
      child: Centrado(
        ancho: 980,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Modelos 3D', style: titulo(movil ? 26 : 32)),
          const Text('Sube el modelo de un pastel y vincúlalo a su receta. Tus clientes lo verán en el enlace.', style: TextStyle(color: Paleta.tenue)),
          const SizedBox(height: 16),
          LayoutBuilder(builder: (context, c) {
            final dos = c.maxWidth >= 560;
            final tarjetas = [
              _Opcion(
                icono: Icons.upload_file,
                titulo: 'Subir archivo 3D',
                texto: 'GLB o glTF se ven al instante. USDZ, OBJ, STL y FBX se guardan, pero todavía no se pueden ver. Máx. 50 MB.',
                boton: 'Elegir archivo',
                onTap: () => _subir(context),
              ),
              _Opcion(
                icono: Icons.videocam_outlined,
                titulo: 'Grabar video',
                texto: 'Crear el modelo a partir de un video todavía no está disponible.',
                boton: estado.nube == null ? 'Grabar' : 'Próximamente',
                onTap: estado.nube == null ? () => _grabar(context) : null,
              ),
            ];
            return dos
                ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: tarjetas[0]),
                    const SizedBox(width: 12),
                    Expanded(child: tarjetas[1]),
                  ])
                : Column(children: [tarjetas[0], const SizedBox(height: 12), tarjetas[1]]);
          }),
          const SizedBox(height: 20),
          Text('Mis modelos (${estado.modelos.length})', style: titulo(18)),
          const SizedBox(height: 10),
          if (estado.modelos.isEmpty) const Aviso(texto: 'Todavía no tienes modelos.'),
          for (final m in estado.modelos)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: m.visible ? Paleta.verdeClaro : Paleta.ambarClaro,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.view_in_ar, color: m.visible ? Paleta.verde : Paleta.ambar),
                  ),
                  title: Text(m.nombre, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    [
                      m.formato.etiqueta,
                      m.origen.etiqueta,
                      m.estado.etiqueta,
                      if (m.tamanoBytes != null) '${(m.tamanoBytes! / 1024 / 1024).toStringAsFixed(1)} MB',
                      estado.receta(m.recetaId ?? '')?.nombre ?? 'sin receta',
                    ].join(' · '),
                    style: const TextStyle(fontSize: 12.5, color: Paleta.tenue),
                  ),
                  onTap: m.visible
                      ? () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => Visor3DScreen(modeloId: m.id)))
                      : null,
                  trailing: PopupMenuButton<String>(
                    tooltip: 'Opciones del modelo',
                    onSelected: (v) async {
                      if (v == 'vincular') {
                        final r = await _elegirReceta(context, m.recetaId);
                        estado.vincularModelo(m.id, r);
                      } else if (v == 'eliminar' &&
                          await confirmar(context, 'Eliminar modelo', '¿Eliminar "${m.nombre}"?')) {
                        estado.eliminarModelo(m.id);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'vincular', child: Text('Vincular a receta')),
                      PopupMenuItem(value: 'eliminar', child: Text('Eliminar')),
                    ],
                  ),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

class _Opcion extends StatelessWidget {
  const _Opcion({required this.icono, required this.titulo, required this.texto, required this.boton, required this.onTap});
  final IconData icono;
  final String titulo, texto, boton;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icono, color: Paleta.acento, size: 30),
            const SizedBox(height: 8),
            Text(titulo, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 4),
            Text(texto, style: const TextStyle(fontSize: 13, color: Paleta.tenue, height: 1.4)),
            const SizedBox(height: 12),
            FilledButton(onPressed: onTap, child: Text(boton)),
          ]),
        ),
      );
}
