import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';
import '../providers.dart';

/// Says that the system blocks Finan's notices and opens its settings. Takes
/// no space while they are allowed. Checks again when the app comes back.
class NoticesBlockedCard extends ConsumerStatefulWidget {
  const NoticesBlockedCard({super.key});

  @override
  ConsumerState<NoticesBlockedCard> createState() => _NoticesBlockedCardState();
}

class _NoticesBlockedCardState extends ConsumerState<NoticesBlockedCard> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => ref.invalidate(noticesBlockedProvider));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!(ref.watch(noticesBlockedProvider).value ?? false)) return const SizedBox.shrink();
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.notifications_off_outlined, color: context.finanColors.warning),
            const SizedBox(width: Insets.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.recurringNoticesBlockedTitle, style: text.titleSmall),
                  const SizedBox(height: Insets.xs),
                  Text(l10n.recurringNoticesBlockedBody, style: text.bodySmall),
                  const SizedBox(height: Insets.sm),
                  OutlinedButton(
                    onPressed: () => ref.read(systemNotificationPluginProvider)?.openSettings(),
                    child: Text(l10n.recurringNoticesBlockedAction),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
