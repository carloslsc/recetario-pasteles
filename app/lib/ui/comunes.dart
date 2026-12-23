import 'package:flutter/material.dart';

import '../models/receta.dart';
import 'tema.dart';

/// Ilustración de pastel dibujada (no usa imágenes). Los colores dependen de la receta.
class IlustracionPastel extends StatelessWidget {
  const IlustracionPastel({super.key, required this.receta, this.tam = 56});
  final Receta receta;
  final double tam;

  static const _paletas = [
    [Color(0xFFF6E6DD), Color(0xFF5B3423), Color(0xFF8B5A3C)],
    [Color(0xFFFBE3E8), Color(0xFFA3203A), Color(0xFFF7EDE6)],
    [Color(0xFFF3E9F7), Color(0xFFE9D3B0), Color(0xFFB83A6B)],
    [Color(0xFFFFF1D6), Color(0xFFC9772B), Color(0xFFF8EFE2)],
    [Color(0xFFF3E1E6), Color(0xFF3E2418), Color(0xFFF7EDE6)],
    [Color(0xFFFBF5D0), Color(0xFFE8C547), Color(0xFFFFFBEA)],
  ];

  static List<Color> coloresDe(Receta r) => _paletas[r.nombre.codeUnits.fold(0, (a, b) => a + b) % _paletas.length];

  @override
  Widget build(BuildContext context) {
    final c = coloresDe(receta);
    return Container(
      color: c[0],
      alignment: Alignment.center,
      child: CustomPaint(size: Size(tam, tam), painter: _PintorPastel(c[1], c[2])),
    );
  }
}

class _PintorPastel extends CustomPainter {
  _PintorPastel(this.abajo, this.arriba);
  final Color abajo, arriba;

  @override
  void paint(Canvas canvas, Size s) {
    final k = s.width / 56;
    RRect rr(double x, double y, double w, double h) =>
        RRect.fromRectAndRadius(Rect.fromLTWH(x * k, y * k, w * k, h * k), Radius.circular(3 * k));
    canvas.drawRRect(rr(10, 30, 36, 14), Paint()..color = abajo);
    canvas.drawRRect(rr(12, 19, 32, 13), Paint()..color = arriba);
    final ola = Path()..moveTo(13 * k, 24 * k);
    for (var x = 13.0; x < 43; x += 8) {
      ola.quadraticBezierTo((x + 2) * k, 28 * k, (x + 4) * k, 26 * k);
      ola.quadraticBezierTo((x + 6) * k, 23 * k, (x + 8) * k, 24 * k);
    }
    canvas.drawPath(
        ola,
        Paint()
          ..color = Colors.white.withOpacity(.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2 * k
          ..strokeCap = StrokeCap.round);
    canvas.drawCircle(Offset(28 * k, 14 * k), 4 * k, Paint()..color = Paleta.acento);
    canvas.drawLine(
        Offset(5 * k, 46 * k),
        Offset(51 * k, 46 * k),
        Paint()
          ..color = Paleta.tinta
          ..strokeWidth = 2 * k
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(_PintorPastel old) => old.abajo != abajo || old.arriba != arriba;
}

/// Etiqueta pequeña de color (origen, estado, alérgeno…).
class Etiqueta extends StatelessWidget {
  const Etiqueta(this.texto, {super.key, this.fondo = Paleta.crema, this.color = const Color(0xFF5A4840)});
  final String texto;
  final Color fondo, color;

  const Etiqueta.verde(this.texto, {super.key})
      : fondo = Paleta.verdeClaro,
        color = Paleta.verde;
  const Etiqueta.ambar(this.texto, {super.key})
      : fondo = Paleta.ambarClaro,
        color = Paleta.ambar;
  const Etiqueta.rosa(this.texto, {super.key})
      : fondo = Paleta.acentoClaro,
        color = Paleta.acentoOscuro;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(6)),
        child: Text(texto, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: color)),
      );
}

/// Dato corto: valor grande + etiqueta.
class Dato extends StatelessWidget {
  const Dato({super.key, required this.etiqueta, required this.valor});
  final String etiqueta, valor;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Paleta.superficie,
          border: Border.all(color: Paleta.borde),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(etiqueta, style: const TextStyle(fontSize: 11.5, color: Paleta.tenue)),
          const SizedBox(height: 2),
          Text(valor, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
        ]),
      );
}

/// Contenedor centrado con ancho máximo para que en web no se estire de más.
class Centrado extends StatelessWidget {
  const Centrado({super.key, required this.child, this.ancho = 1200});
  final Widget child;
  final double ancho;

  @override
  Widget build(BuildContext context) =>
      // heightFactor: ajusta el alto al contenido. Sin él, en una barra inferior ocuparía toda la pantalla y taparía el cuerpo.
      Align(alignment: Alignment.topCenter, heightFactor: 1, child: ConstrainedBox(constraints: BoxConstraints(maxWidth: ancho), child: child));
}

/// Aviso en caja de color.
class Aviso extends StatelessWidget {
  const Aviso({super.key, required this.texto, this.icono = Icons.info_outline, this.tipo = 'info', this.accion});
  final String texto;
  final IconData icono;
  final String tipo; // info | ambar | error | ok
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final (fondo, color) = switch (tipo) {
      'ambar' => (Paleta.ambarClaro, Paleta.ambar),
      'error' => (Paleta.acentoClaro, Paleta.acentoOscuro),
      'ok' => (Paleta.verdeClaro, Paleta.verde),
      _ => (Paleta.crema, const Color(0xFF5A4840)),
    };
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(12)),
      child: Row(children: [
        Icon(icono, color: color, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(texto, style: TextStyle(color: color, fontSize: 13.5, height: 1.35))),
        if (accion != null) accion!,
      ]),
    );
  }
}

/// Selector − n + accesible.
class Contador extends StatelessWidget {
  const Contador({super.key, required this.valor, required this.onCambio, this.min = 0, this.etiqueta = 'cantidad'});
  final int valor, min;
  final ValueChanged<int> onCambio;
  final String etiqueta;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(color: Paleta.fondo, borderRadius: BorderRadius.circular(12), border: Border.all(color: Paleta.borde)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(
            tooltip: 'Menos $etiqueta',
            onPressed: valor > min ? () => onCambio(valor - 1) : null,
            icon: const Icon(Icons.remove),
          ),
          SizedBox(width: 28, child: Text('$valor', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
          IconButton(tooltip: 'Más $etiqueta', onPressed: () => onCambio(valor + 1), icon: const Icon(Icons.add)),
        ]),
      );
}

void mostrarMensaje(BuildContext context, String texto) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(texto)));
}

Future<bool> confirmar(BuildContext context, String titulo, String texto, {String si = 'Eliminar'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(titulo),
      content: Text(texto),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(si)),
      ],
    ),
  );
  return r ?? false;
}
