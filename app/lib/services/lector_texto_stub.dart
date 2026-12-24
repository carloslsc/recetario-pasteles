import 'dart:typed_data';

const lectorDisponible = false;

Future<(List<Uint8List>, int)> pdfAImagenes(Uint8List pdf, int maximo) =>
    throw UnsupportedError('Los PDF solo se pueden leer en la versión web.');

Future<String> leerPaginas(List<Uint8List> imagenes) =>
    throw UnsupportedError('La lectura de fotos solo está disponible en la versión web.');
