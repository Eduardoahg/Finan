import 'package:finan_app/core/money/rounding.dart';
import 'package:finan_app/features/loans/domain/loan.dart';

/// Fee, insurance, interest and principal amounts, integer minor units.
///
/// `feeMinor` is the charge outside the installment (late fee / penalty): it
/// is stored on the payment only and never counts toward the installment.
typedef SplitParts = ({int feeMinor, int insuranceMinor, int interestMinor, int principalMinor});

/// Splits loan payments across insurance, interest and principal.
abstract final class PaymentSplit {
  /// Proposes how [amountMinor] applies to what is still owed on
  /// [installment]. Order: insurance, interest, principal; `feeMinor` is
  /// always 0 (a late fee is never proposed). [paid] is what was already paid
  /// per part (see [paid]); default: the waterfall of `paidMinor`. Anything
  /// above the remaining total is `excessMinor`.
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
    final insurance = rest < left.insuranceMinor ? rest : left.insuranceMinor;
    rest -= insurance;
    final interest = rest < left.interestMinor ? rest : left.interestMinor;
    rest -= interest;
    final principal = rest < left.principalMinor ? rest : left.principalMinor;
    rest -= principal;
    return (
      parts: (
        feeMinor: 0,
        insuranceMinor: insurance,
        interestMinor: interest,
        principalMinor: principal,
      ),
      excessMinor: rest,
    );
  }

  /// Σ parts of the live `installment`-kind [payments] of [installmentId]
  /// (ruling R25: the payment rows are the source of truth per part). The
  /// out-of-installment fee is ignored: it is not part of the installment.
  static SplitParts recorded(String installmentId, Iterable<LoanPayment> payments) {
    var insurance = 0, interest = 0, principal = 0;
    for (final p in payments) {
      if (p.kind != LoanPaymentKind.installment || p.installmentId != installmentId) continue;
      insurance += p.insuranceMinor;
      interest += p.interestMinor;
      principal += p.principalMinor;
    }
    return (
      feeMinor: 0,
      insuranceMinor: insurance,
      interestMinor: interest,
      principalMinor: principal,
    );
  }

  /// Paid per part of [installment]: the [recorded] payment parts, plus any
  /// `paidMinor` they do not explain (rows paid when the loan was created
  /// have no payment rows) applied insurance → interest → principal on what
  /// the recorded parts left. `feeMinor` is always 0.
  static SplitParts paid(LoanInstallment installment, {SplitParts? recorded}) {
    final rec = recorded ?? (feeMinor: 0, insuranceMinor: 0, interestMinor: 0, principalMinor: 0);
    var rest = _max0(
      installment.paidMinor - rec.insuranceMinor - rec.interestMinor - rec.principalMinor,
    );
    int take(int part, int done) {
      final open = _max0(part - done);
      final t = rest < open ? rest : open;
      rest -= t;
      return done + t;
    }

    final insurance = take(installment.insuranceMinor, rec.insuranceMinor);
    final interest = take(installment.interestMinor, rec.interestMinor);
    final principal = take(installment.principalMinor, rec.principalMinor);
    return (
      feeMinor: 0,
      insuranceMinor: insurance,
      interestMinor: interest,
      principalMinor: principal,
    );
  }

  /// What is still owed of each part of [installment] given [paid] per part
  /// (default: [PaymentSplit.paid] without recorded parts). `feeMinor` is
  /// always 0.
  static SplitParts remaining(LoanInstallment installment, {SplitParts? paid}) {
    final done = paid ?? PaymentSplit.paid(installment);
    return (
      feeMinor: 0,
      insuranceMinor: _max0(installment.insuranceMinor - done.insuranceMinor),
      interestMinor: _max0(installment.interestMinor - done.interestMinor),
      principalMinor: _max0(installment.principalMinor - done.principalMinor),
    );
  }

  /// Parts of [parts] above what is left of that same part on
  /// [installment]: any of `insurance`, `interest`, `principal`. The fee is
  /// outside the installment and never over-remaining.
  static Set<String> overRemaining(
    LoanInstallment installment,
    SplitParts parts, {
    SplitParts? paid,
  }) {
    final left = remaining(installment, paid: paid);
    return {
      if (parts.insuranceMinor > left.insuranceMinor) 'insurance',
      if (parts.interestMinor > left.interestMinor) 'interest',
      if (parts.principalMinor > left.principalMinor) 'principal',
    };
  }

  /// Converts [parts] (loan currency) to the account currency using the
  /// implicit rate `accountAmountMinor / sum(parts)`. Fee, insurance and
  /// interest are rounded half-even; principal takes the residue, so the
  /// converted parts always add up to [accountAmountMinor]. A part that is
  /// zero stays zero: with no principal the residue goes to interest, else
  /// insurance, else fee.
  static SplitParts toAccountCurrency({
    required SplitParts parts,
    required int accountAmountMinor,
  }) {
    final total =
        parts.feeMinor + parts.insuranceMinor + parts.interestMinor + parts.principalMinor;
    if (total <= 0) {
      throw ArgumentError.value(parts, 'parts', 'Sum must be > 0');
    }
    if (accountAmountMinor <= 0) {
      throw ArgumentError.value(accountAmountMinor, 'accountAmountMinor', 'Must be > 0');
    }
    final a = accountAmountMinor;
    final s = BigInt.from(total);
    final bigA = BigInt.from(a);
    int conv(int part) => divRoundHalfEven(BigInt.from(part) * bigA, s).toInt();

    var fee = conv(parts.feeMinor);
    var insurance = conv(parts.insuranceMinor);
    var interest = conv(parts.interestMinor);
    // Defensive: rounding must never push the sum above the amount.
    if (fee > a) fee = a;
    if (insurance > a - fee) insurance = a - fee;
    if (interest > a - fee - insurance) interest = a - fee - insurance;

    if (parts.principalMinor == 0) {
      // Residue must not land on a zero part.
      if (parts.interestMinor > 0) {
        interest = a - fee - insurance;
      } else if (parts.insuranceMinor > 0) {
        interest = 0;
        insurance = a - fee;
      } else {
        interest = 0;
        insurance = 0;
        fee = a;
      }
      return (feeMinor: fee, insuranceMinor: insurance, interestMinor: interest, principalMinor: 0);
    }
    return (
      feeMinor: fee,
      insuranceMinor: insurance,
      interestMinor: interest,
      principalMinor: a - fee - insurance - interest,
    );
  }

  static int _max0(int v) => v < 0 ? 0 : v;
}
