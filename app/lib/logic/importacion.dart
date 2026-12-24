import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:excel/excel.dart';

import '../core/texto.dart';
import '../models/receta.dart';
import 'alergenos.dart';
import 'ingredientes_texto.dart';
import 'validacion.dart';

/// Campos de receta a los que se puede asignar una columna de la hoja.
enum CampoImportacion {
  ignorar('No importar'),
  nombre('Nombre'),
  categoria('Categoría'),
  ingredientes('Ingredientes'),
  pasos('Pasos'),
  porciones('Porciones'),
  tiempoTotal('Tiempo total'),
  horneado('Horneado'),
  temperatura('Temperatura'),
  dificultad('Dificultad'),
  molde('Molde'),
  costo('Costo aprox.'),
  alergenos('Alérgenos'),
  notas('Notas');

  const CampoImportacion(this.etiqueta);
  final String etiqueta;
}

class TablaImportada {
  TablaImportada(this.nombreArchivo, this.hoja, this.encabezados, this.filas);
  final String nombreArchivo;
  final String hoja;
  final List<String> encabezados;
  final List<List<String>> filas;
}

enum EstadoFila { lista, duplicada, error }

enum AccionDuplicada {
  actualizar('Actualizar la receta existente'),
  nueva('Guardar como nueva'),
  omitir('No importar');

  const AccionDuplicada(this.etiqueta);
  final String etiqueta;
}

class FilaImportada {
  FilaImportada({required this.numero, required this.receta});
  final int numero; // número de fila en la hoja (1 = encabezados)
  Receta receta;
  List<Problema> problemas = [];
  String? duplicadaDeId;
  AccionDuplicada accion = AccionDuplicada.actualizar;

  EstadoFila get estado {
    if (!puedeGuardarse(problemas)) return EstadoFila.error;
    if (duplicadaDeId != null) return EstadoFila.duplicada;
    return EstadoFila.lista;
  }

  bool get seImporta =>
      estado == EstadoFila.lista || (estado == EstadoFila.duplicada && accion != AccionDuplicada.omitir);
}

/// Lee CSV o XLSX (RN-IMP-01). La primera fila no vacía son los encabezados.
TablaImportada leerArchivo(String nombre, Uint8List bytes) {
  final ext = nombre.split('.').last.toLowerCase();
  if (ext == 'csv' || ext == 'txt') {
    var texto = utf8.decode(bytes, allowMalformed: true);
    if (texto.startsWith('\uFEFF')) texto = texto.substring(1);
    final sep = _detectarSeparador(texto);
    final filas = CsvToListConverter(fieldDelimiter: sep, eol: '\n', shouldParseNumbers: false)
        .convert(texto.replaceAll('\r\n', '\n'))
        .map((f) => f.map((c) => c.toString().trim()).toList())
        .where((f) => f.any((c) => c.isNotEmpty))
        .toList();
    if (filas.isEmpty) throw const FormatException('El archivo está vacío.');
    return TablaImportada(nombre, 'CSV', filas.first, filas.skip(1).toList());
  }
  if (ext == 'xlsx') {
    final excel = Excel.decodeBytes(bytes);
    for (final hoja in excel.tables.keys) {
      final t = excel.tables[hoja]!;
      final filas = t.rows
          .map((f) => f.map((c) => c?.value?.toString().trim() ?? '').toList())
          .where((f) => f.any((c) => c.isNotEmpty))
          .toList();
      if (filas.isNotEmpty) return TablaImportada(nombre, hoja, filas.first, filas.skip(1).toList());
    }
    throw const FormatException('El libro no tiene datos.');
  }
  throw FormatException('Formato no soportado: .$ext. Usa .xlsx o .csv.');
}

String _detectarSeparador(String texto) {
  final primera = texto.split('\n').first;
  final conteos = {',': ',', ';': ';', '\t': '\t'}.map((k, v) => MapEntry(k, primera.split(v).length));
  return conteos.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
}

/// Adivina el campo de cada columna por el nombre del encabezado (RN-IMP-02).
CampoImportacion adivinarCampo(String encabezado) {
  final e = normalizar(encabezado);
  bool tiene(List<String> ps) => ps.any(e.contains);
  if (tiene(['ingred'])) return CampoImportacion.ingredientes;
  if (tiene(['paso', 'preparacion', 'procedimiento', 'instruc', 'modo'])) return CampoImportacion.pasos;
  if (tiene(['horne', 'coccion'])) return CampoImportacion.horneado;
  if (tiene(['tiempo', 'duracion'])) return CampoImportacion.tiempoTotal;
  if (tiene(['porcion', 'rinde', 'rendimiento', 'raciones'])) return CampoImportacion.porciones;
  if (tiene(['temp', 'horno', '°'])) return CampoImportacion.temperatura;
  if (tiene(['categ', 'tipo'])) return CampoImportacion.categoria;
  if (tiene(['dificul', 'nivel'])) return CampoImportacion.dificultad;
  if (tiene(['molde', 'tamano'])) return CampoImportacion.molde;
  if (tiene(['costo', 'precio', '\$'])) return CampoImportacion.costo;
  if (tiene(['alerg'])) return CampoImportacion.alergenos;
  if (tiene(['nota', 'obs', 'coment'])) return CampoImportacion.notas;
  if (tiene(['nombre', 'receta', 'pastel', 'titulo', 'postre'])) return CampoImportacion.nombre;
  return CampoImportacion.ignorar;
}

/// Convierte las filas en recetas usando el mapeo y las valida (proceso P-IMP).
List<FilaImportada> convertirFilas(
  TablaImportada tabla,
  List<CampoImportacion> mapeo,
  List<Receta> existentes, {
  List<String> alergenos = alergenosIniciales,
}) {
  final res = <FilaImportada>[];
  for (var i = 0; i < tabla.filas.length; i++) {
    final fila = tabla.filas[i];
    String valor(CampoImportacion c) {
      final idx = mapeo.indexOf(c);
      return idx >= 0 && idx < fila.length ? fila[idx].trim() : '';
    }

    final r = Receta(id: 'imp-${DateTime.now().microsecondsSinceEpoch}-$i', nombre: valor(CampoImportacion.nombre));
    r.origen = OrigenReceta.hoja;
    final cat = valor(CampoImportacion.categoria);
    if (cat.isNotEmpty) {
      r.categoria = categorias.firstWhere((c) => normalizar(c) == normalizar(cat), orElse: () => capitalizar(cat));
    }
    r.ingredientes = parsearListaIngredientes(valor(CampoImportacion.ingredientes));
    r.pasos = parsearPasos(valor(CampoImportacion.pasos));
    final porc = int.tryParse(RegExp(r'\d+').firstMatch(valor(CampoImportacion.porciones))?.group(0) ?? '');
    if (porc != null) r.porciones = porc;
    final tt = valor(CampoImportacion.tiempoTotal);
    if (tt.isNotEmpty) {
      r.tiempoTotalMin = leerMinutos(tt);
      if (r.tiempoTotalMin == null) r.camposPorRevisar = {...r.camposPorRevisar, 'tiempoTotalMin'};
    }
    final hn = valor(CampoImportacion.horneado);
    if (hn.isNotEmpty) r.horneadoMin = leerMinutos(hn);
    final temp = RegExp(r'\d+').firstMatch(valor(CampoImportacion.temperatura))?.group(0);
    if (temp != null) r.temperaturaC = int.parse(temp);
    final dif = normalizar(valor(CampoImportacion.dificultad));
    if (dif.isNotEmpty) {
      r.dificultad = dif.startsWith('fac')
          ? Dificultad.facil
          : dif.startsWith('dif')
              ? Dificultad.dificil
              : Dificultad.media;
    }
    r.molde = valor(CampoImportacion.molde);
    final costo = valor(CampoImportacion.costo).replaceAll(RegExp(r'[^\d.,]'), '').replaceAll(',', '');
    if (costo.isNotEmpty) r.costoAprox = double.tryParse(costo);
    final al = valor(CampoImportacion.alergenos);
    if (al.isNotEmpty) {
      final nombres = al.split(RegExp(r'[,;/]')).where((e) => e.trim().isNotEmpty);
      r.alergenos = {for (final e in nombres) nombreDeCatalogo(e, alergenos)}.toList();
    }
    r.notas = valor(CampoImportacion.notas);

    final f = FilaImportada(numero: i + 2, receta: r);
    revalidarFila(f, existentes, res.map((x) => x.receta));
    res.add(f);
  }
  return res;
}

/// Vuelve a validar una fila (después de que el usuario la edita).
void revalidarFila(FilaImportada f, List<Receta> existentes, Iterable<Receta> otrasDelArchivo) {
  f.problemas = validarReceta(f.receta).where((p) => p.mensaje != 'No hay pasos de preparación.').toList();
  final dup = existentes.where((e) => normalizar(e.nombre) == normalizar(f.receta.nombre) && f.receta.nombre.trim().isNotEmpty);
  f.duplicadaDeId = dup.isEmpty ? null : dup.first.id;
  final repetidaEnArchivo = otrasDelArchivo.any((o) => o.id != f.receta.id && normalizar(o.nombre) == normalizar(f.receta.nombre));
  if (repetidaEnArchivo) {
    f.problemas.add(Problema('nombre', 'Este nombre se repite en el archivo.', bloquea: false));
  }
}
