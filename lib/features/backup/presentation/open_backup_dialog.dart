import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';
import '../providers.dart';
import 'let_paint.dart';

/// Asks for the password of an encrypted [file] until it opens, and pops the
/// backup inside, or null.
class OpenBackupDialog extends ConsumerStatefulWidget {
  const OpenBackupDialog({required this.file, super.key});

  final String file;

  static Future<String?> show(BuildContext context, String file) => showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => OpenBackupDialog(file: file),
  );

  @override
  ConsumerState<OpenBackupDialog> createState() => _OpenBackupDialogState();
}

class _OpenBackupDialogState extends ConsumerState<OpenBackupDialog> {
  final _password = TextEditingController();
  bool _visible = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final cipher = ref.read(backupCipherProvider);
    await letPaint();
    final result = await cipher.decrypt(widget.file, _password.text);
    if (!mounted) return;
    switch (result) {
      case Ok(:final value):
        Navigator.of(context).pop(value);
      case Err(:final failure):
        setState(() {
          _busy = false;
          _error = failure is ValidationFailure
              ? failure.fieldErrors.values.first
              : failure.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.backupOpenTitle),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.backupOpenMessage),
          const SizedBox(height: Insets.lg),
          TextField(
            controller: _password,
            obscureText: !_visible,
            enableSuggestions: false,
            autocorrect: false,
            autofocus: true,
            readOnly: _busy,
            onSubmitted: (_) => _open(),
            decoration: InputDecoration(
              labelText: l10n.backupPassword,
              errorText: _error,
              errorMaxLines: 2,
            ),
          ),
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
        FilledButton(
          onPressed: _busy ? null : _open,
          child: Text(_busy ? l10n.backupOpening : l10n.backupOpen),
        ),
      ],
    );
  }
}
