import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../logging/app_logger.dart';
import 'secure_session_storage.dart';
import 'supabase_config.dart';

/// Auth options. The app only signs in with the 6-digit code, so it must
/// never pick a session up from a URL fragment or deep link (login CSRF), and
/// it keeps the package default flow (PKCE), not implicit.
FlutterAuthClientOptions buildAuthOptions({required bool isWeb, LocalStorage? storage}) =>
    FlutterAuthClientOptions(
      detectSessionInUri: false,
      // Web keeps the package default (browser storage); see ARCHITECTURE §6.
      localStorage: isWeb ? null : storage,
    );

/// Initializes Supabase only when [config] is complete. Returns `true` when
/// cloud features are available.
///
/// Any failure or timeout (including a stored session the server rejects) is
/// logged without data and leaves the app in local-only mode.
Future<bool> initSupabase(SupabaseConfig config) async {
  if (!config.isConfigured) return false;
  try {
    await Supabase.initialize(
      url: config.url,
      publishableKey: config.anonKey,
      authOptions: buildAuthOptions(
        isWeb: kIsWeb,
        storage: SecureSessionStorage(FlutterSecureKeyValueStore()),
      ),
    ).timeout(const Duration(seconds: 10));
    return true;
  } on Object {
    AppLogger.warning('Supabase init failed; continuing in local mode');
    return false;
  }
}
