import '../../../core/utils/dates.dart';
import 'loan.dart';

/// An open installment that is overdue or about to fall due. [days] is
/// negative when overdue, 0 on the due day.
typedef LoanDueAlert = ({Loan loan, LoanInstallment installment, int days});

/// Rules for the amber loan alerts on Inicio.
abstract final class LoanDueAlerts {
  /// Installments (and card payments) due within this many days are alerts.
  static const alertDays = 5;

  /// Most rows shown on the card.
  static const maxRows = 3;

  /// Alerts for [open] relative to local [today]: active loans only,
  /// malformed due dates skipped, nearest first, at most [maxRows].
  static List<LoanDueAlert> select(List<(Loan, LoanInstallment)> open, DateTime today) {
    final start = DateTime.utc(today.year, today.month, today.day);
    final alerts = <LoanDueAlert>[];
    for (final (loan, installment) in open) {
      if (loan.status != LoanStatus.active) continue;
      final DateTime due;
      try {
        due = LocalDates.parse(installment.dueOn);
      } on FormatException {
        continue;
      }
      final days = DateTime.utc(due.year, due.month, due.day).difference(start).inDays;
      if (days <= alertDays) alerts.add((loan: loan, installment: installment, days: days));
    }
    alerts.sort((a, b) => a.installment.dueOn.compareTo(b.installment.dueOn));
    return alerts.take(maxRows).toList();
  }
}
