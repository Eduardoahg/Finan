import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../l10n/l10n.dart';
import '../../transactions/domain/transaction_entry.dart';
import '../../transactions/presentation/transaction_texts.dart';
import '../../transactions/providers.dart';

/// Last movements as a table, for wide screens. A narrow column leaves out
/// the category and the account.
class RecentTableCard extends ConsumerWidget {
  const RecentTableCard({super.key});

  static const _rows = 8;
  static const _allColumns = 600.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final recent = (ref.watch(transactionsProvider).value ?? const <TransactionEntry>[])
        .take(_rows)
        .toList();
    final texts = TransactionTexts.of(context, ref);

    Widget row(List<Widget> cells, {required bool all}) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: Insets.lg, vertical: Insets.md),
      child: Row(
        children: [
          for (final (i, cell) in cells.indexed)
            if (all || (i != 2 && i != 3))
              Expanded(
                flex: const [3, 5, 4, 4, 4][i],
                child: Padding(
                  padding: EdgeInsets.only(left: i == 0 ? 0 : Insets.sm),
                  child: cell,
                ),
              ),
        ],
      ),
    );
    Widget cell(String value, {TextStyle? style, TextAlign? align}) =>
        Text(value, style: style, textAlign: align, maxLines: 1, overflow: TextOverflow.ellipsis);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Insets.lg, Insets.sm, Insets.sm, 0),
            child: Row(
              children: [
                Expanded(child: Text(l10n.dashboardRecent, style: text.titleSmall)),
                TextButton(
                  onPressed: () => StatefulNavigationShell.maybeOf(context)?.goBranch(1),
                  child: Text(l10n.actionSeeAll),
                ),
              ],
            ),
          ),
          if (recent.isEmpty)
            Padding(
              padding: const EdgeInsets.all(Insets.xl),
              child: Text(l10n.dashboardNoTransactions, textAlign: TextAlign.center),
            )
          else
            LayoutBuilder(
              builder: (context, box) {
                final all = box.maxWidth >= _allColumns;
                final heading = text.labelSmall;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    row(all: all, [
                      cell(l10n.commonDate, style: heading),
                      cell(l10n.commonDescription, style: heading),
                      cell(l10n.transactionsCategoryOrSource, style: heading),
                      cell(l10n.commonAccount, style: heading),
                      cell(l10n.commonAmount, style: heading, align: TextAlign.end),
                    ]),
                    for (final e in recent) ...[
                      const Divider(height: 1),
                      InkWell(
                        onTap: () => context.push(Routes.editTransaction(e.id)),
                        child: row(all: all, [
                          cell(LocalDates.short(e.occurredAt)),
                          cell(texts.description(e)),
                          cell(texts.category(e)),
                          cell(texts.account(e)),
                          TransactionTexts.amount(e),
                        ]),
                      ),
                    ],
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}
