import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../core/logging/app_logger.dart';
import '../core/privacy/device_privacy.dart';
import '../core/supabase/cloud_start.dart';
import '../core/supabase/secure_session_storage.dart';
import '../core/supabase/supabase_bootstrap.dart';
import '../core/supabase/supabase_config.dart';
import '../features/app_lock/data/secure_lock_store.dart';
import '../features/app_lock/providers.dart';
import '../features/appearance/data/appearance_store.dart';
import '../features/appearance/providers.dart';
import '../features/recurring/providers.dart';
import '../l10n/l10n.dart';
import 'app_start.dart';

/// Installs global error handlers and starts the app.
///
/// Errors are logged without sensitive details and the user never sees a
/// stack trace. Supabase is initialized (and any stored session restored)
/// before the first frame, only when configured.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    AppLogger.error('Flutter framework error', details.exception, details.stack);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    AppLogger.error('Uncaught async error', error, stack);
    return true;
  };
  ErrorWidget.builder = (details) => const _FriendlyErrorWidget();

  Future<CloudStart> start() => initSupabase(SupabaseConfig.fromEnvironment);
  final store = FlutterSecureKeyValueStore();
  final lock = await SecureLockStore(store).read();
  final appearance = await AppearanceStore(store).read();
  final privacy = await DevicePrivacyStore(store).read();
  if (privacy.contains(PrivacyFlag.blockScreenshots)) {
    await const ScreenshotGuard().setBlocked(blocked: true);
  }
  runApp(
    AppStart(
      initial: await start(),
      retry: start,
      overrides: [
        initialLockProvider.overrideWithValue(lock),
        initialAppearanceProvider.overrideWithValue(appearance),
        initialPrivacyProvider.overrideWithValue(privacy),
        systemNotificationPluginProvider.overrideWithValue(createSystemNotificationPlugin()),
      ],
    ),
  );
}

class _FriendlyErrorWidget extends StatelessWidget {
  const _FriendlyErrorWidget();

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(16),
      // Not `context.l10n`: the failure may be above the localizations.
      child: Text(
        lookupAppLocalizations(const Locale('es')).sectionError,
        textAlign: TextAlign.center,
      ),
    ),
  );
}
