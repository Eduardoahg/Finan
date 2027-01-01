import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';
import '../../sync/providers.dart';

/// Asks to confirm the sign-out. Resolves to null when cancelled, otherwise
/// to whether this device's data of the account must be deleted too.
Future<bool?> showSignOutDialog(BuildContext context) =>
    showDialog<bool>(context: context, builder: (context) => const SignOutDialog());

/// Sign-out confirmation with the "delete this device's data" choice. Checked,
/// it warns about the changes that exist only on this device (waiting for
/// upload or refused by the server), and cannot be confirmed until they were
/// counted or the count failed.
class SignOutDialog extends ConsumerStatefulWidget {
  const SignOutDialog({super.key, this.deleteLocal = kIsWeb});

  /// How the choice starts. Checked in a browser: it may be a shared computer,
  /// and the data stays in it unencrypted.
  final bool deleteLocal;

  @override
  ConsumerState<SignOutDialog> createState() => _SignOutDialogState();
}

class _SignOutDialogState extends ConsumerState<SignOutDialog> {
  late bool _deleteLocal = widget.deleteLocal;

  /// The count is under way.
  bool _counting = true;

  /// Changes only on this device; null when unknown.
  int? _unsynced;

  @override
  void initState() {
    super.initState();
    _countUnsynced();
  }

  Future<void> _countUnsynced() async {
    final engine = ref.read(syncEngineProvider);
    int? count;
    try {
      if (engine != null) count = await engine.pendingCount() + await engine.rejectedCount();
    } on Object catch (e, stack) {
      AppLogger.error('unsynced count failed', e, stack);
    }
    if (!mounted) return;
    setState(() {
      _counting = false;
      _unsynced = count;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final unsynced = _unsynced;
    final warning = !_deleteLocal || _counting || unsynced == 0
        ? null
        : unsynced == null
        ? l10n.signOutDeleteLocalUnknown
        : l10n.signOutDeleteLocalWarning(unsynced);
    return AlertDialog(
      title: Text(l10n.signOutConfirmTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_deleteLocal ? l10n.signOutConfirmBodyDelete : l10n.signOutConfirmBody),
            const SizedBox(height: Insets.md),
            CheckboxListTile(
              key: const ValueKey('sign-out-delete-local'),
              value: _deleteLocal,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(l10n.signOutDeleteLocal),
              onChanged: (value) => setState(() => _deleteLocal = value ?? false),
            ),
            if (warning != null)
              Semantics(
                liveRegion: true,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.warning_amber_rounded, size: 20, color: colors.warning),
                    const SizedBox(width: Insets.sm),
                    Expanded(child: Text(warning)),
                  ],
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.accountCancel)),
        FilledButton(
          key: const ValueKey('sign-out-confirm'),
          onPressed: _deleteLocal && _counting
              ? null
              : () => Navigator.of(context).pop(_deleteLocal),
          child: Text(l10n.signOutAction),
        ),
      ],
    );
  }
}
