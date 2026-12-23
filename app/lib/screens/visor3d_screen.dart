import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

import '../state/estado_app.dart';
import '../ui/comunes.dart';
import '../ui/tema.dart';

/// Visor de modelo 3D: girar, acercar y ver en realidad aumentada (si el equipo lo permite).
class Visor3DScreen extends StatelessWidget {
  const Visor3DScreen({super.key, required this.modeloId});
  final String modeloId;

  /// En web, los assets de Flutter se sirven bajo "assets/".
  static String rutaVisor(String url) => kIsWeb && url.startsWith('assets/') ? 'assets/$url' : url;

  @override
  Widget build(BuildContext context) {
    final estado = EstadoScope.of(context);
    final m = estado.modelo(modeloId);
    if (m == null || m.url == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Este modelo no está disponible.')));
    }
    final receta = estado.receta(m.recetaId ?? '');
    final ancho = MediaQuery.sizeOf(context).width;
    final lado = ancho >= 900;

    final visor = ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        color: const Color(0xFFF1E7E1),
        child: ModelViewer(
          src: rutaVisor(m.url!),
          alt: 'Modelo 3D de ${receta?.nombre ?? m.nombre}',
          ar: true,
          arModes: const ['webxr', 'scene-viewer', 'quick-look'],
          autoRotate: true,
          cameraControls: true,
          shadowIntensity: 1,
          backgroundColor: const Color(0xFFF1E7E1),
          debugLogging: false,
        ),
      ),
    );

    final info = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(receta?.nombre ?? m.nombre, style: titulo(24)),
      const SizedBox(height: 4),
      Text('${m.origen.etiqueta} · ${m.formato.etiqueta}', style: const TextStyle(color: Paleta.tenue)),
      const SizedBox(height: 14),
      Wrap(spacing: 8, runSpacing: 8, children: [
        SizedBox(width: 140, child: Dato(etiqueta: 'Diámetro', valor: m.diametroCm == null ? '—' : '${m.diametroCm!.round()} cm')),
        SizedBox(width: 140, child: Dato(etiqueta: 'Altura', valor: m.alturaCm == null ? '—' : '${m.alturaCm!.round()} cm')),
        SizedBox(
          width: 140,
          child: Dato(
            etiqueta: 'Tamaño',
            valor: m.tamanoBytes == null ? '—' : '${(m.tamanoBytes! / 1024 / 1024).toStringAsFixed(1)} MB',
          ),
        ),
      ]),
      const SizedBox(height: 14),
      const Aviso(
        texto: 'Arrastra para girar, pellizca o usa la rueda para acercar. '
            'En un celular compatible verás el botón para ponerlo en tu mesa (realidad aumentada).',
        icono: Icons.touch_app_outlined,
      ),
    ]);

    return Scaffold(
      appBar: AppBar(title: Text(lado ? '' : (receta?.nombre ?? m.nombre))),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: lado
            ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(flex: 3, child: visor),
                const SizedBox(width: 28),
                Expanded(flex: 2, child: SingleChildScrollView(child: info)),
              ])
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(child: visor),
                const SizedBox(height: 16),
                info,
              ]),
      ),
    );
  }
}
