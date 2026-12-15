import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';
import '../../sync/providers.dart';

/// Asks to confirm the sign-out. Resolves to null when cancelled, otherwise
/// to whether this device's data of the account must be deleted too.
Future<bool?> showSignOutDialog(BuildContext context) => showDialog<bool>(
  context: context,
  builder: (context) => const SignOutDialog(),
);

/// Sign-out confirmation with the "delete this device's data" choice
/// (unchecked). Checked with changes still waiting for upload, it warns
/// that they are lost.
class SignOutDialog extends ConsumerStatefulWidget {
  const SignOutDialog({super.key});

  @override
  ConsumerState<SignOutDialog> createState() => _SignOutDialogState();
}

class _SignOutDialogState extends ConsumerState<SignOutDialog> {
  bool _deleteLocal = false;
  int _pending = 0;

  @override
  void initState() {
    super.initState();
    _loadPending();
  }

  Future<void> _loadPending() async {
    final engine = ref.read(syncEngineProvider);
    if (engine == null) return;
    try {
      final pending = await engine.pendingCount();
      if (mounted) setState(() => _pending = pending);
    } on Object {
      // Without the count there is no warning; the choice still works.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final warn = _deleteLocal && _pending > 0;
    return AlertDialog(
      title: Text(l10n.signOutConfirmTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.signOutConfirmBody),
            const SizedBox(height: Insets.md),
            CheckboxListTile(
              key: const ValueKey('sign-out-delete-local'),
              value: _deleteLocal,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(l10n.signOutDeleteLocal),
              onChanged: (value) => setState(() => _deleteLocal = value ?? false),
            ),
            if (warn)
              Semantics(
                liveRegion: true,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.warning_amber_rounded, size: 20, color: colors.warning),
                    const SizedBox(width: Insets.sm),
                    Expanded(child: Text(l10n.signOutDeleteLocalWarning(_pending))),
                  ],
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.accountCancel),
        ),
        FilledButton(
          key: const ValueKey('sign-out-confirm'),
          onPressed: () => Navigator.of(context).pop(_deleteLocal),
          child: Text(l10n.signOutAction),
        ),
      ],
    );
  }
}
