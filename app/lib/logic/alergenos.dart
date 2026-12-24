import '../core/texto.dart';

/// Catálogo inicial; el dueño lo cambia en Ajustes (RN-MAR-04).
const alergenosIniciales = ['Gluten', 'Lácteos', 'Huevo', 'Nueces', 'Cacahuate', 'Soya'];
const maximoAlergenos = 40;

/// Ingredientes que delatan a los alérgenos iniciales. Los que agrega el dueño se buscan por su nombre.
const _pistas = {
  'gluten': 'harina|galleta|trigo|avena',
  'lacteos': 'leche|crema|queso|mantequilla|yogur|cajeta|philadelphia|ricota',
  'huevo': 'huevo|yema|clara|merengue',
  'nueces': 'nuez|nueces|almendra|pistache|avellana',
  'cacahuate': 'cacahuate',
  'soya': 'soya',
};

/// Alérgenos del catálogo que parecen estar en los ingredientes. Es una sugerencia: siempre se confirma (RN-ESC-09).
List<String> sugerirAlergenos(Iterable<String> ingredientes, List<String> catalogo) {
  final t = normalizar(ingredientes.join(' '));
  return [
    for (final a in catalogo)
      if (RegExp('\\b(?:${_pistas[normalizar(a)] ?? _singular(normalizar(a))})').hasMatch(t)) a
  ];
}

/// «fresas» → «fresa», para que también encuentre el singular.
String _singular(String n) => RegExp.escape(n.length > 4 && n.endsWith('s') ? n.substring(0, n.length - 1) : n);

/// Mensaje de error, o null si se puede agregar.
String? validarAlergeno(String nombre, List<String> catalogo) {
  final n = nombre.trim();
  if (n.length < 2) return 'Escribe el nombre del alérgeno.';
  if (n.length > 30) return 'Usa 30 caracteres como máximo.';
  if (catalogo.any((a) => normalizar(a) == normalizar(n))) return 'Ya está en el catálogo.';
  if (catalogo.length >= maximoAlergenos) return 'Máximo $maximoAlergenos alérgenos.';
  return null;
}

/// El nombre como está en el catálogo: «lacteos» → «Lácteos». Así las hojas importadas y los filtros coinciden.
String nombreDeCatalogo(String nombre, List<String> catalogo) => catalogo.firstWhere(
      (a) => normalizar(a) == normalizar(nombre),
      orElse: () => capitalizar(nombre.trim()),
    );

/// El catálogo más los que ya se usan, aunque se hayan quitado del catálogo (RN-MAR-05).
List<String> opcionesAlergenos(List<String> catalogo, Iterable<String> enUso) =>
    [...catalogo, for (final a in {...enUso}) if (!catalogo.contains(a)) a];
