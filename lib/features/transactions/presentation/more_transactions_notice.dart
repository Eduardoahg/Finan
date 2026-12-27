import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';
import '../providers.dart';

/// Says that a list stops at the newest movements and loads older ones.
/// [searched]: the list was narrowed by text, which only looks at those.
class MoreTransactionsNotice extends ConsumerWidget {
  const MoreTransactionsNotice({super.key, this.accountId, this.searched = false});

  /// The account whose list it closes; null in the transactions screen.
  final String? accountId;
  final bool searched;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final limit = transactionListLimitProvider(accountId: accountId);
    final count = ref.watch(limit);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Insets.lg),
      child: Column(
        children: [
          Text(
            searched ? l10n.transactionsLimitSearched(count) : l10n.transactionsLimitShown(count),
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Insets.sm),
          OutlinedButton(
            onPressed: ref.read(limit.notifier).more,
            child: Text(searched ? l10n.transactionsLimitSearchMore : l10n.transactionsLimitMore),
          ),
        ],
      ),
    );
  }
}
