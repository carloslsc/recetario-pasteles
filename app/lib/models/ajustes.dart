import '../logic/alergenos.dart' show alergenosIniciales;

/// Fuentes para el nombre de la empresa (RN-MAR-02). `name` es lo que se guarda;
/// los archivos para la página del cliente están en `web/fuentes/`.
enum FuenteMarca {
  bricolage('Moderna', 'Bricolage Grotesque'),
  inter('Sencilla', 'Inter'),
  playfair('Elegante', 'Playfair Display'),
  lora('Clásica', 'Lora'),
  dancing('Manuscrita', 'Dancing Script'),
  pacifico('Divertida', 'Pacifico'),
  vibes('Caligrafía', 'Great Vibes'),
  lobster('Retro', 'Lobster');

  const FuenteMarca(this.etiqueta, this.familia);
  final String etiqueta, familia;
}

/// Marca de la empresa (RN-MAR-01) y catálogo de alérgenos (RN-MAR-04).
class Ajustes {
  Ajustes({this.empresa = '', this.fuente = FuenteMarca.bricolage, this.color = '#9C1249', this.logo, List<String>? alergenos})
      : alergenos = alergenos ?? [...alergenosIniciales];

  String empresa;
  FuenteMarca fuente;

  /// `#RRGGBB` en mayúsculas.
  String color;

  /// Ruta del logo en Supabase Storage.
  String? logo;

  List<String> alergenos;

  Ajustes copia() => Ajustes(empresa: empresa, fuente: fuente, color: color, logo: logo, alergenos: [...alergenos]);

  Map<String, dynamic> toJson() => {'empresa': empresa, 'fuente': fuente.name, 'color': color, 'logo': logo, 'alergenos': alergenos};

  factory Ajustes.fromJson(Map<String, dynamic> j) => Ajustes(
        empresa: j['empresa'] as String? ?? '',
        fuente: FuenteMarca.values.firstWhere((f) => f.name == j['fuente'], orElse: () => FuenteMarca.bricolage),
        color: normalizarColor(j['color'] as String? ?? '') ?? '#9C1249',
        logo: j['logo'] as String?,
        alergenos: (j['alergenos'] as List?)?.cast<String>().toList(),
      );
}

/// «9c1249» o «#9c1249» → «#9C1249». Null si no es un color válido.
String? normalizarColor(String t) {
  final m = RegExp(r'^#?([0-9a-fA-F]{6})$').firstMatch(t.trim());
  return m == null ? null : '#${m[1]!.toUpperCase()}';
}
