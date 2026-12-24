/// Unidades de medida y conversión a unidades base.
///
/// Regla de negocio (ver docs/03-reglas-de-negocio.md, RN-UNI):
/// - Toda cantidad se guarda con su unidad original.
/// - Para sumar o comparar se convierte a la unidad base de su tipo:
///   masa → g, volumen → ml, piezas → pza.
/// - Nunca se suman cantidades de tipos distintos (g con ml).
enum TipoUnidad { masa, volumen, piezas }

enum Unidad {
  g('g', TipoUnidad.masa, 1),
  kg('kg', TipoUnidad.masa, 1000),
  ml('ml', TipoUnidad.volumen, 1),
  l('l', TipoUnidad.volumen, 1000),
  taza('taza', TipoUnidad.volumen, 240),
  cda('cda', TipoUnidad.volumen, 15),
  cdta('cdta', TipoUnidad.volumen, 5),
  pza('pza', TipoUnidad.piezas, 1);

  const Unidad(this.simbolo, this.tipo, this.factorBase);

  final String simbolo;
  final TipoUnidad tipo;

  /// Cuántas unidades base equivale 1 de esta unidad.
  final double factorBase;

  Unidad get base => switch (tipo) {
        TipoUnidad.masa => Unidad.g,
        TipoUnidad.volumen => Unidad.ml,
        TipoUnidad.piezas => Unidad.pza,
      };

  double aBase(double cantidad) => cantidad * factorBase;

  /// Interpreta textos como "g", "gr", "gramos", "Kg", "tz", "cucharada".
  static Unidad? desdeTexto(String texto) {
    final t = texto.trim().toLowerCase().replaceAll('.', '');
    const mapa = <String, Unidad>{
      'g': Unidad.g, 'gr': Unidad.g, 'grs': Unidad.g, 'gramo': Unidad.g, 'gramos': Unidad.g,
      'kg': Unidad.kg, 'kilo': Unidad.kg, 'kilos': Unidad.kg, 'kilogramo': Unidad.kg, 'kilogramos': Unidad.kg,
      'ml': Unidad.ml, 'mililitro': Unidad.ml, 'mililitros': Unidad.ml,
      'l': Unidad.l, 'lt': Unidad.l, 'litro': Unidad.l, 'litros': Unidad.l,
      'taza': Unidad.taza, 'tazas': Unidad.taza, 'tz': Unidad.taza,
      'cda': Unidad.cda, 'cdas': Unidad.cda, 'cucharada': Unidad.cda, 'cucharadas': Unidad.cda,
      'cdta': Unidad.cdta, 'cdtas': Unidad.cdta, 'cucharadita': Unidad.cdta, 'cucharaditas': Unidad.cdta,
      'pza': Unidad.pza, 'pzas': Unidad.pza, 'pieza': Unidad.pza, 'piezas': Unidad.pza,
      'u': Unidad.pza, 'unidad': Unidad.pza, 'unidades': Unidad.pza, 'lata': Unidad.pza, 'latas': Unidad.pza,
    };
    return mapa[t];
  }

  static Unidad porNombre(String nombre) =>
      Unidad.values.firstWhere((u) => u.name == nombre, orElse: () => Unidad.g);
}

/// Formatea una cantidad en unidad base de forma legible: 1250 g → "1.3 kg".
String formatearBase(double cantidad, TipoUnidad tipo) {
  String num(double v) {
    final r = (v * 10).round() / 10;
    return r == r.roundToDouble() ? r.toInt().toString() : r.toString();
  }

  switch (tipo) {
    case TipoUnidad.masa:
      return cantidad >= 1000 ? '${num(cantidad / 1000)} kg' : '${num(cantidad)} g';
    case TipoUnidad.volumen:
      return cantidad >= 1000 ? '${num(cantidad / 1000)} l' : '${num(cantidad)} ml';
    case TipoUnidad.piezas:
      final n = cantidad.ceil();
      return n == 1 ? '1 pza' : '$n pzas';
  }
}

/// Formatea una cantidad con su unidad original: (0.5, taza) → "½ taza".
String formatearCantidad(double cantidad, Unidad unidad) {
  final fracciones = {0.13: '⅛', 0.25: '¼', 0.33: '⅓', 0.5: '½', 0.67: '⅔', 0.75: '¾'};
  final entero = cantidad.floor();
  final resto = double.parse((cantidad - entero).toStringAsFixed(2));
  String texto;
  if (resto == 0) {
    texto = entero.toString();
  } else if (fracciones.containsKey(resto) && unidad.tipo != TipoUnidad.masa) {
    texto = entero == 0 ? fracciones[resto]! : '$entero ${fracciones[resto]}';
  } else {
    texto = (cantidad * 10).round() / 10 == cantidad.roundToDouble()
        ? cantidad.round().toString()
        : ((cantidad * 10).round() / 10).toString();
  }
  return '$texto ${unidad.simbolo}';
}

/// Interpreta "1/2", "½", "1 ½", "0,5", "2" → double. Devuelve null si no es número.
double? leerCantidad(String texto) {
  var t = texto.trim().replaceAll(',', '.');
  if (t.isEmpty) return null;
  const unicode = {'¼': 0.25, '½': 0.5, '¾': 0.75, '⅓': 1 / 3, '⅔': 2 / 3};
  double total = 0;
  for (final e in unicode.entries) {
    if (t.contains(e.key)) {
      total += e.value;
      t = t.replaceAll(e.key, '').trim();
    }
  }
  if (t.isEmpty) return total;
  final partes = t.split(RegExp(r'\s+'));
  for (final p in partes) {
    if (p.contains('/')) {
      final f = p.split('/');
      final a = double.tryParse(f[0]), b = double.tryParse(f.length > 1 ? f[1] : '');
      if (a == null || b == null || b == 0) return null;
      total += a / b;
    } else {
      final v = double.tryParse(p);
      if (v == null) return null;
      total += v;
    }
  }
  return total;
}
