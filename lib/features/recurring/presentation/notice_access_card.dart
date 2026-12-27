import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';
import '../domain/notice_access.dart';
import '../providers.dart';

/// Says that the system blocks or delays Finan's notices and opens the page
/// where the user can change it. Takes no space when there is nothing to fix.
/// Checks again when the app comes back.
class NoticeAccessCard extends ConsumerStatefulWidget {
  const NoticeAccessCard({super.key});

  @override
  ConsumerState<NoticeAccessCard> createState() => _NoticeAccessCardState();
}

class _NoticeAccessCardState extends ConsumerState<NoticeAccessCard> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => ref.invalidate(noticeAccessProvider));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _acceptLate() async {
    await ref.read(notificationPermissionStoreProvider).acceptLate();
    if (mounted) ref.invalidate(lateNoticesAcceptedProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    switch (ref.watch(noticeAccessProvider).value) {
      case NoticeAccess.blocked:
        return _card(
          icon: Icons.notifications_off_outlined,
          title: l10n.recurringNoticesBlockedTitle,
          body: l10n.recurringNoticesBlockedBody,
          actions: [
            OutlinedButton(
              onPressed: () => ref.read(systemNotificationPluginProvider)?.openSettings(),
              child: Text(l10n.recurringNoticesBlockedAction),
            ),
          ],
        );
      case NoticeAccess.late:
        // Hidden until the stored answer is known, so it never flashes.
        if (ref.watch(lateNoticesAcceptedProvider).value ?? true) return const SizedBox.shrink();
        return _card(
          icon: Icons.schedule_outlined,
          title: l10n.recurringNoticesLateTitle,
          body: l10n.recurringNoticesLateBody,
          actions: [
            OutlinedButton(
              onPressed: () => ref.read(systemNotificationPluginProvider)?.requestExact(),
              child: Text(l10n.recurringNoticesLateAction),
            ),
            TextButton(onPressed: _acceptLate, child: Text(l10n.recurringNoticesLateDismiss)),
          ],
        );
      case NoticeAccess.punctual || null:
        return const SizedBox.shrink();
    }
  }

  Widget _card({
    required IconData icon,
    required String title,
    required String body,
    required List<Widget> actions,
  }) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: context.finanColors.warning),
            const SizedBox(width: Insets.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: text.titleSmall),
                  const SizedBox(height: Insets.xs),
                  Text(body, style: text.bodySmall),
                  const SizedBox(height: Insets.sm),
                  Wrap(spacing: Insets.sm, runSpacing: Insets.xs, children: actions),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
