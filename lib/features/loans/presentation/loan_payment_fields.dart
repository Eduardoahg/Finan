import 'package:material_ui/material_ui.dart';

import '../../../core/utils/dates.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import 'loan_payment_inputs.dart';

/// "Monto en `cuenta`" (cross-currency), the rate (account currency is not
/// the base) and the payment date, pickable from [firstDate] (the loan's
/// start) on: back-dated payments are allowed (R29).
class LoanPaymentFields extends StatelessWidget {
  const LoanPaymentFields({
    super.key,
    required this.inputs,
    required this.accountName,
    required this.baseCurrency,
    required this.errors,
    required this.onDate,
    required this.firstDate,
  });

  final LoanPaymentInputs inputs;
  final String accountName;
  final String baseCurrency;
  final Map<String, String> errors;
  final ValueChanged<DateTime> onDate;
  final DateTime firstDate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final from = inputs.accountCurrency.code;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (inputs.cross) ...[
          AmountField(
            key: const ValueKey('loan-pay-account-amount'),
            controller: inputs.accountAmount,
            currency: inputs.accountCurrency,
            label: l10n.loanPayAccountAmount(accountName),
            helperText: l10n.loanPayAccountAmountHint,
            errorText: errors['accountAmount'],
          ),
          formGap,
        ],
        if (inputs.needsRate) ...[
          TextField(
            key: const ValueKey('loan-pay-rate'),
            controller: inputs.rate,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n.loanPayRate(from, baseCurrency),
              helperText: l10n.loanPayRateHint(from, baseCurrency),
              helperMaxLines: 2,
              errorText: errors['fxRate'],
            ),
          ),
          formGap,
        ],
        DateField(
          value: LocalDates.parse(inputs.paidOn),
          label: l10n.loanPayDate,
          errorText: errors['paidOn'],
          firstDate: firstDate,
          onChanged: onDate,
        ),
      ],
    );
  }
}
