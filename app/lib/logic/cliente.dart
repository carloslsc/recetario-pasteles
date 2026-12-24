import '../models/receta.dart';

/// Lo que falta para poder compartir la receta (RN-CLI-01). No impide guardarla.
List<String> faltaParaCliente(Receta r) => [
      if (r.descripcionCliente.trim().isEmpty) 'la descripción para el cliente',
      if (r.tamanos.isEmpty ? r.precio == null : r.precio == null || r.tamanos.any((t) => t.precio == null))
        r.tamanos.isEmpty ? 'el precio' : 'el precio de cada tamaño',
    ];

/// La clave va después de «#»: el navegador no la envía al servidor de la página (RN-CLI-03).
String enlaceCliente(Uri app, String token) =>
    app.replace(query: '', fragment: '').resolve('cliente.html').replace(fragment: token).toString();

/// Abre WhatsApp con el mensaje listo; el dueño elige a quién enviarlo (RN-CLI-06).
Uri enlaceWhatsApp({required String nombre, required String empresa, required String enlace}) {
  final de = empresa.trim().isEmpty ? '' : ' de ${empresa.trim()}';
  final texto = 'Hola, te comparto este pastel$de: $nombre\n$enlace';
  return Uri.parse('https://wa.me/?text=${Uri.encodeComponent(texto)}');
}
