// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
// ignore: avoid_web_libraries_in_flutter
import 'dart:js_util' as js;

/// null: vuelve al icono del recetario. Código en web/pestana.js.
void ponerIconoPestana(String? url) {
  if (js.hasProperty(html.window, 'recetarioIcono')) js.callMethod<Object?>(html.window, 'recetarioIcono', [url]);
}
