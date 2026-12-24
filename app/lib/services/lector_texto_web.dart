// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
// ignore: avoid_web_libraries_in_flutter
import 'dart:js_util' as js;
import 'dart:typed_data';

const lectorDisponible = true;

/// [avisar] recibe la página que se está leyendo; 0, mientras se prepara el lector.
Future<String> leerPaginas(List<Uint8List> imagenes, void Function(int pagina) avisar) => js.promiseToFuture<String>(js.callMethod(
    html.window, 'recetarioLeerPaginas', [js.jsify(imagenes), js.allowInterop((num n) => avisar(n.toInt()))]));

/// Páginas del PDF como imágenes (hasta [maximo]) y cuántas tiene en total.
Future<(List<Uint8List>, int)> pdfAImagenes(Uint8List pdf, int maximo) async {
  final r = await js.promiseToFuture<Object>(js.callMethod(html.window, 'recetarioPdfAImagenes', [pdf, maximo]));
  return ((js.getProperty<Object>(r, 'paginas') as List).cast<Uint8List>().toList(), js.getProperty<num>(r, 'total').toInt());
}

/// Copia ligera (JPEG, máx. 1600 px) y sin datos ocultos para guardar en la nube (RN-ESC-06).
Future<Uint8List> reducirImagen(Uint8List imagen) =>
    js.promiseToFuture<Uint8List>(js.callMethod(html.window, 'recetarioReducir', [imagen]));
