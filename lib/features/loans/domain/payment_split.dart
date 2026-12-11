import 'package:finan_app/core/money/rounding.dart';
import 'package:finan_app/features/loans/domain/loan.dart';

/// Fee / interest / principal amounts, integer minor units.
typedef SplitParts = ({int feeMinor, int interestMinor, int principalMinor});

/// Splits loan payments across fee, interest and principal.
abstract final class PaymentSplit {
  /// Proposes how [amountMinor] applies to what is still owed on
  /// [installment]. Order: fee, interest, principal. [paid] is what was
  /// already paid per part (see [paid]); default: the waterfall of
  /// `paidMinor`. Anything above the remaining total is `excessMinor`.
  static ({SplitParts parts, int excessMinor}) propose({
    required LoanInstallment installment,
    required int amountMinor,
    SplitParts? paid,
  }) {
    if (amountMinor <= 0) {
      throw ArgumentError.value(amountMinor, 'amountMinor', 'Must be > 0');
    }
    final left = remaining(installment, paid: paid);

    var rest = amountMinor;
    final fee = rest < left.feeMinor ? rest : left.feeMinor;
    rest -= fee;
    final interest = rest < left.interestMinor ? rest : left.interestMinor;
    rest -= interest;
    final principal = rest < left.principalMinor ? rest : left.principalMinor;
    rest -= principal;
    return (
      parts: (feeMinor: fee, interestMinor: interest, principalMinor: principal),
      excessMinor: rest,
    );
  }

  /// Σ parts of the live `installment`-kind [payments] of [installmentId]
  /// (ruling R25: the payment rows are the source of truth per part).
  static SplitParts recorded(String installmentId, Iterable<LoanPayment> payments) {
    var fee = 0, interest = 0, principal = 0;
    for (final p in payments) {
      if (p.kind != LoanPaymentKind.installment || p.installmentId != installmentId) continue;
      fee += p.feeMinor;
      interest += p.interestMinor;
      principal += p.principalMinor;
    }
    return (feeMinor: fee, interestMinor: interest, principalMinor: principal);
  }

  /// Paid per part of [installment]: the [recorded] payment parts, plus any
  /// `paidMinor` they do not explain (rows paid when the loan was created
  /// have no payment rows) applied fee → interest → principal on what the
  /// recorded parts left.
  static SplitParts paid(LoanInstallment installment, {SplitParts? recorded}) {
    final rec = recorded ?? (feeMinor: 0, interestMinor: 0, principalMinor: 0);
    var rest = _max0(installment.paidMinor - rec.feeMinor - rec.interestMinor - rec.principalMinor);
    int take(int part, int done) {
      final open = _max0(part - done);
      final t = rest < open ? rest : open;
      rest -= t;
      return done + t;
    }

    final fee = take(installment.feeMinor, rec.feeMinor);
    final interest = take(installment.interestMinor, rec.interestMinor);
    final principal = take(installment.principalMinor, rec.principalMinor);
    return (feeMinor: fee, interestMinor: interest, principalMinor: principal);
  }

  /// What is still owed of each part of [installment] given [paid] per part
  /// (default: [PaymentSplit.paid] without recorded parts).
  static SplitParts remaining(LoanInstallment installment, {SplitParts? paid}) {
    final done = paid ?? PaymentSplit.paid(installment);
    return (
      feeMinor: _max0(installment.feeMinor - done.feeMinor),
      interestMinor: _max0(installment.interestMinor - done.interestMinor),
      principalMinor: _max0(installment.principalMinor - done.principalMinor),
    );
  }

  /// Parts of [parts] above what is left of that same part on
  /// [installment]: any of `fee`, `interest`, `principal`.
  static Set<String> overRemaining(
    LoanInstallment installment,
    SplitParts parts, {
    SplitParts? paid,
  }) {
    final left = remaining(installment, paid: paid);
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
