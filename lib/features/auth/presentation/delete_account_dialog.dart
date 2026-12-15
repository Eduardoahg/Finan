import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/db/database_provider.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';
import '../../sync/providers.dart';
import '../providers.dart';

/// Word the user must type to enable deletion.
const deleteConfirmWord = 'ELIMINAR';

/// Opens the confirmation dialog. Resolves to true once the account was deleted.
Future<bool?> showDeleteAccountDialog(BuildContext context) => showDialog<bool>(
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
    final result = await ref.read(authRepositoryProvider).deleteAccount();
    // Deleting the account deletes its data on this device too (spec §5.1),
    // once the session ended and the account database closed. A failed
    // deletion keeps everything.
    if (result is Ok<void> && userId != null) await eraser.erase(userId);
    if (!mounted) return;
    switch (result) {
      case Ok<void>():
        Navigator.of(context).pop(true);
      case Err<void>(:final failure):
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
            onPressed: _busy ? null : () => Navigator.of(context).pop(false),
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
