/// Runtime Supabase configuration injected strictly via `--dart-define`.
/// Never hardcode keys or pass a `service_role` key into a client build.
class SupabaseConfig {
  const SupabaseConfig._();

  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;

  /// Defensive check refusing accidental `service_role` strings in client defines.
  static void assertSafeClientKey() {
    if (!isConfigured) {
      return;
    }
    if (!url.startsWith('https://')) {
      throw StateError('SUPABASE_URL must use HTTPS');
    }
    if (anonKey.toLowerCase().contains('service_role')) {
      throw StateError('Refusing service_role key in client app build');
    }
  }
}
