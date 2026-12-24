// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
// ignore: avoid_web_libraries_in_flutter
import 'dart:js_util' as js;
import 'dart:typed_data';

const lectorDisponible = true;

Future<String> leerPaginas(List<Uint8List> imagenes) =>
    js.promiseToFuture<String>(js.callMethod(html.window, 'recetarioLeerPaginas', [js.jsify(imagenes)]));
