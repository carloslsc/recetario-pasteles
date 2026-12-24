/// Utilidades de texto: normalización para búsquedas y para unir ingredientes.
library;

const _acentos = {
  'á': 'a', 'à': 'a', 'ä': 'a', 'â': 'a', 'é': 'e', 'è': 'e', 'ë': 'e', 'ê': 'e',
  'í': 'i', 'ì': 'i', 'ï': 'i', 'î': 'i', 'ó': 'o', 'ò': 'o', 'ö': 'o', 'ô': 'o',
  'ú': 'u', 'ù': 'u', 'ü': 'u', 'û': 'u', 'ñ': 'n',
};

/// Minúsculas, sin acentos, sin espacios repetidos.
String normalizar(String texto) {
  final b = StringBuffer();
  for (final c in texto.toLowerCase().trim().split('')) {
    b.write(_acentos[c] ?? c);
  }
  return b.toString().replaceAll(RegExp(r'\s+'), ' ');
}

/// Sinónimos de ingredientes → nombre canónico normalizado.
/// Las claves van en singular, como las deja `_singular`.
/// Regla RN-ING-02: dos ingredientes con el mismo nombre canónico se suman en compras.
const sinonimos = <String, String>{
  'maicena': 'fecula de maiz',
  'harina': 'harina de trigo',
  'harina de trigo todo uso': 'harina de trigo',
  'azucar blanca': 'azucar',
  'azucar refinada': 'azucar',
  'huevo': 'huevos',
  'huevo entero': 'huevos',
  'mantequilla sin sal': 'mantequilla',
  'cocoa': 'cacao en polvo',
  'cacao': 'cacao en polvo',
  'leche condensada azucarada': 'leche condensada',
  'polvo para hornear': 'polvo de hornear',
  'royal': 'polvo de hornear',
  'azucar gla': 'azucar glass',
  'azucar glase': 'azucar glass',
};

/// «limones» → «limon», «nueces» → «nuez», «fresas» → «fresa». Solo para comparar, no para mostrar.
String _singular(String p) {
  if (p.length <= 3 || !p.endsWith('s') || p.endsWith('ss')) return p;
  if (RegExp(r'[aeiou]ces$').hasMatch(p)) return '${p.substring(0, p.length - 3)}z';
  if (RegExp(r'[aeiou][lnr]es$').hasMatch(p)) return p.substring(0, p.length - 2);
  return p.substring(0, p.length - 1);
}

/// Clave para agrupar ingredientes (sin acentos, en singular y con sinónimos).
String claveIngrediente(String nombre) {
  final n = normalizar(nombre).split(' ').map(_singular).join(' ');
  return sinonimos[n] ?? n;
}

/// Pone en mayúscula la primera letra.
String capitalizar(String t) => t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);

/// "$1,234" con separador de miles.
String formatearDinero(double v) {
  final n = v.round().toString();
  final b = StringBuffer();
  for (var i = 0; i < n.length; i++) {
    if (i > 0 && (n.length - i) % 3 == 0) b.write(',');
    b.write(n[i]);
  }
  return '\$$b';
}

/// 350 → "$350", 350.5 → "$350.50".
String formatearPrecio(double v) {
  final centavos = (v * 100).round();
  final entero = formatearDinero((centavos ~/ 100).toDouble());
  return centavos % 100 == 0 ? entero : '$entero.${(centavos % 100).toString().padLeft(2, '0')}';
}

/// 80 → "1 h 20 min", 45 → "45 min".
String formatearMinutos(int? min) {
  if (min == null || min <= 0) return '—';
  final h = min ~/ 60, m = min % 60;
  if (h == 0) return '$m min';
  return m == 0 ? '$h h' : '$h h $m min';
}

/// Interpreta "80", "80 min", "1:20", "1 h 20", "1h20m", "2 h" → minutos.
int? leerMinutos(String texto) {
  final t = normalizar(texto).replaceAll(' ', '');
  if (t.isEmpty) return null;
  final hm = RegExp(r'^(\d+):(\d{1,2})$').firstMatch(t);
  if (hm != null) return int.parse(hm[1]!) * 60 + int.parse(hm[2]!);
  final hy = RegExp(r'^(?:(\d+)(?:h|hr|hrs|horas?))?(?:(\d+)(?:m|min|mins|minutos?)?)?$').firstMatch(t);
  if (hy != null && (hy[1] != null || hy[2] != null)) {
    return (int.tryParse(hy[1] ?? '0') ?? 0) * 60 + (int.tryParse(hy[2] ?? '0') ?? 0);
  }
  return null;
}
