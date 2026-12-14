import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../domain/auth_state.dart';
import '../providers.dart';
import 'delete_account_dialog.dart';

/// Account screen: local mode, or the signed-in session with sign-out and
/// delete. Only reachable when cloud is configured.
class AccountPage extends ConsumerStatefulWidget {
  const AccountPage({super.key});

  @override
  ConsumerState<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends ConsumerState<AccountPage> {
  bool _busy = false;

  Future<void> _signOut() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.signOutConfirmTitle),
        content: Text(l10n.signOutConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.accountCancel),
          ),
          FilledButton(
            key: const ValueKey('sign-out-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.signOutAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    final result = await ref.read(authRepositoryProvider).signOut();
    if (!mounted) return;
    setState(() => _busy = false);
    if (result is Err<void>) showMessage(context, result.failure.message);
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final deleted = await showDeleteAccountDialog(context);
    if (deleted == true && mounted) showMessage(context, l10n.deleteAccountDone);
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
                    _ => _local(context),
                  },
          ),
        ],
      ),
    );
  }

  Widget _local(BuildContext context) {
    final l10n = context.l10n;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.phone_android_outlined),
                const SizedBox(width: Insets.md),
                Expanded(
                  child: Text(
                    l10n.accountLocalBody,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Insets.sm),
            Text(l10n.accountLocalHint, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: Insets.lg),
            FilledButton(
              onPressed: () => context.push(Routes.signInEmail),
              child: Text(l10n.accountLocalAction),
            ),
          ],
        ),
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
