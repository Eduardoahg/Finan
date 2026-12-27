import 'package:finan_app/core/money/rounding.dart';
import 'package:finan_app/features/loans/domain/loan.dart';

/// Defaults and small rules shared by the payment sheets.
abstract final class LoanPaymentDefaults {
  /// Default payment date: max([today], latest paidOn; what was
  /// recorded when creating the loan does not count). Only a default: earlier dates are allowed (R29).
  static String paidOn(String today, List<LoanPayment> payments) {
    var date = today;
    for (final p in payments) {
      if (p.kind.isRepayment && p.paidOn.compareTo(date) > 0) date = p.paidOn;
    }
    return date;
  }

  /// Whether there is a payment "Deshacer último pago" can revert.
  static bool canUndo(List<LoanPayment> payments) => undoTarget(payments) != null;

  /// The payment "Deshacer último pago" reverts: the last one in
  /// [payments] (recording order) that is a repayment (R29).
  static LoanPayment? undoTarget(List<LoanPayment> payments) {
    for (final p in payments.reversed) {
      if (p.kind.isRepayment) return p;
    }
    return null;
  }

  /// The installment a payment applies to: lowest seq still due or partial.
  static LoanInstallment? oldestOpen(List<LoanInstallment> installments) {
    LoanInstallment? oldest;
    for (final i in installments) {
      final open = i.status == InstallmentStatus.due || i.status == InstallmentStatus.partial;
      if (open && (oldest == null || i.seq < oldest.seq)) oldest = i;
    }
    return oldest;
  }

  /// Whether the repository will refuse a principal payment because it clears
  /// the loan ([principalMinor] reaches [remainingMinor]) while a row due on
  /// or before [paidOn] is still open. [payingId] is the installment paid in
  /// full in the same step. The sheets warn with it before saving.
  static bool blocksPayoff(
    List<LoanInstallment> installments, {
    required int principalMinor,
    required int remainingMinor,
    required String paidOn,
    String? payingId,
  }) {
    if (remainingMinor <= 0 || principalMinor < remainingMinor) return false;
    return installments.any(
      (i) =>
          i.id != payingId &&
          (i.status == InstallmentStatus.due || i.status == InstallmentStatus.partial) &&
          i.paidMinor < i.totalMinor &&
          i.dueOn.compareTo(paidOn) <= 0,
    );
  }

  /// Splits what left the payment account between the installment and the
  /// excess (offered as an extra payment), in proportion to
  /// [installmentMinor] / [totalMinor] (half-even). The halves add up to
  /// [accountAmountMinor] exactly.
  static ({int installmentMinor, int extraMinor}) splitAccountAmount({
    required int accountAmountMinor,
    required int installmentMinor,
    required int totalMinor,
  }) {
    final part = divRoundHalfEven(
      BigInt.from(accountAmountMinor) * BigInt.from(installmentMinor),
      BigInt.from(totalMinor),
    ).toInt();
    return (installmentMinor: part, extraMinor: accountAmountMinor - part);
  }
}
