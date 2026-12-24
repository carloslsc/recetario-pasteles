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

  /// Cambia la contraseña y cierra las demás sesiones. Devuelve null o el mensaje de error.
  Future<String?> cambiarContrasena(String nueva);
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

  @override
  Future<String?> cambiarContrasena(String nueva) async {
    try {
      await _auth.updateUser(UserAttributes(password: nueva));
    } on AuthException catch (e) {
      return switch (e.code) {
        'same_password' => 'Escribe una contraseña distinta a la actual.',
        'weak_password' => 'Esa contraseña es muy débil. Usa una más larga.',
        'reauthentication_needed' => 'Cierra sesión, vuelve a entrar e inténtalo otra vez.',
        _ => 'No se pudo cambiar: ${e.message}',
      };
    } catch (_) {
      return 'No hay conexión con el servidor. Inténtalo de nuevo.';
    }
    try {
      await _auth.signOut(scope: SignOutScope.others);
    } catch (_) {
      return 'La contraseña cambió, pero no se pudieron cerrar las sesiones de otros dispositivos.';
    }
    return null;
  }
}
