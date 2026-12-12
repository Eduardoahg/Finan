import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../domain/loan.dart';

/// Payments of a loan, most recently recorded first: the top row is the one
/// "Deshacer último pago" reverts. [payments] come in recording order.
class LoanPaymentHistory extends StatelessWidget {
  const LoanPaymentHistory({super.key, required this.loan, required this.payments});

  final Loan loan;
  final List<LoanPayment> payments;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final sorted = payments.reversed.toList();

    (IconData, String) kind(LoanPaymentKind k) => switch (k) {
      LoanPaymentKind.installment => (Icons.payments_outlined, l10n.loanPaymentInstallment),
      LoanPaymentKind.extra => (Icons.add_card_outlined, l10n.loanPaymentExtra),
      LoanPaymentKind.disbursement => (Icons.output_outlined, l10n.loanPaymentDisbursement),
      LoanPaymentKind.writeOff => (Icons.cancel_outlined, l10n.loanPaymentWriteOff),
      LoanPaymentKind.closingCost => (Icons.receipt_long_outlined, l10n.loanPaymentClosingCost),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(l10n.loanPaymentsTitle),
        Card(
          clipBehavior: Clip.antiAlias,
          child: sorted.isEmpty
              ? ListTile(title: Text(l10n.loanPaymentsEmpty))
              : Column(
                  children: [
                    for (var n = 0; n < sorted.length; n++) ...[
                      if (n > 0) const Divider(indent: 56),
                      ListTile(
                        leading: Icon(kind(sorted[n].kind).$1, color: colors.warning),
                        title: Text(kind(sorted[n].kind).$2),
                        subtitle: Text(LocalDates.short(LocalDates.parse(sorted[n].paidOn))),
                        trailing: AmountText(
                          sorted[n].principalMinor +
                              sorted[n].interestMinor +
                              sorted[n].feeMinor +
                              sorted[n].insuranceMinor,
                          loan.currencyCode,
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}
