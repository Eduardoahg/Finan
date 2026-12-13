import 'package:finan_app/app/env.dart';

/// Supabase connection settings. Only the public anon key belongs here.
///
/// When not configured the app runs in local-only mode.
class SupabaseConfig {
  const SupabaseConfig({required this.url, required this.anonKey});

  final String url;
  final String anonKey;

  static const SupabaseConfig fromEnvironment = SupabaseConfig(
    url: Env.supabaseUrl,
    anonKey: Env.supabaseAnonKey,
  );

  bool get isConfigured => url.startsWith('https://') && anonKey.isNotEmpty;
}
