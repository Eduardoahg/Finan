import '../../../core/utils/dates.dart';
import 'loan.dart';
import 'loan_charges.dart';
import 'payment_split.dart';

/// An open installment that is overdue or about to fall due. [days] is
/// negative when overdue, 0 on the due day. [accruingLateFeeMinor] is the
/// late fee accrued up to today (loan currency, minus what was already
/// charged); null when the loan has no late fee configured.
typedef LoanDueAlert = ({
  Loan loan,
  LoanInstallment installment,
  int days,
  int? accruingLateFeeMinor,
});

/// Rules for the amber loan alerts on Inicio.
abstract final class LoanDueAlerts {
  /// Installments (and card payments) due within this many days are alerts.
  static const alertDays = 5;

  /// Most rows shown on the card.
  static const maxRows = 3;

  /// Alerts for [open] relative to local [today]: active loans only (no card
  /// plans),
  /// malformed due dates skipped, nearest first, at most [maxRows].
  /// [recorded] (installment id -> Σ parts of its payments) gives the unpaid
  /// parts and the late fees already charged.
  static List<LoanDueAlert> select(
    List<(Loan, LoanInstallment)> open,
    DateTime today, {
    Map<String, SplitParts> recorded = const {},
  }) {
    final start = DateTime.utc(today.year, today.month, today.day);
    final alerts = <LoanDueAlert>[];
    for (final (loan, installment) in open) {
      // Card plans are never overdue: their installments post by themselves.
      if (loan.status != LoanStatus.active || loan.isCardPlan) continue;
      final DateTime due;
      try {
        due = LocalDates.parse(installment.dueOn);
      } on FormatException {
        continue;
      }
      final days = DateTime.utc(due.year, due.month, due.day).difference(start).inDays;
      if (days > alertDays) continue;
      alerts.add((
        loan: loan,
        installment: installment,
        days: days,
        accruingLateFeeMinor: _accruingFee(loan, installment, recorded[installment.id], today),
      ));
    }
    alerts.sort((a, b) => a.installment.dueOn.compareTo(b.installment.dueOn));
    return alerts.take(maxRows).toList();
  }

  static int? _accruingFee(Loan loan, LoanInstallment i, SplitParts? rec, DateTime today) {
    if (loan.lateFeeKind == LateFeeKind.none) return null;
    final left = PaymentSplit.remaining(i, paid: PaymentSplit.paid(i, recorded: rec));
    return LoanCharges.lateFee(
      loan: loan,
      installment: i,
      pendingMinor: left.principalMinor + left.interestMinor + left.insuranceMinor,
      paidOn: LocalDates.format(today),
      alreadyChargedMinor: rec?.feeMinor ?? 0,
    ).amountMinor;
  }
}
