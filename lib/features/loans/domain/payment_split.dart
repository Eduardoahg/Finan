import 'package:finan_app/core/money/rounding.dart';
import 'package:finan_app/features/loans/domain/loan.dart';

/// Fee / interest / principal amounts, integer minor units.
typedef SplitParts = ({int feeMinor, int interestMinor, int principalMinor});

/// Splits loan payments across fee, interest and principal.
abstract final class PaymentSplit {
  /// Proposes how [amountMinor] applies to what is still owed on
  /// [installment]. Order: fee, interest, principal. What was already paid
  /// is assumed applied in that same order. Anything above the remaining
  /// total is returned as `excessMinor`.
  static ({SplitParts parts, int excessMinor}) propose({
    required LoanInstallment installment,
    required int amountMinor,
  }) {
    if (amountMinor <= 0) {
      throw ArgumentError.value(amountMinor, 'amountMinor', 'Must be > 0');
    }
    final (:feeMinor, :interestMinor, :principalMinor) = remaining(installment);
    final feeLeft = feeMinor;
    final interestLeft = interestMinor;
    final principalLeft = principalMinor;

    var rest = amountMinor;
    final fee = rest < feeLeft ? rest : feeLeft;
    rest -= fee;
    final interest = rest < interestLeft ? rest : interestLeft;
    rest -= interest;
    final principal = rest < principalLeft ? rest : principalLeft;
    rest -= principal;
    return (
      parts: (feeMinor: fee, interestMinor: interest, principalMinor: principal),
      excessMinor: rest,
    );
  }

  /// What is still owed of each part of [installment], assuming
  /// `paidMinor` was applied fee → interest → principal.
  static SplitParts remaining(LoanInstallment installment) {
    final paid = installment.paidMinor;
    final feeLeft = _max0(installment.feeMinor - paid);
    final interestLeft = _max0(installment.interestMinor - _max0(paid - installment.feeMinor));
    final principalLeft = _max0(installment.totalMinor - paid - feeLeft - interestLeft);
    return (feeMinor: feeLeft, interestMinor: interestLeft, principalMinor: principalLeft);
  }

  /// Parts of [parts] above what is left of that same part on
  /// [installment]: any of `fee`, `interest`, `principal`.
  static Set<String> overRemaining(LoanInstallment installment, SplitParts parts) {
    final left = remaining(installment);
    return {
      if (parts.feeMinor > left.feeMinor) 'fee',
      if (parts.interestMinor > left.interestMinor) 'interest',
      if (parts.principalMinor > left.principalMinor) 'principal',
    };
  }

  /// Converts [parts] (loan currency) to the account currency using the
  /// implicit rate `accountAmountMinor / sum(parts)`. Fee and interest are
  /// rounded half-even; principal takes the residue, so the converted parts
  /// always add up to [accountAmountMinor]. A part that is zero stays zero.
  static SplitParts toAccountCurrency({
    required SplitParts parts,
    required int accountAmountMinor,
  }) {
    final total = parts.feeMinor + parts.interestMinor + parts.principalMinor;
    if (total <= 0) {
      throw ArgumentError.value(parts, 'parts', 'Sum must be > 0');
    }
    if (accountAmountMinor <= 0) {
      throw ArgumentError.value(accountAmountMinor, 'accountAmountMinor', 'Must be > 0');
    }
    final a = accountAmountMinor;
    final s = BigInt.from(total);
    final bigA = BigInt.from(a);

    var fee = divRoundHalfEven(BigInt.from(parts.feeMinor) * bigA, s).toInt();
    var interest = divRoundHalfEven(BigInt.from(parts.interestMinor) * bigA, s).toInt();
    // Defensive: rounding must never push the sum above the amount.
    if (fee > a) fee = a;
    if (interest > a - fee) interest = a - fee;

    if (parts.principalMinor == 0) {
      // Residue must not land on a zero principal.
      if (parts.interestMinor > 0) {
        interest = a - fee;
      } else {
        fee = a;
        interest = 0;
      }
      return (feeMinor: fee, interestMinor: interest, principalMinor: 0);
    }
    return (feeMinor: fee, interestMinor: interest, principalMinor: a - fee - interest);
  }

  static int _max0(int v) => v < 0 ? 0 : v;
}
