import '../core/texto.dart';
import '../core/unidades.dart';
import '../models/receta.dart';
import 'tamanos.dart';

class Problema {
  Problema(this.campo, this.mensaje, {this.bloquea = true});

  /// Nombre del campo: 'nombre', 'porciones', 'ing:3', 'paso:1'…
  final String campo;
  final String mensaje;

  /// true = no se puede guardar. false = solo aviso.
  final bool bloquea;
}

/// Reglas de validación de una receta (RN-REC-01 a RN-REC-09).
/// Se aplican igual al crear a mano, al confirmar un escaneo y al importar.
List<Problema> validarReceta(Receta r, {Iterable<Receta> existentes = const []}) {
  final p = <Problema>[];
  final nombre = r.nombre.trim();

  if (nombre.length < 2) p.add(Problema('nombre', 'El nombre es obligatorio (mínimo 2 letras).'));
  if (nombre.length > 80) p.add(Problema('nombre', 'El nombre no puede tener más de 80 caracteres.'));
  final duplicada = existentes.any((e) => e.id != r.id && normalizar(e.nombre) == normalizar(nombre));
  if (duplicada) p.add(Problema('nombre', 'Ya existe una receta con este nombre.', bloquea: false));

  if (r.porciones < 1 || r.porciones > 200) p.add(Problema('porciones', 'Las porciones deben estar entre 1 y 200.'));

  if (r.temperaturaC != null && (r.temperaturaC! < 100 || r.temperaturaC! > 260)) {
    p.add(Problema('temperaturaC', 'La temperatura del horno debe estar entre 100 y 260 °C.'));
  }
  if (r.tiempoTotalMin != null && (r.tiempoTotalMin! < 1 || r.tiempoTotalMin! > 4320)) {
    p.add(Problema('tiempoTotalMin', 'El tiempo total debe estar entre 1 minuto y 72 horas.'));
  }
  if (r.horneadoMin != null && r.tiempoTotalMin != null && r.horneadoMin! > r.tiempoTotalMin!) {
    p.add(Problema('horneadoMin', 'El horneado no puede durar más que el tiempo total.'));
  }
  if (r.costoAprox != null && r.costoAprox! < 0) p.add(Problema('costoAprox', 'El costo no puede ser negativo.'));

  if (r.precio != null && r.precio! < 0) p.add(Problema('precio', 'El precio no puede ser negativo.'));
  if (r.descripcionCliente.length > 600) {
    p.add(Problema('descripcionCliente', 'La descripción no puede tener más de 600 caracteres.'));
  }

  if (r.tamanos.isNotEmpty) {
    // RN-TAM-02. Campo 'tam:base' o 'tam:<posición>'.
    if (r.tamanos.length > maxTamanos) p.add(Problema('tamanos', 'Máximo $maxTamanos tamaños adicionales.'));
    final vistos = <String>{};
    for (final (campo, n) in [
      ('tam:base', r.tamanoBase),
      for (var i = 0; i < r.tamanos.length; i++) ('tam:$i', r.tamanos[i].nombre),
    ]) {
      if (n.trim().isEmpty) {
        p.add(Problema(campo, 'Ponle nombre a cada tamaño, por ejemplo «Mediano».'));
      } else if (n.trim().length > 40) {
        p.add(Problema(campo, 'El nombre del tamaño no puede tener más de 40 caracteres.'));
      } else if (!vistos.add(normalizar(n))) {
        p.add(Problema(campo, 'Hay dos tamaños llamados «${n.trim()}».'));
      }
    }
    for (var i = 0; i < r.tamanos.length; i++) {
      final t = r.tamanos[i];
      if (t.porciones < 1 || t.porciones > 200) p.add(Problema('tam:$i', 'Las porciones de «${t.nombre}» deben estar entre 1 y 200.'));
      if (t.factor != null && (t.factor! <= 0 || t.factor! > 50)) {
        p.add(Problema('tam:$i', 'En «${t.nombre}», las cantidades se multiplican por un número entre 0 y 50.'));
      }
      if (t.precio != null && t.precio! < 0) p.add(Problema('tam:$i', 'El precio no puede ser negativo.'));
    }
  }

  if (r.ingredientes.isEmpty) p.add(Problema('ingredientes', 'Agrega al menos un ingrediente.'));
  for (var i = 0; i < r.ingredientes.length; i++) {
    final ing = r.ingredientes[i];
    if (ing.nombre.trim().isEmpty) p.add(Problema('ing:$i', 'Ingrediente ${i + 1}: falta el nombre.'));
    if (ing.cantidad <= 0) {
      p.add(Problema('ing:$i', 'Ingrediente ${i + 1}: la cantidad debe ser mayor a 0.'));
    } else {
      final base = ing.unidad.aBase(ing.cantidad);
      final limite = ing.unidad.tipo == TipoUnidad.piezas ? 100 : 20000;
      if (base > limite) {
        p.add(Problema('ing:$i', 'Ingrediente ${i + 1}: la cantidad parece demasiado grande. Revísala.', bloquea: false));
      }
    }
    if (ing.confianza < umbralConfianza) {
      p.add(Problema('ing:$i', 'Ingrediente ${i + 1}: se leyó con poca claridad. Confírmalo.', bloquea: false));
    }
  }

  if (r.pasos.where((s) => s.trim().isNotEmpty).isEmpty) {
    p.add(Problema('pasos', 'No hay pasos de preparación.', bloquea: false));
  }
  for (final c in r.camposPorRevisar.where((c) => !c.startsWith('ing:'))) {
    p.add(Problema(c, 'Revisa este campo: no se pudo leer con seguridad.', bloquea: false));
  }
  return p;
}

bool puedeGuardarse(List<Problema> problemas) => problemas.every((x) => !x.bloquea);
