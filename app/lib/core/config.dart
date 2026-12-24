/// Conexión con Supabase. La clave `publishable` es pública. La app no pide login, así que quien
/// tenga el enlace puede leer y cambiar los datos (RN-SEG-01). Nunca poner aquí la clave `secret` / `service_role`.
const supabaseUrl = String.fromEnvironment('SUPABASE_URL', defaultValue: 'https://upkmmndnnjavkdqcpltw.supabase.co');
const supabaseClavePublica =
    String.fromEnvironment('SUPABASE_KEY', defaultValue: 'sb_publishable_vh0eroXgrnh76knZ-7I5NQ_0sbGGN_h');
