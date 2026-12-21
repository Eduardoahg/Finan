import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/widgets/shortcut_strip.dart';
import '../../../l10n/l10n.dart';

/// Jumps from Accounts to loans and goals.
class AccountShortcuts extends StatelessWidget {
  const AccountShortcuts({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ShortcutStrip(
      label: l10n.shortcutsLabel,
      items: [
        ShortcutItem(
          icon: Icons.handshake_outlined,
          label: l10n.loansTitle,
          onPressed: () => context.push(Routes.loans),
        ),
        ShortcutItem(
          icon: Icons.flag_outlined,
          label: l10n.goalsTitle,
          onPressed: () => context.push(Routes.goals),
        ),
      ],
    );
  }
}
