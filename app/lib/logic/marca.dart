import 'dart:math';

/// Contraste del color sobre blanco (1 a 21), según WCAG.
double contrasteSobreBlanco(String hex) {
  final n = int.parse(hex.substring(1), radix: 16);
  double canal(int v) {
    final c = v / 255;
    return c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  final luz = 0.2126 * canal(n >> 16) + 0.7152 * canal((n >> 8) & 255) + 0.0722 * canal(n & 255);
  return 1.05 / (luz + 0.05);
}

/// Para letras grandes se recomienda al menos 3 (RN-MAR-03).
bool seLeeSobreBlanco(String hex) => contrasteSobreBlanco(hex) >= 3;
