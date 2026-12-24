import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config.dart';
import 'screens/shell.dart';
import 'services/repositorio_nube.dart';
import 'state/estado_app.dart';
import 'ui/comunes.dart';
import 'ui/tema.dart';

/// Recetario de pasteles. Los datos se guardan en Supabase.
/// Documentación de procesos y reglas: docs/ en la raíz del repositorio.
void main() {
  // Sin inicio de sesión: uso personal (RN-SEG-01).
  final cliente = SupabaseClient(supabaseUrl, supabaseClavePublica);
  runApp(RecetarioApp(estado: EstadoApp(nube: RepositorioSupabase(cliente))..cargar()));
}

class RecetarioApp extends StatelessWidget {
  const RecetarioApp({super.key, required this.estado});
  final EstadoApp estado;

  @override
  Widget build(BuildContext context) {
    return EstadoScope(
      estado: estado,
      child: MaterialApp(
        title: 'Recetario de pasteles',
        debugShowCheckedModeBanner: false,
        theme: construirTema(),
        // Visible en cualquier pantalla: hay cambios que no llegaron a la nube (RN-NUB-02).
        builder: (context, hijo) => ListenableBuilder(
          listenable: estado,
          builder: (context, _) => Column(children: [
            if (estado.errorGuardado != null)
              Material(
                color: Paleta.acentoClaro,
                child: SafeArea(
                  bottom: false,
                  child: Aviso(
                    texto: estado.errorGuardado!,
                    tipo: 'error',
                    icono: Icons.cloud_off_outlined,
                    accion: TextButton(onPressed: estado.reintentarGuardado, child: const Text('Reintentar')),
                  ),
                ),
              ),
            Expanded(key: const ValueKey('contenido'), child: hijo!),
          ]),
        ),
        home: ListenableBuilder(
          listenable: estado,
          builder: (context, _) => estado.cargado
              ? const Shell()
              : Scaffold(
                  body: Center(
                    child: estado.errorCarga == null
                        ? const CircularProgressIndicator(color: Paleta.acento)
                        : Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(mainAxisSize: MainAxisSize.min, children: [
                              Text(estado.errorCarga!, textAlign: TextAlign.center),
                              const SizedBox(height: 16),
                              FilledButton(onPressed: estado.cargar, child: const Text('Reintentar')),
                            ]),
                          ),
                  ),
                ),
        ),
      ),
    );
  }
}
