import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colores del diseño (ver docs/06-diseno-ui.md). Todos pasan contraste 4.5:1
/// sobre el fondo, salvo los usados solo como relleno.
class Paleta {
  static const fondo = Color(0xFFFBF7F4);
  static const superficie = Colors.white;
  static const tinta = Color(0xFF2A1E1A);
  static const tenue = Color(0xFF6B5A52);
  static const borde = Color(0xFFEADFD8);
  static const bordeSuave = Color(0xFFF0E7E1);
  static const acento = Color(0xFFC2185B);
  static const acentoOscuro = Color(0xFF9C1249);
  static const acentoClaro = Color(0xFFFCE4EC);
  static const verde = Color(0xFF2F6B48);
  static const verdeClaro = Color(0xFFE3F1E8);
  static const ambar = Color(0xFF7A4F00);
  static const ambarClaro = Color(0xFFFFF1D6);
  static const ambarBorde = Color(0xFFE8B13A);
  static const crema = Color(0xFFF3ECE7);
}

/// Puntos de quiebre responsivos (RN-UI-01).
class Pantalla {
  static const movil = 600.0; // < 600: teléfono
  static const escritorio = 1100.0; // ≥ 1100: web/escritorio; entre ambos: tablet (iPad mini)

  static bool esMovil(BuildContext c) => MediaQuery.sizeOf(c).width < movil;
  static bool esEscritorio(BuildContext c) => MediaQuery.sizeOf(c).width >= escritorio;
}

TextStyle titulo(double tam, {Color color = Paleta.tinta}) =>
    GoogleFonts.bricolageGrotesque(fontSize: tam, fontWeight: FontWeight.w700, color: color, height: 1.15);

ThemeData construirTema() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Paleta.acento,
      primary: Paleta.acento,
      onPrimary: Colors.white,
      surface: Paleta.superficie,
      background: Paleta.fondo,
    ),
    scaffoldBackgroundColor: Paleta.fondo,
  );
  final texto = GoogleFonts.interTextTheme(base.textTheme).apply(bodyColor: Paleta.tinta, displayColor: Paleta.tinta);
  final redondo = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  return base.copyWith(
    textTheme: texto,
    appBarTheme: AppBarTheme(
      backgroundColor: Paleta.fondo,
      foregroundColor: Paleta.tinta,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: titulo(20),
    ),
    cardTheme: CardTheme(
      color: Paleta.superficie,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Paleta.borde)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Paleta.superficie,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Paleta.borde)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Paleta.borde)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Paleta.acento, width: 2)),
      labelStyle: const TextStyle(color: Paleta.tenue),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Paleta.acento,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 48),
        shape: redondo,
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Paleta.tinta,
        minimumSize: const Size(48, 48),
        side: const BorderSide(color: Paleta.borde),
        shape: redondo,
        backgroundColor: Paleta.superficie,
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: Paleta.acentoOscuro, textStyle: const TextStyle(fontWeight: FontWeight.w600)),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: Paleta.superficie,
      selectedColor: Paleta.acentoClaro,
      side: const BorderSide(color: Paleta.borde),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      labelStyle: const TextStyle(color: Paleta.tinta, fontWeight: FontWeight.w500),
      checkmarkColor: Paleta.acentoOscuro,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Paleta.superficie,
      indicatorColor: Paleta.acentoClaro,
      labelTextStyle: MaterialStateProperty.all(const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
    ),
    navigationRailTheme: const NavigationRailThemeData(
      backgroundColor: Paleta.superficie,
      indicatorColor: Paleta.acentoClaro,
      selectedLabelTextStyle: TextStyle(color: Paleta.acentoOscuro, fontWeight: FontWeight.w600, fontSize: 13),
      unselectedLabelTextStyle: TextStyle(color: Paleta.tenue, fontWeight: FontWeight.w500, fontSize: 13),
    ),
    dividerTheme: const DividerThemeData(color: Paleta.bordeSuave, space: 1),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: Paleta.tinta),
  );
}
