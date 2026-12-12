import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../domain/loan.dart';
import '../domain/loan_terms_extra.dart';
import 'loan_labels.dart';

/// Insurances charged with each installment, with the dates they cover.
/// Nothing when the loan has none.
class LoanInsurancesCard extends StatelessWidget {
  const LoanInsurancesCard({
    super.key,
    required this.loan,
    required this.insurances,
    this.onAdd,
    this.onChangeAmount,
    this.onEnd,
  });

  final Loan loan;
  final List<LoanInsurance> insurances;

  /// Management actions (payable, active loans); null hides them.
  final VoidCallback? onAdd;
  final ValueChanged<LoanInsurance>? onChangeAmount;
  final ValueChanged<LoanInsurance>? onEnd;

  @override
  Widget build(BuildContext context) {
    if (insurances.isEmpty && onAdd == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    String date(String d) => LocalDates.short(LocalDates.parse(d));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(l10n.loanInsuranceTitle),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var n = 0; n < insurances.length; n++) ...[
                if (n > 0) const Divider(indent: 56),
                ListTile(
                  leading: const Icon(Icons.shield_outlined),
                  title: Text(insurances[n].label ?? l10n.insuranceKindLabel(insurances[n].kind)),
                  subtitle: Text(
                    [
                      l10n.loanInsuranceSince(date(insurances[n].effectiveOn)),
                      if (insurances[n].endsOn != null)
                        l10n.loanInsuranceUntil(date(insurances[n].endsOn!)),
                    ].join(' · '),
                  ),
                  trailing: AmountText(insurances[n].amountMinor, loan.currencyCode),
                ),
                if (insurances[n].endsOn == null && (onChangeAmount != null || onEnd != null))
                  Padding(
                    padding: const EdgeInsets.only(left: Insets.lg, bottom: Insets.sm),
                    child: Wrap(
                      spacing: Insets.sm,
                      children: [
                        if (onChangeAmount != null)
                          TextButton(
                            key: ValueKey('loan-insurance-change-${insurances[n].id}'),
                            onPressed: () => onChangeAmount!(insurances[n]),
                            child: Text(l10n.loanInsuranceChange),
                          ),
                        if (onEnd != null)
                          TextButton(
                            key: ValueKey('loan-insurance-end-${insurances[n].id}'),
                            onPressed: () => onEnd!(insurances[n]),
                            child: Text(l10n.loanInsuranceEnd),
                          ),
                      ],
                    ),
                  ),
              ],
              if (onAdd != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    key: const ValueKey('loan-insurance-add'),
                    onPressed: onAdd,
                    icon: const Icon(Icons.add),
                    label: Text(l10n.loanInsuranceAdd),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
