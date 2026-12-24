import 'dart:typed_data';

import '../logic/lectura_receta.dart';
import '../models/receta.dart';
import 'lector_texto.dart';

/// Contrato del escaneo de recetas (proceso P-ESC).
abstract class ServicioEscaneo {
  /// Lanza [LecturaVacia] si las fotos no tienen texto legible.
  Future<Receta> procesar(List<Uint8List> imagenes);
}

/// OCR gratuito en el dispositivo + reglas de `lectura_receta.dart` (RN-ESC-05).
class ServicioEscaneoOcr implements ServicioEscaneo {
  @override
  Future<Receta> procesar(List<Uint8List> imagenes) async => interpretarReceta(
        paginasDesdeJson(await leerPaginas(imagenes)),
        id: 'esc-${DateTime.now().millisecondsSinceEpoch}',
      );
}
