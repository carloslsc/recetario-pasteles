// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'dart:typed_data';

String? crearUrlLocal(Uint8List bytes, String tipoMime) =>
    html.Url.createObjectUrlFromBlob(html.Blob([bytes], tipoMime));
