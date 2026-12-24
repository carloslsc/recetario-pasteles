import '../models/receta.dart';

/// Lo que falta para poder compartir la receta (RN-CLI-01). No impide guardarla.
List<String> faltaParaCliente(Receta r) => [
      if (r.descripcionCliente.trim().isEmpty) 'la descripción para el cliente',
      if (r.precio == null) 'el precio',
    ];

/// La clave va después de «#»: el navegador no la envía al servidor de la página (RN-CLI-03).
String enlaceCliente(Uri app, String token) => app.replace(query: '', fragment: '').resolve('cliente.html').replace(fragment: token).toString();
