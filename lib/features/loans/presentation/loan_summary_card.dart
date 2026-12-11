import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../l10n/l10n.dart';
import '../domain/loan.dart';
import '../domain/loan_progress.dart';
import 'loan_labels.dart';

/// Header of the loan detail: remaining principal, progress and terms.
class LoanSummaryCard extends StatelessWidget {
  const LoanSummaryCard({super.key, required this.loan});

  final Loan loan;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    final percent = LoanProgress.paidPercent(loan);
    final term = loan.termCount;
    final who = loan.counterpartyName;

    Widget row(String label, Widget value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: Insets.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: text.bodyMedium),
          value,
        ],
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (who != null && who.isNotEmpty)
              Text(l10n.loanCounterparty(who), style: text.bodySmall),
            Text(l10n.loanRemaining, style: text.bodySmall),
            AmountText(
              loan.remainingPrincipalMinor,
              loan.currencyCode,
              style: AppTextStyles.amountLarge,
              textAlign: TextAlign.start,
            ),
            const SizedBox(height: Insets.sm),
            LinearProgressIndicator(
              value: percent / 100,
              color: colors.warning,
              backgroundColor: colors.surfaceMuted,
              minHeight: 8,
            ),
            const SizedBox(height: Insets.xs),
            Text(l10n.loanPercentPaid(percent), style: text.bodySmall),
            if (loan.status != LoanStatus.active)
              Padding(
                padding: const EdgeInsets.only(top: Insets.xs),
                child: Text(
                  loan.status == LoanStatus.paid ? l10n.loanStatusPaid : l10n.loanStatusWrittenOff,
                  style: text.labelLarge,
                ),
              ),
            const Divider(height: Insets.xl),
            row(l10n.loanSummaryPrincipal, AmountText(loan.principalMinor, loan.currencyCode)),
            row(l10n.loanSummaryRate, Text('${LoanProgress.rateText(loan.interestRateBp)} %')),
            if (term != null) ...[
              row(l10n.loanSummaryMethod, Text(l10n.methodLabel(loan.interestMethod))),
              row(l10n.loanSummaryTerm, Text(l10n.loanSummaryTermCount(term))),
              row(l10n.loanFormFrequency, Text(l10n.frequencyLabel(loan.frequency))),
            ] else
              row(l10n.loanSummaryTerm, Text(l10n.loanOpenEnded)),
            row(l10n.loanFormStartOn, Text(LocalDates.short(LocalDates.parse(loan.startOn)))),
          ],
        ),
      ),
    );
  }
}
