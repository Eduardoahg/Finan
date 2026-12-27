import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/l10n.dart';
import '../providers.dart';

/// Home card shown only while the review inbox has items.
class InboxHomeCard extends ConsumerWidget {
  const InboxHomeCard({super.key, this.topGap = 0});

  /// Space above it, only while there is something to show.
  final double topGap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(pendingCountProvider).value ?? 0;
    if (count == 0) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(top: topGap),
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
