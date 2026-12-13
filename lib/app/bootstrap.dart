import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/logging/app_logger.dart';
import '../core/supabase/supabase_bootstrap.dart';
import '../core/supabase/supabase_config.dart';
import '../features/auth/providers.dart';
import '../features/recurring/providers.dart';
import 'app.dart';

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

  final cloudEnabled = await initSupabase(SupabaseConfig.fromEnvironment);

  runApp(
    ProviderScope(
      overrides: [
        cloudEnabledProvider.overrideWithValue(cloudEnabled),
        systemNotificationPluginProvider.overrideWithValue(createSystemNotificationPlugin()),
      ],
      child: const FinanApp(),
    ),
  );
}

class _FriendlyErrorWidget extends StatelessWidget {
  const _FriendlyErrorWidget();

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(16),
      child: Text('Algo salió mal al mostrar esta sección.', textAlign: TextAlign.center),
    ),
  );
}
