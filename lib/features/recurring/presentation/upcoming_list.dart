import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../../transactions/domain/transaction_entry.dart';
import '../upcoming_providers.dart';

/// Chronological occurrences of the next 90 days.
class UpcomingList extends ConsumerWidget {
  const UpcomingList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final items = ref.watch(upcomingOccurrencesProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(l10n.upcomingListTitle),
        Card(
          clipBehavior: Clip.antiAlias,
          child: items.isEmpty
              ? ListTile(title: Text(l10n.upcomingListEmpty))
              : Column(
                  children: [
                    for (var i = 0; i < items.length; i++) ...[
                      if (i > 0) const Divider(indent: 72),
                      _row(context, colors, items[i]),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _row(BuildContext context, FinanColors colors, UpcomingOccurrence o) {
    final rule = o.rule;
    final (IconData icon, Color tint, AmountTone tone) = switch (rule.kind) {
      TransactionKind.income => (Icons.south_west, colors.income, AmountTone.income),
      TransactionKind.transfer => (Icons.swap_horiz, colors.transfer, AmountTone.transfer),
      _ => (Icons.north_east, colors.expense, AmountTone.expense),
    };
    return ListTile(
      leading: TokenAvatar(icon: icon, color: tint),
      title: Text(rule.name, overflow: TextOverflow.ellipsis),
      subtitle: Text(LocalDates.short(LocalDates.parse(o.date))),
      trailing: AmountText(rule.amountMinor, rule.currencyCode, tone: tone),
    );
  }
}
