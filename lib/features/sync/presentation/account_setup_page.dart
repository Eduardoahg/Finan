import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/database_provider.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../../app_lock/providers.dart';
import '../../auth/domain/auth_state.dart';
import '../../auth/providers.dart';
import '../domain/setup_outcome.dart';
import '../providers.dart';

/// Shown while the first sign-in of an account on this device prepares its
/// database. The router leaves this page by itself once the setup is ready.
class AccountSetupPage extends ConsumerWidget {
  const AccountSetupPage({super.key});

  /// The way out of a setup that keeps failing. Deletes nothing: the router
  /// goes to the welcome page when the session ends.
  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final auth = ref.read(authRepositoryProvider);
    final lock = ref.read(appLockProvider.notifier);
    final result = await auth.signOut();
    // The session may have ended even when the server failed.
    if (auth.current is! AuthSignedIn) unawaited(lock.clear());
    if (result is Err<void> && context.mounted) showMessage(context, result.failure.message);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final setup = ref.watch(currentAccountSetupProvider);
    final outcome = setup == null || setup.isLoading ? null : setup.value;
    final message = switch (outcome) {
      SetupNeedsConnection() => l10n.setupNeedsConnection,
      SetupFailed() => l10n.setupFailed,
      SetupReady() || null => null,
    };

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Insets.lg),
            child: ConstrainedContent(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: message == null
                    ? [
                        const Center(child: CircularProgressIndicator()),
                        const SizedBox(height: Insets.lg),
                        Text(l10n.setupDownloading, textAlign: TextAlign.center),
                      ]
                    : [
                        Icon(
                          outcome is SetupNeedsConnection ? Icons.cloud_off : Icons.error_outline,
                          size: 40,
                        ),
                        const SizedBox(height: Insets.lg),
                        Text(message, textAlign: TextAlign.center),
                        const SizedBox(height: Insets.xl),
                        FilledButton(
                          key: const ValueKey('setup-retry'),
                          onPressed: () {
                            final userId = ref.read(sessionUserIdProvider);
                            if (userId != null) ref.invalidate(accountSetupProvider(userId));
                          },
                          child: Text(l10n.setupRetry),
                        ),
                        const SizedBox(height: Insets.sm),
                        TextButton(
                          key: const ValueKey('setup-sign-out'),
                          onPressed: () => _signOut(context, ref),
                          child: Text(l10n.signOutAction),
                        ),
                      ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
