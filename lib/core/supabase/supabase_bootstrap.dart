import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../logging/app_logger.dart';
import 'cloud_start.dart';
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

/// Initializes Supabase only when [config] is complete.
///
/// It never needs the server: the stored session is read from the device and
/// refreshed later, in the background, so without a connection the result is
/// [CloudStart.ready] and the user stays signed in. A failure or timeout means
/// the device itself failed (its storage); it is logged without data. Can be
/// called again after a failure.
Future<CloudStart> initSupabase(SupabaseConfig config, {LocalStorage? storage}) async {
  if (!config.isConfigured) return CloudStart.off;
  try {
    await _disposeFailedStart();
    await Supabase.initialize(
      url: config.url,
      publishableKey: config.anonKey,
      authOptions: buildAuthOptions(
        isWeb: kIsWeb,
        storage: storage ?? SecureSessionStorage(FlutterSecureKeyValueStore()),
      ),
    ).timeout(const Duration(seconds: 10));
    _startFailed = false;
    return CloudStart.ready;
  } on Object {
    _startFailed = true;
    AppLogger.warning('Supabase init failed');
    return CloudStart.failed;
  }
}

bool _startFailed = false;

/// A failed start leaves the SDK marked as initialized, and it would skip the
/// next one without restoring the session.
Future<void> _disposeFailedStart() async {
  if (!_startFailed) return;
  try {
    await Supabase.instance.dispose();
  } on Object {
    // It failed before creating anything.
  }
}
