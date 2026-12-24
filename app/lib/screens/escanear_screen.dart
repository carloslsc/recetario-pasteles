import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../logic/lectura_receta.dart' show LecturaVacia;
import '../models/receta.dart';
import '../services/lector_texto.dart' show lectorDisponible, pdfAImagenes, reducirImagen;
import '../services/servicio_escaneo.dart';
import '../state/estado_app.dart';
import '../ui/comunes.dart';
import '../ui/tema.dart';
import 'receta_editor_screen.dart';
import 'tarjeta_receta.dart';

/// Escanear receta (proceso P-ESC).
/// 1. Tomar o elegir 1 a 5 fotos. 2. Procesar. 3. Comprobar y editar. 4. Guardar.
class EscanearScreen extends StatefulWidget {
  const EscanearScreen({super.key});

  @override
  State<EscanearScreen> createState() => _EscanearScreenState();
}

class _EscanearScreenState extends State<EscanearScreen> {
  static const maxPaginas = 5; // RN-ESC-01
  final ServicioEscaneo servicio = ServicioEscaneoOcr();
  final paginas = <Uint8List>[];
  int paginaLeyendo = 0; // 0: preparando el lector.
  bool procesando = false, abriendoPdf = false, guardandoHojas = false;

  Future<void> _agregar(ImageSource fuente) async {
    if (paginas.length >= maxPaginas) {
      mostrarMensaje(context, 'Máximo $maxPaginas páginas por receta.');
      return;
    }
    try {
      final fotos = fuente == ImageSource.camera
          ? [await ImagePicker().pickImage(source: fuente, maxWidth: 2400, imageQuality: 85)]
          : await ImagePicker().pickMultiImage(maxWidth: 2400, imageQuality: 85);
      final nuevas = [for (final f in fotos.whereType<XFile>()) await f.readAsBytes()];
      if (mounted) _sumar(nuevas, nuevas.length);
    } catch (e) {
      if (mounted) mostrarMensaje(context, 'No se pudo abrir la cámara o la galería: $e');
    }
  }

  /// Agrega páginas sin pasar del máximo y avisa si sobraron (RN-ESC-01).
  void _sumar(List<Uint8List> nuevas, int total) {
    final caben = nuevas.take(maxPaginas - paginas.length).toList();
    setState(() => paginas.addAll(caben));
    if (total > caben.length) {
      mostrarMensaje(context, 'Se agregaron ${caben.length} de $total páginas. Máximo $maxPaginas por receta.');
    }
  }

  /// Convierte las páginas del PDF en imágenes, en el dispositivo (RN-ESC-12).
  Future<void> _agregarPdf() async {
    if (paginas.length >= maxPaginas) {
      mostrarMensaje(context, 'Máximo $maxPaginas páginas por receta.');
      return;
    }
    try {
      final r = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['pdf'], withData: true);
      final bytes = r?.files.single.bytes;
      if (bytes == null || !mounted) return;
      setState(() => abriendoPdf = true);
      final (nuevas, total) = await pdfAImagenes(bytes, maxPaginas - paginas.length);
      if (mounted) _sumar(nuevas, total);
    } catch (_) {
      if (mounted) mostrarMensaje(context, 'No se pudo abrir el PDF. Puede estar dañado o tener contraseña.');
    } finally {
      if (mounted) setState(() => abriendoPdf = false);
    }
  }

  Future<void> _procesar() async {
    setState(() => procesando = true);
    final Receta receta;
    try {
      receta = await servicio.procesar(
        paginas,
        alergenos: EstadoScope.of(context).ajustes.alergenos,
        avisar: (n) {
          if (mounted) setState(() => paginaLeyendo = n);
        },
      );
    } on LecturaVacia {
      if (mounted) mostrarMensaje(context, 'No se encontró texto legible. Toma la foto más cerca, de frente y con buena luz.');
      return;
    } catch (_) {
      if (mounted) mostrarMensaje(context, 'No se pudo leer la foto. Revisa tu conexión e inténtalo otra vez.');
      return;
    } finally {
      if (mounted) setState(() => procesando = false);
    }
    if (!mounted) return;
    final id = await Navigator.of(context).push<String>(MaterialPageRoute(
      builder: (_) => RecetaEditorScreen(
        receta: receta,
        modo: ModoEditor.revisarEscaneo,
        imagenOriginal: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final p in paginas) Padding(padding: const EdgeInsets.only(bottom: 8), child: Image.memory(p)),
          ]),
        ),
      ),
    ));
    if (id != null && mounted) {
      await _guardarHojas(id);
      if (!mounted) return;
      setState(paginas.clear);
      abrirReceta(context, id);
    }
  }

  /// Guarda las páginas reducidas junto a la receta (RN-ESC-06). La receta ya está guardada: si falla, solo se avisa.
  Future<void> _guardarHojas(String id) async {
    final estado = EstadoScope.of(context);
    final nube = estado.nube;
    if (nube == null) return;
    setState(() => guardandoHojas = true);
    final rutas = <String>[];
    try {
      for (final p in paginas) {
        rutas.add(await nube.subirHoja(await reducirImagen(p)));
      }
    } catch (_) {
      if (mounted) mostrarMensaje(context, 'La receta se guardó, pero no todas las fotos de la hoja (${rutas.length} de ${paginas.length}).');
    }
    final r = estado.receta(id);
    if (r != null && rutas.isNotEmpty) estado.guardarReceta(r.copia()..hojas = rutas);
    if (mounted) setState(() => guardandoHojas = false);
  }

  @override
  Widget build(BuildContext context) {
    final movil = Pantalla.esMovil(context);
    final procesando = this.procesando || guardandoHojas;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(movil ? 20 : 32, 24, movil ? 20 : 32, 40),
      child: Centrado(
        ancho: 820,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Escanear receta', style: titulo(movil ? 26 : 32)),
          const SizedBox(height: 6),
          const Text('Toma una foto de tu receta en papel, o elige imágenes o un PDF. Después podrás revisar y corregir lo que se leyó.',
              style: TextStyle(color: Paleta.tenue, height: 1.4)),
          const SizedBox(height: 16),
          const Aviso(
            tipo: 'ambar',
            icono: Icons.fact_check_outlined,
            texto: lectorDisponible
                ? 'La foto se lee en tu dispositivo. Al guardar la receta, la hoja se guarda en tu cuenta y solo tú la ves. El texto impreso se lee mejor que los '
                    'apuntes a mano: compara siempre las cantidades con tu hoja. La primera vez se descargan unos 22 MB: conviene usar WiFi.'
                : 'La lectura de fotos solo está disponible en la versión web.',
          ),
          const SizedBox(height: 16),
          Container(
            height: paginas.isEmpty ? 260 : null,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1B1412),
              borderRadius: BorderRadius.circular(20),
            ),
            child: paginas.isEmpty
                ? const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.document_scanner_outlined, color: Colors.white, size: 48),
                    SizedBox(height: 12),
                    Text('Sin páginas todavía', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 16)),
                    SizedBox(height: 6),
                    Text('Coloca la hoja de frente, con buena luz y sin sombras.',
                        textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFE8DCD5), fontSize: 13)),
                  ])
                : Wrap(spacing: 12, runSpacing: 12, children: [
                    for (var i = 0; i < paginas.length; i++)
                      Stack(children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.memory(paginas[i], width: 140, height: 180, fit: BoxFit.cover, semanticLabel: 'Página ${i + 1}'),
                        ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: IconButton.filled(
                            style: IconButton.styleFrom(backgroundColor: Colors.black54),
                            tooltip: 'Quitar página ${i + 1}',
                            onPressed: () => setState(() => paginas.removeAt(i)),
                            icon: const Icon(Icons.close, size: 18),
                          ),
                        ),
                        Positioned(left: 8, bottom: 8, child: Etiqueta('Pág. ${i + 1}')),
                      ]),
                  ]),
          ),
          const SizedBox(height: 16),
          Wrap(spacing: 10, runSpacing: 10, children: [
            FilledButton.icon(
              onPressed: procesando ? null : () => _agregar(ImageSource.camera),
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(paginas.isEmpty ? 'Tomar foto' : 'Agregar otra página'),
            ),
            OutlinedButton.icon(
              onPressed: procesando ? null : () => _agregar(ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Elegir de la galería'),
            ),
            if (lectorDisponible)
              OutlinedButton.icon(
                onPressed: procesando || abriendoPdf ? null : _agregarPdf,
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: Text(abriendoPdf ? 'Abriendo PDF…' : 'Subir PDF'),
              ),
          ]),
          const SizedBox(height: 20),
          if (paginas.isNotEmpty)
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: Paleta.tinta, minimumSize: const Size.fromHeight(52)),
              onPressed: procesando || abriendoPdf || !lectorDisponible ? null : _procesar,
              icon: procesando
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.auto_awesome_outlined),
              label: Text(guardandoHojas
                  ? 'Guardando la hoja…'
                  : procesando ? (paginaLeyendo == 0 ? 'Preparando el lector…' : 'Leyendo página $paginaLeyendo de ${paginas.length}…') : 'Leer receta (${paginas.length} ${paginas.length == 1 ? 'página' : 'páginas'})'),
            ),
          const SizedBox(height: 24),
          Text('Consejos para que salga mejor', style: titulo(17)),
          const SizedBox(height: 8),
          for (final t in const [
            'Una receta por escaneo; si ocupa varias hojas, agrégalas en orden.',
            'Luz pareja, sin flash directo sobre papel brillante.',
            'Que se vean los 4 bordes de la hoja.',
            'Revisa siempre los campos marcados en amarillo antes de guardar.',
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.check_circle_outline, size: 18, color: Paleta.verde),
                const SizedBox(width: 8),
                Expanded(child: Text(t, style: const TextStyle(fontSize: 14, height: 1.35))),
              ]),
            ),
        ]),
      ),
    );
  }
}
