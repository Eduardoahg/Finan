/// Build-time configuration from `--dart-define-from-file=env/<name>.json`.
///
/// Only non-secret values belong here. Never add private keys: anything
/// compiled into the app can be extracted from the binary.
abstract final class Env {
  static const String appEnv = String.fromEnvironment('APP_ENV', defaultValue: 'dev');

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isProduction => appEnv == 'prod';
}
