import 'package:finan_app/core/money/rounding.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/savings/domain/interest_engine.dart';

/// Proposals for late fees and prepayment penalties, plus the real cost.
/// All amounts are integer minor units; rates are basis points.
abstract final class LoanCharges {
  static final _bpScale = BigInt.from(10000);

  /// Late fee proposed for paying [installment] on [paidOn].
  /// `daysLate` is the raw days past the due date (never negative); the
  /// fee periods are `ceil((daysLate - grace) / 30)`.
  static ({int amountMinor, int daysLate}) lateFee({
    required Loan loan,
    required LoanInstallment installment,
    required int pendingMinor,
    required String paidOn,
    int alreadyChargedMinor = 0,
  }) {
    final raw = daysBetween(installment.dueOn, paidOn);
    final daysLate = raw < 0 ? 0 : raw;
    final afterGrace = raw - loan.lateGraceDays;
    // Card plans never carry late fees.
    if (afterGrace <= 0 || loan.lateFeeKind == LateFeeKind.none || loan.isCardPlan) {
      return (amountMinor: 0, daysLate: daysLate);
    }
    final periods = (afterGrace + 29) ~/ 30;
    final int total;
    switch (loan.lateFeeKind) {
      case LateFeeKind.percent:
        total = divRoundHalfEven(
          BigInt.from(pendingMinor) * BigInt.from(loan.lateFeeBp) * BigInt.from(periods),
          _bpScale,
        ).toInt();
      case LateFeeKind.fixed:
        total = loan.lateFeeMinor * periods;
      case LateFeeKind.none:
        total = 0;
    }
    final net = total - alreadyChargedMinor;
    return (amountMinor: net < 0 ? 0 : net, daysLate: daysLate);
  }

  /// Penalty for prepaying [principalMinor] on [paidOn]; applies when there
  /// is no window or [paidOn] is before `startOn + prepayPenaltyMonths`.
  static int prepayPenalty({
    required Loan loan,
    required int principalMinor,
    required String paidOn,
  }) {
    final months = loan.prepayPenaltyMonths;
    if (months != null && paidOn.compareTo(addMonthsClamped(loan.startOn, months)) >= 0) {
      return 0;
    }
    return divRoundHalfEven(
      BigInt.from(principalMinor) * BigInt.from(loan.prepayPenaltyBp),
      _bpScale,
    ).toInt();
  }

  /// Closing cost proposed from a percentage ([percentBp]) of
  /// [principalMinor], kept between [minMinor] and [maxMinor] when given.
  static int closingCost({
    required int principalMinor,
    required int percentBp,
    int? minMinor,
    int? maxMinor,
  }) {
    var amount = divRoundHalfEven(
      BigInt.from(principalMinor) * BigInt.from(percentBp),
      _bpScale,
    ).toInt();
    if (minMinor != null && amount < minMinor) amount = minMinor;
    if (maxMinor != null && amount > maxMinor) amount = maxMinor;
    return amount;
  }

  /// What the borrower receives vs. what is paid in total. Null for
  /// interest-only loans and loans without a term.
  ///
  /// `skipped` rows (dropped by an extra payment) are never paid; the
  /// principal and penalty of the live `extra` [payments] are paid instead.
  static ({int receivedMinor, int totalToPayMinor})? realCost({
    required Loan loan,
    required List<LoanInstallment> installments,
    required List<LoanPayment> payments,
  }) {
    if (loan.interestMethod == InterestMethod.interestOnly || loan.termCount == null) {
      return null;
    }
    var total = loan.closingCostMinor;
    for (final i in installments) {
      if (i.status == InstallmentStatus.skipped) continue;
      total += i.principalMinor + i.interestMinor + i.insuranceMinor;
    }
    for (final p in payments) {
      if (p.kind == LoanPaymentKind.extra) total += p.principalMinor + p.feeMinor;
    }
    return (receivedMinor: loan.principalMinor - loan.closingCostMinor, totalToPayMinor: total);
  }
}
