import 'dart:math';

/// Fondo de la tarjeta que ve el cliente; el mismo de `web/cliente.html` (RN-CLI-07).
const fondoTarjetaCliente = '#EFE6DB';

/// Contraste entre dos colores `#RRGGBB` (1 a 21), según WCAG.
double contraste(String a, String b) {
  final x = _luz(a), y = _luz(b);
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}

double _luz(String hex) {
  final n = int.parse(hex.substring(1), radix: 16);
  double canal(int v) {
    final c = v / 255;
    return c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * canal(n >> 16) + 0.7152 * canal((n >> 8) & 255) + 0.0722 * canal(n & 255);
}

/// Para letras grandes, como el nombre de la empresa, se recomienda al menos 3 (RN-MAR-03).
bool seLeeEnTarjeta(String hex) => contraste(hex, fondoTarjetaCliente) >= 3;
