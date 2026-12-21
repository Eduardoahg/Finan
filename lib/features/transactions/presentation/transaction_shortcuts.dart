import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/widgets/shortcut_strip.dart';
import '../../../l10n/l10n.dart';
import '../../inbox/providers.dart';

/// Jumps from Movements to the screens that feed or organize it.
class TransactionShortcuts extends ConsumerWidget {
  const TransactionShortcuts({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingCountProvider).value ?? 0;
    final l10n = context.l10n;
    return ShortcutStrip(
      label: l10n.shortcutsLabel,
      items: [
        ShortcutItem(
          icon: Icons.inbox_outlined,
          label: l10n.shortcutInbox,
          count: pending,
          onPressed: () => context.push(Routes.inbox),
        ),
        ShortcutItem(
          icon: Icons.event_repeat_outlined,
          label: l10n.recurringTitle,
          onPressed: () => context.push(Routes.recurring),
        ),
        ShortcutItem(
          icon: Icons.local_shipping_outlined,
          label: l10n.purchasesTitle,
          onPressed: () => context.push(Routes.purchases),
        ),
        ShortcutItem(
          icon: Icons.category_outlined,
          label: l10n.categoriesTitle,
          onPressed: () => context.push(Routes.categories),
        ),
        ShortcutItem(
          icon: Icons.south_west,
          label: l10n.incomeSourcesTitle,
          onPressed: () => context.push(Routes.incomeSources),
        ),
      ],
    );
  }
}
