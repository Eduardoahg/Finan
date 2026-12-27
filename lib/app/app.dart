import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../features/app_lock/presentation/app_lock_gate.dart';
import '../features/appearance/providers.dart';
import '../features/auth/presentation/offline_banner.dart';
import '../features/inbox/presentation/notification_runner.dart';
import '../features/inbox/presentation/share_runner.dart';
import '../features/recurring/presentation/recurring_runner.dart';
import '../features/settings/domain/app_settings.dart';
import '../features/settings/providers.dart';
import '../features/sync/presentation/sync_runner.dart';
import '../features/update/presentation/update_runner.dart';
import '../l10n/l10n.dart';
import 'router.dart';

/// Messenger of the app root, for feedback that must outlive the page that
/// triggered it (e.g. a redirect right after deleting the account).
final rootScaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>(
  debugLabel: 'root-scaffold-messenger',
);

/// Shows [message] through the root messenger. It waits for the next frame:
/// right after a session ends that frame redirects, and a snackbar in two
/// scaffolds of a route transition would clash on its Hero.
void showRootMessage(String message) {
  WidgetsBinding.instance
    ..addPostFrameCallback((_) {
      rootScaffoldMessengerKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    })
    ..ensureVisualUpdate();
}

class FinanApp extends ConsumerWidget {
  const FinanApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final accent = ref.watch(appearanceSettingsProvider.select((look) => look.accent));
    final mode = ref.watch(appSettingsProvider).value?.themeMode ?? AppThemeMode.system;
    return MaterialApp.router(
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      title: 'Finan',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(accent: accent),
      darkTheme: AppTheme.dark(accent: accent),
      themeMode: switch (mode) {
        AppThemeMode.system => ThemeMode.system,
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
      },
      locale: const Locale('es'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      routerConfig: router,
      // The lock goes around everything, and the rest keeps working under it.
      builder: (context, child) => AppLockGate(
        child: SyncRunner(
          child: RecurringRunner(
            child: NotificationRunner(
              child: ShareRunner(
                child: UpdateRunner(
                  navigatorKey: router.routerDelegate.navigatorKey,
                  child: OfflineBanner(child: child ?? const SizedBox.shrink()),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
