import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config.dart';
import 'screens/sesion_screen.dart';
import 'screens/shell.dart';
import 'services/icono_pestana.dart';
import 'services/repositorio_nube.dart';
import 'services/servicio_sesion.dart';
import 'state/estado_app.dart';
import 'ui/comunes.dart';
import 'ui/tema.dart';

/// Recetario de pasteles. Los datos se guardan en Supabase, por usuario.
/// Documentación de procesos y reglas: docs/ en la raíz del repositorio.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseClavePublica);
  final cliente = Supabase.instance.client;
  runApp(RaizApp(
    sesion: ServicioSesionSupabase(cliente.auth),
    crearRepositorio: () => RepositorioSupabase(cliente),
  ));
}

/// Muestra el inicio de sesión o la app, según haya sesión (RN-SEG-01).
class RaizApp extends StatefulWidget {
  const RaizApp({super.key, required this.sesion, required this.crearRepositorio});
  final ServicioSesion sesion;
  final RepositorioNube Function() crearRepositorio;

  @override
  State<RaizApp> createState() => _RaizAppState();
}

class _RaizAppState extends State<RaizApp> {
  late final StreamSubscription<void> _escucha;
  String? _usuario;
  EstadoApp? _estado;

  @override
  void initState() {
    super.initState();
    _aplicarSesion();
    // Un error aquí es una renovación de sesión fallida (p. ej. sin internet): se reintenta sola.
    _escucha = widget.sesion.cambios.listen((_) => setState(_aplicarSesion), onError: (_) {});
  }

  /// Cada usuario tiene su propio estado: nunca se mezclan datos de dos cuentas.
  void _aplicarSesion() {
    final u = widget.sesion.usuarioId;
    if (u == _usuario) return;
    final anterior = _estado;
    if (anterior != null) WidgetsBinding.instance.addPostFrameCallback((_) => anterior.dispose());
    _usuario = u;
    seccionActual.value = Seccion.recetas;
    _estado = u == null
        ? null
        : (EstadoApp(
            nube: widget.crearRepositorio(),
            alCerrarSesion: widget.sesion.salir,
            alCambiarContrasena: widget.sesion.cambiarContrasena,
          )..cargar());
  }

  @override
  void dispose() {
    _escucha.cancel();
    _estado?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final estado = _estado;
    return estado == null
        ? MaterialApp(
            key: const ValueKey('sesion'),
            title: 'Recetario de pasteles',
            debugShowCheckedModeBanner: false,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: const [Locale('es', 'MX')],
            theme: construirTema(),
            home: SesionScreen(sesion: widget.sesion),
          )
        : RecetarioApp(key: ValueKey(_usuario), estado: estado);
  }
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
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('es', 'MX')],
        theme: construirTema(),
        // Visible en cualquier pantalla: hay cambios que no llegaron a la nube (RN-NUB-02).
        builder: (context, hijo) => ListenableBuilder(
          listenable: estado,
          builder: (context, _) => _PestanaMarca(
              empresa: estado.ajustes.empresa.trim(),
              logo: estado.nube == null || estado.ajustes.logo == null ? null : estado.nube!.urlFoto(estado.ajustes.logo!),
              child: Column(children: [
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
              ])),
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
                              if (estado.alCerrarSesion != null)
                                TextButton(onPressed: estado.alCerrarSesion, child: const Text('Cerrar sesión')),
                            ]),
                          ),
                  ),
                ),
        ),
      ),
    );
  }
}

/// El logo como icono de la pestaña y la empresa como título (RN-MAR-06). Al cerrar sesión vuelven los del recetario.
class _PestanaMarca extends StatefulWidget {
  const _PestanaMarca({required this.empresa, required this.logo, required this.child});
  final String empresa;
  final String? logo;
  final Widget child;

  @override
  State<_PestanaMarca> createState() => _PestanaMarcaState();
}

class _PestanaMarcaState extends State<_PestanaMarca> {
  @override
  void initState() {
    super.initState();
    if (widget.logo != null) ponerIconoPestana(widget.logo);
  }

  @override
  void didUpdateWidget(_PestanaMarca anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.logo != widget.logo) ponerIconoPestana(widget.logo);
  }

  @override
  void dispose() {
    if (widget.logo != null) ponerIconoPestana(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Title(
        title: widget.empresa.isEmpty ? 'Recetario de pasteles' : widget.empresa,
        color: Paleta.acento,
        child: widget.child,
      );
}
