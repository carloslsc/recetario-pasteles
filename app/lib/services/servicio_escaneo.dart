import 'dart:typed_data';

import '../core/unidades.dart';
import '../models/receta.dart';

/// Contrato del escaneo de recetas (proceso P-ESC).
///
/// Versión real (pendiente, API principal): POST /escaneos con las imágenes y
/// el texto leído en el dispositivo. La API llama a Claude y devuelve la receta
/// estructurada + la confianza de cada campo.
abstract class ServicioEscaneo {
  Future<Receta> procesar(List<Uint8List> imagenes);
}

/// Simulación para la versión preliminar: espera un momento y devuelve una
/// receta de ejemplo con campos de baja confianza, para probar la pantalla
/// "Comprobar y editar".
class ServicioEscaneoSimulado implements ServicioEscaneo {
  @override
  Future<Receta> procesar(List<Uint8List> imagenes) async {
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    IngredienteReceta i(String n, double c, Unidad u, [double conf = 0.97]) =>
        IngredienteReceta(nombre: n, cantidad: c, unidad: u, confianza: conf, textoOriginal: '$c ${u.simbolo} $n');
    return Receta(
      id: 'esc-${DateTime.now().millisecondsSinceEpoch}',
      nombre: 'Pastel de elote',
      categoria: 'Pasteles',
      porciones: 10,
      tiempoTotalMin: 60,
      horneadoMin: 45,
      temperaturaC: 180,
      dificultad: Dificultad.facil,
      molde: '',
      alergenos: ['Lácteos', 'Huevo'],
      origen: OrigenReceta.escaneo,
      ingredientes: [
        i('Granos de elote', 5, Unidad.taza),
        i('Huevos', 4, Unidad.pza),
        i('Leche condensada', 387, Unidad.g, 0.55),
        i('Mantequilla', 90, Unidad.g),
        i('Polvo de hornear', 1, Unidad.cda),
      ],
      pasos: [
        'Precalienta el horno a 180 °C.',
        'Licúa el elote con los huevos y la leche condensada.',
        'Agrega la mantequilla derretida y el polvo de hornear.',
        'Hornea 45 minutos o hasta que dore.',
      ],
      camposPorRevisar: {'molde'},
    );
  }
}
