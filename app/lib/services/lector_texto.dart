// Lee el texto de las fotos en el propio dispositivo (RN-ESC-05).
// En web usa web/ocr/lector.js; en Android e iOS todavía no está disponible.
export 'lector_texto_stub.dart' if (dart.library.html) 'lector_texto_web.dart';
