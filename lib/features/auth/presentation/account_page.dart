import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../../app_lock/presentation/confirm_pin_page.dart';
import '../../app_lock/providers.dart';
import '../../sync/presentation/sync_status_tile.dart';
import '../../sync/providers.dart';
import '../domain/auth_state.dart';
import '../providers.dart';
import 'delete_account_dialog.dart';
import 'sign_out_dialog.dart';

/// Signed-in account screen: sync state, sign out or delete. Only reachable when cloud is
/// configured; signed-out users are sent to the welcome gate.
class AccountPage extends ConsumerStatefulWidget {
  const AccountPage({super.key});

  @override
  ConsumerState<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends ConsumerState<AccountPage> {
  bool _busy = false;

  Future<void> _signOut() async {
    final deleteLocal = await showSignOutDialog(context);
    if (deleteLocal == null || !mounted) return;
    // Read before the session ends: this page is gone right after.
    final userId = ref.read(sessionUserIdProvider);
    final eraser = ref.read(accountDataEraserProvider);
    final l10n = context.l10n;
    setState(() => _busy = true);
    final auth = ref.read(authRepositoryProvider);
    final lock = ref.read(appLockProvider.notifier);
    final result = await auth.signOut();
    // Not `result is Ok`: the SDK drops the session before it tells the
    // server, so a server error still leaves the user signed out.
    final ended = auth.current is! AuthSignedIn;
    if (ended) unawaited(lock.clear());
    // Only once the session ended, so the account database is closed first.
    if (ended && deleteLocal && userId != null) {
      switch (await eraser.erase(userId, includeLegacy: true)) {
        case Ok<void>():
          break;
        case Err<void>(failure: LocalDeletionFailure(willRetry: true)):
          showRootMessage(l10n.localDataDeleteFailed);
        case Err<void>():
          showRootMessage(l10n.localDataDeleteFailedNoRetry);
      }
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ended && result is Err<void>) showMessage(context, result.failure.message);
  }

  Future<void> _deleteAccount() async {
    if (await confirmCurrentPin(context, ref) && mounted) await showDeleteAccountDialog(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // authStateProvider is an error when cloud is off: check that first.
    final cloud = ref.watch(cloudEnabledProvider);
    final auth = cloud ? ref.watch(authStateProvider) : null;
    final state = auth?.value;
    final loading = cloud && state == null && (auth?.isLoading ?? false);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.accountTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Insets.lg, Insets.lg, Insets.lg, Insets.xxl),
        children: [
          ConstrainedContent(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : switch (state) {
                    AuthSignedIn(:final email) => _signedIn(context, email),
                    // Signed-out users are redirected to the welcome gate.
                    _ => const SizedBox.shrink(),
                  },
          ),
        ],
      ),
    );
  }

  Widget _signedIn(BuildContext context, String email) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.account_circle_outlined),
            title: Text(email),
            subtitle: Text(l10n.accountSignedInAs),
          ),
        ),
        if (ref.watch(syncEngineProvider) != null) ...[
          const SizedBox(height: Insets.sm),
          const SyncStatusTile(),
        ],
        const SizedBox(height: Insets.lg),
        if (_busy) const LinearProgressIndicator(),
        OutlinedButton.icon(
          onPressed: _busy ? null : _signOut,
          icon: const Icon(Icons.logout),
          label: Text(l10n.signOutAction),
        ),
        const SizedBox(height: Insets.sm),
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
          onPressed: _busy ? null : _deleteAccount,
          icon: const Icon(Icons.delete_outline),
          label: Text(l10n.deleteAccountAction),
        ),
      ],
    );
  }
}
