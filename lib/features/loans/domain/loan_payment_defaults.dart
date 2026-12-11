import 'package:finan_app/core/money/rounding.dart';
import 'package:finan_app/features/loans/domain/loan.dart';

/// Defaults and small rules shared by the payment sheets.
abstract final class LoanPaymentDefaults {
  /// Default payment date: max([today], latest paidOn; the disbursement
  /// does not count). Only a default: earlier dates are allowed (R29).
  static String paidOn(String today, List<LoanPayment> payments) {
    var date = today;
    for (final p in payments) {
      if (p.kind != LoanPaymentKind.disbursement && p.paidOn.compareTo(date) > 0) date = p.paidOn;
    }
    return date;
  }

  /// Whether there is a payment "Deshacer último pago" can revert.
  static bool canUndo(List<LoanPayment> payments) => undoTarget(payments) != null;

  /// The payment "Deshacer último pago" reverts: the last one in
  /// [payments] (recording order) that is not the disbursement (R29).
  static LoanPayment? undoTarget(List<LoanPayment> payments) {
    for (final p in payments.reversed) {
      if (p.kind != LoanPaymentKind.disbursement) return p;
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
