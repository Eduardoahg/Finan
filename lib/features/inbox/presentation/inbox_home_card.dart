import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';
import '../providers.dart';

/// Home card shown only while the review inbox has items.
class InboxHomeCard extends ConsumerWidget {
  const InboxHomeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(pendingCountProvider).value ?? 0;
    if (count == 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: Insets.lg),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          leading: Icon(Icons.inbox_outlined, color: context.finanColors.warning),
          title: Text(context.l10n.inboxHomeCount(count)),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(Routes.inbox),
        ),
      ),
    );
  }
}
