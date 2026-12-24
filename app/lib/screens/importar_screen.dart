import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../logic/importacion.dart';
import '../state/estado_app.dart';
import '../ui/comunes.dart';
import '../ui/tema.dart';
import 'revisar_importacion_screen.dart';

/// Importar recetas desde hojas (proceso P-IMP).
/// 1. Elegir archivo. 2. Relacionar columnas. 3. Comprobar y editar. 4. Importar.
class ImportarScreen extends StatefulWidget {
  const ImportarScreen({super.key});

  @override
  State<ImportarScreen> createState() => _ImportarScreenState();
}

class _ImportarScreenState extends State<ImportarScreen> {
  TablaImportada? tabla;
  List<CampoImportacion> mapeo = [];
  String? error;

  Future<void> _elegir() async {
    setState(() => error = null);
    final res = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['xlsx', 'csv'], withData: true);
    final f = res?.files.single;
    if (f == null || f.bytes == null) return;
    if (f.size > 5 * 1024 * 1024) {
      setState(() => error = 'El archivo pesa más de 5 MB. Divide la hoja en partes más pequeñas.');
      return;
    }
    try {
      final t = leerArchivo(f.name, f.bytes!);
      if (t.filas.isEmpty) throw const FormatException('La hoja solo tiene encabezados, no hay recetas.');
      if (t.filas.length > 500) throw const FormatException('Máximo 500 recetas por archivo.');
      setState(() {
        tabla = t;
        mapeo = t.encabezados.map(adivinarCampo).toList();
      });
    } on FormatException catch (e) {
      setState(() => error = e.message);
    } catch (e) {
      setState(() => error = 'No se pudo leer el archivo: $e');
    }
  }

  String? get _faltaObligatorio {
    if (!mapeo.contains(CampoImportacion.nombre)) return 'Asigna la columna que tiene el nombre de la receta.';
    if (!mapeo.contains(CampoImportacion.ingredientes)) return 'Asigna la columna de ingredientes.';
    final usados = mapeo.where((m) => m != CampoImportacion.ignorar).toList();
    if (usados.length != usados.toSet().length) return 'Hay dos columnas asignadas al mismo campo.';
    return null;
  }

  void _revisar() {
    final estado = EstadoScope.of(context);
    final filas = convertirFilas(tabla!, mapeo, estado.recetas, alergenos: estado.ajustes.alergenos);
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => RevisarImportacionScreen(tabla: tabla!, filas: filas))).then((importo) {
      if (importo == true && mounted) setState(() => tabla = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final movil = Pantalla.esMovil(context);
    final t = tabla;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(movil ? 20 : 32, 24, movil ? 20 : 32, 40),
      child: Centrado(
        ancho: 980,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Importar desde hojas', style: titulo(movil ? 26 : 32)),
          const SizedBox(height: 6),
          const Text('Sube un Excel (.xlsx) o CSV con tus recetas: una receta por fila.', style: TextStyle(color: Paleta.tenue)),
          const SizedBox(height: 16),
          _Pasos(actual: t == null ? 0 : 1),
          const SizedBox(height: 16),
          if (error != null) ...[Aviso(tipo: 'error', icono: Icons.error_outline, texto: error!), const SizedBox(height: 12)],
          if (t == null) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(children: [
                  const Icon(Icons.upload_file, size: 44, color: Paleta.verde),
                  const SizedBox(height: 10),
                  const Text('Elige tu archivo', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                  const SizedBox(height: 4),
                  const Text('Excel (.xlsx) o CSV · máx. 5 MB · máx. 500 recetas', style: TextStyle(color: Paleta.tenue, fontSize: 13)),
                  const SizedBox(height: 14),
                  FilledButton.icon(onPressed: _elegir, icon: const Icon(Icons.folder_open), label: const Text('Elegir archivo')),
                ]),
              ),
            ),
            const SizedBox(height: 16),
            const Aviso(
              texto: 'Columnas recomendadas: Nombre, Ingredientes (separados por «;»), Pasos, Porciones, Tiempo, '
                  'Horneado, Temperatura, Categoría, Dificultad, Molde, Costo, Alérgenos, Notas.\n'
                  'Ejemplo de ingredientes: 200 g harina; 5 huevos; 1 taza de leche',
            ),
            const SizedBox(height: 10),
            const Aviso(
              icono: Icons.schedule,
              texto: 'Próximamente: Google Sheets y foto de una hoja de papel (requieren la API).',
            ),
          ] else ...[
            Card(
              child: ListTile(
                leading: const Icon(Icons.table_chart, color: Paleta.verde),
                title: Text(t.nombreArchivo, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('Hoja «${t.hoja}» · ${t.filas.length} filas · ${t.encabezados.length} columnas'),
                trailing: TextButton(onPressed: _elegir, child: const Text('Cambiar')),
              ),
            ),
            const SizedBox(height: 18),
            Text('Relaciona tus columnas', style: titulo(18)),
            const Text('Las detectamos por el nombre del encabezado. Cambia las que no correspondan.',
                style: TextStyle(color: Paleta.tenue, fontSize: 13)),
            const SizedBox(height: 10),
            Card(
              child: Column(children: [
                for (var i = 0; i < t.encabezados.length; i++) ...[
                  if (i > 0) const Divider(),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: Paleta.crema,
                        child: Text(String.fromCharCode(65 + (i % 26)), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Paleta.tinta)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(t.encabezados[i].isEmpty ? '(sin encabezado)' : t.encabezados[i], style: const TextStyle(fontWeight: FontWeight.w600)),
                          Text(
                            t.filas.take(3).map((f) => i < f.length ? f[i] : '').where((v) => v.isNotEmpty).join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, color: Paleta.tenue),
                          ),
                        ]),
                      ),
                      const Icon(Icons.arrow_forward, size: 16, color: Paleta.tenue),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: movil ? 140 : 200,
                        child: DropdownButtonFormField<CampoImportacion>(
                          value: mapeo[i],
                          isExpanded: true,
                          decoration: InputDecoration(
                            fillColor: mapeo[i] == CampoImportacion.ignorar ? Paleta.ambarClaro : Paleta.superficie,
                          ),
                          items: [for (final c in CampoImportacion.values) DropdownMenuItem(value: c, child: Text(c.etiqueta))],
                          onChanged: (v) => setState(() => mapeo[i] = v ?? CampoImportacion.ignorar),
                        ),
                      ),
                    ]),
                  ),
                ],
              ]),
            ),
            const SizedBox(height: 16),
            if (_faltaObligatorio != null) ...[
              Aviso(tipo: 'ambar', icono: Icons.warning_amber, texto: _faltaObligatorio!),
              const SizedBox(height: 12),
            ],
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              onPressed: _faltaObligatorio == null ? _revisar : null,
              child: Text('Revisar ${t.filas.length} recetas'),
            ),
          ],
        ]),
      ),
    );
  }
}

class _Pasos extends StatelessWidget {
  const _Pasos({required this.actual});
  final int actual;

  @override
  Widget build(BuildContext context) {
    const nombres = ['Archivo', 'Columnas', 'Revisar e importar'];
    return Row(children: [
      for (var i = 0; i < nombres.length; i++) ...[
        if (i > 0) const SizedBox(width: 6),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              height: 4,
              decoration: BoxDecoration(
                color: i < actual ? Paleta.verde : (i == actual ? Paleta.acento : Paleta.borde),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 6),
            Text('${i + 1} · ${nombres[i]}${i < actual ? ' ✓' : ''}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: i < actual ? Paleta.verde : (i == actual ? Paleta.acentoOscuro : Paleta.tenue),
                )),
          ]),
        ),
      ],
    ]);
  }
}
