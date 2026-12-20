import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';
import '../../app_lock/providers.dart';
import '../../sync/providers.dart';
import '../providers.dart';

/// Word the user must type to enable deletion.
const deleteConfirmWord = 'ELIMINAR';

/// Opens the confirmation dialog, which deletes the account and reports the
/// outcome itself.
Future<void> showDeleteAccountDialog(BuildContext context) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (context) => const DeleteAccountDialog(),
);

class DeleteAccountDialog extends ConsumerStatefulWidget {
  const DeleteAccountDialog({super.key});

  @override
  ConsumerState<DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends ConsumerState<DeleteAccountDialog> {
  final _controller = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    // Read before the session ends.
    final userId = ref.read(sessionUserIdProvider);
    final eraser = ref.read(accountDataEraserProvider);
    final lock = ref.read(appLockProvider.notifier);
    final l10n = context.l10n;
    final route = ModalRoute.of(context);
    final result = await ref.read(authRepositoryProvider).deleteAccount();
    switch (result) {
      case Ok<void>():
        // The session ended: the redirect to the welcome page removes this
        // dialog, maybe already did. Nothing below may depend on it.
        if (mounted && (route?.isCurrent ?? false)) Navigator.of(context).pop();
        unawaited(lock.clear());
        // Deleting the account deletes its data on this device too (spec
        // §5.1). A failed account deletion keeps everything.
        final erased = userId == null
            ? const Ok<void>(null)
            : await eraser.erase(userId, includeLegacy: true);
        showRootMessage(switch (erased) {
          Ok<void>() => l10n.deleteAccountDone,
          Err<void>(failure: LocalDeletionFailure(willRetry: true)) =>
            l10n.deleteAccountDoneLocalFailed,
          Err<void>() => l10n.deleteAccountDoneLocalFailedNoRetry,
        });
      case Err<void>(:final failure):
        if (!mounted) return;
        setState(() {
          _busy = false;
          _error = failure.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final matches = _controller.text.trim() == deleteConfirmWord;
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Text(l10n.deleteAccountTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.deleteAccountBody),
              const SizedBox(height: Insets.lg),
              TextField(
                key: const ValueKey('delete-account-field'),
                controller: _controller,
                enabled: !_busy,
                autocorrect: false,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: l10n.deleteAccountTypePrompt,
                  errorText: _error,
                  errorMaxLines: 3,
                ),
                onChanged: (_) => setState(() {}),
              ),
              if (_busy) ...[const SizedBox(height: Insets.md), const LinearProgressIndicator()],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
            child: Text(l10n.accountCancel),
          ),
          FilledButton(
            key: const ValueKey('delete-account-confirm'),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: matches && !_busy ? _delete : null,
            child: Text(l10n.deleteAccountConfirm),
          ),
        ],
      ),
    );
  }
}
