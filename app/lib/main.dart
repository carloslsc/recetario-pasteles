import 'package:flutter/material.dart';

import 'screens/shell.dart';
import 'state/estado_app.dart';
import 'ui/tema.dart';

/// Recetario de pasteles — versión preliminar (solo frontend).
/// Documentación de procesos y reglas: docs/ en la raíz del repositorio.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final estado = EstadoApp()..cargar();
  runApp(RecetarioApp(estado: estado));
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
        home: ListenableBuilder(
          listenable: estado,
          builder: (context, _) => estado.cargado
              ? const Shell()
              : const Scaffold(body: Center(child: CircularProgressIndicator(color: Paleta.acento))),
        ),
      ),
    );
  }
}
