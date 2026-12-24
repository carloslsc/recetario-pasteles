import 'package:flutter/material.dart';

import '../models/receta.dart';
import '../state/estado_app.dart';
import '../ui/comunes.dart';

/// Muestra las fotos de la hoja con que se escaneó la receta (RN-ESC-06).
Future<void> verHojaOriginal(BuildContext context, Receta r) async {
  final List<String> urls;
  try {
    urls = await EstadoScope.of(context).nube!.urlsHojas(r.hojas);
  } catch (_) {
    if (context.mounted) mostrarMensaje(context, 'No se pudo abrir la hoja. Revisa tu conexión.');
    return;
  }
  if (!context.mounted) return;
  await Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => Scaffold(
      appBar: AppBar(title: Text('Hoja original${urls.length > 1 ? ' (${urls.length} páginas)' : ''}')),
      body: PageView(children: [
        for (var i = 0; i < urls.length; i++)
          InteractiveViewer(
            maxScale: 5,
            child: Image.network(
              urls[i],
              fit: BoxFit.contain,
              semanticLabel: 'Página ${i + 1}',
              loadingBuilder: (_, hijo, p) => p == null ? hijo : const Center(child: CircularProgressIndicator()),
              errorBuilder: (_, __, ___) => const Center(child: Text('No se pudo cargar esta página.')),
            ),
          ),
      ]),
    ),
  ));
}
