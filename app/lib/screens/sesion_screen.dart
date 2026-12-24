import 'package:flutter/material.dart';

import '../services/servicio_sesion.dart';
import '../ui/comunes.dart';
import '../ui/tema.dart';

/// Inicio de sesión (P-SES). Las cuentas se crean en Supabase (RN-SEG-02).
class SesionScreen extends StatefulWidget {
  const SesionScreen({super.key, required this.sesion});
  final ServicioSesion sesion;

  @override
  State<SesionScreen> createState() => _SesionScreenState();
}

class _SesionScreenState extends State<SesionScreen> {
  final correo = TextEditingController();
  final contrasena = TextEditingController();
  bool ocupado = false;
  String? error;

  @override
  void dispose() {
    correo.dispose();
    contrasena.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (ocupado) return;
    if (correo.text.trim().isEmpty || contrasena.text.isEmpty) {
      setState(() => error = 'Escribe tu correo y tu contraseña.');
      return;
    }
    setState(() {
      ocupado = true;
      error = null;
    });
    final e = await widget.sesion.entrar(correo.text.trim(), contrasena.text);
    if (!mounted) return; // ya entró y se cambió de pantalla
    setState(() {
      ocupado = false;
      error = e;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Centrado(
                ancho: 380,
                child: AutofillGroup(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    const Icon(Icons.cake_outlined, color: Paleta.acento, size: 48),
                    const SizedBox(height: 12),
                    Text('Mi recetario', style: titulo(30), textAlign: TextAlign.center),
                    const SizedBox(height: 6),
                    const Text('Inicia sesión para ver tus recetas.', style: TextStyle(color: Paleta.tenue), textAlign: TextAlign.center),
                    const SizedBox(height: 24),
                    TextField(
                      controller: correo,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      autofillHints: const [AutofillHints.username],
                      decoration: const InputDecoration(labelText: 'Correo'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: contrasena,
                      obscureText: true,
                      autofillHints: const [AutofillHints.password],
                      onSubmitted: (_) => _entrar(),
                      decoration: const InputDecoration(labelText: 'Contraseña'),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 12),
                      Aviso(texto: error!, tipo: 'error', icono: Icons.error_outline),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(onPressed: ocupado ? null : _entrar, child: Text(ocupado ? 'Entrando…' : 'Entrar')),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Pide la contraseña nueva dos veces (RN-SEG-03).
Future<void> cambiarContrasena(BuildContext context, Future<String?> Function(String) cambiar) async {
  final nueva = TextEditingController(), otra = TextEditingController();
  String? error;
  var ocupado = false;
  final listo = await showDialog<bool>(
    context: context,
    builder: (_) => StatefulBuilder(
      builder: (c, refrescar) => AlertDialog(
        title: const Text('Cambiar contraseña'),
        content: SizedBox(
          width: 360,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: nueva, obscureText: true, decoration: const InputDecoration(labelText: 'Contraseña nueva')),
            const SizedBox(height: 12),
            TextField(controller: otra, obscureText: true, decoration: const InputDecoration(labelText: 'Repítela')),
            if (error != null) ...[const SizedBox(height: 12), Aviso(texto: error!, tipo: 'error', icono: Icons.error_outline)],
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
          FilledButton(
            onPressed: ocupado
                ? null
                : () async {
                    if (nueva.text.length < 10) return refrescar(() => error = 'Usa al menos 10 caracteres.');
                    if (nueva.text != otra.text) return refrescar(() => error = 'Las contraseñas no coinciden.');
                    refrescar(() => ocupado = true);
                    final e = await cambiar(nueva.text);
                    if (!c.mounted) return;
                    if (e == null) return Navigator.pop(c, true);
                    refrescar(() {
                      ocupado = false;
                      error = e;
                    });
                  },
            child: const Text('Cambiar'),
          ),
        ],
      ),
    ),
  );
  if (listo == true && context.mounted) mostrarMensaje(context, 'Contraseña cambiada.');
}
