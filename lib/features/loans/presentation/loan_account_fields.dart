import 'package:material_ui/material_ui.dart';

import '../../../core/money/currency.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/domain/account.dart';

/// Payment account, optional disbursement and installments already paid.
class LoanAccountFields extends StatelessWidget {
  const LoanAccountFields({
    super.key,
    required this.accounts,
    required this.accountId,
    required this.onAccount,
    required this.loanCurrency,
    required this.disbursement,
    required this.disbursementEnabled,
    required this.onDisbursement,
    required this.disbursementAmount,
    required this.alreadyPaid,
    required this.showAlreadyPaid,
    required this.alreadyPaidEnabled,
    required this.errors,
    required this.onChanged,
  });

  final List<Account> accounts;
  final String? accountId;
  final ValueChanged<String?> onAccount;
  final String loanCurrency;
  final bool disbursement;
  final bool disbursementEnabled;
  final ValueChanged<bool> onDisbursement;
  final TextEditingController disbursementAmount;
  final TextEditingController alreadyPaid;
  final bool showAlreadyPaid;
  final bool alreadyPaidEnabled;
  final Map<String, String> errors;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final selected = accounts.where((a) => a.id == accountId).firstOrNull;
    final foreign = selected != null && selected.currencyCode != loanCurrency;
    final accountError = errors['paymentAccount'] ?? errors['fxRate'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String?>(
          key: ValueKey('loan-account-${accounts.map((a) => a.id).join(',')}-$accountId'),
          initialValue: selected?.id,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: l10n.loanFormPaymentAccount,
            errorText: accountError,
          ),
          items: [
            DropdownMenuItem<String?>(value: null, child: Text(l10n.loanFormNoAccount)),
            for (final a in accounts)
              DropdownMenuItem<String?>(
                value: a.id,
                child: Text('${a.name} · ${a.currencyCode}', overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: onAccount,
        ),
        if (selected != null)
          SwitchListTile(
            key: const ValueKey('loan-disbursement'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.loanFormDisbursement),
            value: disbursement,
            onChanged: disbursementEnabled ? onDisbursement : null,
          ),
        if (disbursement && foreign) ...[
          AmountField(
            key: const ValueKey('loan-disbursement-amount'),
            controller: disbursementAmount,
            currency: Currency.tryParse(selected.currencyCode),
            label: l10n.loanFormDisbursementAmount,
            errorText: errors['disbursementAmount'],
          ),
          formGap,
        ],
        if (showAlreadyPaid && !disbursement) ...[
          formGap,
          TextField(
            key: const ValueKey('loan-already-paid'),
            controller: alreadyPaid,
            enabled: alreadyPaidEnabled,
            keyboardType: TextInputType.number,
            onChanged: (_) => onChanged(),
            decoration: InputDecoration(
              labelText: l10n.loanFormAlreadyPaid,
              helperText: l10n.loanFormAlreadyPaidHint,
              errorText: errors['alreadyPaid'],
            ),
          ),
        ],
      ],
    );
  }
}
