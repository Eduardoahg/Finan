import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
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
    setState(() => _busy = true);
    final result = await ref.read(authRepositoryProvider).signOut();
    // Only once the session ended, so the account database is closed first.
    if (result is Ok<void> && deleteLocal && userId != null) await eraser.erase(userId);
    if (!mounted) return;
    setState(() => _busy = false);
    if (result is Err<void>) showMessage(context, result.failure.message);
  }

  // On success the session ends and the router sends the user to the welcome
  // page. This page is gone by then, so the confirmation goes through the root
  // messenger, after the redirect frame (two snackbars in two scaffolds during
  // the route transition would clash on their Hero).
  Future<void> _delete() async {
    final messenger = rootScaffoldMessengerKey.currentState;
    final message = context.l10n.deleteAccountDone;
    final deleted = await showDeleteAccountDialog(context);
    if (deleted != true || messenger == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    });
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
          onPressed: _busy ? null : _delete,
          icon: const Icon(Icons.delete_outline),
          label: Text(l10n.deleteAccountAction),
        ),
      ],
    );
  }
}
