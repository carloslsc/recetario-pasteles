import 'package:supabase_flutter/supabase_flutter.dart';

/// Inicio de sesión (P-SES).
abstract class ServicioSesion {
  /// Id del usuario con sesión abierta, o null.
  String? get usuarioId;

  /// Avisa cada vez que se abre, renueva o cierra la sesión.
  Stream<void> get cambios;

  /// Devuelve null si entró, o el mensaje de error para mostrar.
  Future<String?> entrar(String correo, String contrasena);
  Future<void> salir();
}

class ServicioSesionSupabase implements ServicioSesion {
  ServicioSesionSupabase(this._auth);
  final GoTrueClient _auth;

  @override
  String? get usuarioId => _auth.currentUser?.id;

  @override
  Stream<void> get cambios => _auth.onAuthStateChange;

  @override
  Future<String?> entrar(String correo, String contrasena) async {
    try {
      await _auth.signInWithPassword(email: correo, password: contrasena);
      return null;
    } on AuthRetryableFetchException {
      return 'No hay conexión con el servidor. Inténtalo de nuevo.';
    } on AuthException catch (e) {
      return switch (e.code) {
        'invalid_credentials' => 'El correo o la contraseña no son correctos.',
        'email_not_confirmed' => 'Tu correo aún no está confirmado en Supabase.',
        'over_request_rate_limit' => 'Demasiados intentos. Espera unos minutos.',
        _ => 'No se pudo iniciar sesión: ${e.message}',
      };
    } catch (_) {
      return 'No hay conexión con el servidor. Inténtalo de nuevo.';
    }
  }

  // Solo cierra este equipo, no los demás donde haya sesión.
  @override
  Future<void> salir() => _auth.signOut(scope: SignOutScope.local);
}
