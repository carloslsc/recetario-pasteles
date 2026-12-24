import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../logic/alergenos.dart';
import '../logic/marca.dart';
import '../core/texto.dart' show capitalizar;
import '../models/ajustes.dart';
import '../state/estado_app.dart';
import '../ui/comunes.dart';
import '../ui/tema.dart';

Color colorDeHex(String hex) => Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));

/// Ajustes de la marca (P-MAR): logo, nombre, fuente y color, con vista previa.
class AjustesScreen extends StatefulWidget {
  const AjustesScreen({super.key});

  @override
  State<AjustesScreen> createState() => _AjustesScreenState();
}

class _AjustesScreenState extends State<AjustesScreen> {
  static const _colores = [
    '#9C1249', '#C2185B', '#B3261E', '#B45309', '#7A4F00', '#5B3423', //
    '#2F6B48', '#0F766E', '#1D4ED8', '#5B21B6', '#2A1E1A', '#000000',
  ];

  Ajustes? _a;
  late final TextEditingController _color = TextEditingController(text: _a!.color);
  final _alergeno = TextEditingController();
  String? _errorAlergeno;
  bool _subiendo = false, _cambios = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _a ??= EstadoScope.of(context).ajustes.copia();
  }

  @override
  void dispose() {
    _color.dispose();
    _alergeno.dispose();
    super.dispose();
  }

  void _cambiar(VoidCallback f) => setState(() {
        f();
        _cambios = true;
      });

  Future<void> _elegirLogo() async {
    final nube = EstadoScope.of(context).nube!;
    try {
      final foto = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 800, imageQuality: 90);
      if (foto == null || !mounted) return;
      setState(() => _subiendo = true);
      final ruta = await nube.subirFoto(await foto.readAsBytes());
      if (mounted) _cambiar(() => _a!.logo = ruta);
    } on FormatException {
      if (mounted) mostrarMensaje(context, 'Usa un logo en PNG, JPG o WebP.');
    } catch (_) {
      if (mounted) mostrarMensaje(context, 'No se pudo subir el logo. Revisa tu conexión y que pese menos de 5 MB.');
    } finally {
      if (mounted) setState(() => _subiendo = false);
    }
  }

  void _agregarAlergeno() {
    final error = validarAlergeno(_alergeno.text, _a!.alergenos);
    if (error != null) return setState(() => _errorAlergeno = error);
    _cambiar(() {
      _a!.alergenos.add(capitalizar(_alergeno.text.trim()));
      _alergeno.clear();
      _errorAlergeno = null;
    });
  }

  Future<void> _quitarAlergeno(String a) async {
    final usan = EstadoScope.of(context).recetas.where((r) => r.alergenos.contains(a)).length;
    if (usan > 0 &&
        !await confirmar(context, 'Quitar "$a"',
            '$usan ${usan == 1 ? 'receta lo usa y lo conservará' : 'recetas lo usan y lo conservarán'}. Solo dejará de ofrecerse en las demás.',
            si: 'Quitar')) return;
    if (mounted) _cambiar(() => _a!.alergenos.remove(a));
  }

  void _guardar() {
    _a!.empresa = _a!.empresa.trim();
    EstadoScope.of(context).guardarAjustes(_a!.copia());
    setState(() => _cambios = false);
    mostrarMensaje(context, 'Ajustes guardados.');
  }

  @override
  Widget build(BuildContext context) {
    final nube = EstadoScope.of(context).nube;
    final movil = Pantalla.esMovil(context);
    final a = _a!;
    final colorValido = normalizarColor(_color.text) != null;

    final formulario = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Logo', style: titulo(18)),
      const SizedBox(height: 8),
      Wrap(spacing: 10, runSpacing: 8, children: [
        OutlinedButton.icon(
          onPressed: nube == null || _subiendo ? null : _elegirLogo,
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: Text(_subiendo ? 'Subiendo…' : (a.logo == null ? 'Agregar logo' : 'Cambiar logo')),
        ),
        if (a.logo != null) TextButton(onPressed: () => _cambiar(() => a.logo = null), child: const Text('Quitar')),
      ]),
      const SizedBox(height: 6),
      const Text('Se ve mejor en PNG con fondo transparente.', style: TextStyle(fontSize: 13, color: Paleta.tenue)),
      const SizedBox(height: 22),
      TextFormField(
        initialValue: a.empresa,
        maxLength: 60,
        onChanged: (v) => _cambiar(() => a.empresa = v),
        decoration: const InputDecoration(labelText: 'Nombre de la empresa'),
      ),
      const SizedBox(height: 14),
      Text('Fuente del nombre', style: titulo(18)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final f in FuenteMarca.values)
          ChoiceChip(
            label: Text(f.etiqueta, style: GoogleFonts.getFont(f.familia, fontSize: 17, color: Paleta.tinta)),
            selected: a.fuente == f,
            onSelected: (_) => _cambiar(() => a.fuente = f),
          ),
      ]),
      const SizedBox(height: 22),
      Text('Color del nombre', style: titulo(18)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final c in _colores)
          Semantics(
            button: true,
            selected: a.color == c,
            label: 'Color $c',
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => _cambiar(() {
                a.color = c;
                _color.text = c;
              }),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colorDeHex(c),
                  shape: BoxShape.circle,
                  border: Border.all(color: Paleta.superficie, width: 3),
                  boxShadow: [BoxShadow(color: a.color == c ? Paleta.tinta : Paleta.borde, spreadRadius: a.color == c ? 2 : 1)],
                ),
                child: a.color == c ? const Icon(Icons.check, color: Colors.white, size: 20) : null,
              ),
            ),
          ),
      ]),
      const SizedBox(height: 12),
      TextField(
        controller: _color,
        onChanged: (v) => _cambiar(() => a.color = normalizarColor(v) ?? a.color),
        decoration: InputDecoration(
          labelText: 'Otro color',
          hintText: '#9C1249',
          errorText: colorValido ? null : 'Escribe un color como #9C1249.',
        ),
      ),
      if (!seLeeEnTarjeta(a.color)) ...[
        const SizedBox(height: 10),
        const Aviso(texto: 'Este color es muy claro: tus clientes leerán el nombre con dificultad.', tipo: 'ambar', icono: Icons.visibility_off_outlined),
      ],
      const SizedBox(height: 22),
      Text('Catálogo de alérgenos', style: titulo(18)),
      const SizedBox(height: 4),
      const Text('Son las opciones que aparecen al crear una receta.', style: TextStyle(fontSize: 13, color: Paleta.tenue)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final al in a.alergenos)
          InputChip(label: Text(al), deleteButtonTooltipMessage: 'Quitar $al', onDeleted: () => _quitarAlergeno(al)),
      ]),
      const SizedBox(height: 10),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: TextField(
            controller: _alergeno,
            onSubmitted: (_) => _agregarAlergeno(),
            decoration: InputDecoration(labelText: 'Nuevo alérgeno', hintText: 'Ej. Ajonjolí', errorText: _errorAlergeno),
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(onPressed: _agregarAlergeno, icon: const Icon(Icons.add), label: const Text('Agregar')),
      ]),
      const SizedBox(height: 22),
      FilledButton(
        onPressed: _cambios && !_subiendo && colorValido ? _guardar : null,
        child: Text(_cambios ? 'Guardar' : 'Guardado'),
      ),
    ]);

    final vista = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Así lo verán tus clientes', style: titulo(18)),
      const SizedBox(height: 8),
      Card(
        clipBehavior: Clip.antiAlias,
        color: colorDeHex(fondoTarjetaCliente),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              if (a.logo != null && nube != null)
                Image.network(nube.urlFoto(a.logo!),
                    height: 80, fit: BoxFit.contain, semanticLabel: 'Logo', errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined)),
              if (a.logo != null) const SizedBox(height: 8),
              Text(
                a.empresa.trim().isEmpty ? 'Nombre de tu empresa' : a.empresa,
                textAlign: TextAlign.center,
                style: GoogleFonts.getFont(a.fuente.familia, fontSize: 28, height: 1.25, color: colorDeHex(a.color), fontWeight: _peso(a.fuente)),
              ),
            ]),
          ),
          Container(height: 150, color: const Color(0xFFE4D8CA), child: const Icon(Icons.cake_outlined, size: 56, color: Paleta.tenue)),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Nombre del pastel', style: titulo(22)),
              const SizedBox(height: 6),
              const Text('La descripción, el precio y los alérgenos.', style: TextStyle(color: Paleta.tenue)),
            ]),
          ),
        ]),
      ),
    ]);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(movil ? 20 : 32, 24, movil ? 20 : 32, 40),
      child: Centrado(
        ancho: 980,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Ajustes', style: titulo(movil ? 26 : 32)),
          const Text('Tu marca, que aparece en los enlaces que compartes, y tu catálogo de alérgenos.', style: TextStyle(color: Paleta.tenue)),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, c) => c.maxWidth >= 720
                ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(flex: 3, child: formulario),
                    const SizedBox(width: 32),
                    Expanded(flex: 2, child: vista),
                  ])
                : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [vista, const SizedBox(height: 24), formulario]),
          ),
        ]),
      ),
    );
  }

  /// Las fuentes decorativas solo tienen un grosor.
  static FontWeight _peso(FuenteMarca f) => switch (f) {
        FuenteMarca.pacifico || FuenteMarca.vibes || FuenteMarca.lobster => FontWeight.w400,
        _ => FontWeight.w700,
      };
}
