// Crea una URL temporal para mostrar un archivo subido sin backend.
// En web usa un blob: URL; en móvil devuelve null (se mostrará cuando exista la API).
export 'url_local_stub.dart' if (dart.library.html) 'url_local_web.dart';
