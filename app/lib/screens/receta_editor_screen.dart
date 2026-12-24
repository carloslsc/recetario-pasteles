import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/texto.dart' show leerMinutos;
import '../core/unidades.dart';
import '../logic/alergenos.dart';
import '../logic/secciones.dart';
import '../logic/tamanos.dart';
import '../logic/validacion.dart';
import '../models/receta.dart';
import '../state/estado_app.dart';
import '../ui/comunes.dart';
import '../ui/tema.dart';
import 'tarjeta_receta.dart' show PortadaReceta;

enum ModoEditor { nueva, editar, revisarEscaneo, revisarImportacion }

/// Formulario de receta. Es la misma pantalla para:
/// - crear o editar a mano,
/// - "Comprobar y editar" después de escanear (P-ESC paso 4),
/// - editar una fila durante la importación (P-IMP paso 4).
class RecetaEditorScreen extends StatefulWidget {
  const RecetaEditorScreen({super.key, this.receta, this.modo, this.alGuardar, this.imagenOriginal});

  final Receta? receta;
  final ModoEditor? modo;

  /// Si se indica, no guarda en el estado: devuelve la receta a quien llamó
  /// (lo usa la revisión de importación).
  final void Function(Receta)? alGuardar;

  /// Foto escaneada para compararla durante la revisión.
  final Widget? imagenOriginal;

  @override
  State<RecetaEditorScreen> createState() => _RecetaEditorScreenState();
}

class _RecetaEditorScreenState extends State<RecetaEditorScreen> {
  late Receta w;
  late ModoEditor modo;
  List<Problema> problemas = [];
  bool intentoGuardar = false, subiendoFoto = false;

  /// Secciones visibles, también las recién agregadas que aún no tienen ingredientes (RN-REC-13).
  late List<String> secciones;

  @override
  void initState() {
    super.initState();
    modo = widget.modo ?? (widget.receta == null ? ModoEditor.nueva : ModoEditor.editar);
    w = widget.receta?.copia() ?? Receta(id: 'r-${DateTime.now().millisecondsSinceEpoch}', nombre: '', ingredientes: [], pasos: ['']);
    if (w.ingredientes.isEmpty) w.ingredientes.add(IngredienteReceta(nombre: '', cantidad: 0, unidad: Unidad.g));
    if (w.pasos.isEmpty) w.pasos.add('');
    secciones = seccionesDe(w.ingredientes);
    _ordenar(filasPorSeccion(w.ingredientes, secciones));
  }

  /// Los ingredientes se guardan en el orden en que se ven, agrupados por sección.
  void _ordenar(List<Object> filas) => w.ingredientes = filas.whereType<IngredienteReceta>().toList();

  /// Mueve un ingrediente; [a] se cuenta ya sin él (RN-REC-14).
  void _mover(int de, int a) => setState(() => _ordenar(moverFila(filasPorSeccion(w.ingredientes, secciones), de, a)));

  void _agregarIngrediente(String seccion) => setState(() {
        w.ingredientes.add(IngredienteReceta(nombre: '', cantidad: 0, unidad: Unidad.g, seccion: seccion));
        _ordenar(filasPorSeccion(w.ingredientes, secciones));
      });

  /// Sus ingredientes no se pierden: pasan a la sección principal.
  void _quitarSeccion(String seccion) => setState(() {
        for (final i in w.ingredientes.where((i) => i.seccion == seccion)) {
          i.seccion = '';
        }
        secciones.remove(seccion);
        _ordenar(filasPorSeccion(w.ingredientes, secciones));
      });

  bool _revisar(String campo) => w.camposPorRevisar.contains(campo) || problemas.any((p) => p.campo == campo);

  String get _tituloPantalla => switch (modo) {
        ModoEditor.nueva => 'Nueva receta',
        ModoEditor.editar => 'Editar receta',
        ModoEditor.revisarEscaneo => 'Comprueba la receta',
        ModoEditor.revisarImportacion => 'Editar fila importada',
      };

  void _guardar() {
    final estado = EstadoScope.of(context);
    w.ingredientes.removeWhere((i) => i.nombre.trim().isEmpty && i.cantidad == 0);
    w.pasos = w.pasos.map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
    w.nombre = w.nombre.trim();
    w.tamanoBase = w.tamanoBase.trim();
    for (final t in w.tamanos) {
      t.nombre = t.nombre.trim();
    }
    // Al guardar, el usuario confirma lo revisado (RN-ESC-04).
    w.camposPorRevisar = {};
    for (final i in w.ingredientes) {
      i.confianza = 1;
    }
    setState(() {
      intentoGuardar = true;
      problemas = validarReceta(w, existentes: widget.alGuardar == null ? estado.recetas : const []);
    });
    if (!puedeGuardarse(problemas)) {
      if (w.ingredientes.isEmpty) w.ingredientes.add(IngredienteReceta(nombre: '', cantidad: 0, unidad: Unidad.g));
      if (w.pasos.isEmpty) w.pasos.add('');
      mostrarMensaje(context, 'Corrige los campos marcados antes de guardar.');
      return;
    }
    if (widget.alGuardar != null) {
      widget.alGuardar!(w);
      Navigator.of(context).pop();
      return;
    }
    final mensajero = ScaffoldMessenger.of(context);
    estado.guardarReceta(w);
    Navigator.of(context).pop(w.id);
    mensajero.showSnackBar(SnackBar(content: Text(modo == ModoEditor.editar ? 'Cambios guardados.' : 'Receta "${w.nombre}" guardada.')));
  }

  Future<void> _elegirFoto() async {
    final nube = EstadoScope.of(context).nube!;
    try {
      // Al reducirla también se quitan los datos ocultos de la foto (lugar, fecha).
      final foto = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 85);
      if (foto == null || !mounted) return;
      setState(() => subiendoFoto = true);
      final ruta = await nube.subirFoto(await foto.readAsBytes());
      if (mounted) setState(() => w.imagen = ruta);
    } on FormatException {
      if (mounted) mostrarMensaje(context, 'Usa una foto JPG, PNG o WebP.');
    } catch (_) {
      if (mounted) mostrarMensaje(context, 'No se pudo subir la foto. Revisa tu conexión y que pese menos de 5 MB.');
    } finally {
      if (mounted) setState(() => subiendoFoto = false);
    }
  }

  static String _numero(double? n) => n == null ? '' : (n % 1 == 0 ? '${n.toInt()}' : '${(n * 1000).round() / 1000}');

  static double? _leerPrecio(String v) => double.tryParse(v.replaceAll(RegExp(r'[^0-9.]'), ''));

  void _agregarTamano() =>
      setState(() => w.tamanos.add(TamanoReceta(id: 't${DateTime.now().millisecondsSinceEpoch}', porciones: w.porciones)));

  void _quitarTamano(TamanoReceta t) => setState(() {
        w.tamanos.remove(t);
        for (final i in w.ingredientes) {
          i.porTamano.remove(t.id);
        }
      });

  /// Tamaños del pastel (RN-TAM). La receta capturada es uno de ellos; los demás se calculan a partir de ella.
  Widget _tamanos() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Tamaños', style: titulo(18)),
        const SizedBox(height: 4),
        Text(
          w.tamanos.isEmpty
              ? 'Si vendes este pastel en varios tamaños, agrégalos: cada uno con su precio y sus cantidades.'
              : 'Las cantidades se calculan según las porciones. Puedes cambiar el factor o ajustar cada ingrediente.',
          style: const TextStyle(fontSize: 13, color: Paleta.tenue),
        ),
        const SizedBox(height: 10),
        if (w.tamanos.isNotEmpty) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _texto('Nombre del tamaño de esta receta', 'tam:base', w.tamanoBase, (v) => setState(() => w.tamanoBase = v),
                    hint: 'Ej. Mediano'),
                const SizedBox(height: 8),
                Text('Es la receta que capturaste arriba: ${w.porciones} porciones. Su precio está en «Para el cliente».',
                    style: const TextStyle(fontSize: 13, color: Paleta.tenue)),
              ]),
            ),
          ),
          for (var i = 0; i < w.tamanos.length; i++) _tarjetaTamano(i),
          const SizedBox(height: 8),
        ],
        if (w.tamanos.length < maxTamanos)
          OutlinedButton.icon(onPressed: _agregarTamano, icon: const Icon(Icons.add), label: const Text('Agregar tamaño')),
      ]);

  Widget _tarjetaTamano(int i) {
    final t = w.tamanos[i];
    final automatico = w.porciones > 0 ? t.porciones / w.porciones : 1.0;
    return Padding(
      key: ValueKey(t.id),
      padding: const EdgeInsets.only(top: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: _texto('Nombre del tamaño', 'tam:$i', t.nombre, (v) => t.nombre = v, hint: 'Ej. Grande o 30 cm')),
              IconButton(
                tooltip: 'Quitar tamaño ${i + 1}',
                onPressed: () => _quitarTamano(t),
                icon: const Icon(Icons.close, color: Paleta.tenue),
              ),
            ]),
            const SizedBox(height: 10),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: _texto('Porciones', 'tam:$i:porciones', '${t.porciones}', (v) => setState(() => t.porciones = int.tryParse(v) ?? 0),
                    teclado: TextInputType.number),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _texto('Precio', 'tam:$i:precio', _numero(t.precio), (v) => t.precio = _leerPrecio(v),
                    sufijo: '\$', teclado: TextInputType.number),
              ),
            ]),
            const SizedBox(height: 10),
            TextFormField(
              initialValue: _numero(t.factor),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (v) => setState(() => t.factor = leerCantidad(v)),
              decoration: InputDecoration(
                labelText: 'Cantidades multiplicadas por',
                floatingLabelBehavior: FloatingLabelBehavior.always,
                hintText: '${_numero(automatico)} (según las porciones)',
              ),
            ),
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: 10),
                title: const Text('Ajustar ingredientes', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
                subtitle: const Text('Vacío: se calcula solo.', style: TextStyle(fontSize: 12.5, color: Paleta.tenue)),
                children: [
                  for (final ing in w.ingredientes.where((x) => x.nombre.trim().isNotEmpty))
                    Padding(
                      key: ObjectKey(ing),
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(children: [
                        Expanded(
                          child: Text(ing.seccion.isEmpty ? ing.nombre : '${ing.nombre} (${ing.seccion.toLowerCase()})',
                              style: const TextStyle(fontSize: 14.5)),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 96,
                          child: TextFormField(
                            initialValue: _numero(ing.porTamano[t.id]),
                            onChanged: (v) {
                              final c = leerCantidad(v);
                              c == null || c <= 0 ? ing.porTamano.remove(t.id) : ing.porTamano[t.id] = c;
                            },
                            decoration: InputDecoration(hintText: _numero(ing.cantidad * factorDe(w, t))),
                          ),
                        ),
                        SizedBox(width: 44, child: Text('  ${ing.unidad.simbolo}', style: const TextStyle(color: Paleta.tenue))),
                      ]),
                    ),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _paraCliente() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Para el cliente', style: titulo(18)),
        const SizedBox(height: 4),
        const Text('Es lo que se ve al compartir. Puedes completarlo después.', style: TextStyle(fontSize: 13, color: Paleta.tenue)),
        const SizedBox(height: 10),
        _texto('Descripción para el cliente', 'descripcionCliente', w.descripcionCliente, (v) => w.descripcionCliente = v,
            lineas: 3, hint: 'Ej. Panqué suave de limón con blueberries y glaseado.'),
        const SizedBox(height: 12),
        _texto(
            w.tamanos.isEmpty || w.tamanoBase.trim().isEmpty
                ? 'Precio al cliente (1 pastel)'
                : 'Precio al cliente (${w.tamanoBase.trim()})',
            'precio',
            w.precio == null ? '' : (w.precio! % 1 == 0 ? '${w.precio!.toInt()}' : '${w.precio}'),
            (v) => w.precio = double.tryParse(v.replaceAll(RegExp(r'[^0-9.]'), '')),
            sufijo: '\$',
            teclado: TextInputType.number),
        if (EstadoScope.of(context).nube != null) ...[
          const SizedBox(height: 12),
          Wrap(spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            if (w.imagen != null)
              ClipRRect(borderRadius: BorderRadius.circular(12), child: SizedBox(width: 120, height: 90, child: PortadaReceta(receta: w))),
            OutlinedButton.icon(
              onPressed: subiendoFoto ? null : _elegirFoto,
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: Text(subiendoFoto ? 'Subiendo…' : (w.imagen == null ? 'Agregar foto del pastel' : 'Cambiar foto')),
            ),
            if (w.imagen != null) TextButton(onPressed: () => setState(() => w.imagen = null), child: const Text('Quitar')),
          ]),
        ],
      ]);

  InputDecoration _deco(String label, String campo, {String? hint, String? sufijo}) {
    final rev = _revisar(campo);
    return InputDecoration(
      labelText: label,
      hintText: hint,
      suffixText: sufijo,
      filled: true,
      fillColor: rev ? const Color(0xFFFFF8E6) : Paleta.superficie,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: rev ? Paleta.ambarBorde : Paleta.borde, width: rev ? 2 : 1),
      ),
      helperText: rev ? (problemas.where((p) => p.campo == campo).firstOrNull?.mensaje ?? 'Revisa este campo') : null,
      helperStyle: const TextStyle(color: Paleta.ambar),
      helperMaxLines: 2,
    );
  }

  Widget _texto(String label, String campo, String valor, ValueChanged<String> onChanged,
          {String? hint, String? sufijo, TextInputType? teclado, int lineas = 1}) =>
      TextFormField(
        initialValue: valor,
        onChanged: onChanged,
        keyboardType: teclado,
        maxLines: lineas,
        decoration: _deco(label, campo, hint: hint, sufijo: sufijo),
      );

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width;
    final cols = ancho >= 900 ? 4 : (ancho >= 520 ? 3 : 2);
    final margen = ancho > 940 ? (ancho - 900) / 2 : 20.0;
    final filas = filasPorSeccion(w.ingredientes, secciones);
    final libres = seccionesReceta.where((s) => !secciones.contains(s)).toList();
    final porRevisar = w.camposPorRevisar.length + w.ingredientes.where((i) => i.confianza < umbralConfianza).length;

    Widget grid(List<Widget> hijos) => LayoutBuilder(builder: (context, c) {
          final wi = (c.maxWidth - (cols - 1) * 12) / cols;
          return Wrap(spacing: 12, runSpacing: 12, children: [for (final h in hijos) SizedBox(width: wi, child: h)]);
        });

    return Scaffold(
      appBar: AppBar(title: Text(_tituloPantalla)),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: const BoxDecoration(color: Paleta.superficie, border: Border(top: BorderSide(color: Paleta.borde))),
          child: Centrado(
            ancho: 900,
            child: Row(children: [
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(modo == ModoEditor.revisarEscaneo ? 'Descartar' : 'Cancelar'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: subiendoFoto ? null : _guardar,
                  child: Text(switch (modo) {
                    ModoEditor.revisarEscaneo => 'Guardar receta',
                    ModoEditor.revisarImportacion => 'Aplicar cambios',
                    _ => 'Guardar',
                  }),
                ),
              ),
            ]),
          ),
        ),
      ),
      // Una sola superficie que se desplaza: así, al arrastrar un ingrediente hasta la orilla, la página avanza.
      body: CustomScrollView(slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(margen, 8, margen, 0),
          sliver: SliverToBoxAdapter(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (modo == ModoEditor.revisarEscaneo && porRevisar > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Aviso(
                    tipo: 'ambar',
                    icono: Icons.fact_check_outlined,
                    texto:
                        '$porRevisar ${porRevisar == 1 ? 'campo' : 'campos'} por revisar. Están marcados en amarillo; compáralos con la foto y comprueba también las cantidades.',
                    accion: widget.imagenOriginal == null
                        ? null
                        : TextButton(
                            onPressed: () => showDialog<void>(
                              context: context,
                              builder: (c) => Dialog(child: Padding(padding: const EdgeInsets.all(12), child: widget.imagenOriginal)),
                            ),
                            child: const Text('Ver foto'),
                          ),
                  ),
                ),
              if (intentoGuardar && problemas.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Aviso(
                    tipo: puedeGuardarse(problemas) ? 'ambar' : 'error',
                    icono: Icons.error_outline,
                    texto: problemas.map((p) => '• ${p.mensaje}').join('\n'),
                  ),
                ),
              _texto('Nombre de la receta', 'nombre', w.nombre, (v) => w.nombre = v, hint: 'Ej. Pastel de chocolate'),
              const SizedBox(height: 12),
              grid([
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: categorias.contains(w.categoria) ? w.categoria : 'Otros',
                  decoration: _deco('Categoría', 'categoria'),
                  items: [for (final c in categorias) DropdownMenuItem(value: c, child: Text(c))],
                  onChanged: (v) => setState(() => w.categoria = v ?? 'Otros'),
                ),
                _texto('Porciones (1 pastel)', 'porciones', '${w.porciones}', (v) => setState(() => w.porciones = int.tryParse(v) ?? 0),
                    teclado: TextInputType.number),
                _texto('Tiempo total', 'tiempoTotalMin', w.tiempoTotalMin == null ? '' : '${w.tiempoTotalMin}',
                    (v) => w.tiempoTotalMin = leerMinutos(v),
                    sufijo: 'min', hint: '80 o 1:20'),
                _texto('Horneado', 'horneadoMin', w.horneadoMin == null ? '' : '${w.horneadoMin}', (v) => w.horneadoMin = leerMinutos(v),
                    sufijo: 'min'),
                _texto('Temperatura', 'temperaturaC', w.temperaturaC == null ? '' : '${w.temperaturaC}',
                    (v) => w.temperaturaC = int.tryParse(v.replaceAll(RegExp(r'[^0-9]'), '')),
                    sufijo: '°C', teclado: TextInputType.number),
                DropdownButtonFormField<Dificultad>(
                  isExpanded: true,
                  value: w.dificultad,
                  decoration: _deco('Dificultad', 'dificultad'),
                  items: [for (final d in Dificultad.values) DropdownMenuItem(value: d, child: Text(d.etiqueta))],
                  onChanged: (v) => setState(() => w.dificultad = v ?? Dificultad.media),
                ),
                _texto('Molde', 'molde', w.molde, (v) => w.molde = v, hint: 'Ej. 23 × 33 cm'),
                _texto('Costo aprox. (1 pastel)', 'costoAprox', w.costoAprox == null ? '' : '${w.costoAprox!.round()}',
                    (v) => w.costoAprox = double.tryParse(v.replaceAll(RegExp(r'[^0-9.]'), '')),
                    sufijo: '\$', teclado: TextInputType.number),
              ]),
              const SizedBox(height: 16),
              const Text('Alérgenos', style: TextStyle(fontWeight: FontWeight.w600)),
              if (_revisar('alergenos'))
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text('Sugeridos según los ingredientes leídos. Confírmalos.', style: TextStyle(color: Paleta.ambar, fontSize: 13)),
                ),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final a in opcionesAlergenos(EstadoScope.of(context).ajustes.alergenos, w.alergenos))
                  FilterChip(
                    label: Text(a),
                    selected: w.alergenos.contains(a),
                    onSelected: (s) => setState(() => s ? w.alergenos.add(a) : w.alergenos.remove(a)),
                  ),
              ]),
              const SizedBox(height: 24),
              Row(children: [
                Expanded(child: Text('Ingredientes (${w.ingredientes.length})', style: titulo(18))),
                const Text('Arrastra para ordenar', style: TextStyle(fontSize: 12, color: Paleta.tenue)),
              ]),
              if (_revisar('ingredientes'))
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text('Agrega al menos un ingrediente.', style: TextStyle(color: Paleta.acentoOscuro, fontSize: 13)),
                ),
              const SizedBox(height: 10),
            ]),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: margen),
          sliver: SliverReorderableList(
            itemCount: filas.length,
            // La lista cuenta el destino con el elemento todavía en su lugar.
            onReorder: (de, a) => _mover(de, a > de ? a - 1 : a),
            proxyDecorator: (hijo, _, __) => Material(elevation: 6, borderRadius: BorderRadius.circular(12), child: hijo),
            itemBuilder: (context, i) => switch (filas[i]) {
              final IngredienteReceta ing => _filaIngrediente(w.ingredientes.indexOf(ing), i, filas.length),
              final s => _tituloSeccion(s as String),
            },
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(margen, 0, margen, 32),
          sliver: SliverToBoxAdapter(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Wrap(spacing: 10, runSpacing: 8, children: [
                if (secciones.length == 1)
                  OutlinedButton.icon(
                    onPressed: () => _agregarIngrediente(''),
                    icon: const Icon(Icons.add),
                    label: const Text('Agregar ingrediente'),
                  ),
                if (libres.isNotEmpty)
                  PopupMenuButton<String>(
                    tooltip: 'Agregar sección',
                    onSelected: (s) => setState(() => secciones.add(s)),
                    itemBuilder: (_) => [for (final s in libres) PopupMenuItem(value: s, child: Text(s))],
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.playlist_add, color: Paleta.acentoOscuro),
                        SizedBox(width: 8),
                        Text('Agregar sección', style: TextStyle(color: Paleta.acentoOscuro, fontWeight: FontWeight.w600)),
                      ]),
                    ),
                  ),
              ]),
              const SizedBox(height: 24),
              Text('Pasos (${w.pasos.where((p) => p.trim().isNotEmpty).length})', style: titulo(18)),
              if (w.camposPorRevisar.contains('pasos'))
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text('Hay palabras que se leyeron con poca claridad. Compara los pasos con la foto.',
                      style: TextStyle(color: Paleta.ambar, fontSize: 13)),
                ),
              const SizedBox(height: 10),
              for (var i = 0; i < w.pasos.length; i++)
                Padding(
                  key: ObjectKey('paso-$i-${w.pasos.length}'),
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: CircleAvatar(
                        radius: 13,
                        backgroundColor: Paleta.acentoClaro,
                        child:
                            Text('${i + 1}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Paleta.acentoOscuro)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        initialValue: w.pasos[i],
                        minLines: 1,
                        maxLines: 4,
                        onChanged: (v) => w.pasos[i] = v,
                        decoration: InputDecoration(hintText: 'Paso ${i + 1}'),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Quitar paso ${i + 1}',
                      onPressed: () => setState(() => w.pasos.removeAt(i)),
                      icon: const Icon(Icons.close, color: Paleta.tenue),
                    ),
                  ]),
                ),
              OutlinedButton.icon(
                onPressed: () => setState(() => w.pasos.add('')),
                icon: const Icon(Icons.add),
                label: const Text('Agregar paso'),
              ),
              const SizedBox(height: 24),
              _tamanos(),
              const SizedBox(height: 24),
              _paraCliente(),
              const SizedBox(height: 24),
              _texto('Notas', 'notas', w.notas, (v) => w.notas = v, lineas: 3, hint: 'Consejos, variaciones, dónde la encontraste…'),
            ]),
          ),
        ),
      ]),
    );
  }

  /// Con una sola sección no se muestra título (RN-REC-13).
  Widget _tituloSeccion(String s) => Padding(
        key: ValueKey('seccion-$s'),
        padding: EdgeInsets.only(top: s.isEmpty ? 0 : 8, bottom: secciones.length > 1 ? 6 : 0),
        child: secciones.length == 1
            ? null
            : Row(children: [
                Expanded(child: Text(nombreSeccion(s), style: titulo(15.5))),
                TextButton.icon(
                  onPressed: () => _agregarIngrediente(s),
                  icon: const Icon(Icons.add, size: 20),
                  label: Text('Agregar', semanticsLabel: 'Agregar ingrediente a ${nombreSeccion(s)}'),
                ),
                if (s.isNotEmpty)
                  IconButton(
                    tooltip: 'Quitar sección $s (sus ingredientes pasan a ${nombreSeccion('')})',
                    onPressed: () => _quitarSeccion(s),
                    icon: const Icon(Icons.close, color: Paleta.tenue),
                  ),
              ]),
      );

  /// [i]: posición en la receta. [fila]: posición en la lista con títulos, de [total].
  Widget _filaIngrediente(int i, int fila, int total) {
    final ing = w.ingredientes[i];
    final rev = ing.confianza < umbralConfianza || problemas.any((p) => p.campo == 'ing:$i');
    final borde = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: rev ? Paleta.ambarBorde : Paleta.borde, width: rev ? 2 : 1),
    );
    final relleno = rev ? const Color(0xFFFFF8E6) : Paleta.superficie;
    return Padding(
      key: ObjectKey(ing),
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          ReorderableDragStartListener(
            index: fila,
            child: MouseRegion(
              cursor: SystemMouseCursors.grab,
              child: SizedBox(
                width: 34,
                height: 48,
                child: Icon(Icons.drag_indicator, color: Paleta.tenue, semanticLabel: 'Arrastrar ingrediente ${i + 1}'),
              ),
            ),
          ),
          SizedBox(
            width: 66,
            child: TextFormField(
              initialValue: ing.cantidad == 0 ? '' : formatearCantidad(ing.cantidad, ing.unidad).split(' ${ing.unidad.simbolo}').first,
              onChanged: (v) => ing.cantidad = leerCantidad(v) ?? 0,
              decoration: InputDecoration(hintText: '0', enabledBorder: borde, fillColor: relleno, filled: true),
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 84,
            child: DropdownButtonFormField<Unidad>(
              value: ing.unidad,
              isExpanded: true,
              decoration: InputDecoration(enabledBorder: borde, fillColor: relleno, filled: true),
              items: [for (final u in Unidad.values) DropdownMenuItem(value: u, child: Text(u.simbolo))],
              onChanged: (u) => setState(() => ing.unidad = u ?? ing.unidad),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: TextFormField(
              initialValue: ing.nombre,
              onChanged: (v) => ing.nombre = v,
              decoration: InputDecoration(hintText: 'Ingrediente', enabledBorder: borde, fillColor: relleno, filled: true),
            ),
          ),
          // Lo mismo que arrastrar, para teclado y lector de pantalla (RN-REC-14).
          SizedBox(
            width: 40,
            child: PopupMenuButton<VoidCallback>(
              tooltip: 'Opciones del ingrediente ${i + 1}',
              icon: const Icon(Icons.more_vert, color: Paleta.tenue),
              onSelected: (accion) => accion(),
              itemBuilder: (_) => [
                if (fila > 1) PopupMenuItem(value: () => _mover(fila, fila - 1), child: const Text('Subir')),
                if (fila < total - 1) PopupMenuItem(value: () => _mover(fila, fila + 1), child: const Text('Bajar')),
                for (final s in secciones.where((s) => s != ing.seccion))
                  PopupMenuItem(
                    value: () => setState(() {
                      ing.seccion = s;
                      _ordenar(filasPorSeccion(w.ingredientes, secciones));
                    }),
                    child: Text('Pasar a ${nombreSeccion(s)}'),
                  ),
                PopupMenuItem(value: () => setState(() => w.ingredientes.remove(ing)), child: const Text('Quitar')),
              ],
            ),
          ),
        ]),
        if (rev && ing.textoOriginal != null)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4),
            child: Text('Se leyó: «${ing.textoOriginal}». Confírmalo.', style: const TextStyle(fontSize: 12, color: Paleta.ambar)),
          ),
      ]),
    );
  }
}
