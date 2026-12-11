import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/domain/account.dart';
import '../domain/transaction_entry.dart';

/// Read-only view of a movement that belongs to a loan or to a goal. It is
/// changed from the loan or the goal, never from here (no save, no delete).
class LinkedTransactionView extends StatelessWidget {
  const LinkedTransactionView({super.key, required this.entry, required this.accounts});

  final TransactionEntry entry;
  final Map<String, Account> accounts;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final from = accounts[entry.accountId]?.name ?? '';
    final toId = entry.toAccountId;
    final to = toId == null ? null : accounts[toId]?.name;
    final ofGoal = entry.loanId == null && entry.goalId != null;
    return Scaffold(
      appBar: AppBar(title: Text(ofGoal ? l10n.transactionGoalTitle : l10n.transactionLoanTitle)),
      body: ListView(
        padding: const EdgeInsets.all(Insets.lg),
        children: [
          ConstrainedContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.info_outline),
                    const SizedBox(width: Insets.sm),
                    Expanded(
                      child: Text(ofGoal ? l10n.transactionGoalOwned : l10n.transactionLoanOwned),
                    ),
                  ],
                ),
                formGap,
                ListTile(title: Text(entry.kind.label), subtitle: Text(entry.description)),
                ListTile(
                  title: Text(to == null ? from : '$from → $to'),
                  trailing: AmountText(entry.amountMinor, entry.currencyCode),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
