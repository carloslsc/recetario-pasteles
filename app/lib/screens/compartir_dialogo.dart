import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../logic/cliente.dart';
import '../models/receta.dart';
import '../state/estado_app.dart';
import '../ui/comunes.dart';
import '../ui/tema.dart';
import 'receta_editor_screen.dart';

/// Compartir un pastel con un cliente (P-CLI). Sin descripción o precio, pide completarlos (RN-CLI-01).
Future<void> compartirReceta(BuildContext context, Receta r) async {
  final estado = EstadoScope.of(context);
  final faltan = faltaParaCliente(r);
  if (faltan.isNotEmpty) {
    final si = await confirmar(context, 'Falta información para el cliente', 'Agrega ${faltan.join(' y ')} antes de compartir "${r.nombre}".',
        si: 'Completar');
    if (si && context.mounted) {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => RecetaEditorScreen(receta: r)));
    }
    return;
  }
  if (estado.hayCambiosSinGuardar) {
    mostrarMensaje(context, 'Espera a que se guarden tus cambios e inténtalo otra vez.');
    return;
  }
  final String enlace;
  try {
    enlace = enlaceCliente(Uri.base, await estado.nube!.compartir(r.id));
  } catch (_) {
    if (context.mounted) mostrarMensaje(context, 'No se pudo crear el enlace. Revisa tu conexión.');
    return;
  }
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Compartir con un cliente'),
      content: SizedBox(
        width: 440,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Verá tu marca, el nombre, la foto o el modelo 3D, la descripción, los tamaños con su precio y los alérgenos. '
              'No verá ingredientes, pasos, notas, costos ni la hoja original.'),
          const SizedBox(height: 14),
          SelectableText(enlace, style: const TextStyle(fontSize: 13, color: Paleta.tenue)),
          const SizedBox(height: 14),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: Paleta.verde),
              onPressed: () async {
                final abierto = await launchUrl(
                  enlaceWhatsApp(nombre: r.nombre, empresa: estado.ajustes.empresa, enlace: enlace),
                  mode: LaunchMode.externalApplication,
                );
                if (!abierto && context.mounted) mostrarMensaje(context, 'No se pudo abrir WhatsApp. Copia el enlace y pégalo en el chat.');
              },
              icon: const Icon(Icons.chat_outlined),
              label: const Text('Enviar por WhatsApp'),
            ),
            FilledButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: enlace));
                if (c.mounted) Navigator.pop(c);
                if (context.mounted) mostrarMensaje(context, 'Enlace copiado.');
              },
              icon: const Icon(Icons.copy),
              label: const Text('Copiar enlace'),
            ),
            OutlinedButton(onPressed: () => launchUrl(Uri.parse(enlace)), child: const Text('Ver como cliente')),
          ]),
        ]),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            try {
              await estado.nube!.dejarDeCompartir(r.id);
              if (c.mounted) Navigator.pop(c);
              if (context.mounted) mostrarMensaje(context, 'El enlace ya no funciona.');
            } catch (_) {
              if (context.mounted) mostrarMensaje(context, 'No se pudo desactivar el enlace. Inténtalo otra vez.');
            }
          },
          child: const Text('Dejar de compartir'),
        ),
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cerrar')),
      ],
    ),
  );
}
