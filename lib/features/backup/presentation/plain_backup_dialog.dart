import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';

/// Warns that the backup will be readable by anyone, before saving it.
class PlainBackupDialog extends StatelessWidget {
  const PlainBackupDialog({super.key});

  static Future<bool> show(BuildContext context) async =>
      await showDialog<bool>(context: context, builder: (_) => const PlainBackupDialog()) ?? false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.backupPlain),
      content: Text(l10n.backupPlainConfirm),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.backupCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.backupPlainSave),
        ),
      ],
    );
  }
}
