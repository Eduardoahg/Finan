import 'package:material_ui/material_ui.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/decimal_parser.dart';
import '../../../core/money/fx_converter.dart';
import '../../../core/result/result.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/app_localizations.dart';
import '../../transactions/domain/transaction_repository.dart';
import '../domain/loan_repository.dart';
import 'loan_payment_context.dart';

/// Payment-account amount, rate and date shared by the payment sheets.
/// Owns the controllers; the sheet calls [dispose].
class LoanPaymentInputs {
  LoanPaymentInputs(LoanPaymentContext ctx, {String? paidOn})
    : cross = ctx.cross,
      needsRate = ctx.needsRate,
      accountCurrency = ctx.account.currency,
      paidOn = paidOn ?? ctx.defaultPaidOn;

  final bool cross;
  final bool needsRate;
  final Currency accountCurrency;
  final accountAmount = TextEditingController();
  final rate = TextEditingController();

  /// Local `YYYY-MM-DD`.
  String paidOn;

  /// Suggests the last known rate, like the transaction form. Returns true
  /// when the field changed.
  Future<bool> prefillRate(TransactionRepository repo, String baseCurrency) async {
    if (!needsRate) return false;
    final value = await repo.latestRate(accountCurrency.code, baseCurrency);
    if (value == null || rate.text.isNotEmpty) return false;
    rate.text = FxConverter.formatRate(value);
    return true;
  }

  /// Parses the account amount (only cross-currency) and the rate (only
  /// when the account currency is not the base). Problems go to [errors].
  ({int? accountAmountMinor, int? fxRateE8}) read(
    AppLocalizations l10n,
    Map<String, String> errors,
  ) {
    int? amount;
    if (cross) {
      final parsed = MoneyParser.parse(accountAmount.text, accountCurrency);
      if (accountAmount.text.trim().isEmpty) {
        errors['accountAmount'] = l10n.loanPayAccountAmountRequired;
      } else if (!parsed.isOk || parsed.value! <= 0) {
        errors['accountAmount'] = parsed.message ?? l10n.loanPayAmountRejected;
      } else {
        amount = parsed.value;
      }
    }
    int? fx;
    if (needsRate) {
      final parsed = FxConverter.parseRate(rate.text);
      parsed.isOk ? fx = parsed.value : errors['fxRate'] = l10n.loanPayRateInvalid;
    }
    return (accountAmountMinor: amount, fxRateE8: fx);
  }

  /// Shows a repository failure: field errors in [inline] are returned with
  /// their ARB text to render under the field, any other goes to a snackbar.
  Map<String, String> showFailure(
    BuildContext context,
    AppLocalizations l10n,
    Failure failure, {
    required Set<String> inline,
  }) {
    if (failure is! ValidationFailure) {
      handleFailure(context, failure);
      return const {};
    }
    String text(String key) => switch (key) {
      'amount' when failure.fieldErrors[key] == loanOverdueBeforePayoffMessage =>
        l10n.loanPayOverdueFirst,
      'amount' => l10n.loanPayAmountRejected,
      'paidOn' => l10n.loanPayDateBeforeStart,
      'fxRate' => l10n.loanPayMissingRate,
      'accountAmount' => l10n.loanPayAccountAmountInvalid,
      'paymentAccount' => l10n.loanPayNoAccount,
      'installment' => l10n.loanPayNothingDue,
      _ => l10n.loanPayFailed,
    };
    final shown = <String, String>{};
    String? other;
    for (final key in failure.fieldErrors.keys) {
      final visible = inline.contains(key) && (key != 'fxRate' || needsRate);
      visible ? shown[key] = text(key) : other ??= text(key);
    }
    if (other != null) showMessage(context, other);
    return shown;
  }

  void dispose() {
    accountAmount.dispose();
    rate.dispose();
  }
}
