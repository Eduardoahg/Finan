import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/growing.dart';
import '../../../l10n/l10n.dart';
import '../domain/loan.dart';
import '../domain/loan_progress.dart';

/// One loan row: remaining principal, progress bar with text and the next
/// open installment.
class LoanTile extends StatelessWidget {
  const LoanTile({
    super.key,
    required this.loan,
    required this.next,
    required this.onTap,
    this.selected = false,
  });

  final Loan loan;
  final LoanInstallment? next;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    final percent = LoanProgress.paidPercent(loan);
    final n = next;
    final String nextText;
    if (n != null) {
      nextText = l10n.loanNextInstallment(LocalDates.short(LocalDates.parse(n.dueOn)));
    } else {
      nextText = switch (loan.status) {
        LoanStatus.paid => l10n.loanStatusPaid,
        LoanStatus.writtenOff => l10n.loanStatusWrittenOff,
        LoanStatus.active =>
          loan.termCount == null ? l10n.loanOpenEnded : l10n.loanNoNextInstallment,
      };
    }
    final who = loan.counterpartyName;

    return ListTile(
      selected: selected,
      onTap: onTap,
      leading: TokenAvatar(icon: Icons.handshake_outlined, color: colors.warning),
      title: Text(loan.name, overflow: TextOverflow.ellipsis),
      isThreeLine: true,
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (who != null && who.isNotEmpty)
            Text(l10n.loanCounterparty(who), style: text.bodySmall),
          const SizedBox(height: Insets.xs),
          // Percent as text too: the bar is never the only cue.
          GrowingProgressBar(
            percent: percent,
            color: colors.warning,
            backgroundColor: colors.surfaceMuted,
            minHeight: 6,
          ),
          const SizedBox(height: Insets.xs),
          Text(l10n.loanPercentPaid(percent), style: text.bodySmall),
          Text(nextText, style: text.bodySmall),
        ],
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          AmountText(loan.remainingPrincipalMinor, loan.currencyCode),
          Text(l10n.loanRemaining, style: text.bodySmall),
        ],
      ),
    );
  }
}
