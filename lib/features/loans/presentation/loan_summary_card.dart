import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/counting_amount.dart';
import '../../../core/widgets/growing.dart';
import '../../../l10n/l10n.dart';
import '../domain/loan.dart';
import '../domain/loan_charges.dart';
import '../domain/loan_progress.dart';
import 'loan_labels.dart';

/// Header of the loan detail: remaining principal, progress and terms.
class LoanSummaryCard extends StatelessWidget {
  const LoanSummaryCard({
    super.key,
    required this.loan,
    required this.installments,
    required this.payments,
    this.currentRateBp,
  });

  final Loan loan;
  final List<LoanInstallment> installments;
  final List<LoanPayment> payments;

  /// Annual rate in force today (after rate changes); the loan's own when null.
  final int? currentRateBp;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    final percent = LoanProgress.paidPercent(loan);
    final term = loan.termCount;
    final who = loan.counterpartyName;
    final interestOnly = loan.interestMethod == InterestMethod.interestOnly;
    final cost = loan.direction == LoanDirection.payable
        ? LoanCharges.realCost(loan: loan, installments: installments, payments: payments)
        : null;
    final note = loan.collateralNote;
    var interestPaid = 0;
    for (final p in payments) {
      if (p.kind == LoanPaymentKind.installment) interestPaid += p.interestMinor;
    }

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
            CountingAmount(
              loan.remainingPrincipalMinor,
              loan.currencyCode,
              key: ValueKey(loan.id),
              style: AppTextStyles.amountLarge,
              textAlign: TextAlign.start,
            ),
            const SizedBox(height: Insets.sm),
            GrowingProgressBar(
              percent: percent,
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
            row(
              l10n.loanSummaryRate,
              Text('${LoanProgress.rateText(currentRateBp ?? loan.interestRateBp)} %'),
            ),
            if (term != null) ...[
              row(l10n.loanSummaryMethod, Text(l10n.methodLabel(loan.interestMethod))),
              row(l10n.loanSummaryTerm, Text(l10n.loanSummaryTermCount(term))),
              row(l10n.loanFormFrequency, Text(l10n.frequencyLabel(loan.frequency))),
            ] else
              row(l10n.loanSummaryTerm, Text(l10n.loanOpenEnded)),
            row(l10n.loanFormStartOn, Text(LocalDates.short(LocalDates.parse(loan.startOn)))),
            if (interestOnly) ...[
              row(l10n.loanSummaryInterestPaid, AmountText(interestPaid, loan.currencyCode)),
              row(
                l10n.loanSummaryPrincipalPaid,
                AmountText(loan.principalMinor - loan.remainingPrincipalMinor, loan.currencyCode),
              ),
            ],
            if (cost != null) ...[
              const Divider(height: Insets.xl),
              Text(l10n.loanSummaryRealCost, style: text.titleSmall),
              row(l10n.loanPreviewReceived, AmountText(cost.receivedMinor, loan.currencyCode)),
              row(l10n.loanPreviewTotalToPay, AmountText(cost.totalToPayMinor, loan.currencyCode)),
            ],
            if (loan.collateralKind != CollateralKind.none) ...[
              const Divider(height: Insets.xl),
              row(l10n.loanCollateralTitle, Text(l10n.collateralLabel(loan.collateralKind))),
              if (note != null && note.isNotEmpty) Text(note, style: text.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}
