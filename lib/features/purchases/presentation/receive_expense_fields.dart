import 'package:material_ui/material_ui.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/decimal_parser.dart';
import '../../../core/money/fx_converter.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/domain/account.dart';
import '../domain/online_purchase_repository.dart';

/// Editable state of one new expense (product, courier or taxes) in the
/// receive sheet.
class ReceiveExpenseInput {
  ReceiveExpenseInput({required this.date});

  String? accountId;
  DateTime date;
  final amount = TextEditingController();
  final rate = TextEditingController();

  void dispose() {
    amount.dispose();
    rate.dispose();
  }

  /// Parses the fields into a [NewExpense]; null (with [errors] filled under
  /// [prefix]) when they are not valid.
  NewExpense? toExpense(
    AppLocalizations l10n,
    List<Account> accounts,
    Map<String, String> errors,
    String prefix,
  ) {
    final account = accounts.where((a) => a.id == accountId).firstOrNull;
    final currency = account == null ? null : Currency.tryParse(account.currencyCode);
    if (account == null || currency == null) {
      errors['$prefix.account'] = l10n.receivePickRequired;
      return null;
    }
    final parsed = MoneyParser.parse(amount.text, currency);
    if (!parsed.isOk || parsed.value! <= 0) {
      errors['$prefix.amount'] = l10n.receiveAmountInvalid;
      return null;
    }
    int? rateE8;
    if (rate.text.trim().isNotEmpty) {
      final r = FxConverter.parseRate(rate.text);
      if (!r.isOk) {
        errors['$prefix.rate'] = l10n.receiveRateInvalid;
        return null;
      }
      rateE8 = r.value;
    }
    return NewExpense(
      accountId: account.id,
      amountMinor: parsed.value!,
      occurredOn: LocalDates.format(date),
      fxRateE8: rateE8,
    );
  }
}

/// Account, amount (in the account's currency), optional rate and date of a
/// new expense.
class ReceiveExpenseFields extends StatelessWidget {
  const ReceiveExpenseFields({
    super.key,
    required this.keyPrefix,
    required this.input,
    required this.accounts,
    required this.baseCurrency,
    required this.errors,
    required this.onChanged,
  });

  final String keyPrefix;
  final ReceiveExpenseInput input;
  final List<Account> accounts;
  final String baseCurrency;
  final Map<String, String> errors;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (accounts.isEmpty) return Text(l10n.receiveNoAccounts);
    final selected = accounts.where((a) => a.id == input.accountId).firstOrNull ?? accounts.first;
    final foreign = selected.currencyCode != baseCurrency;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          key: ValueKey('$keyPrefix-account-${selected.id}'),
          isExpanded: true,
          initialValue: selected.id,
          decoration: InputDecoration(
            labelText: l10n.receiveAccount,
            errorText: errors['$keyPrefix.account'],
          ),
          items: [
            for (final a in accounts)
              DropdownMenuItem(
                value: a.id,
                child: Text('${a.name} · ${a.currencyCode}', overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (id) {
            input.accountId = id;
            onChanged();
          },
        ),
        formGap,
        AmountField(
          key: ValueKey('$keyPrefix-amount'),
          controller: input.amount,
          currency: Currency.tryParse(selected.currencyCode),
          label: l10n.receiveAmount,
          errorText: errors['$keyPrefix.amount'],
        ),
        if (foreign) ...[
          formGap,
          TextField(
            key: ValueKey('$keyPrefix-rate'),
            controller: input.rate,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n.receiveRate(selected.currencyCode, baseCurrency),
              helperText: l10n.receiveRateHelp,
              errorText: errors['$keyPrefix.rate'],
            ),
          ),
        ],
        formGap,
        DateField(
          value: input.date,
          label: l10n.receiveDate,
          onChanged: (d) {
            input.date = d;
            onChanged();
          },
        ),
      ],
    );
  }
}
