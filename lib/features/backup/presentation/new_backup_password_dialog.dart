import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';
import '../domain/encrypted_backup.dart';

/// Asks twice for the password of a new backup and pops it, or null.
class NewBackupPasswordDialog extends StatefulWidget {
  const NewBackupPasswordDialog({super.key});

  static Future<String?> show(BuildContext context) => showDialog<String>(
    context: context,
    // A tap outside would lose what was typed.
    barrierDismissible: false,
    builder: (_) => const NewBackupPasswordDialog(),
  );

  @override
  State<NewBackupPasswordDialog> createState() => _NewBackupPasswordDialogState();
}

class _NewBackupPasswordDialogState extends State<NewBackupPasswordDialog> {
  final _first = TextEditingController();
  final _second = TextEditingController();
  bool _visible = false;
  String? _firstError;
  String? _secondError;

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  void _submit() {
    final l10n = context.l10n;
    final long = BackupPassword.isValid(_first.text);
    final same = _first.text == _second.text;
    if (long && same) return Navigator.of(context).pop(_first.text);
    setState(() {
      _firstError = long ? null : l10n.backupPasswordShort(BackupPassword.minLength);
      _secondError = long && !same ? l10n.backupPasswordsDiffer : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget field(
      TextEditingController controller,
      String label,
      String? error, {
      bool last = false,
    }) => TextField(
      controller: controller,
      obscureText: !_visible,
      enableSuggestions: false,
      autocorrect: false,
      autofocus: !last,
      textInputAction: last ? TextInputAction.done : TextInputAction.next,
      onSubmitted: last ? (_) => _submit() : null,
      decoration: InputDecoration(labelText: label, errorText: error),
    );

    return AlertDialog(
      title: Text(l10n.backupEncrypted),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.backupPasswordWarning),
          const SizedBox(height: Insets.lg),
          field(_first, l10n.backupPassword, _firstError),
          const SizedBox(height: Insets.md),
          field(_second, l10n.backupPasswordRepeat, _secondError, last: true),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(l10n.backupPasswordShow),
            value: _visible,
            onChanged: (v) => setState(() => _visible = v ?? false),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.backupCancel)),
        FilledButton(onPressed: _submit, child: Text(l10n.backupSave)),
      ],
    );
  }
}
