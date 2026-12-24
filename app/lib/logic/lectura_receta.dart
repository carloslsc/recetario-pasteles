/// Convierte el texto leído de las fotos (OCR) en una receta por revisar (RN-ESC-05, 08, 09).
library;

import 'dart:convert';
import 'dart:math';

import '../core/texto.dart';
import '../core/unidades.dart';
import '../models/receta.dart';
import 'alergenos.dart';
import 'ingredientes_texto.dart';

class PalabraLeida {
  PalabraLeida(this.texto, this.confianza);
  final String texto;

  /// 0–100, según el lector.
  final int confianza;
}

typedef LineaLeida = List<PalabraLeida>;

class LecturaVacia implements Exception {}

List<List<LineaLeida>> paginasDesdeJson(String json) => [
      for (final pagina in jsonDecode(json) as List)
        [
          for (final linea in pagina as List)
            [for (final p in linea as List) PalabraLeida(p['t'] as String, (p['c'] as num).round())]
        ]
    ];

/// Palabras frecuentes, con su ortografía correcta. Sirven para reparar errores de lectura (RN-ESC-09).
const _palabras = 'aceite agua ajonjolí almendra almendras amaretto amarillo amarillos arándano arándanos avena azúcar '
    'batida bicarbonato blanca blanco blueberry cacahuate cacao cajeta canela caramelo cernida chispas chocolate clara '
    'claras clavo cocoa coco colorante condensada crema cremor cucharada cucharadas cucharadita cucharaditas durazno '
    'esencia evaporada extracto fécula frambuesa frambuesas fresa fresas fresca fría frutos galleta galletas gelatina '
    'glass glucosa gramos grenetina harina hornear huevo huevos integral jarabe jengibre jugo lata latas leche levadura '
    'licor limón limones líquida litro litros maicena maíz mango mantequilla manzana margarina mascabado media merengue '
    'mermelada miel mililitros moka morena naranja natural nuez nueces panqué para pasas philadelphia pieza piezas piña '
    'pistache pizca plátano plátanos polvo queso ralladura refinada relleno ricota rojos royal salada semiamargo sodio '
    'suave taza tazas tártaro trigo vainilla verde vinagre yema yemas yogur yogurt zanahoria zanahorias zarzamora '
    'ingredientes glaseado decorar decoración técnica preparación procedimiento elaboración cubierta betún horno';

final _vocabulario = {for (final p in _palabras.split(' ')) normalizar(p): p};
const _cortas = {'a', 'al', 'con', 'de', 'del', 'el', 'en', 'la', 'las', 'los', 'o', 'para', 'pan', 'ron', 'sal', 'sin', 'té', 'y'};

/// Lecturas equivocadas típicas de palabras cortas.
const _confusiones = {'hito': 'hilo', 'edas': 'cdas', 'eda': 'cda', 'edta': 'cdta', 'edtas': 'cdtas', 'amarla': 'amarillo', 'amarlla': 'amarillo'};
const _conW = {'bowl', 'brownie', 'brownies', 'kiwi', 'kiwis', 'whisky', 'waffle', 'waffles', 'sandwich', 'wafer'};

int _distancia(String a, String b) {
  var previa = List.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final fila = [i];
    for (var j = 1; j <= b.length; j++) {
      fila.add([previa[j] + 1, fila[j - 1] + 1, previa[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1)].reduce(min));
    }
    previa = fila;
  }
  return previa.last;
}

/// Palabra del vocabulario más parecida, o null. Si solo cambia el final («mezcla»/«mezclar») no se toca.
String? _parecida(String normalizada, {int minimo = 5, bool mismoFinal = true, int? holgura}) {
  if (normalizada.length < minimo) return null;
  final maximo = holgura ?? (normalizada.length >= 9 ? 2 : 1);
  String? mejor;
  var menor = maximo + 1;
  for (final e in _vocabulario.entries) {
    if ((e.key.length - normalizada.length).abs() > maximo) continue;
    if (e.key.startsWith(normalizada) || normalizada.startsWith(e.key)) continue;
    if (mismoFinal && e.key[e.key.length - 1] != normalizada[normalizada.length - 1]) continue;
    final d = _distancia(normalizada, e.key);
    if (d < menor) {
      menor = d;
      mejor = e.value;
    }
  }
  return mejor;
}

class _Corregida {
  _Corregida(this.texto, this.segura);
  final String texto;

  /// false si hubo que adivinar o la palabra no se conoce.
  final bool segura;
}

/// Corrige una palabra conservando la puntuación que la rodea. Siempre devuelve minúsculas.
_Corregida _corregir(String palabra) {
  final m = RegExp(r'^([^a-záéíóúüñ0-9]*)(.*?)([^a-záéíóúüñ0-9]*)$').firstMatch(palabra.toLowerCase())!;
  final centro = m[2]!;
  _Corregida con(String t, bool segura) => _Corregida('${m[1]}$t${m[3]}', segura);
  if (centro.isEmpty || RegExp(r'\d').hasMatch(centro)) return con(centro, true);
  final n = normalizar(centro);
  if (_vocabulario.containsKey(n)) return con(_vocabulario[n]!, true);
  if (_cortas.contains(centro) || Unidad.desdeTexto(centro) != null) return con(centro, true);
  if (_confusiones.containsKey(n)) return con(_confusiones[n]!, true);
  // El lector confunde la «n» con «w» en letras de estilo manuscrito.
  if (n.contains('w') && !_conW.contains(n)) {
    final sinW = centro.replaceAll('w', 'n'), k = normalizar(sinW);
    if (_cortas.contains(k)) return con(sinW, true);
    return con(_vocabulario[k] ?? _parecida(k) ?? sinW, _vocabulario.containsKey(k));
  }
  return con(_parecida(n) ?? centro, false);
}

String _texto(LineaLeida l) => l.map((p) => p.texto).join(' ').trim();

double _confianza(LineaLeida l) => l.isEmpty ? 0 : l.fold<int>(0, (s, p) => s + p.confianza) / l.length;

String _limpiarBordes(String t) =>
    t.replaceAll(RegExp(r'^[^\wáéíóúüñÁÉÍÓÚÜÑ¼½¾⅓⅔]+|[\s,;:.\-–—_|"“”]+$'), '').trim();

/// Quita manchas y rayones leídos como texto: «> .) con el globo», «envolvente. .aJa)».
LineaLeida _sinManchas(LineaLeida l) {
  final letras = RegExp(r'[a-zA-Z0-9]');
  final punto = l.lastIndexWhere((p) => RegExp(r'[a-záéíóúñ]\.$').hasMatch(p.texto));
  final corte = punto >= 0 && l.skip(punto + 1).every((p) => p.confianza < 60 || !letras.hasMatch(p.texto));
  final limpia = (corte ? l.sublist(0, punto + 1) : l)
      .skipWhile((p) => p.confianza < 20 && !letras.hasMatch(p.texto))
      .toList();
  return limpia.isEmpty ? l : limpia;
}

enum _Seccion { inicio, ingredientes, pasos, notas }

const _titulosSeccion = {
  'ingredientes': _Seccion.ingredientes,
  'tecnica': _Seccion.pasos, 'preparacion': _Seccion.pasos, 'procedimiento': _Seccion.pasos,
  'elaboracion': _Seccion.pasos, 'instrucciones': _Seccion.pasos, 'pasos': _Seccion.pasos,
  'modo de preparacion': _Seccion.pasos, 'modo de hacerlo': _Seccion.pasos,
  'notas': _Seccion.notas, 'nota': _Seccion.notas, 'consejos': _Seccion.notas,
};

/// Títulos dentro de los ingredientes → sección de la receta (RN-REC-13). Vacío: la masa o base.
const _partes = {
  'glaseado': 'Glaseado', 'decorar': 'Decoración', 'decoracion': 'Decoración', 'relleno': 'Relleno', 'cubierta': 'Cubierta',
  'betun': 'Betún', 'merengue': 'Merengue', 'masa': '', 'base': '', 'pan': '', 'bizcocho': '', 'pastel': '', //
};

T? _buscarTitulo<T>(Map<String, T> titulos, String linea) {
  var t = normalizar(linea).replaceAll(RegExp(r'[^a-z ]'), '').trim();
  // «Para el relleno», «Ingredientes de la cubierta», «Del glaseado».
  t = t.replaceFirst(RegExp(r'^(?:ingredientes )?(?:para|del|de) (?:el |la |los |las )?'), '');
  if (titulos.containsKey(t)) return titulos[t];
  if (t.length < 7) return null;
  for (final e in titulos.entries) {
    if (e.key.length >= 7 && _distancia(t, e.key) <= 2) return e.value;
  }
  return null;
}

final _porciones =
    RegExp(r'(\d{1,3})\s*(?:porciones|personas|rebanadas)|(?:rinde|porciones)\D{0,12}(\d{1,3})', caseSensitive: false);

/// «c/n» (cantidad necesaria) y las formas en que suele leerse: «c/u», «e/w», «cn»…
final _cn = RegExp(r'^(?:[ceo02(]/\d?[nuwm]{1,2}|[ce2][nuw])[.,]?$', caseSensitive: false);

/// Fracciones comunes con el entero pegado: «11/2» es «1 1/2», no once medios.
final _enteroPegado = RegExp(r'^([1-9])(1/[2348]|[23]/[348])$');
final _esUno = RegExp(r'^[Iil|]$');

/// Repara cantidades que el lector junta o confunde, antes de interpretarlas (RN-ESC-16):
/// «I cucharadita» → «1 cucharadita», «1/2taza» → «1/2 taza», «11/2 taza» → «1 1/2 taza», «amar. 11o» → «amarillo».
/// Donde hubo que adivinar, baja la confianza para que el ingrediente quede por revisar.
LineaLeida _repararCantidades(LineaLeida linea) {
  bool esUnidad(String t) => Unidad.desdeTexto(t) != null || t.toLowerCase().startsWith('pizca');
  final salida = <PalabraLeida>[];
  for (final p in linea) {
    // «3/+» por «3/4».
    final dudoso = RegExp(r'^\d/\+').hasMatch(p.texto);
    final texto = (dudoso ? p.texto.replaceFirst('/+', '/4') : p.texto)
        .replaceFirst(RegExp(r'^[•·*\-–](?=[\d¼½¾⅓⅔])'), ''); // Viñeta pegada: «•3 huevos».
    final confianza = dudoso ? min(p.confianza, 55) : p.confianza;
    // Número y palabra pegados: «2cdas», «1limón», «I/2taza». «180c» y «11o» no se tocan.
    final m = RegExp(r'^([\d¼½¾⅓⅔][\d.,/¼½¾⅓⅔]*|[Iil|]/\d)([a-zA-ZáéíóúñÁÉÍÓÚÑ]+\.?)$').firstMatch(texto);
    if (m != null && (esUnidad(m[2]!) || m[2]!.length >= 4)) {
      salida
        ..add(PalabraLeida(m[1]!, confianza))
        ..add(PalabraLeida(m[2]!, confianza));
    } else {
      salida.add(PalabraLeida(texto, confianza));
    }
  }
  for (var i = 0; i < salida.length; i++) {
    final p = salida[i];
    final siguiente = i + 1 < salida.length ? _limpiarBordes(salida[i + 1].texto) : '';
    if (_esUno.hasMatch(p.texto) && (esUnidad(siguiente) || (i == 0 && siguiente.length > 2))) {
      // Al inicio y sin unidad («I limón») podría ser una viñeta: por revisar.
      salida[i] = PalabraLeida('1', esUnidad(siguiente) ? p.confianza : min(p.confianza, 55));
    } else if (RegExp(r'^[Iil|]/\d$').hasMatch(p.texto)) {
      salida[i] = PalabraLeida('1${p.texto.substring(1)}', p.confianza);
    }
    final pegado = _enteroPegado.firstMatch(salida[i].texto);
    if (pegado != null) {
      salida.replaceRange(i, i + 1, [for (final n in [pegado[1]!, pegado[2]!]) PalabraLeida(n, min(p.confianza, 55))]);
      i++;
    }
  }
  return _unirPartidas(salida);
}

/// Palabra partida cuyo final parece número: «amar.» + «11o» → «amarillo». Si no se une, «110» pasaría por cantidad.
LineaLeida _unirPartidas(LineaLeida linea) {
  final salida = <PalabraLeida>[];
  for (var i = 0; i < linea.length; i++) {
    final sigue = i + 1 < linea.length && RegExp(r'^[Iil1|]{1,3}[o0]$').hasMatch(linea[i + 1].texto);
    final entero = RegExp(r'^([a-zA-ZáéíóúñÁÉÍÓÚÑ]{3,})[.,\-]?([Iil1|]{1,3}[o0])$').firstMatch(linea[i].texto);
    final inicio = entero?[1] ?? (sigue ? _limpiarBordes(linea[i].texto) : '');
    if (inicio.length >= 3 && !_vocabulario.containsKey(normalizar(linea[i].texto))) {
      final fin = (entero?[2] ?? linea[i + 1].texto).replaceAll(RegExp(r'[Ii1|]'), 'l').replaceAll('0', 'o');
      final palabra = _parecida(normalizar(inicio) + fin, holgura: 2);
      if (palabra != null) {
        salida.add(PalabraLeida(palabra, 39));
        if (entero == null) i++;
        continue;
      }
    }
    salida.add(linea[i]);
  }
  return salida;
}

/// Arma la receta a partir de las páginas leídas. Lo dudoso queda marcado para revisar.
Receta interpretarReceta(List<List<LineaLeida>> paginas, {required String id, List<String> alergenos = alergenosIniciales}) {
  final lineas = [
    for (final p in paginas)
      for (final l in p)
        if (RegExp(r'[a-zA-ZáéíóúñÁÉÍÓÚÑ]{2}').hasMatch(_texto(l))) _sinManchas(l)
  ];
  if (lineas.isEmpty) throw LecturaVacia();

  final hayTitulos = lineas.any((l) => _buscarTitulo(_titulosSeccion, _texto(l)) != null);
  var seccion = _Seccion.inicio;
  var parte = '';
  var nombre = '';
  var enApunte = false; // Ya empezó un apunte suelto al final de los ingredientes.
  final ingredientes = <IngredienteReceta>[];
  final pasos = <LineaLeida>[];
  final necesarios = <String>[], notas = <String>[], dudosas = <String>[];

  for (final l in lineas) {
    final texto = _texto(l);
    if (_porciones.hasMatch(texto) && l.length <= 6) continue; // Va en su propio campo.
    final titulo = _buscarTitulo(_titulosSeccion, texto);
    if (titulo != null) {
      seccion = titulo;
      parte = '';
      continue;
    }
    if (seccion == _Seccion.inicio && normalizar(texto).startsWith('ingredientes ')) {
      final p = _buscarTitulo(_partes, texto);
      if (p != null) {
        seccion = _Seccion.ingredientes;
        parte = p;
        continue;
      }
    }
    if (seccion == _Seccion.inicio) {
      final ing = _leerIngrediente(l, '', necesarios);
      if (nombre.isEmpty && ing == null) {
        nombre = _frase(l);
        continue;
      }
      // Hojas sin la palabra «Ingredientes»: empiezan en la primera línea con cantidad.
      if (ing != null) {
        seccion = _Seccion.ingredientes;
        ingredientes.add(ing);
      } else {
        notas.add(_frase(l));
      }
      continue;
    }
    if (seccion == _Seccion.ingredientes) {
      final p = _buscarTitulo(_partes, texto);
      if (p != null) {
        parte = p;
        enApunte = false;
        continue;
      }
      if (_confianza(l) < 50 && !l.any((p) => _cn.hasMatch(p.texto))) {
        dudosas.add(texto);
        continue;
      }
      final antes = necesarios.length;
      final ing = _leerIngrediente(l, parte, necesarios);
      if (ing != null || necesarios.length > antes) {
        enApunte = false;
        if (ing != null) ingredientes.add(ing);
      } else {
        // Sin cantidad: ingrediente corto y claro, paso (hoja sin títulos) o apunte.
        if (!enApunte && l.length <= 4 && _confianza(l) >= 70) {
          ingredientes.add(IngredienteReceta(
              nombre: _frase(l), cantidad: 0, unidad: Unidad.g, seccion: parte, textoOriginal: texto, confianza: 0.3));
        } else if (_confianza(l) < 65) {
          dudosas.add(texto);
        } else if (!hayTitulos) {
          seccion = _Seccion.pasos;
          pasos.add(l);
        } else {
          enApunte = true; // Lo que sigue, si no trae cantidad, es del mismo apunte (RN-ESC-17).
          notas.add(_frase(l));
        }
      }
      continue;
    }
    if (_confianza(l) < 60) {
      dudosas.add(texto);
    } else if (seccion == _Seccion.pasos) {
      pasos.add(l);
    } else {
      notas.add(_frase(l));
    }
  }

  final listaPasos = _unirPasos(pasos);
  final todo = listaPasos.join(' ');
  final temperatura = RegExp(r'(\d{3}) °C').firstMatch(todo);
  final minutos = RegExp(r'horne\S*(?:\s+\S+){0,6}?\s+(\d{1,3})(?:\s*(?:-|a)\s*\d+)?\s*min', caseSensitive: false).firstMatch(todo);
  final completo = lineas.map(_texto).join('\n');
  final porciones = _porciones.firstMatch(completo);

  return Receta(
    id: id,
    nombre: nombre,
    porciones: int.tryParse(porciones?[1] ?? porciones?[2] ?? '') ?? 8,
    temperaturaC: int.tryParse(temperatura?[1] ?? ''),
    horneadoMin: int.tryParse(minutos?[1] ?? ''),
    alergenos: sugerirAlergenos([...ingredientes.map((i) => i.nombre), ...necesarios], alergenos),
    origen: OrigenReceta.escaneo,
    ingredientes: ingredientes,
    pasos: listaPasos,
    notas: [
      if (necesarios.isNotEmpty) 'Cantidad necesaria (c/n): ${necesarios.join('; ')}.',
      ...notas,
      if (dudosas.isNotEmpty) 'Texto poco claro, corrígelo o bórralo: ${dudosas.join(' / ')}',
    ].join('\n'),
    camposPorRevisar: {
      'nombre',
      'alergenos',
      if (porciones == null) 'porciones',
      if (temperatura == null) 'temperaturaC',
      if (minutos == null) 'horneadoMin',
      if (pasos.any((l) => l.any((p) => p.confianza < 40))) 'pasos',
      if (necesarios.isNotEmpty || dudosas.isNotEmpty || notas.isNotEmpty) 'notas',
    },
  );
}

String _frase(LineaLeida l) =>
    capitalizar(_limpiarBordes(l.map((p) => _corregir(p.texto).texto).join(' ')));

String _conParte(String nombre, String parte) => parte.isEmpty ? nombre : '$nombre ($parte)';

/// Lee «Harina 300 gramos» o «300 g de harina». Devuelve null si no hay cantidad.
/// Los «c/n» no llevan número: van a [necesarios], que se muestra en las notas (RN-ESC-10).
IngredienteReceta? _leerIngrediente(LineaLeida leida, String parte, List<String> necesarios) {
  final original = _texto(leida);
  final l = _repararCantidades(leida);
  final cn = l.indexWhere((p) => _cn.hasMatch(p.texto), 1);
  // «en» solo cuenta como «c/n» al final de la línea.
  if (cn > 0 && (RegExp(r'[/2]').hasMatch(l[cn].texto) || cn == l.length - 1)) {
    final extra = _limpiarBordes(_texto(l.sublist(cn + 1)));
    necesarios.add('${_conParte(_frase(l.sublist(0, cn)), parte).toLowerCase()}${extra.isEmpty ? '' : ' [$extra]'}');
    return null;
  }

  final esNumero = RegExp(r'^[\d¼½¾⅓⅔][\d.,/¼½¾⅓⅔]*$');
  final i = l.indexWhere((p) => esNumero.hasMatch(p.texto));
  // «300g», «250ml»: número y unidad pegados.
  final pegado = i < 0 ? l.indexWhere((p) => RegExp(r'^\d+[.,]?\d*[a-zA-Z]{1,3}$').hasMatch(p.texto)) : -1;
  if (i < 0 && pegado < 0) return null;

  final corregidas = [for (final p in l) _corregir(p.texto)];
  var seguras = true;
  double? cantidad;
  Unidad? unidad;
  final palabras = <String>[];
  if (i >= 0) {
    var fin = i + 1;
    while (fin < l.length && esNumero.hasMatch(l[fin].texto)) {
      fin++; // «1 1/2»
    }
    cantidad = leerCantidad(_texto(l.sublist(i, fin)));
    if (l.sublist(i, fin).any((p) => p.confianza < 60)) seguras = false;
    if (fin < l.length) {
      final u = _limpiarBordes(corregidas[fin].texto);
      if (u == 'pizca' || u == 'pizcas') {
        cantidad = cantidad == null ? null : cantidad / 8; // RN-UNI-06
        unidad = Unidad.cdta;
        seguras = false;
      } else {
        unidad = Unidad.desdeTexto(u);
      }
      if (unidad != null) {
        if (l[fin].confianza < 50) seguras = false;
        // «4 cucharadita» o «1 tazas»: el número se leyó mal (RN-ESC-11).
        if (cantidad != null && u.length > 3 && (cantidad > 1) != u.endsWith('s')) seguras = false;
        fin++;
      }
    }
    final indices = [for (var j = 0; j < l.length; j++) if (j < i || j >= fin) j];
    // Un renglón largo con un número suele ser un paso o un apunte, no un ingrediente.
    if (indices.length > 7) return null;
    for (final j in indices) {
      final limpia = corregidas[j].texto.replaceAll(RegExp(r'[^\wáéíóúüñ%()]'), '');
      if (limpia.isEmpty) continue;
      if (!corregidas[j].segura || l[j].confianza < 40) seguras = false;
      palabras.add(limpia);
    }
  } else {
    final ing = parsearIngrediente(_texto(l));
    cantidad = ing.cantidad;
    unidad = ing.unidad;
    palabras.add(ing.nombre.toLowerCase());
  }

  // «amar la» → «amarillo»: palabra partida en dos por el lector.
  for (var j = 0; j + 1 < palabras.length; j++) {
    if (_vocabulario.containsKey(normalizar(palabras[j])) || _cortas.contains(palabras[j])) continue;
    final junta = normalizar(palabras[j] + palabras[j + 1]);
    final v = _confusiones[junta] ??
        _vocabulario[junta] ??
        _vocabulario.entries.where((e) => e.key.length >= 7 && junta.length >= 6 && _distancia(junta, e.key) <= 2).firstOrNull?.value;
    if (v != null) {
      palabras.replaceRange(j, j + 2, [v]);
      seguras = false;
    }
  }
  if (cantidad != null && _cantidadRara(cantidad, unidad ?? Unidad.pza)) seguras = false;
  if (palabras.isNotEmpty && (palabras.first == 'de' || palabras.first == 'del')) palabras.removeAt(0);
  var nombre = palabras.join(' ');
  if (nombre == 'al') {
    nombre = 'sal'; // La «S» inicial se pierde con facilidad.
    seguras = false;
  }
  if (nombre.length < 2) return null;
  // Rayones leídos como letras («Y pon 4»): ninguna palabra conocida y lectura poco clara.
  if (_confianza(l) < 65 && nombre != 'sal' && !palabras.any((p) => _vocabulario.containsKey(normalizar(p)))) return null;
  return IngredienteReceta(
    nombre: capitalizar(nombre),
    cantidad: cantidad ?? 0,
    unidad: unidad ?? Unidad.pza,
    seccion: parte,
    textoOriginal: original,
    confianza: cantidad == null || cantidad <= 0 ? 0.3 : (seguras ? 0.9 : 0.6),
  );
}

/// «41 piezas» o «1/33 taza»: posible, pero casi siempre es un número mal leído (RN-ESC-13).
bool _cantidadRara(double c, Unidad u) {
  if (u.tipo == TipoUnidad.masa || u == Unidad.ml || u == Unidad.l) return c > 5000;
  final resto = c - c.floor();
  const comunes = [0.0, 1 / 8, 1 / 4, 1 / 3, 1 / 2, 2 / 3, 3 / 4];
  return c > 20 || !comunes.any((f) => (resto - f).abs() < 0.01);
}

/// Une los renglones de un mismo paso. Un paso termina en punto o en un renglón claramente corto.
List<String> _unirPasos(List<LineaLeida> lineas) {
  if (lineas.isEmpty) return [];
  final anchos = lineas.map((l) => _texto(l).length).toList();
  final maximo = anchos.reduce(max);
  final pasos = <String>[];
  var actual = '';
  void cerrar() {
    final t = _pulirPaso(actual);
    if (t.length > 2) pasos.add(t);
    actual = '';
  }

  for (var i = 0; i < lineas.length; i++) {
    final palabras = lineas[i];
    final texto = palabras
        .map((p) => _corregir(p.texto).texto)
        .join(' ')
        // «I80 °C» → «180 °C» (RN-ESC-16).
        .replaceAllMapped(RegExp(r'(^|\s)[il|](\d0)(?=\s*(?:[°º]|c\b|grados))'), (m) => '${m[1]}1${m[2]}');
    // Un paso nuevo empieza con número («2.») o viñeta («- Batir…»).
    if (RegExp(r'^(?:\d{1,2}\s?[.)-]|[•·*\-–]\s?[a-záéíóúñ])').hasMatch(texto)) cerrar();
    actual = '$actual $texto'.trim();
    if (texto.endsWith('.') || anchos[i] < maximo * 0.6) cerrar();
  }
  cerrar();
  return pasos;
}

String _pulirPaso(String paso) {
  var t = paso.replaceFirst(RegExp(r'^(?:\d{1,2}\s?[.)-]\s*|[•*·\-]\s*)'), '');
  t = t.replaceAllMapped(RegExp(r'\b(\d[\do]{2,3})\s*[°º*:“”"' "'" r'\-]*\s*([ce])?\b(?!\s*(?:g|ml|gr|gramos)\b)'), (m) {
    final c = _temperatura(m[1]!);
    final conGrado = m[2] != null || RegExp(r'[°º*]').hasMatch(m[0]!);
    final previo = t.substring(max(0, m.start - 45), m.start);
    return c != null && (conGrado || previo.contains('horno')) ? '$c °C' : m[0]!;
  });
  // Mayúscula al inicio de cada oración.
  return t.replaceAllMapped(RegExp(r'(^|[.!?]\s+)([a-záéíóúñ])'), (m) => '${m[1]}${m[2]!.toUpperCase()}').trim();
}

/// «180», «18o» o «1800» (el ° leído como 0) → 180, si es una temperatura de horno posible (RN-ESC-07).
int? _temperatura(String leido) {
  final n = leido.replaceAll('o', '0');
  final v = int.parse(n.length == 4 && n.endsWith('0') ? n.substring(0, 3) : n);
  return v >= 100 && v <= 260 ? v : null;
}
